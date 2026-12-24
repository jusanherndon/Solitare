import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/hint.dart';
import 'package:solitaire_collection/spider/hint_bot.dart';
import 'package:solitaire_collection/spider/rules.dart';

import 'spider_board.dart';

List<PlayingCard> _run(String suit, String prefix) => [
  for (var rank = 13; rank >= 1; rank--) c(suit, rank, id: '$prefix-$rank'),
];

void main() {
  test('Spider bot wins when one Ace finishes the last run', () {
    final state = board(
      completed: [for (var i = 0; i < 7; i++) _run('spades', 'c$i')],
      tableau: [
        [
          for (var rank = 13; rank >= 2; rank--)
            c('spades', rank, id: 'w$rank'),
        ],
        [c('spades', 1, id: 'ace')],
        ...emptyTableau().skip(2),
      ],
    );
    expect(followHintsOn(state), HintBotResult.win);
  });

  test('Spider bot deals Stock to finish a waiting King-to-Ace run', () {
    final state = board(
      stock: [
        for (var i = 0; i < 9; i++) c('spades', 5, faceUp: false, id: 's$i'),
        c('spades', 1, faceUp: false, id: 'ace'),
      ],
      completed: [for (var i = 0; i < 7; i++) _run('spades', 'c$i')],
      tableau: [
        [
          for (var rank = 13; rank >= 2; rank--)
            c('spades', rank, id: 'w$rank'),
        ],
        [c('spades', 8, id: '8s')],
        [c('hearts', 10, id: '10h')],
        [c('spades', 5, id: '5s')],
        [c('hearts', 6, id: '6h')],
        [c('spades', 2, id: '2s')],
        [c('hearts', 4, id: '4h')],
        [c('hearts', 1, id: 'ah')],
        [c('spades', 13, id: 'k2s')],
        [c('hearts', 13, id: 'kh')],
      ],
      suitCount: SuitCount.two,
    );
    expect(hintCycle(state), isEmpty);
    expect(followHintsOn(state, maxNodes: 400), HintBotResult.win);
  });

  test('Spider bot skips a stuck board with no Stock deal', () {
    final state = board(
      tableau: [
        for (var i = 0; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(followHintsOn(state), HintBotResult.skip);
  });
}
