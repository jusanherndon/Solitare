/// Pick a shipped Spider **winning deal** seed for the Settings suit count.
///
/// 1-suit and 2-suit use pools the hint bot finished. 4-suit still shuffles
/// from a seed until a 4-suit pool ships.
library;

import 'dart:math';

import 'rules.dart';
import 'winning_deal_pool.dart';

List<int> winningDealSeeds(SuitCount suitCount) => switch (suitCount) {
  SuitCount.one => oneSuitWinningDealSeeds,
  SuitCount.two => twoSuitWinningDealSeeds,
  SuitCount.four => fourSuitWinningDealSeeds,
};

int pickWinningDealSeed(SuitCount suitCount, [Random? random]) {
  final rng = random ?? Random();
  final pool = winningDealSeeds(suitCount);
  if (pool.isEmpty) return rng.nextInt(1 << 31);
  return pool[rng.nextInt(pool.length)];
}
