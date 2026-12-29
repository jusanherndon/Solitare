import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/shared/cards.dart';
import 'package:solitaire_collection/shared/ui/landscape/pile_collapse.dart';

PlayingCard c(String suit, int rank, {bool faceUp = true}) => PlayingCard(
  id: '$suit-$rank-$faceUp',
  suit: suit,
  rank: rank,
  faceUp: faceUp,
);

void main() {
  test('a pile that fits keeps the open fan', () {
    final cards = [c('spades', 3), c('spades', 2), c('spades', 1)];
    final tops = collapsedCardTops(
      cards: cards,
      cardH: 60,
      upFan: 30,
      downFan: 30,
      availH: 200,
    );
    expect(tops, [0, 30, 60]);
  });

  test('a mixed pile keeps every playable card in the readable tail', () {
    final cards = [
      for (var i = 0; i < 12; i++) c('spades', 13, faceUp: false),
      c('hearts', 13),
      c('spades', 9),
      c('spades', 8),
      c('spades', 7),
    ];
    expect(playableCount(cards), 3);

    final tops = collapsedCardTops(
      cards: cards,
      cardH: 60,
      upFan: 30,
      downFan: 30,
      availH: 180,
    );
    final playableStart = cards.length - 3;
    expect(tops[playableStart + 1] - tops[playableStart], 30);
    expect(tops[playableStart + 2] - tops[playableStart + 1], 30);
    expect(tops[1] - tops[0], packedFan);
    expect(tops[playableStart] - tops[playableStart - 1], packedFan);
  });

  test('a pile with face-down cards keeps its tail from spilling out', () {
    final cards = [
      for (var i = 0; i < 8; i++) c('spades', 13, faceUp: false),
      for (var rank = 9; rank >= 1; rank--) c('spades', rank),
    ];
    expect(playableCount(cards), 9);

    final tops = collapsedCardTops(
      cards: cards,
      cardH: 60,
      upFan: 30,
      downFan: 30,
      availH: 180,
    );
    expect(stackHeight(tops, 60), lessThanOrEqualTo(180));
    expect(tops.last - tops[tops.length - 2], 30);
  });

  test('a fully playable pile shows as many readable cards as fit', () {
    final cards = [for (var rank = 13; rank >= 1; rank--) c('spades', rank)];
    expect(playableCount(cards), 13);

    final tops = collapsedCardTops(
      cards: cards,
      cardH: 60,
      upFan: 30,
      downFan: 30,
      availH: 180,
    );
    expect(tops.last - tops[tops.length - 2], 30);
    expect(tops[1] - tops[0], packedFan);
    expect(stackHeight(tops, 60), lessThanOrEqualTo(180));

    var readable = 1;
    for (var i = tops.length - 2; i >= 0; i--) {
      if (tops[i + 1] - tops[i] < 30) break;
      readable++;
    }
    expect(readable, greaterThan(1));
    expect(readable, lessThan(13));
  });
}
