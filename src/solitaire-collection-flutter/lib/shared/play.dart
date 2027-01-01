/// Shared play identity: Selection, Hint plays, loop-stops. No Variant rules.
library;

import 'cards.dart';
import 'pile_ref.dart';

class Selection {
  const Selection({required this.from, required this.cardIndex});
  final PileRef from;
  final int cardIndex;
}

/// Do not Hint the reverse of this play while the card still sits at [onto].
class HintLoopStop {
  const HintLoopStop({
    required this.cardId,
    required this.from,
    required this.onto,
  });

  final String cardId;
  final PileRef from;
  final PileRef onto;

  @override
  bool operator ==(Object other) =>
      other is HintLoopStop &&
      cardId == other.cardId &&
      from == other.from &&
      onto == other.onto;

  @override
  int get hashCode => Object.hash(cardId, from, onto);
}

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

PlayingCard? hintPlayCard(
  HintPlay play,
  List<PlayingCard> Function(PileRef pile) cardsOn,
) {
  final pile = cardsOn(play.from);
  if (play.cardIndex < 0 || play.cardIndex >= pile.length) return null;
  return pile[play.cardIndex];
}

/// Reverse of a play while that card still sits where the play put it.
bool blockedByReverseLoopStop(
  HintPlay play,
  PlayingCard? moving,
  List<HintLoopStop> stops,
) {
  if (moving == null) return false;
  for (final stop in stops) {
    if (stop.cardId != moving.id) continue;
    if (play.from.sameAs(stop.onto) && play.onto.sameAs(stop.from)) {
      return true;
    }
  }
  return false;
}

List<HintLoopStop> nextHintLoopStops({
  required List<HintLoopStop> previous,
  required Map<String, PileRef> beforeHomes,
  required Map<String, PileRef> afterHomes,
}) {
  final next = <String, HintLoopStop>{};
  for (final stop in previous) {
    final home = afterHomes[stop.cardId];
    if (home == null || !home.sameAs(stop.onto)) continue;
    next[stop.cardId] = stop;
  }
  for (final id in afterHomes.keys) {
    final from = beforeHomes[id];
    final onto = afterHomes[id];
    if (from == null || onto == null) continue;
    if (from.sameAs(onto)) continue;
    next[id] = HintLoopStop(cardId: id, from: from, onto: onto);
  }
  return next.values.toList();
}
