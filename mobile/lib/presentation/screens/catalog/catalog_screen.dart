import 'package:flutter/material.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/product_model.dart';
import '../../widgets/floating_whatsapp_button.dart';
import '../../widgets/product_card.dart';
import '../../widgets/scaleverse_bottom_nav.dart';
import '../customer/store_navigation.dart';

class CatalogScreen extends StatefulWidget {
  final AppServices services;
  final String? initialSearch;
  final String? initialCategorySlug;

  const CatalogScreen({
    super.key,
    required this.services,
    this.initialSearch,
    this.initialCategorySlug,
  });

  @override
  State<CatalogScreen> createState() => _CatalogScreenState();
}

class _CatalogScreenState extends State<CatalogScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  List<CategoryModel> _categories = [];
  List<ProductModel> _products = [];
  String? _selectedCategorySlug;
  bool _inStockOnly = false;
  String _sort = 'newest';
  int _currentPage = 1;
  int _lastPage = 1;
  int _total = 0;
  bool _isLoading = false;
  bool _isLoadingMore = false;
  String? _error;

  static const _sortOptions = [
    ('newest', 'Newest'),
    ('popular', 'Most Popular'),
    ('price_asc', 'Price: Low to High'),
    ('price_desc', 'Price: High to Low'),
    ('name', 'Name A–Z'),
  ];

  @override
  void initState() {
    super.initState();
    if (widget.initialSearch != null) {
      _searchController.text = widget.initialSearch!;
    }
    _selectedCategorySlug = widget.initialCategorySlug;
    _loadCategories();
    _loadProducts(reset: true);
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 200 &&
        !_isLoadingMore &&
        _currentPage < _lastPage) {
      _loadMore();
    }
  }

  Future<void> _loadCategories() async {
    try {
      final cats = await widget.services.productRepository.getCategories();
      if (mounted) setState(() => _categories = cats);
    } catch (_) {}
  }

  Future<void> _loadProducts({bool reset = false}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _error = null;
        _currentPage = 1;
        _products = [];
      });
    }
    try {
      final q = _searchController.text.trim();
      if (reset && q.isNotEmpty) {
        widget.services.recommendationRepository
            .trackInteraction(eventType: 'search', searchQuery: q)
            .then((_) => widget.services.notifyFypUpdated());
      }
      final result = await widget.services.productRepository.getProducts(
        search: q,
        categorySlug: _selectedCategorySlug,
        inStockOnly: _inStockOnly,
        sort: _sort,
        page: _currentPage,
        perPage: 12,
      );
      if (!mounted) return;
      setState(() {
        _products = reset ? result.products : [..._products, ...result.products];
        _currentPage = result.currentPage;
        _lastPage = result.lastPage;
        _total = result.total;
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
          _isLoadingMore = false;
        });
      }
    }
  }

  Future<void> _loadMore() async {
    setState(() {
      _isLoadingMore = true;
      _currentPage++;
    });
    await _loadProducts();
  }

  Widget _searchField() {
    return TextField(
      controller: _searchController,
      onSubmitted: (_) => _loadProducts(reset: true),
      decoration: InputDecoration(
        hintText: 'Search anime figures, diecast, dioramas...',
        prefixIcon: const Icon(Icons.search, size: 20),
        contentPadding: const EdgeInsets.symmetric(vertical: 10),
        suffixIcon: _searchController.text.isNotEmpty
            ? IconButton(
                icon: const Icon(Icons.clear, size: 18),
                onPressed: () {
                  _searchController.clear();
                  _loadProducts(reset: true);
                },
              )
            : null,
      ),
    );
  }

  Widget _sortPopup() {
    return PopupMenuButton<String>(
      color: AppColors.surfaceElevated,
      icon: const Icon(Icons.sort, color: AppColors.textSecondary),
      onSelected: (val) {
        setState(() => _sort = val);
        _loadProducts(reset: true);
      },
      itemBuilder: (context) => _sortOptions
          .map((opt) => PopupMenuItem(
                value: opt.$1,
                child: Text(
                  opt.$2,
                  style: TextStyle(
                    color: _sort == opt.$1
                        ? AppColors.primaryAccent
                        : AppColors.textPrimary,
                  ),
                ),
              ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isMobile = width < 640;
    final cols = Responsive.productGridColumns(width);
    final ratio = Responsive.productCardAspectRatio(width);
    final pad = Responsive.pageHorizontalPadding(width);

    return Scaffold(
      appBar: AppBar(
        title: Text('Shop ($_total)'),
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
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(isMobile ? 108 : 62),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, 10),
            child: isMobile
                ? Column(
                    children: [
                      _searchField(),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          FilterChip(
                            label: const Text('In Stock Only', style: TextStyle(fontSize: 12)),
                            selected: _inStockOnly,
                            selectedColor: AppColors.primaryAccent.withValues(alpha: 0.22),
                            checkmarkColor: AppColors.primaryAccent,
                            onSelected: (v) {
                              setState(() => _inStockOnly = v);
                              _loadProducts(reset: true);
                            },
                          ),
                          const Spacer(),
                          _sortPopup(),
                        ],
                      ),
                    ],
                  )
                : Row(
                    children: [
                      Expanded(child: _searchField()),
                      const SizedBox(width: 10),
                      FilterChip(
                        label: const Text('In Stock'),
                        selected: _inStockOnly,
                        selectedColor: AppColors.primaryAccent.withValues(alpha: 0.22),
                        checkmarkColor: AppColors.primaryAccent,
                        onSelected: (v) {
                          setState(() => _inStockOnly = v);
                          _loadProducts(reset: true);
                        },
                      ),
                      const SizedBox(width: 6),
                      _sortPopup(),
                    ],
                  ),
          ),
        ),
      ),
      bottomNavigationBar: width < 1040
          ? ScaleverseBottomNav(services: widget.services, currentIndex: 1)
          : null,
      floatingActionButton: const FloatingWhatsAppButton(),
      body: Column(
        children: [
          if (_categories.isNotEmpty)
            SizedBox(
              height: 44,
              child: ListView.separated(
                padding: EdgeInsets.symmetric(horizontal: pad),
                scrollDirection: Axis.horizontal,
                itemCount: _categories.length + 1,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (context, index) {
                  if (index == 0) {
                    return _filterChip('All', _selectedCategorySlug == null, () {
                      setState(() => _selectedCategorySlug = null);
                      _loadProducts(reset: true);
                    });
                  }
                  final cat = _categories[index - 1];
                  return _filterChip(cat.name, _selectedCategorySlug == cat.slug, () {
                    setState(() => _selectedCategorySlug = cat.slug);
                    _loadProducts(reset: true);
                  });
                },
              ),
            ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
                : _error != null
                    ? Center(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(_error!, style: const TextStyle(color: AppColors.textSecondary)),
                            const SizedBox(height: 12),
                            ElevatedButton(
                              onPressed: () => _loadProducts(reset: true),
                              child: const Text('Retry'),
                            ),
                          ],
                        ),
                      )
                    : _products.isEmpty
                        ? const Center(
                            child: Text(
                              'No collectibles match your filter.',
                              style: TextStyle(color: AppColors.textSecondary),
                            ),
                          )
                        : ValueListenableBuilder<Set<int>>(
                            valueListenable: widget.services.wishlistIds,
                            builder: (context, wishlistIds, _) => GridView.builder(
                              controller: _scrollController,
                              padding: EdgeInsets.fromLTRB(pad, 14, pad, 88),
                              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: cols,
                                childAspectRatio: ratio,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                              itemCount: _products.length + (_isLoadingMore ? 1 : 0),
                              itemBuilder: (context, index) {
                                if (index >= _products.length) {
                                  return const Center(
                                    child: CircularProgressIndicator(color: AppColors.primaryAccent),
                                  );
                                }
                                final p = _products[index];
                                return ProductCard(
                                  product: p,
                                  isWishlisted: wishlistIds.contains(p.id),
                                  onTap: () => StoreNavigator.openProduct(context, widget.services, p.slug),
                                  onAddToCart: () => StoreNavigator.quickAddProduct(context, widget.services, p),
                                  onToggleWishlist: () =>
                                      StoreNavigator.toggleWishlist(context, widget.services, p.id),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Widget _filterChip(String label, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryAccent : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSelected ? AppColors.primaryAccent : AppColors.borderSubtle,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: isSelected ? Colors.white : AppColors.textSecondary,
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.normal,
          ),
        ),
      ),
    );
  }
}
