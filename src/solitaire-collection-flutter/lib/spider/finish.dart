/// Finish overlay gate and Tableau plays that can still win.
library;

import 'dart:collection';

import 'hint.dart';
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

const _finishSearchNodes = 8000;
const _finishStepLimit = 60;
const _finishCloseCompleted = 4;
const _finishCloseBuried = 10;

GameState applyFinishStep(GameState state) {
  final play = nextFinishPlay(state);
  if (play == null) return state;
  return applyDrop(state, play.onto, play.from, play.cardIndex);
}

/// Prefer a play that completes a King-to-Ace run. After Stock is empty, a
/// setup play is allowed if it sits on a path to a win.
FinishPlay? nextFinishPlay(GameState state) {
  if (state.won || state.stock.isNotEmpty) return null;
  if (_completingChainWins(state)) return _nextCompletingPlay(state);
  if (!_readyForOpenSearch(state)) return null;
  return _winningPathPlay(state);
}

bool canFinish(GameState state) {
  if (state.won) return false;
  if (state.stock.isNotEmpty) return false;
  if (_completingChainWins(state)) return true;
  if (!_readyForOpenSearch(state)) return false;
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
    state.stock.isEmpty && !state.won && _tableLooksClose(state);

bool _tableLooksClose(GameState state) {
  if (state.completed.length >= _finishCloseCompleted) return true;
  var buried = 0;
  for (final pile in state.tableau) {
    for (final card in pile) {
      if (!card.faceUp) buried++;
    }
  }
  return buried <= _finishCloseBuried;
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
        final play = FinishPlay(
          from: PileRef.tableau(from),
          cardIndex: idx,
          onto: dest,
        );
        if (!_beneficialPlay(state, play)) continue;
        plays.add(play);
      }
    }
  }
  plays.sort((a, b) => _playScore(state, b).compareTo(_playScore(state, a)));
  return plays;
}

bool _beneficialPlay(GameState state, FinishPlay play) {
  final hint = HintPlay(
    from: play.from,
    cardIndex: play.cardIndex,
    onto: play.onto,
  );
  if (!isBeneficialHint(state, hint)) return false;
  if (_completesOrUncovers(state, play)) return true;
  return tableauMoveLengthensSuitRun(
    state,
    play.from.index,
    play.cardIndex,
    play.onto.index,
  );
}

bool _completesOrUncovers(GameState state, FinishPlay play) {
  final dest = state.tableau[play.onto.index];
  final moving = state.tableau[play.from.index].sublist(play.cardIndex);
  if (completedRunAt([...dest, ...moving])) return true;
  if (play.cardIndex == 0) return false;
  return !state.tableau[play.from.index][play.cardIndex - 1].faceUp;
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
      [for (final card in pile) _cardSearchKey(state, card)].join(','),
  ]..sort();
  return '${state.completed.length}|${piles.join('|')}';
}

String _cardSearchKey(GameState state, PlayingCard card) {
  final face = card.faceUp ? '+' : '-';
  if (state.suitCount == SuitCount.one) return '${card.rank}$face';
  return '${card.id}$face';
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
  final queue = Queue<(GameState, FinishPlay?)>();
  queue.add((start, null));
  final seen = <String>{_searchKey(start)};
  var nodes = 0;
  while (queue.isNotEmpty) {
    if (nodes++ >= _finishSearchNodes) return null;
    final (state, first) = queue.removeFirst();
    if (state.won || isWin(state.completed)) return first;
    for (final play in _legalPlays(state)) {
      final next = applyDrop(state, play.onto, play.from, play.cardIndex);
      if (!seen.add(_searchKey(next))) continue;
      queue.add((next, first ?? play));
    }
  }
  return null;
}
