import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_hello_yer/models/product.dart';
import 'package:flutter_hello_yer/screens/catalog_screen.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_cubit.dart';
import 'package:flutter_hello_yer/bloc/cart/cart_bloc.dart';
import 'package:flutter_hello_yer/bloc/cart/cart_event.dart';

void main() {
  test('CartBloc adds items and calculates its total', () async {
    final cart = CartBloc();
    final product = _testProduct();

    cart.add(AddProductEvent(product));
    cart.add(AddProductEvent(product));
    await cart.stream.firstWhere((state) => state.count == 2);

    expect(cart.state.count, 2);
    expect(cart.state.totalPrice, product.price * 2);
    await cart.close();
  });

  testWidgets('LW12 add, badge, remove and back flow', (tester) async {
    tester.view.physicalSize = const Size(1200, 1800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_pumpWithBlocs(const CatalogScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Add'), findsNWidgets(6));

    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    expect(find.text('1'), findsOneWidget);

    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('TOTAL: \$899.99'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove Laptop').first);
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);

    await tester.tap(find.text('Back to catalog'));
    await tester.pumpAndSettle();
    expect(find.text('Catalog'), findsOneWidget);
    expect(find.text('Add'), findsNWidgets(6));
    expect(find.text('1'), findsNothing);
  });

  testWidgets('LW12 clear all confirms before emptying the cart', (
    tester,
  ) async {
    await tester.pumpWidget(_pumpWithBlocs(const CatalogScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Clear All'));
    await tester.pumpAndSettle();
    expect(find.text('Clear your cart?'), findsOneWidget);

    await tester.tap(find.text('Clear All').last);
    await tester.pumpAndSettle();
    expect(find.text('Your cart is empty'), findsOneWidget);
  });

  testWidgets('LW12 remove one occurrence keeps the remaining item', (
    tester,
  ) async {
    await tester.pumpWidget(_pumpWithBlocs(const CatalogScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add').first);
    await tester.pump();
    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();
    expect(find.text('TOTAL: \$1799.98'), findsOneWidget);

    await tester.tap(find.byTooltip('Remove Laptop').first);
    await tester.pumpAndSettle();
    expect(find.text('TOTAL: \$899.99'), findsOneWidget);
  });
}

Widget _pumpWithBlocs(Widget home) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AuthCubit>(create: (_) => AuthCubit()),
      BlocProvider<CartBloc>(create: (_) => CartBloc()),
    ],
    child: MaterialApp(home: home),
  );
}

Product _testProduct() => const Product(
  id: 1,
  title: 'Insulated Travel Mug',
  price: 24.99,
  description: '',
  category: 'Test',
  imageUrl: '',
  rating: 4.5,
  reviewCount: 12,
);
