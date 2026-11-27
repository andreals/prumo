/// Mirrors `budgets(month)` (SPEC.md "Dados por tela").
class BudgetsData {
  const BudgetsData({
    required this.monthLabel,
    required this.daysLeft,
    required this.categories,
  });

  final String monthLabel;
  final int daysLeft;
  final List<BudgetCategoryDetail> categories;

  int get totalSpentCents => categories.fold(0, (sum, c) => sum + c.spentCents);
  int get totalLimitCents => categories.fold(0, (sum, c) => sum + c.limitCents);
  double get totalRatio =>
      totalLimitCents == 0 ? 0 : totalSpentCents / totalLimitCents;

  /// First category over its limit, if any — drives the red alert banner.
  BudgetCategoryDetail? get firstOverLimit {
    for (final c in categories) {
      if (c.ratio >= 1) return c;
    }
    return null;
  }
}

class BudgetCategoryDetail {
  const BudgetCategoryDetail({
    required this.name,
    required this.spentCents,
    required this.limitCents,
  });

  final String name;
  final int spentCents;
  final int limitCents;

  double get ratio => limitCents == 0 ? 0 : spentCents / limitCents;
}
