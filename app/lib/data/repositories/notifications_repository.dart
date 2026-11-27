import '../models/notification_models.dart';

abstract class NotificationsRepository {
  Future<List<AppNotification>> fetchNotifications();
  Future<void> markAllRead();
}

class FakeNotificationsRepository implements NotificationsRepository {
  final List<AppNotification> _items = [
    const AppNotification(
      id: 'n1',
      kind: NotificationKind.budget,
      title: 'Restaurantes passou do limite',
      body: 'Vocês já gastaram R\$ 1.020 de R\$ 900 planejados em novembro.',
      whenLabel: 'há 2 horas',
    ),
    const AppNotification(
      id: 'n2',
      kind: NotificationKind.bill,
      title: 'Fatura do Itaú vence em 3 dias',
      body: 'R\$ 1.906,44 · fecha 28/11, vence 30/11.',
      whenLabel: 'há 5 horas',
    ),
    const AppNotification(
      id: 'n3',
      kind: NotificationKind.connection,
      title: 'Conexão com o Bradesco expirou',
      body:
          'O consentimento da Esposa no Meu Pluggy expirou em 25/11. Reconecte para continuar sincronizando.',
      whenLabel: 'ontem',
    ),
    const AppNotification(
      id: 'n4',
      kind: NotificationKind.budget,
      title: 'Mercado atingiu 80% do orçamento',
      body: 'R\$ 1.840 de R\$ 2.200 planejados.',
      whenLabel: '2 dias atrás',
      read: true,
    ),
  ];

  @override
  Future<List<AppNotification>> fetchNotifications() async =>
      List.unmodifiable(_items);

  @override
  Future<void> markAllRead() async {
    for (var i = 0; i < _items.length; i++) {
      _items[i] = _items[i].copyWith(read: true);
    }
  }
}
