import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/app_config.dart';
import '../../../core/network/api_client.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../data/models/product_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../../widgets/studio_artwork_box.dart';
import '../customer/store_navigation.dart';

class ProductDetailScreen extends StatefulWidget {
  final AppServices services;
  final String slug;

  const ProductDetailScreen({
    super.key,
    required this.services,
    required this.slug,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  ProductModel? _product;
  ProductReviewsSummary? _reviews;
  bool _isLoading = true;
  bool _isAdding = false;
  String? _error;
  int _selectedImageIndex = 0;
  int _quantity = 1;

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
      final product = await widget.services.productRepository.getProduct(widget.slug);
      ProductReviewsSummary? reviews;
      try {
        reviews = await widget.services.productRepository.getReviews(widget.slug);
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _product = product;
        _reviews = reviews;
        _isLoading = false;
      });
      widget.services.recommendationRepository
          .trackInteraction(
            eventType: 'view',
            productId: product.id,
            categoryId: product.categoryId,
          )
          .then((_) => widget.services.notifyFypUpdated());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _addToCart() async {
    final p = _product;
    if (p == null) return;
    if (!await StoreNavigator.ensureAuthenticated(context, widget.services)) return;

    setState(() => _isAdding = true);
    try {
      final cart = await widget.services.cartRepository.addProduct(
        productId: p.id,
        quantity: _quantity,
      );
      widget.services.cartCount.value = cart.itemCount;
      widget.services.notifyFypUpdated();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: AppColors.surfaceElevated,
          content: Text('Added $_quantity × ${p.name} to cart.'),
          action: SnackBarAction(
            label: 'CART',
            textColor: AppColors.primaryAccent,
            onPressed: () => StoreNavigator.openCart(context, widget.services),
          ),
        ),
      );
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(backgroundColor: AppColors.surfaceElevated, content: Text(e.firstError)),
      );
    } finally {
      if (mounted) setState(() => _isAdding = false);
    }
  }

  Future<void> _openWhatsApp() async {
    final msg = _product != null
        ? 'Halo ScaleVerse Studio, saya tertarik dengan produk: ${_product!.name} (${_product!.sku}). Apakah masih tersedia?'
        : null;
    await launchUrl(AppConfig.whatsappUri(customMessage: msg), mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator(color: AppColors.primaryAccent)),
      );
    }
    if (_error != null || _product == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(_error ?? 'Product not found.', style: const TextStyle(color: AppColors.textSecondary)),
              const SizedBox(height: 16),
              SizedBox(width: 140, child: ElevatedButton(onPressed: _load, child: const Text('Retry'))),
            ],
          ),
        ),
      );
    }

    final product = _product!;
    final images = product.images;
    final activeImage = images.isNotEmpty
        ? images[_selectedImageIndex.clamp(0, images.length - 1)].imageUrl
        : product.primaryImageUrl;
    final isWide = MediaQuery.sizeOf(context).width >= 880;

    final gallery = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.borderSubtle),
            ),
            child: StudioArtworkBox(
              imageUrl: activeImage,
              fit: BoxFit.cover,
              borderRadius: BorderRadius.circular(9),
            ),
          ),
        ),
        if (images.length > 1) ...[
          const SizedBox(height: 12),
          SizedBox(
            height: 72,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: images.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final selected = index == _selectedImageIndex;
                return GestureDetector(
                  onTap: () => setState(() => _selectedImageIndex = index),
                  child: Container(
                    width: 72,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: selected ? AppColors.primaryAccent : AppColors.borderSubtle,
                        width: selected ? 2 : 1,
                      ),
                    ),
                    child: StudioArtworkBox(
                      imageUrl: images[index].imageUrl,
                      borderRadius: BorderRadius.circular(7),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ],
    );

    final details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          spacing: 8,
          runSpacing: 6,
          children: [
            if (product.category != null) _badge(product.category!.name, AppColors.secondaryAccent),
            if (product.scale != null) _badge(product.scale!, AppColors.textSecondary),
            if (product.discountPercent != null)
              _badge('${product.discountPercent}% OFF', AppColors.primaryAccent),
          ],
        ),
        const SizedBox(height: 12),
        Text(product.name, style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontSize: 24)),
        if (product.series != null) ...[
          const SizedBox(height: 6),
          Text(product.series!, style: const TextStyle(color: AppColors.textSecondary, fontSize: 14)),
        ],
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              formatRupiah(product.price),
              style: const TextStyle(color: AppColors.primaryAccent, fontSize: 26, fontWeight: FontWeight.w900),
            ),
            if (product.hasDiscount) ...[
              const SizedBox(width: 10),
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  formatRupiah(product.compareAtPrice!),
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 15,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          product.stock > 0 ? '${product.stock} unit(s) ready in stock' : 'Out of Stock',
          style: TextStyle(
            color: product.stock > 0
                ? (product.isLowStock ? AppColors.warning : AppColors.success)
                : Colors.redAccent,
            fontWeight: FontWeight.w600,
            fontSize: 13,
          ),
        ),
        const Divider(height: 28, color: AppColors.borderSubtle),
        if (product.description != null) ...[
          const Text('Description', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
          const SizedBox(height: 8),
          Text(product.description!, style: const TextStyle(color: AppColors.textSecondary, height: 1.6)),
          const SizedBox(height: 20),
        ],
        _specRow('SKU', product.sku),
        if (product.manufacturer != null) _specRow('Manufacturer', product.manufacturer!),
        if (product.scale != null) _specRow('Scale', product.scale!),
        const SizedBox(height: 20),
        if (product.stock > 0) ...[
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
                      onPressed: _quantity < product.stock ? () => setState(() => _quantity++) : null,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                onPressed: (product.stock > 0 && !_isAdding) ? _addToCart : null,
                icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                label: Text(
                  _isAdding
                      ? 'Adding...'
                      : product.stock > 0
                          ? 'Add to Cart'
                          : 'Out of Stock',
                ),
              ),
            ),
            const SizedBox(width: 10),
            ValueListenableBuilder<Set<int>>(
              valueListenable: widget.services.wishlistIds,
              builder: (context, ids, _) {
                final wished = ids.contains(product.id);
                return SizedBox(
                  height: 48,
                  width: 48,
                  child: OutlinedButton(
                    onPressed: () => StoreNavigator.toggleWishlist(context, widget.services, product.id),
                    style: OutlinedButton.styleFrom(
                      padding: EdgeInsets.zero,
                      side: BorderSide(color: wished ? AppColors.primaryAccent : AppColors.borderSubtle),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: Icon(
                      wished ? Icons.favorite : Icons.favorite_border,
                      color: wished ? AppColors.primaryAccent : AppColors.textPrimary,
                    ),
                  ),
                );
              },
            ),
          ],
        ),
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: _openWhatsApp,
          icon: const Icon(Icons.chat_bubble_outline, size: 18),
          label: const Text('Ask Collector Support via WhatsApp'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(double.infinity, 46),
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.borderSubtle),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
          ),
        ),
        if (_reviews != null) ...[
          const SizedBox(height: 16),
          Row(
            children: [
              const Icon(Icons.star_rounded, color: AppColors.warning, size: 20),
              const SizedBox(width: 4),
              Text(
                _reviews!.totalReviews > 0
                    ? '${_reviews!.averageRating} (${_reviews!.totalReviews} ulasan kolektor)'
                    : 'Belum ada ulasan kolektor',
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 13, fontWeight: FontWeight.w600),
              ),
            ],
          ),
        ],
      ],
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(product.name, maxLines: 1, overflow: TextOverflow.ellipsis),
        actions: [
          ValueListenableBuilder<int>(
            valueListenable: widget.services.cartCount,
            builder: (context, count, _) => IconButton(
              icon: Badge(
                isLabelVisible: count > 0,
                label: Text('$count'),
                backgroundColor: AppColors.primaryAccent,
                child: const Icon(Icons.shopping_cart_outlined),
              ),
              onPressed: () => StoreNavigator.openCart(context, widget.services),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: isWide ? 40 : 16, vertical: 24),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1180),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                isWide
                    ? Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 5, child: gallery),
                          const SizedBox(width: 36),
                          Expanded(flex: 6, child: details),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [gallery, const SizedBox(height: 24), details],
                      ),
                const SizedBox(height: 32),
                _buildReviewsSection(product),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openWriteReviewDialog(ProductModel product) async {
    if (!await StoreNavigator.ensureAuthenticated(context, widget.services)) return;
    if (!mounted) return;
    var selectedRating = 5;
    final commentCtrl = TextEditingController();
    var submitting = false;

    await showDialog<void>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialog) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: const Text('Tulis Ulasan Produk', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
          content: SizedBox(
            width: 420,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Rating Anda:', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                const SizedBox(height: 6),
                Row(
                  children: List.generate(5, (i) {
                    final star = i + 1;
                    return IconButton(
                      onPressed: () => setDialog(() => selectedRating = star),
                      icon: Icon(
                        star <= selectedRating ? Icons.star_rounded : Icons.star_border_rounded,
                        color: AppColors.warning,
                        size: 30,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: commentCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Pengalaman Koleksi Anda (opsional)',
                    hintText: 'Contoh: Detail cat sangat rapi, packing super aman!',
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Batal')),
            ElevatedButton(
              onPressed: submitting
                  ? null
                  : () async {
                      setDialog(() => submitting = true);
                      try {
                        await widget.services.productRepository.submitReview(
                          product.id,
                          rating: selectedRating,
                          comment: commentCtrl.text,
                        );
                        if (ctx.mounted) Navigator.pop(ctx);
                        final updated = await widget.services.productRepository.getReviews(widget.slug);
                        if (!mounted) return;
                        setState(() => _reviews = updated);
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Terima kasih! Ulasan Anda berhasil ditambahkan.')),
                        );
                      } catch (e) {
                        setDialog(() => submitting = false);
                        if (ctx.mounted) {
                          ScaffoldMessenger.of(ctx).showSnackBar(SnackBar(content: Text(e.toString())));
                        }
                      }
                    },
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 40)),
              child: Text(submitting ? 'Mengirim...' : 'Kirim Ulasan'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildReviewsSection(ProductModel product) {
    final summary = _reviews;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.reviews_outlined, color: AppColors.primaryAccent, size: 20),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'Ulasan & Rating Kolektor',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: () => _openWriteReviewDialog(product),
                  icon: const Icon(Icons.rate_review_outlined, size: 16),
                  label: const Text('Tulis Ulasan'),
                ),
              ],
            ),
            const Divider(height: 22, color: AppColors.borderSubtle),
            if (summary == null || summary.reviews.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada ulasan untuk produk ini. Jadilah kolektor pertama yang memberi rating!',
                  style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                ),
              )
            else ...[
              Row(
                children: [
                  Text(
                    summary.averageRating.toStringAsFixed(1),
                    style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, color: AppColors.warning),
                  ),
                  const SizedBox(width: 10),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < summary.averageRating.round() ? Icons.star_rounded : Icons.star_border_rounded,
                            color: AppColors.warning,
                            size: 18,
                          ),
                        ),
                      ),
                      Text(
                        'Berdasarkan ${summary.totalReviews} ulasan',
                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 16),
              ...summary.reviews.map(
                (r) => Container(
                  margin: const EdgeInsets.only(bottom: 10),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(r.reviewerName, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                          if (r.isVerifiedPurchase) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                              decoration: BoxDecoration(
                                color: AppColors.success.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'Verified Buyer',
                                style: TextStyle(color: AppColors.success, fontSize: 10, fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                          const Spacer(),
                          Text(
                            formatDateShort(r.createdAt),
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: List.generate(
                          5,
                          (i) => Icon(
                            i < r.rating ? Icons.star_rounded : Icons.star_border_rounded,
                            color: AppColors.warning,
                            size: 15,
                          ),
                        ),
                      ),
                      if (r.comment != null && r.comment!.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        Text(r.comment!, style: const TextStyle(fontSize: 13, height: 1.4)),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _badge(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Text(label, style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700)),
    );
  }

  Widget _specRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          SizedBox(width: 110, child: Text(label, style: const TextStyle(color: AppColors.textSecondary, fontSize: 13))),
          Expanded(child: Text(value, style: const TextStyle(color: AppColors.textPrimary, fontSize: 13))),
        ],
      ),
    );
  }
}
