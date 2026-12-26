import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/klondike/resume_store.dart';
import 'package:solitaire_collection/main.dart';
import 'package:solitaire_collection/shared/settings_store.dart';

String? clipboardText;

void mockClipboard(WidgetTester tester, [String? text]) {
  clipboardText = text;
  tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
    SystemChannels.platform,
    (call) async {
      switch (call.method) {
        case 'Clipboard.setData':
          final args = call.arguments as Map<dynamic, dynamic>?;
          clipboardText = args?['text'] as String?;
          return null;
        case 'Clipboard.getData':
          return <String, dynamic>{'text': clipboardText};
        case 'Clipboard.hasStrings':
          return clipboardText != null && clipboardText!.isNotEmpty;
      }
      return null;
    },
  );
}

Future<void> pumpApp(
  WidgetTester tester, {
  MemoryResumeStore? store,
  MemorySettingsStore? settings,
  Random? winningDealRandom,
}) async {
  await tester.pumpWidget(
    SolitaireCollectionApp(
      store: store ?? MemoryResumeStore(),
      settings: settings ?? MemorySettingsStore(),
      openUrl: (_) async {},
      winningDealRandom: winningDealRandom,
    ),
  );
  await tester.pump();
}

Future<void> openSpiderStart(WidgetTester tester) async {
  await tester.tap(find.byKey(const ValueKey('collection-page-1')));
  await tester.pumpAndSettle();
}
