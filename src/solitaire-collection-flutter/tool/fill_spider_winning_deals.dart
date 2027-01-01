// ignore_for_file: avoid_print

/// Fill shipped Spider winning-deal seed lists by searching for a win.
library;

import 'package:solitaire_collection/spider/hint_bot.dart';
import 'package:solitaire_collection/spider/rules.dart';

import 'winning_deal_fill.dart';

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
      _fill(SuitCount.one, one, two, four);
    }
  }
  if (only == null || only == SuitCount.two) {
    if (checkOnly) {
      _check(SuitCount.two, two);
    } else {
      _fill(SuitCount.two, one, two, four);
    }
  }
  if (only == SuitCount.four) {
    if (checkOnly) {
      _check(SuitCount.four, four);
    } else {
      _fill(SuitCount.four, one, two, four);
    }
  }
  if (!checkOnly) {
    _write(one, two, four);
  }
}

void _check(SuitCount suitCount, List<int> kept) {
  checkWinningDealPool(
    label: suitCountLabel(suitCount),
    kept: kept,
    wins: (seed) =>
        followHints(seed, suitCount: suitCount) == HintBotResult.win,
  );
}

(List<int>, List<int>, List<int>) _readExisting() {
  final text = readWinningDealPool(_poolPath);
  if (text.isEmpty) return ([], [], []);
  return (
    parseWinningDealList(text, 'oneSuitWinningDealSeeds'),
    parseWinningDealList(text, 'twoSuitWinningDealSeeds'),
    parseWinningDealList(text, 'fourSuitWinningDealSeeds'),
  );
}

void _fill(SuitCount suitCount, List<int> one, List<int> two, List<int> four) {
  final kept = switch (suitCount) {
    SuitCount.one => one,
    SuitCount.two => two,
    SuitCount.four => four,
  };
  fillWinningDealPool(
    label: suitCountLabel(suitCount),
    kept: kept,
    progressEvery: 20,
    wins: (seed) =>
        followHints(seed, suitCount: suitCount) == HintBotResult.win,
    onWin: (_) {
      final existing = _readExisting();
      _write(
        suitCount == SuitCount.one ? kept : existing.$1,
        suitCount == SuitCount.two ? kept : existing.$2,
        suitCount == SuitCount.four ? kept : existing.$3,
      );
    },
  );
}

void _write(List<int> one, List<int> two, List<int> four) {
  writeWinningDealPoolFile(
    path: _poolPath,
    comment: '/// Openings the Spider hint bot finished. Filled by',
    filledBy: 'tool/fill_spider_winning_deals.dart',
    pools: [
      (name: 'oneSuitWinningDealSeeds', seeds: one),
      (name: 'twoSuitWinningDealSeeds', seeds: two),
      (name: 'fourSuitWinningDealSeeds', seeds: four),
    ],
    summary:
        '${one.length} 1-suit, ${two.length} 2-suit, ${four.length} 4-suit',
  );
}
