/// Debug move log from the Undo stack. No Flutter.
library;

import 'deal.dart';
import 'hint.dart';
import 'history.dart';
import 'rules.dart';

String? debugLastMove(GameMeta meta) {
  if (meta.past.isEmpty) return null;
  return '${meta.past.length}. ${_describeMove(meta.past.last, meta.present)}';
}

String debugMoveLog(GameMeta meta) {
  final header = debugGameLine(meta.present, undos: meta.past.length);
  final states = [...meta.past, meta.present];
  if (states.length < 2) {
    return '$header\n(no moves yet)';
  }
  final lines = <String>[header];
  for (var i = 1; i < states.length; i++) {
    lines.add('$i. ${_describeMove(states[i - 1], states[i])}');
  }
  return lines.join('\n');
}

String _cardLabel(PlayingCard card) {
  final rank = rankLabel[card.rank] ?? '${card.rank}';
  final suit = suitGlyph[card.suit] ?? card.suit;
  return '$rank$suit';
}

String _pileLabel(PileRef pile) => 'Tableau ${pile.index + 1}';

Map<String, PileRef> _homes(GameState state) {
  final homes = <String, PileRef>{};
  for (final c in state.stock) {
    homes[c.id] = const PileRef.stock();
  }
  for (var i = 0; i < state.tableau.length; i++) {
    for (final c in state.tableau[i]) {
      homes[c.id] = PileRef.tableau(i);
    }
  }
  for (var i = 0; i < state.completed.length; i++) {
    for (final c in state.completed[i]) {
      homes[c.id] = PileRef(PileArea.completed, i);
    }
  }
  return homes;
}

String _tag(GameState before, HintPlay play) {
  if (hintCycle(before).contains(play)) return 'Hint';
  return 'not Hint';
}

int? _tableauIndexOf(GameState state, String cardId) {
  for (var i = 0; i < state.tableau.length; i++) {
    if (state.tableau[i].any((c) => c.id == cardId)) return i;
  }
  return null;
}

int? _completedDest(GameState before, GameState after, int from) {
  if (after.completed.length <= before.completed.length) return null;
  final runIds = {for (final c in after.completed.last) c.id};
  var dest = -1;
  var destHits = 0;
  for (var i = 0; i < before.tableau.length; i++) {
    if (i == from) continue;
    final hits = before.tableau[i].where((c) => runIds.contains(c.id)).length;
    if (hits > destHits) {
      destHits = hits;
      dest = i;
    }
  }
  if (dest >= 0) return dest;
  for (var i = 0; i < before.tableau.length; i++) {
    if (i == from) continue;
    if (before.tableau[i].isEmpty) return i;
  }
  return null;
}

String _describeMove(GameState before, GameState after) {
  if (after.stock.length < before.stock.length) return 'Deal';

  final afterHomes = _homes(after);
  PlayingCard? head;
  var fromIndex = -1;
  var cardIndex = -1;
  for (var col = 0; col < before.tableau.length; col++) {
    final pile = before.tableau[col];
    for (var i = 0; i < pile.length; i++) {
      final card = pile[i];
      final onto = afterHomes[card.id];
      if (onto == null) continue;
      if (onto.area == PileArea.tableau && onto.index == col) continue;
      if (onto.area == PileArea.stock) continue;
      head = card;
      fromIndex = col;
      cardIndex = i;
      break;
    }
    if (head != null) break;
  }
  if (head == null || fromIndex < 0) return 'Move';

  var destIndex = _tableauIndexOf(after, head.id);
  destIndex ??= _completedDest(before, after, fromIndex);
  if (destIndex == null) return 'Move';

  final from = PileRef.tableau(fromIndex);
  final onto = PileRef.tableau(destIndex);
  final play = HintPlay(from: from, cardIndex: cardIndex, onto: onto);
  final empty = before.tableau[destIndex].isEmpty;
  final dest = empty ? '${_pileLabel(onto)} empty' : _pileLabel(onto);
  return '${_cardLabel(head)} ${_pileLabel(from)} → $dest (${_tag(before, play)})';
}
