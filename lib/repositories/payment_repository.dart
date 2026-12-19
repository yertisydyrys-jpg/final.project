import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/demo_payment.dart';

abstract interface class PaymentRepository {
  Future<void> signIn(String email, String password);
  Future<WalletOverview> overview();
  Future<DemoPayment> lookup(String id);
  Future<DemoPayment> confirm(String id, String key);
  Future<void> close();
}

typedef PaymentFactory = PaymentRepository Function();

PaymentFactory? paymentFactory(String primaryUrl) {
  const url = String.fromEnvironment('FUEL_SUPABASE_URL');
  const key = String.fromEnvironment('FUEL_SUPABASE_PUBLISHABLE_KEY');
  final uri = Uri.tryParse(url);
  if (uri == null ||
      uri.scheme != 'https' ||
      !uri.host.endsWith('.supabase.co') ||
      uri.host == Uri.parse(primaryUrl).host ||
      uri.userInfo.isNotEmpty ||
      !key.startsWith('sb_publishable_')) {
    return null;
  }
  // A standalone client has no Flutter session store or callback handler.
  return () => SupabasePayments(SupabaseClient(url, key));
}

class SupabasePayments implements PaymentRepository {
  SupabasePayments(this._client);
  final SupabaseClient _client;
  String? _buyer;

  @override
  Future<void> signIn(String email, String password) async {
    final result = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
    _buyer = result.session?.user.id;
    _requireBuyer();
  }

  String _requireBuyer() {
    final user = _client.auth.currentSession?.user.id;
    if (user == null || user != _buyer) {
      throw const AuthException('Session unavailable');
    }
    return user;
  }

  @override
  Future<WalletOverview> overview() async {
    final buyer = _requireBuyer();
    final wallet = await _client
        .from('wallets')
        .select('balance_cents,currency,card_last4')
        .eq('user_id', buyer)
        .maybeSingle();
    if (wallet == null) return const WalletOverview();
    final pending = await _client
        .from('payment_intents')
        .select('id,expires_at,orders!inner(status,amount_cents,currency)')
        .eq('user_id', buyer)
        .eq('orders.status', 'pending_payment')
        .gt('expires_at', DateTime.now().toUtc().toIso8601String())
        .order('expires_at', ascending: false)
        .limit(20);
    final debits = await _client
        .from('wallet_transactions')
        .select('payment_intent_id,debit_cents,currency,created_at')
        .eq('user_id', buyer)
        .order('created_at', ascending: false)
        .limit(50);
    _requireBuyer();
    return WalletOverview.fromRows(wallet, pending, debits);
  }

  @override
  Future<DemoPayment> lookup(String id) => _rpc('get_demo_payment', id);

  @override
  Future<DemoPayment> confirm(String id, String key) =>
      _rpc('confirm_demo_payment', id, key);

  Future<DemoPayment> _rpc(String name, String id, [String? key]) async {
    _requireBuyer();
    final data = await _client.rpc(
      name,
      params: {'p_payment_intent_id': id, 'p_idempotency_key': ?key},
    );
    _requireBuyer();
    return DemoPayment.fromJson(data as Map<String, dynamic>);
  }

  @override
  Future<void> close() async {
    _buyer = null;
    try {
      await _client.auth
          .signOut(scope: SignOutScope.local)
          .timeout(const Duration(seconds: 5));
    } catch (_) {
      // Local disposal must also work offline.
    } finally {
      await _client.dispose();
    }
  }
}

String paymentError(Object error) {
  if (error is AuthException) {
    return 'Check your Fuel Health login and try again.';
  }
  if (error is PostgrestException) {
    if (const {'PGRST202', 'PGRST205', '42P01', '42883'}.contains(error.code)) {
      return 'Demo payments are not enabled on this server yet.';
    }
    return switch (error.message) {
      'payment_not_found' => 'No matching order for this Fuel Health account.',
      'payment_expired' =>
        'Payment expired. Start a new checkout in Fuel Health.',
      'insufficient_balance' => 'Not enough demo funds.',
      'product_unavailable' =>
        'Stock or price changed. Check the order in Fuel Health.',
      'authentication_required' => 'Reconnect your Fuel Health account.',
      'idempotency_conflict' =>
        'Check your transaction history before retrying.',
      _ => 'Cannot verify the order. Please retry.',
    };
  }
  if (error is FormatException || error is TypeError) {
    return 'The server returned incomplete payment details. Check the order again.';
  }
  return 'Could not reach Fuel Health. Check your connection and try again.';
}
