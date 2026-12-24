/// PROTOTYPE — deal a Klondike Game. No Flutter.
library;

import '../shared/shuffle.dart';
import 'rules.dart';

export '../shared/shuffle.dart';

/// Standard Klondike deal: Tableau piles 1–7, tops face-up; rest face-down Stock.
GameState dealGame({
  int? seed,
  DrawType drawType = DrawType.drawOne,
  bool suitOrderedFoundations = false,
}) {
  final used = seed ?? DateTime.now().millisecondsSinceEpoch;
  final deck = shuffle(buildDeck(), used);
  var i = 0;
  final tableau = <List<PlayingCard>>[];
  for (var col = 0; col < 7; col++) {
    final pile = <PlayingCard>[];
    for (var n = 0; n <= col; n++) {
      pile.add(deck[i++].copyWith(faceUp: n == col));
    }
    tableau.add(pile);
  }
  final stock = [for (final c in deck.skip(i)) c.copyWith(faceUp: false)];
  final dealt = GameState(
    stock: stock,
    waste: const [],
    foundations: const [[], [], [], []],
    tableau: tableau,
    drawType: drawType,
    seed: used,
    suitOrderedFoundations: suitOrderedFoundations,
  );
  return dealt.copyWith(seenFaceUp: {faceUpTableKey(dealt)});
}

String debugGameLine(GameState state, {int undos = 0}) {
  final seed = state.seed;
  final type = state.drawType == DrawType.drawThree ? 'Draw-three' : 'Draw-one';
  final seedPart = seed == null ? 'Seed unknown' : 'Seed $seed';
  return '$seedPart · $type · Undo $undos';
}
