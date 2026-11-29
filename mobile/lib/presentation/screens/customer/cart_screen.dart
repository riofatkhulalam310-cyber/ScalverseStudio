import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/cart_model.dart';
import '../../widgets/scaleverse_bottom_nav.dart';
import '../../widgets/studio_artwork_box.dart';
import 'checkout_screen.dart';
import 'store_navigation.dart';

class CartScreen extends StatefulWidget {
  final AppServices services;

  const CartScreen({super.key, required this.services});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  CartModel? _cart;
  bool _isLoading = true;
  bool _isMutating = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final cart = await widget.services.cartRepository.getCart();
      widget.services.cartCount.value = cart.itemCount;
      if (!mounted) return;
      setState(() {
        _cart = cart;
        _isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _updateQuantity(CartLineItem item, int newQty) async {
    if (newQty < 1) return;
    setState(() => _isMutating = true);
    try {
      final updated = item.isPackage
          ? await widget.services.cartRepository.updatePackageQuantity(
              cartPackageItemId: item.id,
              quantity: newQty,
            )
          : await widget.services.cartRepository.updateProductQuantity(
              cartItemId: item.id,
              quantity: newQty,
            );
      widget.services.cartCount.value = updated.itemCount;
      if (mounted) setState(() => _cart = updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.surfaceElevated, content: Text(e.firstError)),
      );
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  Future<void> _removeItem(CartLineItem item) async {
    setState(() => _isMutating = true);
    try {
      final updated = item.isPackage
          ? await widget.services.cartRepository.removePackage(item.id)
          : await widget.services.cartRepository.removeProduct(item.id);
      widget.services.cartCount.value = updated.itemCount;
      if (mounted) setState(() => _cart = updated);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    } finally {
      if (mounted) setState(() => _isMutating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cart = _cart;
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 880;
    final pad = Responsive.pageHorizontalPadding(width);

    return Scaffold(
      appBar: AppBar(title: const Text('Shopping Cart')),
      bottomNavigationBar: width < 1040
          ? ScaleverseBottomNav(services: widget.services, currentIndex: 4)
          : null,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_error!, style: const TextStyle(color: AppColors.textSecondary)),
                      const SizedBox(height: 12),
                      SizedBox(width: 140, child: ElevatedButton(onPressed: _load, child: const Text('Retry'))),
                    ],
                  ),
                )
              : (cart == null || cart.items.isEmpty)
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.shopping_cart_outlined, size: 54, color: AppColors.textSecondary),
                            const SizedBox(height: 14),
                            const Text('Your cart is empty.', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                            const SizedBox(height: 6),
                            const Text(
                              'Explore figures, diecast, or diorama packages to build your collection.',
                              textAlign: TextAlign.center,
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                            const SizedBox(height: 20),
                            SizedBox(
                              width: 200,
                              child: ElevatedButton(
                                onPressed: () => StoreNavigator.openShop(context, widget.services),
                                child: const Text('Browse Shop'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  : SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: pad, vertical: 20),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1180),
                          child: isWide
                              ? Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(flex: 7, child: _itemsList(cart, width)),
                                    const SizedBox(width: 24),
                                    Expanded(flex: 4, child: _summaryCard(cart)),
                                  ],
                                )
                              : Column(
                                  children: [
                                    _itemsList(cart, width),
                                    const SizedBox(height: 20),
                                    _summaryCard(cart),
                                  ],
                                ),
                        ),
                      ),
                    ),
    );
  }

  Widget _itemsList(CartModel cart, double width) {
    final compact = width < 430;
    return Column(
      children: cart.items.map((item) {
        return Card(
          margin: const EdgeInsets.only(bottom: 12),
          child: Padding(
            padding: EdgeInsets.all(compact ? 10 : 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: compact ? 68 : 82,
                  height: compact ? 68 : 82,
                  child: StudioArtworkBox(
                    imageUrl: item.imageUrl,
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: item.isPackage
                                  ? AppColors.primaryAccent.withValues(alpha: 0.16)
                                  : AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              item.isPackage ? 'PACKAGE' : 'PRODUCT',
                              style: TextStyle(
                                color: item.isPackage ? AppColors.primaryAccent : AppColors.textSecondary,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          const Spacer(),
                          IconButton(
                            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                            padding: EdgeInsets.zero,
                            icon: const Icon(Icons.delete_outline, color: AppColors.textSecondary, size: 19),
                            onPressed: _isMutating ? null : () => _removeItem(item),
                            tooltip: 'Remove',
                          ),
                        ],
                      ),
                      Text(
                        item.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${formatRupiah(item.unitPrice)} • Stock: ${item.availableStock}',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          Container(
                            decoration: BoxDecoration(
                              color: AppColors.secondaryBackground,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(color: AppColors.borderSubtle),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.remove, size: 16),
                                  onPressed: _isMutating || item.quantity <= 1
                                      ? null
                                      : () => _updateQuantity(item, item.quantity - 1),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 8),
                                  child: Text('${item.quantity}', style: const TextStyle(fontWeight: FontWeight.bold)),
                                ),
                                IconButton(
                                  constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                                  padding: EdgeInsets.zero,
                                  icon: const Icon(Icons.add, size: 16),
                                  onPressed: _isMutating || item.quantity >= item.availableStock
                                      ? null
                                      : () => _updateQuantity(item, item.quantity + 1),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatRupiah(item.subtotal),
                            style: const TextStyle(
                              color: AppColors.primaryAccent,
                              fontWeight: FontWeight.w800,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _summaryCard(CartModel cart) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Order Summary', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800)),
            const Divider(height: 24, color: AppColors.borderSubtle),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Items (${cart.itemCount})', style: const TextStyle(color: AppColors.textSecondary)),
                Text(formatRupiah(cart.subtotal), style: const TextStyle(fontWeight: FontWeight.w600)),
              ],
            ),
            const SizedBox(height: 8),
            const Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Collector Packaging', style: TextStyle(color: AppColors.textSecondary)),
                Text('Complimentary', style: TextStyle(color: AppColors.success, fontWeight: FontWeight.w600)),
              ],
            ),
            const Divider(height: 24, color: AppColors.borderSubtle),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Total', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                Text(
                  formatRupiah(cart.total),
                  style: const TextStyle(
                    color: AppColors.primaryAccent,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _isMutating
                  ? null
                  : () async {
                      final placed = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => CheckoutScreen(services: widget.services, cart: cart),
                        ),
                      );
                      if (placed == true && mounted) {
                        _load();
                      }
                    },
              child: const Text('Proceed to Checkout ->'),
            ),
          ],
        ),
      ),
    );
  }
}
