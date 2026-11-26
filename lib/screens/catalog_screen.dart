import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/cart/cart_bloc.dart';
import '../bloc/cart/cart_event.dart';
import '../bloc/cart/cart_state.dart';
import '../models/product.dart';
import '../services/product_service.dart';
import 'cart_screen.dart';
import 'detail_screen.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({
    super.key,
    this.productService = const ProductService(),
  });

  final ProductService productService;

  static const List<Product> demoProducts = [
    Product(
      id: 1,
      title: 'Laptop',
      price: 899.99,
      description: 'Powerful laptop for study and work.',
      category: 'Computers',
      imageUrl: '',
      rating: 4.8,
      reviewCount: 120,
    ),
    Product(
      id: 2,
      title: 'Phone',
      price: 499.99,
      description: 'Modern smartphone with a bright display.',
      category: 'Phones',
      imageUrl: '',
      rating: 4.7,
      reviewCount: 98,
    ),
    Product(
      id: 3,
      title: 'Headphones',
      price: 129.99,
      description: 'Wireless headphones with clear sound.',
      category: 'Audio',
      imageUrl: '',
      rating: 4.6,
      reviewCount: 75,
    ),
    Product(
      id: 4,
      title: 'Keyboard',
      price: 79.99,
      description: 'Comfortable keyboard for daily use.',
      category: 'Accessories',
      imageUrl: '',
      rating: 4.5,
      reviewCount: 64,
    ),
    Product(
      id: 5,
      title: 'Mouse',
      price: 49.99,
      description: 'Precise wireless mouse.',
      category: 'Accessories',
      imageUrl: '',
      rating: 4.4,
      reviewCount: 52,
    ),
    Product(
      id: 6,
      title: 'Monitor',
      price: 249.99,
      description: 'Large monitor for productivity.',
      category: 'Displays',
      imageUrl: '',
      rating: 4.7,
      reviewCount: 83,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Catalog'),
        actions: [
          IconButton(
            tooltip: 'Open cart',
            onPressed: () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const CartScreen()),
            ),
            icon: BlocBuilder<CartBloc, CartState>(
              buildWhen: (previous, current) => previous.count != current.count,
              builder: (context, state) => Badge(
                isLabelVisible: state.count > 0,
                label: Text('${state.count}'),
                child: const Icon(Icons.shopping_cart_outlined),
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: SafeArea(
        top: false,
        child: ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: demoProducts.length,
          separatorBuilder: (_, _) => const SizedBox(height: 12),
          itemBuilder: (context, index) {
            final product = demoProducts[index];
            return Card(
              child: ListTile(
                onTap: () => Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(builder: (_) => const DetailScreen()),
                ),
                leading: _CatalogProductImage(url: product.imageUrl),
                title: Text(product.title),
                subtitle: Text(
                  '${product.description}\n\$${product.price.toStringAsFixed(2)}',
                ),
                isThreeLine: true,
                trailing: FilledButton(
                  onPressed: () {
                    context.read<CartBloc>().add(AddProductEvent(product));
                  },
                  child: const Text('Add'),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _CatalogProductImage extends StatelessWidget {
  const _CatalogProductImage({required this.url});

  final String url;

  @override
  Widget build(BuildContext context) {
    final uri = Uri.tryParse(url);
    final validUrl =
        uri != null &&
        uri.hasAuthority &&
        (uri.scheme == 'http' || uri.scheme == 'https');
    final placeholder = Container(
      width: 56,
      height: 56,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.image_not_supported_outlined),
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: validUrl
          ? Image.network(
              url,
              width: 56,
              height: 56,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => placeholder,
            )
          : placeholder,
    );
  }
}
