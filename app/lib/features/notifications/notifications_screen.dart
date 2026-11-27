import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/theme_aware.dart';
import '../../data/models/notification_models.dart';
import '../../data/providers.dart';

/// Not in SPEC.md ("Em aberto: tela de Notificações") — built to match the
/// three push triggers the backend architecture actually defines. No bottom
/// nav, same pattern as Conexões: a plain top-level route reached from the
/// bell on Início, back button returns there.
class NotificationsScreen extends ConsumerWidget {
  const NotificationsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notificationsAsync = ref.watch(notificationsProvider);

    return ThemeAware(
      builder: (context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: notificationsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Erro ao carregar: $err')),
            data: (items) => _NotificationsContent(items: items),
          ),
        ),
      ),
    );
  }
}

class _NotificationsContent extends StatelessWidget {
  const _NotificationsContent({required this.items});
  final List<AppNotification> items;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Voltar',
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/home'),
              icon: Icon(Icons.arrow_back, color: AppColors.text),
            ),
            const SizedBox(width: 4),
            Text('Notificações', style: AppTextStyles.screenTitle()),
          ],
        ),
        const SizedBox(height: 16),
        if (items.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 32),
            child: Text('Nenhuma notificação por enquanto.',
                style: AppTextStyles.secondary()),
          ),
        for (final n in items) ...[
          _NotificationCard(notification: n),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification});
  final AppNotification notification;

  (IconData, Color) get _iconAndColor => switch (notification.kind) {
        NotificationKind.budget => (Icons.pie_chart_outline, AppColors.warning),
        NotificationKind.bill => (
            Icons.credit_card_outlined,
            AppColors.critical
          ),
        NotificationKind.connection => (Icons.link_off, AppColors.critical),
      };

  @override
  Widget build(BuildContext context) {
    final (icon, color) = _iconAndColor;
    return AppCard(
      padding: const EdgeInsets.all(14),
      color: notification.read ? AppColors.surface : AppColors.accentSoft,
      borderColor: notification.read ? AppColors.border : AppColors.accent,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: color.withOpacity(.15), shape: BoxShape.circle),
            child: Icon(icon, size: 18, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(notification.title, style: AppTextStyles.bodyStrong()),
                const SizedBox(height: 4),
                Text(notification.body,
                    style: AppTextStyles.secondary().copyWith(height: 1.35)),
                const SizedBox(height: 6),
                Text(notification.whenLabel, style: AppTextStyles.meta()),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
