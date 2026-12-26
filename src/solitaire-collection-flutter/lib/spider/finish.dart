/// Finish overlay gate and Tableau plays that can still win.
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

const _finishSearchNodes = 40000;
const _finishStepLimit = 240;

GameState applyFinishStep(GameState state) {
  final play = nextFinishPlay(state);
  if (play == null) return state;
  return applyDrop(state, play.onto, play.from, play.cardIndex);
}

/// Prefer a play that completes a King-to-Ace run. When every card is face
/// up, a setup play is allowed if it sits on a path to a win.
FinishPlay? nextFinishPlay(GameState state) {
  final completing = _nextCompletingPlay(state);
  if (completing != null) return completing;
  if (!_readyForOpenSearch(state)) return null;
  return _winningPathPlay(state);
}

bool canFinish(GameState state) {
  if (state.won) return false;
  if (state.stock.isNotEmpty) return false;
  if (_completingChainWins(state)) return true;
  if (!_allFaceUp(state)) return false;
  return _winningPathPlay(state) != null;
}

GameState applyFinish(GameState state) {
  var next = state;
  for (var i = 0; i < _finishStepLimit; i++) {
    if (isWin(next.completed) || next.won) break;
    final stepped = applyFinishStep(next);
    if (identical(stepped, next)) break;
    next = stepped;
  }
  return next.copyWith(won: isWin(next.completed), selection: null);
}

/// Left to right; shortest legal suffix first. A play counts when it
/// increases the completed-run count. The King-to-Ace run then leaves
/// the Tableau on its own.
FinishPlay? _nextCompletingPlay(GameState state) {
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

bool _completingChainWins(GameState state) {
  var next = state;
  for (var i = 0; i < 16; i++) {
    if (isWin(next.completed) || next.won) return true;
    final play = _nextCompletingPlay(next);
    if (play == null) return false;
    next = applyDrop(next, play.onto, play.from, play.cardIndex);
  }
  return next.won || isWin(next.completed);
}

bool _readyForOpenSearch(GameState state) =>
    state.stock.isEmpty && _allFaceUp(state) && !state.won;

bool _allFaceUp(GameState state) {
  for (final pile in state.tableau) {
    for (final card in pile) {
      if (!card.faceUp) return false;
    }
  }
  return true;
}

List<FinishPlay> _legalPlays(GameState state) {
  final plays = <FinishPlay>[];
  for (var from = 0; from < state.tableau.length; from++) {
    final pile = state.tableau[from];
    for (var idx = pile.length - 1; idx >= 0; idx--) {
      if (!tableauRunIsLegal(pile, idx)) continue;
      final moving = pile.sublist(idx);
      for (var onto = 0; onto < state.tableau.length; onto++) {
        if (onto == from) continue;
        final dest = PileRef.tableau(onto);
        if (!canMoveOnto(moving, dest, state)) continue;
        if (idx == 0 && state.tableau[onto].isEmpty) continue;
        plays.add(
          FinishPlay(from: PileRef.tableau(from), cardIndex: idx, onto: dest),
        );
      }
    }
  }
  plays.sort((a, b) => _playScore(state, b).compareTo(_playScore(state, a)));
  return plays;
}

int _playScore(GameState state, FinishPlay play) {
  final dest = state.tableau[play.onto.index];
  final moving = state.tableau[play.from.index].sublist(play.cardIndex);
  var score = 0;
  if (completedRunAt([...dest, ...moving])) score += 100;
  if (dest.isNotEmpty && dest.last.suit == moving.first.suit) score += 10;
  if (dest.isEmpty) score -= 1;
  return score;
}

String _searchKey(GameState state) {
  final piles = [
    for (final pile in state.tableau)
      [for (final card in pile) card.id].join(','),
  ]..sort();
  return '${state.completed.length}|${piles.join('|')}';
}

String? _cachedSearchKey;
FinishPlay? _cachedSearchPlay;

FinishPlay? _winningPathPlay(GameState start) {
  if (start.won || isWin(start.completed)) return null;
  final key = _searchKey(start);
  if (_cachedSearchKey == key) return _cachedSearchPlay;
  final play = _searchWinningPathPlay(start);
  _cachedSearchKey = key;
  _cachedSearchPlay = play;
  return play;
}

FinishPlay? _searchWinningPathPlay(GameState start) {
  var nodes = 0;
  FinishPlay? walk(GameState state, FinishPlay? first, Set<String> seen) {
    if (state.won || isWin(state.completed)) return first;
    if (nodes++ >= _finishSearchNodes) return null;
    if (!seen.add(_searchKey(state))) return null;
    for (final play in _legalPlays(state)) {
      final next = applyDrop(state, play.onto, play.from, play.cardIndex);
      final hit = walk(next, first ?? play, seen);
      if (hit != null) return hit;
      if (nodes >= _finishSearchNodes) return null;
    }
    return null;
  }

  return walk(start, null, <String>{});
}
