import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/category_colors.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/linear_progress_bar.dart';
import '../../core/widgets/money.dart';
import '../../core/widgets/theme_aware.dart';
import '../../core/widgets/transaction_line.dart';
import '../../data/models/home_models.dart';
import '../../data/providers.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final homeAsync = ref.watch(homeDataProvider);

    return ThemeAware(
      builder: (context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: homeAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Erro ao carregar: $err')),
            data: (home) => _HomeContent(home: home),
          ),
        ),
      ),
    );
  }
}

class _HomeContent extends StatelessWidget {
  const _HomeContent({required this.home});

  final HomeData home;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 96),
      children: [
        _Header(home: home),
        const SizedBox(height: 16),
        _BalanceCard(home: home),
        const SizedBox(height: 16),
        _ReviewShortcut(count: home.needsReviewCount),
        const SizedBox(height: 16),
        _OpenBillsSection(bills: home.openBills),
        const SizedBox(height: 16),
        _BudgetSection(budgets: home.topBudgets),
        const SizedBox(height: 16),
        _RecentTransactionsSection(transactions: home.recentTransactions),
      ],
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.home});
  final HomeData home;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(home.monthLabel, style: AppTextStyles.secondary()),
            const SizedBox(height: 2),
            Text('Olá, ${home.greetingName}',
                style: AppTextStyles.screenTitle()),
          ],
        ),
        Row(
          children: [
            _CircleIconButton(
              tooltip: AppColors.isDark ? 'Tema claro' : 'Tema escuro',
              icon: AppColors.isDark
                  ? Icons.light_mode_outlined
                  : Icons.dark_mode_outlined,
              onPressed: () => AppColors.setDark(!AppColors.isDark),
            ),
            const SizedBox(width: 10),
            _CircleIconButton(
              tooltip: 'Notificações',
              icon: Icons.notifications_outlined,
              onPressed: () => context.push('/notifications'),
            ),
          ],
        ),
      ],
    );
  }
}

/// The 44x44 round icon button from the design's notification bell,
/// generalized so the theme toggle next to it can reuse the same chrome.
class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton(
      {required this.tooltip, required this.icon, required this.onPressed});

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.borderControl),
      ),
      child: IconButton(
        padding: EdgeInsets.zero,
        tooltip: tooltip,
        icon: Icon(icon, size: 20, color: AppColors.text),
        onPressed: onPressed,
      ),
    );
  }
}

class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.home});
  final HomeData home;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      prominent: true,
      color: AppColors.accent,
      borderColor: AppColors.accent,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Saldo nas contas',
                  style: AppTextStyles.secondary(
                      color: Colors.white.withOpacity(.85))),
              InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => context.push('/connections'),
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${home.institutionsCount} bancos · sync ${home.lastSyncLabel}',
                    style: AppTextStyles.meta(color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(formatCents(home.balanceCents),
              style: AppTextStyles.highlightValue(color: Colors.white)),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                  child: _BalanceStat(
                      label: 'Entrou no mês', cents: home.incomeCents)),
              Expanded(
                  child: _BalanceStat(
                      label: 'Saiu no mês', cents: home.expenseCents)),
            ],
          ),
        ],
      ),
    );
  }
}

class _BalanceStat extends StatelessWidget {
  const _BalanceStat({required this.label, required this.cents});
  final String label;
  final int cents;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: AppTextStyles.meta(color: Colors.white.withOpacity(.8))),
        const SizedBox(height: 2),
        Text(formatCents(cents),
            style: AppTextStyles.secondary14(
                color: Colors.white, weight: FontWeight.w600)),
      ],
    );
  }
}

class _ReviewShortcut extends StatelessWidget {
  const _ReviewShortcut({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => context.go('/transactions'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: AppColors.warningBg,
          border: Border.all(color: AppColors.warningBorder),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: AppColors.warning, shape: BoxShape.circle),
              child: Text('$count',
                  style: AppTextStyles.secondary14(
                      color: Colors.white, weight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Transações para revisar',
                      style: AppTextStyles.bodyStrong()),
                  const SizedBox(height: 2),
                  Text('Categorias com baixa confiança',
                      style: AppTextStyles.secondary()),
                ],
              ),
            ),
            Icon(Icons.chevron_right, color: AppColors.textSecondary, size: 18),
          ],
        ),
      ),
    );
  }
}

class _OpenBillsSection extends StatelessWidget {
  const _OpenBillsSection({required this.bills});
  final List<HomeOpenBill> bills;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
            title: 'Faturas abertas',
            actionLabel: 'Ver cartões',
            onTap: () => context.go('/cards')),
        const SizedBox(height: 10),
        Row(
          children: [
            for (final bill in bills) ...[
              Expanded(child: _OpenBillCard(bill: bill)),
              if (bill != bills.last) const SizedBox(width: 10),
            ],
          ],
        ),
      ],
    );
  }
}

class _OpenBillCard extends StatelessWidget {
  const _OpenBillCard({required this.bill});
  final HomeOpenBill bill;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(14),
      onTap: () => context.go('/cards'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text('${bill.bankName} · ${bill.closingLabel}',
              style: AppTextStyles.secondary()),
          const SizedBox(height: 6),
          Text(formatCents(bill.totalCents),
              style: AppTextStyles.sectionTitle()),
          const SizedBox(height: 6),
          Text(
            bill.isDueSoon ? 'vence em ${bill.dueInDays} dias' : bill.dueLabel,
            style: bill.isDueSoon
                ? AppTextStyles.meta(color: AppColors.critical)
                    .copyWith(fontWeight: FontWeight.w600)
                : AppTextStyles.meta(),
          ),
        ],
      ),
    );
  }
}

class _BudgetSection extends StatelessWidget {
  const _BudgetSection({required this.budgets});
  final List<HomeBudgetProgress> budgets;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionHeader(
              title: 'Orçamento do mês',
              actionLabel: 'Ver tudo',
              onTap: () => context.go('/budgets')),
          const SizedBox(height: 14),
          for (final b in budgets) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(b.categoryName, style: AppTextStyles.secondary14()),
                    Text(
                      '${formatCents(b.spentCents, showCents: false)} de ${formatCents(b.limitCents, showCents: false)}',
                      style: AppTextStyles.secondary(),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                LinearProgressBarToken(
                    ratio: b.ratio, color: AppColors.budgetColor(b.ratio)),
              ],
            ),
            if (b != budgets.last) const SizedBox(height: 14),
          ],
        ],
      ),
    );
  }
}

class _RecentTransactionsSection extends StatelessWidget {
  const _RecentTransactionsSection({required this.transactions});
  final List<HomeTransaction> transactions;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _SectionHeader(
            title: 'Últimas transações',
            actionLabel: 'Ver todas',
            onTap: () => context.go('/transactions')),
        const SizedBox(height: 6),
        for (final t in transactions) ...[
          Builder(builder: (context) {
            final visual = categoryVisual(t.category, isIncome: t.isIncome);
            return TransactionLine(
              initials: t.initials,
              iconBg: visual.bg,
              iconFg: visual.fg,
              name: t.name,
              meta: t.meta,
              amount: formatSignedCents(t.signedAmountCents),
              amountColor: t.isIncome ? AppColors.accent : AppColors.text,
            );
          }),
        ],
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader(
      {required this.title, required this.actionLabel, required this.onTap});
  final String title;
  final String actionLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(title, style: AppTextStyles.sectionTitle()),
        InkWell(
          onTap: onTap,
          child: Text(actionLabel,
              style: AppTextStyles.secondary14(
                  color: AppColors.accent, weight: FontWeight.w600)),
        ),
      ],
    );
  }
}
