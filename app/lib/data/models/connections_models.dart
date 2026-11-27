/// Mirrors `connections` (SPEC.md "Dados por tela").
class ConnectionsData {
  const ConnectionsData({required this.members, required this.fileImports});

  final List<HouseholdMember> members;
  final List<FileImport> fileImports;
}

class HouseholdMember {
  const HouseholdMember({
    required this.name,
    required this.connectedCount,
    required this.maxConnections,
    required this.banks,
  });

  final String name;
  final int connectedCount;
  final int maxConnections;
  final List<BankConnection> banks;

  String get slotsLabel => '$connectedCount de $maxConnections conexões';
}

class BankConnection {
  const BankConnection({
    required this.initials,
    required this.institutionName,
    required this.coverage,
    required this.ok,
    this.lastSyncLabel,
    this.expiredOnLabel,
  });

  final String initials;
  final String institutionName;

  /// "conta e cartão" / "conta" — matches SPEC.md's "cobertura" field.
  final String coverage;
  final bool ok;
  final String? lastSyncLabel;
  final String? expiredOnLabel;

  String get name => '$institutionName · $coverage';
  bool get expired => !ok;
  String get statusLabel => ok
      ? 'Atualizado $lastSyncLabel'
      : 'Consentimento expirou em $expiredOnLabel';
}

class FileImport {
  const FileImport(
      {required this.initials,
      required this.label,
      required this.importedOnLabel});

  final String initials;
  final String label;
  final String importedOnLabel;
}
