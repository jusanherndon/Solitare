/// Shared tap / drop / Auto-move choreography. Variant reducers own pile rules.
library;

import 'cards.dart';
import 'pile_ref.dart';
import 'play.dart';

Set<String> selectedCardIdsFrom(List<PlayingCard>? cards) => {
  for (final c in cards ?? const <PlayingCard>[]) c.id,
};

/// Stock tap, retap, drop onto another pile, or select.
S applyTableTap<S>({
  required bool stockTap,
  required S Function() onStock,
  required bool hasSelection,
  required bool selectionOnSamePile,
  required bool retapSameCard,
  required S Function() clearSelection,
  required S Function() reselect,
  required S Function() drop,
  required S Function() select,
}) {
  if (stockTap) return onStock();
  if (hasSelection && selectionOnSamePile) {
    if (retapSameCard) return clearSelection();
    return reselect();
  }
  if (hasSelection) return drop();
  return select();
}

/// Drop the current Selection, or cancel it when the play is illegal.
S applyTableDrop<S>({
  required S state,
  required PileRef onto,
  PileRef? from,
  int? cardIndex,
  required Selection? selection,
  required S Function(Selection? selection) withSelection,
  required List<PlayingCard>? Function(Selection sel) take,
  required bool Function(List<PlayingCard> moving, PileRef onto) canDrop,
  required S Function() cancel,
  required S Function(Selection sel, List<PlayingCard> moving, PileRef onto)
  move,
}) {
  final sel = from != null
      ? Selection(from: from, cardIndex: cardIndex ?? 0)
      : selection;
  if (sel == null) return state;
  if (sel.from.sameAs(onto)) return withSelection(null);
  final moving = take(sel);
  if (moving == null || !canDrop(moving, onto)) return cancel();
  return move(sel, moving, onto);
}

S applyTableAutoMove<S>({
  required S state,
  required bool allowedSource,
  required List<PlayingCard> cards,
  required int cardIndex,
  required bool legalRun,
  required S Function() clearSelection,
  required HintPlay? Function() findPlay,
  required S Function(HintPlay play) drop,
}) {
  if (!allowedSource) return state;
  if (cards.isEmpty) return clearSelection();
  if (cardIndex < 0 || cardIndex >= cards.length || !cards[cardIndex].faceUp) {
    return clearSelection();
  }
  if (!legalRun) return clearSelection();
  final play = findPlay();
  if (play == null) return clearSelection();
  return drop(play);
}
