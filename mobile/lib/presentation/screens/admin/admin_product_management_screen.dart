import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/repositories/admin_repository.dart';

class AdminProductManagementScreen extends StatefulWidget {
  final AdminRepository repository;

  const AdminProductManagementScreen({super.key, required this.repository});

  @override
  State<AdminProductManagementScreen> createState() => _AdminProductManagementScreenState();
}

class _AdminProductManagementScreenState extends State<AdminProductManagementScreen> {
  final _searchCtrl = TextEditingController();
  List<Map<String, dynamic>> _products = [];
  List<Map<String, dynamic>> _categories = [];
  bool _isLoading = true;
  bool _lowStockOnly = false;

  static const _studioImageOptions = [
    '/images/scaleverse/figure_itachi.jpg',
    '/images/scaleverse/figure_naruto.jpg',
    '/images/scaleverse/figure_luffy.jpg',
    '/images/scaleverse/figure_goku.jpg',
    '/images/scaleverse/diorama_package.jpg',
    '/images/scaleverse/rental_miniature.jpg',
    '/images/scaleverse/community_promo.jpg',
    '/images/scaleverse/hero_anime_banner.jpg',
  ];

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
    setState(() => _isLoading = true);
    try {
      final results = await Future.wait([
        widget.repository.products(search: _searchCtrl.text.trim(), lowStock: _lowStockOnly),
        widget.repository.categories(),
      ]);
      if (!mounted) return;
      final prodRes = results[0] as Map<String, dynamic>;
      setState(() {
        _products = AdminRepository.extractItems(prodRes);
        _categories = results[1] as List<Map<String, dynamic>>;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Failed to load products.')),
        );
      }
    }
  }

  Future<void> _openForm([Map<String, dynamic>? product]) async {
    if (_categories.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Create at least one category first.')),
      );
      return;
    }

    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: product?['name'] as String? ?? '');
    final skuCtrl = TextEditingController(text: product?['sku'] as String? ?? '');
    final seriesCtrl = TextEditingController(text: product?['series'] as String? ?? '');
    final scaleCtrl = TextEditingController(text: product?['scale'] as String? ?? '1/7');
    final priceCtrl = TextEditingController(text: product != null ? '${(product['price'] as num).round()}' : '');
    final compareCtrl = TextEditingController(
      text: product?['compare_at_price'] != null ? '${(product!['compare_at_price'] as num).round()}' : '',
    );
    final stockCtrl = TextEditingController(text: '${product?['stock'] ?? 10}');
    final descCtrl = TextEditingController(text: product?['description'] as String? ?? '');
    final imageCtrl = TextEditingController(
      text: product?['primary_image_url'] as String? ?? _studioImageOptions.first,
    );

    int categoryId = product?['category_id'] as int? ?? _categories.first['id'] as int;
    String productType = product?['product_type'] as String? ?? 'anime_figure';
    bool isFeatured = product?['is_featured'] as bool? ?? false;
    bool isActive = product?['is_active'] as bool? ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(product == null ? 'Add Product' : 'Edit Product'),
          content: SizedBox(
            width: 520,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    DropdownButtonFormField<int>(
                      initialValue: categoryId,
                      decoration: const InputDecoration(labelText: 'Category'),
                      items: _categories
                          .map((c) => DropdownMenuItem<int>(
                                value: c['id'] as int,
                                child: Text(c['name'] as String),
                              ))
                          .toList(),
                      onChanged: (v) {
                        if (v != null) setDialogState(() => categoryId = v);
                      },
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Product Name'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                    ),
                    const SizedBox(height: 10),
                    ResponsiveRowOrColumn(
                      breakpoint: 460,
                      spacing: 10,
                      children: [
                        TextFormField(
                          controller: skuCtrl,
                          decoration: const InputDecoration(labelText: 'SKU'),
                          validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                        ),
                        DropdownButtonFormField<String>(
                          initialValue: productType,
                          decoration: const InputDecoration(labelText: 'Type'),
                          items: const [
                            DropdownMenuItem(value: 'anime_figure', child: Text('Anime Figure')),
                            DropdownMenuItem(value: 'action_figure', child: Text('Action Figure')),
                            DropdownMenuItem(value: 'miniature_toy', child: Text('Miniature Toy')),
                            DropdownMenuItem(value: 'diecast', child: Text('Diecast')),
                            DropdownMenuItem(value: 'diorama', child: Text('Diorama')),
                            DropdownMenuItem(value: 'custom_miniature', child: Text('Custom Miniature')),
                            DropdownMenuItem(value: 'merchandise', child: Text('Merchandise')),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => productType = v);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ResponsiveRowOrColumn(
                      breakpoint: 460,
                      spacing: 10,
                      children: [
                        TextFormField(
                          controller: seriesCtrl,
                          decoration: const InputDecoration(labelText: 'Series / Franchise'),
                        ),
                        TextFormField(
                          controller: scaleCtrl,
                          decoration: const InputDecoration(labelText: 'Scale (e.g. 1/7)'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ResponsiveRowOrColumn(
                      breakpoint: 480,
                      spacing: 10,
                      flexes: const [2, 2, 1],
                      children: [
                        TextFormField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Price (IDR)'),
                          validator: (v) => (double.tryParse(v ?? '') == null) ? 'Invalid' : null,
                        ),
                        TextFormField(
                          controller: compareCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Compare Price (optional)'),
                        ),
                        TextFormField(
                          controller: stockCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Stock'),
                          validator: (v) => (int.tryParse(v ?? '') == null) ? 'Invalid' : null,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: imageCtrl,
                      decoration: const InputDecoration(labelText: 'Image URL / Studio Path'),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: _studioImageOptions
                          .map((path) => ActionChip(
                                label: Text(path.split('/').last, style: const TextStyle(fontSize: 10)),
                                onPressed: () => setDialogState(() => imageCtrl.text = path),
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Description'),
                    ),
                    SwitchListTile(
                      title: const Text('Featured Product'),
                      value: isFeatured,
                      onChanged: (v) => setDialogState(() => isFeatured = v),
                    ),
                    SwitchListTile(
                      title: const Text('Active in Storefront'),
                      value: isActive,
                      onChanged: (v) => setDialogState(() => isActive = v),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: () {
                if (formKey.currentState!.validate()) Navigator.pop(ctx, true);
              },
              style: ElevatedButton.styleFrom(minimumSize: const Size(110, 42)),
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );

    if (saved == true && mounted) {
      final payload = {
        'category_id': categoryId,
        'name': nameCtrl.text.trim(),
        'sku': skuCtrl.text.trim(),
        'series': seriesCtrl.text.trim(),
        'scale': scaleCtrl.text.trim(),
        'product_type': productType,
        'price': double.parse(priceCtrl.text),
        if (compareCtrl.text.trim().isNotEmpty) 'compare_at_price': double.tryParse(compareCtrl.text),
        'stock': int.parse(stockCtrl.text),
        'description': descCtrl.text.trim(),
        'image_url': imageCtrl.text.trim(),
        'is_featured': isFeatured,
        'is_active': isActive,
      };
      try {
        if (product == null) {
          await widget.repository.createProduct(payload);
        } else {
          await widget.repository.updateProduct(product['id'] as int, payload);
        }
        if (mounted) _load();
      } on ApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
        }
      }
    }

    nameCtrl.dispose();
    skuCtrl.dispose();
    seriesCtrl.dispose();
    scaleCtrl.dispose();
    priceCtrl.dispose();
    compareCtrl.dispose();
    stockCtrl.dispose();
    descCtrl.dispose();
    imageCtrl.dispose();
  }

  Future<void> _adjustStock(Map<String, dynamic> product) async {
    final ctrl = TextEditingController(text: '${product['stock'] ?? 0}');
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Update Stock: ${product['name']}'),
        content: TextField(
          controller: ctrl,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'New Stock Quantity'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(minimumSize: const Size(100, 40)),
            child: const Text('Update'),
          ),
        ],
      ),
    );
    if (ok == true) {
      final qty = int.tryParse(ctrl.text);
      if (qty != null && qty >= 0) {
        await widget.repository.updateProductStock(product['id'] as int, qty);
        if (mounted) _load();
      }
    }
    ctrl.dispose();
  }

  Future<void> _deleteProduct(Map<String, dynamic> product) async {
    try {
      await widget.repository.deleteProduct(product['id'] as int);
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Product & Stock Management'),
        actions: [
          FilterChip(
            label: const Text('Low Stock'),
            selected: _lowStockOnly,
            onSelected: (v) {
              setState(() => _lowStockOnly = v);
              _load();
            },
          ),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _load),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primaryAccent,
        icon: const Icon(Icons.add),
        label: const Text('Add Product'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: TextField(
              controller: _searchCtrl,
              onSubmitted: (_) => _load(),
              decoration: const InputDecoration(
                hintText: 'Search by product name, SKU, or series...',
                prefixIcon: Icon(Icons.search),
              ),
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 90),
                    itemCount: _products.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final p = _products[index];
                      final stock = p['stock'] as int? ?? 0;
                      final low = p['is_low_stock'] as bool? ?? false;
                      return Card(
                        child: ListTile(
                          title: Text(p['name'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            'SKU: ${p['sku']} • ${formatRupiah((p['price'] as num).toDouble())} • Stock: $stock ${low ? '(LOW)' : ''}',
                            style: TextStyle(color: low ? AppColors.warning : AppColors.textSecondary, fontSize: 12),
                          ),
                          trailing: Wrap(
                            spacing: 4,
                            children: [
                              OutlinedButton(
                                onPressed: () => _adjustStock(p),
                                child: const Text('Stock', style: TextStyle(fontSize: 12)),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit_outlined),
                                onPressed: () => _openForm(p),
                              ),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: AppColors.primaryAccent),
                                onPressed: () => _deleteProduct(p),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
