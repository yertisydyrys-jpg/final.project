import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_cubit.dart';
import 'package:flutter_hello_yer/bloc/cart/cart_bloc.dart';
import 'package:flutter_hello_yer/screens/catalog_home_screen.dart';
import 'package:flutter_hello_yer/screens/main_feed_screen.dart';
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

  testWidgets(
    'finance is the embedded Home tab and Explore remains available',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await _pumpCatalogHome(tester);

      for (final width in [320, 360, 390, 430, 600, 1024]) {
        tester.view.physicalSize = Size(width.toDouble(), 800);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull, reason: 'Width: $width');
      }

      expect(find.byType(MainFeedScreen), findsOneWidget);
      expect(find.text('Total Balance'), findsOneWidget);
      expect(find.byType(Scaffold), findsOneWidget);
      final navigationBar = tester.widget<NavigationBar>(
        find.byType(NavigationBar),
      );
      expect(navigationBar.selectedIndex, 0);
      for (final label in [
        'Home',
        'Explore',
        'Favorites',
        'Notes',
        'Profile',
      ]) {
        expect(
          find.descendant(
            of: find.byType(NavigationBar),
            matching: find.text(label),
          ),
          findsOneWidget,
        );
      }

      await _tapTab(tester, 'Explore');
      expect(
        tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
        1,
      );
      expect(find.text('Everyday Backpack'), findsOneWidget);

      await _tapTab(tester, 'Profile');
      expect(find.text('Camera and Location Lab'), findsOneWidget);
      await tester.tap(find.text('Personal Finance'));
      await tester.pumpAndSettle();
      expect(find.text('Personal Finance'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (widget) => widget is MainFeedScreen && !widget.embedded,
        ),
        findsOneWidget,
      );
    },
  );

  testWidgets('shopping catalog and CartBloc remain reachable from Home', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);

    await tester.tap(find.byTooltip('Open shopping catalog'));
    await tester.pumpAndSettle();
    expect(find.text('Catalog'), findsOneWidget);

    await tester.tap(find.text('Add').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Open cart'));
    await tester.pumpAndSettle();

    expect(find.text('Laptop'), findsOneWidget);
    expect(find.text('TOTAL: \$899.99'), findsOneWidget);
  });

  testWidgets('feed opens full item details and pops back to the same tab', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);
    await _tapTab(tester, 'Explore');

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

    expect(find.text('Explore'), findsNWidgets(2));
    expect(find.text('Everyday Backpack'), findsOneWidget);
  });

  testWidgets('favorite action adds an item to the Favorites tab', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);
    await _tapTab(tester, 'Explore');

    await tester.tap(find.byTooltip('Add to favorites').first);
    await tester.pumpAndSettle();
    await _tapTab(tester, 'Favorites');

    expect(find.text('Everyday Backpack'), findsOneWidget);
  });

  testWidgets('Notes tab saves notes and Profile shows dark mode', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);

    await _tapTab(tester, 'Notes');
    await tester.enterText(find.byType(TextField), 'Persisted note');
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Persisted note'), findsOneWidget);
    expect(testPrefs.getString('notes_list'), contains('Persisted note'));

    await _tapTab(tester, 'Profile');
    expect(find.text('Account type'), findsOneWidget);
    expect(find.text('Dark mode'), findsOneWidget);
  });

  testWidgets('Profile opens Help and Billing and returns to Profile', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);
    await _tapTab(tester, 'Profile');

    await tester.ensureVisible(find.text('Help and support'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Help and support'));
    await tester.pumpAndSettle();
    expect(find.text('About reset account password'), findsOneWidget);

    await tester.tap(find.text('Billing and Subscriptions').first);
    await tester.pumpAndSettle();
    expect(find.text('Request a refund'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('About reset account password'), findsOneWidget);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Account type'), findsOneWidget);
    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      4,
    );
  });

  testWidgets('AppBar back button pops the detail route', (tester) async {
    await _pumpCatalogHome(tester);
    await _tapTab(tester, 'Explore');

    await tester.tap(find.text('Everyday Backpack').first);
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.text('Explore'), findsNWidgets(2));
  });

  testWidgets('view toggle switches the feed to a two-column grid', (
    tester,
  ) async {
    await _pumpCatalogHome(tester);
    await _tapTab(tester, 'Explore');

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
    catalog.selectTab(1);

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
    await _tapTab(tester, 'Explore');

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
        child: BlocProvider(
          create: (_) => CartBloc(),
          child: const MaterialApp(home: CatalogHomeScreen()),
        ),
      ),
    ),
  );
}

Future<void> _tapTab(WidgetTester tester, String label) async {
  await tester.tap(
    find.descendant(of: find.byType(NavigationBar), matching: find.text(label)),
  );
  await tester.pumpAndSettle();
}
