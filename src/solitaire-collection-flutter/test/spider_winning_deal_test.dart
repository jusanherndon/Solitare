import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/rules.dart';
import 'package:solitaire_collection/spider/winning_deal.dart';
import 'package:solitaire_collection/spider/winning_deal_pool.dart';

void main() {
  test('pickWinningDealSeed draws a random seed from the matching pool', () {
    expect(
      pickWinningDealSeed(SuitCount.one, Random(0)),
      isIn(oneSuitWinningDealSeeds),
    );
    expect(
      pickWinningDealSeed(SuitCount.two, Random(0)),
      isIn(twoSuitWinningDealSeeds),
    );
  });

  test('pickWinningDealSeed is not stuck on the first 1-suit pool seed', () {
    final seeds = {
      for (var i = 0; i < 30; i++)
        pickWinningDealSeed(SuitCount.one, Random(i)),
    };
    expect(seeds, isNot(equals({oneSuitWinningDealSeeds.first})));
    expect(seeds.length, greaterThan(1));
  });

  test(
    '4-suit Winning deal still shuffles a seed while that pool is empty',
    () {
      expect(fourSuitWinningDealSeeds, isEmpty);
      expect(pickWinningDealSeed(SuitCount.four, Random(0)), isNonNegative);
    },
  );
}
