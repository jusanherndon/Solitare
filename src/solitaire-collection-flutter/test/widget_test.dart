import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:solitaire_collection/klondike/codec.dart';
import 'package:solitaire_collection/klondike/deal.dart';
import 'package:solitaire_collection/klondike/history.dart';
import 'package:solitaire_collection/klondike/reducer.dart';
import 'package:solitaire_collection/klondike/resume_store.dart';
import 'package:solitaire_collection/klondike/rules.dart';
import 'package:solitaire_collection/shared/settings_store.dart';
import 'package:solitaire_collection/klondike/winning_deal.dart';
import 'package:solitaire_collection/shared/ui/interactive_pile.dart';
import 'package:solitaire_collection/klondike/table.dart';
import 'package:solitaire_collection/spider/history.dart' as spider;
import 'package:solitaire_collection/spider/reducer.dart' as spider_reducer;
import 'package:solitaire_collection/spider/rules.dart' as spider_rules;
import 'package:solitaire_collection/spider/table.dart';

import 'app_harness.dart';
import 'board.dart';
import 'spider_board.dart' as spider_board;

void main() {
  testWidgets('Relaunch opens the last Variant that was played', (
    tester,
  ) async {
    final settings = MemorySettingsStore();
    await pumpApp(tester, settings: settings);
    await tester.tap(find.byKey(const ValueKey('collection-page-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    expect(find.text('Hint'), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await pumpApp(tester, settings: settings);
    await tester.pump();
    expect(find.text('Spider'), findsOneWidget);
    expect(find.text('Klondike'), findsNothing);
  });

  testWidgets('Collection opens on Klondike start and does not deal a Game', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Klondike'), findsOneWidget);
    expect(find.text('New Game'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
    expect(find.text('Play'), findsNothing);
    expect(find.text('Resume'), findsNothing);
    expect(find.text('Undo'), findsNothing);
    expect(find.text('PROTOTYPE'), findsNothing);
  });

  testWidgets('Unfinished Game shows Resume on the Klondike Collection page', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.save(GameMeta(present: dealGame(seed: 3), past: const []));
    await pumpApp(tester, store: store);
    expect(find.text('Klondike'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('Klondike start shows New Game and About, not Resume', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('Klondike'), findsOneWidget);
    expect(find.text('New Game'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Resume'), findsNothing);
    expect(find.text('Undo'), findsNothing);
  });

  testWidgets('Tapping the Spider page dot opens Spider start', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('collection-page-1')));
    await tester.pumpAndSettle();
    expect(find.text('Spider'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Spider stub — play is not built yet.'), findsNothing);
    await tester.tap(find.byKey(const ValueKey('collection-page-0')));
    await tester.pumpAndSettle();
    expect(find.text('Klondike'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
  });

  testWidgets('Swipe to Spider shows Spider start', (tester) async {
    await pumpApp(tester);
    await tester.fling(find.byType(PageView), const Offset(-400, 0), 1000);
    await tester.pumpAndSettle();
    expect(find.text('Spider'), findsOneWidget);
    expect(find.text('New Game'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('About'), findsOneWidget);
    expect(find.text('Spider stub — play is not built yet.'), findsNothing);
  });

  testWidgets('Spider New Game deals onto the table with chrome', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('collection-page-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Hint'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Winning deal'), findsNothing);
    expect(
      tester.getCenter(find.text('Hint')).dx,
      greaterThan(tester.getCenter(find.text('Start')).dx),
    );
  });

  testWidgets('Left-handed Settings puts Spider Hint on the left', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('collection-page-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Left-handed'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    expect(
      tester.getCenter(find.text('Hint')).dx,
      lessThan(tester.view.physicalSize.width / 2),
    );
    expect(
      tester.getCenter(find.text('Hint')).dx,
      lessThan(tester.getCenter(find.text('Start')).dx),
    );
  });

  testWidgets('Spider Start keeps the Game; Resume returns', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('collection-page-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Spider'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('Spider seen-table hop Loss shows You lost', (tester) async {
    final current = spider_board.board(
      suitCount: spider_rules.SuitCount.two,
      tableau: [
        [
          spider_board.c('hearts', 11, id: 'jh1'),
          spider_board.c('spades', 10, id: '10s'),
        ],
        [spider_board.c('hearts', 11, id: 'jh2')],
        for (var i = 2; i < 10; i++) [spider_board.c('spades', 13, id: 'k$i')],
      ],
    );
    final after = spider_reducer.applyDrop(
      current,
      const spider_rules.PileRef.tableau(1),
      const spider_rules.PileRef.tableau(0),
      1,
    );
    final store = MemoryResumeStore();
    await store.saveSpider(
      spider.GameMeta(
        present: current.copyWith(
          seenFaceUp: {
            spider_rules.faceUpTableKey(current),
            spider_rules.faceUpTableKey(after),
          },
        ),
        past: const [],
      ),
    );
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider'),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('You lost.'), findsOneWidget);
  });

  testWidgets('Spider idle rehome Loss shows You lost', (tester) async {
    final store = MemoryResumeStore();
    await store.saveSpider(
      spider.GameMeta(
        present: spider_board.board(
          tableau: [
            [
              spider_board.c('spades', 2, id: '2a'),
              spider_board.c('spades', 1, id: 'as'),
            ],
            [spider_board.c('spades', 2, id: '2b')],
            [spider_board.c('spades', 7, id: '7s')],
            for (var i = 3; i < 10; i++)
              [spider_board.c('spades', 13, id: 'k$i')],
          ],
        ),
        past: const [],
      ),
    );
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider'),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('You lost.'), findsOneWidget);
  });

  testWidgets('Spider lengthening rehome keeps Hint on', (tester) async {
    final store = MemoryResumeStore();
    await store.saveSpider(
      spider.GameMeta(
        present: spider_board.board(
          tableau: [
            [
              spider_board.c('spades', 2, id: '2a'),
              spider_board.c('spades', 1, id: 'as'),
            ],
            [
              spider_board.c('spades', 3, id: '3s'),
              spider_board.c('spades', 2, id: '2b'),
            ],
            for (var i = 2; i < 10; i++)
              [spider_board.c('spades', 13, id: 'k$i')],
          ],
        ),
        past: const [],
      ),
    );
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider'),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('You lost.'), findsNothing);
    final hint = find.text('Hint');
    expect(hint, findsOneWidget);
    expect(
      tester
          .widget<Opacity>(
            find.ancestor(of: hint, matching: find.byType(Opacity)),
          )
          .opacity,
      1,
    );
    await tester.tap(hint);
    await tester.pump();
    expect(find.text('You lost.'), findsNothing);
  });

  spider.GameMeta spiderFinishable() {
    List<spider_rules.PlayingCard> run(String prefix) => [
      for (var r = 13; r >= 1; r--)
        spider_board.c('spades', r, id: '$prefix-$r'),
    ];
    return spider.GameMeta(
      present: spider_board.board(
        completed: [for (var i = 0; i < 7; i++) run('done$i')],
        tableau: [
          [
            for (var r = 13; r >= 2; r--)
              spider_board.c('spades', r, id: 'a-$r'),
          ],
          [spider_board.c('spades', 1, id: 'a-1')],
          for (var i = 2; i < 10; i++) <spider_rules.PlayingCard>[],
        ],
      ),
      past: const [],
    );
  }

  testWidgets('Resume of a finishable Spider Game shows Finish!', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.saveSpider(spiderFinishable());
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider'),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Finish!'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Winning deal'), findsNothing);
  });

  testWidgets('Spider Continue hides Finish and lets play continue', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.saveSpider(spiderFinishable());
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider'),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Finish!'), findsNothing);
    expect(find.text('You lost.'), findsNothing);
    if (find.text('Menu').evaluate().isNotEmpty) {
      await tester.tap(find.text('Menu'));
      await tester.pump();
    }
    expect(find.text('Hint'), findsOneWidget);
  });

  testWidgets('Spider Finish runs through to You won', (tester) async {
    final store = MemoryResumeStore();
    await store.saveSpider(spiderFinishable());
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider'),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    expect(find.text('Finish!'), findsNothing);
    for (var i = 0; i < 4; i++) {
      await tester.pump(SpiderTable.finishFlight);
    }
    expect(find.text('You won!'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
  });

  spider.GameMeta spiderFinishableSetup() {
    List<spider_rules.PlayingCard> run(String prefix) => [
      for (var r = 13; r >= 1; r--)
        spider_board.c('spades', r, id: '$prefix-$r'),
    ];
    return spider.GameMeta(
      present: spider_board.board(
        completed: [for (var i = 0; i < 7; i++) run('done$i')],
        tableau: [
          [
            for (var r = 13; r >= 3; r--)
              spider_board.c('spades', r, id: 'a-$r'),
          ],
          [spider_board.c('spades', 2, id: 'a-2')],
          [spider_board.c('spades', 1, id: 'a-1')],
          for (var i = 3; i < 10; i++) <spider_rules.PlayingCard>[],
        ],
      ),
      past: const [],
    );
  }

  spider.GameMeta spiderFinishableBuriedSetup() {
    List<spider_rules.PlayingCard> run(String prefix) => [
      for (var r = 13; r >= 1; r--)
        spider_board.c('spades', r, id: '$prefix-$r'),
    ];
    List<spider_rules.PlayingCard> kingTo(int through, String prefix) => [
      for (var r = 13; r >= through; r--)
        spider_board.c('spades', r, id: '$prefix-$r'),
    ];
    return spider.GameMeta(
      present: spider_board.board(
        completed: [for (var i = 0; i < 6; i++) run('done$i')],
        tableau: [
          [
            spider_board.c('spades', 1, faceUp: false, id: 'b-1'),
            ...kingTo(3, 'a'),
          ],
          [spider_board.c('spades', 2, id: 'a-2')],
          [spider_board.c('spades', 1, id: 'a-1')],
          kingTo(2, 'b'),
          for (var i = 4; i < 10; i++) <spider_rules.PlayingCard>[],
        ],
      ),
      past: const [],
    );
  }

  testWidgets(
    'Resume of a Spider setup Game with a face-down card shows Finish!',
    (tester) async {
      final store = MemoryResumeStore();
      await store.saveSpider(spiderFinishableBuriedSetup());
      await pumpApp(
        tester,
        store: store,
        settings: MemorySettingsStore(lastVariant: 'spider'),
      );
      await tester.tap(find.text('Resume'));
      await tester.pump();
      expect(find.text('Finish!'), findsOneWidget);
    },
  );

  testWidgets('Resume of an all-face-up Spider setup Game shows Finish!', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.saveSpider(spiderFinishableSetup());
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider'),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Finish!'), findsOneWidget);
    await tester.tap(find.text('Finish'));
    await tester.pump();
    for (var i = 0; i < 8; i++) {
      await tester.pump(SpiderTable.finishFlight);
    }
    expect(find.text('You won!'), findsOneWidget);
  });

  testWidgets('Spider Fast Finish runs the Finish animation at double speed', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.saveSpider(spiderFinishable());
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(lastVariant: 'spider', fastFinish: true),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    expect(find.text('Finish!'), findsNothing);
    for (var i = 0; i < 4; i++) {
      await tester.pump(SpiderTable.fastFinishFlight);
    }
    expect(find.text('You won!'), findsOneWidget);
  });

  testWidgets('Spider Settings shows suit counts and hides Klondike ones', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.byKey(const ValueKey('collection-page-1')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('1-suit'), findsOneWidget);
    expect(find.text('2-suit'), findsOneWidget);
    expect(find.text('4-suit'), findsOneWidget);
    expect(find.text('Fast Finish'), findsOneWidget);
    expect(find.text('Debug'), findsOneWidget);
    expect(find.text('Draw three'), findsNothing);
    expect(find.text('Left-handed'), findsOneWidget);
    expect(find.text('Waste on left'), findsNothing);
    expect(find.text('Suit order'), findsNothing);
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Spider'), findsOneWidget);
  });

  testWidgets('Start returns to the Klondike Collection page', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Klondike'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    expect(find.text('New Game'), findsOneWidget);
  });

  testWidgets('New Game deals onto the table with chrome', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    expect(find.text('Undo'), findsOneWidget);
    expect(find.text('Hint'), findsOneWidget);
    expect(find.text('Start'), findsOneWidget);
    expect(find.text('Winning deal'), findsNothing);
  });

  testWidgets('Start keeps the Game; Resume returns', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    expect(find.text('Klondike'), findsOneWidget);
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Undo'), findsOneWidget);
  });

  testWidgets('New Game from start with Resume asks to discard', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    expect(
      find.text('This unfinished Game will be discarded.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
  });

  testWidgets('Settings Draw three deals a draw-three Game', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('Draw three'), findsOneWidget);
    expect(find.text('Fast Finish'), findsOneWidget);
    expect(find.text('Left-handed'), findsOneWidget);
    expect(find.text('Waste on left'), findsOneWidget);
    expect(find.text('Suit order'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(6));
    await tester.tap(find.text('Draw three'));
    await tester.pump();
    expect(find.text('On'), findsOneWidget);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    expect(find.byKey(const ValueKey(DrawType.drawThree)), findsOneWidget);
  });

  testWidgets('Resume restores draw-three even if Settings is off', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.save(
      GameMeta(
        present: dealGame(seed: 3, drawType: DrawType.drawThree),
        past: const [],
      ),
    );
    await pumpApp(tester, store: store);
    expect(find.text('Resume'), findsOneWidget);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.byKey(const ValueKey(DrawType.drawThree)), findsOneWidget);
  });

  GameMeta finishable() {
    List<PlayingCard> run(String suit, int through) => [
      for (var r = 1; r <= through; r++) c(suit, r),
    ];
    return GameMeta(
      present: board(
        waste: [c('spades', 13)],
        foundations: [
          run('spades', 12),
          run('hearts', 12),
          run('diamonds', 12),
          run('clubs', 12),
        ],
        tableau: [
          [c('hearts', 13)],
          [c('diamonds', 13)],
          [c('clubs', 13)],
          [],
          [],
          [],
          [],
        ],
      ),
      past: const [],
    );
  }

  testWidgets('Resume of a finishable Game shows Finish!', (tester) async {
    final store = MemoryResumeStore();
    await store.save(finishable());
    await pumpApp(tester, store: store);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Finish!'), findsOneWidget);
    expect(find.text('Finish'), findsOneWidget);
    expect(find.text('Continue'), findsOneWidget);
    expect(find.text('Winning deal'), findsNothing);
  });

  testWidgets('Resume shows Finish while Tableau cards are still face-down', (
    tester,
  ) async {
    List<PlayingCard> run(String suit, int through) => [
      for (var r = 1; r <= through; r++) c(suit, r),
    ];
    final store = MemoryResumeStore();
    await store.save(
      GameMeta(
        present: board(
          foundations: [
            run('spades', 10),
            run('hearts', 13),
            run('diamonds', 13),
            run('clubs', 13),
          ],
          tableau: [
            [
              c('spades', 13, faceUp: false),
              c('spades', 12, faceUp: false),
              c('spades', 11),
            ],
            [],
            [],
            [],
            [],
            [],
            [],
          ],
        ),
        past: const [],
      ),
    );
    await pumpApp(tester, store: store);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('Finish!'), findsOneWidget);
  });

  testWidgets('Continue hides Finish and lets play continue', (tester) async {
    final store = MemoryResumeStore();
    await store.save(finishable());
    await pumpApp(tester, store: store);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.tap(find.text('Continue'));
    await tester.pump();
    expect(find.text('Finish!'), findsNothing);
    expect(find.text('Hint'), findsOneWidget);
  });

  testWidgets('Finish runs through to You won', (tester) async {
    final store = MemoryResumeStore();
    await store.save(finishable());
    await pumpApp(tester, store: store);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    expect(find.text('Finish!'), findsNothing);
    for (var i = 0; i < 12; i++) {
      await tester.pump(KlondikeTable.finishFlight);
    }
    expect(find.text('You won!'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
  });

  testWidgets('Debug Copy moves on You won includes Finish plays', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.save(finishable());
    mockClipboard(tester);
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(debug: true),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    for (var i = 0; i < 12; i++) {
      await tester.pump(KlondikeTable.finishFlight);
    }
    expect(find.text('You won!'), findsOneWidget);
    expect(find.text('Copy moves'), findsOneWidget);
    await tester.tap(find.text('Copy moves'));
    await tester.pump();
    expect(clipboardText, contains('K♠ Waste → Foundation 1'));
    expect(clipboardText, contains('K♥ Tableau 1 → Foundation 2'));
  });

  testWidgets('Settings Fast Finish is off by default and can turn on', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('Fast Finish'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(6));
    await tester.tap(find.text('Fast Finish'));
    await tester.pump();
    expect(find.text('On'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(5));
  });

  testWidgets('Fast Finish persists independent of Draw three', (tester) async {
    final settings = MemorySettingsStore();
    await pumpApp(tester, settings: settings);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Fast Finish'));
    await tester.pump();
    expect(await settings.loadFastFinish(), isTrue);
    expect(await settings.loadDrawThree(), isFalse);
    expect(await settings.loadLeftHanded(), isFalse);
    expect(await settings.loadWasteOnLeft(), isFalse);
  });

  testWidgets('Fast Finish runs the Finish animation at double speed', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.save(finishable());
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(fastFinish: true),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    await tester.tap(find.text('Finish'));
    await tester.pump();
    expect(find.text('Finish!'), findsNothing);
    for (var i = 0; i < 12; i++) {
      await tester.pump(KlondikeTable.fastFinishFlight);
    }
    expect(find.text('You won!'), findsOneWidget);
  });

  testWidgets('Winning deal deals a random seed from the Settings pool', (
    tester,
  ) async {
    const rngSeed = 42;
    final expected = pickWinningDealSeed(DrawType.drawOne, Random(rngSeed));
    await pumpApp(tester, winningDealRandom: Random(rngSeed));
    await tester.tap(find.text('Winning deal'));
    await tester.pump();
    final table = tester.widget<KlondikeTable>(find.byType(KlondikeTable));
    expect(boardKey(table.meta.present), boardKey(dealGame(seed: expected)));
    expect(table.meta.past, isEmpty);
    expect(find.text('Winning deal'), findsNothing);
  });

  testWidgets('Winning deal uses the draw-three pool when Draw three is on', (
    tester,
  ) async {
    const rngSeed = 7;
    final expected = pickWinningDealSeed(DrawType.drawThree, Random(rngSeed));
    await pumpApp(tester, winningDealRandom: Random(rngSeed));
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Draw three'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Winning deal'));
    await tester.pump();
    final table = tester.widget<KlondikeTable>(find.byType(KlondikeTable));
    expect(
      boardKey(table.meta.present),
      boardKey(dealGame(seed: expected, drawType: DrawType.drawThree)),
    );
    expect(find.byKey(const ValueKey(DrawType.drawThree)), findsOneWidget);
  });

  testWidgets('Winning deal from start with Resume asks to discard', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Winning deal'));
    await tester.pump();
    expect(
      find.text('This unfinished Game will be discarded.'),
      findsOneWidget,
    );
    await tester.tap(find.text('Cancel'));
    await tester.pump();
    expect(find.text('Resume'), findsOneWidget);
  });

  testWidgets('loss overlay has Winning deal next to New Game', (tester) async {
    final store = MemoryResumeStore();
    await store.save(
      GameMeta(
        present: board(
          tableau: [
            [c('hearts', 2)],
            [],
            [],
            [],
            [],
            [],
            [],
          ],
        ),
        past: const [],
      ),
    );
    await pumpApp(tester, store: store);
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('You lost.'), findsOneWidget);
    expect(find.text('Winning deal'), findsOneWidget);
  });

  testWidgets('Debug Copy moves is on the loss overlay', (tester) async {
    final store = MemoryResumeStore();
    await store.save(
      GameMeta(
        present: board(
          tableau: [
            [c('hearts', 2)],
            [],
            [],
            [],
            [],
            [],
            [],
          ],
        ),
        past: const [],
      ),
    );
    mockClipboard(tester);
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(debug: true),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    expect(find.text('You lost.'), findsOneWidget);
    expect(find.text('Copy moves'), findsOneWidget);
    await tester.tap(find.text('Copy moves'));
    await tester.pump();
    expect(clipboardText, contains('(no moves yet)'));
  });

  Finder foundation0() => find.byWidgetPredicate(
    (w) => w is InteractivePile && w.pile == const PileRef.foundation(0),
  );

  Finder wastePile() => find.byWidgetPredicate(
    (w) => w is InteractivePile && w.pile == const PileRef.waste(),
  );

  testWidgets('Stock then Waste sit on the right by default', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    final stock = tester.getTopLeft(find.byType(StockPile));
    final waste = tester.getTopLeft(wastePile());
    final foundation = tester.getTopLeft(foundation0());
    expect(stock.dx, greaterThan(foundation.dx));
    expect(waste.dx, greaterThan(stock.dx));
    expect(find.text('Waste'), findsNothing);
  });

  testWidgets('Left-handed Settings keeps Stock then Waste on the left', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Left-handed'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    final stock = tester.getTopLeft(find.byType(StockPile));
    final waste = tester.getTopLeft(wastePile());
    final foundation = tester.getTopLeft(foundation0());
    expect(stock.dx, lessThan(foundation.dx));
    expect(waste.dx, greaterThan(stock.dx));
  });

  testWidgets('Left-handed persists independent of Draw three', (tester) async {
    final settings = MemorySettingsStore();
    await pumpApp(tester, settings: settings);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Left-handed'));
    await tester.pump();
    expect(await settings.loadLeftHanded(), isTrue);
    expect(await settings.loadDrawThree(), isFalse);
  });

  testWidgets('Waste on left Settings puts Waste to the left of Stock', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Waste on left'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('New Game'));
    await tester.pump();
    final stock = tester.getTopLeft(find.byType(StockPile));
    final waste = tester.getTopLeft(wastePile());
    expect(waste.dx, lessThan(stock.dx));
  });

  testWidgets(
    'Waste on left still puts Waste left of Stock in Left-handed layout',
    (tester) async {
      await pumpApp(tester);
      await tester.tap(find.text('Settings'));
      await tester.pump();
      await tester.tap(find.text('Left-handed'));
      await tester.pump();
      await tester.tap(find.text('Waste on left'));
      await tester.pump();
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.tap(find.text('New Game'));
      await tester.pump();
      final stock = tester.getTopLeft(find.byType(StockPile));
      final waste = tester.getTopLeft(wastePile());
      final foundation = tester.getTopLeft(foundation0());
      expect(stock.dx, lessThan(foundation.dx));
      expect(waste.dx, lessThan(stock.dx));
    },
  );

  testWidgets('Waste on left persists independent of Left-handed', (
    tester,
  ) async {
    final settings = MemorySettingsStore();
    await pumpApp(tester, settings: settings);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Waste on left'));
    await tester.pump();
    expect(await settings.loadWasteOnLeft(), isTrue);
    expect(await settings.loadLeftHanded(), isFalse);
  });

  testWidgets('Settings Suit order is off by default and can turn on', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('Suit order'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(6));
    await tester.tap(find.text('Suit order'));
    await tester.pump();
    expect(find.text('On'), findsOneWidget);
    expect(find.text('Off'), findsNWidgets(5));
  });

  testWidgets('Suit order persists independent of Left-handed', (tester) async {
    final settings = MemorySettingsStore();
    await pumpApp(tester, settings: settings);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Suit order'));
    await tester.pump();
    expect(await settings.loadSuitOrder(), isTrue);
    expect(await settings.loadLeftHanded(), isFalse);
    expect(await settings.loadWasteOnLeft(), isFalse);
  });

  testWidgets('Suit order shows ♠ ♥ ♣ ♦ on empty Foundations', (tester) async {
    await pumpApp(tester, settings: MemorySettingsStore(suitOrder: true));
    await tester.tap(find.text('New Game'));
    await tester.pump();
    Finder foundation(int i) => find.byWidgetPredicate(
      (w) => w is InteractivePile && w.pile == PileRef.foundation(i),
    );
    expect(
      find.descendant(of: foundation(0), matching: find.text('♠')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: foundation(1), matching: find.text('♥')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: foundation(2), matching: find.text('♣')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: foundation(3), matching: find.text('♦')),
      findsOneWidget,
    );
  });

  testWidgets('Suit order off leaves empty Foundations unlabeled', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    Finder foundation(int i) => find.byWidgetPredicate(
      (w) => w is InteractivePile && w.pile == PileRef.foundation(i),
    );
    for (var i = 0; i < 4; i++) {
      expect(
        find.descendant(of: foundation(i), matching: find.text('♠')),
        findsNothing,
      );
      expect(
        find.descendant(of: foundation(i), matching: find.text('♥')),
        findsNothing,
      );
      expect(
        find.descendant(of: foundation(i), matching: find.text('♣')),
        findsNothing,
      );
      expect(
        find.descendant(of: foundation(i), matching: find.text('♦')),
        findsNothing,
      );
    }
  });

  testWidgets('Suit order Resume puts Foundations in ♠ ♥ ♣ ♦ order', (
    tester,
  ) async {
    final store = MemoryResumeStore();
    await store.save(
      GameMeta(
        present: board(
          foundations: [
            [c('diamonds', 1)],
            [c('clubs', 1)],
            [c('hearts', 1)],
            [c('spades', 1)],
          ],
        ),
        past: const [],
      ),
    );
    await pumpApp(
      tester,
      store: store,
      settings: MemorySettingsStore(suitOrder: true),
    );
    await tester.tap(find.text('Resume'));
    await tester.pump();
    Finder foundation(int i) => find.byWidgetPredicate(
      (w) => w is InteractivePile && w.pile == PileRef.foundation(i),
    );
    expect(
      find.descendant(of: foundation(0), matching: find.text('♠')),
      findsWidgets,
    );
    expect(
      find.descendant(of: foundation(1), matching: find.text('♥')),
      findsWidgets,
    );
    expect(
      find.descendant(of: foundation(2), matching: find.text('♣')),
      findsWidgets,
    );
    expect(
      find.descendant(of: foundation(3), matching: find.text('♦')),
      findsWidgets,
    );
  });

  testWidgets('Settings Debug is off by default and can turn on', (
    tester,
  ) async {
    await pumpApp(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.text('Debug'), findsOneWidget);
    expect(find.text('Copy seed'), findsNothing);
    await tester.tap(find.text('Debug'));
    await tester.pump();
    expect(find.text('Copy seed'), findsOneWidget);
    expect(find.text('Deal clipboard seed'), findsOneWidget);
    expect(find.text('Copy Game'), findsOneWidget);
    expect(find.text('Load Game'), findsOneWidget);
    expect(find.text('Copy moves'), findsOneWidget);
  });

  testWidgets('Debug persists independent of Draw three', (tester) async {
    final settings = MemorySettingsStore();
    await pumpApp(tester, settings: settings);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Debug'));
    await tester.pump();
    expect(await settings.loadDebug(), isTrue);
    expect(await settings.loadDrawThree(), isFalse);
  });

  testWidgets('Debug shows the current seed after New Game', (tester) async {
    await pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await tester.tap(find.text('New Game'));
    await tester.pump();
    final table = tester.widget<KlondikeTable>(find.byType(KlondikeTable));
    final seed = table.meta.present.seed;
    expect(seed, isNotNull);
    expect(find.textContaining('Seed $seed'), findsWidgets);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.textContaining('Seed $seed'), findsOneWidget);
    expect(find.textContaining('Draw-one'), findsOneWidget);
  });

  testWidgets('Debug deals a clipboard seed', (tester) async {
    mockClipboard(tester, '42');
    await pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Deal clipboard seed'));
    await tester.pump();
    await tester.pump();
    final table = tester.widget<KlondikeTable>(find.byType(KlondikeTable));
    expect(table.meta.present.seed, 42);
    expect(boardKey(table.meta.present), boardKey(dealGame(seed: 42)));
  });

  testWidgets('Debug Load Game restores a clipboard snapshot', (tester) async {
    var meta = initMeta(seed: 7);
    meta = reduceMeta(meta, const GameMetaAction(DrawAction()));
    mockClipboard(tester, encodeMeta(meta));
    await pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.ensureVisible(find.text('Load Game'));
    await tester.pump();
    await tester.tap(find.text('Load Game'));
    await tester.pump();
    await tester.pump();
    final table = tester.widget<KlondikeTable>(find.byType(KlondikeTable));
    expect(table.meta.present.seed, 7);
    expect(table.meta.present.waste, isNotEmpty);
    expect(boardKey(table.meta.present), boardKey(meta.present));
  });

  testWidgets('Debug Copy moves puts the Undo path on the clipboard', (
    tester,
  ) async {
    var meta = initMeta(seed: 8);
    meta = reduceMeta(meta, const GameMetaAction(DrawAction()));
    mockClipboard(tester, encodeMeta(meta));
    await pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.ensureVisible(find.text('Load Game'));
    await tester.pump();
    await tester.tap(find.text('Load Game'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('1. Draw'), findsWidgets);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.ensureVisible(find.text('Copy moves'));
    await tester.pump();
    await tester.tap(find.text('Copy moves'));
    await tester.pump();
    expect(clipboardText, contains('Seed 8'));
    expect(clipboardText, contains('1. Draw'));
    expect(find.text('Copied moves'), findsOneWidget);
  });
}
