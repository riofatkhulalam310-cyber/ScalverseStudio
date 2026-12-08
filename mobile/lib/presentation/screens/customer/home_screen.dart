import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/package_model.dart';
import '../../../data/models/product_model.dart';
import '../../../data/models/rental_model.dart';
import '../../../data/repositories/product_repository.dart';
import '../../../data/repositories/recommendation_repository.dart';
import '../../widgets/floating_whatsapp_button.dart';
import '../../widgets/product_card.dart';
import '../../widgets/scaleverse_bottom_nav.dart';
import '../../widgets/scaleverse_footer.dart';
import '../../widgets/scaleverse_navbar.dart';
import '../../widgets/scaleverse_wordmark.dart';
import '../../widgets/studio_artwork_box.dart';
import 'store_navigation.dart';

class HomeScreen extends StatefulWidget {
  final AppServices services;

  const HomeScreen({super.key, required this.services});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _scrollController = ScrollController();
  final _fypSearchCtrl = TextEditingController();
  final _aboutKey = GlobalKey();
  final _footerKey = GlobalKey();

  HomeFeedData? _homeData;
  FypFeedResult? _fypFeed;
  List<ProductModel> _fypProducts = [];
  int _fypPage = 1;
  bool _fypLoading = false;
  bool _isLoading = true;
  String? _error;
  int _heroIndex = 0;
  int _collectionTab = 0;

  static const _heroSlides = [
    (
      eyebrow: 'WELCOME TO SCALEVERSE STUDIO',
      line1: 'Your Ultimate',
      accent: 'Anime Figure',
      line2: 'Store',
      subtitle:
          'Discover premium anime figures, diecast models, custom dioramas, and collector rentals in one place.',
      image: '/images/scaleverse/hero_anime_banner.jpg',
    ),
    (
      eyebrow: 'CURATED DIORAMA BUNDLES',
      line1: 'Character &',
      accent: 'Diorama Set',
      line2: 'Editions',
      subtitle:
          'Ready-stock and limited pre-order studio bundles crafted with LED-lit architectural environments.',
      image: '/images/scaleverse/diorama_package.jpg',
    ),
    (
      eyebrow: 'STUDIO SHOWCASE RENTALS',
      line1: 'Rent Museum',
      accent: 'Scale Statues',
      line2: 'On Demand',
      subtitle:
          'Flexible daily miniature and diorama rentals for photography, conventions, and collector showcases.',
      image: '/images/scaleverse/rental_miniature.jpg',
    ),
  ];

  @override
  void initState() {
    super.initState();
    widget.services.fypVersion.addListener(_onFypVersionChanged);
    _loadData();
  }

  @override
  void dispose() {
    widget.services.fypVersion.removeListener(_onFypVersionChanged);
    _fypSearchCtrl.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _onFypVersionChanged() {
    if (mounted) _loadFyp(reset: true);
  }

  Future<void> _loadFyp({bool reset = true}) async {
    final nextPage = reset ? 1 : _fypPage + 1;
    if (mounted) setState(() => _fypLoading = true);
    try {
      final res = await widget.services.recommendationRepository.getFypFeed(
        page: nextPage,
        limit: 8,
      );
      if (!mounted) return;
      setState(() {
        _fypFeed = res;
        _fypPage = res.currentPage;
        _fypProducts = reset ? res.products : [..._fypProducts, ...res.products];
        _fypLoading = false;
      });
    } catch (_) {
      if (mounted) setState(() => _fypLoading = false);
    }
  }

  Future<void> _triggerFypSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return;
    _fypSearchCtrl.text = q;
    await widget.services.recommendationRepository.trackInteraction(
      eventType: 'search',
      searchQuery: q,
    );
    await _loadFyp(reset: true);
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final feed = await widget.services.productRepository.getHome();
      if (!mounted) return;
      setState(() {
        _homeData = feed;
        _isLoading = false;
      });
      await _loadFyp(reset: true);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  void _scrollTo(GlobalKey key) {
    final ctx = key.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.services;
    final width = MediaQuery.sizeOf(context).width;
    final showBottomNav = width < 1040;
    final categories = _homeData?.categories ?? const <CategoryModel>[];

    return Scaffold(
      drawer: _buildMobileDrawer(context, categories),
      appBar: ScaleverseNavbar(
        services: s,
        activeSection: NavSection.home,
        categories: categories,
        onGoHome: () => _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        ),
        onOpenShop: (q) => StoreNavigator.openShop(context, s, search: q),
        onOpenRentals: () => StoreNavigator.openRentals(context, s),
        onOpenPackages: () => StoreNavigator.openPackages(context, s),
        onOpenCart: () => StoreNavigator.openCart(context, s),
        onOpenOrders: () => StoreNavigator.openOrders(context, s),
        onOpenMyRentals: () => StoreNavigator.openMyRentals(context, s),
        onOpenAuth: () => StoreNavigator.openAuth(context, s),
        onOpenAdmin: () => StoreNavigator.openAdmin(context, s),
        onAboutTap: () => _scrollTo(_aboutKey),
        onContactTap: () => _scrollTo(_footerKey),
      ),
      bottomNavigationBar:
          showBottomNav ? ScaleverseBottomNav(services: s, currentIndex: 0) : null,
      floatingActionButton: const FloatingWhatsAppButton(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          : _error != null
              ? _buildError()
              : RefreshIndicator(
                  color: AppColors.primaryAccent,
                  backgroundColor: AppColors.surface,
                  onRefresh: _loadData,
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildContainer(child: _buildHeroAndFeatures(context)),
                        _buildContainer(child: _buildBenefitsBar(context)),
                        _buildContainer(child: _buildForYouSection(context)),
                        _buildContainer(child: _buildFeaturedAndPromoRow(context)),
                        _buildContainer(child: _buildNewAndPopularSection(context)),
                        _buildContainer(child: _buildCategoriesSection(context)),
                        _buildContainer(child: _buildRentalSpotlight(context)),
                        _buildContainer(child: _buildPackagesSpotlight(context)),
                        _buildContainer(key: _aboutKey, child: _buildTrustedFansBar(context)),
                        Container(
                          key: _footerKey,
                          child: ScaleverseFooter(
                            onShopTap: () => StoreNavigator.openShop(context, s),
                            onRentalsTap: () => StoreNavigator.openRentals(context, s),
                            onPackagesTap: () => StoreNavigator.openPackages(context, s),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildContainer({Key? key, required Widget child}) {
    final width = MediaQuery.sizeOf(context).width;
    final horizontal = Responsive.pageHorizontalPadding(width);
    return Center(
      key: key,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 1360),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          child: child,
        ),
      ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, color: AppColors.textSecondary, size: 48),
            const SizedBox(height: 12),
            const Text(
              'Could not connect to ScaleVerse Studio API.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textSecondary),
            ),
            const SizedBox(height: 16),
            SizedBox(
              width: 160,
              child: ElevatedButton(onPressed: _loadData, child: const Text('Retry')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroAndFeatures(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1040;
    final isTablet = width >= 640 && width < 1040;
    final isCompact = width < 420;
    final slide = _heroSlides[_heroIndex];

    final heroBanner = Container(
      constraints: BoxConstraints(
        minHeight: isDesktop ? 420 : (isTablet ? 360 : 320),
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          children: [
            Positioned.fill(
              child: StudioArtworkBox(imageUrl: slide.image, fit: BoxFit.cover),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF08090B),
                      const Color(0xFF08090B).withValues(alpha: isDesktop ? 0.88 : 0.92),
                      const Color(0xFF08090B).withValues(alpha: isDesktop ? 0.32 : 0.55),
                    ],
                    stops: const [0.0, 0.52, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: EdgeInsets.all(isDesktop ? 40 : (isTablet ? 28 : 18)),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(width: 20, height: 1.5, color: AppColors.primaryAccent),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              slide.eyebrow,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.textSecondary,
                                fontSize: 10.5,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 460),
                        child: RichText(
                          text: TextSpan(
                            style: TextStyle(
                              fontSize: isDesktop ? 40 : (isTablet ? 32 : 25),
                              fontWeight: FontWeight.w900,
                              height: 1.12,
                              letterSpacing: -0.9,
                              color: AppColors.textPrimary,
                            ),
                            children: [
                              TextSpan(text: '${slide.line1}\n'),
                              TextSpan(
                                text: '${slide.accent} ',
                                style: const TextStyle(color: AppColors.primaryAccent),
                              ),
                              TextSpan(text: slide.line2),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 400),
                        child: Text(
                          slide.subtitle,
                          style: TextStyle(
                            color: AppColors.textSecondary,
                            fontSize: isCompact ? 12.5 : 13.5,
                            height: 1.5,
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Wrap(
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          ElevatedButton.icon(
                            onPressed: () {
                              if (_heroIndex == 1) {
                                StoreNavigator.openPackages(context, widget.services);
                              } else if (_heroIndex == 2) {
                                StoreNavigator.openRentals(context, widget.services);
                              } else {
                                StoreNavigator.openShop(context, widget.services);
                              }
                            },
                            icon: const Icon(Icons.shopping_bag_outlined, size: 17),
                            label: Text(_heroIndex == 2 ? 'Explore Rentals ->' : 'Shop Now ->'),
                            style: ElevatedButton.styleFrom(
                              minimumSize: Size(isCompact ? 136 : 154, 42),
                              backgroundColor: AppColors.primaryAccent,
                            ),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => StoreNavigator.openPackages(context, widget.services),
                            icon: const Icon(Icons.play_arrow_outlined, size: 18),
                            label: const Text('Explore More'),
                            style: OutlinedButton.styleFrom(
                              minimumSize: Size(isCompact ? 132 : 146, 42),
                              foregroundColor: AppColors.textPrimary,
                              backgroundColor: Colors.black.withValues(alpha: 0.45),
                              side: const BorderSide(color: AppColors.borderSubtle),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Text(
                        '0${_heroIndex + 1} ',
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 12,
                        ),
                      ),
                      const Text(
                        '/ 03',
                        style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: isCompact ? 68 : 96,
                        child: Row(
                          children: List.generate(_heroSlides.length, (i) {
                            return Expanded(
                              child: Container(
                                height: 2.5,
                                margin: const EdgeInsets.only(right: 3),
                                color: i == _heroIndex
                                    ? AppColors.primaryAccent
                                    : AppColors.borderSubtle,
                              ),
                            );
                          }),
                        ),
                      ),
                      const SizedBox(width: 10),
                      _CircleArrowButton(
                        icon: Icons.chevron_left,
                        onTap: () => setState(() => _heroIndex = (_heroIndex - 1 + 3) % 3),
                      ),
                      const SizedBox(width: 6),
                      _CircleArrowButton(
                        icon: Icons.chevron_right,
                        onTap: () => setState(() => _heroIndex = (_heroIndex + 1) % 3),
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

    final featureItems = [
      _FeatureSideCard(
        icon: Icons.workspace_premium_outlined,
        title: 'Premium Quality',
        subtitle: 'Authentic, licensed figures & studio pieces.',
        imageUrl: '/images/scaleverse/community_promo.jpg',
        compact: !isDesktop,
        onTap: () => StoreNavigator.openShop(context, widget.services),
      ),
      _FeatureSideCard(
        icon: Icons.inventory_2_outlined,
        title: 'Safe Packaging',
        subtitle: 'Double-walled box & collector protection.',
        imageUrl: '/images/scaleverse/diorama_package.jpg',
        compact: !isDesktop,
        onTap: () => StoreNavigator.openPackages(context, widget.services),
      ),
      _FeatureSideCard(
        icon: Icons.headset_mic_outlined,
        title: '24/7 Support',
        subtitle: 'Direct concierge via WhatsApp.',
        imageUrl: '/images/scaleverse/rental_miniature.jpg',
        compact: !isDesktop,
        onTap: () => launchUrl(AppConfig.whatsappUri(), mode: LaunchMode.externalApplication),
      ),
    ];

    Widget sideCards;
    if (isDesktop) {
      sideCards = Column(
        children: [
          featureItems[0],
          const SizedBox(height: 12),
          featureItems[1],
          const SizedBox(height: 12),
          featureItems[2],
        ],
      );
    } else if (isTablet) {
      sideCards = Row(
        children: [
          Expanded(child: featureItems[0]),
          const SizedBox(width: 12),
          Expanded(child: featureItems[1]),
          const SizedBox(width: 12),
          Expanded(child: featureItems[2]),
        ],
      );
    } else {
      sideCards = Column(
        children: [
          featureItems[0],
          const SizedBox(height: 10),
          featureItems[1],
          const SizedBox(height: 10),
          featureItems[2],
        ],
      );
    }

    return Padding(
      padding: EdgeInsets.only(top: isDesktop ? 22 : 14),
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(flex: 73, child: heroBanner),
                const SizedBox(width: 16),
                Expanded(flex: 27, child: sideCards),
              ],
            )
          : Column(
              children: [
                heroBanner,
                const SizedBox(height: 14),
                sideCards,
              ],
            ),
    );
  }

  Widget _buildBenefitsBar(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isWide = width >= 860;
    const benefits = [
      (icon: Icons.local_shipping_outlined, title: 'Fast Delivery', sub: 'Across Indonesia'),
      (icon: Icons.verified_user_outlined, title: 'Secure Payment', sub: 'Multiple Methods'),
      (icon: Icons.replay_outlined, title: 'Easy Returns', sub: 'No Hassle'),
      (icon: Icons.star_border, title: 'Trusted by Collectors', sub: '100% Satisfaction'),
    ];

    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: EdgeInsets.symmetric(horizontal: isWide ? 20 : 14, vertical: isWide ? 18 : 14),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: isWide
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: benefits
                  .map((b) => Expanded(child: _BenefitTile(icon: b.icon, title: b.title, sub: b.sub)))
                  .toList(),
            )
          : GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 8,
              crossAxisSpacing: 12,
              childAspectRatio: width >= 640 ? 3.8 : 2.35,
              children: benefits
                  .map((b) => _BenefitTile(icon: b.icon, title: b.title, sub: b.sub))
                  .toList(),
            ),
    );
  }

  String _matchReasonLabel(ProductModel p) {
    if (p.blendBucket == 'complementary') return 'Pelengkap';
    if (p.blendBucket == 'discovery' && p.matchReason == 'global_discovery') {
      return 'Eksplorasi';
    }
    return switch (p.matchReason) {
      'recent_purchase_category' => 'Mirip Belian',
      'recent_cart_interest' => 'Minat Cart',
      'recent_search_match' => 'Cocok Cari',
      'recent_view_similarity' => 'Sesuai Dilihat',
      _ => 'Trending',
    };
  }

  Widget _buildForYouSection(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cols = Responsive.productGridColumns(width);
    final ratio = Responsive.productCardAspectRatio(width);
    final intent = _fypFeed?.dominantIntent;
    final fallbackItems = (_homeData?.popularProducts ?? []).take(8).toList();
    final items = _fypProducts.isNotEmpty ? _fypProducts : fallbackItems;
    final hasMore = _fypFeed != null && _fypPage < _fypFeed!.lastPage;

    final subtitleText = (intent != null && !intent.isColdStart)
        ? 'Dipersonalisasi untuk ${intent.category ?? 'Minatmu'}'
            '${intent.lastKeywords.isNotEmpty ? ' • Kata kunci: ${intent.lastKeywords.take(3).join(', ')}' : ''}'
        : 'Rekomendasi terlaris saat ini — cari atau klik produk untuk menyesuaikan feed FYP';

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.auto_awesome, color: AppColors.primaryAccent, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'For You (FYP)',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
                ),
              ),
              if (_fypLoading)
                const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.primaryAccent),
                ),
              const SizedBox(width: 8),
              TextButton(
                onPressed: () => _loadFyp(reset: true),
                child: const Text('Segarkan'),
              ),
            ],
          ),
          Text(
            subtitleText,
            style: const TextStyle(color: AppColors.textSecondary, fontSize: 12.5),
          ),
          const SizedBox(height: 12),
          ResponsiveRowOrColumn(
            breakpoint: 640,
            flexes: const [3, 2],
            children: [
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _fypSearchCtrl,
                      onSubmitted: _triggerFypSearch,
                      decoration: const InputDecoration(
                        hintText: 'Cari untuk personalisasi FYP (misal: gundam, diorama, naruto)...',
                        prefixIcon: Icon(Icons.search, size: 18),
                        contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SizedBox(
                    height: 44,
                    child: ElevatedButton(
                      onPressed: () => _triggerFypSearch(_fypSearchCtrl.text),
                      style: ElevatedButton.styleFrom(minimumSize: const Size(74, 44)),
                      child: const Text('Cari'),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: ['gundam', 'diorama', 'naruto', 'nendoroid']
                    .map(
                      (kw) => ActionChip(
                        label: Text('#$kw', style: const TextStyle(fontSize: 11.5)),
                        backgroundColor: AppColors.surfaceElevated,
                        side: const BorderSide(color: AppColors.borderSubtle),
                        onPressed: () => _triggerFypSearch(kw),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (items.isNotEmpty)
            ValueListenableBuilder<Set<int>>(
              valueListenable: widget.services.wishlistIds,
              builder: (context, wishlistIds, _) {
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: ratio,
                  ),
                  itemCount: items.length,
                  itemBuilder: (context, i) {
                    final p = items[i];
                    return ProductCard(
                      product: p,
                      badgeLabel: _matchReasonLabel(p),
                      isWishlisted: wishlistIds.contains(p.id),
                      onTap: () => StoreNavigator.openProduct(context, widget.services, p.slug),
                      onAddToCart: () => StoreNavigator.quickAddProduct(context, widget.services, p),
                      onToggleWishlist: () =>
                          StoreNavigator.toggleWishlist(context, widget.services, p.id),
                    );
                  },
                );
              },
            ),
          if (hasMore) ...[
            const SizedBox(height: 14),
            Center(
              child: OutlinedButton.icon(
                onPressed: _fypLoading ? null : () => _loadFyp(reset: false),
                icon: const Icon(Icons.expand_more, size: 18),
                label: Text(_fypLoading ? 'Memuat...' : 'Muat Lebih Banyak Rekomendasi'),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFeaturedAndPromoRow(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final isDesktop = width >= 1060;
    final cols = Responsive.productGridColumns(width);
    final ratio = Responsive.productCardAspectRatio(width);
    final featured = (_homeData?.featuredProducts ?? []).take(4).toList();

    final featuredGrid = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
          title: 'Featured Products',
          subtitle: 'Top picks from our collection',
          actionLabel: 'View All ->',
          onAction: () => StoreNavigator.openShop(context, widget.services),
        ),
        const SizedBox(height: 16),
        ValueListenableBuilder<Set<int>>(
          valueListenable: widget.services.wishlistIds,
          builder: (context, wishlistIds, _) {
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: ratio,
              ),
              itemCount: featured.length,
              itemBuilder: (context, i) {
                final p = featured[i];
                return ProductCard(
                  product: p,
                  isWishlisted: wishlistIds.contains(p.id),
                  onTap: () => StoreNavigator.openProduct(context, widget.services, p.slug),
                  onAddToCart: () => StoreNavigator.quickAddProduct(context, widget.services, p),
                  onToggleWishlist: () =>
                      StoreNavigator.toggleWishlist(context, widget.services, p.id),
                );
              },
            );
          },
        ),
      ],
    );

    final promoBanner = Container(
      height: isDesktop ? 316 : 240,
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(9),
        child: Stack(
          fit: StackFit.expand,
          children: [
            const StudioArtworkBox(
              imageUrl: '/images/scaleverse/community_promo.jpg',
              fit: BoxFit.cover,
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft,
                    end: Alignment.centerRight,
                    colors: [
                      const Color(0xFF08090B),
                      const Color(0xFF08090B).withValues(alpha: 0.85),
                      Colors.transparent,
                    ],
                    stops: const [0.0, 0.55, 1.0],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'SCALEVERSE STUDIO',
                    style: TextStyle(
                      color: AppColors.primaryAccent,
                      fontSize: 10,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Collect\nMore Than\nJust Figures',
                    style: TextStyle(
                      color: AppColors.textPrimary,
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const SizedBox(
                    width: 190,
                    child: Text(
                      'Join our community and be part of the Scaleverse universe.',
                      style: TextStyle(color: AppColors.textSecondary, fontSize: 12, height: 1.4),
                    ),
                  ),
                  const SizedBox(height: 14),
                  ElevatedButton(
                    onPressed: () => launchUrl(
                      AppConfig.whatsappUri(
                        customMessage:
                            'Halo ScaleVerse Studio, saya ingin bergabung dengan komunitas kolektor ScaleVerse.',
                      ),
                      mode: LaunchMode.externalApplication,
                    ),
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(140, 38),
                      backgroundColor: AppColors.primaryAccent,
                    ),
                    child: const Text('Join Community ->', style: TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(top: 32),
      child: isDesktop
          ? Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(flex: 68, child: featuredGrid),
                const SizedBox(width: 16),
                Expanded(flex: 32, child: promoBanner),
              ],
            )
          : Column(
              children: [
                featuredGrid,
                const SizedBox(height: 20),
                promoBanner,
              ],
            ),
    );
  }

  Widget _buildNewAndPopularSection(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cols = Responsive.productGridColumns(width);
    final ratio = Responsive.productCardAspectRatio(width);
    final list = _collectionTab == 0
        ? (_homeData?.newArrivals ?? []).take(4).toList()
        : (_homeData?.popularProducts ?? []).take(4).toList();

    return Padding(
      padding: const EdgeInsets.only(top: 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 10,
            runSpacing: 10,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _SectionTabButton(
                    label: 'New Arrivals',
                    selected: _collectionTab == 0,
                    onTap: () => setState(() => _collectionTab = 0),
                  ),
                  _SectionTabButton(
                    label: 'Popular Collectibles',
                    selected: _collectionTab == 1,
                    onTap: () => setState(() => _collectionTab = 1),
                  ),
                ],
              ),
              TextButton(
                onPressed: () => StoreNavigator.openShop(context, widget.services),
                child: const Text('Browse All ->', style: TextStyle(color: AppColors.textSecondary)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ValueListenableBuilder<Set<int>>(
            valueListenable: widget.services.wishlistIds,
            builder: (context, wishlistIds, _) => GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: ratio,
              ),
              itemCount: list.length,
              itemBuilder: (context, i) {
                final p = list[i];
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
        ],
      ),
    );
  }

  Widget _buildCategoriesSection(BuildContext context) {
    final cats = _homeData?.categories ?? [];
    if (cats.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 36),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('Browse Categories', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: cats.map((cat) {
              return InkWell(
                onTap: () =>
                    StoreNavigator.openShop(context, widget.services, categorySlug: cat.slug),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.borderSubtle),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.layers_outlined, size: 16, color: AppColors.primaryAccent),
                      const SizedBox(width: 8),
                      Text(cat.name, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 13)),
                      if (cat.productsCount != null) ...[
                        const SizedBox(width: 6),
                        Text(
                          '(${cat.productsCount})',
                          style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildRentalSpotlight(BuildContext context) {
    final rentals = (_homeData?.featuredRentals ?? []).take(3).toList();
    if (rentals.isEmpty) return const SizedBox.shrink();
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 1040 ? 3 : (width >= 640 ? 2 : 1);

    return Padding(
      padding: const EdgeInsets.only(top: 38),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: 'Miniature Rental Studio',
            subtitle: 'Book museum-grade statues & photo dioramas by daily period',
            actionLabel: 'All Rentals ->',
            onAction: () => StoreNavigator.openRentals(context, widget.services),
          ),
          const SizedBox(height: 16),
          if (cols == 1)
            Column(
              children: rentals
                  .map((r) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SizedBox(
                          height: 134,
                          child: _RentalHomeCard(
                            item: r,
                            onTap: () => StoreNavigator.openRentalDetail(context, widget.services, r.slug),
                          ),
                        ),
                      ))
                  .toList(),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: cols == 2 ? 2.15 : 1.75,
              ),
              itemCount: rentals.length,
              itemBuilder: (context, i) => _RentalHomeCard(
                item: rentals[i],
                onTap: () => StoreNavigator.openRentalDetail(context, widget.services, rentals[i].slug),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPackagesSpotlight(BuildContext context) {
    final packages = (_homeData?.featuredPackages ?? []).take(3).toList();
    if (packages.isEmpty) return const SizedBox.shrink();
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 1040 ? 3 : (width >= 640 ? 2 : 1);

    return Padding(
      padding: const EdgeInsets.only(top: 38),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
            title: 'Character + Diorama Packages',
            subtitle: 'Curated figure + environment sets ready for display',
            actionLabel: 'View Packages ->',
            onAction: () => StoreNavigator.openPackages(context, widget.services),
          ),
          const SizedBox(height: 16),
          if (cols == 1)
            Column(
              children: packages
                  .map((pkg) => Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: SizedBox(
                          height: 142,
                          child: _PackageHomeCard(
                            pkg: pkg,
                            onTap: () =>
                                StoreNavigator.openPackageDetail(context, widget.services, pkg.slug),
                          ),
                        ),
                      ))
                  .toList(),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 14,
                mainAxisSpacing: 14,
                childAspectRatio: cols == 2 ? 2.1 : 1.7,
              ),
              itemCount: packages.length,
              itemBuilder: (context, i) => _PackageHomeCard(
                pkg: packages[i],
                onTap: () =>
                    StoreNavigator.openPackageDetail(context, widget.services, packages[i].slug),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTrustedFansBar(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 36, bottom: 32),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
      decoration: BoxDecoration(
        color: AppColors.secondaryBackground,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 12,
        children: [
          const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Trusted by Anime Fans', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              SizedBox(height: 2),
              Text(
                'Collectors, diorama builders, and anime studios across Indonesia.',
                style: TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (int i = 0; i < 4; i++)
                Transform.translate(
                  offset: Offset(-6.0 * i, 0),
                  child: CircleAvatar(
                    radius: 13,
                    backgroundColor: i == 3 ? AppColors.primaryAccent : AppColors.surfaceElevated,
                    child: Text(
                      ['R', 'K', 'A', 'S'][i],
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              const Flexible(
                child: Text(
                  '+10k Happy Collectors',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Drawer _buildMobileDrawer(BuildContext context, List<CategoryModel> categories) {
    final s = widget.services;
    final user = s.currentUser.value;
    return Drawer(
      backgroundColor: AppColors.secondaryBackground,
      child: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: ScaleverseWordmark(),
            ),
            if (user != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Text(
                  '${user.name} (${user.email})',
                  style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                ),
              ),
            const Divider(color: AppColors.borderSubtle),
            ListTile(
              leading: const Icon(Icons.home_outlined),
              title: const Text('Home'),
              onTap: () => Navigator.pop(context),
            ),
            ListTile(
              leading: const Icon(Icons.storefront_outlined),
              title: const Text('Shop Catalog'),
              onTap: () {
                Navigator.pop(context);
                StoreNavigator.openShop(context, s);
              },
            ),
            ListTile(
              leading: const Icon(Icons.layers_outlined),
              title: const Text('Packages & Dioramas'),
              onTap: () {
                Navigator.pop(context);
                StoreNavigator.openPackages(context, s);
              },
            ),
            ListTile(
              leading: const Icon(Icons.event_available_outlined),
              title: const Text('Miniature Rentals'),
              onTap: () {
                Navigator.pop(context);
                StoreNavigator.openRentals(context, s);
              },
            ),
            ListTile(
              leading: const Icon(Icons.shopping_cart_outlined),
              title: const Text('Shopping Cart'),
              onTap: () {
                Navigator.pop(context);
                StoreNavigator.openCart(context, s);
              },
            ),
            ListTile(
              leading: const Icon(Icons.receipt_long_outlined),
              title: const Text('Order History'),
              onTap: () {
                Navigator.pop(context);
                StoreNavigator.openOrders(context, s);
              },
            ),
            ListTile(
              leading: const Icon(Icons.history_toggle_off),
              title: const Text('My Rentals'),
              onTap: () {
                Navigator.pop(context);
                StoreNavigator.openMyRentals(context, s);
              },
            ),
            const Divider(color: AppColors.borderSubtle),
            if (user == null)
              ListTile(
                leading: const Icon(Icons.login, color: AppColors.primaryAccent),
                title: const Text('Sign In / Register'),
                onTap: () {
                  Navigator.pop(context);
                  StoreNavigator.openAuth(context, s);
                },
              )
            else ...[
              if (user.isAdmin)
                ListTile(
                  leading: const Icon(Icons.admin_panel_settings_outlined, color: AppColors.primaryAccent),
                  title: const Text('Admin Workspace'),
                  onTap: () {
                    Navigator.pop(context);
                    StoreNavigator.openAdmin(context, s);
                  },
                ),
              ListTile(
                leading: const Icon(Icons.logout, color: AppColors.primaryAccent),
                title: const Text('Sign Out'),
                onTap: () async {
                  Navigator.pop(context);
                  await s.logout();
                },
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  final String subtitle;
  final String actionLabel;
  final VoidCallback onAction;

  const _SectionHeader({
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(width: 28, height: 2, color: AppColors.primaryAccent),
              const SizedBox(height: 6),
              Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        TextButton(
          onPressed: onAction,
          child: Text(
            actionLabel,
            style: const TextStyle(
              color: AppColors.primaryAccent,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
      ],
    );
  }
}

class _CircleArrowButton extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  const _CircleArrowButton({required this.icon, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.black.withValues(alpha: 0.45),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Icon(icon, size: 16, color: AppColors.textPrimary),
      ),
    );
  }
}

class _FeatureSideCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final String imageUrl;
  final bool compact;
  final VoidCallback onTap;

  const _FeatureSideCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    this.compact = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        height: compact ? 104 : 132,
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(9),
          child: Stack(
            fit: StackFit.expand,
            children: [
              Positioned(
                right: 0,
                top: 0,
                bottom: 0,
                width: 110,
                child: Opacity(
                  opacity: 0.35,
                  child: StudioArtworkBox(imageUrl: imageUrl, fit: BoxFit.cover),
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: [AppColors.surface, AppColors.surface.withValues(alpha: 0.55)],
                      stops: const [0.45, 1.0],
                    ),
                  ),
                ),
              ),
              Padding(
                padding: EdgeInsets.all(compact ? 12 : 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(icon, color: AppColors.primaryAccent, size: 17),
                          const SizedBox(height: 6),
                          Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            subtitle,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Container(
                      width: 26,
                      height: 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.borderSubtle),
                      ),
                      child: const Icon(Icons.arrow_forward, size: 13, color: AppColors.textSecondary),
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

class _BenefitTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String sub;
  const _BenefitTile({required this.icon, required this.title, required this.sub});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: AppColors.textSecondary, size: 20),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
              Text(
                sub,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: AppColors.textSecondary, fontSize: 10.5),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const _SectionTabButton({required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryAccent : AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: selected ? AppColors.primaryAccent : AppColors.borderSubtle),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : AppColors.textSecondary,
            fontSize: 13,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _RentalHomeCard extends StatelessWidget {
  final RentalItemModel item;
  final VoidCallback onTap;
  const _RentalHomeCard({required this.item, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 118,
              height: double.infinity,
              child: StudioArtworkBox(
                imageUrl: item.imageUrl,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(9)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      item.scale ?? 'RENTAL UNIT',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.primaryAccent, fontSize: 10, fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${formatRupiah(item.dailyRate)} / day',
                      style: const TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.availableUnitsToday} of ${item.totalUnits} available today',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PackageHomeCard extends StatelessWidget {
  final PackageModel pkg;
  final VoidCallback onTap;
  const _PackageHomeCard({required this.pkg, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderSubtle),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 118,
              height: double.infinity,
              child: StudioArtworkBox(
                imageUrl: pkg.imageUrl,
                borderRadius: const BorderRadius.horizontal(left: Radius.circular(9)),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: pkg.isPreOrder
                            ? AppColors.warning.withValues(alpha: 0.16)
                            : AppColors.success.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        pkg.isPreOrder ? 'PRE-ORDER' : 'READY STOCK',
                        style: TextStyle(
                          color: pkg.isPreOrder ? AppColors.warning : AppColors.success,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      pkg.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${pkg.components.length} components',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatRupiah(pkg.price),
                      style: const TextStyle(color: AppColors.primaryAccent, fontWeight: FontWeight.w800, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
