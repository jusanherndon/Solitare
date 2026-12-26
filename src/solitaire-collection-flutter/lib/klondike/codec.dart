/// JSON snapshot of an unfinished Game + Undo stack. No selection.
library;

import '../shared/snapshot.dart';
import 'history.dart';
import 'rules.dart';

Map<String, Object?> _stateJson(GameState s) => {
  'stock': cardsJson(s.stock),
  'waste': cardsJson(s.waste),
  'foundations': [for (final p in s.foundations) cardsJson(p)],
  'tableau': [for (final p in s.tableau) cardsJson(p)],
  'won': s.won,
  'drawType': s.drawType.name,
  'seenFaceUp': s.seenFaceUp.toList(),
  'hintLoopStops': [for (final stop in s.hintLoopStops) loopStopJson(stop)],
  'seed': s.seed,
  'suitOrderedFoundations': s.suitOrderedFoundations,
};

PileRef _pileRef(String area, int index) {
  switch (area) {
    case 'stock':
      return const PileRef.stock();
    case 'waste':
      return const PileRef.waste();
    case 'foundation':
      return PileRef.foundation(index);
    case 'tableau':
      return PileRef.tableau(index);
    default:
      return const PileRef.waste();
  }
}

GameState _state(Map<String, dynamic> j) => GameState(
  stock: cardsFromJson(j['stock'] as List<dynamic>),
  waste: cardsFromJson(j['waste'] as List<dynamic>),
  foundations: pilesFromJson(j['foundations'] as List<dynamic>),
  tableau: pilesFromJson(j['tableau'] as List<dynamic>),
  won: j['won'] as bool? ?? false,
  drawType: j['drawType'] == 'drawThree'
      ? DrawType.drawThree
      : DrawType.drawOne,
  seenFaceUp: seenFaceUpFromJson(j['seenFaceUp']),
  hintLoopStops: loopStopsFromJson(j['hintLoopStops'], pileRef: _pileRef),
  seed: j['seed'] as int?,
  suitOrderedFoundations: j['suitOrderedFoundations'] == true,
);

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
