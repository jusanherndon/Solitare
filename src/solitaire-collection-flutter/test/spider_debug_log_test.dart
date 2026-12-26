import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/debug_log.dart';
import 'package:solitaire_collection/spider/history.dart';
import 'package:solitaire_collection/spider/reducer.dart';
import 'package:solitaire_collection/spider/rules.dart';

import 'spider_board.dart';

GameMeta _played(GameState before, GameState after) =>
    GameMeta(present: after, past: [before]);

void main() {
  test('a fresh deal has no moves yet', () {
    final meta = initMeta(seed: 8);
    expect(debugMoveLog(meta), 'Seed 8 · 1-suit · Undo 0\n(no moves yet)');
  });

  test('records a Stock Deal', () {
    var meta = initMeta(seed: 8);
    meta = reduceMeta(meta, const GameMetaAction(DealAction()));
    expect(debugMoveLog(meta), contains('1. Deal'));
  });

  test('tags a Hint play', () {
    final before = board(
      tableau: [
        [c('spades', 8)],
        [c('spades', 7)],
        [],
        [],
        [],
        [],
        [],
        [],
        [],
        [],
      ],
    );
    final after = applyDrop(
      before,
      const PileRef.tableau(0),
      const PileRef.tableau(1),
      0,
    );
    expect(
      debugMoveLog(_played(before, after)),
      contains('1. 7♠ Tableau 2 → Tableau 1 (Hint)'),
    );
  });

  test('Undo drops the last recorded move', () {
    var meta = initMeta(seed: 8);
    meta = reduceMeta(meta, const GameMetaAction(DealAction()));
    expect(debugMoveLog(meta), contains('1. Deal'));
    meta = reduceMeta(meta, const UndoMetaAction());
    expect(debugMoveLog(meta), 'Seed 8 · 1-suit · Undo 0\n(no moves yet)');
  });

  test('debugLastMove is the current last line, or null', () {
    expect(debugLastMove(initMeta(seed: 8)), isNull);
    var meta = initMeta(seed: 8);
    meta = reduceMeta(meta, const GameMetaAction(DealAction()));
    expect(debugLastMove(meta), '1. Deal');
  });
}
