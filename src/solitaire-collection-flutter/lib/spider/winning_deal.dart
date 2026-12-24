/// Pick a Spider **winning deal** seed for the Settings suit count.
///
/// Pools are filled after a solver pass. Until then New Game and Winning deal
/// both shuffle from a seed; Winning deal still uses this entry so the start
/// page can call one function.
library;

import 'dart:math';

import 'rules.dart';

int pickWinningDealSeed(SuitCount suitCount, [Random? random]) {
  final rng = random ?? Random();
  return rng.nextInt(1 << 31);
}
