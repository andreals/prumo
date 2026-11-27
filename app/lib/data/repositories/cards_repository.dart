import '../models/card_models.dart';

abstract class CardsRepository {
  Future<List<CardSummary>> fetchCards();
  Future<CardBill> fetchBill(String cardId, DateTime month);
}

/// Matches docs/design-handoff/telas/Cartao.dc.html's mock data exactly.
/// Both cards' "futuras parcelas" and "lançamentos" are hand-entered here —
/// the real `bill(cardId, month)` resolver (backend Sprint 4 TODO) will
/// compute these from installment projections instead.
class FakeCardsRepository implements CardsRepository {
  static const _bills = <String, CardBill>{
    'nu': CardBill(
      monthLabel: 'Fatura de dezembro · aberta',
      last4: '4417',
      totalCents: 341280,
      closingLabel: '03/12',
      dueLabel: '10/12',
      availableCents: 658700,
      usedRatio: 0.34,
      futureInstallments: [
        FutureInstallment(monthLabel: 'Jan', amountCents: 98000),
        FutureInstallment(monthLabel: 'Fev', amountCents: 82000),
        FutureInstallment(monthLabel: 'Mar', amountCents: 61000),
        FutureInstallment(monthLabel: 'Abr', amountCents: 24000),
        FutureInstallment(monthLabel: 'Mai', amountCents: 12000),
      ],
      items: [
        CardLineItem(
            name: 'Amazon Marketplace',
            category: 'Casa',
            installmentLabel: '2 de 5',
            amountCents: 11980),
        CardLineItem(
            name: 'Pão de Açúcar',
            category: 'Mercado',
            dateLabel: '27/11',
            amountCents: 28640),
        CardLineItem(
            name: 'iFood',
            category: 'Restaurantes',
            dateLabel: '26/11',
            amountCents: 7450),
        CardLineItem(
            name: 'Netflix',
            category: 'Assinaturas',
            dateLabel: '22/11',
            amountCents: 4490),
        CardLineItem(
            name: 'Decolar',
            category: 'Viagem',
            installmentLabel: '3 de 10',
            amountCents: 41200),
      ],
    ),
    'itau': CardBill(
      monthLabel: 'Fatura de dezembro · aberta',
      last4: '0932',
      totalCents: 190644,
      closingLabel: '28/11',
      dueLabel: '30/11',
      availableCents: 309300,
      usedRatio: 0.38,
      futureInstallments: [
        FutureInstallment(monthLabel: 'Jan', amountCents: 31000),
        FutureInstallment(monthLabel: 'Fev', amountCents: 31000),
        FutureInstallment(monthLabel: 'Mar', amountCents: 15000),
        FutureInstallment(monthLabel: 'Abr', amountCents: 0),
        FutureInstallment(monthLabel: 'Mai', amountCents: 0),
      ],
      items: [
        CardLineItem(
            name: 'Uber',
            category: 'Transporte',
            dateLabel: '27/11',
            amountCents: 3290),
        CardLineItem(
            name: 'Posto Shell',
            category: 'Transporte',
            dateLabel: '24/11',
            amountCents: 25000),
        CardLineItem(
            name: 'Magalu',
            category: 'Casa',
            installmentLabel: '4 de 6',
            amountCents: 31000),
      ],
    ),
  };

  @override
  Future<List<CardSummary>> fetchCards() async {
    return const [
      CardSummary(id: 'nu', name: 'Nubank'),
      CardSummary(id: 'itau', name: 'Itaú'),
    ];
  }

  @override
  Future<CardBill> fetchBill(String cardId, DateTime month) async {
    return _bills[cardId] ?? _bills.values.first;
  }
}
