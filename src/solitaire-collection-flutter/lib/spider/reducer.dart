/// Spider reducer.
library;

import '../shared/table_reduce.dart';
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
  final resolvedIndex = from != null && from.area == PileArea.tableau
      ? tableauMoveIndex(getPile(state, from), cardIndex ?? 0)
      : cardIndex;
  if (from != null) {
    next.selection = Selection(from: from, cardIndex: resolvedIndex ?? 0);
  }
  return applyTableDrop(
    state: state,
    onto: onto,
    from: from,
    cardIndex: resolvedIndex,
    selection: next.selection,
    withSelection: (sel) {
      next.selection = sel;
      return next.freeze();
    },
    take: (sel) => _takeSelection(next, sel),
    canDrop: (moving, dest) => _canDrop(moving, dest, next),
    cancel: () {
      next.selection = null;
      return next.freeze();
    },
    move: (sel, moving, dest) {
      _removeSelection(next, sel, moving.length);
      final pile = [...next.tableau[dest.index]];
      pile.addAll([for (final c in moving) c.copyWith(faceUp: true)]);
      next.tableau[dest.index] = pile;
      next.selection = null;
      _collectCompletedRuns(next);
      return next.freeze();
    },
  );
}

GameState applySelect(GameState state, PileRef pile, int? cardIndex) {
  if (pile.area != PileArea.tableau) return state;
  final cards = getPile(state, pile);
  if (cards.isEmpty) {
    return state.copyWith(selection: null);
  }
  final raw = cardIndex ?? cards.length - 1;
  final idx = tableauMoveIndex(cards, raw);
  if (idx < 0 || idx >= cards.length || !cards[idx].faceUp) return state;
  if (!tableauRunIsLegal(cards, idx)) return state;
  return state.copyWith(
    selection: Selection(from: pile, cardIndex: idx),
  );
}

GameState applyAutoMove(GameState state, PileRef from, int? cardIndex) {
  final cards = from.area == PileArea.tableau
      ? getPile(state, from)
      : const <PlayingCard>[];
  final raw = cardIndex ?? (cards.isEmpty ? -1 : cards.length - 1);
  final idx = cards.isEmpty ? raw : tableauMoveIndex(cards, raw);
  return applyTableAutoMove(
    state: state,
    allowedSource: from.area == PileArea.tableau,
    cards: cards,
    cardIndex: idx,
    legalRun: tableauRunIsLegal(cards, idx),
    clearSelection: () => state.copyWith(selection: null),
    findPlay: () => autoMoveHintPlay(state, from, idx),
    drop: (play) => applyDrop(state, play.onto, from, idx),
  );
}

GameState applyTap(GameState state, PileRef pile, int? cardIndex) {
  final cards = pile.area == PileArea.tableau
      ? getPile(state, pile)
      : const <PlayingCard>[];
  final raw = cardIndex ?? (cards.isEmpty ? -1 : cards.length - 1);
  final idx = pile.area == PileArea.tableau && cards.isNotEmpty
      ? tableauMoveIndex(cards, raw)
      : raw;
  return applyTableTap(
    stockTap: pile.area == PileArea.stock,
    onStock: () => dealStock(state),
    hasSelection: state.selection != null,
    selectionOnSamePile: state.selection?.from.sameAs(pile) ?? false,
    retapSameCard: state.selection != null && idx == state.selection!.cardIndex,
    clearSelection: () => state.copyWith(selection: null),
    reselect: () => applySelect(state, pile, cardIndex),
    drop: () => applyDrop(state, pile),
    select: () => applySelect(state, pile, cardIndex),
  );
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
  final sel = state.selection;
  if (sel == null) return {};
  return selectedCardIdsFrom(_takeSelection(_Board(state), sel));
}
