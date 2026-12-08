import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/repositories/admin_repository.dart';
import '../../widgets/payment_proof_viewer.dart';

class AdminRentalManagementScreen extends StatefulWidget {
  final AdminRepository repository;

  const AdminRentalManagementScreen({super.key, required this.repository});

  @override
  State<AdminRentalManagementScreen> createState() => _AdminRentalManagementScreenState();
}

class _AdminRentalManagementScreenState extends State<AdminRentalManagementScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabCtrl;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _bookings = [];
  String? _bookingStatusFilter;
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _tabCtrl = TabController(length: 2, vsync: this);
    _load();
  }

  @override
  void dispose() {
    _tabCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final res = await Future.wait([
        widget.repository.rentals(),
        widget.repository.rentalBookings(status: _bookingStatusFilter),
      ]);
      if (!mounted) return;
      setState(() {
        _items = AdminRepository.extractItems(res[0]);
        _bookings = AdminRepository.extractItems(res[1]);
        _isLoading = false;
        _errorMessage = null;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = e.firstError;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _errorMessage = 'Gagal memuat data rental: $e';
        });
      }
    }
  }

  Future<void> _openItemForm([Map<String, dynamic>? item]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: item?['name'] as String? ?? '');
    final skuCtrl = TextEditingController(text: item?['sku'] as String? ?? '');
    final seriesCtrl = TextEditingController(text: item?['series'] as String? ?? '');
    final scaleCtrl = TextEditingController(text: item?['scale'] as String? ?? '1/4');
    final rateCtrl = TextEditingController(text: item != null ? '${(item['daily_rate'] as num).round()}' : '');
    final depCtrl = TextEditingController(text: item != null ? '${(item['deposit_amount'] as num).round()}' : '0');
    final unitsCtrl = TextEditingController(text: '${item?['total_units'] ?? 1}');
    final imageCtrl = TextEditingController(
      text: item?['image_url'] as String? ?? '/images/scaleverse/rental_miniature.jpg',
    );
    final descCtrl = TextEditingController(text: item?['description'] as String? ?? '');
    bool isFeatured = item?['is_featured'] as bool? ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(item == null ? 'Add Rental Miniature' : 'Edit Rental Miniature'),
          content: SizedBox(
            width: 500,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Rental Miniature Name'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    ResponsiveRowOrColumn(
                      breakpoint: 440,
                      spacing: 10,
                      children: [
                        TextFormField(
                          controller: skuCtrl,
                          decoration: const InputDecoration(labelText: 'SKU'),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        TextFormField(
                          controller: scaleCtrl,
                          decoration: const InputDecoration(labelText: 'Scale'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ResponsiveRowOrColumn(
                      breakpoint: 460,
                      spacing: 10,
                      flexes: const [2, 2, 1],
                      children: [
                        TextFormField(
                          controller: rateCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Daily Rate (IDR)'),
                          validator: (v) => (double.tryParse(v ?? '') == null) ? 'Invalid' : null,
                        ),
                        TextFormField(
                          controller: depCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Deposit (IDR)'),
                          validator: (v) => (double.tryParse(v ?? '') == null) ? 'Invalid' : null,
                        ),
                        TextFormField(
                          controller: unitsCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Units'),
                          validator: (v) => (int.tryParse(v ?? '') == null) ? 'Invalid' : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: seriesCtrl,
                      decoration: const InputDecoration(labelText: 'Series'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: imageCtrl,
                      decoration: const InputDecoration(labelText: 'Image URL'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Description'),
                    ),
                    SwitchListTile(
                      title: const Text('Featured Rental'),
                      value: isFeatured,
                      onChanged: (v) => setDialogState(() => isFeatured = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final payload = {
        'name': nameCtrl.text.trim(),
        'sku': skuCtrl.text.trim(),
        'series': seriesCtrl.text.trim(),
        'scale': scaleCtrl.text.trim(),
        'daily_rate': double.parse(rateCtrl.text),
        'deposit_amount': double.parse(depCtrl.text),
        'total_units': int.parse(unitsCtrl.text),
        'image_url': imageCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'is_featured': isFeatured,
        'is_active': true,
      };
      try {
        if (item == null) {
          await widget.repository.createRental(payload);
        } else {
          await widget.repository.updateRental(item['id'] as int, payload);
        }
        if (mounted) _load();
      } on ApiException catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
      }
    }

    nameCtrl.dispose();
    skuCtrl.dispose();
    seriesCtrl.dispose();
    scaleCtrl.dispose();
    rateCtrl.dispose();
    depCtrl.dispose();
    unitsCtrl.dispose();
    imageCtrl.dispose();
    descCtrl.dispose();
  }

  Future<void> _updateBookingStatus(
    Map<String, dynamic> booking,
    String status, {
    String? paymentStatus,
  }) async {
    try {
      await widget.repository.updateRentalBookingStatus(
        booking['id'] as int,
        status: status,
        paymentStatus: paymentStatus,
      );
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rental & Booking Management'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
        bottom: TabBar(
          controller: _tabCtrl,
          indicatorColor: AppColors.primaryAccent,
          tabs: [
            Tab(text: 'Bookings (${_bookings.length})'),
            Tab(text: 'Rental Units (${_items.length})'),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openItemForm(),
        backgroundColor: AppColors.primaryAccent,
        icon: const Icon(Icons.add),
        label: const Text('Add Rental Unit'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          : _errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(_errorMessage!, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        OutlinedButton(onPressed: _load, child: const Text('Coba Lagi')),
                      ],
                    ),
                  ),
                )
              : TabBarView(
                  controller: _tabCtrl,
                  children: [
                    _buildBookingsTab(),
                    _buildItemsTab(),
                  ],
                ),
    );
  }

  Widget _buildBookingsTab() {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [null, 'pending', 'confirmed', 'active', 'returned', 'cancelled'].map((s) {
                final selected = _bookingStatusFilter == s;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text((s ?? 'all').toUpperCase(), style: const TextStyle(fontSize: 11)),
                    selected: selected,
                    onSelected: (_) {
                      setState(() => _bookingStatusFilter = s);
                      _load();
                    },
                  ),
                );
              }).toList(),
            ),
          ),
        ),
        Expanded(
          child: _bookings.isEmpty
              ? const Center(child: Text('No rental bookings.', style: TextStyle(color: AppColors.textSecondary)))
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                  itemCount: _bookings.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final b = _bookings[index];
                    final item = b['rental_item'] as Map<String, dynamic>?;
                    final status = b['status'] as String? ?? 'pending';
                    return Card(
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Expanded(
                                  child: Text(
                                    '${b['booking_number']} — ${item?['name'] ?? ''}',
                                    style: const TextStyle(fontWeight: FontWeight.w700),
                                  ),
                                ),
                                Chip(label: Text(status.toUpperCase(), style: const TextStyle(fontSize: 10))),
                              ],
                            ),
                            Text(
                              'Customer: ${b['customer_name']} (${b['customer_phone']})',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            Text(
                              '${b['start_date']} → ${b['end_date']} (${b['duration_days']}d × ${b['quantity']} unit) • Total: ${formatRupiah((b['total_cost'] as num).toDouble())}',
                              style: const TextStyle(color: AppColors.primaryAccent, fontSize: 12.5, fontWeight: FontWeight.w600),
                            ),
                            Text(
                              'Payment: ${(b['payment_status'] as String? ?? 'pending').replaceAll('_', ' ').toUpperCase()}'
                              '${b['payment_reference'] != null ? ' • Ref: ${b['payment_reference']}' : ''}',
                              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                if (b['payment_proof_image'] != null &&
                                    '${b['payment_proof_image']}'.isNotEmpty)
                                  OutlinedButton.icon(
                                    onPressed: () => showPaymentProofDialog(
                                      context,
                                      dataUrl: b['payment_proof_image'] as String?,
                                      title: 'Bukti QRIS ${b['booking_number']}',
                                      reference: b['payment_reference'] as String?,
                                    ),
                                    icon: const Icon(Icons.image_outlined, size: 16),
                                    label: const Text('Lihat Bukti Transfer'),
                                  ),
                                if ((b['payment_status'] == 'awaiting_verification' ||
                                        b['payment_status'] == 'pending') &&
                                    status != 'cancelled')
                                  ElevatedButton.icon(
                                    onPressed: () => _updateBookingStatus(
                                      b,
                                      status == 'pending' ? 'confirmed' : status,
                                      paymentStatus: 'paid',
                                    ),
                                    icon: const Icon(Icons.check_circle_outline, size: 16),
                                    label: const Text('Terima Pembayaran & Konfirmasi'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.success,
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 36),
                                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                    ),
                                  ),
                                if (status == 'pending')
                                  OutlinedButton(
                                    onPressed: () => _updateBookingStatus(b, 'confirmed'),
                                    child: const Text('Confirm'),
                                  ),
                                if (status == 'confirmed')
                                  OutlinedButton(
                                    onPressed: () => _updateBookingStatus(b, 'active'),
                                    child: const Text('Mark Active'),
                                  ),
                                if (status == 'active' || status == 'confirmed')
                                  OutlinedButton(
                                    onPressed: () => _updateBookingStatus(b, 'returned'),
                                    child: const Text('Mark Returned'),
                                  ),
                                if (status == 'pending' || status == 'confirmed')
                                  OutlinedButton(
                                    onPressed: () => _updateBookingStatus(
                                      b,
                                      'cancelled',
                                      paymentStatus: b['payment_status'] == 'paid' ? null : 'failed',
                                    ),
                                    style: OutlinedButton.styleFrom(
                                      side: const BorderSide(color: Colors.redAccent),
                                    ),
                                    child: const Text('Tolak / Cancel', style: TextStyle(color: Colors.redAccent)),
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Future<void> _deleteItem(int id) async {
    try {
      await widget.repository.deleteRental(id);
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    }
  }

  Widget _buildItemsTab() {
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
      itemCount: _items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final item = _items[index];
        return Card(
          child: ListTile(
            title: Text(item['name'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
            subtitle: Text(
              '${formatRupiah((item['daily_rate'] as num).toDouble())}/day • Deposit: ${formatRupiah((item['deposit_amount'] as num).toDouble())} • Units: ${item['available_units_today']}/${item['total_units']}',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
            ),
            trailing: Wrap(
              children: [
                IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _openItemForm(item)),
                IconButton(
                  icon: const Icon(Icons.delete_outline, color: AppColors.primaryAccent),
                  onPressed: () => _deleteItem(item['id'] as int),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
