/// Mirrors `cards` + `bill(cardId, month)` (SPEC.md "Dados por tela").
class CardSummary {
  const CardSummary({required this.id, required this.name});

  final String id;
  final String name;
}

class CardBill {
  const CardBill({
    required this.monthLabel,
    required this.last4,
    required this.totalCents,
    required this.closingLabel,
    required this.dueLabel,
    required this.availableCents,
    required this.usedRatio,
    required this.futureInstallments,
    required this.items,
  });

  final String monthLabel;
  final String last4;
  final int totalCents;
  final String closingLabel;
  final String dueLabel;
  final int availableCents;
  final double usedRatio;
  final List<FutureInstallment> futureInstallments;
  final List<CardLineItem> items;
}

/// One of the 5 bars in "Parcelas nas próximas faturas".
class FutureInstallment {
  const FutureInstallment(
      {required this.monthLabel, required this.amountCents});

  final String monthLabel;
  final int amountCents;
}

class CardLineItem {
  const CardLineItem({
    required this.name,
    required this.category,
    this.dateLabel,
    this.installmentLabel,
    required this.amountCents,
  });

  final String name;
  final String category;
  final String? dateLabel;
  final String? installmentLabel;
  final int amountCents;

  String get meta => installmentLabel == null
      ? '$category · $dateLabel'
      : '$category · parcela $installmentLabel';
}
