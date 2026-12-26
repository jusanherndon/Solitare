/// JSON snapshot of an unfinished Spider Game + Undo stack. No selection.
library;

import '../shared/snapshot.dart';
import 'history.dart';
import 'rules.dart';

SuitCount _suitCount(Object? raw) => switch (raw) {
  'two' => SuitCount.two,
  'four' => SuitCount.four,
  _ => SuitCount.one,
};

Map<String, Object?> _stateJson(GameState s) => {
  'stock': cardsJson(s.stock),
  'tableau': [for (final p in s.tableau) cardsJson(p)],
  'completed': [for (final p in s.completed) cardsJson(p)],
  'won': s.won,
  'suitCount': s.suitCount.name,
  'seed': s.seed,
  'seenFaceUp': s.seenFaceUp.toList(),
  'hintLoopStops': [for (final stop in s.hintLoopStops) loopStopJson(stop)],
};

PileRef _pileRef(String area, int index) => PileRef(area, index);

GameState _state(Map<String, dynamic> j) {
  final state = GameState(
    stock: cardsFromJson(j['stock'] as List<dynamic>),
    tableau: pilesFromJson(j['tableau'] as List<dynamic>),
    completed: pilesFromJson(j['completed'] as List<dynamic>? ?? const []),
    won: j['won'] as bool? ?? false,
    suitCount: _suitCount(j['suitCount']),
    seed: j['seed'] as int?,
    seenFaceUp: seenFaceUpFromJson(j['seenFaceUp']),
    hintLoopStops: loopStopsFromJson(j['hintLoopStops'], pileRef: _pileRef),
  );
  if (state.seenFaceUp.isNotEmpty) return state;
  return state.copyWith(seenFaceUp: {faceUpTableKey(state)});
}

String encodeMeta(GameMeta meta) => encodeGameMeta(
  present: _stateJson(meta.present),
  past: [for (final s in meta.past) _stateJson(s)],
  finishContinued: meta.finishContinued,
);

GameMeta decodeMeta(String raw) {
  final decoded = decodeGameMeta(raw);
  return GameMeta(
    present: _state(decoded.present),
    past: [for (final s in decoded.past) _state(s as Map<String, dynamic>)],
    finishContinued: decoded.finishContinued,
  );
}
