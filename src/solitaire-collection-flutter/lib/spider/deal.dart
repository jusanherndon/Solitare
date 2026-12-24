/// Deal a Spider Game.
library;

import '../shared/shuffle.dart';
import 'rules.dart';

export '../shared/shuffle.dart';

List<PlayingCard> buildSpiderDeck(SuitCount suitCount) {
  final suitsInPlay = suitCountValue(suitCount);
  final copies = 8 ~/ suitsInPlay;
  final deck = <PlayingCard>[];
  for (var copy = 0; copy < copies; copy++) {
    for (var s = 0; s < suitsInPlay; s++) {
      final suit = suits[s];
      for (var rank = 1; rank <= 13; rank++) {
        deck.add(
          PlayingCard(
            id: '$suit-$rank-$copy',
            suit: suit,
            rank: rank,
            faceUp: false,
          ),
        );
      }
    }
  }
  return deck;
}

/// Classic Spider deal: 10 Tableau piles, 54 cards down, 50 left in Stock.
GameState dealGame({int? seed, SuitCount suitCount = SuitCount.one}) {
  final used = seed ?? DateTime.now().millisecondsSinceEpoch;
  final deck = shuffle(buildSpiderDeck(suitCount), used);
  var i = 0;
  final tableau = <List<PlayingCard>>[];
  for (var col = 0; col < spiderTableauCount; col++) {
    final count = col < 4 ? 6 : 5;
    final pile = <PlayingCard>[];
    for (var n = 0; n < count; n++) {
      pile.add(deck[i++].copyWith(faceUp: n == count - 1));
    }
    tableau.add(pile);
  }
  final stock = [for (final c in deck.skip(i)) c.copyWith(faceUp: false)];
  final dealt = GameState(
    stock: stock,
    tableau: tableau,
    completed: const [],
    suitCount: suitCount,
    seed: used,
  );
  return dealt.copyWith(seenFaceUp: {faceUpTableKey(dealt)});
}

String debugGameLine(GameState state, {int undos = 0}) {
  final seed = state.seed;
  final seedPart = seed == null ? 'Seed unknown' : 'Seed $seed';
  return '$seedPart · ${suitCountLabel(state.suitCount)} · Undo $undos';
}
