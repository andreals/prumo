import '../models/review_models.dart';

abstract class TransactionsRepository {
  Future<TransactionsQueryResult> fetchTransactions();
}

/// Matches docs/design-handoff/telas/Transacoes.dc.html's mock list exactly,
/// plus extra already-categorized transactions (needsReview: false) so the
/// "Todas" tab and the Filtros sheet have more than 4 rows to work with —
/// SPEC.md only designed the review queue, not the full feed.
class FakeTransactionsRepository implements TransactionsRepository {
  @override
  Future<TransactionsQueryResult> fetchTransactions() async {
    return TransactionsQueryResult(
      categories: const [
        'Mercado',
        'Restaurantes',
        'Transporte',
        'Casa',
        'Saúde',
        'Lazer',
        'Filha'
      ],
      banks: const ['Nubank', 'Itaú', 'Inter', 'Bradesco', 'XP'],
      items: [
        ReviewTransaction(
          id: 1,
          initials: 'MP',
          name: 'MP *LOJADOBAIRRO',
          bankName: 'Nubank',
          dateLabel: '26/11',
          date: DateTime(2026, 11, 26),
          amountCents: -8990,
          suggestedCategory: 'Casa',
          confidencePct: 54,
        ),
        ReviewTransaction(
          id: 2,
          initials: 'PG',
          name: 'PAG*JoseSilva',
          bankName: 'Itaú',
          dateLabel: '25/11',
          date: DateTime(2026, 11, 25),
          amountCents: -14000,
          suggestedCategory: 'Lazer',
          confidencePct: 41,
        ),
        ReviewTransaction(
          id: 3,
          initials: 'RD',
          name: 'Drogaria SP 0412',
          bankName: 'Nubank',
          dateLabel: '25/11',
          date: DateTime(2026, 11, 25),
          amountCents: -6320,
          suggestedCategory: 'Saúde',
          confidencePct: 68,
        ),
        ReviewTransaction(
          id: 4,
          initials: 'AM',
          name: 'AMAZON MKTPLACE',
          bankName: 'Nubank',
          dateLabel: '24/11',
          date: DateTime(2026, 11, 24),
          installmentLabel: '2/5',
          amountCents: -11980,
          suggestedCategory: 'Casa',
          confidencePct: 49,
        ),
        ReviewTransaction(
          id: 5,
          initials: 'PA',
          name: 'Pão de Açúcar',
          bankName: 'Nubank',
          dateLabel: '27/11',
          date: DateTime(2026, 11, 27),
          amountCents: -28640,
          needsReview: false,
          category: 'Mercado',
        ),
        ReviewTransaction(
          id: 6,
          initials: 'UB',
          name: 'Uber',
          bankName: 'Itaú',
          dateLabel: '27/11',
          date: DateTime(2026, 11, 27),
          amountCents: -3290,
          needsReview: false,
          category: 'Transporte',
        ),
        ReviewTransaction(
          id: 7,
          initials: 'NF',
          name: 'Netflix',
          bankName: 'Nubank',
          dateLabel: '22/11',
          date: DateTime(2026, 11, 22),
          amountCents: -4490,
          needsReview: false,
          category: 'Lazer',
        ),
        ReviewTransaction(
          id: 8,
          initials: 'IF',
          name: 'iFood',
          bankName: 'Inter',
          dateLabel: '20/11',
          date: DateTime(2026, 11, 20),
          amountCents: -7450,
          needsReview: false,
          category: 'Restaurantes',
        ),
      ],
    );
  }
}
