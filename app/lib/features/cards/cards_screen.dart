import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/bank_brand.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/filter_pill.dart';
import '../../core/widgets/linear_progress_bar.dart';
import '../../core/widgets/money.dart';
import '../../core/widgets/theme_aware.dart';
import '../../core/widgets/transaction_line.dart';
import '../../data/models/card_models.dart';
import '../../data/providers.dart';

class CardsScreen extends ConsumerWidget {
  const CardsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cardsAsync = ref.watch(cardsListProvider);

    return ThemeAware(
      builder: (context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: cardsAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Erro ao carregar: $err')),
            data: (cards) => _CardsContent(cards: cards),
          ),
        ),
      ),
    );
  }
}

class _CardsContent extends ConsumerWidget {
  const _CardsContent({required this.cards});
  final List<CardSummary> cards;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selected = ref.watch(selectedCardIdProvider) ?? cards.first.id;
    final billAsync = ref.watch(cardBillProvider);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Text('Cartões', style: AppTextStyles.screenTitle()),
        const SizedBox(height: 16),
        Row(
          children: [
            for (final c in cards) ...[
              FilterPill(
                label: c.name,
                selected: c.id == selected,
                leading: BankLogo(bankName: c.name, size: 20),
                onTap: () =>
                    ref.read(selectedCardIdProvider.notifier).state = c.id,
              ),
              if (c != cards.last) const SizedBox(width: 8),
            ],
          ],
        ),
        const SizedBox(height: 16),
        billAsync.when(
          loading: () => const Padding(
            padding: EdgeInsets.symmetric(vertical: 32),
            child: Center(child: CircularProgressIndicator()),
          ),
          error: (err, _) => Text('Erro ao carregar fatura: $err'),
          data: (bill) => _BillSections(
            bill: bill,
            bankName: cards.firstWhere((c) => c.id == selected).name,
          ),
        ),
      ],
    );
  }
}

class _BillSections extends StatelessWidget {
  const _BillSections({required this.bill, required this.bankName});
  final CardBill bill;
  final String bankName;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BillHero(bill: bill, bankName: bankName),
        const SizedBox(height: 16),
        _FutureInstallmentsChart(bill: bill),
        const SizedBox(height: 16),
        Text('Lançamentos da fatura', style: AppTextStyles.sectionTitle()),
        const SizedBox(height: 6),
        for (final item in bill.items)
          TransactionLine(
            name: item.name,
            meta: item.meta,
            amount: formatCents(item.amountCents),
          ),
      ],
    );
  }
}

class _BillHero extends StatelessWidget {
  const _BillHero({required this.bill, required this.bankName});
  final CardBill bill;
  final String bankName;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      prominent: true,
      color: AppColors.heroSurface,
      borderColor: AppColors.heroSurface,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              BankLogo(bankName: bankName, size: 32),
              const SizedBox(width: 10),
              Expanded(
                child: Text(bankName,
                    style: AppTextStyles.bodyStrong(color: Colors.white)),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text('final ${bill.last4}',
                    style: AppTextStyles.meta(color: Colors.white)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(bill.monthLabel,
              style:
                  AppTextStyles.secondary(color: Colors.white.withOpacity(.8))),
          const SizedBox(height: 14),
          Text(formatCents(bill.totalCents),
              style: AppTextStyles.highlightValue(color: Colors.white)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _HeroStat(label: 'Fecha', value: bill.closingLabel)),
              Expanded(child: _HeroStat(label: 'Vence', value: bill.dueLabel)),
              Expanded(
                  child: _HeroStat(
                      label: 'Disponível',
                      value:
                          formatCents(bill.availableCents, showCents: false))),
            ],
          ),
          const SizedBox(height: 14),
          LinearProgressBarToken(
            ratio: bill.usedRatio,
            color: const Color(0xFF5FD3AE),
            trackColor: Colors.white.withOpacity(.18),
            height: 6,
          ),
        ],
      ),
    );
  }
}

class _HeroStat extends StatelessWidget {
  const _HeroStat({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTextStyles.meta(color: Colors.white.withOpacity(.7))),
        const SizedBox(height: 2),
        Text(value,
            style: AppTextStyles.secondary14(
                color: Colors.white, weight: FontWeight.w600)),
      ],
    );
  }
}

class _FutureInstallmentsChart extends StatelessWidget {
  const _FutureInstallmentsChart({required this.bill});
  final CardBill bill;

  @override
  Widget build(BuildContext context) {
    final maxCents = bill.futureInstallments
        .fold<int>(1, (m, f) => f.amountCents > m ? f.amountCents : m);

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Parcelas nas próximas faturas',
              style: AppTextStyles.sectionTitle()),
          const SizedBox(height: 12),
          SizedBox(
            height: 96,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final f in bill.futureInstallments) ...[
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          f.amountCents == 0
                              ? '—'
                              : formatCents(f.amountCents, showCents: false),
                          style: AppTextStyles.meta(),
                        ),
                        const SizedBox(height: 6),
                        Container(
                          height: (f.amountCents / maxCents * 56)
                              .clamp(4, 56)
                              .toDouble(),
                          decoration: BoxDecoration(
                            color: const Color(0xFFCFE7DE),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(f.monthLabel,
                            style: AppTextStyles.secondary14(
                                color: AppColors.textMuted)),
                      ],
                    ),
                  ),
                  if (f != bill.futureInstallments.last)
                    const SizedBox(width: 10),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
