/// Mirrors `transactions(filter:{needsReview}, after)` (SPEC.md "Dados por
/// tela"). The confirm/pick interaction lives in
/// features/transactions/review_controller.dart, not here — this is just
/// the data shape the fake query returns.
class ReviewTransaction {
  const ReviewTransaction({
    required this.id,
    required this.initials,
    required this.name,
    required this.bankName,
    required this.dateLabel,
    this.installmentLabel,
    required this.amountCents,
    required this.suggestedCategory,
    required this.confidencePct,
  });

  final int id;
  final String initials;
  final String name;
  final String bankName;
  final String dateLabel;

  /// e.g. "2/5" — only set for installment purchases.
  final String? installmentLabel;
  final int amountCents;
  final String suggestedCategory;
  final int confidencePct;

  String get meta => installmentLabel == null
      ? '$bankName · $dateLabel'
      : '$bankName · $dateLabel · $installmentLabel';
}

class TransactionsQueryResult {
  const TransactionsQueryResult(
      {required this.items, required this.categories});

  final List<ReviewTransaction> items;

  /// "categorias do household" — the chip list offered for every row.
  final List<String> categories;
}
