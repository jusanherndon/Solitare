/// Undo stack around a Variant reducer. Selection-only changes are skipped.
library;

import 'pile_ref.dart';
import 'play.dart';

class GameMeta<S> {
  const GameMeta({
    required this.present,
    required this.past,
    this.finishContinued = false,
  });
  final S present;
  final List<S> past;
  final bool finishContinued;

  GameMeta<S> copyWith({S? present, List<S>? past, bool? finishContinued}) =>
      GameMeta<S>(
        present: present ?? this.present,
        past: past ?? this.past,
        finishContinued: finishContinued ?? this.finishContinued,
      );
}

GameMeta<S> undoGameMeta<S>(GameMeta<S> meta, {required bool won}) {
  if (won || meta.past.isEmpty) return meta;
  final past = [...meta.past];
  final present = past.removeLast();
  return meta.copyWith(present: present, past: past);
}

GameMeta<S> recordGameMove<S>({
  required GameMeta<S> meta,
  required S next,
  required String Function(S state) boardKey,
  required S Function(S next) recorded,
}) {
  if (boardKey(next) == boardKey(meta.present)) {
    return identical(next, meta.present) ? meta : meta.copyWith(present: next);
  }
  return meta.copyWith(
    present: recorded(next),
    past: [...meta.past, meta.present],
  );
}

S recordHintMeta<S>({
  required S before,
  required S next,
  required Set<String> seenFaceUp,
  required List<HintLoopStop> previousStops,
  required Map<String, PileRef> beforeHomes,
  required Map<String, PileRef> afterHomes,
  required String faceUpTableKey,
  required S Function(
    S state, {
    required Set<String> seenFaceUp,
    required List<HintLoopStop> hintLoopStops,
  })
  attach,
}) => attach(
  next,
  seenFaceUp: {...seenFaceUp, faceUpTableKey},
  hintLoopStops: nextHintLoopStops(
    previous: previousStops,
    beforeHomes: beforeHomes,
    afterHomes: afterHomes,
  ),
);
