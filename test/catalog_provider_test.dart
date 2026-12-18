import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hello_yer/models/catalog_item.dart';
import 'package:flutter_hello_yer/providers/catalog_provider.dart';
import 'package:flutter_hello_yer/repositories/catalog_repository.dart';
import 'package:image_picker/image_picker.dart';

void main() {
  test(
    'catalog provider reads, creates, edits, and deletes repository items',
    () async {
      final repository = _MemoryCatalogRepository();
      final provider = CatalogProvider(
        repository: repository,
        initialItems: const [],
      );

      await provider.loadProducts();
      expect(provider.products, hasLength(1));
      expect(provider.errorMessage, isNull);

      final newItem = CatalogItem(
        id: '',
        title: 'New product',
        description: '',
        imageUrl: '',
        price: 12,
        category: 'Test',
        rating: 0,
        publishedAt: DateTime.utc(2026),
      );
      await provider.saveProduct(newItem);
      expect(provider.products.first.id, 'created-id');
      expect(provider.products.first.title, 'New product');

      await provider.saveProduct(
        _copyItem(provider.products.first, title: 'Updated product'),
      );
      expect(provider.products.first.title, 'Updated product');

      await provider.deleteProduct('created-id');
      expect(provider.products, hasLength(1));
      expect(provider.products.first.id, 'existing-id');
    },
  );

  test(
    'load failure is exposed instead of retaining seed/demo records',
    () async {
      final repository = _MemoryCatalogRepository()
        ..fetchError = StateError('database unavailable');
      final provider = CatalogProvider(repository: repository);

      await provider.loadProducts();

      expect(provider.products, isEmpty);
      expect(provider.isLoading, isFalse);
      expect(provider.errorMessage, contains('database unavailable'));
    },
  );
}

class _MemoryCatalogRepository implements CatalogRepository {
  final List<CatalogItem> items = [
    CatalogItem(
      id: 'existing-id',
      title: 'Existing product',
      description: '',
      imageUrl: '',
      price: 4,
      category: 'Test',
      rating: 0,
      publishedAt: DateTime.utc(2026),
    ),
  ];
  Object? fetchError;

  @override
  Future<List<CatalogItem>> fetchItems() async {
    if (fetchError case final error?) throw error;
    return List.of(items);
  }

  @override
  Future<CatalogItem> createItem(CatalogItem item) async {
    final saved = _copyItem(item, id: 'created-id');
    items.insert(0, saved);
    return saved;
  }

  @override
  Future<CatalogItem> updateItem(CatalogItem item) async {
    final index = items.indexWhere((existing) => existing.id == item.id);
    items[index] = item;
    return item;
  }

  @override
  Future<void> deleteItem(String id) async {
    items.removeWhere((item) => item.id == id);
  }

  @override
  Future<String> uploadImage(XFile image) async => 'https://example.test/image';
}

CatalogItem _copyItem(CatalogItem item, {String? id, String? title}) =>
    CatalogItem(
      id: id ?? item.id,
      title: title ?? item.title,
      brand: item.brand,
      category: item.category,
      price: item.price,
      description: item.description,
      stock: item.stock,
      specifications: item.specifications,
      imageUrl: item.imageUrl,
      rating: item.rating,
      publishedAt: item.publishedAt,
    );
