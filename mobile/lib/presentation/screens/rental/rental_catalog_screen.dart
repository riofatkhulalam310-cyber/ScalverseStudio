import 'package:flutter/material.dart';
import '../../../core/services/app_services.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/models/rental_model.dart';
import '../../widgets/floating_whatsapp_button.dart';
import '../../widgets/scaleverse_bottom_nav.dart';
import '../../widgets/studio_artwork_box.dart';
import '../customer/store_navigation.dart';

class RentalCatalogScreen extends StatefulWidget {
  final AppServices services;

  const RentalCatalogScreen({super.key, required this.services});

  @override
  State<RentalCatalogScreen> createState() => _RentalCatalogScreenState();
}

class _RentalCatalogScreenState extends State<RentalCatalogScreen> {
  final _searchCtrl = TextEditingController();
  List<RentalItemModel> _items = [];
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
      final list = await widget.services.rentalRepository.getRentals(
        search: _searchCtrl.text.trim(),
      );
      if (!mounted) return;
      setState(() {
        _items = list;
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

    return Scaffold(
      appBar: AppBar(
        title: const Text('Miniature Rentals'),
        actions: [
          TextButton.icon(
            onPressed: () => StoreNavigator.openMyRentals(context, widget.services),
            icon: const Icon(Icons.history_outlined, color: AppColors.primaryAccent, size: 18),
            label: const Text('My Rentals', style: TextStyle(color: AppColors.primaryAccent)),
          ),
          const SizedBox(width: 8),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Padding(
            padding: EdgeInsets.fromLTRB(pad, 0, pad, 12),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _load(),
              decoration: const InputDecoration(
                hintText: 'Search statues, mecha, or studio dioramas for rent...',
                prefixIcon: Icon(Icons.search, size: 20),
                contentPadding: EdgeInsets.symmetric(vertical: 10),
              ),
            ),
          ),
        ),
      ),
      bottomNavigationBar: width < 1040
          ? ScaleverseBottomNav(services: widget.services, currentIndex: 3)
          : null,
      floatingActionButton: const FloatingWhatsAppButton(),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          : _error != null
              ? Center(child: Text(_error!, style: const TextStyle(color: AppColors.textSecondary)))
              : _items.isEmpty
                  ? const Center(
                      child: Text('No rental miniatures available.', style: TextStyle(color: AppColors.textSecondary)),
                    )
                  : GridView.builder(
                      padding: EdgeInsets.fromLTRB(pad, 14, pad, 88),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: cols,
                        crossAxisSpacing: 14,
                        mainAxisSpacing: 14,
                        childAspectRatio: cols == 1 ? 1.15 : 0.90,
                      ),
                      itemCount: _items.length,
                      itemBuilder: (context, index) {
                        final item = _items[index];
                        return InkWell(
                          onTap: () => StoreNavigator.openRentalDetail(context, widget.services, item.slug),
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
                                        imageUrl: item.imageUrl,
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
                                            border: Border.all(color: AppColors.borderSubtle),
                                          ),
                                          child: Text(
                                            '${item.availableUnitsToday}/${item.totalUnits} UNITS TODAY',
                                            style: const TextStyle(
                                              color: AppColors.textPrimary,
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
                                        item.scale ?? 'Studio Piece',
                                        style: const TextStyle(
                                          color: AppColors.primaryAccent,
                                          fontSize: 10.5,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        item.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                                      ),
                                      const SizedBox(height: 8),
                                      Text(
                                        '${formatRupiah(item.dailyRate)} / day',
                                        style: const TextStyle(
                                          color: AppColors.primaryAccent,
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                      Text(
                                        'Refundable deposit: ${formatRupiah(item.depositAmount)}',
                                        style: const TextStyle(color: AppColors.textSecondary, fontSize: 11.5),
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
