import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// "Linha de transação" — SPEC.md "Componentes": ícone 40x40 raio 12 com
/// iniciais (opcional — o Cartão não mostra ícone nos lançamentos), nome +
/// metadado, valor à direita, divisória opcional.
class TransactionLine extends StatelessWidget {
  const TransactionLine({
    super.key,
    this.initials,
    this.iconBg,
    this.iconFg,
    required this.name,
    required this.meta,
    required this.amount,
    this.amountColor,
    this.showDivider = true,
  });

  final String? initials;

  /// Default to AppColors.track/.textMuted/.text — see the note in
  /// app_card.dart on why these aren't constructor default values.
  final Color? iconBg;
  final Color? iconFg;
  final String name;
  final String meta;
  final String amount;
  final Color? amountColor;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: showDivider
          ? BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.border)),
            )
          : null,
      child: Row(
        children: [
          if (initials != null) ...[
            Container(
              width: 40,
              height: 40,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                  color: iconBg ?? AppColors.track,
                  borderRadius: BorderRadius.circular(12)),
              child: Text(initials!,
                  style: AppTextStyles.secondary14(
                      color: iconFg ?? AppColors.textMuted,
                      weight: FontWeight.w700)),
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(name,
                    style: AppTextStyles.body(),
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text(meta,
                    style: AppTextStyles.meta(),
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(amount,
              style: AppTextStyles.bodyStrong(
                  color: amountColor ?? AppColors.text)),
        ],
      ),
    );
  }
}
