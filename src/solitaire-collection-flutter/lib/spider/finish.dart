/// Finish overlay gate and Tableau plays that can still win.
library;

import 'dart:collection';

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

const _finishSearchNodes = 20000;
const _finishSearchDepth = 9;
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

class _SearchCard {
  const _SearchCard(this.suit, this.rank, this.faceUp);

  final String suit;
  final int rank;
  final bool faceUp;

  _SearchCard get faceUpCard => faceUp ? this : _SearchCard(suit, rank, true);
}

class _SearchBoard {
  _SearchBoard(this.tableau, this.completed, this.suitCount);

  factory _SearchBoard.fromGame(GameState state) => _SearchBoard(
    [
      for (final pile in state.tableau)
        [
          for (final card in pile)
            _SearchCard(card.suit, card.rank, card.faceUp),
        ],
    ],
    state.completed.length,
    state.suitCount,
  );

  final List<List<_SearchCard>> tableau;
  final int completed;
  final SuitCount suitCount;

  bool get won => completed >= spiderCompletedCount;

  _PackedKey get key {
    final piles = [for (final pile in tableau) _encodePile(pile)]
      ..sort(_compareCodes);
    return _PackedKey([completed, for (final pile in piles) ...pile]);
  }

  _PackedKey get layoutKey =>
      _PackedKey([completed, for (final pile in tableau) ..._encodePile(pile)]);

  List<int> _encodePile(List<_SearchCard> pile) => [
    pile.length,
    for (final card in pile) _cardCode(card),
  ];

  int _cardCode(_SearchCard card) {
    if (suitCount == SuitCount.one) {
      return card.rank | (card.faceUp ? 0x10 : 0);
    }
    return card.rank | (_suitCode(card.suit) << 4) | (card.faceUp ? 0x40 : 0);
  }

  _SearchBoard apply(FinishPlay play) {
    final next = [
      for (final pile in tableau) [...pile],
    ];
    final moving = next[play.from.index].sublist(play.cardIndex);
    next[play.from.index] = next[play.from.index].sublist(0, play.cardIndex);
    _flipExposed(next, play.from.index);
    next[play.onto.index] = [
      ...next[play.onto.index],
      for (final card in moving) card.faceUpCard,
    ];
    var done = completed;
    var moved = true;
    while (moved) {
      moved = false;
      for (var col = 0; col < next.length; col++) {
        if (!_completedRunAt(next[col])) continue;
        next[col] = next[col].sublist(0, next[col].length - 13);
        _flipExposed(next, col);
        done++;
        moved = true;
      }
    }
    return _SearchBoard(next, done, suitCount);
  }
}

class _PackedKey {
  _PackedKey(this.codes) : hash = Object.hashAll(codes);

  final List<int> codes;
  final int hash;

  @override
  int get hashCode => hash;

  @override
  bool operator ==(Object other) {
    if (other is! _PackedKey) return false;
    if (hash != other.hash || codes.length != other.codes.length) return false;
    for (var i = 0; i < codes.length; i++) {
      if (codes[i] != other.codes[i]) return false;
    }
    return true;
  }
}

int _suitCode(String suit) => switch (suit) {
  'hearts' => 1,
  'diamonds' => 2,
  'clubs' => 3,
  _ => 0,
};

int _compareCodes(List<int> a, List<int> b) {
  final n = a.length < b.length ? a.length : b.length;
  for (var i = 0; i < n; i++) {
    final diff = a[i] - b[i];
    if (diff != 0) return diff;
  }
  return a.length - b.length;
}

void _flipExposed(List<List<_SearchCard>> tableau, int col) {
  final pile = tableau[col];
  if (pile.isEmpty || pile.last.faceUp) return;
  pile[pile.length - 1] = pile.last.faceUpCard;
}

bool _runIsLegal(List<_SearchCard> pile, int cardIndex) {
  if (cardIndex < 0 || cardIndex >= pile.length) return false;
  if (!pile[cardIndex].faceUp) return false;
  for (var i = cardIndex; i < pile.length - 1; i++) {
    final a = pile[i];
    final b = pile[i + 1];
    if (!b.faceUp) return false;
    if (a.suit != b.suit) return false;
    if (b.rank != a.rank - 1) return false;
  }
  return true;
}

bool _canMoveOnto(List<_SearchCard> moving, List<_SearchCard> dest) {
  if (moving.isEmpty) return false;
  if (dest.isEmpty) return true;
  if (!dest.last.faceUp) return false;
  return moving.first.rank == dest.last.rank - 1;
}

int _sameSuitSuffixLength(List<_SearchCard> pile) {
  if (pile.isEmpty || !pile.last.faceUp) return 0;
  var n = 1;
  for (var i = pile.length - 2; i >= 0; i--) {
    final parent = pile[i];
    final child = pile[i + 1];
    if (!parent.faceUp) break;
    if (parent.suit != child.suit) break;
    if (child.rank != parent.rank - 1) break;
    n++;
  }
  return n;
}

bool _completedRunAt(List<_SearchCard> pile) {
  if (pile.length < 13) return false;
  final start = pile.length - 13;
  if (pile[start].rank != 13) return false;
  final suit = pile[start].suit;
  for (var i = 0; i < 13; i++) {
    final card = pile[start + i];
    if (!card.faceUp) return false;
    if (card.suit != suit) return false;
    if (card.rank != 13 - i) return false;
  }
  return true;
}

List<FinishPlay> _legalPlays(_SearchBoard board) {
  final plays = <FinishPlay>[];
  for (var from = 0; from < board.tableau.length; from++) {
    final pile = board.tableau[from];
    for (var idx = pile.length - 1; idx >= 0; idx--) {
      if (!_runIsLegal(pile, idx)) continue;
      final moving = pile.sublist(idx);
      for (var onto = 0; onto < board.tableau.length; onto++) {
        if (onto == from) continue;
        if (!_canMoveOnto(moving, board.tableau[onto])) continue;
        if (idx == 0 && board.tableau[onto].isEmpty) continue;
        final play = FinishPlay(
          from: PileRef.tableau(from),
          cardIndex: idx,
          onto: PileRef.tableau(onto),
        );
        if (!_beneficialPlay(board, play)) continue;
        plays.add(play);
      }
    }
  }
  plays.sort((a, b) => _playScore(board, b).compareTo(_playScore(board, a)));
  return plays;
}

bool _beneficialPlay(_SearchBoard board, FinishPlay play) {
  if (_completesOrUncovers(board, play)) return true;
  final dest = board.tableau[play.onto.index];
  if (dest.isEmpty) return false;
  final moving = board.tableau[play.from.index].sublist(play.cardIndex);
  if (dest.last.suit != moving.first.suit) return false;
  return _sameSuitSuffixLength([...dest, ...moving]) >
      _sameSuitSuffixLength(board.tableau[play.from.index]);
}

bool _completesOrUncovers(_SearchBoard board, FinishPlay play) {
  final dest = board.tableau[play.onto.index];
  final moving = board.tableau[play.from.index].sublist(play.cardIndex);
  if (_completedRunAt([...dest, ...moving])) return true;
  if (play.cardIndex == 0) return false;
  return !board.tableau[play.from.index][play.cardIndex - 1].faceUp;
}

int _playScore(_SearchBoard board, FinishPlay play) {
  final dest = board.tableau[play.onto.index];
  final moving = board.tableau[play.from.index].sublist(play.cardIndex);
  var score = 0;
  if (_completedRunAt([...dest, ...moving])) score += 100;
  if (dest.isNotEmpty && dest.last.suit == moving.first.suit) score += 10;
  if (dest.isEmpty) score -= 1;
  return score;
}

List<FinishPlay>? _cachedPath;
List<_PackedKey>? _cachedPathKeys;
_PackedKey? _cachedNoWinKey;

FinishPlay? _winningPathPlay(GameState start) {
  if (start.won || isWin(start.completed)) return null;
  final board = _SearchBoard.fromGame(start);
  final cached = _cachedPlayFor(board.layoutKey);
  if (cached != null) return cached;
  if (_cachedNoWinKey == board.key) return null;
  final path = _searchWinningPath(board);
  if (path == null || path.isEmpty) {
    _cachedPath = null;
    _cachedPathKeys = null;
    _cachedNoWinKey = board.key;
    return null;
  }
  _cachedNoWinKey = null;
  _cachedPath = path;
  _cachedPathKeys = _pathKeys(board, path);
  return path.first;
}

FinishPlay? _cachedPlayFor(_PackedKey layoutKey) {
  final keys = _cachedPathKeys;
  final path = _cachedPath;
  if (keys == null || path == null) return null;
  for (var i = 0; i < keys.length; i++) {
    if (keys[i] == layoutKey) return path[i];
  }
  return null;
}

List<_PackedKey> _pathKeys(_SearchBoard start, List<FinishPlay> path) {
  final keys = <_PackedKey>[];
  var board = start;
  for (final play in path) {
    keys.add(board.layoutKey);
    board = board.apply(play);
  }
  return keys;
}

List<FinishPlay>? _searchWinningPath(_SearchBoard start) {
  final queue = Queue<(_SearchBoard, List<FinishPlay>)>();
  queue.add((start, const []));
  final seen = <_PackedKey>{start.key};
  var nodes = 0;
  while (queue.isNotEmpty) {
    if (nodes++ >= _finishSearchNodes) return null;
    final (board, path) = queue.removeFirst();
    if (board.won) return path;
    if (path.length >= _finishSearchDepth) continue;
    for (final play in _legalPlays(board)) {
      final next = board.apply(play);
      if (!seen.add(next.key)) continue;
      queue.add((next, [...path, play]));
    }
  }
  return null;
}
