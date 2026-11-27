import '../models/budget_models.dart';

abstract class BudgetsRepository {
  Future<BudgetsData> fetchBudgets(DateTime month);
}

/// Matches docs/design-handoff/telas/Orcamento.dc.html's mock data exactly.
class FakeBudgetsRepository implements BudgetsRepository {
  @override
  Future<BudgetsData> fetchBudgets(DateTime month) async {
    return const BudgetsData(
      monthLabel: 'Novembro',
      daysLeft: 3,
      categories: [
        BudgetCategoryDetail(
            name: 'Mercado', spentCents: 184000, limitCents: 220000),
        BudgetCategoryDetail(
            name: 'Restaurantes', spentCents: 102000, limitCents: 90000),
        BudgetCategoryDetail(
            name: 'Transporte', spentCents: 41000, limitCents: 80000),
        BudgetCategoryDetail(
            name: 'Casa', spentCents: 69000, limitCents: 100000),
        BudgetCategoryDetail(
            name: 'Filha', spentCents: 82000, limitCents: 120000),
        BudgetCategoryDetail(
            name: 'Lazer', spentCents: 26000, limitCents: 60000),
        BudgetCategoryDetail(
            name: 'Saúde', spentCents: 18000, limitCents: 50000),
      ],
    );
  }
}
