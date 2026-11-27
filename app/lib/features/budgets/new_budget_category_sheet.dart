// Not in SPEC.md ("Em aberto: fluxo de + Nova categoria no orçamento") —
// name + monthly limit is the minimum BudgetsRepository.addCategory needs.
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/primary_button.dart';
import '../../data/providers.dart';

Future<void> showNewBudgetCategorySheet(BuildContext context, WidgetRef ref) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _NewBudgetCategorySheet(ref: ref),
  );
}

class _NewBudgetCategorySheet extends StatefulWidget {
  const _NewBudgetCategorySheet({required this.ref});
  final WidgetRef ref;

  @override
  State<_NewBudgetCategorySheet> createState() =>
      _NewBudgetCategorySheetState();
}

class _NewBudgetCategorySheetState extends State<_NewBudgetCategorySheet> {
  final _nameController = TextEditingController();
  final _limitController = TextEditingController();
  bool _saving = false;

  @override
  void dispose() {
    _nameController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  // Accepts "300", "350.21", or "350,21" — treats comma as a decimal
  // separator rather than stripping it, so typing "350,21" means R$350.21,
  // not R$35.021 (stripping punctuation entirely and multiplying by 100
  // double-counts the cents that were already typed).
  int? get _limitCents {
    final raw = _limitController.text.trim().replaceAll(',', '.');
    if (raw.isEmpty) return null;
    final value = double.tryParse(raw);
    if (value == null || value <= 0) return null;
    return (value * 100).round();
  }

  bool get _canSave =>
      _nameController.text.trim().isNotEmpty &&
      _limitCents != null &&
      _limitCents! > 0;

  Future<void> _save() async {
    setState(() => _saving = true);
    await widget.ref
        .read(budgetsRepositoryProvider)
        .addCategory(_nameController.text.trim(), _limitCents!);
    widget.ref.invalidate(budgetsDataProvider);
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(
              'Categoria "${_nameController.text.trim()}" adicionada ao orçamento.')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Nova categoria no orçamento',
              style: AppTextStyles.sectionTitle()),
          const SizedBox(height: 16),
          Text('Nome',
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _nameController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ex.: Educação',
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.borderControl),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 16),
          Text('Limite mensal (R\$)',
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
          const SizedBox(height: 8),
          TextField(
            controller: _limitController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'ex.: 300 ou 300,50',
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.borderControl),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: _saving ? 'Salvando...' : 'Salvar',
            onPressed: _canSave && !_saving ? _save : null,
          ),
        ],
      ),
    );
  }
}
