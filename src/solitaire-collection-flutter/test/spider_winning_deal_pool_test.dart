import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/spider/hint_bot.dart';
import 'package:solitaire_collection/spider/rules.dart';
import 'package:solitaire_collection/spider/winning_deal_pool.dart';

void main() {
  test('1-suit pool is 100–200 unique seeds', () {
    expect(oneSuitWinningDealSeeds, hasLength(inInclusiveRange(100, 200)));
    expect(
      oneSuitWinningDealSeeds.toSet(),
      hasLength(oneSuitWinningDealSeeds.length),
    );
  });

  test('2-suit pool is 100–200 unique seeds, separate from 1-suit', () {
    expect(twoSuitWinningDealSeeds, hasLength(inInclusiveRange(100, 200)));
    expect(
      twoSuitWinningDealSeeds.toSet(),
      hasLength(twoSuitWinningDealSeeds.length),
    );
    expect(
      twoSuitWinningDealSeeds,
      isNot(orderedEquals(oneSuitWinningDealSeeds)),
    );
  });

  test('hint bot still wins every 1-suit pool seed', () {
    for (final seed in oneSuitWinningDealSeeds) {
      expect(
        followHints(seed, suitCount: SuitCount.one),
        HintBotResult.win,
        reason: '1-suit seed $seed',
      );
    }
  });

  test('hint bot still wins every 2-suit pool seed', () {
    for (final seed in twoSuitWinningDealSeeds) {
      expect(
        followHints(seed, suitCount: SuitCount.two),
        HintBotResult.win,
        reason: '2-suit seed $seed',
      );
    }
  });
}
