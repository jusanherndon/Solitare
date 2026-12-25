// ignore_for_file: avoid_print

/// Fill shipped Spider winning-deal seed lists by searching for a win.
library;

import 'dart:io';

import 'package:solitaire_collection/spider/hint_bot.dart';
import 'package:solitaire_collection/spider/rules.dart';

const _target = 150;
const _poolPath = 'lib/spider/winning_deal_pool.dart';

void main(List<String> args) {
  final only = args.contains('--one')
      ? SuitCount.one
      : args.contains('--two')
      ? SuitCount.two
      : args.contains('--four')
      ? SuitCount.four
      : null;
  final checkOnly = args.contains('--check');
  final existing = _readExisting();
  final one = [...existing.$1];
  final two = [...existing.$2];
  final four = [...existing.$3];

  if (only == null || only == SuitCount.one) {
    if (checkOnly) {
      _check(SuitCount.one, one);
    } else {
      _fill(SuitCount.one, one);
    }
  }
  if (only == null || only == SuitCount.two) {
    if (checkOnly) {
      _check(SuitCount.two, two);
    } else {
      _fill(SuitCount.two, two);
    }
  }
  if (only == SuitCount.four) {
    if (checkOnly) {
      _check(SuitCount.four, four);
    } else {
      _fill(SuitCount.four, four);
    }
  }
  if (!checkOnly) {
    _write(one, two, four);
  }
}

void _check(SuitCount suitCount, List<int> kept) {
  final label = suitCountLabel(suitCount);
  var drops = 0;
  for (final seed in kept) {
    if (followHints(seed, suitCount: suitCount) != HintBotResult.win) {
      stdout.writeln('$label drop seed=$seed');
      drops++;
    }
  }
  stdout.writeln('$label: ${kept.length - drops}/${kept.length} still win');
}

(List<int>, List<int>, List<int>) _readExisting() {
  final file = File(_poolPath);
  if (!file.existsSync()) return ([], [], []);
  final text = file.readAsStringSync();
  return (
    _parseList(text, 'oneSuitWinningDealSeeds'),
    _parseList(text, 'twoSuitWinningDealSeeds'),
    _parseList(text, 'fourSuitWinningDealSeeds'),
  );
}

List<int> _parseList(String text, String name) {
  final start = text.indexOf('$name = <int>[');
  if (start < 0) return [];
  final open = text.indexOf('[', start);
  final close = text.indexOf('];', open);
  if (open < 0 || close < 0) return [];
  final body = text.substring(open + 1, close);
  return [
    for (final raw in body.split(','))
      if (int.tryParse(raw.trim()) != null) int.parse(raw.trim()),
  ];
}

void _fill(SuitCount suitCount, List<int> kept) {
  final label = suitCountLabel(suitCount);
  kept.removeWhere((seed) {
    final ok = followHints(seed, suitCount: suitCount) == HintBotResult.win;
    if (!ok) stdout.writeln('$label drop seed=$seed');
    return !ok;
  });
  final seen = kept.toSet();
  var seed = kept.isEmpty ? 1 : (kept.reduce((a, b) => a > b ? a : b) + 1);
  var tried = 0;
  stdout.writeln('$label: have ${kept.length}, target $_target');
  while (kept.length < _target) {
    tried++;
    if (followHints(seed, suitCount: suitCount) == HintBotResult.win &&
        seen.add(seed)) {
      kept.add(seed);
      stdout.writeln(
        '$label win ${kept.length}/$_target seed=$seed after $tried tries',
      );
      final existing = _readExisting();
      _write(
        suitCount == SuitCount.one ? kept : existing.$1,
        suitCount == SuitCount.two ? kept : existing.$2,
        suitCount == SuitCount.four ? kept : existing.$3,
      );
    }
    seed++;
    if (tried % 20 == 0) {
      stdout.writeln('$label tried $tried, kept ${kept.length}, seed=$seed');
    }
  }
}

void _write(List<int> one, List<int> two, List<int> four) {
  final buf = StringBuffer()
    ..writeln('/// Openings the Spider hint bot finished. Filled by')
    ..writeln('/// `tool/fill_spider_winning_deals.dart`.')
    ..writeln('library;')
    ..writeln()
    ..writeln('const oneSuitWinningDealSeeds = <int>[');
  for (final seed in one) {
    buf.writeln('  $seed,');
  }
  buf
    ..writeln('];')
    ..writeln()
    ..writeln('const twoSuitWinningDealSeeds = <int>[');
  for (final seed in two) {
    buf.writeln('  $seed,');
  }
  buf
    ..writeln('];')
    ..writeln()
    ..writeln('const fourSuitWinningDealSeeds = <int>[');
  for (final seed in four) {
    buf.writeln('  $seed,');
  }
  buf.writeln('];');
  File(_poolPath).writeAsStringSync(buf.toString());
  stdout.writeln(
    'wrote $_poolPath (${one.length} 1-suit, ${two.length} 2-suit, '
    '${four.length} 4-suit)',
  );
}
