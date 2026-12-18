import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_cubit.dart';
import 'package:flutter_hello_yer/screens/login_screen.dart';
import 'package:flutter_hello_yer/theme/gopay_theme.dart';
import 'package:flutter_hello_yer/widgets/balance_card.dart';

void main() {
  test('light and dark themes use GoPay tokens with readable contrast', () {
    final pairs = [
      (GoPayTheme.light, Colors.white),
      (GoPayTheme.dark, GoPayTheme.darkBackground),
    ];

    for (final (theme, onPrimary) in pairs) {
      final scheme = theme.colorScheme;
      expect(scheme.brightness, theme.brightness);
      expect(
        _contrastRatio(scheme.onPrimary, scheme.primary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.onSecondary, scheme.secondary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.onTertiary, scheme.tertiary),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.onError, scheme.error),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.onSurface, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.secondary, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.tertiary, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(
        _contrastRatio(scheme.error, scheme.surface),
        greaterThanOrEqualTo(4.5),
      );
      expect(scheme.onPrimary, onPrimary);
    }

    expect(
      GoPayTheme.light.scaffoldBackgroundColor,
      GoPayTheme.lightBackground,
    );
    expect(GoPayTheme.dark.scaffoldBackgroundColor, GoPayTheme.darkBackground);
    expect(GoPayTheme.light.colorScheme.surface, GoPayTheme.lightSurface);
    expect(GoPayTheme.dark.colorScheme.surface, GoPayTheme.darkSurface);
    expect(GoPayTheme.light.colorScheme.onSurface, GoPayTheme.lightNavy);
    expect(GoPayTheme.dark.colorScheme.onSurface, GoPayTheme.darkNavy);
    expect(GoPayTheme.light.colorScheme.primary, GoPayTheme.lightPrimary);
    expect(GoPayTheme.dark.colorScheme.primary, GoPayTheme.darkPrimary);
    expect(GoPayTheme.light.colorScheme.secondary, GoPayTheme.lightSecondary);
    expect(GoPayTheme.dark.colorScheme.secondary, GoPayTheme.darkSecondary);
    expect(GoPayTheme.light.colorScheme.tertiary, GoPayTheme.lightIncome);
    expect(GoPayTheme.dark.colorScheme.tertiary, GoPayTheme.darkIncome);
    expect(GoPayTheme.light.colorScheme.error, GoPayTheme.lightExpense);
    expect(GoPayTheme.dark.colorScheme.error, GoPayTheme.darkExpense);
  });

  testWidgets('LoginScreen adapts to both theme surfaces', (tester) async {
    for (final theme in [GoPayTheme.light, GoPayTheme.dark]) {
      await tester.pumpWidget(
        BlocProvider(
          create: (_) => AuthCubit(),
          child: MaterialApp(
            key: ValueKey(theme.brightness),
            theme: theme,
            home: const LoginScreen(),
          ),
        ),
      );

      expect(find.text('Sign in'), findsNWidgets(2));
      final signInTitle = find.text('Sign in').first;
      final card = tester.widget<Container>(
        find.ancestor(of: signInTitle, matching: find.byType(Container)).first,
      );
      expect(
        (card.decoration! as BoxDecoration).color,
        theme.colorScheme.surface,
      );
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets(
    'BalanceCard avoids overflow at narrow width with large text in both themes',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(320, 800);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final theme in [GoPayTheme.light, GoPayTheme.dark]) {
        await tester.pumpWidget(
          MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 800),
              textScaler: TextScaler.linear(2),
            ),
            child: MaterialApp(
              theme: theme,
              home: const Scaffold(
                body: SingleChildScrollView(
                  padding: EdgeInsets.all(16),
                  child: BalanceCard(
                    balance: 8420.30,
                    income: 3500,
                    expense: 219.70,
                  ),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Total Balance'), findsOneWidget);
        expect(tester.takeException(), isNull);
      }
    },
  );
}

double _contrastRatio(Color foreground, Color background) {
  final foregroundLuminance = foreground.computeLuminance();
  final backgroundLuminance = background.computeLuminance();
  final lighter = math.max(foregroundLuminance, backgroundLuminance);
  final darker = math.min(foregroundLuminance, backgroundLuminance);
  return (lighter + 0.05) / (darker + 0.05);
}
