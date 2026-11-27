/// Mirrors the `home(month)` query's fields (SPEC.md "Dados por tela").
class HomeData {
  const HomeData({
    required this.greetingName,
    required this.monthLabel,
    required this.balanceCents,
    required this.incomeCents,
    required this.expenseCents,
    required this.institutionsCount,
    required this.lastSyncLabel,
    required this.needsReviewCount,
    required this.openBills,
    required this.topBudgets,
    required this.recentTransactions,
  });

  final String greetingName;
  final String monthLabel;
  final int balanceCents;
  final int incomeCents;
  final int expenseCents;
  final int institutionsCount;
  final String lastSyncLabel;
  final int needsReviewCount;
  final List<HomeOpenBill> openBills;
  final List<HomeBudgetProgress> topBudgets;
  final List<HomeTransaction> recentTransactions;
}

class HomeOpenBill {
  const HomeOpenBill({
    required this.bankName,
    required this.closingLabel,
    required this.totalCents,
    required this.dueLabel,
    this.dueInDays,
  });

  final String bankName;
  final String closingLabel;
  final int totalCents;
  final String dueLabel;

  /// Null when the due date isn't imminent — the design only turns the due
  /// label red when it's 3 days away or fewer.
  final int? dueInDays;

  bool get isDueSoon => dueInDays != null && dueInDays! <= 3;
}

class HomeBudgetProgress {
  const HomeBudgetProgress({
    required this.categoryName,
    required this.spentCents,
    required this.limitCents,
  });

  final String categoryName;
  final int spentCents;
  final int limitCents;

  double get ratio => limitCents == 0 ? 0 : spentCents / limitCents;
}

class HomeTransaction {
  const HomeTransaction({
    required this.initials,
    required this.name,
    required this.category,
    required this.bankName,
    required this.whenLabel,
    required this.signedAmountCents,
  });

  final String initials;
  final String name;
  final String category;
  final String bankName;
  final String whenLabel;

  /// Positive = entrada (income), negative = saída (expense).
  final int signedAmountCents;

  bool get isIncome => signedAmountCents > 0;
  String get meta => '$category · $bankName · $whenLabel';
}
