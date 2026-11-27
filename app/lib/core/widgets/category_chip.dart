import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Chip de categoria (altura 34, raio 17); selecionado verde/texto branco —
/// SPEC.md "Componentes". Used in the review flow's category picker.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: onTap,
        child: Container(
          height: 34,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          // No `alignment:` here on purpose — Container only shrink-wraps a
          // single child under bounded constraints (e.g. inside a Wrap)
          // when alignment is null; with it set, it expands to fill instead.
          decoration: BoxDecoration(
            color: selected ? AppColors.accent : AppColors.surface,
            borderRadius: BorderRadius.circular(17),
            border: Border.all(
                color: selected ? AppColors.accent : AppColors.borderControl),
          ),
          child: Text(
            label,
            style: AppTextStyles.secondary14(
              color: selected ? AppColors.surface : AppColors.text,
              weight: FontWeight.w500,
            ),
          ),
        ),
      ),
    );
  }
}
