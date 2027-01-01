import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/reducer.dart';
import 'package:solitaire_collection/spider/rules.dart';

import 'spider_board.dart';

GameState auto(GameState state, PileRef from, [int? cardIndex]) =>
    applyAutoMove(state, from, cardIndex);

void main() {
  test('Auto-move prefers a Tableau card pile over an empty pile', () {
    final next = auto(
      board(
        suitCount: SuitCount.two,
        tableau: [
          [c('hearts', 9, id: '9h'), c('spades', 7, id: '7s')],
          [c('hearts', 8, id: '8h')],
          [],
          for (var i = 3; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      ),
      PileRef.tableau(0),
    );
    expect(next.tableau[0].map((card) => card.rank), [9]);
    expect(next.tableau[1].map((card) => card.rank), [8, 7]);
    expect(next.tableau[2], isEmpty);
  });

  test('Auto-move from the top of a mixed stack plays the legal suffix', () {
    final next = auto(
      board(
        tableau: [
          [c('hearts', 9, id: '9h'), c('spades', 7, id: '7s')],
          [c('hearts', 8, id: '8h')],
          [],
          for (var i = 3; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      ),
      PileRef.tableau(0),
      0,
    );
    expect(next.tableau[0].map((card) => card.rank), [9]);
    expect(next.tableau[1].map((card) => card.rank), [8, 7]);
    expect(next.tableau[2], isEmpty);
  });

  test('Auto-move still uses an empty pile when no card pile fits', () {
    final next = auto(
      board(
        tableau: [
          [c('spades', 8, id: '8s'), c('spades', 7, id: '7s')],
          [],
          for (var i = 2; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      ),
      PileRef.tableau(0),
    );
    expect(next.tableau[0].map((card) => card.rank), [8]);
    expect(next.tableau[1].map((card) => card.rank), [7]);
  });
}
