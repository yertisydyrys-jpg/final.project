import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_cubit.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_state.dart';
import 'package:flutter_hello_yer/models/catalog_item.dart';
import 'package:flutter_hello_yer/providers/cart_provider.dart';
import 'package:flutter_hello_yer/providers/catalog_provider.dart';
import 'package:flutter_hello_yer/providers/theme_settings.dart';
import 'package:flutter_hello_yer/repositories/auth_repository.dart';
import 'package:flutter_hello_yer/screens/admin_catalog_screen.dart';
import 'package:flutter_hello_yer/screens/catalog_home_screen.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SharedPreferences testPrefs;

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    testPrefs = await SharedPreferences.getInstance();
  });

  testWidgets('customer sees no admin menu and direct route is denied', (
    tester,
  ) async {
    final cubit = AuthCubit(repository: _TestAuthRepository(role: 'customer'));
    addTearDown(cubit.close);
    await cubit.login('customer@example.com', 'password');
    await tester.pumpWidget(_app(cubit, const CatalogHomeScreen()));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Manage catalog'), findsNothing);

    await tester.pumpWidget(_app(cubit, const AdminCatalogScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Access denied'), findsOneWidget);
    expect(find.text('Add item'), findsNothing);
  });

  testWidgets('server-confirmed admin sees catalog management actions', (
    tester,
  ) async {
    final cubit = AuthCubit(repository: _TestAuthRepository(role: 'admin'));
    addTearDown(cubit.close);
    await cubit.login('admin@example.com', 'password');
    await tester.pumpWidget(_app(cubit, const CatalogHomeScreen()));

    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Manage catalog'), findsOneWidget);

    await tester.tap(find.text('Manage catalog'));
    await tester.pumpAndSettle();
    expect(find.text('Add item'), findsOneWidget);
  });

  testWidgets('profile loading error never grants administrator access', (
    tester,
  ) async {
    final cubit = AuthCubit(
      repository: _TestAuthRepository(
        role: 'customer',
        profileError: const AuthProfileLoadException('profile unavailable'),
      ),
    );
    addTearDown(cubit.close);
    await cubit.login('customer@example.com', 'password');
    expect(cubit.state, isA<AuthProfileError>());

    await tester.pumpWidget(_app(cubit, const AdminCatalogScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Access denied'), findsOneWidget);
    expect(find.text('Add item'), findsNothing);
  });
}

Widget _app(AuthCubit cubit, Widget home) => MultiProvider(
  providers: [
    ChangeNotifierProvider(
      create: (_) => CatalogProvider(initialItems: _sampleItems),
    ),
    ChangeNotifierProvider(create: (_) => CartProvider()),
    ChangeNotifierProvider(create: (_) => ThemeSettings(testPrefs, false)),
  ],
  child: BlocProvider.value(
    value: cubit,
    child: MaterialApp(home: home),
  ),
);

final _sampleItems = <CatalogItem>[
  CatalogItem(
    id: 'item-1',
    title: 'Test item',
    description: 'Test item',
    imageUrl: '',
    price: 10,
    category: 'Test',
    rating: 0,
    publishedAt: DateTime.utc(2026),
  ),
];

class _TestAuthRepository implements AuthRepository {
  _TestAuthRepository({required this.role, this.profileError});

  final String role;
  final AuthProfileLoadException? profileError;

  AuthenticatedUser get _user => AuthenticatedUser(
    id: 'user-id',
    email: 'user@example.com',
    fullName: 'Test User',
    role: role,
  );

  @override
  Future<AuthenticatedUser> signIn(String email, String password) async {
    final error = profileError;
    if (error != null) throw error;
    return _user;
  }

  @override
  Future<AuthenticatedUser?> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async => _user;

  @override
  Future<AuthenticatedUser?> restoreSession() async => _user;

  @override
  Future<void> signOut() async {}
}
