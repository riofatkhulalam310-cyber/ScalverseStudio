import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/theme/app_theme.dart';
import '../../../data/repositories/admin_repository.dart';

class CategoryManagementScreen extends StatefulWidget {
  const CategoryManagementScreen({
    super.key,
    required this.repository,
  });

  final AdminRepository repository;

  @override
  State<CategoryManagementScreen> createState() =>
      _CategoryManagementScreenState();
}

class _CategoryManagementScreenState extends State<CategoryManagementScreen> {
  late Future<List<Map<String, dynamic>>> _categories;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _categories = widget.repository.categories();
  }

  Future<void> _refresh() async {
    setState(() => _categories = widget.repository.categories());
    await _categories;
  }

  Future<void> _showCategoryForm([Map<String, dynamic>? category]) async {
    final nameController = TextEditingController(
      text: category?['name'] as String? ?? '',
    );
    final descriptionController = TextEditingController(
      text: category?['description'] as String? ?? '',
    );
    final formKey = GlobalKey<FormState>();

    final shouldSave = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(category == null ? 'Add category' : 'Edit category'),
        content: SizedBox(
          width: 420,
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: nameController,
                  autofocus: true,
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Category name'),
                  validator: (value) => value == null || value.trim().isEmpty
                      ? 'Name is required'
                      : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: descriptionController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Description (optional)',
                  ),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.pop(dialogContext, true);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (!mounted || shouldSave != true) {
      nameController.dispose();
      descriptionController.dispose();
      return;
    }

    await _saveCategory(
      category: category,
      name: nameController.text.trim(),
      description: descriptionController.text.trim(),
    );
    nameController.dispose();
    descriptionController.dispose();
  }

  Future<void> _saveCategory({
    required Map<String, dynamic>? category,
    required String name,
    required String description,
  }) async {
    setState(() => _isSubmitting = true);
    try {
      if (category == null) {
        await widget.repository.createCategory(
          name: name,
          description: description,
        );
      } else {
        await widget.repository.updateCategory(
          category['id'] as int,
          name: name,
          description: description,
        );
      }
      if (!mounted) return;
      await _refresh();
      if (!mounted) return;
      _showMessage(category == null ? 'Category created.' : 'Category updated.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } catch (_) {
      if (mounted) _showMessage('Unable to save category.', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  Future<void> _confirmDelete(Map<String, dynamic> category) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete category?'),
        content: Text(
          'Delete "${category['name']}"? Categories assigned to products cannot be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;

    setState(() => _isSubmitting = true);
    try {
      await widget.repository.deleteCategory(category['id'] as int);
      if (!mounted) return;
      await _refresh();
      if (!mounted) return;
      _showMessage('Category deleted.');
    } on ApiException catch (error) {
      if (mounted) _showMessage(error.message, isError: true);
    } catch (_) {
      if (mounted) _showMessage('Unable to delete category.', isError: true);
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  void _showMessage(String message, {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? AppColors.surfaceElevated : null,
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Categories'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _isSubmitting ? null : _refresh,
            tooltip: 'Refresh',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isSubmitting ? null : _showCategoryForm,
        icon: const Icon(Icons.add),
        label: const Text('Add category'),
      ),
      body: Stack(
        children: [
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _categories,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) return _ErrorState(onRetry: _refresh);

              final categories = snapshot.data ?? const [];
              if (categories.isEmpty) return const _EmptyState();

              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  itemCount: categories.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final category = categories[index];
                    final description = category['description'] as String?;
                    final productCount = category['products_count'] ?? 0;
                    return Card(
                      child: ListTile(
                        title: Text(category['name'] as String? ?? ''),
                        subtitle: Text(
                          description?.isNotEmpty == true
                              ? description!
                              : '$productCount products',
                        ),
                        trailing: Wrap(
                          alignment: WrapAlignment.end,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit_outlined),
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _showCategoryForm(category),
                              tooltip: 'Edit',
                            ),
                            IconButton(
                              icon: const Icon(
                                Icons.delete_outline,
                                color: AppColors.primaryAccent,
                              ),
                              onPressed: _isSubmitting
                                  ? null
                                  : () => _confirmDelete(category),
                              tooltip: 'Delete',
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
          if (_isSubmitting)
            const Positioned.fill(
              child: ColoredBox(
                color: Color(0x55000000),
                child: Center(child: CircularProgressIndicator()),
              ),
            ),
        ],
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.cloud_off_outlined, size: 40),
            const SizedBox(height: 12),
            const Text('Could not load categories.'),
            TextButton(onPressed: onRetry, child: const Text('Try again')),
          ],
        ),
      );
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) => const Center(
        child: Text('No categories yet. Add your first category.'),
      );
}
