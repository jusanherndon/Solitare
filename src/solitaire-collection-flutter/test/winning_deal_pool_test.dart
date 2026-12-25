import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/klondike/winning_deal_pool.dart';

void main() {
  test('draw-one pool is 100–200 unique seeds', () {
    expect(drawOneWinningDealSeeds, hasLength(inInclusiveRange(100, 200)));
    expect(
      drawOneWinningDealSeeds.toSet(),
      hasLength(drawOneWinningDealSeeds.length),
    );
  });

  test('draw-three pool is 100–200 unique seeds, separate from draw-one', () {
    expect(drawThreeWinningDealSeeds, hasLength(inInclusiveRange(100, 200)));
    expect(
      drawThreeWinningDealSeeds.toSet(),
      hasLength(drawThreeWinningDealSeeds.length),
    );
    expect(
      drawThreeWinningDealSeeds,
      isNot(orderedEquals(drawOneWinningDealSeeds)),
    );
  });
}
