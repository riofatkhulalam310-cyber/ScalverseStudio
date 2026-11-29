import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/rental_model.dart';
import '../customer/qris_payment_screen.dart';

class MyRentalsScreen extends StatefulWidget {
  final AppServices services;

  const MyRentalsScreen({super.key, required this.services});

  @override
  State<MyRentalsScreen> createState() => _MyRentalsScreenState();
}

class _MyRentalsScreenState extends State<MyRentalsScreen> {
  late Future<List<RentalBookingModel>> _future;

  @override
  void initState() {
    super.initState();
    _future = widget.services.rentalRepository.getMyBookings();
  }

  Future<void> _refresh() async {
    setState(() => _future = widget.services.rentalRepository.getMyBookings());
    await _future;
  }

  Future<void> _cancel(RentalBookingModel booking) async {
    try {
      await widget.services.rentalRepository.cancelBooking(booking.id);
      if (!mounted) return;
      _refresh();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Rental booking cancelled.')),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    }
  }

  Color _statusColor(String status) {
    return switch (status) {
      'confirmed' || 'returned' => AppColors.success,
      'active' => Colors.lightBlueAccent,
      'cancelled' => Colors.redAccent,
      _ => AppColors.warning,
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Rental Bookings'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _refresh)],
      ),
      body: FutureBuilder<List<RentalBookingModel>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent));
          }
          if (snapshot.hasError) {
            return Center(
              child: ElevatedButton(onPressed: _refresh, child: const Text('Retry')),
            );
          }

          final bookings = snapshot.data ?? const [];
          if (bookings.isEmpty) {
            return const Center(
              child: Text('No rental bookings yet.', style: TextStyle(color: AppColors.textSecondary)),
            );
          }

          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              padding: const EdgeInsets.all(16),
              itemCount: bookings.length,
              separatorBuilder: (_, _) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final b = bookings[index];
                final color = _statusColor(b.status);
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                b.itemName ?? b.bookingNumber,
                                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: color.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(4),
                                border: Border.all(color: color),
                              ),
                              child: Text(
                                b.status.toUpperCase(),
                                style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Booking #${b.bookingNumber} • ${b.quantity} unit(s)',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Period: ${formatDateShort(b.startDate)} → ${formatDateShort(b.endDate)} (${b.durationDays} days)',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Payment: ${b.paymentStatus.replaceAll('_', ' ').toUpperCase()}',
                          style: TextStyle(
                            color: b.paymentStatus == 'paid' ? AppColors.success : AppColors.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Text(
                              'Total: ${formatRupiah(b.totalCost)}',
                              style: const TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.w800),
                            ),
                            if (b.paymentStatus == 'pending' && b.status != 'cancelled')
                              OutlinedButton.icon(
                                onPressed: () async {
                                  await Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => QrisPaymentScreen(
                                        services: widget.services,
                                        referenceId: b.id,
                                        referenceNumber: b.bookingNumber,
                                        amount: b.totalCost,
                                        isRental: true,
                                        initialPaymentStatus: b.paymentStatus,
                                      ),
                                    ),
                                  );
                                  if (mounted) _refresh();
                                },
                                icon: const Icon(Icons.qr_code_2, size: 16),
                                label: const Text('Pay QRIS', style: TextStyle(fontSize: 12)),
                              ),
                            if (b.status == 'pending')
                              TextButton(
                                onPressed: () => _cancel(b),
                                child: const Text('Cancel', style: TextStyle(color: Colors.redAccent)),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
