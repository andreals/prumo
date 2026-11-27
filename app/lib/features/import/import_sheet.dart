// Not in SPEC.md ("Em aberto: fluxo de Importar") — shaped after the real
// pipeline in the backend architecture doc: pick an account, pick an
// OFX/CSV file, "upload" it (backend/internal/fileparser turns that into
// transaction.raw_received jobs async), and say so honestly instead of
// pretending the transactions appear instantly.
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/primary_button.dart';

Future<void> showImportSheet(BuildContext context,
    {required List<String> accounts}) {
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
    ),
    builder: (context) => _ImportSheet(accounts: accounts),
  );
}

class _ImportSheet extends StatefulWidget {
  const _ImportSheet({required this.accounts});
  final List<String> accounts;

  @override
  State<_ImportSheet> createState() => _ImportSheetState();
}

class _ImportSheetState extends State<_ImportSheet> {
  String? _account;
  PlatformFile? _file;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    _account = widget.accounts.isEmpty ? null : widget.accounts.first;
  }

  Future<void> _pickFile() async {
    final result = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: const ['ofx', 'csv'],
      withData: true,
    );
    if (result == null || result.files.isEmpty) return;
    setState(() => _file = result.files.single);
  }

  Future<void> _send() async {
    setState(() => _sending = true);
    // There's no real upload endpoint behind this mock — Sprint 6 adds
    // uploadUrl + the S3 bucket. This delay just stands in for that round trip.
    await Future.delayed(const Duration(milliseconds: 700));
    if (!mounted) return;
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'Arquivo "${_file!.name}" recebido para $_account. '
          'As transações aparecem na fila de revisão em alguns minutos.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final canSend = _account != null && _file != null && !_sending;

    return Padding(
      padding: EdgeInsets.fromLTRB(
          20, 20, 20, 20 + MediaQuery.of(context).viewInsets.bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Importar OFX ou CSV', style: AppTextStyles.sectionTitle()),
          const SizedBox(height: 16),
          Text('Conta',
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
          const SizedBox(height: 8),
          DropdownButtonFormField<String>(
            value: _account,
            isExpanded: true,
            decoration: InputDecoration(
              filled: true,
              fillColor: AppColors.background,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.borderControl),
              ),
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            items: [
              for (final a in widget.accounts)
                DropdownMenuItem(value: a, child: Text(a))
            ],
            onChanged: (value) => setState(() => _account = value),
          ),
          const SizedBox(height: 16),
          Text('Arquivo',
              style: AppTextStyles.secondary14(weight: FontWeight.w600)),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _pickFile,
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.text,
              minimumSize: const Size(double.infinity, 48),
              side: BorderSide(color: AppColors.borderControl),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
            ),
            icon: const Icon(Icons.upload_outlined, size: 18),
            label: Text(_file?.name ?? 'Selecionar arquivo (.ofx/.csv)'),
          ),
          const SizedBox(height: 20),
          PrimaryButton(
            label: _sending ? 'Enviando...' : 'Enviar',
            onPressed: canSend ? _send : null,
          ),
        ],
      ),
    );
  }
}
