import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show SupabaseClient;
import 'package:flutter_hello_yer/bloc/auth/auth_cubit.dart';
import 'package:flutter_hello_yer/bloc/auth/auth_state.dart';
import 'package:flutter_hello_yer/main.dart' show isGoPayAuthCallback;
import 'package:flutter_hello_yer/models/demo_payment.dart';
import 'package:flutter_hello_yer/payments/payment_host.dart';
import 'package:flutter_hello_yer/providers/payment_controller.dart';
import 'package:flutter_hello_yer/repositories/payment_repository.dart';
import 'package:flutter_hello_yer/screens/main_feed_screen.dart';
import 'package:flutter_hello_yer/screens/payment_screen.dart';
import 'package:flutter_hello_yer/theme/gopay_theme.dart';

const intent = '154bb0ad-cace-44aa-b000-555555555555';
const order = '254bb0ad-cace-44aa-b000-555555555555';
const receipt = '354bb0ad-cace-44aa-b000-555555555555';
const link = 'gopay://payment/$intent';

Map<String, dynamic> response(String status) => {
  'payment_intent_id': intent,
  'order_id': order,
  'merchant': 'Fuel Health',
  'status': status,
  'currency': 'USD',
  'amount_cents': 10998,
  'balance_cents': status == 'paid' ? 831032 : 842030,
  'card_last4': '8842',
  'expires_at': '2030-01-02T06:00:00Z',
  'items': [
    {
      'product_id': 1,
      'title': 'Gold Standard Whey',
      'quantity': 2,
      'unit_price_cents': 5499,
    },
  ],
  if (status == 'paid') ...{
    'receipt_id': receipt,
    'transaction_id': '454bb0ad-cace-44aa-b000-555555555555',
    'balance_after_cents': 831032,
    'paid_at': '2030-01-02T05:48:02Z',
  },
};

class _Store implements PaymentRepository {
  final debits = <String>[];
  final lookups = <String>[];
  String status = 'pending_payment';
  bool lostResponse = false;
  bool closed = false;
  int? balance;
  String responseId = intent;
  Completer<void>? pause;
  @override
  Future<void> signIn(String email, String password) async {}
  @override
  Future<void> close() async {
    closed = true;
  }

  @override
  Future<WalletOverview> overview() async => WalletOverview.fromRows(
    response(status),
    [
      {
        'id': intent,
        'orders': response(status),
        'expires_at': '2030-01-02T06:00:00Z',
      },
    ],
    status == 'paid'
        ? [
            {
              'currency': 'USD',
              'payment_intent_id': intent,
              'debit_cents': 10998,
              'created_at': '2030-01-02T05:48:02Z',
            },
          ]
        : [],
  );
  @override
  Future<DemoPayment> lookup(String id) async {
    lookups.add(id);
    return DemoPayment.fromJson({
      ...response(status),
      'payment_intent_id': responseId,
      if (balance != null) 'balance_cents': balance,
    });
  }

  @override
  Future<DemoPayment> confirm(String id, String key) async {
    expect(id, intent);
    debits.add(key);
    if (pause != null) await pause!.future;
    status = 'paid';
    if (lostResponse) throw TimeoutException('lost response');
    return DemoPayment.fromJson({
      ...response(status),
      'payment_intent_id': responseId,
    });
  }
}

class _Auth extends AuthCubit {
  void enter() => emit(
    const AuthSuccess(
      userId: 'viewer',
      username: 'Viewer',
      email: 'viewer@example.com',
      role: 'customer',
    ),
  );
}

void main() {
  test(
    'Supabase sends owner-filtered reads and only UUIDs to payment RPCs',
    () async {
      final calls = <String>[];
      const buyer = '554bb0ad-cace-44aa-b000-555555555555';
      final transport = MockClient((request) async {
        final path = request.url.path;
        calls.add(path);
        http.Response reply(Object data) => http.Response(
          jsonEncode(data),
          200,
          request: request,
          headers: {'content-type': 'application/json'},
        );
        switch (path) {
          case '/auth/v1/token':
            return reply({
              'access_token': 'fixture',
              'token_type': 'bearer',
              'refresh_token': 'test',
              'user': {'id': buyer},
            });
          case '/auth/v1/logout':
            expect(request.url.queryParameters['scope'], 'local');
            return http.Response('', 204);
          case '/rest/v1/wallets':
          case '/rest/v1/payment_intents':
          case '/rest/v1/wallet_transactions':
            expect(request.url.queryParameters['user_id'], 'eq.$buyer');
            expect(request.method, 'GET');
            if (path.endsWith('wallets')) {
              return reply([response('pending_payment')]);
            }
            if (path.endsWith('payment_intents')) {
              expect(
                request.url.queryParameters['orders.status'],
                'eq.pending_payment',
              );
              return reply([
                {
                  'id': intent,
                  'expires_at': '2030-01-02T06:00:00Z',
                  'orders': response('pending_payment'),
                },
              ]);
            }
            return reply([]);
          case '/rest/v1/rpc/get_demo_payment':
            expect(request.method, 'POST');
            expect(jsonDecode(request.body), {'p_payment_intent_id': intent});
            return reply(response('pending_payment'));
          case '/rest/v1/rpc/confirm_demo_payment':
            expect(request.method, 'POST');
            expect(jsonDecode(request.body), {
              'p_payment_intent_id': intent,
              'p_idempotency_key': intent,
            });
            return reply(response('paid'));
          default:
            throw StateError('Unexpected endpoint');
        }
      });
      final client = SupabaseClient(
        'https://example.invalid',
        'test',
        httpClient: transport,
      );
      final store = SupabasePayments(client);
      try {
        await store.signIn('buyer@example.com', 'fixture');
        final summary = await store.overview();
        expect(summary.wallet?.balanceCents, 842030);
        expect(summary.pending.single.intentId, intent);
        expect((await store.lookup(intent)).status, PaymentStatus.pending);
        expect((await store.confirm(intent, intent)).receipt?.id, receipt);
      } finally {
        await store.close();
        transport.close();
      }
      expect(calls.last, '/auth/v1/logout');
      expect(calls, hasLength(7));
    },
  );

  late PaymentController controller;
  late _Store api;
  setUp(() {
    api = _Store();
    controller = PaymentController(() => api)..setOwner('viewer');
  });
  tearDown(() => controller.dispose());

  Future<void> connect() => controller.connect('buyer@example.com', 'fixture');

  test('only payment UUIDs or exact scheme links can request lookup', () {
    expect(paymentId(intent), intent);
    expect(paymentId(link), intent);
    for (final bad in [
      '$link?amount=1',
      '$link#other',
      'gopay://wrong/$intent',
      'gopay://payment/$intent/extra',
      'https://payment/$intent',
      'gopay://payment/foo',
      '',
    ]) {
      expect(paymentId(bad), isNull, reason: bad);
    }
    expect(isGoPayAuthCallback(Uri.parse('$link?code=anything')), isFalse);
    expect(
      isGoPayAuthCallback(Uri.parse('https://example.org/auth?code=anything')),
      isTrue,
    );
  });

  test(
    'bad totals, unsupported cards and incomplete receipts are rejected',
    () {
      for (final bad in [
        {'amount_cents': 1},
        {'merchant': 'Other'},
        {'card_last4': '0000'},
        {'currency': 'EUR'},
        {'receipt_id': null},
        {'transaction_id': null},
        {'items': []},
      ]) {
        expect(
          () => DemoPayment.fromJson({...response('paid'), ...bad}),
          throwsFormatException,
        );
      }
    },
  );

  test('a link pending at login only reads the order', () async {
    await controller.open(link);
    expect(api.lookups, isEmpty);
    await connect();
    expect(api.lookups, [intent]);
    expect(api.debits, isEmpty);
    expect(controller.payment?.amountCents, 10998);
    expect(controller.overview.wallet?.balanceCents, 842030);
  });

  test(
    'manual entry and double confirm issue one debit and retain a receipt',
    () async {
      await connect();
      await controller.open(intent);
      api.pause = Completer<void>();
      final first = controller.confirm();
      await controller.confirm();
      api.pause!.complete();
      await first;
      expect(api.debits, [intent]);
      expect(controller.payment!.receipt!.id, receipt);
      expect(controller.overview.wallet!.balanceCents, 831032);
      expect(controller.overview.history.single.debitCents, 10998);
      expect(controller.overview.pending, isEmpty);
      await controller.open(intent);
      await controller.confirm();
      expect(api.debits, hasLength(1));
      expect(controller.overview.history, hasLength(1));
    },
  );

  test(
    'insufficient funds, paid and expired orders cannot be charged',
    () async {
      await connect();
      for (final status in ['expired', 'pending_payment', 'paid']) {
        api.status = status;
        api.balance = 100;
        await controller.open(intent);
        expect(controller.payment, isNotNull);
        await controller.confirm();
      }
      expect(api.debits, isEmpty);
    },
  );

  test(
    'lost confirmation obtains the receipt via a read without a second charge',
    () async {
      await connect();
      await controller.open(intent);
      api.lostResponse = true;
      await controller.confirm();
      expect(controller.payment, isNull);
      expect(controller.requestedId, intent);
      await controller.confirm();
      await controller.open(controller.requestedId!);
      expect(api.debits, [intent]);
      expect(controller.payment?.receipt?.id, receipt);
    },
  );

  test('wrong intent fails closed on lookup and confirmation', () async {
    await connect();
    api.responseId = order;
    await controller.open(intent);
    expect(controller.payment, isNull);
    expect(controller.message, isNotNull);
    api.responseId = intent;
    await controller.open(intent);
    api.responseId = order;
    await controller.confirm();
    expect(controller.payment, isNull);
    expect(controller.overview.history, isEmpty);
  });

  test('switching GoPay owner isolates a late confirmation', () async {
    await connect();
    await controller.open(intent);
    api.pause = Completer<void>();
    final result = controller.confirm();
    controller.setOwner('someone-else');
    api.pause!.complete();
    await result;
    expect(api.closed, isTrue);
    expect(controller.connected, isFalse);
    expect(controller.payment, isNull);
    expect(controller.overview.wallet, isNull);
    expect(controller.requestedId, isNull);
  });

  Future<(_Auth, StreamController<Uri>)> pumpHost(
    WidgetTester tester, {
    bool cold = false,
  }) async {
    final cubit = _Auth();
    final links = StreamController<Uri>.broadcast();
    addTearDown(links.close);
    addTearDown(cubit.close);
    tester.view.physicalSize = const Size(320, 720);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      BlocProvider<AuthCubit>.value(
        value: cubit,
        child: PaymentHost(
          factory: () => api,
          links: links.stream,
          initialLink: () async => cold ? Uri.parse(link) : null,
          currentUser: () => 'viewer',
          sessions: const Stream.empty(),
          builder: (context, nav) => MaterialApp(
            navigatorKey: nav,
            theme: cold ? GoPayTheme.dark : GoPayTheme.light,
            home: const MainFeedScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return (cubit, links);
  }

  Future<void> tap(WidgetTester tester, String text) async {
    await tester.ensureVisible(find.text(text));
    await tester.pumpAndSettle();
    await tester.tap(find.text(text));
    await tester.pumpAndSettle();
  }

  Future<void> login(WidgetTester tester) async {
    await tester.enterText(find.byType(TextField).first, 'buyer@example.com');
    await tester.enterText(find.byType(TextField).last, 'fixture');
    await tap(tester, 'Connect account');
  }

  testWidgets(
    'cold start waits for GoPay and Fuel Health, reviews before paying',
    (tester) async {
      final (cubit, links) = await pumpHost(tester, cold: true);
      expect(find.byType(PaymentScreen), findsNothing);
      cubit.enter();
      await tester.pumpAndSettle();
      expect(find.text('Connect Fuel Health'), findsOneWidget);
      links.add(Uri.parse(link));
      await tester.pumpAndSettle();
      await login(tester);
      expect(api.debits, isEmpty);
      expect(find.text('Gold Standard Whey'), findsOneWidget);
      expect(find.text('Demo card •••• 8842'), findsOneWidget);
      await tap(tester, 'Confirm \$109.98');
      expect(api.debits, [intent]);
      expect(find.text('Payment complete'), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w is SelectableText && (w.data ?? '').contains(receipt),
        ),
        findsOneWidget,
      );
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byType(PaymentScreen), findsNothing);
      expect(find.text('\$8,310.32'), findsOneWidget);
      expect(find.text('Fuel Health · −\$109.98'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets('wallet manual input and warm link do not initiate a debit', (
    tester,
  ) async {
    final (cubit, links) = await pumpHost(tester);
    cubit.enter();
    await tester.pumpAndSettle();
    links.add(Uri.parse('$link?amount=500'));
    await tester.pumpAndSettle();
    expect(find.byType(PaymentScreen), findsNothing);
    await tap(tester, 'Fuel Health payments');
    await login(tester);
    expect(find.text('Pending payments'), findsOneWidget);
    await tester.enterText(find.byType(TextField), intent);
    await tap(tester, 'Review order');
    expect(find.text('Review payment'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    links.add(Uri.parse(link));
    await tester.pumpAndSettle();
    expect(find.text('Review payment'), findsOneWidget);
    expect(api.lookups, [intent, intent]);
    expect(api.debits, isEmpty);
    expect(tester.takeException(), isNull);
  });
}
