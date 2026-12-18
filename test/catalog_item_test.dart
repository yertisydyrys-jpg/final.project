import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hello_yer/models/catalog_item.dart';

void main() {
  test('catalog item JSON round-trip preserves all Supabase fields', () {
    final item = CatalogItem(
      id: 'item-uuid',
      title: 'Desk lamp',
      brand: 'Northstar',
      category: 'Home',
      price: 39.95,
      description: 'Adjustable LED lamp',
      stock: 7,
      specifications: const {'color': 'black', 'power': '8 W'},
      imageUrl: 'https://storage.example/lamp.jpg',
      rating: 4.5,
      publishedAt: DateTime.utc(2026, 12, 12, 9),
    );

    final decoded = CatalogItem.fromJson(item.toJson());

    expect(decoded.id, item.id);
    expect(decoded.title, item.title);
    expect(decoded.brand, item.brand);
    expect(decoded.category, item.category);
    expect(decoded.price, item.price);
    expect(decoded.description, item.description);
    expect(decoded.stock, item.stock);
    expect(decoded.specifications, item.specifications);
    expect(decoded.imageUrl, item.imageUrl);
    expect(decoded.rating, item.rating);
    expect(decoded.publishedAt.isAtSameMomentAs(item.publishedAt), isTrue);
  });

  test('fromJson accepts nullable optional product fields', () {
    final item = CatalogItem.fromJson({
      'id': 'item-uuid',
      'title': 'Plain item',
      'brand': null,
      'category': 'General',
      'price': 10,
      'description': null,
      'stock': null,
      'specifications': null,
      'image_url': null,
      'rating': null,
      'published_at': '2026-12-12T09:00:00Z',
    });

    expect(item.brand, isEmpty);
    expect(item.description, isEmpty);
    expect(item.stock, 0);
    expect(item.specifications, isEmpty);
    expect(item.imageUrl, isEmpty);
    expect(item.rating, 0);
  });
}
