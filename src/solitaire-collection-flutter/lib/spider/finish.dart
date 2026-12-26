/// Finish overlay gate and completing-run Tableau plays.
library;

import 'reducer.dart';
import 'rules.dart';

class FinishPlay {
  const FinishPlay({
    required this.from,
    required this.cardIndex,
    required this.onto,
  });

  final PileRef from;
  final int cardIndex;
  final PileRef onto;
}

GameState applyFinishStep(GameState state) {
  final play = nextFinishPlay(state);
  if (play == null) return state;
  return applyDrop(state, play.onto, play.from, play.cardIndex);
}

/// Left to right; shortest legal suffix first. A play counts when it
/// increases the completed-run count. The King-to-Ace run then leaves
/// the Tableau on its own.
FinishPlay? nextFinishPlay(GameState state) {
  for (var from = 0; from < state.tableau.length; from++) {
    final pile = state.tableau[from];
    for (var idx = pile.length - 1; idx >= 0; idx--) {
      if (!tableauRunIsLegal(pile, idx)) continue;
      final moving = pile.sublist(idx);
      for (var onto = 0; onto < state.tableau.length; onto++) {
        if (onto == from) continue;
        final dest = PileRef.tableau(onto);
        if (!canMoveOnto(moving, dest, state)) continue;
        final next = applyDrop(state, dest, PileRef.tableau(from), idx);
        if (next.completed.length > state.completed.length) {
          return FinishPlay(
            from: PileRef.tableau(from),
            cardIndex: idx,
            onto: dest,
          );
        }
      }
    }
  }
  return null;
}

bool canFinish(GameState state) {
  if (state.won) return false;
  if (state.stock.isNotEmpty) return false;
  var next = state;
  for (var i = 0; i < 16; i++) {
    if (isWin(next.completed) || next.won) return true;
    final stepped = applyFinishStep(next);
    if (stepped.completed.length <= next.completed.length && !stepped.won) {
      return false;
    }
    next = stepped;
  }
  return next.won || isWin(next.completed);
}

GameState applyFinish(GameState state) {
  var next = state;
  for (var i = 0; i < 16; i++) {
    if (isWin(next.completed) || next.won) break;
    final stepped = applyFinishStep(next);
    if (identical(stepped, next)) break;
    next = stepped;
  }
  return next.copyWith(won: isWin(next.completed), selection: null);
}
