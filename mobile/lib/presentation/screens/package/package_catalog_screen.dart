import 'package:flutter/material.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/package_model.dart';
import '../../widgets/floating_whatsapp_button.dart';
import '../../widgets/scaleverse_bottom_nav.dart';
import '../../widgets/studio_artwork_box.dart';
import '../customer/store_navigation.dart';

class PackageCatalogScreen extends StatefulWidget {
  final AppServices services;

  const PackageCatalogScreen({super.key, required this.services});

  @override
  State<PackageCatalogScreen> createState() => _PackageCatalogScreenState();
}

class _PackageCatalogScreenState extends State<PackageCatalogScreen> {
  final _searchCtrl = TextEditingController();
  String? _statusFilter;
  List<PackageModel> _packages = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final list = await widget.services.packageRepository.getPackages(
        search: _searchCtrl.text.trim(),
        availabilityStatus: _statusFilter,
      );
      if (!mounted) return;
      setState(() {
        _packages = list;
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

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final cols = width >= 1040 ? 3 : (width >= 600 ? 2 : 1);
    final pad = Responsive.pageHorizontalPadding(width);
    final isNarrow = width < 520;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Diorama Packages'),
        bottom: PreferredSize(
          preferredSize: Size.fromHeight(isNarrow ? 106 : 60),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, 10),
            child: ResponsiveRowOrColumn(
              breakpoint: 520,
              flexes: const [3, 1],
              children: [
                TextField(
                  controller: _searchCtrl,
                  onSubmitted: (_) => _load(),
                  decoration: const InputDecoration(
                    hintText: 'Search character + diorama bundles...',
                    prefixIcon: Icon(Icons.search, size: 20),
                    contentPadding: EdgeInsets.symmetric(vertical: 10),
                  ),
                ),
                DropdownButtonFormField<String?>(
                  initialValue: _statusFilter,
                  dropdownColor: AppColors.surfaceElevated,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  ),
                  items: const [
                    DropdownMenuItem(value: null, child: Text('All Status')),
                    DropdownMenuItem(value: 'ready_stock', child: Text('Ready Stock')),
                    DropdownMenuItem(value: 'pre_order', child: Text('Pre-Order')),
                  ],
                  onChanged: (v) {
                    setState(() => _statusFilter = v);
                    _load();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: width < 1040
          ? ScaleverseBottomNav(services: widget.services, currentIndex: 2)
          : null,
      floatingActionButton: const FloatingWhatsAppButton(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.textSecondary)))
              : _packages.isEmpty
                  ? const Center(
                      child: Text('No packages found.', style: TextStyle(color: AppColors.textSecondary)),
                    )
                  : GridView.builder(
                      padding: EdgeInsets.fromLTRB(pad, 14, pad, 88),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: cols == 1 ? 1.05 : 0.86,
                      ),
                      itemCount: _packages.length,
                      itemBuilder: (context, index) {
                        final pkg = _packages[index];
                        return InkWell(
                          onTap: () => StoreNavigator.openPackageDetail(context, widget.services, pkg.slug),
                          borderRadius: BorderRadius.circular(10),
                          child: Card(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      StudioArtworkBox(
                                        imageUrl: pkg.imageUrl,
                                        borderRadius: const BorderRadius.vertical(top: Radius.circular(9)),
                                      ),
                                      Positioned(
                                        top: 10,
                                        left: 10,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                          decoration: BoxDecoration(
                                            color: Colors.black.withValues(alpha: 0.78),
                                            borderRadius: BorderRadius.circular(4),
                                            border: Border.all(
                                              color: pkg.isPreOrder ? AppColors.warning : AppColors.success,
                                            ),
                                          ),
                                          child: Text(
                                            pkg.isPreOrder ? 'PRE-ORDER' : 'READY STOCK',
                                            style: TextStyle(
                                              color: pkg.isPreOrder ? AppColors.warning : AppColors.success,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        pkg.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${pkg.components.length} components • Stock: ${pkg.stock}',
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                                      ),
                                      const SizedBox(height: 8),
                                      Wrap(
                                        spacing: 8,
                                        crossAxisAlignment: WrapCrossAlignment.center,
                                        children: [
                                          Text(
                                            formatRupiah(pkg.price),
                                            style: const TextStyle(
                                              color: AppColors.primaryAccent,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w800,
                                            ),
                                          ),
                                          if (pkg.hasDiscount)
                                            Text(
                                              formatRupiah(pkg.compareAtPrice!),
                                              style: const TextStyle(
                                                color: AppColors.textSecondary,
                                                fontSize: 11,
                                                decoration: TextDecoration.lineThrough,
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
                      },
                    ),
    );
  }
}
