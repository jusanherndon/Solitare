/// Pick a shipped winning-deal seed from a pool.
library;

import 'dart:math';

int pickWinningDealSeedFromPool(List<int> pool, [Random? random]) {
  final rng = random ?? Random();
  if (pool.isEmpty) return rng.nextInt(1 << 31);
  return pool[rng.nextInt(pool.length)];
}
