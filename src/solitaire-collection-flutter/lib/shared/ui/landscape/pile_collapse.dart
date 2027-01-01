/// Collapse buried Spider cards so a long pile keeps its playable tail readable.
library;

import 'dart:math' as math;

import '../../cards.dart';

const packedFan = 4.0;

/// Face-up same-suit descending cards that can be picked up from this pile.
int playableCount(List<PlayingCard> cards) {
  if (cards.isEmpty || !cards.last.faceUp) return 0;
  var n = 1;
  for (var i = cards.length - 2; i >= 0; i--) {
    final parent = cards[i];
    final child = cards[i + 1];
    if (!parent.faceUp) break;
    if (parent.suit != child.suit) break;
    if (child.rank != parent.rank - 1) break;
    n++;
  }
  return n;
}

List<double> fanCardTops(
  List<PlayingCard> cards, {
  required double upFan,
  required double downFan,
}) {
  if (cards.isEmpty) return const [];
  final tops = <double>[0];
  for (var i = 0; i < cards.length - 1; i++) {
    tops.add(tops.last + (cards[i].faceUp ? upFan : downFan));
  }
  return tops;
}

double stackHeight(List<double> tops, double cardH) {
  if (tops.isEmpty) return cardH;
  return tops.last + cardH;
}

List<double> collapsedCardTops({
  required List<PlayingCard> cards,
  required double cardH,
  required double upFan,
  required double downFan,
  required double availH,
  double packed = packedFan,
  double? tailFan,
}) {
  if (cards.isEmpty) return const [];

  final open = fanCardTops(cards, upFan: upFan, downFan: downFan);
  if (stackHeight(open, cardH) <= availH) return open;

  final packedDown = fanCardTops(cards, upFan: upFan, downFan: packed);
  if (stackHeight(packedDown, cardH) <= availH) return packedDown;

  final readable = tailFan ?? upFan;
  final playable = math.max(1, playableCount(cards));
  final playableStart = cards.length - playable;
  final wholePlayable = playable == cards.length;

  List<double> layoutFrom(int visibleFrom) {
    final tops = <double>[0];
    for (var i = 0; i < cards.length - 1; i++) {
      tops.add(tops.last + (i < visibleFrom ? packed : readable));
    }
    return tops;
  }

  bool fits(List<double> tops) => stackHeight(tops, cardH) <= availH;

  final hasFaceDown = cards.any((card) => !card.faceUp);
  if (!wholePlayable && !hasFaceDown) {
    return layoutFrom(playableStart);
  }

  if (hasFaceDown) {
    final kept = layoutFrom(playableStart);
    if (fits(kept)) return kept;
    for (var start = playableStart + 1; start < cards.length; start++) {
      final tops = layoutFrom(start);
      if (fits(tops)) return tops;
    }
    return layoutFrom(cards.length - 1);
  }

  for (var start = 0; start < cards.length; start++) {
    final tops = layoutFrom(start);
    if (fits(tops)) return tops;
  }
  return layoutFrom(cards.length - 1);
}
