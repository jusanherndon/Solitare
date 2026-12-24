/// JSON snapshot of an unfinished Spider Game + Undo stack. No selection.
library;

import 'dart:convert';

import 'history.dart';
import 'rules.dart';

Map<String, Object?> _cardJson(PlayingCard c) => {
  'id': c.id,
  'suit': c.suit,
  'rank': c.rank,
  'faceUp': c.faceUp,
};

PlayingCard _card(Map<String, dynamic> j) => PlayingCard(
  id: j['id'] as String,
  suit: j['suit'] as String,
  rank: j['rank'] as int,
  faceUp: j['faceUp'] as bool,
);

SuitCount _suitCount(Object? raw) => switch (raw) {
  'two' => SuitCount.two,
  'four' => SuitCount.four,
  _ => SuitCount.one,
};

Map<String, Object?> _stateJson(GameState s) => {
  'stock': [for (final c in s.stock) _cardJson(c)],
  'tableau': [
    for (final p in s.tableau) [for (final c in p) _cardJson(c)],
  ],
  'completed': [
    for (final p in s.completed) [for (final c in p) _cardJson(c)],
  ],
  'won': s.won,
  'suitCount': s.suitCount.name,
  'seed': s.seed,
  'seenFaceUp': s.seenFaceUp.toList(),
  'hintLoopStops': [for (final stop in s.hintLoopStops) _loopStopJson(stop)],
};

Map<String, Object?> _loopStopJson(HintLoopStop stop) => {
  'cardId': stop.cardId,
  'fromArea': stop.from.area,
  'fromIndex': stop.from.index,
  'ontoArea': stop.onto.area,
  'ontoIndex': stop.onto.index,
};

HintLoopStop _loopStop(Map<String, dynamic> j) => HintLoopStop(
  cardId: j['cardId'] as String,
  from: PileRef(j['fromArea'] as String, j['fromIndex'] as int),
  onto: PileRef(j['ontoArea'] as String, j['ontoIndex'] as int),
);

GameState _state(Map<String, dynamic> j) {
  final state = GameState(
    stock: [
      for (final c in j['stock'] as List<dynamic>)
        _card(c as Map<String, dynamic>),
    ],
    tableau: [
      for (final p in j['tableau'] as List<dynamic>)
        [for (final c in p as List<dynamic>) _card(c as Map<String, dynamic>)],
    ],
    completed: [
      for (final p in (j['completed'] as List<dynamic>? ?? const []))
        [for (final c in p as List<dynamic>) _card(c as Map<String, dynamic>)],
    ],
    won: j['won'] as bool? ?? false,
    suitCount: _suitCount(j['suitCount']),
    seed: j['seed'] as int?,
    seenFaceUp: {
      for (final k in (j['seenFaceUp'] as List<dynamic>? ?? const []))
        k as String,
    },
    hintLoopStops: [
      for (final s in (j['hintLoopStops'] as List<dynamic>? ?? const []))
        _loopStop(s as Map<String, dynamic>),
    ],
  );
  if (state.seenFaceUp.isNotEmpty) return state;
  return state.copyWith(seenFaceUp: {faceUpTableKey(state)});
}

String encodeMeta(GameMeta meta) => jsonEncode({
  'present': _stateJson(meta.present),
  'past': [for (final s in meta.past) _stateJson(s)],
  'finishContinued': meta.finishContinued,
});

GameMeta decodeMeta(String raw) {
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return GameMeta(
    present: _state(j['present'] as Map<String, dynamic>),
    past: [
      for (final s in j['past'] as List<dynamic>)
        _state(s as Map<String, dynamic>),
    ],
    finishContinued: j['finishContinued'] as bool? ?? false,
  );
}
