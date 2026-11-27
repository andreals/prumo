import '../models/budget_models.dart';

abstract class BudgetsRepository {
  Future<BudgetsData> fetchBudgets(DateTime month);

  /// Backs "+ Nova categoria no orçamento" (SPEC.md § Em aberto — no
  /// `upsertCategory`/`upsertBudget` flow was designed, so this is a
  /// reasonable shape for it: a category someone can add to the current
  /// month's budget with a limit).
  Future<void> addCategory(String name, int limitCents);
}

/// Matches docs/design-handoff/telas/Orcamento.dc.html's mock data exactly.
/// Mutable (not `const`) so addCategory can actually append to it — this
/// instance lives for the app's lifetime (see budgetsRepositoryProvider),
/// so the addition survives re-fetching budgetsDataProvider.
class FakeBudgetsRepository implements BudgetsRepository {
  final List<BudgetCategoryDetail> _categories = [
    const BudgetCategoryDetail(
        name: 'Mercado', spentCents: 184000, limitCents: 220000),
    const BudgetCategoryDetail(
        name: 'Restaurantes', spentCents: 102000, limitCents: 90000),
    const BudgetCategoryDetail(
        name: 'Transporte', spentCents: 41000, limitCents: 80000),
    const BudgetCategoryDetail(
        name: 'Casa', spentCents: 69000, limitCents: 100000),
    const BudgetCategoryDetail(
        name: 'Filha', spentCents: 82000, limitCents: 120000),
    const BudgetCategoryDetail(
        name: 'Lazer', spentCents: 26000, limitCents: 60000),
    const BudgetCategoryDetail(
        name: 'Saúde', spentCents: 18000, limitCents: 50000),
  ];

  @override
  Future<BudgetsData> fetchBudgets(DateTime month) async {
    return BudgetsData(
      monthLabel: 'Novembro',
      daysLeft: 3,
      categories: List.unmodifiable(_categories),
    );
  }

  @override
  Future<void> addCategory(String name, int limitCents) async {
    _categories.add(BudgetCategoryDetail(
        name: name, spentCents: 0, limitCents: limitCents));
  }
}
