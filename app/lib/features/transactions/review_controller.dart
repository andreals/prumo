// Ports the interaction logic from
// docs/design-handoff/telas/Transacoes.dc.html's `Component.renderVals()`
// 1:1 — tab selection, per-row category pick, and confirm — so the review
// flow behaves exactly like the design, not just looks like it.
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/review_models.dart';

enum ReviewTab { review, all }

class ReviewUiState {
  const ReviewUiState({
    this.tab = ReviewTab.review,
    this.picks = const {},
    this.done = const {},
  });

  final ReviewTab tab;
  final Map<int, String> picks;
  final Set<int> done;

  ReviewUiState copyWith(
      {ReviewTab? tab, Map<int, String>? picks, Set<int>? done}) {
    return ReviewUiState(
      tab: tab ?? this.tab,
      picks: picks ?? this.picks,
      done: done ?? this.done,
    );
  }
}

class ReviewController extends StateNotifier<ReviewUiState> {
  ReviewController() : super(const ReviewUiState());

  void showReview() => state = state.copyWith(tab: ReviewTab.review);
  void showAll() => state = state.copyWith(tab: ReviewTab.all);

  void pick(int txId, String category) {
    state = state.copyWith(picks: {...state.picks, txId: category});
  }

  void confirm(int txId) {
    state = state.copyWith(done: {...state.done, txId});
  }
}

final reviewControllerProvider =
    StateNotifierProvider<ReviewController, ReviewUiState>(
  (ref) => ReviewController(),
);

/// One row's derived view state — mirrors the `rows.map(...)` block in the
/// design's `renderVals()`.
class ReviewRowView {
  const ReviewRowView({
    required this.tx,
    required this.chosenCategory,
    required this.isDone,
    required this.isOpen,
  });

  final ReviewTransaction tx;
  final String chosenCategory;
  final bool isDone;
  final bool isOpen;
}

List<ReviewRowView> buildReviewRows(
    List<ReviewTransaction> items, ReviewUiState ui) {
  final pending = items.where((t) => !ui.done.contains(t.id)).toList();
  final rows = <ReviewRowView>[];
  for (var i = 0; i < items.length; i++) {
    final t = items[i];
    final chosen = ui.picks[t.id] ?? t.suggestedCategory;
    final isDone = ui.done.contains(t.id);
    final firstOpen = pending.isNotEmpty && pending.first.id == t.id;
    final isOpen = !isDone &&
        ui.tab == ReviewTab.review &&
        (firstOpen || ui.picks.containsKey(t.id) || i < 2);
    rows.add(ReviewRowView(
        tx: t, chosenCategory: chosen, isDone: isDone, isOpen: isOpen));
  }
  return rows;
}
