// Not in SPEC.md ("Em aberto: tela de Filtros") — a reasonable shape given
// the backend's TransactionFilter{accountId, categoryId, from, to,
// needsReview} (backend/internal/graph/schema.graphqls): filter the "Todas"
// feed by category, by bank, and by a date range.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/review_models.dart';

class TransactionFilterState {
  const TransactionFilterState({
    this.categories = const {},
    this.banks = const {},
    this.from,
    this.to,
  });

  final Set<String> categories;
  final Set<String> banks;
  final DateTime? from;
  final DateTime? to;

  int get activeCount =>
      categories.length +
      banks.length +
      (from != null ? 1 : 0) +
      (to != null ? 1 : 0);

  TransactionFilterState copyWith({
    Set<String>? categories,
    Set<String>? banks,
    DateTime? from,
    bool clearFrom = false,
    DateTime? to,
    bool clearTo = false,
  }) {
    return TransactionFilterState(
      categories: categories ?? this.categories,
      banks: banks ?? this.banks,
      from: clearFrom ? null : (from ?? this.from),
      to: clearTo ? null : (to ?? this.to),
    );
  }
}

class TransactionFilterController
    extends StateNotifier<TransactionFilterState> {
  TransactionFilterController() : super(const TransactionFilterState());

  void toggleCategory(String category) {
    final next = {...state.categories};
    next.contains(category) ? next.remove(category) : next.add(category);
    state = state.copyWith(categories: next);
  }

  void toggleBank(String bank) {
    final next = {...state.banks};
    next.contains(bank) ? next.remove(bank) : next.add(bank);
    state = state.copyWith(banks: next);
  }

  void setFrom(DateTime? date) =>
      state = state.copyWith(from: date, clearFrom: date == null);
  void setTo(DateTime? date) =>
      state = state.copyWith(to: date, clearTo: date == null);

  void clear() => state = const TransactionFilterState();
}

final transactionFilterProvider =
    StateNotifierProvider<TransactionFilterController, TransactionFilterState>(
  (ref) => TransactionFilterController(),
);

List<ReviewTransaction> applyTransactionFilters(
  List<ReviewTransaction> items,
  TransactionFilterState filter,
) {
  return items.where((t) {
    if (filter.categories.isNotEmpty &&
        !filter.categories.contains(t.displayCategory)) {
      return false;
    }
    if (filter.banks.isNotEmpty && !filter.banks.contains(t.bankName)) {
      return false;
    }
    if (filter.from != null && t.date.isBefore(filter.from!)) {
      return false;
    }
    if (filter.to != null && t.date.isAfter(filter.to!)) {
      return false;
    }
    return true;
  }).toList();
}
