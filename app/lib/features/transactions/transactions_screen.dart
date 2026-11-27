import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/category_chip.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/money.dart';
import '../../core/widgets/theme_aware.dart';
import '../../core/widgets/transaction_line.dart';
import '../../data/providers.dart';
import '../import/import_sheet.dart';
import 'filter_controller.dart';
import 'filters_sheet.dart';
import 'review_controller.dart';

class TransactionsScreen extends ConsumerWidget {
  const TransactionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(transactionsQueryProvider);
    final ui = ref.watch(reviewControllerProvider);
    final controller = ref.read(reviewControllerProvider.notifier);
    final filter = ref.watch(transactionFilterProvider);

    return ThemeAware(
      builder: (context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: dataAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Erro ao carregar: $err')),
            data: (data) {
              final reviewItems =
                  data.items.where((t) => t.needsReview).toList();
              final rows = buildReviewRows(reviewItems, ui);
              final pendingCount =
                  reviewItems.where((t) => !ui.done.contains(t.id)).length;
              final allItems = applyTransactionFilters(data.items, filter);

              return ListView(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Transações', style: AppTextStyles.screenTitle()),
                      OutlinedButton.icon(
                        onPressed: () =>
                            showImportSheet(context, accounts: data.banks),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.text,
                          side: BorderSide(color: AppColors.borderControl),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20)),
                          minimumSize: const Size(0, 40),
                        ),
                        icon: const Icon(Icons.upload_outlined, size: 16),
                        label: Text('Importar',
                            style: AppTextStyles.secondary14(
                                weight: FontWeight.w600)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      FilterPill(
                        label: 'Para revisar · $pendingCount',
                        selected: ui.tab == ReviewTab.review,
                        onTap: controller.showReview,
                      ),
                      const SizedBox(width: 8),
                      FilterPill(
                          label: 'Todas',
                          selected: ui.tab == ReviewTab.all,
                          onTap: controller.showAll),
                      const SizedBox(width: 8),
                      FilterPill(
                        label: filter.activeCount == 0
                            ? 'Filtros'
                            : 'Filtros · ${filter.activeCount}',
                        selected: filter.activeCount > 0,
                        onTap: () => showFiltersSheet(context,
                            categories: data.categories, banks: data.banks),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (ui.tab == ReviewTab.review) ...[
                    Text(
                      'Escolha a categoria certa. Ao confirmar, o app cria uma regra e as próximas iguais entram sozinhas.',
                      style: AppTextStyles.secondary().copyWith(height: 1.45),
                    ),
                    const SizedBox(height: 16),
                    for (final row in rows) ...[
                      _ReviewCard(
                          row: row,
                          categories: data.categories,
                          controller: controller),
                      const SizedBox(height: 12),
                    ],
                  ] else ...[
                    if (allItems.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 32),
                        child: Text('Nenhuma transação com esses filtros.',
                            style: AppTextStyles.secondary()),
                      ),
                    for (final t in allItems)
                      TransactionLine(
                        initials: t.initials,
                        name: t.name,
                        meta: '${t.displayCategory} · ${t.meta}',
                        amount: formatSignedCents(t.amountCents),
                        amountColor: t.amountCents > 0
                            ? AppColors.accent
                            : AppColors.text,
                      ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  const _ReviewCard(
      {required this.row, required this.categories, required this.controller});

  final ReviewRowView row;
  final List<String> categories;
  final ReviewController controller;

  @override
  Widget build(BuildContext context) {
    final tx = row.tx;
    return AppCard(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TransactionLine(
            initials: tx.initials,
            name: tx.name,
            meta: tx.meta,
            amount: formatSignedCents(tx.amountCents),
            showDivider: false,
          ),
          if (row.isOpen) ...[
            const SizedBox(height: 10),
            Text(
                'Sugestão do app: ${tx.suggestedCategory} (${tx.confidencePct}%)',
                style: AppTextStyles.meta()),
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                for (final c in categories)
                  CategoryChip(
                    label: c,
                    selected: c == row.chosenCategory,
                    onTap: () => controller.pick(tx.id, c),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                SizedBox(
                  width: 18,
                  height: 18,
                  child: Checkbox(
                    value: true,
                    onChanged: null,
                    activeColor: AppColors.accent,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Aplicar sempre a "${tx.name}"',
                    style:
                        AppTextStyles.secondary14(color: AppColors.textMuted),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 44,
              child: ElevatedButton(
                onPressed: () => controller.confirm(tx.id),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.accent,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(
                  'Confirmar ${row.chosenCategory}',
                  style: AppTextStyles.secondary14(
                      color: Colors.white, weight: FontWeight.w600),
                ),
              ),
            ),
          ] else if (row.isDone) ...[
            const SizedBox(height: 8),
            Text(
              '✓ ${row.chosenCategory} · regra criada',
              style: AppTextStyles.secondary14(
                  color: AppColors.accent, weight: FontWeight.w600),
            ),
          ],
        ],
      ),
    );
  }
}
