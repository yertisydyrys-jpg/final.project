import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/catalog_item.dart';

abstract interface class CatalogRepository {
  Future<List<CatalogItem>> fetchItems();
  Future<CatalogItem> createItem(CatalogItem item);
  Future<CatalogItem> updateItem(CatalogItem item);
  Future<void> deleteItem(String id);
  Future<String> uploadImage(XFile image);
}

class SupabaseCatalogRepository implements CatalogRepository {
  const SupabaseCatalogRepository(this._client);

  static const imageBucket = 'catalog-images';
  final SupabaseClient _client;

  @override
  Future<List<CatalogItem>> fetchItems() async {
    final rows = await _client
        .from('catalog_items')
        .select()
        .order('published_at', ascending: false);
    return rows.map((row) => CatalogItem.fromJson(row)).toList();
  }

  @override
  Future<CatalogItem> createItem(CatalogItem item) async {
    final values = item.toJson()..remove('id');
    final row = await _client
        .from('catalog_items')
        .insert(values)
        .select()
        .single();
    return CatalogItem.fromJson(row);
  }

  @override
  Future<CatalogItem> updateItem(CatalogItem item) async {
    final values = item.toJson()..remove('id');
    final row = await _client
        .from('catalog_items')
        .update(values)
        .eq('id', item.id)
        .select()
        .single();
    return CatalogItem.fromJson(row);
  }

  @override
  Future<void> deleteItem(String id) async {
    await _client.from('catalog_items').delete().eq('id', id);
  }

  @override
  Future<String> uploadImage(XFile image) async {
    final extension = image.name.contains('.')
        ? image.name.split('.').last.toLowerCase()
        : 'jpg';
    final path = 'products/${DateTime.now().microsecondsSinceEpoch}.$extension';
    await _client.storage
        .from(imageBucket)
        .uploadBinary(
          path,
          await image.readAsBytes(),
          fileOptions: FileOptions(
            contentType: image.mimeType ?? _contentType(extension),
          ),
        );
    return _client.storage.from(imageBucket).getPublicUrl(path);
  }

  String _contentType(String extension) => switch (extension) {
    'png' => 'image/png',
    'webp' => 'image/webp',
    'gif' => 'image/gif',
    _ => 'image/jpeg',
  };
}
