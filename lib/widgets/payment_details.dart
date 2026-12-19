import 'package:flutter/material.dart';

import '../models/demo_payment.dart';
import '../providers/payment_controller.dart';

class PaymentDetails extends StatelessWidget {
  const PaymentDetails({
    super.key,
    required this.controller,
    required this.payment,
  });
  final PaymentController controller;
  final DemoPayment payment;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final receipt = payment.receipt;
    final pending = payment.status == PaymentStatus.pending;
    final enough = payment.wallet.balanceCents >= payment.amountCents;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Icon(
          receipt != null ? Icons.check_circle : Icons.storefront_rounded,
          color: receipt != null
              ? theme.colorScheme.tertiary
              : theme.colorScheme.primary,
          size: 48,
        ),
        const SizedBox(height: 10),
        Text(
          receipt != null
              ? 'Payment complete'
              : pending
              ? 'Review payment'
              : 'Payment expired',
          textAlign: TextAlign.center,
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        const Text('Fuel Health · Demo USD', textAlign: TextAlign.center),
        const SizedBox(height: 10),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            usd(payment.amountCents),
            style: theme.textTheme.displaySmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
        const SizedBox(height: 20),
        Card(
          margin: EdgeInsets.zero,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Order #${payment.orderId.substring(0, 8).toUpperCase()}',
                  style: theme.textTheme.titleMedium,
                ),
                const Divider(height: 26),
                for (final line in payment.lines) ...[
                  Text(line.title, style: theme.textTheme.titleSmall),
                  _row(
                    '${line.quantity} × ${usd(line.unitCents)}',
                    usd(line.quantity * line.unitCents),
                  ),
                  const SizedBox(height: 8),
                ],
                const Divider(),
                _row('Total', usd(payment.amountCents)),
                const SizedBox(height: 12),
                Text(payment.wallet.card.label),
                if (receipt == null)
                  _row('Available', usd(payment.wallet.balanceCents))
                else ...[
                  _row('Balance after', usd(receipt.balanceAfterCents)),
                  const Divider(height: 28),
                  Text(
                    'Electronic receipt',
                    style: theme.textTheme.titleMedium,
                  ),
                  Text(paymentTime(receipt.paidAt)),
                  const SizedBox(height: 10),
                  SelectableText(
                    'Receipt ID\n${receipt.id}\n\nTransaction ID\n${receipt.transactionId}',
                  ),
                ],
              ],
            ),
          ),
        ),
        const SizedBox(height: 18),
        if (pending) ...[
          Text('Expires ${paymentTime(payment.expiresAt)}'),
          const Text('Only virtual funds will be deducted.'),
          const SizedBox(height: 12),
          if (enough)
            FilledButton.icon(
              onPressed: controller.busy ? null : controller.confirm,
              icon: const Icon(Icons.lock_outline),
              label: Text('Confirm ${usd(payment.amountCents)}'),
            )
          else
            const Text('Not enough demo funds.'),
          OutlinedButton(
            onPressed: controller.busy
                ? null
                : () => controller.open(payment.intentId),
            child: const Text('Check status'),
          ),
        ] else if (receipt != null)
          const Text('Return to Fuel Health to refresh your order status.')
        else
          const Text('Open Fuel Health to create a new order.'),
        TextButton(
          onPressed: controller.busy ? null : controller.refresh,
          child: const Text('Back to wallet'),
        ),
      ],
    );
  }

  Widget _row(String title, String value) => SizedBox(
    width: double.infinity,
    child: Wrap(
      spacing: 8,
      alignment: WrapAlignment.spaceBetween,
      children: [
        Text(title),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    ),
  );
}
