/// Hint cycle: legal face-up Tableau plays. New plays only while any exist.
library;

import 'reducer.dart';
import 'rules.dart';

class HintPlay {
  const HintPlay({
    required this.from,
    required this.cardIndex,
    required this.onto,
  });

  final PileRef from;
  final int cardIndex;
  final PileRef onto;

  @override
  bool operator ==(Object other) =>
      other is HintPlay &&
      from == other.from &&
      cardIndex == other.cardIndex &&
      onto == other.onto;

  @override
  int get hashCode => Object.hash(from, cardIndex, onto);
}

List<PlayingCard> _moving(GameState state, PileRef from, int cardIndex) {
  if (from.area != PileArea.tableau) return const [];
  final pile = state.tableau[from.index];
  if (!tableauRunIsLegal(pile, cardIndex)) return const [];
  return pile.sublist(cardIndex);
}

bool _wholePileToEmpty(GameState state, HintPlay play) {
  if (play.onto.area != PileArea.tableau) return false;
  if (state.tableau[play.onto.index].isNotEmpty) return false;
  return play.cardIndex == 0;
}

/// A run already sitting on a same-suit parent, moved onto another card of
/// that same rank. Ace from 2♠ to 2♠ does not change the suit build. A hop
/// that finishes a King-to-Ace run stays in the ordinary Hint list.
bool _sameSuitRehome(GameState state, HintPlay play) {
  if (play.cardIndex == 0) return false;
  if (play.onto.area != PileArea.tableau) return false;
  final pile = state.tableau[play.from.index];
  if (play.cardIndex >= pile.length) return false;
  final parent = pile[play.cardIndex - 1];
  final moving = pile[play.cardIndex];
  if (!parent.faceUp) return false;
  if (parent.suit != moving.suit) return false;
  if (parent.rank != moving.rank + 1) return false;
  final dest = state.tableau[play.onto.index];
  if (dest.isEmpty) return false;
  if (dest.last.rank != parent.rank) return false;
  return !_completesRun(state, play);
}

/// Same-suit hop that grows a longer suit sequence. Hidden until it is the
/// only way to keep Hint from going dim while Stock cannot deal.
bool _lengtheningSameSuitHop(GameState state, HintPlay play) {
  if (!_sameSuitRehome(state, play)) return false;
  return tableauMoveLengthensSuitRun(
    state,
    play.from.index,
    play.cardIndex,
    play.onto.index,
  );
}

bool _sameSuitBuild(GameState state, HintPlay play) {
  final dest = state.tableau[play.onto.index];
  if (dest.isEmpty) return false;
  final moving = _moving(state, play.from, play.cardIndex);
  if (moving.isEmpty) return false;
  return dest.last.suit == moving.first.suit;
}

bool _uncovers(GameState state, HintPlay play) {
  if (play.cardIndex == 0) return false;
  final pile = state.tableau[play.from.index];
  return !pile[play.cardIndex - 1].faceUp;
}

bool _completesRun(GameState state, HintPlay play) {
  final moving = _moving(state, play.from, play.cardIndex);
  if (moving.isEmpty) return false;
  return completedRunAt([...state.tableau[play.onto.index], ...moving]);
}

int _rank(GameState state, HintPlay play) {
  if (_completesRun(state, play)) return 0;
  if (_sameSuitBuild(state, play) && _uncovers(state, play)) return 1;
  if (_sameSuitBuild(state, play)) return 2;
  if (_uncovers(state, play)) return 3;
  if (state.tableau[play.onto.index].isEmpty) {
    final moving = _playCard(state, play);
    if (moving?.rank == 13) return 4;
    return 5;
  }
  return 6;
}

PlayingCard? _playCard(GameState state, HintPlay play) {
  final pile = getPile(state, play.from);
  if (play.cardIndex < 0 || play.cardIndex >= pile.length) return null;
  return pile[play.cardIndex];
}

/// Reverse of a play while that card still sits where the play put it.
bool _blockedByLoopStop(GameState state, HintPlay play) {
  final moving = _playCard(state, play);
  if (moving == null) return false;
  for (final stop in state.hintLoopStops) {
    if (stop.cardId != moving.id) continue;
    if (play.from.sameAs(stop.onto) && play.onto.sameAs(stop.from)) {
      return true;
    }
  }
  return false;
}

bool _isNew(GameState state, HintPlay play) {
  final next = applyDrop(state, play.onto, play.from, play.cardIndex);
  return !state.seenFaceUp.contains(faceUpTableKey(next));
}

/// Face-up Tableau sources only. Stock deals are not Hint plays.
List<HintPlay> legalHintPlays(GameState state) {
  final plays = <HintPlay>[];
  for (var from = 0; from < state.tableau.length; from++) {
    final pile = state.tableau[from];
    for (var idx = pile.length - 1; idx >= 0; idx--) {
      if (!tableauRunIsLegal(pile, idx)) continue;
      final moving = pile.sublist(idx);
      for (var onto = 0; onto < state.tableau.length; onto++) {
        if (onto == from) continue;
        final play = HintPlay(
          from: PileRef.tableau(from),
          cardIndex: idx,
          onto: PileRef.tableau(onto),
        );
        if (!canMoveOnto(moving, play.onto, state)) continue;
        if (_wholePileToEmpty(state, play)) continue;
        if (_sameSuitRehome(state, play)) continue;
        plays.add(play);
      }
    }
  }
  plays.sort((a, b) {
    final rank = _rank(state, a).compareTo(_rank(state, b));
    if (rank != 0) return rank;
    final fromCmp = a.from.index.compareTo(b.from.index);
    if (fromCmp != 0) return fromCmp;
    return a.onto.index.compareTo(b.onto.index);
  });
  return plays;
}

bool _fillsEmptyForDeal(GameState state, HintPlay play) {
  if (state.stock.length < spiderDealSize) return false;
  if (play.onto.area != PileArea.tableau) return false;
  return state.tableau[play.onto.index].isEmpty;
}

/// A play that finishes a run, uncovers, builds in suit, or fills an empty
/// pile so Stock can deal.
bool isBeneficialHint(GameState state, HintPlay play) {
  if (_completesRun(state, play)) return true;
  if (_uncovers(state, play)) return true;
  if (_sameSuitBuild(state, play)) return true;
  return _fillsEmptyForDeal(state, play);
}

List<HintPlay> _lastResortSameSuitHops(GameState state) {
  final plays = <HintPlay>[];
  for (var from = 0; from < state.tableau.length; from++) {
    final pile = state.tableau[from];
    for (var idx = pile.length - 1; idx >= 0; idx--) {
      if (!tableauRunIsLegal(pile, idx)) continue;
      final moving = pile.sublist(idx);
      for (var onto = 0; onto < state.tableau.length; onto++) {
        if (onto == from) continue;
        final play = HintPlay(
          from: PileRef.tableau(from),
          cardIndex: idx,
          onto: PileRef.tableau(onto),
        );
        if (!canMoveOnto(moving, play.onto, state)) continue;
        if (!_lengtheningSameSuitHop(state, play)) continue;
        plays.add(play);
      }
    }
  }
  plays.sort((a, b) {
    final fromCmp = a.from.index.compareTo(b.from.index);
    if (fromCmp != 0) return fromCmp;
    return a.onto.index.compareTo(b.onto.index);
  });
  return plays;
}

/// New plays only. Repeats of a seen face-up table stay omitted.
/// Reverse of a play stays omitted while that card still sits where the play
/// put it. If Stock can deal and every remaining play is a mixed-suit shuffle
/// that does not uncover or finish a run, Hint stops so the player can ask
/// for more cards while a King-to-Ace run waits.
/// A same-suit hop stays hidden while any ordinary Hint remains or Stock can
/// deal. When Stock cannot deal and Hint would otherwise go dim, a hop that
/// grows a longer suit sequence is shown so the table does not look stalled.
List<HintPlay> hintCycle(GameState state) {
  final news = <HintPlay>[];
  for (final play in legalHintPlays(state)) {
    if (_blockedByLoopStop(state, play)) continue;
    if (_isNew(state, play)) news.add(play);
  }
  final shown = canDealStock(state)
      ? [
          for (final play in news)
            if (isBeneficialHint(state, play)) play,
        ]
      : news;
  if (shown.isNotEmpty || canDealStock(state)) return shown;
  final lastResort = <HintPlay>[];
  for (final play in _lastResortSameSuitHops(state)) {
    if (_blockedByLoopStop(state, play)) continue;
    if (_isNew(state, play)) lastResort.add(play);
  }
  return lastResort;
}

bool hasActiveHint(GameState state) => hintCycle(state).isNotEmpty;

HintPlay? autoMoveHintPlay(GameState state, PileRef from, int cardIndex) {
  HintPlay? emptyPlay;
  for (final play in hintCycle(state)) {
    if (!play.from.sameAs(from) || play.cardIndex != cardIndex) continue;
    if (state.tableau[play.onto.index].isEmpty) {
      emptyPlay ??= play;
      continue;
    }
    return play;
  }
  return emptyPlay;
}

class HintCursor {
  HintCursor(this.plays);
  final List<HintPlay> plays;
  int index = 0;

  bool get isEmpty => plays.isEmpty;

  HintPlay? get current => plays.isEmpty ? null : plays[index];

  void advance() {
    if (plays.isEmpty) return;
    index = (index + 1) % plays.length;
  }
}
