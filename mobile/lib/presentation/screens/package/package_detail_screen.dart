import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/package_model.dart';
import '../../widgets/studio_artwork_box.dart';
import '../customer/store_navigation.dart';

class PackageDetailScreen extends StatefulWidget {
  final AppServices services;
  final String slug;

  const PackageDetailScreen({
    super.key,
    required this.services,
    required this.slug,
  });

  @override
  State<PackageDetailScreen> createState() => _PackageDetailScreenState();
}

class _PackageDetailScreenState extends State<PackageDetailScreen> {
  PackageModel? _package;
  bool _isLoading = true;
  bool _isAdding = false;
  int _quantity = 1;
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
      final pkg = await widget.services.packageRepository.getPackage(widget.slug);
      if (!mounted) return;
      setState(() {
        _package = pkg;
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

  Future<void> _addToCart() async {
    final pkg = _package;
    if (pkg == null) return;
    if (!await StoreNavigator.ensureAuthenticated(context, widget.services)) return;

    setState(() => _isAdding = true);
    try {
      final cart = await widget.services.cartRepository.addPackage(
        packageId: pkg.id,
        quantity: _quantity,
      );
      widget.services.cartCount.value = cart.itemCount;
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text('Added package "${pkg.name}" to cart.'),
          action: SnackBarAction(
            label: 'CART',
            textColor: AppColors.primaryAccent,
            onPressed: () => StoreNavigator.openCart(context, widget.services),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)));
    }
    if (_error != null || _package == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(child: Text(_error ?? 'Package not found.')),
      );
    }

    final pkg = _package!;
    final isWide = MediaQuery.sizeOf(context).width >= 880;

    final imageBox = AspectRatio(
      aspectRatio: 1,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: StudioArtworkBox(
          imageUrl: pkg.imageUrl,
          borderRadius: BorderRadius.circular(9),
        ),
      ),
    );

    final infoBox = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: (pkg.isPreOrder ? AppColors.warning : AppColors.success).withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(6),
                border: Border.all(color: pkg.isPreOrder ? AppColors.warning : AppColors.success),
              ),
              child: Text(
                pkg.isPreOrder ? 'PRE-ORDER' : 'READY STOCK',
                style: TextStyle(
                  color: pkg.isPreOrder ? AppColors.warning : AppColors.success,
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            if (pkg.preorderEstimate != null)
              Chip(label: Text(pkg.preorderEstimate!, style: const TextStyle(fontSize: 11))),
          ],
        ),
        const SizedBox(height: 12),
        Text(pkg.name, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 24)),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(
              formatRupiah(pkg.price),
              style: const TextStyle(color: AppColors.primaryAccent, fontSize: 26, fontWeight: FontWeight.w900),
            ),
            if (pkg.hasDiscount) ...[
              const SizedBox(width: 10),
              Text(
                formatRupiah(pkg.compareAtPrice!),
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                  decoration: TextDecoration.lineThrough,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          '${pkg.stock} bundle(s) available • SKU: ${pkg.sku}',
          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
        ),
        if (pkg.description != null) ...[
          const SizedBox(height: 16),
          Text(pkg.description!, style: const TextStyle(color: AppColors.textSecondary, height: 1.6)),
        ],
        const Divider(height: 28, color: AppColors.borderSubtle),
        const Text('Included Bundle Components', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
        const SizedBox(height: 10),
        ...pkg.components.map(
          (c) => Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: Row(
              children: [
                const Icon(Icons.check_circle_outline, color: AppColors.primaryAccent, size: 18),
                const SizedBox(width: 10),
                Expanded(child: Text(c.componentName, style: const TextStyle(fontWeight: FontWeight.w600))),
                Text('${c.quantity}× ${c.componentType}', style: const TextStyle(color: AppColors.textSecondary, fontSize: 12)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        if (pkg.stock > 0) ...[
          Row(
            children: [
              const Text('Quantity', style: TextStyle(color: AppColors.textSecondary)),
              const SizedBox(width: 16),
              Container(
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.borderSubtle),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.remove, size: 18),
                      onPressed: _quantity > 1 ? () => setState(() => _quantity--) : null,
                    ),
                    Text('$_quantity', style: const TextStyle(fontWeight: FontWeight.bold)),
                    IconButton(
                      icon: const Icon(Icons.add, size: 18),
                      onPressed: _quantity < pkg.stock ? () => setState(() => _quantity++) : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        ElevatedButton.icon(
          onPressed: (pkg.stock > 0 && !_isAdding) ? _addToCart : null,
          icon: const Icon(Icons.shopping_cart_outlined, size: 18),
          label: Text(_isAdding ? 'Adding...' : pkg.stock > 0 ? 'Add Package to Cart' : 'Sold Out'),
        ),
      ],
    );

    return Scaffold(
      appBar: AppBar(title: Text(pkg.name, maxLines: 1, overflow: TextOverflow.ellipsis)),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isWide ? 40 : 16, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: isWide
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 5, child: imageBox),
                      const SizedBox(width: 36),
                      Expanded(flex: 6, child: infoBox),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [imageBox, const SizedBox(height: 24), infoBox],
                  ),
          ),
        ),
      ),
    );
  }
}
