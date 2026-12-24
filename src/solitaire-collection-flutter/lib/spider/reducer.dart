/// Spider reducer.
library;

import 'deal.dart';
import 'hint.dart';
import 'rules.dart';

sealed class GameAction {
  const GameAction();
}

class NewGameAction extends GameAction {
  const NewGameAction([this.seed, this.suitCount = SuitCount.one]);
  final int? seed;
  final SuitCount suitCount;
}

class DealAction extends GameAction {
  const DealAction();
}

class TapAction extends GameAction {
  const TapAction(this.pile, [this.cardIndex]);
  final PileRef pile;
  final int? cardIndex;
}

class DropAction extends GameAction {
  const DropAction(this.onto, {this.from, this.cardIndex});
  final PileRef onto;
  final PileRef? from;
  final int? cardIndex;
}

class AutoMoveAction extends GameAction {
  const AutoMoveAction(this.pile, [this.cardIndex]);
  final PileRef pile;
  final int? cardIndex;
}

class ClearSelectionAction extends GameAction {
  const ClearSelectionAction();
}

class _Board {
  _Board(GameState state)
    : stock = [...state.stock],
      tableau = [
        for (final p in state.tableau) [...p],
      ],
      completed = [
        for (final p in state.completed) [...p],
      ],
      selection = state.selection,
      won = state.won,
      suitCount = state.suitCount,
      seed = state.seed,
      seenFaceUp = state.seenFaceUp,
      hintLoopStops = state.hintLoopStops;

  List<PlayingCard> stock;
  List<List<PlayingCard>> tableau;
  List<List<PlayingCard>> completed;
  Selection? selection;
  bool won;
  SuitCount suitCount;
  int? seed;
  Set<String> seenFaceUp;
  List<HintLoopStop> hintLoopStops;

  GameState freeze() => GameState(
    stock: stock,
    tableau: tableau,
    completed: completed,
    selection: selection,
    won: won,
    suitCount: suitCount,
    seed: seed,
    seenFaceUp: seenFaceUp,
    hintLoopStops: hintLoopStops,
  );
}

List<PlayingCard>? _takeSelection(_Board state, Selection sel) {
  if (sel.from.area != PileArea.tableau) return null;
  final pile = state.tableau[sel.from.index];
  if (!tableauRunIsLegal(pile, sel.cardIndex)) return null;
  return pile.sublist(sel.cardIndex);
}

void _flipExposed(_Board state, int col) {
  final pile = state.tableau[col];
  if (pile.isEmpty || pile.last.faceUp) return;
  pile[pile.length - 1] = pile.last.copyWith(faceUp: true);
}

void _collectCompletedRuns(_Board state) {
  var moved = true;
  while (moved) {
    moved = false;
    for (var col = 0; col < state.tableau.length; col++) {
      final pile = state.tableau[col];
      if (!completedRunAt(pile)) continue;
      state.completed.add(pile.sublist(pile.length - 13));
      state.tableau[col] = pile.sublist(0, pile.length - 13);
      _flipExposed(state, col);
      moved = true;
    }
  }
  state.won = isWin(state.completed);
}

void _removeSelection(_Board state, Selection sel, int count) {
  final pile = [...state.tableau[sel.from.index]];
  pile.removeRange(sel.cardIndex, sel.cardIndex + count);
  state.tableau[sel.from.index] = pile;
  _flipExposed(state, sel.from.index);
}

bool _canDrop(List<PlayingCard> moving, PileRef onto, _Board state) {
  if (moving.isEmpty) return false;
  if (onto.area != PileArea.tableau) return false;
  final targetPile = state.tableau[onto.index];
  final target = targetPile.isEmpty ? null : targetPile.last;
  if (target != null && !target.faceUp) return false;
  return canStackOnTableau(moving.first, target);
}

GameState applyDrop(
  GameState state,
  PileRef onto, [
  PileRef? from,
  int? cardIndex,
]) {
  final next = _Board(state);
  if (from != null) {
    next.selection = Selection(from: from, cardIndex: cardIndex ?? 0);
  }
  final sel = next.selection;
  if (sel == null) return state;
  if (sel.from.sameAs(onto)) {
    next.selection = null;
    return next.freeze();
  }
  final moving = _takeSelection(next, sel);
  if (moving == null || !_canDrop(moving, onto, next)) {
    next.selection = null;
    return next.freeze();
  }
  _removeSelection(next, sel, moving.length);
  final dest = [...next.tableau[onto.index]];
  dest.addAll([for (final c in moving) c.copyWith(faceUp: true)]);
  next.tableau[onto.index] = dest;
  next.selection = null;
  _collectCompletedRuns(next);
  return next.freeze();
}

GameState applySelect(GameState state, PileRef pile, int? cardIndex) {
  if (pile.area != PileArea.tableau) return state;
  final cards = getPile(state, pile);
  if (cards.isEmpty) {
    return state.copyWith(selection: null);
  }
  final idx = cardIndex ?? cards.length - 1;
  if (idx < 0 || idx >= cards.length || !cards[idx].faceUp) return state;
  if (!tableauRunIsLegal(cards, idx)) return state;
  return state.copyWith(
    selection: Selection(from: pile, cardIndex: idx),
  );
}

GameState applyAutoMove(GameState state, PileRef from, int? cardIndex) {
  if (from.area != PileArea.tableau) return state;
  final cards = getPile(state, from);
  if (cards.isEmpty) {
    return state.copyWith(selection: null);
  }
  final idx = cardIndex ?? cards.length - 1;
  if (idx < 0 || idx >= cards.length || !cards[idx].faceUp) {
    return state.copyWith(selection: null);
  }
  if (!tableauRunIsLegal(cards, idx)) {
    return state.copyWith(selection: null);
  }
  final play = autoMoveHintPlay(state, from, idx);
  if (play == null) {
    return state.copyWith(selection: null);
  }
  return applyDrop(state, play.onto, from, idx);
}

GameState applyTap(GameState state, PileRef pile, int? cardIndex) {
  if (pile.area == PileArea.stock) return dealStock(state);
  if (state.selection != null && state.selection!.from.sameAs(pile)) {
    final cards = getPile(state, pile);
    final idx = cardIndex ?? cards.length - 1;
    if (idx == state.selection!.cardIndex) {
      return state.copyWith(selection: null);
    }
    return applySelect(state, pile, cardIndex);
  }
  if (state.selection != null) return applyDrop(state, pile);
  return applySelect(state, pile, cardIndex);
}

GameState dealStock(GameState state) {
  if (!canDealStock(state)) {
    return state.copyWith(selection: null);
  }
  final next = _Board(state);
  next.selection = null;
  for (var col = 0; col < spiderTableauCount; col++) {
    next.tableau[col] = [
      ...next.tableau[col],
      next.stock.removeLast().copyWith(faceUp: true),
    ];
  }
  _collectCompletedRuns(next);
  return next.freeze();
}

GameState reduce(GameState state, GameAction action) {
  switch (action) {
    case NewGameAction(:final seed, :final suitCount):
      return dealGame(
        seed: seed ?? DateTime.now().millisecondsSinceEpoch,
        suitCount: suitCount,
      );
    case DealAction():
      return dealStock(state);
    case TapAction(:final pile, :final cardIndex):
      return applyTap(state, pile, cardIndex);
    case DropAction(:final onto, :final from, :final cardIndex):
      return applyDrop(state, onto, from, cardIndex);
    case AutoMoveAction(:final pile, :final cardIndex):
      return applyAutoMove(state, pile, cardIndex);
    case ClearSelectionAction():
      return state.copyWith(selection: null);
  }
}

Set<String> selectedCardIds(GameState state) {
  final ids = <String>{};
  final sel = state.selection;
  if (sel == null) return ids;
  final cards = _takeSelection(_Board(state), sel);
  if (cards == null) return ids;
  for (final c in cards) {
    ids.add(c.id);
  }
  return ids;
}
