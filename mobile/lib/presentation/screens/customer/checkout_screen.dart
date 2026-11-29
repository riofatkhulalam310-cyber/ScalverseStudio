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

  String _paymentMethod = 'qris';
  bool _isSubmitting = false;
  OrderModel? _confirmedOrder;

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
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    _cityCtrl.dispose();
    _provinceCtrl.dispose();
    _postalCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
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
        notes: _notesCtrl.text.trim(),
      );
      widget.services.cartCount.value = 0;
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
                    decoration: const InputDecoration(labelText: 'Province'),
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
                const Text('Total Payment', style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold)),
                Text(
                  formatRupiah(widget.cart.total),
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
