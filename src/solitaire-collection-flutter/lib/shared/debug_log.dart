/// Debug move-log envelope. Variant logs describe each play.
library;

import 'cards.dart';

String cardLabel(PlayingCard card) {
  final rank = rankLabel[card.rank] ?? '${card.rank}';
  final suit = suitGlyph[card.suit] ?? card.suit;
  return '$rank$suit';
}

String formatDebugGameLine({
  int? seed,
  required String typeLabel,
  int undos = 0,
}) {
  final seedPart = seed == null ? 'Seed unknown' : 'Seed $seed';
  return '$seedPart · $typeLabel · Undo $undos';
}

String? debugLastMoveLine<S>({
  required List<S> past,
  required S present,
  required String Function(S before, S after) describeMove,
}) {
  if (past.isEmpty) return null;
  return '${past.length}. ${describeMove(past.last, present)}';
}

String debugMoveLogFromStates<S>({
  required String header,
  required List<S> past,
  required S present,
  required String Function(S before, S after) describeMove,
}) {
  final states = [...past, present];
  if (states.length < 2) {
    return '$header\n(no moves yet)';
  }
  final lines = <String>[header];
  for (var i = 1; i < states.length; i++) {
    lines.add('$i. ${describeMove(states[i - 1], states[i])}');
  }
  return lines.join('\n');
}
