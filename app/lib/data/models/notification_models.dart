/// Not in SPEC.md — "Em aberto: Tela de ... Notificações". Shaped after the
/// three push triggers the backend architecture doc actually defines
/// (internal/notifications): budget.threshold_reached, bill.updated (vence
/// em 3 dias), connection.status_changed (expirada).
enum NotificationKind { budget, bill, connection }

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.whenLabel,
    this.read = false,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final String whenLabel;
  final bool read;

  AppNotification copyWith({bool? read}) {
    return AppNotification(
      id: id,
      kind: kind,
      title: title,
      body: body,
      whenLabel: whenLabel,
      read: read ?? this.read,
    );
  }
}
