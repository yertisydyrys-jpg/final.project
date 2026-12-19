import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/demo_payment.dart';
import '../providers/payment_controller.dart';
import '../widgets/payment_details.dart';
import '../widgets/wallet_panel.dart';

class PaymentScreen extends StatelessWidget {
  const PaymentScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PaymentController>();
    final payment = state.payment;
    final request = state.requestedId;
    return PopScope(
      canPop: !state.busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(payment?.receipt != null ? 'Receipt' : 'GoPay wallet'),
        ),
        body: SafeArea(
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 560),
              child: ListView(
                key: ValueKey((state.connected, request, payment?.status)),
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 32),
                children: [
                  if (state.busy) const LinearProgressIndicator(),
                  if (state.message != null) ...[
                    Card(
                      color: Theme.of(context).colorScheme.errorContainer,
                      child: Padding(
                        padding: const EdgeInsets.all(14),
                        child: Text(
                          state.message!,
                          style: TextStyle(
                            color: Theme.of(context)
                                .colorScheme
                                .onErrorContainer,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  if (!state.authorized)
                    const Text('Sign in to GoPay to access the wallet.')
                  else if (!state.configured)
                    const Text(
                      'Fuel Health payments are not configured for this build. Start GoPay with the demo payment settings.',
                    )
                  else if (!state.connected)
                    _Connect(controller: state)
                  else if (payment != null)
                    PaymentDetails(controller: state, payment: payment)
                  else if (request != null) ...[
                    const Text('Fuel Health order'),
                    const SizedBox(height: 8),
                    SelectableText(request),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: state.busy ? null : () => state.open(request),
                      child: const Text('Check payment status'),
                    ),
                    TextButton(
                      onPressed: state.busy ? null : state.refresh,
                      child: const Text('Back to wallet'),
                    ),
                  ] else
                    _Wallet(controller: state),
                  if (state.connected && payment == null)
                    TextButton(
                      onPressed: state.busy ? null : state.disconnect,
                      child: const Text('Disconnect Fuel Health'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Connect extends StatefulWidget {
  const _Connect({required this.controller});
  final PaymentController controller;
  @override
  State<_Connect> createState() => _ConnectState();
}

class _ConnectState extends State<_Connect> {
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    if (widget.controller.busy) return;
    final password = _password.text;
    _password.clear();
    widget.controller.connect(_email.text, password);
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const WalletCard(wallet: null),
        const SizedBox(height: 20),
        Text(
          'Connect Fuel Health',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        Text(
          state.requestedId == null
              ? 'Sign in with your Fuel Health account to view orders and receipts.'
              : 'Sign in with the Fuel Health account that placed this order. You will review the total before paying.',
        ),
        const SizedBox(height: 8),
        const Text(
          'This demo session ends when you close the app or sign out of GoPay.',
        ),
        const SizedBox(height: 20),
        TextField(
          controller: _email,
          enabled: !state.busy,
          autocorrect: false,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          decoration: const InputDecoration(
            labelText: 'Fuel Health email',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          controller: _password,
          enabled: !state.busy,
          obscureText: true,
          autocorrect: false,
          enableSuggestions: false,
          onSubmitted: (_) => _submit(),
          decoration: const InputDecoration(
            labelText: 'Fuel Health password',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: state.busy ? null : _submit,
          child: const Text('Connect account'),
        ),
      ],
    );
  }
}

class _Wallet extends StatefulWidget {
  const _Wallet({required this.controller});
  final PaymentController controller;
  @override
  State<_Wallet> createState() => _WalletState();
}

class _WalletState extends State<_Wallet> {
  final _input = TextEditingController();
  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.controller;
    final data = state.overview;
    final style = Theme.of(context).textTheme.titleMedium;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WalletCard(wallet: data.wallet),
        const SizedBox(height: 16),
        if (!state.busy && data.wallet == null && state.message == null)
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text(
              'Create your first order in Fuel Health to activate this demo wallet.',
            ),
          ),
        TextField(
          controller: _input,
          enabled: !state.busy,
          autocorrect: false,
          onSubmitted: state.open,
          decoration: const InputDecoration(
            labelText: 'Payment ID or link',
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: state.busy ? null : () => state.open(_input.text),
          child: const Text('Review order'),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: Text('Pending payments', style: style)),
            IconButton(
              tooltip: 'Refresh wallet',
              onPressed: state.busy ? null : state.refresh,
              icon: const Icon(Icons.refresh),
            ),
          ],
        ),
        if (!state.busy && data.pending.isEmpty && state.message == null)
          const Text('No pending payments'),
        for (final item in data.pending)
          Card(
            child: ListTile(
              title: Text('Fuel Health · ${usd(item.totalCents)}'),
              subtitle: Text(
                'Expires ${paymentTime(item.expiresAt)}\nID ${item.intentId.substring(0, 8)}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: state.busy ? null : () => state.open(item.intentId),
            ),
          ),
        const SizedBox(height: 20),
        Text('Transactions & receipts', style: style),
        const SizedBox(height: 8),
        if (!state.busy && data.history.isEmpty && state.message == null)
          const Text('No payments yet'),
        for (final debit in data.history)
          DebitTile(
            debit: debit,
            onTap: state.busy ? null : () => state.open(debit.intentId),
          ),
      ],
    );
  }
}
