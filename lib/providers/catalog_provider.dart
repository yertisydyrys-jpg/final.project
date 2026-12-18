import 'package:flutter/foundation.dart';
import 'package:image_picker/image_picker.dart';

import '../models/catalog_item.dart';
import '../repositories/catalog_repository.dart';
import '../repositories/supabase_configuration_exception.dart';

class CatalogProvider extends ChangeNotifier {
  CatalogProvider({this.repository, List<CatalogItem>? initialItems})
    : _products = List.of(initialItems ?? catalogItems);

  final CatalogRepository? repository;
  List<CatalogItem> _products;
  final Set<String> _favoriteIds = {};
  bool _isGridView = false;
  int _selectedTab = 0;
  bool _isLoading = false;
  String? _errorMessage;

  List<CatalogItem> get products => List.unmodifiable(_products);
  Set<String> get favoriteIds => Set.unmodifiable(_favoriteIds);
  bool get isGridView => _isGridView;
  int get selectedTab => _selectedTab;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  List<CatalogItem> get favoriteProducts =>
      _products.where((product) => _favoriteIds.contains(product.id)).toList();

  void toggleViewMode() {
    _isGridView = !_isGridView;
    notifyListeners();
  }

  void selectTab(int index) {
    if (_selectedTab == index) return;
    _selectedTab = index;
    notifyListeners();
  }

  void toggleFavorite(CatalogItem product) {
    if (!_favoriteIds.add(product.id)) {
      _favoriteIds.remove(product.id);
    }
    notifyListeners();
  }

  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _products = await _requireRepository().fetchItems();
    } catch (error) {
      _products = [];
      _errorMessage = _readableError(error);
    } finally {
      _isLoading = false;
    }
    notifyListeners();
  }

  Future<void> refreshProducts() => loadProducts();

  Future<void> saveProduct(CatalogItem item) async {
    try {
      final saved = item.id.isEmpty
          ? await _requireRepository().createItem(item)
          : await _requireRepository().updateItem(item);
      final existingIndex = indexOfProduct(saved.id);
      if (existingIndex < 0) {
        _products = [saved, ..._products];
      } else {
        _products[existingIndex] = saved;
      }
      _errorMessage = null;
      notifyListeners();
    } catch (error) {
      _errorMessage = _readableError(error);
      notifyListeners();
      rethrow;
    }
  }

  Future<String> uploadImage(XFile image) async {
    try {
      return await _requireRepository().uploadImage(image);
    } catch (error) {
      _errorMessage = _readableError(error);
      notifyListeners();
      rethrow;
    }
  }

  Future<void> deleteProduct(String productId) async {
    try {
      await _requireRepository().deleteItem(productId);
      _products.removeWhere((product) => product.id == productId);
      _favoriteIds.remove(productId);
      _errorMessage = null;
      notifyListeners();
    } catch (error) {
      _errorMessage = _readableError(error);
      notifyListeners();
      rethrow;
    }
  }

  int indexOfProduct(String productId) =>
      _products.indexWhere((product) => product.id == productId);

  CatalogRepository _requireRepository() {
    final catalogRepository = repository;
    if (catalogRepository == null) {
      throw const SupabaseConfigurationException();
    }
    return catalogRepository;
  }

  String _readableError(Object error) {
    if (error is SupabaseConfigurationException) {
      return 'Supabase is not configured. Add SUPABASE_URL and '
          'SUPABASE_PUBLISHABLE_KEY to supabase_config.json.';
    }
    final message = error.toString();
    final normalizedMessage = message.toLowerCase();
    if (normalizedMessage.contains('row-level security') ||
        normalizedMessage.contains('permission denied') ||
        normalizedMessage.contains('not authorized')) {
      return 'Permission denied. Only an administrator can manage catalog '
          'items and images.';
    }
    return message;
  }
}
