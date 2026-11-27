import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/category_chip.dart';
import '../../core/widgets/primary_button.dart';
import 'filter_controller.dart';

Future<void> showFiltersSheet(
  BuildContext context, {
  required List<String> categories,
  required List<String> banks,
}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _FiltersSheet(categories: categories, banks: banks),
  );
}

class _FiltersSheet extends ConsumerWidget {
  const _FiltersSheet({required this.categories, required this.banks});
  final List<String> categories;
  final List<String> banks;

  Future<void> _pickDate(BuildContext context, WidgetRef ref,
      {required bool isFrom}) async {
    final filter = ref.read(transactionFilterProvider);
    final picked = await showDatePicker(
      context: context,
      initialDate: (isFrom ? filter.from : filter.to) ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null) return;
    final controller = ref.read(transactionFilterProvider.notifier);
    isFrom ? controller.setFrom(picked) : controller.setTo(picked);
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = ref.watch(transactionFilterProvider);
    final controller = ref.read(transactionFilterProvider.notifier);
    final dateFormat = DateFormat('dd/MM/yyyy');

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Filtros', style: AppTextStyles.sectionTitle()),
              TextButton(
                onPressed: controller.clear,
                child: Text('Limpar',
                    style: AppTextStyles.secondary14(
                        color: AppColors.accent, weight: FontWeight.w600)),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text('Categoria',
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final c in categories)
                CategoryChip(
                    label: c,
                    selected: filter.categories.contains(c),
                    onTap: () => controller.toggleCategory(c)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Banco',
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final b in banks)
                CategoryChip(
                    label: b,
                    selected: filter.banks.contains(b),
                    onTap: () => controller.toggleBank(b)),
            ],
          ),
          const SizedBox(height: 16),
          Text('Período',
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(context, ref, isFrom: true),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: BorderSide(color: AppColors.borderControl),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(filter.from == null
                      ? 'De'
                      : dateFormat.format(filter.from!)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => _pickDate(context, ref, isFrom: false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.text,
                    side: BorderSide(color: AppColors.borderControl),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(filter.to == null
                      ? 'Até'
                      : dateFormat.format(filter.to!)),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          PrimaryButton(
              label: 'Aplicar filtros',
              onPressed: () => Navigator.of(context).pop()),
        ],
      ),
    );
  }
}
