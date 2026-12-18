import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../bloc/auth/auth_cubit.dart';
import '../bloc/auth/auth_state.dart';
import '../models/catalog_item.dart';
import '../providers/catalog_provider.dart';

class AdminCatalogScreen extends StatelessWidget {
  const AdminCatalogScreen({super.key});

  @override
  Widget build(BuildContext context) => BlocBuilder<AuthCubit, AuthState>(
    builder: (context, state) {
      if (state is AuthProfileLoading || state is AuthLoading) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (state is AuthProfileError) {
        return _accessDenied(
          context,
          'Your profile could not be verified. ${state.message}',
          onRetry: context.read<AuthCubit>().retryProfileLoad,
        );
      }
      if (state is! AuthSuccess || state.role != 'admin') {
        return _accessDenied(
          context,
          'Only administrators can manage the catalog.',
        );
      }
      return _catalogScreen(context);
    },
  );

  Widget _catalogScreen(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Manage catalog')),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: () => _editItem(context),
      icon: const Icon(Icons.add),
      label: const Text('Add item'),
    ),
    body: Consumer<CatalogProvider>(
      builder: (context, catalog, _) {
        if (catalog.isLoading && catalog.products.isEmpty) {
          return const Center(child: CircularProgressIndicator());
        }
        if (catalog.errorMessage case final message?
            when catalog.products.isEmpty) {
          return _CatalogError(message: message, onRetry: catalog.loadProducts);
        }
        if (catalog.products.isEmpty) {
          return const Center(child: Text('No catalog items yet.'));
        }
        return RefreshIndicator(
          onRefresh: catalog.refreshProducts,
          child: ListView.builder(
            padding: const EdgeInsets.only(bottom: 88),
            itemCount: catalog.products.length,
            itemBuilder: (context, index) {
              final item = catalog.products[index];
              return ListTile(
                leading: CircleAvatar(
                  backgroundImage: item.imageUrl.isEmpty
                      ? null
                      : NetworkImage(item.imageUrl),
                  child: item.imageUrl.isEmpty
                      ? const Icon(Icons.inventory_2_outlined)
                      : null,
                ),
                title: Text(item.title),
                subtitle: Text(
                  '${item.category} · \$${item.price.toStringAsFixed(2)} · '
                  'Stock: ${item.stock}',
                ),
                onTap: () => _editItem(context, item),
                trailing: IconButton(
                  tooltip: 'Delete ${item.title}',
                  icon: const Icon(Icons.delete_outline),
                  onPressed: () => _deleteItem(context, item),
                ),
              );
            },
          ),
        );
      },
    ),
  );

  Widget _accessDenied(
    BuildContext context,
    String message, {
    Future<void> Function()? onRetry,
  }) => Scaffold(
    appBar: AppBar(title: const Text('Access denied')),
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.lock_outline, size: 48),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            if (onRetry != null) ...[
              const SizedBox(height: 12),
              FilledButton(
                onPressed: onRetry,
                child: const Text('Retry profile check'),
              ),
            ],
          ],
        ),
      ),
    ),
  );

  Future<void> _editItem(BuildContext context, [CatalogItem? item]) async {
    final editedItem = await showDialog<CatalogItem>(
      context: context,
      builder: (_) => AdminCatalogItemDialog(item: item),
    );
    if (editedItem == null || !context.mounted) return;
    try {
      await context.read<CatalogProvider>().saveProduct(editedItem);
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }

  Future<void> _deleteItem(BuildContext context, CatalogItem item) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Delete catalog item?'),
        content: Text('“${item.title}” will be removed for all users.'),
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
    if (confirmed != true || !context.mounted) return;
    try {
      await context.read<CatalogProvider>().deleteProduct(item.id);
    } catch (error) {
      if (context.mounted) _showError(context, error);
    }
  }
}

class AdminCatalogItemDialog extends StatefulWidget {
  const AdminCatalogItemDialog({this.item, super.key});

  final CatalogItem? item;

  @override
  State<AdminCatalogItemDialog> createState() => _AdminCatalogItemDialogState();
}

class _AdminCatalogItemDialogState extends State<AdminCatalogItemDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _titleController = TextEditingController(
    text: widget.item?.title ?? '',
  );
  late final _brandController = TextEditingController(
    text: widget.item?.brand ?? '',
  );
  late final _categoryController = TextEditingController(
    text: widget.item?.category ?? '',
  );
  late final _priceController = TextEditingController(
    text: widget.item?.price.toString() ?? '',
  );
  late final _descriptionController = TextEditingController(
    text: widget.item?.description ?? '',
  );
  late final _stockController = TextEditingController(
    text: widget.item?.stock.toString() ?? '0',
  );
  late final _specificationsController = TextEditingController(
    text:
        widget.item?.specifications.entries
            .map((entry) => '${entry.key}: ${entry.value}')
            .join('\n') ??
        '',
  );

  XFile? _selectedImage;
  Uint8List? _selectedImageBytes;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void dispose() {
    _titleController.dispose();
    _brandController.dispose();
    _categoryController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _stockController.dispose();
    _specificationsController.dispose();
    super.dispose();
  }

  Future<void> _chooseImage() async {
    try {
      final image = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
        maxWidth: 1600,
      );
      if (image == null) return;
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _selectedImage = image;
        _selectedImageBytes = bytes;
      });
    } catch (error) {
      if (mounted) {
        setState(() => _errorMessage = 'Could not select image: $error');
      }
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    try {
      var imageUrl = widget.item?.imageUrl ?? '';
      if (_selectedImage != null) {
        imageUrl = await context.read<CatalogProvider>().uploadImage(
          _selectedImage!,
        );
      }
      final specifications = <String, String>{};
      for (final line in _specificationsController.text.split('\n')) {
        final separator = line.indexOf(':');
        if (separator <= 0) continue;
        final key = line.substring(0, separator).trim();
        final value = line.substring(separator + 1).trim();
        if (key.isNotEmpty && value.isNotEmpty) {
          specifications[key] = value;
        }
      }

      if (!mounted) return;
      Navigator.pop(
        context,
        CatalogItem(
          id: widget.item?.id ?? '',
          title: _titleController.text.trim(),
          brand: _brandController.text.trim(),
          category: _categoryController.text.trim(),
          price: double.parse(_priceController.text.trim()),
          description: _descriptionController.text.trim(),
          stock: int.parse(_stockController.text.trim()),
          specifications: specifications,
          imageUrl: imageUrl,
          rating: widget.item?.rating ?? 0,
          publishedAt: widget.item?.publishedAt ?? DateTime.now(),
        ),
      );
    } catch (error) {
      if (mounted) {
        setState(() {
          _isSaving = false;
          _errorMessage = 'Could not save image: $error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return AlertDialog(
      title: Text(item == null ? 'Add catalog item' : 'Edit catalog item'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(_titleController, 'Name', required: true),
                _field(_brandController, 'Brand'),
                _field(_categoryController, 'Category', required: true),
                _field(
                  _priceController,
                  'Price',
                  required: true,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  validator: (value) {
                    final price = double.tryParse(value ?? '');
                    if (price == null || price < 0) {
                      return 'Enter a valid price';
                    }
                    return null;
                  },
                ),
                _field(
                  _stockController,
                  'Stock',
                  required: true,
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final stock = int.tryParse(value ?? '');
                    if (stock == null || stock < 0) {
                      return 'Enter a whole number of 0 or more';
                    }
                    return null;
                  },
                ),
                _field(_descriptionController, 'Description', maxLines: 3),
                _field(
                  _specificationsController,
                  'Characteristics (one “key: value” per line)',
                  maxLines: 3,
                ),
                const SizedBox(height: 8),
                if (_selectedImageBytes != null)
                  Image.memory(
                    _selectedImageBytes!,
                    height: 120,
                    fit: BoxFit.cover,
                  )
                else if (item?.imageUrl case final url? when url.isNotEmpty)
                  Image.network(
                    url,
                    height: 120,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) =>
                        const Icon(Icons.image_not_supported_outlined),
                  ),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton.icon(
                    onPressed: _isSaving ? null : _chooseImage,
                    icon: const Icon(Icons.photo_library_outlined),
                    label: const Text('Choose image'),
                  ),
                ),
                if (_errorMessage != null)
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: _isSaving ? null : () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _isSaving ? null : _save,
          child: _isSaving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Save'),
        ),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    bool required = false,
    int maxLines = 1,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TextFormField(
      controller: controller,
      maxLines: maxLines,
      keyboardType: keyboardType,
      decoration: InputDecoration(labelText: label),
      validator:
          validator ??
          (required
              ? (value) => value == null || value.trim().isEmpty
                    ? 'This field is required'
                    : null
              : null),
    ),
  );
}

class _CatalogError extends StatelessWidget {
  const _CatalogError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.cloud_off_outlined, size: 48),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: 12),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    ),
  );
}

void _showError(BuildContext context, Object error) {
  ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text('Could not update catalog: $error')));
}
