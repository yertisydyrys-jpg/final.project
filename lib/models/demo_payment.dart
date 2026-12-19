final _uuid = RegExp(r'^[a-f0-9]{8}-(?:[a-f0-9]{4}-){3}[a-f0-9]{12}$');

String? paymentId(String input) {
  final raw = input.trim();
  const prefix = 'gopay://payment/';
  final id = (raw.startsWith(prefix) ? raw.substring(prefix.length) : raw)
      .toLowerCase();
  return _uuid.hasMatch(id) ? id : null;
}

String _id(Object? value) {
  if (value is! String || !_uuid.hasMatch(value)) {
    throw const FormatException('Invalid identifier');
  }
  return value;
}

int _cents(dynamic value, {bool zero = false}) {
  if (value is! int || value < (zero ? 0 : 1)) {
    throw const FormatException('Invalid amount');
  }
  return value;
}

String usd(int cents) {
  final dollars = (cents ~/ 100).toString().replaceAllMapped(
    RegExp(r'\d(?=(\d{3})+$)'),
    (m) => '${m[0]},',
  );
  return '\$$dollars.${(cents % 100).toString().padLeft(2, '0')}';
}

String paymentTime(DateTime time) {
  final date = time.toLocal();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${two(date.day)}.${two(date.month)}.${date.year} · ${two(date.hour)}:${two(date.minute)}';
}

class DemoCard {
  const DemoCard();
  String get label => 'Demo card •••• 8842';
}

class Wallet {
  const Wallet(this.balanceCents);
  final int balanceCents;
  DemoCard get card => const DemoCard();

  factory Wallet.fromJson(Map<String, dynamic> data) {
    if (data['currency'] != 'USD' || data['card_last4'] != '8842') {
      throw const FormatException('Unsupported wallet');
    }
    return Wallet(_cents(data['balance_cents'], zero: true));
  }
}

class WalletTransaction {
  const WalletTransaction(this.intentId, this.debitCents, this.date);
  final String intentId;
  final int debitCents;
  final DateTime date;

  factory WalletTransaction.fromJson(Map<String, dynamic> data) {
    if (data['currency'] != 'USD') {
      throw const FormatException('Unsupported currency');
    }
    return WalletTransaction(
      _id(data['payment_intent_id']),
      _cents(data['debit_cents']),
      DateTime.parse(data['created_at']),
    );
  }
}

typedef PendingOrder = ({String intentId, int totalCents, DateTime expiresAt});

class WalletOverview {
  const WalletOverview({
    this.wallet,
    this.pending = const [],
    this.history = const [],
  });
  final Wallet? wallet;
  final List<PendingOrder> pending;
  final List<WalletTransaction> history;

  factory WalletOverview.fromRows(
    Map<String, dynamic>? wallet,
    List<Map<String, dynamic>> intents,
    List<Map<String, dynamic>> transactions,
  ) {
    final pending = <PendingOrder>[];
    for (final row in intents) {
      final order = row['orders'] as Map<String, dynamic>;
      if (order['status'] != 'pending_payment' || order['currency'] != 'USD') {
        continue;
      }
      pending.add((
        intentId: _id(row['id']),
        totalCents: _cents(order['amount_cents']),
        expiresAt: DateTime.parse(row['expires_at']),
      ));
    }
    return WalletOverview(
      wallet: wallet == null ? null : Wallet.fromJson(wallet),
      pending: pending,
      history: transactions.map(WalletTransaction.fromJson).toList(),
    );
  }

  WalletOverview withPayment(DemoPayment p) {
    final receipt = p.receipt;
    return WalletOverview(
      wallet: p.wallet,
      pending: pending
          .where(
            (x) =>
                x.intentId != p.intentId || p.status == PaymentStatus.pending,
          )
          .toList(),
      history: receipt == null
          ? history
          : ([
              WalletTransaction(p.intentId, p.amountCents, receipt.paidAt),
              ...history.where((x) => x.intentId != p.intentId),
            ]..sort((a, b) => b.date.compareTo(a.date))),
    );
  }
}

enum PaymentStatus { pending, paid, expired }

typedef PaymentLine = ({
  int productId,
  String title,
  int quantity,
  int unitCents,
});
typedef DemoReceipt = ({
  String id,
  String transactionId,
  DateTime paidAt,
  int balanceAfterCents,
});

class DemoPayment {
  const DemoPayment._(
    this.intentId,
    this.orderId,
    this.status,
    this.wallet,
    this.lines,
    this.amountCents,
    this.expiresAt,
    this.receipt,
  );

  final String intentId;
  final String orderId;
  final PaymentStatus status;
  final Wallet wallet;
  final List<PaymentLine> lines;
  final int amountCents;
  final DateTime expiresAt;
  final DemoReceipt? receipt;

  factory DemoPayment.fromJson(Map<String, dynamic> data) {
    final status = switch (data['status']) {
      'paid' => PaymentStatus.paid,
      'expired' => PaymentStatus.expired,
      'pending_payment' => PaymentStatus.pending,
      _ => throw const FormatException('Invalid payment status'),
    };
    final lines = <PaymentLine>[];
    final ids = <int>{};
    var total = 0;
    for (final row in data['items'] as List) {
      final line = (
        productId: row['product_id'] as int,
        title: row['title'] as String,
        quantity: row['quantity'] as int,
        unitCents: _cents(row['unit_price_cents']),
      );
      if (line.productId < 1 ||
          !ids.add(line.productId) ||
          line.title.trim().isEmpty ||
          line.quantity < 1 ||
          line.quantity > 99) {
        throw const FormatException('Invalid order item');
      }
      total += line.quantity * line.unitCents;
      lines.add(line);
    }
    if (data['merchant'] != 'Fuel Health' ||
        total != _cents(data['amount_cents']) ||
        lines.length > 50) {
      throw const FormatException('Invalid payment details');
    }
    final receipt = status == PaymentStatus.paid
        ? (
            id: _id(data['receipt_id']),
            transactionId: _id(data['transaction_id']),
            paidAt: DateTime.parse(data['paid_at']),
            balanceAfterCents: _cents(data['balance_after_cents'], zero: true),
          )
        : null;
    return DemoPayment._(
      _id(data['payment_intent_id']),
      _id(data['order_id']),
      status,
      Wallet.fromJson(data),
      List.unmodifiable(lines),
      total,
      DateTime.parse(data['expires_at']),
      receipt,
    );
  }
}
