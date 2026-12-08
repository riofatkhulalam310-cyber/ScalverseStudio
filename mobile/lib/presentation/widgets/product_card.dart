import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/utils/formatters.dart';
import '../../data/models/product_model.dart';
import 'studio_artwork_box.dart';

class ProductCard extends StatefulWidget {
  final ProductModel product;
  final VoidCallback? onTap;
  final VoidCallback? onAddToCart;
  final VoidCallback? onToggleWishlist;
  final bool isWishlisted;
  final String? badgeLabel;

  const ProductCard({
    super.key,
    required this.product,
    this.onTap,
    this.onAddToCart,
    this.onToggleWishlist,
    this.isWishlisted = false,
    this.badgeLabel,
  });

  @override
  State<ProductCard> createState() => _ProductCardState();
}

class _ProductCardState extends State<ProductCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final outOfStock = p.stock <= 0;

    return MouseRegion(
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: widget.onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          decoration: BoxDecoration(
            color: AppColors.surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: _hovered
                  ? AppColors.primaryAccent.withValues(alpha: 0.7)
                  : AppColors.borderSubtle,
            ),
            boxShadow: _hovered
                ? [
                    BoxShadow(
                      color: AppColors.primaryAccent.withValues(alpha: 0.12),
                      blurRadius: 16,
                      offset: const Offset(0, 6),
                    ),
                  ]
                : null,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Product Image + Wishlist + Stock Status
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    StudioArtworkBox(
                      imageUrl: p.primaryImageUrl,
                      fit: BoxFit.cover,
                      borderRadius: const BorderRadius.vertical(
                        top: Radius.circular(9),
                      ),
                    ),
                    // Subtle bottom fade
                    Positioned.fill(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(9),
                          ),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              AppColors.surface.withValues(alpha: 0.65),
                            ],
                            stops: const [0.65, 1.0],
                          ),
                        ),
                      ),
                    ),
                    // Stock / Discount Pill (top-left)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                        decoration: BoxDecoration(
                          color: outOfStock
                              ? Colors.black.withValues(alpha: 0.78)
                              : p.isLowStock
                                  ? AppColors.warning.withValues(alpha: 0.18)
                                  : Colors.black.withValues(alpha: 0.68),
                          borderRadius: BorderRadius.circular(4),
                          border: Border.all(
                            color: outOfStock
                                ? Colors.red.withValues(alpha: 0.6)
                                : p.isLowStock
                                    ? AppColors.warning.withValues(alpha: 0.7)
                                    : AppColors.borderSubtle,
                          ),
                        ),
                        child: Text(
                          outOfStock
                              ? 'SOLD OUT'
                              : p.isLowStock
                                  ? 'LOW STOCK'
                                  : 'IN STOCK',
                          style: TextStyle(
                            color: outOfStock
                                ? Colors.redAccent
                                : p.isLowStock
                                    ? AppColors.warning
                                    : AppColors.textPrimary,
                            fontSize: 9,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                    ),
                    // Optional FYP Match Badge (bottom-left)
                    if (widget.badgeLabel != null && widget.badgeLabel!.isNotEmpty)
                      Positioned(
                        bottom: 6,
                        left: 6,
                        right: 6,
                        child: Align(
                          alignment: Alignment.bottomLeft,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                            decoration: BoxDecoration(
                              color: AppColors.primaryAccent.withValues(alpha: 0.88),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: Text(
                              widget.badgeLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 9,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Wishlist Heart (top-right)
                    Positioned(
                      top: 6,
                      right: 6,
                      child: InkWell(
                        onTap: widget.onToggleWishlist,
                        borderRadius: BorderRadius.circular(20),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                            border: Border.all(color: AppColors.borderSubtle),
                          ),
                          child: Icon(
                            widget.isWishlisted
                                ? Icons.favorite
                                : Icons.favorite_border,
                            size: 16,
                            color: widget.isWishlisted
                                ? AppColors.primaryAccent
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              // Details + Price + Quick Cart Icon
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      p.series ?? p.category?.name ?? 'ScaleVerse Studio',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                formatRupiah(p.price),
                                style: const TextStyle(
                                  color: AppColors.primaryAccent,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              if (p.hasDiscount)
                                Text(
                                  formatRupiah(p.compareAtPrice!),
                                  style: const TextStyle(
                                    color: AppColors.textSecondary,
                                    fontSize: 10,
                                    decoration: TextDecoration.lineThrough,
                                  ),
                                ),
                            ],
                          ),
                        ),
                        InkWell(
                          onTap: outOfStock ? null : widget.onAddToCart,
                          borderRadius: BorderRadius.circular(6),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: outOfStock
                                  ? Colors.transparent
                                  : AppColors.surfaceElevated,
                              borderRadius: BorderRadius.circular(6),
                              border: Border.all(
                                color: _hovered && !outOfStock
                                    ? AppColors.primaryAccent
                                    : AppColors.borderSubtle,
                              ),
                            ),
                            child: Icon(
                              Icons.add_shopping_cart_outlined,
                              size: 16,
                              color: outOfStock
                                  ? AppColors.textSecondary.withValues(alpha: 0.4)
                                  : AppColors.textPrimary,
                            ),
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
      ),
    );
  }
}
