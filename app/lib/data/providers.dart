// Wires every screen to its repository. Each one is either real (backed by
// the GraphQL API) or *Fake* (hardcoded, matching the design exactly) —
// Home is real as of Sprint 2; the rest stay fake until their resolvers
// exist server-side (see the comment on each Fake*Repository for which
// sprint that is).
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/graphql/graphql_client.dart';
import 'models/budget_models.dart';
import 'models/card_models.dart';
import 'models/connections_models.dart';
import 'models/home_models.dart';
import 'models/notification_models.dart';
import 'models/review_models.dart';
import 'repositories/budgets_repository.dart';
import 'repositories/cards_repository.dart';
import 'repositories/connections_repository.dart';
import 'repositories/graphql_home_repository.dart';
import 'repositories/home_repository.dart';
import 'repositories/notifications_repository.dart';
import 'repositories/transactions_repository.dart';

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return GraphQLHomeRepository(ref.watch(graphqlClientProvider));
});
final transactionsRepositoryProvider =
    Provider<TransactionsRepository>((ref) => FakeTransactionsRepository());
final cardsRepositoryProvider =
    Provider<CardsRepository>((ref) => FakeCardsRepository());
final budgetsRepositoryProvider =
    Provider<BudgetsRepository>((ref) => FakeBudgetsRepository());
final connectionsRepositoryProvider =
    Provider<ConnectionsRepository>((ref) => FakeConnectionsRepository());
final notificationsRepositoryProvider =
    Provider<NotificationsRepository>((ref) => FakeNotificationsRepository());

DateTime _currentMonth() {
  final now = DateTime.now();
  return DateTime(now.year, now.month);
}

final homeDataProvider = FutureProvider<HomeData>((ref) {
  return ref.watch(homeRepositoryProvider).fetchHome(_currentMonth());
});

final transactionsQueryProvider =
    FutureProvider<TransactionsQueryResult>((ref) {
  return ref.watch(transactionsRepositoryProvider).fetchTransactions();
});

final cardsListProvider = FutureProvider<List<CardSummary>>((ref) {
  return ref.watch(cardsRepositoryProvider).fetchCards();
});

/// Which card is selected on the Cartões screen — defaults to the first one
/// once `cardsListProvider` resolves (set by the screen, not here).
final selectedCardIdProvider = StateProvider<String?>((ref) => null);

final cardBillProvider = FutureProvider.autoDispose<CardBill>((ref) async {
  final cards = await ref.watch(cardsListProvider.future);
  final selected = ref.watch(selectedCardIdProvider) ?? cards.first.id;
  return ref
      .watch(cardsRepositoryProvider)
      .fetchBill(selected, _currentMonth());
});

final budgetsDataProvider = FutureProvider<BudgetsData>((ref) {
  return ref.watch(budgetsRepositoryProvider).fetchBudgets(_currentMonth());
});

final connectionsDataProvider = FutureProvider<ConnectionsData>((ref) {
  return ref.watch(connectionsRepositoryProvider).fetchConnections();
});

final notificationsProvider = FutureProvider<List<AppNotification>>((ref) {
  return ref.watch(notificationsRepositoryProvider).fetchNotifications();
});
