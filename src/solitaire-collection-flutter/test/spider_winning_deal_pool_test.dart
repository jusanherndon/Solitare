import 'package:flutter_test/flutter_test.dart';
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
}
