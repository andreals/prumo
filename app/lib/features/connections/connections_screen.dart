import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_colors.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/widgets/app_card.dart';
import '../../core/widgets/primary_button.dart';
import '../../core/widgets/theme_aware.dart';
import '../../data/models/connections_models.dart';
import '../../data/providers.dart';
import '../import/import_sheet.dart';

const _pluggyUrl = 'https://meu.pluggy.ai';

Future<void> _openPluggy() =>
    launchUrl(Uri.parse(_pluggyUrl), mode: LaunchMode.externalApplication);

/// No bottom nav (SPEC.md: "Conexões não tem barra inferior; botão voltar →
/// Início") — this is a plain top-level route, not a shell branch.
class ConnectionsScreen extends ConsumerWidget {
  const ConnectionsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final dataAsync = ref.watch(connectionsDataProvider);

    return ThemeAware(
      builder: (context) => Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: dataAsync.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, _) => Center(child: Text('Erro ao carregar: $err')),
            data: (data) => _ConnectionsContent(data: data),
          ),
        ),
      ),
    );
  }
}

class _ConnectionsContent extends StatelessWidget {
  const _ConnectionsContent({required this.data});
  final ConnectionsData data;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
      children: [
        Row(
          children: [
            IconButton(
              tooltip: 'Voltar',
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/home'),
              icon: Icon(Icons.arrow_back, color: AppColors.text),
            ),
            const SizedBox(width: 4),
            Text('Conexões', style: AppTextStyles.screenTitle()),
          ],
        ),
        const SizedBox(height: 16),
        Text(
          'Sincroniza às 6h e às 18h via Open Finance (Meu Pluggy). Cada titular conecta até 5 instituições; o resto entra por arquivo.',
          style: AppTextStyles.secondary().copyWith(height: 1.45),
        ),
        const SizedBox(height: 16),
        for (final member in data.members) ...[
          _MemberCard(member: member),
          const SizedBox(height: 16),
        ],
        _FileImportsCard(
          imports: data.fileImports,
          accounts: data.members
              .expand((m) => m.banks)
              .map((b) => b.institutionName)
              .toSet()
              .toList(),
        ),
        const SizedBox(height: 16),
        const PrimaryButton(
            label: 'Conectar nova instituição', onPressed: _openPluggy),
      ],
    );
  }
}

class _MemberCard extends StatelessWidget {
  const _MemberCard({required this.member});
  final HouseholdMember member;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(member.name, style: AppTextStyles.bodyStrong()),
                Text(member.slotsLabel, style: AppTextStyles.meta()),
              ],
            ),
          ),
          for (final bank in member.banks) _BankRow(bank: bank),
        ],
      ),
    );
  }
}

class _BankRow extends StatelessWidget {
  const _BankRow({required this.bank});
  final BankConnection bank;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 10),
      decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: Color(0xFFEEF0EC)))),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: AppColors.track,
                borderRadius: BorderRadius.circular(10)),
            child: Text(bank.initials,
                style: AppTextStyles.secondary(
                    color: AppColors.textMuted, weight: FontWeight.w700)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(bank.name, style: AppTextStyles.secondary14()),
                const SizedBox(height: 2),
                Text(bank.statusLabel,
                    style: AppTextStyles.meta(
                        color:
                            bank.ok ? AppColors.accent : AppColors.critical)),
              ],
            ),
          ),
          if (bank.expired)
            SizedBox(
              height: 34,
              child: ElevatedButton(
                onPressed: _openPluggy,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.critical,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(17)),
                ),
                child: Text('Reconectar',
                    style: AppTextStyles.secondary14(
                        color: Colors.white, weight: FontWeight.w600)),
              ),
            ),
        ],
      ),
    );
  }
}

class _FileImportsCard extends StatelessWidget {
  const _FileImportsCard({required this.imports, required this.accounts});
  final List<FileImport> imports;
  final List<String> accounts;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Importados por arquivo', style: AppTextStyles.bodyStrong()),
          const SizedBox(height: 10),
          for (final f in imports)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                        color: AppColors.track,
                        borderRadius: BorderRadius.circular(10)),
                    child: Text(f.initials,
                        style: AppTextStyles.secondary(
                            color: AppColors.textMuted,
                            weight: FontWeight.w700)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(f.label, style: AppTextStyles.secondary14()),
                        const SizedBox(height: 2),
                        Text('OFX importado em ${f.importedOnLabel}',
                            style: AppTextStyles.meta()),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            width: double.infinity,
            height: 44,
            child: OutlinedButton(
              onPressed: () => showImportSheet(context, accounts: accounts),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.text,
                backgroundColor: AppColors.background,
                side: BorderSide(color: AppColors.borderControl),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
              ),
              child: Text('Importar OFX ou CSV',
                  style: AppTextStyles.secondary14(weight: FontWeight.w600)),
            ),
          ),
        ],
      ),
    );
  }
}
