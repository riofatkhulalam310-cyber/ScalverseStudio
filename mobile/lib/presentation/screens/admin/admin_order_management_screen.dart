import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/web_file_helper.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../widgets/payment_proof_viewer.dart';

class AdminOrderManagementScreen extends StatefulWidget {
  final AdminRepository repository;
  final bool initialNeedsApproval;
  final bool enableAutoRefresh;

  const AdminOrderManagementScreen({
    super.key,
    required this.repository,
    this.initialNeedsApproval = false,
    this.enableAutoRefresh = true,
  });

  @override
  State<AdminOrderManagementScreen> createState() => _AdminOrderManagementScreenState();
}

class _AdminOrderManagementScreenState extends State<AdminOrderManagementScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _orders = [];
  late String _filterKey;
  bool _isLoading = true;
  bool _isUpdating = false;
  String? _errorMessage;
  Timer? _autoRefreshTimer;

  static const _filters = <(String, String)>[
    ('all', 'ALL'),
    ('needs_approval', 'PERLU APPROVAL'),
    ('awaiting_verification', 'VERIFIKASI QRIS'),
    ('pending', 'PENDING'),
    ('paid', 'PAID'),
    ('processing', 'PROCESSING'),
    ('shipped', 'SHIPPED'),
    ('completed', 'COMPLETED'),
    ('cancelled', 'CANCELLED'),
  ];

  @override
  void initState() {
    super.initState();
    _filterKey = widget.initialNeedsApproval ? 'needs_approval' : 'all';
    _load();
    if (widget.enableAutoRefresh) {
      _autoRefreshTimer = Timer.periodic(const Duration(seconds: 20), (_) {
        if (mounted && !_isUpdating) {
          _load(silent: true);
        }
      });
    }
  }

  @override
  void dispose() {
    _autoRefreshTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });
    }

    try {
      final res = await widget.repository.orders(
        search: _searchCtrl.text.trim(),
        status: (_filterKey != 'all' &&
                _filterKey != 'needs_approval' &&
                _filterKey != 'awaiting_verification')
            ? _filterKey
            : null,
        paymentStatus: _filterKey == 'awaiting_verification' ? 'awaiting_verification' : null,
        needsApproval: _filterKey == 'needs_approval',
      );
      if (!mounted) return;
      setState(() {
        _orders = AdminRepository.extractItems(res);
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.firstError;
        });
      }
    } catch (e) {
      if (!mounted) return;
      if (!silent) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat daftar pesanan: $e';
        });
      }
    }
  }

  Future<void> _confirmApprove(Map<String, dynamic> order) async {
    final customer = order['customer'] as Map<String, dynamic>?;
    final total = formatRupiah(((order['total_amount'] as num?) ?? 0).toDouble());
    final method = ((order['payment_method'] as String?) ?? 'qris').toUpperCase();
    final ref = order['payment_reference'] as String?;

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Terima Pembayaran ${order['order_number']}?'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: ${customer?['name'] ?? 'Customer'}'),
            const SizedBox(height: 4),
            Text('Total Tagihan: $total', style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text('Metode: $method'),
            if (ref != null && ref.isNotEmpty) ...[
              const SizedBox(height: 4),
              Text('Ref / Pengirim: $ref', style: const TextStyle(color: AppColors.warning)),
            ],
            const SizedBox(height: 12),
            const Text(
              'Pastikan dana pembayaran sudah masuk sebelum menerima pesanan ini. Status order akan berubah ke PROCESSING dan pembayaran menjadi PAID.',
              style: TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.success,
              minimumSize: const Size(140, 40),
            ),
            child: const Text('Terima Pesanan'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _applyStatusUpdate(
        order['id'] as int,
        status: 'processing',
        paymentStatus: 'paid',
        successMessage: 'Pesanan ${order['order_number']} diterima & pembayaran LUNAS.',
      );
    }
  }

  Future<void> _confirmReject(Map<String, dynamic> order) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Tolak Order ${order['order_number']}?'),
        content: const Text(
          'Pesanan akan dibatalkan (status CANCELLED, pembayaran FAILED) dan stok produk/paket dikembalikan otomatis.',
          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.redAccent,
              minimumSize: const Size(130, 40),
            ),
            child: const Text('Tolak Pesanan'),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _applyStatusUpdate(
        order['id'] as int,
        status: 'cancelled',
        paymentStatus: 'failed',
        successMessage: 'Pesanan ${order['order_number']} ditolak & stok dikembalikan.',
      );
    }
  }

  Future<void> _applyStatusUpdate(
    int orderId, {
    required String status,
    String? paymentStatus,
    String? trackingNumber,
    String? shippingCourier,
    String? shippingService,
    required String successMessage,
  }) async {
    setState(() => _isUpdating = true);
    try {
      await widget.repository.updateOrderStatus(
        orderId,
        status: status,
        paymentStatus: paymentStatus,
        trackingNumber: trackingNumber,
        shippingCourier: shippingCourier,
        shippingService: shippingService,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.surfaceElevated, content: Text(successMessage)),
      );
      await _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Gagal memperbarui status pesanan.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isUpdating = false);
    }
  }

  Future<void> _editStatus(Map<String, dynamic> order) async {
    String status = order['status'] as String? ?? 'pending';
    String paymentStatus = order['payment_status'] as String? ?? 'pending';
    final courierCtrl = TextEditingController(text: order['shipping_courier'] as String? ?? '');
    final trackingCtrl = TextEditingController(text: order['tracking_number'] as String? ?? '');

    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Ubah Status ${order['order_number']}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                initialValue: status,
                decoration: const InputDecoration(labelText: 'Order Status'),
                items: const [
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'paid', child: Text('Paid')),
                  DropdownMenuItem(value: 'processing', child: Text('Processing')),
                  DropdownMenuItem(value: 'shipped', child: Text('Shipped')),
                  DropdownMenuItem(value: 'completed', child: Text('Completed')),
                  DropdownMenuItem(value: 'cancelled', child: Text('Cancelled (Restores Stock)')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => status = v);
                },
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: paymentStatus,
                decoration: const InputDecoration(labelText: 'Payment Status'),
                items: const [
                  DropdownMenuItem(value: 'pending', child: Text('Pending')),
                  DropdownMenuItem(value: 'awaiting_verification', child: Text('Awaiting Verification')),
                  DropdownMenuItem(value: 'paid', child: Text('Paid')),
                  DropdownMenuItem(value: 'failed', child: Text('Failed')),
                  DropdownMenuItem(value: 'refunded', child: Text('Refunded')),
                ],
                onChanged: (v) {
                  if (v != null) setDialogState(() => paymentStatus = v);
                },
              ),
              const SizedBox(height: 12),
              TextField(
                controller: courierCtrl,
                decoration: const InputDecoration(labelText: 'Kurir Pengiriman (opsional)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: trackingCtrl,
                decoration: const InputDecoration(labelText: 'Nomor Resi Pengiriman (opsional)'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
            ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 40)),
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );

    if (ok == true) {
      await _applyStatusUpdate(
        order['id'] as int,
        status: status,
        paymentStatus: paymentStatus,
        shippingCourier: courierCtrl.text.trim(),
        trackingNumber: trackingCtrl.text.trim(),
        successMessage: 'Status pesanan ${order['order_number']} diperbarui.',
      );
    }
  }

  Future<void> _inputResiAndShip(Map<String, dynamic> order) async {
    final courierCtrl = TextEditingController(text: order['shipping_courier'] as String? ?? 'JNE');
    final trackingCtrl = TextEditingController(text: order['tracking_number'] as String? ?? '');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        title: Text('Input Resi & Kirim ${order['order_number']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: courierCtrl,
              decoration: const InputDecoration(labelText: 'Kurir', hintText: 'JNE / J&T / SiCepat'),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: trackingCtrl,
              decoration: const InputDecoration(
                labelText: 'Nomor Resi',
                hintText: 'Contoh: JNE8829100231',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Batal')),
          ElevatedButton.icon(
            onPressed: () => Navigator.pop(ctx, true),
            icon: const Icon(Icons.local_shipping_outlined, size: 16),
            label: const Text('Kirim Pesanan'),
            style: ElevatedButton.styleFrom(minimumSize: const Size(140, 40)),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _applyStatusUpdate(
        order['id'] as int,
        status: 'shipped',
        paymentStatus: order['payment_status'] as String?,
        shippingCourier: courierCtrl.text.trim(),
        trackingNumber: trackingCtrl.text.trim(),
        successMessage: 'Pesanan ${order['order_number']} ditandai SHIPPED.',
      );
    }
  }

  String _csvEscape(Object? val) {
    final s = '${val ?? ''}'.replaceAll('"', '""');
    return '"$s"';
  }

  Future<void> _exportCsv() async {
    final buf = StringBuffer();
    buf.writeln(
      'Order Number,Tanggal,Customer,Email,Phone,Kurir,Layanan,No Resi,Voucher,Diskon,Ongkir,Total,Payment Status,Order Status',
    );
    for (final o in _orders) {
      buf.writeln([
        _csvEscape(o['order_number']),
        _csvEscape(o['created_at']),
        _csvEscape(o['customer_name']),
        _csvEscape(o['customer_email']),
        _csvEscape(o['customer_phone']),
        _csvEscape(o['shipping_courier']),
        _csvEscape(o['shipping_service']),
        _csvEscape(o['tracking_number']),
        _csvEscape(o['coupon_code']),
        _csvEscape(o['discount_amount']),
        _csvEscape(o['shipping_cost']),
        _csvEscape(o['total_amount']),
        _csvEscape(o['payment_status']),
        _csvEscape(o['status']),
      ].join(','));
    }
    final ymd = formatYmd(DateTime.now()).replaceAll('-', '');
    final csv = buf.toString();
    final downloaded = WebFileHelper.downloadTextFile(
      filename: 'scaleverse-orders-$ymd.csv',
      content: csv,
    );
    if (!downloaded) {
      await Clipboard.setData(ClipboardData(text: csv));
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          downloaded
              ? 'Laporan CSV (${_orders.length} order) berhasil diunduh.'
              : 'CSV disalin ke clipboard.',
        ),
      ),
    );
  }

  Color _paymentColor(String paymentStatus) {
    return switch (paymentStatus) {
      'paid' => AppColors.success,
      'awaiting_verification' => AppColors.warning,
      'failed' || 'refunded' => Colors.redAccent,
      _ => Colors.orangeAccent,
    };
  }

  String _paymentLabel(String paymentStatus) {
    return switch (paymentStatus) {
      'awaiting_verification' => 'MENUNGGU VERIFIKASI',
      'paid' => 'LUNAS',
      'failed' => 'DITOLAK',
      'refunded' => 'REFUND',
      _ => 'BELUM BAYAR',
    };
  }

  Color _orderStatusColor(String status) {
    return switch (status) {
      'completed' || 'paid' => AppColors.success,
      'processing' || 'shipped' => Colors.lightBlueAccent,
      'cancelled' => Colors.redAccent,
      _ => AppColors.warning,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order Management'),
        actions: [
          if (_orders.isNotEmpty)
            TextButton.icon(
              onPressed: _isLoading ? null : _exportCsv,
              icon: const Icon(Icons.download_outlined, size: 17),
              label: const Text('Export CSV'),
            ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh Orders',
            onPressed: _isLoading ? null : () => _load(),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                hintText: 'Cari nomor order atau nama customer...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _load();
                        },
                      )
                    : null,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _filters.map((entry) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(entry.$2, style: const TextStyle(fontSize: 11)),
                      selected: _filterKey == entry.$1,
                      onSelected: (_) {
                        setState(() => _filterKey = entry.$1);
                        _load();
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
                : _errorMessage != null
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.error_outline, color: AppColors.primaryAccent, size: 40),
                              const SizedBox(height: 10),
                              Text(
                                _errorMessage!,
                                textAlign: TextAlign.center,
                                style: const TextStyle(color: AppColors.textSecondary),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: () => _load(),
                                icon: const Icon(Icons.refresh),
                                label: const Text('Coba Lagi'),
                              ),
                            ],
                          ),
                        ),
                      )
                    : _orders.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Text(
                                  'Belum ada pesanan untuk filter ini.',
                                  style: TextStyle(color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 10),
                                OutlinedButton.icon(
                                  onPressed: () => _load(),
                                  icon: const Icon(Icons.refresh, size: 16),
                                  label: const Text('Refresh'),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: () => _load(),
                            child: ListView.separated(
                              padding: const EdgeInsets.all(16),
                              itemCount: _orders.length,
                              separatorBuilder: (_, _) => const SizedBox(height: 10),
                              itemBuilder: (context, index) => _buildOrderCard(_orders[index]),
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _buildOrderCard(Map<String, dynamic> o) {
    final customer = o['customer'] as Map<String, dynamic>?;
    final items = o['items'] as List<dynamic>? ?? [];
    final status = (o['status'] as String?) ?? 'pending';
    final paymentStatus = (o['payment_status'] as String?) ?? 'pending';
    final paymentMethod = ((o['payment_method'] as String?) ?? 'bank_transfer').toUpperCase();
    final paymentRef = o['payment_reference'] as String?;
    final confirmedAt = o['payment_confirmed_at'] as String?;
    final phone = customer?['phone'] as String?;
    final needsDecision = status != 'cancelled' &&
        status != 'completed' &&
        (status == 'pending' || paymentStatus == 'pending' || paymentStatus == 'awaiting_verification');

    final payColor = _paymentColor(paymentStatus);
    final statusColor = _orderStatusColor(status);

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Text(
                  '${o['order_number']} — ${customer?['name'] ?? 'Customer'}',
                  style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    _StatusPill(label: paymentMethod, color: AppColors.textSecondary),
                    _StatusPill(label: _paymentLabel(paymentStatus), color: payColor),
                    _StatusPill(label: status.toUpperCase(), color: statusColor),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              '${formatRupiah(((o['total_amount'] as num?) ?? 0).toDouble())} • ${o['item_count'] ?? items.length} item'
              '${phone != null && phone.isNotEmpty ? ' • Telp/WA: $phone' : ''}',
              style: const TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.w600, fontSize: 13),
            ),
            if (o['created_at'] != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text(
                  'Dibuat: ${formatDateShort(o['created_at'] as String?)}',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                ),
              ),
            if ((paymentRef != null && paymentRef.isNotEmpty) || paymentStatus == 'awaiting_verification')
              Container(
                width: double.infinity,
                margin: const EdgeInsets.only(top: 10),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                decoration: BoxDecoration(
                  color: payColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: payColor.withValues(alpha: 0.5)),
                ),
                child: Text(
                  paymentRef != null && paymentRef.isNotEmpty
                      ? 'Konfirmasi $paymentMethod: Ref/Pengirim "$paymentRef"'
                          '${confirmedAt != null ? ' • ${formatDateShort(confirmedAt)}' : ''}'
                      : 'Customer sudah menekan konfirmasi pembayaran $paymentMethod. Silakan cek mutasi masuk lalu Terima atau Tolak.',
                  style: TextStyle(color: payColor, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (needsDecision) ...[
                  ElevatedButton.icon(
                    onPressed: _isUpdating ? null : () => _confirmApprove(o),
                    icon: const Icon(Icons.check_circle_outline, size: 17),
                    label: const Text('Terima / Accept'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.success,
                      foregroundColor: Colors.white,
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _isUpdating ? null : () => _confirmReject(o),
                    icon: const Icon(Icons.cancel_outlined, size: 17, color: Colors.redAccent),
                    label: const Text('Tolak', style: TextStyle(color: Colors.redAccent)),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Colors.redAccent),
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                ],
                if (o['payment_proof_image'] != null && '${o['payment_proof_image']}'.isNotEmpty)
                  OutlinedButton.icon(
                    onPressed: () => showPaymentProofDialog(
                      context,
                      dataUrl: o['payment_proof_image'] as String?,
                      title: 'Bukti Transfer ${o['order_number']}',
                      reference: paymentRef,
                    ),
                    icon: const Icon(Icons.image_outlined, size: 16),
                    label: const Text('Lihat Bukti Transfer'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                if (status == 'paid' || status == 'processing' || status == 'shipped')
                  OutlinedButton.icon(
                    onPressed: _isUpdating ? null : () => _inputResiAndShip(o),
                    icon: const Icon(Icons.local_shipping_outlined, size: 16, color: Colors.lightBlueAccent),
                    label: Text(
                      o['tracking_number'] != null && '${o['tracking_number']}'.isNotEmpty
                          ? 'Update Resi'
                          : 'Input Resi & Kirim',
                    ),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 38),
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    ),
                  ),
                OutlinedButton.icon(
                  onPressed: _isUpdating ? null : () => _editStatus(o),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Ubah Status'),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 38),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                ),
              ],
            ),
            Theme(
              data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
              child: ExpansionTile(
                tilePadding: EdgeInsets.zero,
                childrenPadding: const EdgeInsets.only(top: 4),
                title: const Text(
                  'Detail Item & Pengiriman',
                  style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary, fontWeight: FontWeight.w600),
                ),
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ...items.map((it) {
                          final line = it as Map<String, dynamic>;
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 4),
                            child: Text(
                              '• ${line['quantity']}× ${line['product_name']} (${formatRupiah(((line['subtotal'] as num?) ?? 0).toDouble())})',
                              style: const TextStyle(fontSize: 12.5),
                            ),
                          );
                        }),
                        if (o['shipping_address'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Kirim ke: ${o['shipping_address']}, ${o['shipping_city'] ?? ''}, ${o['shipping_province'] ?? ''} ${o['shipping_postal_code'] ?? ''}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ),
                        if (o['shipping_courier'] != null || o['tracking_number'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: Text(
                              'Kurir: ${o['shipping_courier'] ?? '-'} ${o['shipping_service'] ?? ''}'
                              '${o['tracking_number'] != null ? ' • Resi: ${o['tracking_number']}' : ''}',
                              style: const TextStyle(color: Colors.lightBlueAccent, fontSize: 12, fontWeight: FontWeight.w600),
                            ),
                          ),
                        if (o['coupon_code'] != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Voucher: ${o['coupon_code']} (-${formatRupiah(((o['discount_amount'] as num?) ?? 0).toDouble())})',
                              style: const TextStyle(color: AppColors.success, fontSize: 12),
                            ),
                          ),
                        if (o['notes'] != null && '${o['notes']}'.trim().isNotEmpty)
                          Padding(
                            padding: const EdgeInsets.only(top: 4),
                            child: Text(
                              'Catatan: ${o['notes']}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  final String label;
  final Color color;

  const _StatusPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.w700),
      ),
    );
  }
}
