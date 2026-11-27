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
    required this.date,
    this.installmentLabel,
    required this.amountCents,
    this.needsReview = true,
    this.category,
    this.suggestedCategory,
    this.confidencePct,
  }) : assert(
          needsReview
              ? suggestedCategory != null && confidencePct != null
              : category != null,
          'needsReview transactions need a suggestion; already-categorized ones need a category',
        );

  final int id;
  final String initials;
  final String name;
  final String bankName;
  final String dateLabel;
  final DateTime date;

  /// e.g. "2/5" — only set for installment purchases.
  final String? installmentLabel;
  final int amountCents;

  /// False for transactions that already went through review (shown on the
  /// "Todas" tab with [category] instead of a suggestion+confirm flow).
  final bool needsReview;

  /// Final category — set once [needsReview] is false.
  final String? category;
  final String? suggestedCategory;
  final int? confidencePct;

  /// Whichever category is relevant right now — the confirmed one once
  /// reviewed, the suggestion while still pending.
  String get displayCategory => category ?? suggestedCategory!;

  String get meta => installmentLabel == null
      ? '$bankName · $dateLabel'
      : '$bankName · $dateLabel · $installmentLabel';
}

class TransactionsQueryResult {
  const TransactionsQueryResult({
    required this.items,
    required this.categories,
    required this.banks,
  });

  final List<ReviewTransaction> items;

  /// "categorias do household" — the chip list offered for every row.
  final List<String> categories;

  /// Banks/accounts that show up across [items] — used by the Filtros sheet.
  final List<String> banks;
}
