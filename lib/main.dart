import 'package:app_links/app_links.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'bloc/auth/auth_cubit.dart';
import 'bloc/cart/cart_bloc.dart';
import 'payments/payment_host.dart';
import 'providers/cart_provider.dart';
import 'providers/catalog_provider.dart';
import 'providers/theme_settings.dart';
import 'repositories/auth_repository.dart';
import 'repositories/catalog_repository.dart';
import 'repositories/payment_repository.dart';
import 'screens/login_screen.dart';
import 'theme/gopay_theme.dart';

// Keep payment links out of the primary Supabase auth callback handler.
bool isGoPayAuthCallback(Uri uri) {
  if (uri.scheme == 'gopay') return false;
  const keys = [
    'code',
    'access_token',
    'error',
    'error_code',
    'error_description',
  ];
  try {
    final fragment = Uri.splitQueryString(uri.fragment);
    return keys.any(
      (key) =>
          uri.queryParameters.containsKey(key) || fragment.containsKey(key),
    );
  } on FormatException {
    return false;
  }
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final initialDarkMode = prefs.getBool('app_theme_dark_mode') ?? false;
  const supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  const supabasePublishableKey = String.fromEnvironment(
    'SUPABASE_PUBLISHABLE_KEY',
  );
  SupabaseClient? supabaseClient;
  String? supabaseInitializationError;

  if (supabaseUrl.isNotEmpty && supabasePublishableKey.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        publishableKey: supabasePublishableKey,
        authOptions: const FlutterAuthClientOptions(
          detectSessionInUriPredicate: isGoPayAuthCallback,
        ),
      );
      supabaseClient = Supabase.instance.client;
    } on Exception catch (error) {
      supabaseInitializationError = 'Could not initialize Supabase: $error';
    }
  }

  final client = supabaseClient;
  final Widget root;
  if (client == null) {
    root = ChangeNotifierProvider<ThemeSettings>(
      create: (_) => ThemeSettings(prefs, initialDarkMode),
      child: ExpenseTrackerApp(
        home: SupabaseSetupScreen(
          initializationError: supabaseInitializationError,
        ),
      ),
    );
  } else {
    root = MultiBlocProvider(
      providers: [
        BlocProvider<AuthCubit>(
          create: (_) =>
              AuthCubit(repository: AuthRepository(client))..restoreSession(),
        ),
        BlocProvider<CartBloc>(create: (_) => CartBloc()),
      ],
      child: ChangeNotifierProvider<ThemeSettings>(
        create: (_) => ThemeSettings(prefs, initialDarkMode),
        child: ChangeNotifierProvider(
          create: (_) => CartProvider(),
          child: ChangeNotifierProvider(
            create: (_) => CatalogProvider(
              repository: SupabaseCatalogRepository(client),
              initialItems: const [],
            )..loadProducts(),
            child: const ConfiguredExpenseTrackerApp(),
          ),
        ),
      ),
    );
  }

  runApp(root);
}

class ExpenseTrackerApp extends StatelessWidget {
  const ExpenseTrackerApp({required this.home, super.key});

  final Widget home;

  @override
  Widget build(BuildContext context) => _buildApp(context, home);
}

class ConfiguredExpenseTrackerApp extends StatelessWidget {
  const ConfiguredExpenseTrackerApp({super.key});

  @override
  Widget build(BuildContext context) {
    final client = Supabase.instance.client;
    final links = AppLinks();
    return PaymentHost(
      factory: paymentFactory(const String.fromEnvironment('SUPABASE_URL')),
      links: links.uriLinkStream,
      initialLink: links.getInitialLink,
      sessions: client.auth.onAuthStateChange.map(
        (event) => event.session?.user.id,
      ),
      currentUser: () => client.auth.currentUser?.id,
      builder: (context, navigator) =>
          _buildApp(context, const LoginScreen(), navigator),
    );
  }
}

Widget _buildApp(
  BuildContext context,
  Widget home, [
  GlobalKey<NavigatorState>? navigator,
]) {
  final isDarkMode = context.watch<ThemeSettings>().isDarkMode;
  return MaterialApp(
    navigatorKey: navigator,
    debugShowCheckedModeBanner: false,
    title: 'GoPay',
    scrollBehavior: const MaterialScrollBehavior().copyWith(
      dragDevices: {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
      },
    ),
    theme: GoPayTheme.light,
    darkTheme: GoPayTheme.dark,
    themeMode: isDarkMode ? ThemeMode.dark : ThemeMode.light,
    home: home,
  );
}

class SupabaseSetupScreen extends StatelessWidget {
  const SupabaseSetupScreen({this.initializationError, super.key});

  final String? initializationError;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Icon(
                      Icons.cloud_off_outlined,
                      size: 40,
                      color: Color(0xFF02569B),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Supabase setup required',
                      style: Theme.of(context).textTheme.headlineSmall,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      initializationError ??
                          'Set SUPABASE_URL and SUPABASE_PUBLISHABLE_KEY '
                              'in supabase_config.json to use this app.',
                    ),
                    const SizedBox(height: 16),
                    const SelectableText(
                      'Copy supabase_config.example.json to '
                      'supabase_config.json, fill in your project values, '
                      'then run: flutter run --dart-define-from-file=supabase_config.json',
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
