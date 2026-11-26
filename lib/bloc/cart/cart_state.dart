import 'package:equatable/equatable.dart';

import '../../models/product.dart';

class CartState extends Equatable {
  const CartState({this.items = const []});

  final List<Product> items;

  int get count => items.length;

  double get totalPrice =>
      items.fold<double>(0, (total, product) => total + product.price);

  @override
  List<Object?> get props => [items];
}
