import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/codec.dart';
import 'package:solitaire_collection/spider/finish.dart';
import 'package:solitaire_collection/spider/history.dart';
import 'package:solitaire_collection/spider/rules.dart';

import 'spider_board.dart';

List<PlayingCard> _run(String prefix) => [
  for (var r = 13; r >= 1; r--) c('spades', r, id: '$prefix-$r'),
];

List<List<PlayingCard>> _completed(int n) => [
  for (var i = 0; i < n; i++) _run('done$i'),
];

List<PlayingCard> _kingTo(int through, String prefix) => [
  for (var r = 13; r >= through; r--) c('spades', r, id: '$prefix-$r'),
];

GameState _finishable() => board(
  completed: _completed(7),
  tableau: [
    _kingTo(2, 'a'),
    [c('spades', 1, id: 'a-1')],
    for (var i = 2; i < 10; i++) <PlayingCard>[],
  ],
);

void main() {
  test('Finish gate holds when only completing Tableau plays remain', () {
    final state = _finishable();
    expect(canFinish(state), isTrue);
    final won = applyFinish(state);
    expect(won.won, isTrue);
    expect(isWin(won.completed), isTrue);
    expect(won.completed, hasLength(8));
  });

  test(
    'Finish gate holds when every card is face up and a setup play still wins',
    () {
      final state = board(
        completed: _completed(7),
        tableau: [
          _kingTo(3, 'a'),
          [c('spades', 2, id: 'a-2')],
          [c('spades', 1, id: 'a-1')],
          for (var i = 3; i < 10; i++) <PlayingCard>[],
        ],
      );
      expect(canFinish(state), isTrue);
      final won = applyFinish(state);
      expect(won.won, isTrue);
      expect(won.completed, hasLength(8));
    },
  );

  test(
    'Finish gate holds when a face-down card remains and a setup play still wins',
    () {
      final state = board(
        completed: _completed(6),
        tableau: [
          [c('spades', 1, faceUp: false, id: 'b-1'), ..._kingTo(3, 'a')],
          [c('spades', 2, id: 'a-2')],
          [c('spades', 1, id: 'a-1')],
          _kingTo(2, 'b'),
          for (var i = 4; i < 10; i++) <PlayingCard>[],
        ],
      );
      expect(canFinish(state), isTrue);
      final won = applyFinish(state);
      expect(won.won, isTrue);
      expect(won.completed, hasLength(8));
    },
  );

  test(
    'Finish gate is false when every card is face up but the Game cannot finish',
    () {
      final state = board(
        completed: _completed(7),
        tableau: [
          _kingTo(3, 'a'),
          [c('spades', 1, id: 'a-1')],
          [c('spades', 1, id: 'b-1')],
          for (var i = 3; i < 10; i++) <PlayingCard>[],
        ],
      );
      expect(canFinish(state), isFalse);
    },
  );

  test('Finish gate holds when a completing play flips the next Ace', () {
    final state = board(
      completed: _completed(6),
      tableau: [
        [c('spades', 1, faceUp: false, id: 'b-1'), ..._kingTo(2, 'a')],
        [c('spades', 1, id: 'a-1')],
        _kingTo(2, 'b'),
        for (var i = 3; i < 10; i++) <PlayingCard>[],
      ],
    );
    expect(canFinish(state), isTrue);
    final won = applyFinish(state);
    expect(won.won, isTrue);
    expect(won.completed, hasLength(8));
  });

  test(
    'Finish gate stays closed when four runs are done but many cards are still buried',
    () {
      final state = board(
        completed: _completed(4),
        tableau: [
          [
            for (var i = 0; i < 5; i++)
              c('spades', 13, faceUp: false, id: 'buried-$i'),
            c('spades', 8, id: 'up-8'),
          ],
          [c('spades', 7, id: 'up-7')],
          for (var i = 2; i < 10; i++)
            [
              for (var n = 0; n < 2; n++)
                c('spades', 6, faceUp: false, id: 'p$i-$n'),
              c('spades', 5, id: 'up-$i'),
            ],
        ],
      );
      expect(canFinish(state), isFalse);
    },
  );

  test(
    'Finish gate stays closed when Stock is empty but the table is not close',
    () {
      final state = board(
        tableau: [
          [
            for (var i = 0; i < 5; i++)
              c('spades', 13, faceUp: false, id: 'buried-$i'),
            c('spades', 8, id: 'up-8'),
          ],
          [c('spades', 7, id: 'up-7')],
          for (var i = 2; i < 10; i++)
            [
              for (var n = 0; n < 2; n++)
                c('spades', 6, faceUp: false, id: 'p$i-$n'),
              c('spades', 5, id: 'up-$i'),
            ],
        ],
      );
      expect(canFinish(state), isFalse);
    },
  );

  test('Finish gate is false while Stock still has cards', () {
    final state = board(
      stock: [c('spades', 5, faceUp: false, id: 'stock-5')],
      completed: _completed(7),
      tableau: [
        _kingTo(2, 'a'),
        [c('spades', 1, id: 'a-1')],
        for (var i = 2; i < 10; i++) <PlayingCard>[],
      ],
    );
    expect(canFinish(state), isFalse);
  });

  test('Continue hides Finish for the rest of the Game, including Undo', () {
    var meta = GameMeta(present: _finishable(), past: const []);
    expect(canFinish(meta.present) && !meta.finishContinued, isTrue);
    meta = reduceMeta(meta, const ContinueFinishMetaAction());
    expect(meta.finishContinued, isTrue);
    meta = reduceMeta(meta, const UndoMetaAction());
    expect(meta.finishContinued, isTrue);
  });

  test('Finish cannot be undone', () {
    var meta = GameMeta(present: _finishable(), past: [_finishable()]);
    meta = reduceMeta(meta, const FinishMetaAction());
    expect(meta.present.won, isTrue);
    expect(meta.past, isNotEmpty);
    final won = meta.present;
    meta = reduceMeta(meta, const UndoMetaAction());
    expect(meta.present.won, isTrue);
    expect(boardKey(meta.present), boardKey(won));
  });

  test('each Finish step can make a setup play when every card is face up', () {
    final state = board(
      completed: _completed(7),
      tableau: [
        _kingTo(3, 'a'),
        [c('spades', 2, id: 'a-2')],
        [c('spades', 1, id: 'a-1')],
        for (var i = 3; i < 10; i++) <PlayingCard>[],
      ],
    );
    expect(nextFinishPlay(state), isNotNull);
    var meta = GameMeta(present: state, past: const []);
    meta = reduceMeta(meta, const FinishStepMetaAction());
    expect(meta.present.won, isFalse);
    expect(meta.past, hasLength(1));
    expect(applyFinish(state).won, isTrue);
  });

  test('each Finish step completes one King-to-Ace run', () {
    final state = _finishable();
    expect(nextFinishPlay(state)!.from, const PileRef.tableau(1));
    expect(nextFinishPlay(state)!.onto, const PileRef.tableau(0));
    var meta = GameMeta(present: state, past: const []);
    meta = reduceMeta(meta, const FinishStepMetaAction());
    expect(meta.present.won, isTrue);
    expect(meta.present.completed, hasLength(8));
    expect(meta.present.tableau[0], isEmpty);
    expect(meta.present.tableau[1], isEmpty);
    expect(meta.past, hasLength(1));
    expect(boardKey(meta.past.first), boardKey(state));
  });

  test('Resume restores the Continue opted-out flag', () {
    final restored = decodeMeta(
      encodeMeta(
        GameMeta(
          present: board(
            tableau: [
              [c('spades', 1, id: 'a-1')],
              for (var i = 1; i < 10; i++) <PlayingCard>[],
            ],
          ),
          past: const [],
          finishContinued: true,
        ),
      ),
    );
    expect(restored.finishContinued, isTrue);
  });
}
