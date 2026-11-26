import 'package:flutter_bloc/flutter_bloc.dart';

import 'cart_event.dart';
import 'cart_state.dart';

class CartBloc extends Bloc<CartEvent, CartState> {
  CartBloc() : super(const CartState()) {
    on<AddProductEvent>(_onAddProduct);
    on<RemoveProductEvent>(_onRemoveProduct);
    on<ClearCartEvent>(_onClearCart);
  }

  void _onAddProduct(
    AddProductEvent event,
    Emitter<CartState> emit,
  ) {
    emit(CartState(items: [...state.items, event.product]));
  }

  void _onRemoveProduct(
    RemoveProductEvent event,
    Emitter<CartState> emit,
  ) {
    // Remove only the first matching occurrence; this keeps duplicates possible
    // and makes each visible cart row removable independently.
    final index =
        state.items.indexWhere((product) => product.cartId == event.productId);
    if (index < 0) return;

    final updatedItems = [...state.items];
    updatedItems.removeAt(index);
    emit(CartState(items: updatedItems));
  }

  void _onClearCart(
    ClearCartEvent event,
    Emitter<CartState> emit,
  ) {
    emit(const CartState());
  }
}
