import '../models/review_models.dart';

abstract class TransactionsRepository {
  Future<TransactionsQueryResult> fetchNeedsReview();
}

/// Matches docs/design-handoff/telas/Transacoes.dc.html's mock list exactly.
class FakeTransactionsRepository implements TransactionsRepository {
  @override
  Future<TransactionsQueryResult> fetchNeedsReview() async {
    return const TransactionsQueryResult(
      categories: [
        'Mercado',
        'Restaurantes',
        'Transporte',
        'Casa',
        'Saúde',
        'Lazer',
        'Filha'
      ],
      items: [
        ReviewTransaction(
          id: 1,
          initials: 'MP',
          name: 'MP *LOJADOBAIRRO',
          bankName: 'Nubank',
          dateLabel: '26/11',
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
          installmentLabel: '2/5',
          amountCents: -11980,
          suggestedCategory: 'Casa',
          confidencePct: 49,
        ),
      ],
    );
  }
}
