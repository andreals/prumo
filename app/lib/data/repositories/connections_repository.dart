import '../models/connections_models.dart';

abstract class ConnectionsRepository {
  Future<ConnectionsData> fetchConnections();
}

/// Matches docs/design-handoff/telas/Conexoes.dc.html's mock data exactly.
/// The real `connections` resolver only returns a flat list today (see
/// backend/internal/graph/resolver.go) — grouping by household member and
/// adding "importados por arquivo" is follow-up backend work, not an app
/// concern.
class FakeConnectionsRepository implements ConnectionsRepository {
  @override
  Future<ConnectionsData> fetchConnections() async {
    return const ConnectionsData(
      members: [
        HouseholdMember(
          name: 'André',
          connectedCount: 3,
          maxConnections: 5,
          banks: [
            BankConnection(
                initials: 'NU',
                institutionName: 'Nubank',
                coverage: 'conta e cartão',
                ok: true,
                lastSyncLabel: 'hoje 06:02'),
            BankConnection(
                initials: 'IT',
                institutionName: 'Itaú',
                coverage: 'conta e cartão',
                ok: true,
                lastSyncLabel: 'hoje 06:02'),
            BankConnection(
                initials: 'IN',
                institutionName: 'Inter',
                coverage: 'conta',
                ok: true,
                lastSyncLabel: 'hoje 06:03'),
          ],
        ),
        HouseholdMember(
          name: 'Esposa',
          connectedCount: 1,
          maxConnections: 5,
          banks: [
            BankConnection(
                initials: 'BR',
                institutionName: 'Bradesco',
                coverage: 'conta e cartão',
                ok: false,
                expiredOnLabel: '25/11'),
          ],
        ),
      ],
      fileImports: [
        FileImport(
            initials: 'XP', label: 'XP · conta', importedOnLabel: '20/11'),
      ],
    );
  }
}
