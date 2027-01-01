import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/klondike/history.dart' as klondike;
import 'package:solitaire_collection/klondike/reducer.dart' as klondike_reducer;
import 'package:solitaire_collection/klondike/rules.dart' as klondike_rules;
import 'package:solitaire_collection/klondike/table.dart';
import 'package:solitaire_collection/shared/ui/card_view.dart';
import 'package:solitaire_collection/spider/history.dart' as spider;
import 'package:solitaire_collection/spider/reducer.dart' as spider_reducer;
import 'package:solitaire_collection/spider/rules.dart' as spider_rules;
import 'package:solitaire_collection/spider/table.dart';

import 'board.dart' as klondike_board;
import 'spider_board.dart' as spider_board;

Future<void> _pumpPhone(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  await tester.pumpWidget(
    MediaQuery(
      data: const MediaQueryData(size: Size(390, 844)),
      child: Directionality(textDirection: TextDirection.ltr, child: child),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Offset _lowestCardCenter(WidgetTester tester, String rank, String glyph) {
  Offset? lowest;
  for (final element in find.text(rank).evaluate()) {
    final stack = find.ancestor(
      of: find.byWidget(element.widget),
      matching: find.byType(Stack),
    );
    if (stack.evaluate().isEmpty) continue;
    final glyphs = find.descendant(of: stack.first, matching: find.text(glyph));
    if (glyphs.evaluate().isEmpty) continue;
    final center = tester.getCenter(stack.first);
    if (lowest == null || center.dy > lowest.dy) lowest = center;
  }
  if (lowest == null) fail('no card $rank$glyph');
  return lowest;
}

List<spider_rules.PlayingCard> _spiderLongPile() {
  return [
    for (var i = 0; i < 70; i++)
      spider_board.c('spades', 13 - (i % 8), id: 'long$i'),
    spider_board.c('spades', 3, id: 'bottom3'),
  ];
}

void main() {
  testWidgets('short Spider Tableau keeps the dock on screen', (tester) async {
    await _pumpPhone(
      tester,
      SpiderTable(
        meta: spider.GameMeta(
          present: spider_board.board(
            tableau: [
              [
                spider_board.c('spades', 5, id: '5s'),
                spider_board.c('spades', 4, id: '4s'),
              ],
              [spider_board.c('spades', 3, id: '3s')],
              ...spider_board.emptyTableau().skip(2),
            ],
          ),
          past: const [],
        ),
        onAction: (_) {},
        onStart: () {},
        onRequestNewGame: () {},
      ),
    );
    expect(find.text('Hint'), findsOneWidget);
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('New Game'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
  });

  testWidgets(
    'Spider dock auto-hides when a dealt card sits under it, and that card can move',
    (tester) async {
      final actions = <spider.MetaAction>[];
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                _spiderLongPile(),
                [spider_board.c('spades', 4, id: '4s')],
                ...spider_board.emptyTableau().skip(2),
              ],
            ),
            past: const [],
          ),
          onAction: actions.add,
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );
      expect(find.text('Hint'), findsNothing);
      expect(find.text('Undo'), findsNothing);
      expect(find.text('New Game'), findsNothing);
      expect(find.text('Start'), findsNothing);
      expect(find.text('Menu'), findsOneWidget);
      await tester.tap(find.text('Menu'));
      await tester.pump();
      expect(find.text('Hint'), findsOneWidget);
      await tester.tap(find.text('Menu'));
      await tester.pump();
      expect(find.text('Hint'), findsNothing);

      await tester.scrollUntilVisible(
        find.text('3').last,
        80,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      final from = _lowestCardCenter(tester, '3', '♠');
      final to = _lowestCardCenter(tester, '4', '♠');
      await tester.timedDragFrom(
        from,
        to - from,
        const Duration(milliseconds: 300),
      );
      await tester.pump();
      final drops = actions
          .whereType<spider.GameMetaAction>()
          .map((a) => a.action)
          .whereType<spider_reducer.DropAction>()
          .toList();
      expect(drops, isNotEmpty, reason: 'the covered 3♠ could not be dragged');
      expect(drops.last.onto, const spider_rules.PileRef.tableau(1));
    },
  );

  testWidgets('long Spider stacks keep rank and suit readable', (tester) async {
    await _pumpPhone(
      tester,
      SpiderTable(
        meta: spider.GameMeta(
          present: spider_board.board(
            tableau: [
              [
                for (var rank = 13; rank >= 1; rank--)
                  spider_board.c('spades', rank, id: 'run$rank'),
              ],
              ...spider_board.emptyTableau().skip(1),
            ],
          ),
          past: const [],
        ),
        onAction: (_) {},
        onStart: () {},
        onRequestNewGame: () {},
      ),
    );

    final two = tester.getCenter(find.text('2'));
    final ace = tester.getCenter(find.text('A'));
    expect((ace - two).distance, greaterThanOrEqualTo(28));
  });

  testWidgets(
    'a mixed Spider pile packs buried cards and keeps its tail from spilling',
    (tester) async {
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var i = 0; i < 8; i++)
                    spider_board.c('spades', 13, faceUp: false, id: 'down$i'),
                  spider_board.c('hearts', 13, id: 'kh'),
                  for (var rank = 9; rank >= 1; rank--)
                    spider_board.c('spades', rank, id: 'up$rank'),
                ],
                ...spider_board.emptyTableau().skip(1),
              ],
            ),
            past: const [],
          ),
          onAction: (_) {},
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final two = tester.getCenter(find.text('2'));
      final ace = tester.getCenter(find.text('A'));
      final king = tester.getCenter(find.text('K'));
      final nine = tester.getCenter(find.text('9'));
      expect((ace - two).distance, greaterThanOrEqualTo(28));
      expect((nine - king).distance, lessThan((ace - two).distance));

      final downTops = <Offset>[];
      for (final element in find.byType(CardView).evaluate()) {
        final view = element.widget as CardView;
        if (view.card == null || view.card!.faceUp) continue;
        downTops.add(tester.getTopLeft(find.byWidget(view)));
      }
      downTops.sort((a, b) {
        final spreadX =
            (downTops.last.dx - downTops.first.dx).abs() >=
            (downTops.last.dy - downTops.first.dy).abs();
        return spreadX ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy);
      });
      expect((downTops[1] - downTops[0]).distance, lessThan(28));
    },
  );

  testWidgets(
    'a fully playable Spider pile shows as many readable cards as fit',
    (tester) async {
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var rank = 13; rank >= 1; rank--)
                    spider_board.c('spades', rank, id: 'run$rank'),
                ],
                ...spider_board.emptyTableau().skip(1),
              ],
            ),
            past: const [],
          ),
          onAction: (_) {},
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final two = tester.getCenter(find.text('2'));
      final ace = tester.getCenter(find.text('A'));
      final playableGap = (ace - two).distance;
      expect(playableGap, greaterThanOrEqualTo(28));

      final king = tester.getCenter(find.text('K'));
      final queen = tester.getCenter(find.text('Q'));
      expect((queen - king).distance, lessThan(playableGap));
    },
  );

  testWidgets(
    'dragging from the top of a collapsed Spider pile moves the packed cards too',
    (tester) async {
      final actions = <spider.MetaAction>[];
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var rank = 13; rank >= 1; rank--)
                    spider_board.c('spades', rank, id: 'run$rank'),
                ],
                ...spider_board.emptyTableau().skip(1),
              ],
            ),
            past: const [],
          ),
          onAction: actions.add,
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final king = tester.getCenter(find.text('K'));
      final empties = find.byWidgetPredicate(
        (widget) => widget is CardView && widget.emptyLabel == ' ',
      );
      final empty = tester.getCenter(empties.first);
      await tester.timedDragFrom(
        king,
        empty - king,
        const Duration(milliseconds: 300),
      );
      await tester.pump();
      final drops = actions
          .whereType<spider.GameMetaAction>()
          .map((a) => a.action)
          .whereType<spider_reducer.DropAction>()
          .toList();
      expect(
        drops,
        isNotEmpty,
        reason: 'the collapsed King could not be dragged',
      );
      expect(drops.last.cardIndex, 0);
      expect(drops.last.onto, const spider_rules.PileRef.tableau(1));
    },
  );

  testWidgets('touching a packed Spider card grabs the whole face-up stack', (
    tester,
  ) async {
    final actions = <spider.MetaAction>[];
    await _pumpPhone(
      tester,
      SpiderTable(
        meta: spider.GameMeta(
          present: spider_board.board(
            tableau: [
              [
                for (var i = 0; i < 8; i++)
                  spider_board.c('spades', 13, faceUp: false, id: 'down$i'),
                for (var rank = 13; rank >= 1; rank--)
                  spider_board.c('spades', rank, id: 'run$rank'),
              ],
              ...spider_board.emptyTableau().skip(1),
            ],
          ),
          past: const [],
        ),
        onAction: actions.add,
        onStart: () {},
        onRequestNewGame: () {},
      ),
    );

    final king = tester.getCenter(find.text('K'));
    final queen = tester.getCenter(find.text('Q'));
    expect((queen - king).distance, lessThan(28));
    final empties = find.byWidgetPredicate(
      (widget) => widget is CardView && widget.emptyLabel == ' ',
    );
    final empty = tester.getCenter(empties.first);
    await tester.timedDragFrom(
      queen,
      empty - queen,
      const Duration(milliseconds: 300),
    );
    await tester.pump();
    final drops = actions
        .whereType<spider.GameMetaAction>()
        .map((a) => a.action)
        .whereType<spider_reducer.DropAction>()
        .toList();
    expect(drops, isNotEmpty, reason: 'the packed Queen could not be dragged');
    expect(drops.last.cardIndex, 8);
    expect(drops.last.onto, const spider_rules.PileRef.tableau(1));
  });

  testWidgets(
    'dragging a mixed packed Spider stack moves only the legal suffix',
    (tester) async {
      final actions = <spider.MetaAction>[];
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var i = 0; i < 8; i++)
                    spider_board.c('spades', 13, faceUp: false, id: 'down$i'),
                  spider_board.c('hearts', 13, id: 'kh'),
                  for (var rank = 9; rank >= 1; rank--)
                    spider_board.c('spades', rank, id: 'up$rank'),
                ],
                [spider_board.c('spades', 10, id: '10s')],
                ...spider_board.emptyTableau().skip(2),
              ],
            ),
            past: const [],
          ),
          onAction: actions.add,
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final king = tester.getCenter(find.text('K').first);
      final dest = tester.getCenter(find.text('10'));
      await tester.timedDragFrom(
        king,
        dest - king,
        const Duration(milliseconds: 300),
      );
      await tester.pump();
      final drops = actions
          .whereType<spider.GameMetaAction>()
          .map((a) => a.action)
          .whereType<spider_reducer.DropAction>()
          .toList();
      expect(drops, isNotEmpty);
      expect(drops.last.cardIndex, 9);
      expect(drops.last.onto, const spider_rules.PileRef.tableau(1));
    },
  );

  testWidgets(
    'double-tap on a mixed packed Spider stack auto-moves the legal suffix',
    (tester) async {
      final actions = <spider.MetaAction>[];
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var i = 0; i < 8; i++)
                    spider_board.c('spades', 13, faceUp: false, id: 'down$i'),
                  spider_board.c('hearts', 13, id: 'kh'),
                  for (var rank = 9; rank >= 1; rank--)
                    spider_board.c('spades', rank, id: 'up$rank'),
                ],
                [spider_board.c('spades', 10, id: '10s')],
                ...spider_board.emptyTableau().skip(2),
              ],
            ),
            past: const [],
          ),
          onAction: actions.add,
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final king = tester.getCenter(find.text('K').first);
      await tester.tapAt(king);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tapAt(king);
      await tester.pump();
      final autos = actions
          .whereType<spider.GameMetaAction>()
          .map((a) => a.action)
          .whereType<spider_reducer.AutoMoveAction>()
          .toList();
      expect(autos, isNotEmpty);
      expect(autos.last.cardIndex, 9);
    },
  );

  testWidgets(
    'overflowing Spider piles pack face-down cards tighter than face-up cards',
    (tester) async {
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var i = 0; i < 20; i++)
                    spider_board.c('spades', 13, faceUp: false, id: 'down$i'),
                  spider_board.c('spades', 9, id: 'up9'),
                  spider_board.c('spades', 8, id: 'up8'),
                  spider_board.c('spades', 7, id: 'up7'),
                ],
                ...spider_board.emptyTableau().skip(1),
              ],
            ),
            past: const [],
          ),
          onAction: (_) {},
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final eight = tester.getCenter(find.text('8'));
      final seven = tester.getCenter(find.text('7'));
      final faceUpGap = (seven - eight).distance;
      expect(faceUpGap, greaterThanOrEqualTo(28));

      final downTops = <Offset>[];
      for (final element in find.byType(CardView).evaluate()) {
        final view = element.widget as CardView;
        if (view.card == null || view.card!.faceUp) continue;
        downTops.add(tester.getTopLeft(find.byWidget(view)));
      }
      expect(downTops.length, greaterThanOrEqualTo(2));
      downTops.sort((a, b) {
        final spreadX =
            (downTops.last.dx - downTops.first.dx).abs() >=
            (downTops.last.dy - downTops.first.dy).abs();
        return spreadX ? a.dx.compareTo(b.dx) : a.dy.compareTo(b.dy);
      });
      expect((downTops[1] - downTops[0]).distance, lessThan(faceUpGap));
    },
  );

  testWidgets(
    'Klondike dock auto-hides when a Tableau card sits under it, and that card can move',
    (tester) async {
      final actions = <klondike.MetaAction>[];
      await _pumpPhone(
        tester,
        KlondikeTable(
          meta: klondike.GameMeta(
            present: klondike_board.board(
              tableau: [
                [
                  for (var i = 0; i < 28; i++)
                    klondike_board.c(
                      i.isEven ? 'spades' : 'hearts',
                      13 - (i % 5),
                    ),
                  klondike_board.c('diamonds', 6),
                ],
                [klondike_board.c('clubs', 7)],
                [],
                [],
                [],
                [],
                [],
              ],
            ),
            past: const [],
          ),
          onAction: actions.add,
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );
      expect(find.text('Hint'), findsNothing);

      final from = _lowestCardCenter(tester, '6', '♦');
      final to = _lowestCardCenter(tester, '7', '♣');
      await tester.timedDragFrom(
        from,
        to - from,
        const Duration(milliseconds: 300),
      );
      await tester.pump();
      final drops = actions
          .whereType<klondike.GameMetaAction>()
          .map((a) => a.action)
          .whereType<klondike_reducer.DropAction>()
          .toList();
      expect(drops, isNotEmpty, reason: 'the covered 6♦ could not be dragged');
      expect(drops.last.onto, const klondike_rules.PileRef.tableau(1));
    },
  );

  testWidgets(
    'Hint ghost starts on the collapsed Spider tail and lands on the destination',
    (tester) async {
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var i = 0; i < 60; i++)
                    spider_board.c('spades', 13, faceUp: false, id: 'down$i'),
                  spider_board.c('spades', 2, id: 'src2'),
                ],
                [spider_board.c('spades', 3, id: 'dest3')],
                for (var i = 2; i < 10; i++)
                  [spider_board.c('hearts', 13, id: 'kh$i')],
              ],
            ),
            past: const [],
          ),
          onAction: (_) {},
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final two = tester.getCenter(find.text('2'));
      final three = tester.getCenter(find.text('3'));
      await tester.tap(find.text('Hint'));
      await tester.pump();

      final ghostTwo = find.text('2');
      expect(ghostTwo, findsNWidgets(2));
      final ghostStart = tester.getCenter(ghostTwo.at(1));
      expect((ghostStart - two).distance, lessThan(8));

      await tester.pump(const Duration(milliseconds: 470));
      expect(find.text('2'), findsNWidgets(2));
      final ghostEnd = tester.getCenter(find.text('2').at(1));
      expect((ghostEnd - three).distance, lessThan(40));
    },
  );

  testWidgets('Hint ghost lands on a collapsed Spider destination pile', (
    tester,
  ) async {
    await _pumpPhone(
      tester,
      SpiderTable(
        meta: spider.GameMeta(
          present: spider_board.board(
            tableau: [
              [spider_board.c('spades', 2, id: 'src2')],
              [
                for (var rank = 13; rank >= 3; rank--)
                  spider_board.c('spades', rank, id: 'run$rank'),
              ],
              for (var i = 2; i < 10; i++)
                [spider_board.c('hearts', 13, id: 'kh$i')],
            ],
          ),
          past: const [],
        ),
        onAction: (_) {},
        onStart: () {},
        onRequestNewGame: () {},
      ),
    );

    final three = tester.getCenter(find.text('3'));
    await tester.tap(find.text('Hint'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 470));

    expect(find.text('2'), findsNWidgets(2));
    final ghostEnd = tester.getCenter(find.text('2').at(1));
    expect((ghostEnd - three).distance, lessThan(40));
  });

  testWidgets('Hint ghost keeps a collapsed Spider run aligned with the tail', (
    tester,
  ) async {
    await _pumpPhone(
      tester,
      SpiderTable(
        meta: spider.GameMeta(
          present: spider_board.board(
            tableau: [
              [
                for (var i = 0; i < 60; i++)
                  spider_board.c('spades', 13, faceUp: false, id: 'down$i'),
                spider_board.c('hearts', 13, id: 'kh'),
                spider_board.c('spades', 5, id: 'up5'),
                spider_board.c('spades', 4, id: 'up4'),
              ],
              [spider_board.c('spades', 6, id: 'dest6')],
              for (var i = 2; i < 10; i++)
                [spider_board.c('hearts', 12, id: 'qh$i')],
            ],
          ),
          past: const [],
        ),
        onAction: (_) {},
        onStart: () {},
        onRequestNewGame: () {},
      ),
    );

    final five = tester.getCenter(find.text('5'));
    final four = tester.getCenter(find.text('4'));
    await tester.tap(find.text('Hint'));
    await tester.pump();

    expect(find.text('5'), findsNWidgets(2));
    expect(find.text('4'), findsNWidgets(2));
    expect(
      (tester.getCenter(find.text('5').at(1)) - five).distance,
      lessThan(8),
    );
    expect(
      (tester.getCenter(find.text('4').at(1)) - four).distance,
      lessThan(8),
    );
  });

  testWidgets(
    'dragging a collapsed Spider run keeps the lifted cards aligned',
    (tester) async {
      await _pumpPhone(
        tester,
        SpiderTable(
          meta: spider.GameMeta(
            present: spider_board.board(
              tableau: [
                [
                  for (var rank = 13; rank >= 1; rank--)
                    spider_board.c('spades', rank, id: 'run$rank'),
                ],
                ...spider_board.emptyTableau().skip(1),
              ],
            ),
            past: const [],
          ),
          onAction: (_) {},
          onStart: () {},
          onRequestNewGame: () {},
        ),
      );

      final two = tester.getCenter(find.text('2'));
      final ace = tester.getCenter(find.text('A'));
      expect((ace - two).distance, greaterThanOrEqualTo(28));
      final gesture = await tester.startGesture(two);
      await tester.pump();
      await gesture.moveBy((ace - two) * 2);
      await tester.pump();

      expect(find.text('2'), findsNWidgets(2));
      expect(find.text('A'), findsNWidgets(2));
      final liftedTwo = tester.getCenter(find.text('2').at(1));
      final liftedAce = tester.getCenter(find.text('A').at(1));
      expect((liftedTwo - two).distance, greaterThan(10));
      expect(
        (liftedAce - liftedTwo).distance,
        closeTo((ace - two).distance, 4),
      );
      await gesture.up();
    },
  );
}
