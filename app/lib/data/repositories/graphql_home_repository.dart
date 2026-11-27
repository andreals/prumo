import 'package:graphql_flutter/graphql_flutter.dart';
import 'package:intl/intl.dart';

import '../models/home_models.dart';
import 'home_repository.dart';

const _homeQuery = r'''
  query Home($month: Month!) {
    home(month: $month) {
      greetingName
      consolidatedBalanceCents
      incomeCents
      expenseCents
      institutionsCount
      lastSyncedAt
      needsReviewCount
      openBills {
        closingDate
        dueDate
        totalCents
        card { account { institution } }
      }
      topBudgets {
        category { name }
        limitCents
        spentCents
      }
      recentTransactions {
        date
        amountCents
        descriptionClean
        descriptionRaw
        merchantName
        category { name }
        account { institution }
      }
    }
  }
''';

const _portugueseMonths = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho',
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

/// Backs the Início screen against the real `home(month)` query
/// (backend/internal/graph/home.go) — Sprint 2. Transações stays on
/// FakeTransactionsRepository for now: the review queue's
/// suggestion/confidence UX needs the categorizer (Sprint 3), which is
/// still a stub server-side, so there's nothing honest to show yet.
class GraphQLHomeRepository implements HomeRepository {
  GraphQLHomeRepository(this.client);
  final GraphQLClient client;

  @override
  Future<HomeData> fetchHome(DateTime month) async {
    final result = await client.query(QueryOptions(
      document: gql(_homeQuery),
      variables: {'month': DateFormat('yyyy-MM').format(month)},
      fetchPolicy: FetchPolicy.networkOnly,
    ));
    if (result.hasException) {
      throw Exception('home: ${result.exception}');
    }

    final home = result.data!['home'] as Map<String, dynamic>;
    final today = DateTime.now();

    return HomeData(
      greetingName: home['greetingName'] as String,
      monthLabel: '${_portugueseMonths[month.month - 1]} ${month.year}',
      balanceCents: home['consolidatedBalanceCents'] as int,
      incomeCents: home['incomeCents'] as int,
      expenseCents: home['expenseCents'] as int,
      institutionsCount: home['institutionsCount'] as int,
      lastSyncLabel: (home['lastSyncedAt'] as String?) ?? '—',
      needsReviewCount: home['needsReviewCount'] as int,
      openBills: [
        for (final b in (home['openBills'] as List))
          _mapOpenBill(b as Map<String, dynamic>, today),
      ],
      topBudgets: [
        for (final b in (home['topBudgets'] as List))
          HomeBudgetProgress(
            categoryName: (b['category'] as Map<String, dynamic>)['name'] as String,
            spentCents: b['spentCents'] as int,
            limitCents: b['limitCents'] as int,
          ),
      ],
      recentTransactions: [
        for (final t in (home['recentTransactions'] as List))
          _mapTransaction(t as Map<String, dynamic>, today),
      ],
    );
  }

  HomeOpenBill _mapOpenBill(Map<String, dynamic> b, DateTime today) {
    final closingDate = DateTime.parse(b['closingDate'] as String);
    final dueDate = DateTime.parse(b['dueDate'] as String);
    final dueInDays = dueDate.difference(DateTime(today.year, today.month, today.day)).inDays;
    final bankName =
        ((b['card'] as Map<String, dynamic>)['account'] as Map<String, dynamic>)['institution'] as String;
    return HomeOpenBill(
      bankName: bankName,
      closingLabel: 'fecha ${DateFormat('dd/MM').format(closingDate)}',
      totalCents: b['totalCents'] as int,
      dueLabel: 'vence ${DateFormat('dd/MM').format(dueDate)}',
      dueInDays: dueInDays <= 3 ? dueInDays : null,
    );
  }

  HomeTransaction _mapTransaction(Map<String, dynamic> t, DateTime today) {
    final date = DateTime.parse(t['date'] as String);
    final name = (t['merchantName'] as String?) ?? (t['descriptionClean'] as String?) ?? t['descriptionRaw'] as String;
    final category = (t['category'] as Map<String, dynamic>?)?['name'] as String? ?? 'Sem categoria';
    final bankName = (t['account'] as Map<String, dynamic>)['institution'] as String;

    return HomeTransaction(
      initials: _initialsOf(name),
      name: name,
      category: category,
      bankName: bankName,
      whenLabel: _whenLabel(date, today),
      signedAmountCents: t['amountCents'] as int,
    );
  }

  String _initialsOf(String name) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    if (words.isEmpty) return '?';
    if (words.length == 1) return words.first.substring(0, words.first.length.clamp(0, 2)).toUpperCase();
    return (words[0][0] + words[1][0]).toUpperCase();
  }

  String _whenLabel(DateTime date, DateTime today) {
    final d0 = DateTime(today.year, today.month, today.day);
    final d1 = DateTime(date.year, date.month, date.day);
    final diff = d0.difference(d1).inDays;
    if (diff == 0) return 'hoje';
    if (diff == 1) return 'ontem';
    return DateFormat('dd/MM').format(date);
  }
}
