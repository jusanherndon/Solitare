/// JSON helpers for Resume snapshots. Variant codecs own pile layout.
library;

import 'dart:convert';

import 'cards.dart';
import 'pile_ref.dart';
import 'play.dart';

Map<String, Object?> cardJson(PlayingCard c) => {
  'id': c.id,
  'suit': c.suit,
  'rank': c.rank,
  'faceUp': c.faceUp,
};

PlayingCard cardFromJson(Map<String, dynamic> j) => PlayingCard(
  id: j['id'] as String,
  suit: j['suit'] as String,
  rank: j['rank'] as int,
  faceUp: j['faceUp'] as bool,
);

List<Map<String, Object?>> cardsJson(List<PlayingCard> cards) => [
  for (final c in cards) cardJson(c),
];

List<PlayingCard> cardsFromJson(List<dynamic> raw) => [
  for (final c in raw) cardFromJson(c as Map<String, dynamic>),
];

List<List<PlayingCard>> pilesFromJson(List<dynamic> raw) => [
  for (final p in raw) cardsFromJson(p as List<dynamic>),
];

Map<String, Object?> loopStopJson(HintLoopStop stop) => {
  'cardId': stop.cardId,
  'fromArea': stop.from.area,
  'fromIndex': stop.from.index,
  'ontoArea': stop.onto.area,
  'ontoIndex': stop.onto.index,
};

HintLoopStop loopStopFromJson(
  Map<String, dynamic> j, {
  required PileRef Function(String area, int index) pileRef,
}) => HintLoopStop(
  cardId: j['cardId'] as String,
  from: pileRef(j['fromArea'] as String, j['fromIndex'] as int),
  onto: pileRef(j['ontoArea'] as String, j['ontoIndex'] as int),
);

List<HintLoopStop> loopStopsFromJson(
  Object? raw, {
  required PileRef Function(String area, int index) pileRef,
}) => [
  for (final s in (raw as List<dynamic>? ?? const []))
    loopStopFromJson(s as Map<String, dynamic>, pileRef: pileRef),
];

Set<String> seenFaceUpFromJson(Object? raw) => {
  for (final k in (raw as List<dynamic>? ?? const [])) k as String,
};

String encodeGameMeta({
  required Map<String, Object?> present,
  required List<Map<String, Object?>> past,
  required bool finishContinued,
}) => jsonEncode({
  'present': present,
  'past': past,
  'finishContinued': finishContinued,
});

({Map<String, dynamic> present, List<dynamic> past, bool finishContinued})
decodeGameMeta(String raw) {
  final j = jsonDecode(raw) as Map<String, dynamic>;
  return (
    present: j['present'] as Map<String, dynamic>,
    past: j['past'] as List<dynamic>,
    finishContinued: j['finishContinued'] as bool? ?? false,
  );
}
