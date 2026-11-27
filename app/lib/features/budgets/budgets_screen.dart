import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/budget_ring.dart';
import '../../core/widgets/dashed_border_button.dart';
import '../../core/widgets/linear_progress_bar.dart';
import '../../core/widgets/money.dart';
import '../../core/widgets/theme_aware.dart';
import '../../data/models/budget_models.dart';
import '../../data/providers.dart';

class BudgetsScreen extends ConsumerWidget {
  const BudgetsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(budgetsDataProvider);

    return ThemeAware(
      builder: (context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: dataAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Erro ao carregar: $err')),
            data: (data) => _BudgetsContent(data: data),
          ),
        ),
      ),
    );
  }
}

class _BudgetsContent extends StatelessWidget {
  const _BudgetsContent({required this.data});
  final BudgetsData data;

  @override
  Widget build(BuildContext context) {
    final overLimit = data.firstOverLimit;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Orçamento', style: AppTextStyles.screenTitle()),
            Text('${data.monthLabel} · faltam ${data.daysLeft} dias',
                style: AppTextStyles.secondary()),
          ],
        ),
        const SizedBox(height: 16),
        AppCard(
          prominent: true,
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              BudgetRing(ratio: data.totalRatio),
              const SizedBox(width: 18),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Gasto até agora', style: AppTextStyles.secondary()),
                    const SizedBox(height: 4),
                    Text(formatCents(data.totalSpentCents, showCents: false),
                        style: AppTextStyles.sectionTitle()
                            .copyWith(fontSize: 24)),
                    const SizedBox(height: 4),
                    Text(
                        'de ${formatCents(data.totalLimitCents, showCents: false)} planejados',
                        style: AppTextStyles.secondary()),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (overLimit != null) ...[
          const SizedBox(height: 16),
          _OverLimitAlert(category: overLimit),
        ],
        const SizedBox(height: 16),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Column(
            children: [
              for (final c in data.categories)
                _BudgetRow(category: c, isLast: c == data.categories.last),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DashedBorderButton(
          label: '+ Nova categoria no orçamento',
          onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
                content:
                    Text('Ainda não está no design (SPEC.md § Em aberto).')),
          ),
        ),
      ],
    );
  }
}

class _OverLimitAlert extends StatelessWidget {
  const _OverLimitAlert({required this.category});
  final BudgetCategoryDetail category;

  @override
  Widget build(BuildContext context) {
    final overspendCents = category.spentCents - category.limitCents;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.criticalBg,
        border: Border.all(color: AppColors.criticalBorder),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.error_outline, color: AppColors.critical, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              '${category.name} passou do limite em ${formatCents(overspendCents, showCents: false)}. '
              'Vocês recebem o alerta em 80% e em 100%.',
              style: AppTextStyles.secondary(color: AppColors.text)
                  .copyWith(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _BudgetRow extends StatelessWidget {
  const _BudgetRow({required this.category, required this.isLast});
  final BudgetCategoryDetail category;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    final ratio = category.ratio;
    final over80 = ratio >= 0.8;
    final color = AppColors.budgetColor(ratio);
    final leftLabel = ratio >= 1
        ? 'Passou ${formatCents(category.spentCents - category.limitCents, showCents: false)}'
        : 'Sobram ${formatCents(category.limitCents - category.spentCents, showCents: false)}';

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: isLast
          ? null
          : const BoxDecoration(
              border: Border(bottom: BorderSide(color: Color(0xFFEEF0EC)))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(category.name, style: AppTextStyles.body()),
              Text(
                '${formatCents(category.spentCents, showCents: false)} de ${formatCents(category.limitCents, showCents: false)}',
                style: AppTextStyles.secondary(
                  color: over80 ? color : AppColors.textSecondary,
                  weight: over80 ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressBarToken(ratio: ratio, color: color),
          const SizedBox(height: 8),
          Text(leftLabel, style: AppTextStyles.meta()),
        ],
      ),
    );
  }
}
