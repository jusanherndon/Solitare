import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/klondike/history.dart';
import 'package:solitaire_collection/klondike/reducer.dart';
import 'package:solitaire_collection/klondike/rules.dart';
import 'package:solitaire_collection/klondike/table.dart';

import 'board.dart';

Future<List<MetaAction>> _pumpTable(
  WidgetTester tester,
  GameState state,
) async {
  final actions = <MetaAction>[];
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);

  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(size: Size(390, 844)),
      child: Directionality(
        textDirection: TextDirection.ltr,
        child: KlondikeTable(
          meta: GameMeta(present: state, past: const []),
          onAction: actions.add,
          onStart: () {},
          onRequestNewGame: () {},
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return actions;
}

Offset _centerOf(WidgetTester tester, String rank, String glyph) {
  final rankFinder = find.text(rank);
  expect(rankFinder, findsWidgets);
  for (final element in rankFinder.evaluate()) {
    final card = find.ancestor(
      of: find.byWidget(element.widget),
      matching: find.byType(Stack),
    );
    if (card.evaluate().isEmpty) continue;
    final stack = card.first;
    final glyphs = find.descendant(of: stack, matching: find.text(glyph));
    if (glyphs.evaluate().isEmpty) continue;
    return tester.getCenter(stack);
  }
  fail('no card $rank$glyph');
}

void main() {
  final tableauDrop = board(
    tableau: [
      [c('hearts', 6)],
      [c('clubs', 7)],
      [c('spades', 13)],
      [],
      [],
      [],
      [],
    ],
  );

  testWidgets('drag onto the destination card succeeds', (tester) async {
    final actions = await _pumpTable(tester, tableauDrop);
    final from = _centerOf(tester, '6', '♥');
    final to = _centerOf(tester, '7', '♣');
    await tester.timedDragFrom(
      from,
      to - from,
      const Duration(milliseconds: 300),
    );
    await tester.pump();
    expect(actions.whereType<GameMetaAction>(), isNotEmpty);
    final drop = actions.whereType<GameMetaAction>().last.action;
    expect(drop, isA<DropAction>());
    expect((drop as DropAction).onto, const PileRef.tableau(1));
  });

  testWidgets('drag onto the felt below a short Tableau pile still drops', (
    tester,
  ) async {
    final actions = await _pumpTable(tester, tableauDrop);
    final from = _centerOf(tester, '6', '♥');
    final dest = _centerOf(tester, '7', '♣');
    final below = dest + const Offset(0, 80);
    await tester.timedDragFrom(
      from,
      below - from,
      const Duration(milliseconds: 300),
    );
    await tester.pump();
    final drops = actions
        .whereType<GameMetaAction>()
        .map((a) => a.action)
        .whereType<DropAction>()
        .toList();
    expect(drops, isNotEmpty, reason: 'drop below the 7♣ card missed the pile');
    expect(drops.last.onto, const PileRef.tableau(1));
  });

  testWidgets('drag into the gap beside a Tableau pile still drops', (
    tester,
  ) async {
    final actions = await _pumpTable(tester, tableauDrop);
    final from = _centerOf(tester, '6', '♥');
    final dest = _centerOf(tester, '7', '♣');
    final card = tester.getRect(
      find.ancestor(of: find.text('7'), matching: find.byType(Stack)).first,
    );
    final beside = Offset(card.right + 3, dest.dy);
    await tester.timedDragFrom(
      from,
      beside - from,
      const Duration(milliseconds: 300),
    );
    await tester.pump();
    final drops = actions
        .whereType<GameMetaAction>()
        .map((a) => a.action)
        .whereType<DropAction>()
        .toList();
    expect(drops, isNotEmpty, reason: 'drop in the gap next to 7♣ missed');
    expect(drops.last.onto, const PileRef.tableau(1));
  });

  testWidgets('tap on the felt below a Tableau pile does not select it', (
    tester,
  ) async {
    final actions = await _pumpTable(tester, tableauDrop);
    final dest = _centerOf(tester, '7', '♣');
    await tester.tapAt(dest + const Offset(0, 80));
    await tester.pump();
    expect(
      actions.whereType<GameMetaAction>(),
      isEmpty,
      reason: 'tap below the 7♣ card selected the pile',
    );
  });

  testWidgets('dragging a buried Tableau card lifts that card, not the top', (
    tester,
  ) async {
    final state = board(
      tableau: [
        [c('clubs', 8), c('hearts', 7), c('spades', 6)],
        [c('diamonds', 9)],
        [],
        [],
        [],
        [],
        [],
      ],
    );
    final actions = await _pumpTable(tester, state);
    final eight = _centerOf(tester, '8', '♣');
    final nine = _centerOf(tester, '9', '♦');
    // Tap the visible strip of 8♣, which sits above the 7 and 6.
    final buried = eight + const Offset(0, -20);
    await tester.timedDragFrom(
      buried,
      nine - buried,
      const Duration(milliseconds: 300),
    );
    await tester.pump();
    final drops = actions
        .whereType<GameMetaAction>()
        .map((a) => a.action)
        .whereType<DropAction>()
        .toList();
    expect(drops, isNotEmpty);
    expect(drops.last.cardIndex, 0);
    expect(drops.last.onto, const PileRef.tableau(1));
  });
}
