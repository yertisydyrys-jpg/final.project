import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show AuthException;

import '../models/demo_payment.dart';
import '../repositories/payment_repository.dart';

class PaymentController extends ChangeNotifier {
  PaymentController(this._factory);
  final PaymentFactory? _factory;
  String? _owner;
  PaymentRepository? _client;
  bool _connected = false;
  bool _busy = false;
  WalletOverview _overview = const WalletOverview();
  DemoPayment? _payment;
  String? _message;
  String? _requestedId;

  bool get configured => _factory != null;
  bool get authorized => _owner != null;
  bool get connected => _connected;
  bool get busy => _busy;
  WalletOverview get overview => _overview;
  DemoPayment? get payment => _payment;
  String? get message => _message;
  String? get requestedId => _requestedId;

  void setOwner(String? userId) {
    if (userId == _owner) return;
    _owner = userId;
    disconnect();
  }

  void _clear() {
    final old = _client;
    _client = null;
    _busy = false;
    _connected = false;
    _overview = const WalletOverview();
    _payment = null;
    _message = null;
    _requestedId = null;
    if (old != null) unawaited(old.close());
  }

  void disconnect() {
    _clear();
    notifyListeners();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  void showWallet() {
    if (_busy) return;
    _requestedId = null;
    _message = null;
    _payment = null;
    notifyListeners();
  }

  Future<void> connect(String email, String password) async {
    if (!configured || !authorized || _busy || _connected) return;
    if (email.trim().isEmpty || password.isEmpty) {
      _message = 'Enter your Fuel Health email and password.';
      notifyListeners();
      return;
    }
    final api = _factory!();
    _client = api;
    await _run(api, () async {
      await api
          .signIn(email.trim(), password)
          .timeout(const Duration(seconds: 20));
      if (_client != api) return;
      _connected = true;
      if (_requestedId != null) {
        await _read(api, _requestedId!);
      } else {
        await _loadWallet(api);
      }
    });
  }

  Future<void> refresh() async {
    final api = _client;
    if (!_connected || api == null || _busy) return;
    showWallet();
    await _run(api, () => _loadWallet(api));
  }

  Future<void> _loadWallet(PaymentRepository api) async {
    final data = await api.overview().timeout(const Duration(seconds: 20));
    if (_client == api) _overview = data;
  }

  Future<void> open(String input) async {
    if (!authorized || _busy) return;
    _payment = null;
    _requestedId = paymentId(input);
    _message = _requestedId == null
        ? 'Enter the payment ID or link from Fuel Health.'
        : null;
    final api = _client;
    if (_requestedId == null || !_connected || api == null) {
      notifyListeners();
      return;
    }
    await _run(api, () => _read(api, _requestedId!));
  }

  Future<void> _read(PaymentRepository api, String id) async {
    final data = await api.lookup(id).timeout(const Duration(seconds: 15));
    if (_client != api) return;
    if (data.intentId != id) throw const FormatException('Payment mismatch');
    _payment = data;
    _overview = _overview.withPayment(data);
  }

  Future<void> confirm() async {
    final api = _client;
    final order = _payment;
    if (_busy ||
        !_connected ||
        api == null ||
        order == null ||
        order.status != PaymentStatus.pending ||
        order.amountCents > order.wallet.balanceCents) {
      return;
    }
    await _run(api, () async {
      // Each intent can be debited only once. Its UUID is a stable confirmation
      // key across taps, restarts and network retries, scoped to the buyer.
      final paid = await api
          .confirm(order.intentId, order.intentId)
          .timeout(const Duration(seconds: 20));
      if (_client != api) return;
      if (paid.intentId != order.intentId ||
          paid.orderId != order.orderId ||
          paid.amountCents != order.amountCents ||
          !listEquals(paid.lines, order.lines) ||
          paid.status != PaymentStatus.paid ||
          paid.receipt == null) {
        throw const FormatException('Unverified debit');
      }
      _overview = _overview.withPayment(paid);
      _payment = paid;
    }, confirming: true);
  }

  Future<void> _run(
    PaymentRepository api,
    Future<void> Function() task, {
    bool confirming = false,
  }) async {
    _busy = true;
    _message = null;
    notifyListeners();
    try {
      await task();
    } catch (error) {
      if (_client != api) return;
      if (!_connected || error is AuthException) {
        final id = _requestedId;
        _clear();
        _requestedId = id;
      }
      // On a lost confirmation response the only next step is a status read.
      if (confirming) _payment = null;
      _message = paymentError(error);
    } finally {
      if (_client == api || _client == null && authorized && _message != null) {
        _busy = false;
        notifyListeners();
      }
    }
  }
}
