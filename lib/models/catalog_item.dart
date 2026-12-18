class CatalogItem {
  const CatalogItem({
    required this.id,
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.price,
    required this.category,
    required this.rating,
    required this.publishedAt,
    this.brand = '',
    this.stock = 0,
    this.specifications = const {},
  });

  final String id;
  final String title;
  final String description;
  final String imageUrl;
  final double price;
  final String category;
  final double rating;
  final DateTime publishedAt;
  final String brand;
  final int stock;
  final Map<String, String> specifications;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'brand': brand,
    'category': category,
    'price': price,
    'description': description,
    'stock': stock,
    'specifications': specifications,
    'image_url': imageUrl,
    'rating': rating,
    'published_at': publishedAt.toUtc().toIso8601String(),
  };

  factory CatalogItem.fromJson(Map<String, dynamic> json) {
    final rawSpecifications = json['specifications'];
    final specifications = rawSpecifications is Map
        ? rawSpecifications.map(
            (key, value) => MapEntry(key.toString(), value.toString()),
          )
        : const <String, String>{};

    return CatalogItem(
      id: json['id'] as String,
      title: json['title'] as String,
      brand: json['brand'] as String? ?? '',
      category: json['category'] as String,
      price: (json['price'] as num).toDouble(),
      description: json['description'] as String? ?? '',
      stock: (json['stock'] as num?)?.toInt() ?? 0,
      specifications: specifications,
      imageUrl: json['image_url'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
      publishedAt: DateTime.parse(json['published_at'] as String).toLocal(),
    );
  }
}

final catalogItems = <CatalogItem>[
  CatalogItem(
    id: 'backpack',
    title: 'Everyday Backpack',
    description:
        'A lightweight, water-resistant backpack with a padded laptop sleeve '
        'and room for all your daily essentials.',
    imageUrl: 'https://images.unsplash.com/photo-1553062407-98eeb64c6a62?w=900',
    price: 59.99,
    category: 'Accessories',
    rating: 4.8,
    publishedAt: DateTime(2026, 10, 12),
  ),
  CatalogItem(
    id: 'headphones',
    title: 'Studio Headphones',
    description:
        'Comfortable over-ear headphones with rich sound and a foldable '
        'design for listening at home or on the go.',
    imageUrl:
        'https://images.unsplash.com/photo-1505740420928-5e560c06d30e?w=900',
    price: 89.50,
    category: 'Electronics',
    rating: 4.6,
    publishedAt: DateTime(2026, 10, 10),
  ),
  CatalogItem(
    id: 'watch',
    title: 'Classic Wristwatch',
    description:
        'A minimal everyday watch with a clean dial, stainless steel case, '
        'and a comfortable adjustable strap.',
    imageUrl:
        'https://images.unsplash.com/photo-1523275335684-37898b6baf30?w=900',
    price: 124.00,
    category: 'Accessories',
    rating: 4.9,
    publishedAt: DateTime(2026, 10, 8),
  ),
  CatalogItem(
    id: 'camera',
    title: 'Instant Camera',
    description:
        'Capture spontaneous moments and turn them into prints with this '
        'easy-to-use instant camera.',
    imageUrl:
        'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?w=900',
    price: 74.95,
    category: 'Electronics',
    rating: 4.5,
    publishedAt: DateTime(2026, 10, 5),
  ),
];
