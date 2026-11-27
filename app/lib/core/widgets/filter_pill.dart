import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Pílula de filtro (altura 36, raio 18); ativa preta/texto branco —
/// SPEC.md "Componentes". Used for the Transações tabs ("Para revisar" /
/// "Todas" / "Filtros") and the Cartão picker.
class FilterPill extends StatelessWidget {
  const FilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.leading,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  /// Optional icon/logo before the label — used by the Cartão picker to
  /// show each card's bank badge.
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          // No `alignment:` — see the note in category_chip.dart; this pill
          // is safe today (always inside a Row) but keep it shrink-wrapping
          // so it stays correct if it's ever used inside a Wrap too.
          decoration: BoxDecoration(
            color: selected ? AppColors.text : AppColors.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
                color: selected ? AppColors.text : AppColors.borderControl),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 8)],
              Text(
                label,
                style: AppTextStyles.secondary(
                  color: selected ? AppColors.surface : AppColors.text,
                  weight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
