/// Spider Variant adapter: deal, Hint, Loss, Resume.
library;

import 'codec.dart';
import 'finish.dart' as finish;
import 'hint.dart';
import 'history.dart';
import 'loss.dart' as loss;
import 'rules.dart';
import '../shared/variant.dart';

class SpiderAdapter {
  const SpiderAdapter();

  String get id => spiderVariantId;

  GameMeta deal({required int seed, required SuitCount suitCount}) =>
      initMeta(seed: seed, suitCount: suitCount);

  GameMeta reduce(GameMeta meta, MetaAction action) => reduceMeta(meta, action);

  bool won(GameState state) => state.won;

  bool canFinish(GameState state) => finish.canFinish(state);

  bool isLoss(GameState state) => loss.isLoss(state);

  List<HintPlay> hints(GameState state) => hintCycle(state);

  String encode(GameMeta meta) => encodeMeta(meta);

  GameMeta decode(String raw) => decodeMeta(raw);
}
