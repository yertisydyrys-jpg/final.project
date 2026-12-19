import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/demo_payment.dart';
import '../payments/payment_host.dart';
import '../providers/payment_controller.dart';
import '../theme/gopay_theme.dart';

class WalletPanel extends StatelessWidget {
  const WalletPanel({super.key});

  @override
  Widget build(BuildContext context) {
    final state = context.watch<PaymentController>();
    final summary = state.overview;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        WalletCard(wallet: summary.wallet),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: state.authorized && !state.busy
              ? () => PaymentHost.show(context)
              : null,
          icon: const Icon(Icons.account_balance_wallet_outlined),
          label: Text(
            state.connected ? 'Payments & receipts' : 'Fuel Health payments',
          ),
        ),
        if (summary.history.isNotEmpty) ...[
          const SizedBox(height: 12),
          for (final debit in summary.history.take(3))
            DebitTile(
              debit: debit,
              onTap: () => PaymentHost.show(context, debit.intentId),
            ),
        ],
      ],
    );
  }
}

class WalletCard extends StatelessWidget {
  const WalletCard({super.key, required this.wallet});
  final Wallet? wallet;

  @override
  Widget build(BuildContext context) {
    final typography = Theme.of(context).textTheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [GoPayTheme.lightNavy, Color(0xff123774), Color(0xff1648cb)],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'GoPay',
                    style: typography.titleLarge?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.7,
                    ),
                  ),
                ),
                const Icon(
                  Icons.contactless_outlined,
                  color: Colors.white,
                  size: 30,
                ),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Demo balance · virtual USD',
              style: TextStyle(color: Color(0xffcee1ff)),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                wallet == null ? '—' : usd(wallet!.balanceCents),
                style: typography.headlineLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              wallet?.card.label ?? 'Fuel Health wallet',
              style: typography.titleSmall?.copyWith(
                color: Colors.white,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DebitTile extends StatelessWidget {
  const DebitTile({super.key, required this.debit, required this.onTap});
  final WalletTransaction debit;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 4),
    child: ListTile(
      onTap: onTap,
      title: Text('Fuel Health · −${usd(debit.debitCents)}'),
      subtitle: Text(paymentTime(debit.date)),
      trailing: const Icon(Icons.receipt_long_outlined),
    ),
  );
}
