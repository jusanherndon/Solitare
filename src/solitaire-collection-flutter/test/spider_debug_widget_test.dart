import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/klondike/resume_store.dart';
import 'package:solitaire_collection/main.dart';
import 'package:solitaire_collection/shared/settings_store.dart';
import 'package:solitaire_collection/spider/codec.dart' as spider_codec;
import 'package:solitaire_collection/spider/deal.dart' as spider_deal;
import 'package:solitaire_collection/spider/history.dart' as spider;
import 'package:solitaire_collection/spider/reducer.dart' as spider_reducer;
import 'package:solitaire_collection/spider/table.dart';

String? _clipboardText;

void _mockClipboard(WidgetTester tester, [String? text]) {
  _clipboardText = text;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      switch (call.method) {
        case 'Clipboard.setData':
          final args = call.arguments as Map<dynamic, dynamic>?;
          _clipboardText = args?['text'] as String?;
          return null;
        case 'Clipboard.getData':
          return <String, dynamic>{'text': _clipboardText};
        case 'Clipboard.hasStrings':
          return _clipboardText != null && _clipboardText!.isNotEmpty;
      }
      return null;
    },
  );
}

Future<void> _pumpApp(
  WidgetTester tester, {
  MemoryResumeStore? store,
  MemorySettingsStore? settings,
}) async {
  await tester.pumpWidget(
    SolitaireCollectionApp(
      store: store ?? MemoryResumeStore(),
      settings: settings ?? MemorySettingsStore(),
      openUrl: (_) async {},
    ),
  );
  await tester.pump();
}

Future<void> _openSpiderStart(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('collection-page-1')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Spider Settings Debug is off by default and can turn on', (
    tester,
  ) async {
    await _pumpApp(tester);
    await _openSpiderStart(tester);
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

  testWidgets('Spider Debug shows the current seed after New Game', (
    tester,
  ) async {
    await _pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await _openSpiderStart(tester);
    await tester.tap(find.text('New Game'));
    await tester.pump();
    final table = tester.widget<SpiderTable>(find.byType(SpiderTable));
    final seed = table.meta.present.seed;
    expect(seed, isNotNull);
    expect(find.textContaining('Seed $seed'), findsWidgets);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.textContaining('Seed $seed'), findsOneWidget);
    expect(find.textContaining('1-suit'), findsWidgets);
    expect(find.textContaining('Draw-one'), findsNothing);
  });

  testWidgets('Spider Debug deals a clipboard seed', (tester) async {
    _mockClipboard(tester, '42');
    await _pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await _openSpiderStart(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.tap(find.text('Deal clipboard seed'));
    await tester.pump();
    await tester.pump();
    final table = tester.widget<SpiderTable>(find.byType(SpiderTable));
    expect(table.meta.present.seed, 42);
    expect(
      spider.boardKey(table.meta.present),
      spider.boardKey(spider_deal.dealGame(seed: 42)),
    );
  });

  testWidgets('Spider Debug Load Game restores a clipboard snapshot', (
    tester,
  ) async {
    var meta = spider.initMeta(seed: 7);
    meta = spider.reduceMeta(
      meta,
      const spider.GameMetaAction(spider_reducer.DealAction()),
    );
    _mockClipboard(tester, spider_codec.encodeMeta(meta));
    await _pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await _openSpiderStart(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.ensureVisible(find.text('Load Game'));
    await tester.pump();
    await tester.tap(find.text('Load Game'));
    await tester.pump();
    await tester.pump();
    final table = tester.widget<SpiderTable>(find.byType(SpiderTable));
    expect(table.meta.present.seed, 7);
    expect(table.meta.past, isNotEmpty);
    expect(spider.boardKey(table.meta.present), spider.boardKey(meta.present));
  });

  testWidgets('Spider Debug Copy moves puts the Undo path on the clipboard', (
    tester,
  ) async {
    var meta = spider.initMeta(seed: 8);
    meta = spider.reduceMeta(
      meta,
      const spider.GameMetaAction(spider_reducer.DealAction()),
    );
    _mockClipboard(tester, spider_codec.encodeMeta(meta));
    await _pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await _openSpiderStart(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.ensureVisible(find.text('Load Game'));
    await tester.pump();
    await tester.tap(find.text('Load Game'));
    await tester.pump();
    await tester.pump();
    expect(find.textContaining('1. Deal'), findsWidgets);
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    await tester.ensureVisible(find.text('Copy moves'));
    await tester.pump();
    await tester.tap(find.text('Copy moves'));
    await tester.pump();
    expect(_clipboardText, contains('Seed 8'));
    expect(_clipboardText, contains('1. Deal'));
    expect(find.text('Copied moves'), findsOneWidget);
  });

  testWidgets(
    'Spider Settings Debug uses the Spider Game after a Klondike play',
    (tester) async {
      await _pumpApp(tester, settings: MemorySettingsStore(debug: true));
      await tester.tap(find.text('New Game'));
      await tester.pump();
      await tester.tap(find.text('Start'));
      await tester.pump();
      await _openSpiderStart(tester);
      await tester.tap(find.text('New Game'));
      await tester.pump();
      final table = tester.widget<SpiderTable>(find.byType(SpiderTable));
      final seed = table.meta.present.seed;
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.tap(find.text('Settings'));
      await tester.pump();
      expect(find.textContaining('Seed $seed'), findsOneWidget);
      expect(find.textContaining('Draw-one'), findsNothing);
      expect(find.textContaining('1-suit'), findsWidgets);
    },
  );

  testWidgets('Spider Settings Debug does not show a leftover Klondike Game', (
    tester,
  ) async {
    await _pumpApp(tester, settings: MemorySettingsStore(debug: true));
    await tester.tap(find.text('New Game'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await _openSpiderStart(tester);
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.textContaining('Draw-one'), findsNothing);
    expect(find.text('No Game. Deal one, or load a snapshot.'), findsOneWidget);
  });

  testWidgets('Klondike Settings Debug does not show a leftover Spider Game', (
    tester,
  ) async {
    await _pumpApp(
      tester,
      settings: MemorySettingsStore(debug: true, lastVariant: 'spider'),
    );
    await tester.tap(find.text('New Game'));
    await tester.pump();
    await tester.tap(find.text('Start'));
    await tester.pump();
    await tester.tap(find.byKey(const ValueKey('collection-page-0')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Settings'));
    await tester.pump();
    expect(find.textContaining('1-suit'), findsNothing);
    expect(find.text('No Game. Deal one, or load a snapshot.'), findsOneWidget);
  });

  testWidgets(
    'Klondike Settings Debug still uses the Klondike Game after Spider',
    (tester) async {
      await _pumpApp(tester, settings: MemorySettingsStore(debug: true));
      await tester.tap(find.text('New Game'));
      await tester.pump();
      await tester.tap(find.text('Start'));
      await tester.pump();
      final klondikeSeedText = find.textContaining('Seed ');
      await tester.tap(find.text('Settings'));
      await tester.pump();
      expect(find.textContaining('Draw-one'), findsOneWidget);
      final klondikeLine = tester.widget<Text>(klondikeSeedText).data;
      await tester.tap(find.text('Start'));
      await tester.pump();
      await _openSpiderStart(tester);
      await tester.tap(find.text('New Game'));
      await tester.pump();
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('collection-page-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Settings'));
      await tester.pump();
      expect(find.text(klondikeLine!), findsOneWidget);
      expect(find.textContaining('Draw-one'), findsOneWidget);
      expect(find.textContaining('1-suit'), findsNothing);
    },
  );

  testWidgets(
    'Spider Settings Debug still uses the Spider Game after Klondike',
    (tester) async {
      await _pumpApp(
        tester,
        settings: MemorySettingsStore(debug: true, lastVariant: 'spider'),
      );
      await tester.tap(find.text('New Game'));
      await tester.pump();
      final table = tester.widget<SpiderTable>(find.byType(SpiderTable));
      final seed = table.meta.present.seed;
      await tester.tap(find.text('Start'));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('collection-page-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('New Game'));
      await tester.pump();
      await tester.tap(find.text('Start'));
      await tester.pump();
      await _openSpiderStart(tester);
      await tester.tap(find.text('Settings'));
      await tester.pump();
      expect(find.textContaining('Seed $seed'), findsOneWidget);
      expect(find.textContaining('1-suit'), findsWidgets);
      expect(find.textContaining('Draw-one'), findsNothing);
    },
  );
}
