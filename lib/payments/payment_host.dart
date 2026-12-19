import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../bloc/auth/auth_cubit.dart';
import '../bloc/auth/auth_state.dart';
import '../models/demo_payment.dart';
import '../providers/payment_controller.dart';
import '../repositories/payment_repository.dart';
import '../screens/payment_screen.dart';

/// Keeps links through GoPay sign-in, but never carries a wallet session
/// or a pending link from a signed-out GoPay account to another.
class PaymentHost extends StatefulWidget {
  const PaymentHost({
    required this.factory,
    required this.links,
    required this.initialLink,
    required this.sessions,
    required this.currentUser,
    required this.builder,
    super.key,
  });

  final PaymentFactory? factory;
  final Stream<Uri> links;
  final Future<Uri?> Function() initialLink;
  final Stream<String?> sessions;
  final String? Function() currentUser;
  final Widget Function(BuildContext, GlobalKey<NavigatorState>) builder;

  static void show(BuildContext context, [String? id]) =>
      context.findAncestorStateOfType<_PaymentHostState>()!._show(id);

  @override
  State<PaymentHost> createState() => _PaymentHostState();
}

class _PaymentHostState extends State<PaymentHost> {
  final _navigator = GlobalKey<NavigatorState>();
  late final PaymentController _payments;
  late final StreamSubscription<Uri> _links;
  late final StreamSubscription<String?> _sessions;
  late final StreamSubscription<AuthState> _auth;
  late final AuthCubit _cubit;
  String? _owner;
  String? _pending;
  bool _receivedLink = false;
  bool _visible = false;
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    _payments = PaymentController(widget.factory);
    _cubit = context.read<AuthCubit>();
    _auth = _cubit.stream.listen(_update);
    _sessions = widget.sessions.listen(
      (_) => _update(_cubit.state),
      onError: (Object _) => _update(const AuthInitial()),
    );
    _links = widget.links.listen(_receive, onError: (Object _) {});
    _update(_cubit.state);
    _readInitial();
  }

  Future<void> _readInitial() async {
    try {
      final uri = await widget.initialLink();
      if (mounted && !_receivedLink && uri != null) _receive(uri);
    } catch (_) {
      // Manual ID entry remains available without platform link support.
    }
  }

  void _update(AuthState state) {
    final id = state is AuthSuccess && state.userId == widget.currentUser()
        ? state.userId
        : null;
    if (_owner != null && _owner != id) _pending = null;
    _owner = id;
    _payments.setOwner(id);
    _schedule();
  }

  void _receive(Uri uri) {
    if (uri.scheme != 'gopay' ||
        uri.host != 'payment' ||
        uri.hasQuery ||
        uri.hasFragment ||
        uri.hasPort ||
        uri.userInfo.isNotEmpty) {
      return;
    }
    final id = paymentId(uri.toString());
    if (id == null) return;
    _receivedLink = true;
    if (_visible && _payments.requestedId == id) return;
    if (_visible &&
        !_payments.busy &&
        _payments.payment?.status != PaymentStatus.pending) {
      _pending = null;
      unawaited(_payments.open(id));
      return;
    }
    _pending = id;
    _schedule();
  }

  void _schedule() {
    if (_scheduled || _pending == null || _owner == null || _visible) return;
    _scheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      if (!mounted || _owner == null || _pending == null || _visible) return;
      final id = _pending;
      _pending = null;
      _show(id);
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  Future<void> _show(String? id) async {
    final nav = _navigator.currentState;
    if (_visible ||
        nav == null ||
        _owner == null ||
        widget.currentUser() != _owner) {
      return;
    }
    _visible = true;
    if (id != null) {
      unawaited(_payments.open(id));
    } else if (_payments.connected) {
      unawaited(_payments.refresh());
    } else {
      _payments.showWallet();
    }
    await nav.push(
      MaterialPageRoute<void>(builder: (_) => const PaymentScreen()),
    );
    if (!mounted) return;
    _visible = false;
    _schedule();
  }

  @override
  void dispose() {
    _links.cancel();
    _sessions.cancel();
    _auth.cancel();
    _payments.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider.value(
    value: _payments,
    child: Builder(builder: (context) => widget.builder(context, _navigator)),
  );
}
