/// Klondike Variant adapter: deal, Hint, Finish, Loss, winning deals, Resume.
library;

import 'dart:math';

import 'codec.dart';
import 'finish.dart' as finish;
import 'hint.dart';
import 'history.dart';
import 'loss.dart' as loss;
import 'rules.dart';
import 'winning_deal.dart';
import '../shared/variant.dart';

class KlondikeAdapter {
  const KlondikeAdapter();

  String get id => klondikeVariantId;

  GameMeta deal({
    required int seed,
    required DrawType drawType,
    required bool suitOrderedFoundations,
  }) => initMeta(
    seed: seed,
    drawType: drawType,
    suitOrderedFoundations: suitOrderedFoundations,
  );

  GameMeta reduce(GameMeta meta, MetaAction action) => reduceMeta(meta, action);

  bool won(GameState state) => state.won;

  bool canFinish(GameState state) => finish.canFinish(state);

  bool isLoss(GameState state) => loss.isLoss(state);

  List<HintPlay> hints(GameState state) => hintCycle(state);

  int winningDealSeed(DrawType drawType, [Random? random]) =>
      pickWinningDealSeed(drawType, random);

  String encode(GameMeta meta) => encodeMeta(meta);

  GameMeta decode(String raw) => decodeMeta(raw);

  GameMeta applySuitOrder(GameMeta meta, bool ordered) =>
      applySuitOrderedFoundations(meta, ordered);
}
