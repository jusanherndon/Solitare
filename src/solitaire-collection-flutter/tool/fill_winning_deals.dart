// ignore_for_file: avoid_print

/// Fill shipped winning-deal seed lists by following Hint.
library;

import 'package:solitaire_collection/klondike/hint_bot.dart';
import 'package:solitaire_collection/klondike/rules.dart';

import 'winning_deal_fill.dart';

const _poolPath = 'lib/klondike/winning_deal_pool.dart';

void main(List<String> args) {
  final only = args.contains('--three')
      ? DrawType.drawThree
      : args.contains('--one')
      ? DrawType.drawOne
      : null;
  final checkOnly = args.contains('--check');
  final existing = _readExisting();
  final one = [...existing.$1];
  final three = [...existing.$2];

  if (only == null || only == DrawType.drawOne) {
    if (checkOnly) {
      _check(DrawType.drawOne, one);
    } else {
      _fill(DrawType.drawOne, one);
    }
  }
  if (only == null || only == DrawType.drawThree) {
    if (checkOnly) {
      _check(DrawType.drawThree, three);
    } else {
      _fill(DrawType.drawThree, three);
    }
  }
  if (!checkOnly) {
    _write(one, three);
  }
}

void _check(DrawType drawType, List<int> kept) {
  checkWinningDealPool(
    label: drawType == DrawType.drawOne ? 'draw-one' : 'draw-three',
    kept: kept,
    wins: (seed) => followHints(seed, drawType: drawType) == HintBotResult.win,
  );
}

(List<int>, List<int>) _readExisting() {
  final text = readWinningDealPool(_poolPath);
  if (text.isEmpty) return ([], []);
  return (
    parseWinningDealList(text, 'drawOneWinningDealSeeds'),
    parseWinningDealList(text, 'drawThreeWinningDealSeeds'),
  );
}

void _fill(DrawType drawType, List<int> kept) {
  fillWinningDealPool(
    label: drawType == DrawType.drawOne ? 'draw-one' : 'draw-three',
    kept: kept,
    wins: (seed) => followHints(seed, drawType: drawType) == HintBotResult.win,
  );
}

void _write(List<int> one, List<int> three) {
  writeWinningDealPoolFile(
    path: _poolPath,
    comment: '/// Openings the hint-follow bot finished. Filled by',
    filledBy: 'tool/fill_winning_deals.dart',
    pools: [
      (name: 'drawOneWinningDealSeeds', seeds: one),
      (name: 'drawThreeWinningDealSeeds', seeds: three),
    ],
    summary: '${one.length} draw-one, ${three.length} draw-three',
  );
}
