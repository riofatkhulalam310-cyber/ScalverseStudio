import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/order_model.dart';
import '../../widgets/payment_proof_viewer.dart';
import 'qris_payment_screen.dart';

class OrderHistoryScreen extends StatefulWidget {
  final AppServices services;

  const OrderHistoryScreen({super.key, required this.services});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  late Future<List<OrderModel>> _ordersFuture;

  @override
  void initState() {
    super.initState();
    _ordersFuture = widget.services.orderRepository.getOrders();
  }

  Future<void> _refresh() async {
    setState(() => _ordersFuture = widget.services.orderRepository.getOrders());
    await _ordersFuture;
  }

  Color _statusColor(String status) {
    return switch (status) {
      'completed' || 'paid' => AppColors.success,
      'processing' || 'shipped' || 'awaiting_verification' => Colors.lightBlueAccent,
      'cancelled' || 'failed' => Colors.redAccent,
      _ => AppColors.warning,
    };
  }

  String _paymentBannerText(OrderModel order) {
    if (order.status == 'cancelled' || order.paymentStatus == 'failed') {
      return 'Pesanan dibatalkan / pembayaran ditolak oleh admin.';
    }
    if (order.paymentStatus == 'paid') {
      return 'Pembayaran sudah diterima & disetujui admin. Pesanan sedang diproses.';
    }
    if (order.paymentStatus == 'awaiting_verification') {
      return 'Konfirmasi pembayaran terkirim. Sedang menunggu persetujuan admin untuk memastikan dana masuk.';
    }
    return 'Menunggu pembayaran QRIS & persetujuan admin.';
  }

  Color _paymentBannerColor(OrderModel order) {
    if (order.status == 'cancelled' || order.paymentStatus == 'failed') {
      return Colors.redAccent;
    }
    if (order.paymentStatus == 'paid') {
      return AppColors.success;
    }
    return AppColors.warning;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Order History'),
        actions: [
          IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh),
        ],
      ),
      body: FutureBuilder<List<OrderModel>>(
        future: _ordersFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent));
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Unable to load orders.', style: TextStyle(color: AppColors.textSecondary)),
                  const SizedBox(height: 12),
                  SizedBox(width: 140, child: ElevatedButton(onPressed: _refresh, child: const Text('Retry'))),
                ],
              ),
            );
          }

          final orders = snapshot.data ?? const [];
          if (orders.isEmpty) {
            return const Center(
              child: Text('No orders placed yet.', style: TextStyle(color: AppColors.textSecondary)),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final order = orders[index];
                final color = _statusColor(order.status);
                final canPayQris = order.paymentStatus == 'pending' && order.status != 'cancelled';

                return Card(
                  child: ExpansionTile(
                    title: Row(
                      children: [
                        Expanded(
                          child: Text(
                            order.orderNumber,
                            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: color.withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: color.withValues(alpha: 0.5)),
                          ),
                          child: Text(
                            order.status.toUpperCase(),
                            style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        '${formatRupiah(order.totalAmount)} • Payment: ${order.paymentStatus.replaceAll('_', ' ').toUpperCase()} • ${formatDateShort(order.createdAt)}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ),
                    children: [
                      const Divider(height: 1, color: AppColors.borderSubtle),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              width: double.infinity,
                              margin: const EdgeInsets.only(bottom: 12),
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                              decoration: BoxDecoration(
                                color: _paymentBannerColor(order).withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: _paymentBannerColor(order).withValues(alpha: 0.5),
                                ),
                              ),
                              child: Text(
                                _paymentBannerText(order),
                                style: TextStyle(
                                  color: _paymentBannerColor(order),
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            ...order.items.map(
                              (item) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${item.quantity}× ${item.productName} (${item.itemType.toUpperCase()})',
                                        style: const TextStyle(fontSize: 13),
                                      ),
                                    ),
                                    Text(formatRupiah(item.subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
                                  ],
                                ),
                              ),
                            ),
                            if (order.discountAmount > 0 || order.shippingCost > 0) ...[
                              const Divider(height: 16, color: AppColors.borderSubtle),
                              if (order.shippingCost > 0)
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(
                                      'Ongkir (${order.shippingCourier ?? 'Kurir'} ${order.shippingService ?? ''})',
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                                    ),
                                    Text(formatRupiah(order.shippingCost), style: const TextStyle(fontSize: 12.5)),
                                  ],
                                ),
                              if (order.discountAmount > 0)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        'Voucher ${order.couponCode ?? ''}',
                                        style: const TextStyle(color: AppColors.success, fontSize: 12.5),
                                      ),
                                      Text(
                                        '-${formatRupiah(order.discountAmount)}',
                                        style: const TextStyle(
                                          color: AppColors.success,
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                            const SizedBox(height: 12),
                            _buildTimeline(order),
                            if (order.shippingAddress != null) ...[
                              const Divider(height: 20, color: AppColors.borderSubtle),
                              Text(
                                'Ship to: ${order.customerName ?? ''} — ${order.shippingAddress}, ${order.shippingCity ?? ''}',
                                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                              ),
                            ],
                            if (order.shippingCourier != null || order.trackingNumber != null) ...[
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: AppColors.surfaceElevated,
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.borderSubtle),
                                ),
                                child: Row(
                                  children: [
                                    const Icon(Icons.local_shipping_outlined, size: 17, color: Colors.lightBlueAccent),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Kurir: ${order.shippingCourier ?? '-'} ${order.shippingService ?? ''}',
                                            style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                                          ),
                                          if (order.trackingNumber != null && order.trackingNumber!.isNotEmpty)
                                            Text(
                                              'Resi: ${order.trackingNumber}',
                                              style: const TextStyle(fontSize: 12, color: Colors.lightBlueAccent),
                                            ),
                                        ],
                                      ),
                                    ),
                                    if (order.trackingNumber != null && order.trackingNumber!.isNotEmpty)
                                      TextButton.icon(
                                        onPressed: () async {
                                          await Clipboard.setData(ClipboardData(text: order.trackingNumber!));
                                          if (!context.mounted) return;
                                          ScaffoldMessenger.of(context).showSnackBar(
                                            const SnackBar(content: Text('Nomor resi disalin ke clipboard.')),
                                          );
                                        },
                                        icon: const Icon(Icons.copy, size: 14),
                                        label: const Text('Salin Resi', style: TextStyle(fontSize: 11.5)),
                                      ),
                                  ],
                                ),
                              ),
                            ],
                            if (order.paymentProofImage != null && order.paymentProofImage!.isNotEmpty) ...[
                              const SizedBox(height: 10),
                              OutlinedButton.icon(
                                onPressed: () => showPaymentProofDialog(
                                  context,
                                  dataUrl: order.paymentProofImage,
                                  title: 'Bukti Pembayaran #${order.orderNumber}',
                                  reference: order.paymentReference,
                                ),
                                icon: const Icon(Icons.image_outlined, size: 16),
                                label: const Text('Lihat Bukti Transfer Saya'),
                              ),
                            ],
                            if (canPayQris) ...[
                              const SizedBox(height: 14),
                              ElevatedButton.icon(
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => QrisPaymentScreen(
                                        services: widget.services,
                                        referenceId: order.id,
                                        referenceNumber: order.orderNumber,
                                        amount: order.totalAmount,
                                        initialPaymentStatus: order.paymentStatus,
                                      ),
                                    ),
                                  );
                                  if (mounted) _refresh();
                                },
                                icon: const Icon(Icons.qr_code_2, size: 18),
                                label: const Text('Pay Now via QRIS'),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildTimeline(OrderModel order) {
    if (order.status == 'cancelled') {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.redAccent.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(6),
        ),
        child: const Row(
          children: [
            Icon(Icons.cancel_outlined, size: 15, color: Colors.redAccent),
            SizedBox(width: 6),
            Text('Pesanan Dibatalkan', style: TextStyle(color: Colors.redAccent, fontSize: 12, fontWeight: FontWeight.w700)),
          ],
        ),
      );
    }
    final step = switch (order.status) {
      'completed' => 3,
      'shipped' => 2,
      'processing' || 'paid' => 1,
      _ => order.paymentStatus == 'paid' ? 1 : 0,
    };
    const labels = ['Order', 'Lunas', 'Dikirim', 'Selesai'];
    return Row(
      children: List.generate(labels.length, (i) {
        final active = i <= step;
        return Expanded(
          child: Column(
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i == 0 ? Colors.transparent : (active ? AppColors.success : AppColors.borderSubtle),
                    ),
                  ),
                  Icon(
                    active ? Icons.check_circle : Icons.radio_button_unchecked,
                    size: 15,
                    color: active ? AppColors.success : AppColors.textSecondary,
                  ),
                  Expanded(
                    child: Container(
                      height: 2,
                      color: i == labels.length - 1
                          ? Colors.transparent
                          : (i < step ? AppColors.success : AppColors.borderSubtle),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                labels[i],
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.normal,
                  color: active ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
            ],
          ),
        );
      }),
    );
  }
}
