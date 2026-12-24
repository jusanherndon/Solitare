import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/klondike/codec.dart';
import 'package:solitaire_collection/klondike/history.dart';
import 'package:solitaire_collection/klondike/reducer.dart';
import 'package:solitaire_collection/klondike/rules.dart';

import 'board.dart';

void main() {
  test('Suit order off lets any Ace start any empty Foundation', () {
    final state = board(waste: [c('hearts', 1)]);
    expect(
      canMoveOnto([c('hearts', 1)], const PileRef.foundation(0), state),
      isTrue,
    );
  });

  test('Suit order locks empty Foundations to ♠ ♥ ♣ ♦', () {
    final state = board(waste: [c('hearts', 1)], suitOrderedFoundations: true);
    expect(
      canMoveOnto([c('spades', 1)], const PileRef.foundation(0), state),
      isTrue,
    );
    expect(
      canMoveOnto([c('hearts', 1)], const PileRef.foundation(0), state),
      isFalse,
    );
    expect(
      canMoveOnto([c('hearts', 1)], const PileRef.foundation(1), state),
      isTrue,
    );
    expect(
      canMoveOnto([c('clubs', 1)], const PileRef.foundation(2), state),
      isTrue,
    );
    expect(
      canMoveOnto([c('diamonds', 1)], const PileRef.foundation(3), state),
      isTrue,
    );
  });

  test('Suit order Auto-move sends a Hearts Ace to the Hearts Foundation', () {
    final next = applyAutoMove(
      board(waste: [c('hearts', 1)], suitOrderedFoundations: true),
      const PileRef.waste(),
      null,
    );
    expect(next.foundations[0], isEmpty);
    expect(next.foundations[1].single.suit, 'hearts');
  });

  test('Turning Suit order on reorders Foundations and Undo history', () {
    final past = board(
      foundations: [
        [c('diamonds', 1)],
        [],
        [],
        [],
      ],
    );
    final present = board(
      foundations: [
        [c('diamonds', 1)],
        [c('spades', 1)],
        [],
        [],
      ],
    );
    final ordered = applySuitOrderedFoundations(
      GameMeta(present: present, past: [past]),
      true,
    );
    expect(ordered.present.suitOrderedFoundations, isTrue);
    expect(ordered.present.foundations[0].single.suit, 'spades');
    expect(ordered.present.foundations[3].single.suit, 'diamonds');
    expect(ordered.past.single.foundations[3].single.suit, 'diamonds');
    expect(ordered.past.single.foundations[0], isEmpty);
  });

  test('Game snapshot keeps Suit order', () {
    final meta = GameMeta(
      present: board(
        foundations: [
          [c('spades', 1)],
          [c('hearts', 1)],
          [c('clubs', 1)],
          [c('diamonds', 1)],
        ],
        suitOrderedFoundations: true,
      ),
      past: const [],
    );
    final decoded = decodeMeta(encodeMeta(meta));
    expect(decoded.present.suitOrderedFoundations, isTrue);
    expect(decoded.present.foundations[2].single.suit, 'clubs');
  });
}
