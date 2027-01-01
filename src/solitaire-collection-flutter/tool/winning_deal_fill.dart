// ignore_for_file: avoid_print

/// Shared winning-deal pool parse, check, and fill helpers.
library;

import 'dart:io';

const winningDealPoolTarget = 150;

List<int> parseWinningDealList(String text, String name) {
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

String readWinningDealPool(String path) {
  final file = File(path);
  if (!file.existsSync()) return '';
  return file.readAsStringSync();
}

void checkWinningDealPool({
  required String label,
  required List<int> kept,
  required bool Function(int seed) wins,
}) {
  var drops = 0;
  for (final seed in kept) {
    if (!wins(seed)) {
      stdout.writeln('$label drop seed=$seed');
      drops++;
    }
  }
  stdout.writeln('$label: ${kept.length - drops}/${kept.length} still win');
}

void fillWinningDealPool({
  required String label,
  required List<int> kept,
  required bool Function(int seed) wins,
  int target = winningDealPoolTarget,
  int progressEvery = 200,
  void Function(List<int> kept)? onWin,
}) {
  kept.removeWhere((seed) {
    final ok = wins(seed);
    if (!ok) stdout.writeln('$label drop seed=$seed');
    return !ok;
  });
  final seen = kept.toSet();
  var seed = kept.isEmpty ? 1 : (kept.reduce((a, b) => a > b ? a : b) + 1);
  var tried = 0;
  stdout.writeln('$label: have ${kept.length}, target $target');
  while (kept.length < target) {
    tried++;
    if (wins(seed) && seen.add(seed)) {
      kept.add(seed);
      stdout.writeln(
        '$label win ${kept.length}/$target seed=$seed after $tried tries',
      );
      onWin?.call(kept);
    }
    seed++;
    if (tried % progressEvery == 0) {
      stdout.writeln('$label tried $tried, kept ${kept.length}, seed=$seed');
    }
  }
}

void writeWinningDealPoolFile({
  required String path,
  required String comment,
  required String filledBy,
  required List<({String name, List<int> seeds})> pools,
  required String summary,
}) {
  final buf = StringBuffer()
    ..writeln(comment)
    ..writeln('/// `$filledBy`.')
    ..writeln('library;');
  for (final pool in pools) {
    buf
      ..writeln()
      ..writeln('const ${pool.name} = <int>[');
    for (final seed in pool.seeds) {
      buf.writeln('  $seed,');
    }
    buf.writeln('];');
  }
  File(path).writeAsStringSync(buf.toString());
  stdout.writeln('wrote $path ($summary)');
}
