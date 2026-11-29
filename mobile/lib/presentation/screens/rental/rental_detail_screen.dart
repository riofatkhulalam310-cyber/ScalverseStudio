import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/rental_model.dart';
import '../../widgets/studio_artwork_box.dart';
import '../customer/qris_payment_screen.dart';
import '../customer/store_navigation.dart';

class RentalDetailScreen extends StatefulWidget {
  final AppServices services;
  final String slug;

  const RentalDetailScreen({
    super.key,
    required this.services,
    required this.slug,
  });

  @override
  State<RentalDetailScreen> createState() => _RentalDetailScreenState();
}

class _RentalDetailScreenState extends State<RentalDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();

  RentalItemModel? _item;
  RentalAvailabilityResult? _availability;
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  DateTime _endDate = DateTime.now().add(const Duration(days: 3));
  int _quantity = 1;
  bool _isLoading = true;
  bool _isChecking = false;
  bool _isSubmitting = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    final user = widget.services.currentUser.value;
    if (user != null) {
      _nameCtrl.text = user.name;
      _phoneCtrl.text = user.phone ?? '';
    }
    _load();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final item = await widget.services.rentalRepository.getRental(widget.slug);
      if (!mounted) return;
      setState(() {
        _item = item;
        _isLoading = false;
      });
      await _checkAvailability();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _checkAvailability() async {
    if (_item == null) return;
    setState(() => _isChecking = true);
    try {
      final res = await widget.services.rentalRepository.checkAvailability(
        slug: _item!.slug,
        startDate: formatYmd(_startDate),
        endDate: formatYmd(_endDate),
        quantity: _quantity,
      );
      if (mounted) {
        setState(() {
          _availability = res;
          _isChecking = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _isChecking = false);
    }
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: DateTime(now.year, now.month, now.day),
      lastDate: now.add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _startDate = picked;
        if (_endDate.isBefore(_startDate)) {
          _endDate = _startDate;
        }
      });
      _checkAvailability();
    }
  }

  Future<void> _pickEndDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _endDate.isBefore(_startDate) ? _startDate : _endDate,
      firstDate: _startDate,
      lastDate: _startDate.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _endDate = picked);
      _checkAvailability();
    }
  }

  Future<void> _submitBooking() async {
    if (_item == null) return;
    if (!await StoreNavigator.ensureAuthenticated(context, widget.services)) return;
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final booking = await widget.services.rentalRepository.createBooking(
        rentalItemId: _item!.id,
        quantity: _quantity,
        startDate: formatYmd(_startDate),
        endDate: formatYmd(_endDate),
        customerName: _nameCtrl.text.trim(),
        customerPhone: _phoneCtrl.text.trim(),
        shippingAddress: _addressCtrl.text.trim(),
        notes: _notesCtrl.text.trim(),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text('Booking ${booking.bookingNumber} submitted! Scan QRIS to complete payment.'),
        ),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => QrisPaymentScreen(
            services: widget.services,
            referenceId: booking.id,
            referenceNumber: booking.bookingNumber,
            amount: booking.totalCost,
            isRental: true,
            initialPaymentStatus: booking.paymentStatus,
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.surfaceElevated, content: Text(e.firstError)),
      );
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)));
    }
    if (_error != null || _item == null) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(_error ?? 'Not found')));
    }

    final item = _item!;
    final avail = _availability;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 900;
    final pad = Responsive.pageHorizontalPadding(width);

    final leftInfo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1.15,
          child: StudioArtworkBox(
            imageUrl: item.imageUrl,
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        const SizedBox(height: 18),
        Text(item.name, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 22)),
        const SizedBox(height: 6),
        Text(
          '${item.series ?? 'ScaleVerse Rental'} • Scale ${item.scale ?? '-'} • ${item.totalUnits} total unit(s)',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 14,
          runSpacing: 6,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            Text(
              '${formatRupiah(item.dailyRate)} / day',
              style: const TextStyle(color: AppColors.primaryAccent, fontSize: 22, fontWeight: FontWeight.w900),
            ),
            Text(
              'Deposit: ${formatRupiah(item.depositAmount)}/unit',
              style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
            ),
          ],
        ),
        if (item.description != null) ...[
          const SizedBox(height: 14),
          Text(item.description!, style: const TextStyle(color: AppColors.textSecondary, height: 1.6)),
        ],
      ],
    );

    final bookingForm = Card(
      child: Padding(
        padding: EdgeInsets.all(width < 430 ? 14 : 20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Schedule Rental Booking', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 14),
              ResponsiveRowOrColumn(
                breakpoint: 440,
                spacing: 10,
                children: [
                  OutlinedButton.icon(
                    onPressed: _pickStartDate,
                    icon: const Icon(Icons.calendar_today, size: 16),
                    label: Text('Start: ${formatYmd(_startDate)}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                  OutlinedButton.icon(
                    onPressed: _pickEndDate,
                    icon: const Icon(Icons.event, size: 16),
                    label: Text('Return: ${formatYmd(_endDate)}'),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(color: AppColors.borderSubtle),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Units', style: TextStyle(color: AppColors.textSecondary)),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline),
                        onPressed: _quantity > 1
                            ? () {
                                setState(() => _quantity--);
                                _checkAvailability();
                              }
                            : null,
                      ),
                      Text('$_quantity', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      IconButton(
                        icon: const Icon(Icons.add_circle_outline),
                        onPressed: _quantity < item.totalUnits
                            ? () {
                                setState(() => _quantity++);
                                _checkAvailability();
                              }
                            : null,
                      ),
                    ],
                  ),
                ],
              ),
              const Divider(height: 22, color: AppColors.borderSubtle),
              if (_isChecking)
                const LinearProgressIndicator(color: AppColors.primaryAccent)
              else if (avail != null) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Availability', style: TextStyle(color: AppColors.textSecondary)),
                    Text(
                      avail.isAvailable
                          ? '${avail.availableUnits} unit(s) free'
                          : 'Unavailable (${avail.availableUnits} left)',
                      style: TextStyle(
                        color: avail.isAvailable ? AppColors.success : Colors.redAccent,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Rental (${avail.durationDays} days × $_quantity)',
                        style: const TextStyle(color: AppColors.textSecondary)),
                    Text(formatRupiah(avail.rentalSubtotal)),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Refundable Deposit', style: TextStyle(color: AppColors.textSecondary)),
                    Text(formatRupiah(avail.depositTotal)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Total Due', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
                    Text(
                      formatRupiah(avail.totalCost),
                      style: const TextStyle(
                        color: AppColors.primaryAccent,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ],
              const Divider(height: 24, color: AppColors.borderSubtle),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Renter / Studio Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'WhatsApp / Phone'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Delivery / Event Venue Address'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(labelText: 'Notes (event type, lighting request, etc.)'),
              ),
              const SizedBox(height: 18),
              ElevatedButton(
                onPressed: (_isSubmitting || !(avail?.isAvailable ?? true)) ? null : _submitBooking,
                child: Text(_isSubmitting ? 'Submitting Booking...' : 'Book Rental Miniature'),
              ),
            ],
          ),
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: pad, vertical: 20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1180),
              child: isWide
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 6, child: leftInfo),
                        const SizedBox(width: 28),
                        Expanded(flex: 5, child: bookingForm),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [leftInfo, const SizedBox(height: 24), bookingForm],
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
