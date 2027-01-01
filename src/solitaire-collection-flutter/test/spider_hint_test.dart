import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/codec.dart';
import 'package:solitaire_collection/spider/deal.dart';
import 'package:solitaire_collection/spider/hint.dart';
import 'package:solitaire_collection/spider/history.dart';
import 'package:solitaire_collection/spider/reducer.dart';
import 'package:solitaire_collection/spider/rules.dart';

import 'spider_board.dart';

void main() {
  test(
    'Hint does not reverse the last Spider play while that card still sits',
    () {
      var meta = GameMeta(
        present: board(
          tableau: [
            [c('spades', 9, id: '9s')],
            [c('spades', 8, id: '8s')],
            [c('spades', 7, id: '7s')],
            [c('spades', 6, id: '6s')],
            ...emptyTableau().skip(4),
          ],
        ),
        past: const [],
      );
      meta = reduceMeta(
        meta,
        GameMetaAction(
          DropAction(
            PileRef.tableau(0),
            from: PileRef.tableau(1),
            cardIndex: 0,
          ),
        ),
      );
      expect(meta.present.tableau[0].map((card) => card.rank), [9, 8]);
      final reverse = HintPlay(
        from: PileRef.tableau(0),
        cardIndex: 1,
        onto: PileRef.tableau(1),
      );
      expect(hintCycle(meta.present), isNot(contains(reverse)));
      expect(
        hintCycle(
          meta.present,
        ).any((play) => play.from.sameAs(PileRef.tableau(2))),
        isTrue,
      );
    },
  );

  test('Hint does not reverse a Queen onto King of Spades', () {
    var meta = GameMeta(
      present: board(
        tableau: [
          [c('spades', 13, id: 'ks')],
          [c('spades', 12, id: 'qs')],
          [c('spades', 7, id: '7s')],
          ...emptyTableau().skip(3),
        ],
      ),
      past: const [],
    );
    meta = reduceMeta(
      meta,
      GameMetaAction(
        DropAction(PileRef.tableau(0), from: PileRef.tableau(1), cardIndex: 0),
      ),
    );
    expect(meta.present.tableau[0].map((card) => card.rank), [13, 12]);
    expect(
      hintCycle(meta.present),
      isNot(
        contains(
          HintPlay(
            from: PileRef.tableau(0),
            cardIndex: 1,
            onto: PileRef.tableau(1),
          ),
        ),
      ),
    );
  });

  test(
    'Hint stops when the only remaining play would reverse the last run',
    () {
      var meta = GameMeta(
        present: board(
          tableau: [
            [c('spades', 9, id: '9s')],
            [c('spades', 8, id: '8s')],
            for (var i = 2; i < 10; i++) [c('spades', 13, id: 'ks$i')],
          ],
        ),
        past: const [],
      );
      meta = reduceMeta(
        meta,
        GameMetaAction(
          DropAction(
            PileRef.tableau(0),
            from: PileRef.tableau(1),
            cardIndex: 0,
          ),
        ),
      );
      expect(meta.present.tableau[0].map((card) => card.rank), [9, 8]);
      expect(hintCycle(meta.present), isEmpty);
    },
  );

  test('Following the first Hint does not loop a dealt Spider Game', () {
    for (final suitCount in SuitCount.values) {
      for (var seed = 1; seed <= 8; seed++) {
        var meta = GameMeta(
          present: dealGame(seed: seed, suitCount: suitCount),
          past: const [],
        );
        final seen = <String, int>{};
        for (var i = 0; i < 40; i++) {
          final hints = hintCycle(meta.present);
          if (hints.isEmpty) {
            if (!canDealStock(meta.present)) break;
            meta = reduceMeta(meta, const GameMetaAction(DealAction()));
            continue;
          }
          final key = boardKey(meta.present);
          seen[key] = (seen[key] ?? 0) + 1;
          expect(
            seen[key],
            lessThan(3),
            reason: 'Hint looped ${suitCount.name}-suit seed $seed at move $i',
          );
          final play = hints.first;
          meta = reduceMeta(
            meta,
            GameMetaAction(
              DropAction(play.onto, from: play.from, cardIndex: play.cardIndex),
            ),
          );
        }
      }
    }
  });

  test('Hint does not hop an Ace from one Two of Spades to another', () {
    final state = board(
      tableau: [
        [c('spades', 2, id: '2a'), c('spades', 1, id: 'as')],
        [c('spades', 2, id: '2b')],
        [c('spades', 7, id: '7s')],
        ...emptyTableau().skip(3),
      ],
    );
    expect(
      hintCycle(state).any(
        (play) =>
            play.from.sameAs(PileRef.tableau(0)) &&
            play.onto.sameAs(PileRef.tableau(1)) &&
            play.cardIndex == 1,
      ),
      isFalse,
    );
  });

  test(
    'Hint shows a same-suit hop only when it keeps the table from stalling',
    () {
      final stalled = board(
        tableau: [
          [c('spades', 2, id: '2a'), c('spades', 1, id: 'as')],
          [c('spades', 3, id: '3s'), c('spades', 2, id: '2b')],
          for (var i = 2; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      );
      expect(
        hintCycle(stalled).any(
          (play) =>
              play.from.sameAs(PileRef.tableau(0)) &&
              play.onto.sameAs(PileRef.tableau(1)) &&
              play.cardIndex == 1,
        ),
        isTrue,
      );
      expect(hasActiveHint(stalled), isTrue);

      final ordinary = board(
        tableau: [
          [c('spades', 2, id: '2a'), c('spades', 1, id: 'as')],
          [c('spades', 3, id: '3s'), c('spades', 2, id: '2b')],
          [c('spades', 6, faceUp: false, id: '6s'), c('spades', 4, id: '4s')],
          [c('spades', 5, id: '5s')],
          for (var i = 4; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      );
      expect(
        hintCycle(ordinary).any(
          (play) =>
              play.from.sameAs(PileRef.tableau(0)) &&
              play.onto.sameAs(PileRef.tableau(1)),
        ),
        isFalse,
      );
      expect(
        hintCycle(ordinary).any(
          (play) =>
              play.from.sameAs(PileRef.tableau(2)) &&
              play.onto.sameAs(PileRef.tableau(3)),
        ),
        isTrue,
      );

      final canDeal = board(
        stock: [
          for (var i = 0; i < 10; i++)
            c('spades', 9, faceUp: false, id: 'stock$i'),
        ],
        tableau: [
          [c('spades', 2, id: '2a'), c('spades', 1, id: 'as')],
          [c('spades', 3, id: '3s'), c('spades', 2, id: '2b')],
          for (var i = 2; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      );
      expect(hintCycle(canDeal), isEmpty);
    },
  );

  test('Hint still builds an Ace onto a same-suit Two', () {
    final state = board(
      suitCount: SuitCount.two,
      tableau: [
        [c('hearts', 2, id: '2h'), c('spades', 1, id: 'as')],
        [c('spades', 2, id: '2s')],
        ...emptyTableau().skip(2),
      ],
    );
    expect(
      hintCycle(state).any(
        (play) =>
            play.from.sameAs(PileRef.tableau(0)) &&
            play.onto.sameAs(PileRef.tableau(1)) &&
            play.cardIndex == 1,
      ),
      isTrue,
    );
  });

  test('Hint still moves a same-suit run off a face-down card', () {
    final state = board(
      tableau: [
        [
          c('spades', 5, faceUp: false, id: '5s'),
          c('spades', 3, id: '3a'),
          c('spades', 2, id: '2a'),
          c('spades', 1, id: 'as'),
        ],
        [c('spades', 4, id: '4s')],
        ...emptyTableau().skip(2),
      ],
    );
    expect(
      hintCycle(state).any(
        (play) =>
            play.from.sameAs(PileRef.tableau(0)) &&
            play.onto.sameAs(PileRef.tableau(1)) &&
            play.cardIndex == 1,
      ),
      isTrue,
    );
  });

  test('Hint stops so Stock can deal while a King-to-Ace run waits', () {
    final state = board(
      suitCount: SuitCount.two,
      stock: [
        for (var i = 0; i < 10; i++) c('spades', 1, faceUp: false, id: 's$i'),
      ],
      tableau: [
        [
          c('spades', 13, id: 'ks'),
          c('spades', 12, id: 'qs'),
          c('spades', 11, id: 'js'),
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
    );
    expect(canDealStock(state), isTrue);
    expect(
      legalHintPlays(state).any(
        (play) =>
            play.from.sameAs(PileRef.tableau(2)) &&
            play.onto.sameAs(PileRef.tableau(0)),
      ),
      isTrue,
    );
    expect(hintCycle(state), isEmpty);
  });

  test('Hint finishes a King-to-Ace run before other plays', () {
    final state = board(
      tableau: [
        [
          for (var rank = 13; rank >= 2; rank--)
            c('spades', rank, id: 'r$rank'),
        ],
        [c('spades', 2, id: '2s'), c('spades', 1, id: 'as')],
        [c('hearts', 5, id: '5h'), c('spades', 13, id: 'ks')],
        [],
        for (var i = 4; i < 10; i++) [c('hearts', 9, id: '9h$i')],
      ],
    );
    final finish = HintPlay(
      from: PileRef.tableau(1),
      cardIndex: 1,
      onto: PileRef.tableau(0),
    );
    final cycle = hintCycle(state);
    expect(cycle, isNotEmpty);
    expect(cycle.first, finish);
    expect(cycle.length, greaterThan(1));
  });

  test(
    'Hint moves mismatched cards from a stack to an empty pile before a single card',
    () {
      final state = board(
        suitCount: SuitCount.four,
        tableau: [
          [c('clubs', 9, id: '9c'), c('hearts', 8, id: '8h')],
          [
            c('spades', 10, id: '10s'),
            c('diamonds', 9, id: '9d'),
            c('diamonds', 8, id: '8d'),
            c('diamonds', 7, id: '7d'),
          ],
          [],
          for (var i = 3; i < 10; i++) [c('spades', 13, id: 'k$i')],
        ],
      );
      final cycle = hintCycle(state);
      expect(cycle, isNotEmpty);
      expect(
        cycle.first,
        HintPlay(
          from: PileRef.tableau(1),
          cardIndex: 1,
          onto: PileRef.tableau(2),
        ),
      );
    },
  );

  test('Hint moves a King to an empty pile before other cards', () {
    final state = board(
      tableau: [
        [c('hearts', 8, id: '8h'), c('spades', 7, id: '7s')],
        [c('hearts', 5, id: '5h'), c('spades', 13, id: 'ks')],
        [],
        for (var i = 3; i < 10; i++) [c('spades', 2, id: '2s$i')],
      ],
    );
    final cycle = hintCycle(state);
    expect(cycle, isNotEmpty);
    expect(
      cycle.first,
      HintPlay(
        from: PileRef.tableau(1),
        cardIndex: 1,
        onto: PileRef.tableau(2),
      ),
    );
    expect(
      cycle.any(
        (play) =>
            play.from.sameAs(PileRef.tableau(0)) &&
            play.cardIndex == 1 &&
            play.onto.sameAs(PileRef.tableau(2)),
      ),
      isTrue,
    );
  });

  test('Hint still shows a same-suit build while Stock can deal', () {
    final state = board(
      stock: [
        for (var i = 0; i < 10; i++) c('spades', 1, faceUp: false, id: 's$i'),
      ],
      tableau: [
        [c('spades', 6, id: '6s')],
        [c('spades', 5, id: '5s')],
        for (var i = 2; i < 10; i++) [c('spades', 13, id: 'k$i')],
      ],
    );
    expect(canDealStock(state), isTrue);
    expect(
      hintCycle(state).any(
        (play) =>
            play.from.sameAs(PileRef.tableau(1)) &&
            play.onto.sameAs(PileRef.tableau(0)),
      ),
      isTrue,
    );
  });

  test('Hint loop-stop metadata survives a Spider snapshot', () {
    var meta = GameMeta(
      present: board(
        tableau: [
          [c('spades', 9, id: '9s')],
          [c('spades', 8, id: '8s')],
          ...emptyTableau().skip(2),
        ],
      ),
      past: const [],
    );
    meta = reduceMeta(
      meta,
      GameMetaAction(
        DropAction(PileRef.tableau(0), from: PileRef.tableau(1), cardIndex: 0),
      ),
    );
    final restored = decodeMeta(encodeMeta(meta));
    expect(restored.present.seenFaceUp, meta.present.seenFaceUp);
    expect(restored.present.hintLoopStops, meta.present.hintLoopStops);
    expect(restored.present.hintLoopStops, isNotEmpty);
  });
}
