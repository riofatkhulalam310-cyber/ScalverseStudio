import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/cart_model.dart';
import '../../../data/models/order_model.dart';
import 'order_history_screen.dart';
import 'qris_payment_screen.dart';

class CheckoutScreen extends StatefulWidget {
  final AppServices services;
  final CartModel cart;

  const CheckoutScreen({
    super.key,
    required this.services,
    required this.cart,
  });

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _phoneCtrl;
  final _addressCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _provinceCtrl = TextEditingController();
  final _postalCtrl = TextEditingController();
  final _notesCtrl = TextEditingController();
  final _couponCtrl = TextEditingController();

  String _paymentMethod = 'qris';
  bool _isSubmitting = false;
  OrderModel? _confirmedOrder;

  List<ShippingRateOption> _shippingRates = [];
  ShippingRateOption? _selectedShipping;
  bool _loadingShipping = false;
  Timer? _shippingDebounce;

  List<CouponPreview> _availableCoupons = [];
  CouponPreview? _appliedCoupon;
  String? _couponMessage;
  bool _couponIsError = false;
  bool _applyingCoupon = false;

  static const _paymentMethods = [
    ('qris', 'QRIS (GoPay / OVO / DANA / All Bank)'),
    ('bank_transfer', 'Bank Transfer (BCA / Mandiri)'),
    ('virtual_account', 'Virtual Account'),
    ('e_wallet', 'E-Wallet'),
    ('cod', 'Cash on Delivery'),
  ];

  @override
  void initState() {
    super.initState();
    final user = widget.services.currentUser.value;
    _nameCtrl = TextEditingController(text: user?.name ?? '');
    _emailCtrl = TextEditingController(text: user?.email ?? '');
    _phoneCtrl = TextEditingController(text: user?.phone ?? '');
    _loadInitialRatesAndCoupons();
  }

  @override
  void dispose() {
    _shippingDebounce?.cancel();
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    _postalCtrl.dispose();
    _notesCtrl.dispose();
    _couponCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialRatesAndCoupons() async {
    await Future.wait([
      _fetchShippingRates(_provinceCtrl.text.trim()),
      _fetchCoupons(),
    ]);
  }

  Future<void> _fetchShippingRates(String province) async {
    if (mounted) setState(() => _loadingShipping = true);
    try {
      final rates = await widget.services.orderRepository.getShippingRates(province: province);
      if (!mounted) return;
      ShippingRateOption? matched;
      if (_selectedShipping != null) {
        for (final r in rates) {
          if (r.courier == _selectedShipping!.courier && r.service == _selectedShipping!.service) {
            matched = r;
            break;
          }
        }
      }
      setState(() {
        _shippingRates = rates;
        _selectedShipping = matched ?? (rates.isNotEmpty ? rates.first : null);
        _loadingShipping = false;
      });
    } catch (_) {
      if (mounted) setState(() => _loadingShipping = false);
    }
  }

  Future<void> _fetchCoupons() async {
    try {
      final list = await widget.services.orderRepository.getCoupons();
      if (!mounted) return;
      setState(() => _availableCoupons = list);
    } catch (_) {}
  }

  void _onProvinceChanged(String value) {
    _shippingDebounce?.cancel();
    _shippingDebounce = Timer(const Duration(milliseconds: 450), () {
      _fetchShippingRates(value);
    });
  }

  Future<void> _applyCoupon([String? presetCode]) async {
    final code = (presetCode ?? _couponCtrl.text).trim().toUpperCase();
    if (code.isEmpty) {
      setState(() {
        _appliedCoupon = null;
        _couponMessage = null;
        _couponIsError = false;
      });
      return;
    }
    _couponCtrl.text = code;
    setState(() {
      _applyingCoupon = true;
      _couponMessage = null;
      _couponIsError = false;
    });
    try {
      final res = await widget.services.orderRepository.validateCoupon(
        code: code,
        subtotal: widget.cart.subtotal,
      );
      if (!mounted) return;
      setState(() {
        _appliedCoupon = res;
        _couponMessage = 'Voucher ${res.code} aktif (-${formatRupiah(res.discountAmount)})';
        _couponIsError = false;
        _applyingCoupon = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _appliedCoupon = null;
        _couponMessage = e.firstError;
        _couponIsError = true;
        _applyingCoupon = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _appliedCoupon = null;
        _couponMessage = 'Gagal memeriksa kode voucher.';
        _couponIsError = true;
        _applyingCoupon = false;
      });
    }
  }

  Future<void> _submitOrder() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);
    try {
      final order = await widget.services.orderRepository.checkout(
        customerName: _nameCtrl.text.trim(),
        customerEmail: _emailCtrl.text.trim(),
        customerPhone: _phoneCtrl.text.trim(),
        shippingAddress: _addressCtrl.text.trim(),
        shippingCity: _cityCtrl.text.trim(),
        shippingProvince: _provinceCtrl.text.trim(),
        shippingPostalCode: _postalCtrl.text.trim(),
        paymentMethod: _paymentMethod,
        shippingCourier: _selectedShipping?.courier,
        shippingService: _selectedShipping?.service,
        couponCode: _appliedCoupon?.code,
        notes: _notesCtrl.text.trim(),
      );
      widget.services.cartCount.value = 0;
      widget.services.refreshNotifications();
      widget.services.notifyFypUpdated();
      if (!mounted) return;
      if (order.paymentMethod == 'qris') {
        Navigator.of(context).pushReplacement(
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
        return;
      }
      setState(() {
        _confirmedOrder = order;
        _isSubmitting = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.surfaceElevated, content: Text(e.firstError)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to complete checkout.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_confirmedOrder != null) {
      return _buildSuccessView(_confirmedOrder!);
    }

    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 880;
    final pad = Responsive.pageHorizontalPadding(width);

    final formWidget = Form(
      key: _formKey,
      child: Card(
        child: Padding(
          padding: EdgeInsets.all(width < 430 ? 14 : 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Customer & Shipping Details', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
              const SizedBox(height: 16),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Full Name'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              ResponsiveRowOrColumn(
                breakpoint: 520,
                children: [
                  TextFormField(
                    controller: _emailCtrl,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(labelText: 'Email'),
                    validator: (v) => (v == null || !v.contains('@')) ? 'Valid email required' : null,
                  ),
                  TextFormField(
                    controller: _phoneCtrl,
                    keyboardType: TextInputType.phone,
                    decoration: const InputDecoration(labelText: 'Phone / WhatsApp'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ],
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _addressCtrl,
                maxLines: 2,
                decoration: const InputDecoration(labelText: 'Shipping Street Address'),
                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              ResponsiveRowOrColumn(
                breakpoint: 520,
                flexes: const [2, 2, 1],
                children: [
                  TextFormField(
                    controller: _cityCtrl,
                    decoration: const InputDecoration(labelText: 'City'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: _provinceCtrl,
                    onChanged: _onProvinceChanged,
                    decoration: const InputDecoration(
                      labelText: 'Province',
                      hintText: 'Contoh: Jawa Barat / Bali',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                  TextFormField(
                    controller: _postalCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Postal Code'),
                    validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Kurir & Ongkos Kirim', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                  if (_loadingShipping)
                    const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2)),
                ],
              ),
              const SizedBox(height: 8),
              if (_shippingRates.isEmpty && !_loadingShipping)
                const Text(
                  'Tarif pengiriman standar akan dihitung saat checkout.',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                )
              else
                Column(
                  children: _shippingRates.map((rate) {
                    final selected = _selectedShipping?.courier == rate.courier &&
                        _selectedShipping?.service == rate.service;
                    return InkWell(
                      onTap: () => setState(() => _selectedShipping = rate),
                      borderRadius: BorderRadius.circular(8),
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryAccent.withValues(alpha: 0.12)
                              : AppColors.surfaceElevated,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(
                            color: selected ? AppColors.primaryAccent : AppColors.borderSubtle,
                          ),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              selected ? Icons.radio_button_checked : Icons.radio_button_off,
                              size: 18,
                              color: selected ? AppColors.primaryAccent : AppColors.textSecondary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    rate.label,
                                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                                  ),
                                  Text(
                                    'Estimasi ${rate.estimatedDays}',
                                    style: const TextStyle(fontSize: 11.5, color: AppColors.textSecondary),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              rate.cost <= 0 ? 'Gratis' : formatRupiah(rate.cost),
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                                color: rate.cost <= 0 ? AppColors.success : AppColors.textPrimary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              const SizedBox(height: 12),
              const Text('Kode Voucher / Promo', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _couponCtrl,
                      textCapitalization: TextCapitalization.characters,
                      decoration: const InputDecoration(
                        hintText: 'Masukkan kode (contoh: SCALEVERSENEW)',
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 48,
                    child: ElevatedButton(
                      onPressed: _applyingCoupon ? null : () => _applyCoupon(),
                      style: ElevatedButton.styleFrom(minimumSize: const Size(86, 48)),
                      child: Text(_applyingCoupon ? '...' : 'Pakai'),
                    ),
                  ),
                ],
              ),
              if (_couponMessage != null) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      _couponIsError ? Icons.error_outline : Icons.check_circle_outline,
                      size: 15,
                      color: _couponIsError ? AppColors.primaryAccent : AppColors.success,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        _couponMessage!,
                        style: TextStyle(
                          fontSize: 12,
                          color: _couponIsError ? AppColors.primaryAccent : AppColors.success,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (_appliedCoupon != null)
                      TextButton(
                        onPressed: () => setState(() {
                          _couponCtrl.clear();
                          _appliedCoupon = null;
                          _couponMessage = null;
                        }),
                        child: const Text('Hapus', style: TextStyle(fontSize: 11.5)),
                      ),
                  ],
                ),
              ],
              if (_availableCoupons.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: _availableCoupons.map((c) {
                    final active = _appliedCoupon?.code == c.code;
                    return ActionChip(
                      label: Text(
                        '${c.code} • ${c.discountType == 'percent' ? '${c.discountValue.round()}%' : formatRupiah(c.discountValue)}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      backgroundColor: active
                          ? AppColors.success.withValues(alpha: 0.16)
                          : AppColors.surfaceElevated,
                      side: BorderSide(
                        color: active ? AppColors.success : AppColors.borderSubtle,
                      ),
                      onPressed: () => _applyCoupon(c.code),
                    );
                  }).toList(),
                ),
              ],
              const SizedBox(height: 16),
              const Text('Payment Method', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _paymentMethods.map((m) {
                  final selected = _paymentMethod == m.$1;
                  return ChoiceChip(
                    label: Text(m.$2),
                    selected: selected,
                    selectedColor: AppColors.primaryAccent.withValues(alpha: 0.25),
                    onSelected: (_) => setState(() => _paymentMethod = m.$1),
                  );
                }).toList(),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _notesCtrl,
                decoration: const InputDecoration(labelText: 'Order Notes (optional)'),
              ),
            ],
          ),
        ),
      ),
    );

    final summaryWidget = Card(
      child: Padding(
        padding: EdgeInsets.all(width < 430 ? 14 : 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Order Review', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const Divider(height: 24, color: AppColors.borderSubtle),
            ...widget.cart.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        '${item.quantity}× ${item.name}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(formatRupiah(item.subtotal), style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                  ],
                ),
              ),
            ),
            const Divider(height: 24, color: AppColors.borderSubtle),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Subtotal Produk', style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                Text(formatRupiah(widget.cart.subtotal), style: const TextStyle(fontSize: 13)),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  _selectedShipping != null
                      ? 'Ongkir (${_selectedShipping!.courier} ${_selectedShipping!.service})'
                      : 'Ongkos Kirim',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
                Text(
                  (_selectedShipping?.cost ?? 0) <= 0
                      ? 'Gratis'
                      : formatRupiah(_selectedShipping!.cost),
                  style: TextStyle(
                    fontSize: 13,
                    color: (_selectedShipping?.cost ?? 0) <= 0 ? AppColors.success : AppColors.textPrimary,
                  ),
                ),
              ],
            ),
            if (_appliedCoupon != null) ...[
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Diskon (${_appliedCoupon!.code})',
                      style: const TextStyle(color: AppColors.success, fontSize: 13)),
                  Text('-${formatRupiah(_appliedCoupon!.discountAmount)}',
                      style: const TextStyle(color: AppColors.success, fontSize: 13, fontWeight: FontWeight.w700)),
                ],
              ),
            ],
            const Divider(height: 20, color: AppColors.borderSubtle),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total Payment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                Text(
                  formatRupiah(
                    (widget.cart.subtotal -
                            (_appliedCoupon?.discountAmount ?? 0) +
                            (_selectedShipping?.cost ?? 0))
                        .clamp(0, double.infinity),
                  ),
                  style: const TextStyle(color: AppColors.primaryAccent, fontSize: 20, fontWeight: FontWeight.w900),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isSubmitting ? null : _submitOrder,
              child: Text(_isSubmitting ? 'Placing Order...' : 'Confirm Order'),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      appBar: AppBar(title: const Text('Checkout')),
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
                        Expanded(flex: 7, child: formWidget),
                        const SizedBox(width: 24),
                        Expanded(flex: 4, child: summaryWidget),
                      ],
                    )
                  : Column(
                      children: [
                        formWidget,
                        const SizedBox(height: 20),
                        summaryWidget,
                      ],
                    ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSuccessView(OrderModel order) {
    return Scaffold(
      appBar: AppBar(title: const Text('Order Confirmed')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: Card(
            margin: const EdgeInsets.all(24),
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle_outline, color: AppColors.success, size: 58),
                  const SizedBox(height: 16),
                  const Text(
                    'Order Placed Successfully!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Order #${order.orderNumber}',
                    style: const TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Total: ${formatRupiah(order.totalAmount)} • Status: ${order.status.toUpperCase()}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 24),
                  ElevatedButton(
                    onPressed: () {
                      Navigator.of(context).pushReplacement(
                        MaterialPageRoute(builder: (_) => OrderHistoryScreen(services: widget.services)),
                      );
                    },
                    child: const Text('View Order History'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
