/// Undo history around the pure Klondike reducer. Selection-only changes are skipped.
library;

import '../shared/undo.dart' as undo;
import 'deal.dart';
import 'finish.dart';
import 'reducer.dart';
import 'rules.dart';

typedef GameMeta = undo.GameMeta<GameState>;

Map<String, PileRef> _faceUpHomes(GameState state) {
  final homes = <String, PileRef>{};
  for (final c in state.waste) {
    homes[c.id] = const PileRef.waste();
  }
  for (var i = 0; i < 4; i++) {
    for (final c in state.foundations[i]) {
      homes[c.id] = PileRef.foundation(i);
    }
  }
  for (var i = 0; i < 7; i++) {
    for (final c in state.tableau[i]) {
      homes[c.id] = PileRef.tableau(i);
    }
  }
  return homes;
}

String boardKey(GameState state) {
  Object card(PlayingCard c) => [c.id, c.suit, c.rank, c.faceUp];
  return [
    state.stock.map(card).toList(),
    state.waste.map(card).toList(),
    [for (final p in state.foundations) p.map(card).toList()],
    [for (final p in state.tableau) p.map(card).toList()],
    state.won,
  ].toString();
}

GameMeta initMeta({
  int seed = 42,
  DrawType drawType = DrawType.drawOne,
  bool suitOrderedFoundations = false,
}) => GameMeta(
  present: dealGame(
    seed: seed,
    drawType: drawType,
    suitOrderedFoundations: suitOrderedFoundations,
  ),
  past: const [],
);

GameMeta applySuitOrderedFoundations(GameMeta meta, bool ordered) => GameMeta(
  present: withSuitOrderedFoundations(meta.present, ordered),
  past: [
    for (final state in meta.past) withSuitOrderedFoundations(state, ordered),
  ],
  finishContinued: meta.finishContinued,
);

sealed class MetaAction {
  const MetaAction();
}

class UndoMetaAction extends MetaAction {
  const UndoMetaAction();
}

class GameMetaAction extends MetaAction {
  const GameMetaAction(this.action);
  final GameAction action;
}

class FinishMetaAction extends MetaAction {
  const FinishMetaAction();
}

class FinishStepMetaAction extends MetaAction {
  const FinishStepMetaAction();
}

class ContinueFinishMetaAction extends MetaAction {
  const ContinueFinishMetaAction();
}

GameState _recorded(GameState before, GameState next) => undo.recordHintMeta(
  before: before,
  next: next,
  seenFaceUp: before.seenFaceUp,
  previousStops: before.hintLoopStops,
  beforeHomes: _faceUpHomes(before),
  afterHomes: _faceUpHomes(next),
  faceUpTableKey: faceUpTableKey(next),
  attach: (state, {required seenFaceUp, required hintLoopStops}) =>
      state.copyWith(seenFaceUp: seenFaceUp, hintLoopStops: hintLoopStops),
);

GameMeta reduceMeta(GameMeta state, MetaAction action) {
  switch (action) {
    case UndoMetaAction():
      return undo.undoGameMeta(state, won: state.present.won);
    case FinishMetaAction():
      var meta = state;
      for (var i = 0; i < 52; i++) {
        if (meta.present.won) break;
        final stepped = applyFinishStep(meta.present);
        final next = stepped.copyWith(
          won: isWin(stepped.foundations),
          selection: null,
        );
        if (boardKey(next) == boardKey(meta.present)) break;
        meta = meta.copyWith(present: next, past: [...meta.past, meta.present]);
      }
      return meta;
    case FinishStepMetaAction():
      final stepped = applyFinishStep(state.present);
      final next = stepped.copyWith(
        won: isWin(stepped.foundations),
        selection: null,
      );
      if (boardKey(next) == boardKey(state.present)) {
        return state.copyWith(present: next);
      }
      return state.copyWith(
        present: next,
        past: [...state.past, state.present],
      );
    case ContinueFinishMetaAction():
      return state.copyWith(finishContinued: true);
    case GameMetaAction(:final action):
      if (action is NewGameAction) {
        return GameMeta(present: reduce(state.present, action), past: const []);
      }
      final next = reduce(state.present, action);
      return undo.recordGameMove(
        meta: state,
        next: next,
        boardKey: boardKey,
        recorded: (moved) => _recorded(state.present, moved),
      );
  }
}
