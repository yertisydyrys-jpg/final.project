import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_cubit.dart';
import 'package:flutter_hello_yer/screens/catalog_home_screen.dart';
import 'package:flutter_hello_yer/providers/cart_provider.dart';
import 'package:flutter_hello_yer/providers/catalog_provider.dart';
import 'package:flutter_hello_yer/providers/theme_settings.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences testPrefs;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    testPrefs = await SharedPreferences.getInstance();
  });

  testWidgets('feed opens full item details and pops back to the same tab', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);

    await tester.tap(find.text('Everyday Backpack').first);
    await tester.pumpAndSettle();

    expect(find.text('Product details'), findsOneWidget);
    expect(
      find.text(
        'A lightweight, water-resistant backpack with a padded '
        'laptop sleeve and room for all your daily essentials.',
      ),
      findsOneWidget,
    );
    expect(find.text('\$59.99'), findsOneWidget);

    await tester.ensureVisible(find.text('Back to feed'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Back to feed'));
    await tester.pumpAndSettle();

    expect(find.text('Discover'), findsOneWidget);
    expect(find.text('Everyday Backpack'), findsOneWidget);
  });

  testWidgets('favorite action adds an item to the Favorites tab', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);

    await tester.tap(find.byTooltip('Add to favorites').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favorites'));
    await tester.pumpAndSettle();

    expect(find.text('Everyday Backpack'), findsOneWidget);
  });

  testWidgets('Notes tab saves notes and Profile shows dark mode', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Notes'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField), 'Persisted note');
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Persisted note'), findsOneWidget);
    expect(testPrefs.getString('notes_list'), contains('Persisted note'));

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('Profile'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Account type'), findsOneWidget);
    expect(find.text('Dark mode'), findsOneWidget);
  });

  testWidgets('AppBar back button pops the detail route', (tester) async {
    await _pumpCatalogHome(tester);

    await tester.tap(find.text('Everyday Backpack').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Discover'), findsOneWidget);
  });

  testWidgets('view toggle switches the feed to a two-column grid', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);

    await tester.tap(find.byTooltip('Show grid'));
    await tester.pumpAndSettle();

    expect(find.byType(GridView), findsOneWidget);
    final grid = tester.widget<GridView>(find.byType(GridView));
    final delegate =
        grid.gridDelegate as SliverGridDelegateWithFixedCrossAxisCount;
    expect(delegate.crossAxisCount, 2);
    expect(delegate.childAspectRatio, 0.72);
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty catalog reports when it has no records', (tester) async {
    final catalog = CatalogProvider(initialItems: const []);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: catalog),
          ChangeNotifierProvider(create: (_) => CartProvider()),
          ChangeNotifierProvider(
            create: (_) => ThemeSettings(
              testPrefs,
              testPrefs.getBool('app_theme_dark_mode') ?? false,
            ),
          ),
        ],
        child: BlocProvider(
          create: (_) => AuthCubit(),
          child: const MaterialApp(home: CatalogHomeScreen()),
        ),
      ),
    );
    expect(find.text('Catalog is Empty'), findsOneWidget);
    expect(
      find.text('The catalog does not have any products yet.'),
      findsOneWidget,
    );
  });

  testWidgets('customers cannot dismiss catalog items to delete them', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);

    await tester.drag(
      find.text('Everyday Backpack').first,
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();

    expect(find.text('Everyday Backpack'), findsOneWidget);
    expect(find.text('UNDO'), findsNothing);
  });
}

Future<void> _pumpCatalogHome(WidgetTester tester) async {
  await tester.pumpWidget(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CatalogProvider()),
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(
          create: (_) => ThemeSettings(
            testPrefs,
            testPrefs.getBool('app_theme_dark_mode') ?? false,
          ),
        ),
      ],
      child: BlocProvider(
        create: (_) => AuthCubit(),
        child: const MaterialApp(home: CatalogHomeScreen()),
      ),
    ),
  );
}
