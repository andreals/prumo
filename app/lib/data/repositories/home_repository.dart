import '../models/home_models.dart';

abstract class HomeRepository {
  Future<HomeData> fetchHome(DateTime month);
}

/// Hardcoded to the exact numbers in docs/design-handoff/telas/Main.dc.html
/// so the screen can be compared pixel-for-pixel against the design while
/// the real `home(month)` resolver (backend Sprint 2 TODO) doesn't exist yet.
class FakeHomeRepository implements HomeRepository {
  @override
  Future<HomeData> fetchHome(DateTime month) async {
    return const HomeData(
      greetingName: 'André',
      monthLabel: 'Novembro 2026',
      balanceCents: 1248035,
      incomeCents: 1820000,
      expenseCents: 987412,
      institutionsCount: 4,
      lastSyncLabel: '06:02',
      needsReviewCount: 7,
      openBills: [
        HomeOpenBill(
          bankName: 'Nubank',
          closingLabel: 'fecha 03/12',
          totalCents: 341280,
          dueLabel: 'vence 10/12',
        ),
        HomeOpenBill(
          bankName: 'Itaú',
          closingLabel: 'fecha 28/11',
          totalCents: 190644,
          dueLabel: 'vence 30/11',
          dueInDays: 3,
        ),
      ],
      topBudgets: [
        HomeBudgetProgress(
            categoryName: 'Mercado', spentCents: 184000, limitCents: 220000),
        HomeBudgetProgress(
            categoryName: 'Restaurantes',
            spentCents: 102000,
            limitCents: 90000),
        HomeBudgetProgress(
            categoryName: 'Transporte', spentCents: 41000, limitCents: 80000),
      ],
      recentTransactions: [
        HomeTransaction(
          initials: 'PA',
          name: 'Pão de Açúcar',
          category: 'Mercado',
          bankName: 'Nubank',
          whenLabel: 'hoje',
          signedAmountCents: -28640,
        ),
        HomeTransaction(
          initials: 'UB',
          name: 'Uber',
          category: 'Transporte',
          bankName: 'Itaú',
          whenLabel: 'hoje',
          signedAmountCents: -3290,
        ),
        HomeTransaction(
          initials: 'PX',
          name: 'Pix recebido',
          category: 'Entrada',
          bankName: 'Inter',
          whenLabel: 'ontem',
          signedAmountCents: 45000,
        ),
        HomeTransaction(
          initials: 'IF',
          name: 'iFood',
          category: 'Restaurantes',
          bankName: 'Nubank',
          whenLabel: 'ontem',
          signedAmountCents: -7450,
        ),
      ],
    );
  }
}
