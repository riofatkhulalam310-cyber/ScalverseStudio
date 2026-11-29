import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/formatters.dart';
import '../../../core/utils/responsive.dart';
import '../../../data/repositories/admin_repository.dart';

class AdminPackageManagementScreen extends StatefulWidget {
  final AdminRepository repository;

  const AdminPackageManagementScreen({super.key, required this.repository});

  @override
  State<AdminPackageManagementScreen> createState() => _AdminPackageManagementScreenState();
}

class _AdminPackageManagementScreenState extends State<AdminPackageManagementScreen> {
  List<Map<String, dynamic>> _packages = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _isLoading = true);
    try {
      final res = await widget.repository.packages();
      if (!mounted) return;
      setState(() {
        _packages = AdminRepository.extractItems(res);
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
          const SnackBar(content: Text('Failed to load packages.')),
        );
      }
    }
  }

  Future<void> _openForm([Map<String, dynamic>? pkg]) async {
    final formKey = GlobalKey<FormState>();
    final nameCtrl = TextEditingController(text: pkg?['name'] as String? ?? '');
    final skuCtrl = TextEditingController(text: pkg?['sku'] as String? ?? '');
    final priceCtrl = TextEditingController(text: pkg != null ? '${(pkg['price'] as num).round()}' : '');
    final stockCtrl = TextEditingController(text: '${pkg?['stock'] ?? 5}');
    final estimateCtrl = TextEditingController(text: pkg?['preorder_estimate'] as String? ?? '');
    final descCtrl = TextEditingController(text: pkg?['description'] as String? ?? '');
    final imageCtrl = TextEditingController(
      text: pkg?['image_url'] as String? ?? '/images/scaleverse/diorama_package.jpg',
    );

    final existingComps = (pkg?['components'] as List<dynamic>? ?? [])
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
    if (existingComps.isEmpty) {
      existingComps.add({'component_name': '', 'component_type': 'figure', 'quantity': 1});
      existingComps.add({'component_name': '', 'component_type': 'diorama_base', 'quantity': 1});
    }

    String packageType = pkg?['package_type'] as String? ?? 'character_diorama';
    String availabilityStatus = pkg?['availability_status'] as String? ?? 'ready_stock';
    bool isFeatured = pkg?['is_featured'] as bool? ?? true;

    final saved = await showDialog<bool>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(pkg == null ? 'Create Package Bundle' : 'Edit Package Bundle'),
          content: SizedBox(
            width: 540,
            child: SingleChildScrollView(
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: nameCtrl,
                      decoration: const InputDecoration(labelText: 'Package Name'),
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
                          initialValue: packageType,
                          decoration: const InputDecoration(labelText: 'Bundle Type'),
                          items: const [
                            DropdownMenuItem(value: 'character_diorama', child: Text('Character + Diorama Base')),
                            DropdownMenuItem(value: 'figure_room_set', child: Text('Anime Figure + Room Set')),
                            DropdownMenuItem(value: 'superhero_city', child: Text('Hero + City Diorama')),
                            DropdownMenuItem(value: 'character_display_base', child: Text('Character + Display Base')),
                            DropdownMenuItem(value: 'custom_bundle', child: Text('Custom Figure + Env')),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => packageType = v);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ResponsiveRowOrColumn(
                      breakpoint: 440,
                      spacing: 10,
                      flexes: const [2, 1],
                      children: [
                        TextFormField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(labelText: 'Bundle Price (IDR)'),
                          validator: (v) => (double.tryParse(v ?? '') == null) ? 'Invalid' : null,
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
                    ResponsiveRowOrColumn(
                      breakpoint: 460,
                      spacing: 10,
                      children: [
                        DropdownButtonFormField<String>(
                          initialValue: availabilityStatus,
                          decoration: const InputDecoration(labelText: 'Availability'),
                          items: const [
                            DropdownMenuItem(value: 'ready_stock', child: Text('Ready Stock')),
                            DropdownMenuItem(value: 'pre_order', child: Text('Pre-Order')),
                          ],
                          onChanged: (v) {
                            if (v != null) setDialogState(() => availabilityStatus = v);
                          },
                        ),
                        TextFormField(
                          controller: estimateCtrl,
                          decoration: const InputDecoration(labelText: 'Pre-Order ETA (optional)'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: imageCtrl,
                      decoration: const InputDecoration(labelText: 'Image URL'),
                    ),
                    const SizedBox(height: 10),
                    TextFormField(
                      controller: descCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(labelText: 'Description'),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Components', style: TextStyle(fontWeight: FontWeight.bold)),
                        TextButton.icon(
                          onPressed: () => setDialogState(() {
                            existingComps.add({'component_name': '', 'component_type': 'accessory', 'quantity': 1});
                          }),
                          icon: const Icon(Icons.add, size: 16),
                          label: const Text('Add Component'),
                        ),
                      ],
                    ),
                    ...List.generate(existingComps.length, (i) {
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: TextFormField(
                                initialValue: existingComps[i]['component_name'] as String? ?? '',
                                decoration: InputDecoration(labelText: 'Component ${i + 1}'),
                                onChanged: (v) => existingComps[i]['component_name'] = v,
                                validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              flex: 2,
                              child: TextFormField(
                                initialValue: existingComps[i]['component_type'] as String? ?? 'figure',
                                decoration: const InputDecoration(labelText: 'Type'),
                                onChanged: (v) => existingComps[i]['component_type'] = v,
                              ),
                            ),
                            if (existingComps.length > 1)
                              IconButton(
                                icon: const Icon(Icons.close, size: 18),
                                onPressed: () => setDialogState(() => existingComps.removeAt(i)),
                              ),
                          ],
                        ),
                      );
                    }),
                    SwitchListTile(
                      title: const Text('Featured Package'),
                      value: isFeatured,
                      onChanged: (v) => setDialogState(() => isFeatured = v),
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
        'name': nameCtrl.text.trim(),
        'sku': skuCtrl.text.trim(),
        'package_type': packageType,
        'price': double.parse(priceCtrl.text),
        'stock': int.parse(stockCtrl.text),
        'availability_status': availabilityStatus,
        'preorder_estimate': estimateCtrl.text.trim(),
        'description': descCtrl.text.trim(),
        'image_url': imageCtrl.text.trim(),
        'is_featured': isFeatured,
        'is_active': true,
        'components': existingComps,
      };
      try {
        if (pkg == null) {
          await widget.repository.createPackage(payload);
        } else {
          await widget.repository.updatePackage(pkg['id'] as int, payload);
        }
        if (mounted) _load();
      } on ApiException catch (e) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
      }
    }

    nameCtrl.dispose();
    skuCtrl.dispose();
    priceCtrl.dispose();
    stockCtrl.dispose();
    estimateCtrl.dispose();
    descCtrl.dispose();
    imageCtrl.dispose();
  }

  Future<void> _deletePackage(Map<String, dynamic> pkg) async {
    try {
      await widget.repository.deletePackage(pkg['id'] as int);
      if (mounted) _load();
    } on ApiException catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.firstError)));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Package & Diorama Management'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _load)],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openForm(),
        backgroundColor: AppColors.primaryAccent,
        icon: const Icon(Icons.add),
        label: const Text('Add Package'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primaryAccent))
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 90),
              itemCount: _packages.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (context, index) {
                final pkg = _packages[index];
                final comps = pkg['components'] as List<dynamic>? ?? [];
                return Card(
                  child: ListTile(
                    title: Text(pkg['name'] as String? ?? '', style: const TextStyle(fontWeight: FontWeight.w700)),
                    subtitle: Text(
                      '${formatRupiah((pkg['price'] as num).toDouble())} • Stock: ${pkg['stock']} • ${pkg['availability_status']} • ${comps.length} components',
                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 12),
                    ),
                    trailing: Wrap(
                      children: [
                        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () => _openForm(pkg)),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, color: AppColors.primaryAccent),
                          onPressed: () => _deletePackage(pkg),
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
