import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/deal.dart';
import 'package:solitaire_collection/spider/hint.dart';
import 'package:solitaire_collection/spider/history.dart';
import 'package:solitaire_collection/spider/loss.dart';
import 'package:solitaire_collection/spider/reducer.dart';
import 'package:solitaire_collection/spider/rules.dart';

import 'spider_board.dart';

void main() {
  test('Deal lays 54 cards on ten Tableau piles and leaves 50 in Stock', () {
    final game = dealGame(seed: 7);
    expect(game.tableau, hasLength(10));
    expect(game.stock, hasLength(50));
    expect(
      [for (final pile in game.tableau) pile.length],
      [6, 6, 6, 6, 5, 5, 5, 5, 5, 5],
    );
    for (final pile in game.tableau) {
      expect(pile.last.faceUp, isTrue);
      expect(pile.take(pile.length - 1).every((card) => !card.faceUp), isTrue);
    }
    expect(game.stock.every((card) => !card.faceUp), isTrue);
    expect(game.completed, isEmpty);
  });

  test('2-suit decks use Spades and Hearts', () {
    expect(buildSpiderDeck(SuitCount.two).map((card) => card.suit).toSet(), {
      'spades',
      'hearts',
    });
  });

  test('1-suit, 2-suit, and 4-suit decks use 104 unique cards', () {
    for (final suitCount in SuitCount.values) {
      final deck = buildSpiderDeck(suitCount);
      expect(deck, hasLength(104));
      expect(deck.map((card) => card.id).toSet(), hasLength(104));
      expect(
        deck.map((card) => card.suit).toSet(),
        hasLength(suitCountValue(suitCount)),
      );
    }
  });

  test('Tableau builds down regardless of suit', () {
    expect(canStackOnTableau(c('hearts', 6), c('spades', 7)), isTrue);
    expect(canStackOnTableau(c('spades', 6), c('spades', 7)), isTrue);
    expect(canStackOnTableau(c('spades', 5), c('spades', 7)), isFalse);
    expect(canStackOnTableau(c('clubs', 13), null), isTrue);
  });

  test('Only a same-suit descending run can move together', () {
    final same = [c('spades', 8), c('spades', 7), c('spades', 6)];
    final mixed = [c('spades', 8), c('hearts', 7)];
    expect(tableauRunIsLegal(same, 0), isTrue);
    expect(tableauRunIsLegal(mixed, 0), isFalse);
    expect(tableauRunIsLegal(mixed, 1), isTrue);
  });

  test(
    'A grab at the top of a mixed face-up stack plays the same-suit suffix',
    () {
      final pile = [
        c('spades', 4, faceUp: false),
        c('hearts', 13),
        c('spades', 9),
        c('spades', 8),
      ];
      expect(tableauMoveIndex(pile, 1), 2);
      expect(tableauMoveIndex(pile, 0), 2);
      expect(tableauMoveIndex(pile, 2), 2);
      expect(tableauMoveIndex(pile, 3), 3);
    },
  );

  test(
    'Dropping from the top of a mixed stack moves only the legal suffix',
    () {
      final state = board(
        tableau: [
          [
            c('spades', 4, faceUp: false, id: 'down'),
            c('hearts', 13, id: 'kh'),
            c('spades', 9, id: '9s'),
            c('spades', 8, id: '8s'),
          ],
          [c('spades', 10, id: '10s')],
          ...emptyTableau().skip(2),
        ],
      );
      final next = applyDrop(state, PileRef.tableau(1), PileRef.tableau(0), 1);
      expect(next.tableau[0].map((card) => card.id), ['down', 'kh']);
      expect(next.tableau[1].map((card) => card.rank), [10, 9, 8]);
    },
  );

  test('A legal drop moves the run and flips the exposed card', () {
    final state = board(
      tableau: [
        [c('spades', 9, faceUp: false), c('spades', 8)],
        [c('hearts', 9)],
        ...emptyTableau().skip(2),
      ],
    );
    final next = applyDrop(state, PileRef.tableau(1), PileRef.tableau(0), 1);
    expect(next.tableau[0].single.faceUp, isTrue);
    expect(next.tableau[1].map((card) => card.rank), [9, 8]);
  });

  test('Stock deal puts one card on every Tableau pile', () {
    final stock = [
      for (var i = 0; i < 10; i++) c('spades', 1, faceUp: false, id: 's$i'),
    ];
    final state = board(
      stock: stock,
      tableau: [
        for (var i = 0; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(canDealStock(state), isTrue);
    final next = dealStock(state);
    expect(next.stock, isEmpty);
    for (final pile in next.tableau) {
      expect(pile, hasLength(2));
      expect(pile.last.faceUp, isTrue);
    }
  });

  test('Stock deal is illegal while any Tableau pile is empty', () {
    final state = board(
      stock: [
        for (var i = 0; i < 10; i++) c('spades', 2, faceUp: false, id: 's$i'),
      ],
      tableau: [
        [c('spades', 13)],
        [],
        ...emptyTableau().skip(2),
      ],
    );
    expect(canDealStock(state), isFalse);
    expect(dealStock(state).stock, hasLength(10));
  });

  test('A King-to-Ace same-suit run leaves the Tableau as a completed run', () {
    final run = [
      for (var rank = 13; rank >= 2; rank--) c('spades', rank, id: 'r$rank'),
    ];
    final state = board(
      tableau: [
        [c('hearts', 5, faceUp: false), ...run],
        [c('spades', 1)],
        ...emptyTableau().skip(2),
      ],
    );
    final next = applyDrop(state, PileRef.tableau(0), PileRef.tableau(1), 0);
    expect(next.completed, hasLength(1));
    expect(next.completed.single.first.rank, 13);
    expect(next.completed.single.last.rank, 1);
    expect(next.tableau[0].single.faceUp, isTrue);
    expect(next.tableau[0].single.suit, 'hearts');
    expect(next.tableau[1], isEmpty);
  });

  test('Eight completed runs win the Game', () {
    final completed = [
      for (var i = 0; i < 7; i++)
        [
          for (var rank = 13; rank >= 1; rank--)
            c('spades', rank, id: 'c$i-$rank'),
        ],
    ];
    final run = [
      for (var rank = 13; rank >= 2; rank--) c('spades', rank, id: 'w$rank'),
    ];
    final state = board(
      completed: completed,
      tableau: [
        run,
        [c('spades', 1, id: 'ace')],
        ...emptyTableau().skip(2),
      ],
    );
    final next = applyDrop(state, PileRef.tableau(0), PileRef.tableau(1), 0);
    expect(next.completed, hasLength(8));
    expect(next.won, isTrue);
  });

  test('Undo restores the board before the last successful move', () {
    final meta = GameMeta(
      present: board(
        tableau: [
          [c('spades', 8)],
          [c('hearts', 9)],
          ...emptyTableau().skip(2),
        ],
      ),
      past: const [],
    );
    final moved = reduceMeta(
      meta,
      GameMetaAction(
        DropAction(PileRef.tableau(1), from: PileRef.tableau(0), cardIndex: 0),
      ),
    );
    expect(moved.past, hasLength(1));
    final undone = reduceMeta(moved, const UndoMetaAction());
    expect(undone.present.tableau[0].single.rank, 8);
    expect(undone.present.tableau[1].single.rank, 9);
  });

  test('Loss is no active Hint and no Stock deal', () {
    final stuck = board(
      tableau: [
        for (var i = 0; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(isLoss(stuck), isTrue);

    final canDeal = board(
      stock: [
        for (var i = 0; i < 10; i++) c('spades', 1, faceUp: false, id: 's$i'),
      ],
      tableau: [
        for (var i = 0; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(isLoss(canDeal), isFalse);
  });

  test(
    'Loss when Stock is empty and every remaining play is an idle same-suit rehome',
    () {
      final state = board(
        tableau: [
          [c('spades', 2, id: '2a'), c('spades', 1, id: 'as')],
          [c('spades', 2, id: '2b')],
          [c('spades', 7, id: '7s')],
          for (var i = 3; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      );
      expect(state.won, isFalse);
      expect(state.stock, isEmpty);
      expect(hintCycle(state), isEmpty);
      expect(canDealStock(state), isFalse);
      expect(hasTableauMove(state), isTrue);
      expect(isLoss(state), isTrue);
    },
  );

  test('Idle Ace hop from one Two to another does not block Loss', () {
    final state = board(
      tableau: [
        [c('spades', 2, id: '2a'), c('spades', 1, id: 'as')],
        [c('spades', 2, id: '2b')],
        [c('spades', 7, id: '7s')],
        for (var i = 3; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(hasTableauMove(state), isTrue);
    expect(canDealStock(state), isFalse);
    expect(isLoss(state), isTrue);
  });

  test('A suit-building rehome still blocks Loss', () {
    final state = board(
      tableau: [
        [c('spades', 2, id: '2a'), c('spades', 1, id: 'as')],
        [c('spades', 3, id: '3s'), c('spades', 2, id: '2b')],
        for (var i = 2; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(canDealStock(state), isFalse);
    expect(isLoss(state), isFalse);
  });

  test(
    'Loss when Stock is empty and every remaining play repeats a seen table',
    () {
      final current = board(
        suitCount: SuitCount.two,
        tableau: [
          [c('hearts', 11, id: 'jh1'), c('spades', 10, id: '10s')],
          [c('hearts', 11, id: 'jh2')],
          for (var i = 2; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      );
      final after = applyDrop(
        current,
        const PileRef.tableau(1),
        const PileRef.tableau(0),
        1,
      );
      final state = current.copyWith(
        seenFaceUp: {faceUpTableKey(current), faceUpTableKey(after)},
      );
      expect(hintCycle(state), isEmpty);
      expect(hasTableauMove(state), isTrue);
      expect(canDealStock(state), isFalse);
      expect(isLoss(state), isTrue);
    },
  );

  test('A new mixed-suit Tableau play still blocks Loss', () {
    final state = board(
      suitCount: SuitCount.two,
      tableau: [
        [c('hearts', 11, id: 'jh1'), c('spades', 10, id: '10s')],
        [c('hearts', 11, id: 'jh2')],
        for (var i = 2; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(hintCycle(state), isNotEmpty);
    expect(canDealStock(state), isFalse);
    expect(isLoss(state), isFalse);
  });
}
