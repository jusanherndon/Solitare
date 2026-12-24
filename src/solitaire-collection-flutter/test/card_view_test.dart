import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:solitaire_collection/shared/cards.dart';
import 'package:solitaire_collection/shared/ui/card_view.dart';

void main() {
  testWidgets('card face type stays put when the system text scaler grows', (
    tester,
  ) async {
    const card = PlayingCard(
      id: 'hearts-1',
      suit: 'hearts',
      rank: 1,
      faceUp: true,
    );

    Future<Size> rankSize(double scale) async {
      await tester.pumpWidget(
        MediaQuery(
          data: MediaQueryData(
            size: const Size(400, 800),
            textScaler: TextScaler.linear(scale),
          ),
          child: const Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: CardView(card: card, size: CardSize(52, 73)),
            ),
          ),
        ),
      );
      return tester.getSize(find.text('A'));
    }

    final atDefault = await rankSize(1);
    final atDouble = await rankSize(2);
    expect(atDouble, atDefault);
  });

  testWidgets('narrow Spider cards draw larger suit pips than Klondike cards', (
    tester,
  ) async {
    const card = PlayingCard(
      id: 'hearts-1',
      suit: 'hearts',
      rank: 1,
      faceUp: true,
    );

    Future<List<double>> suitSizes(CardSize size) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(size: Size(400, 800)),
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Center(
              child: CardView(card: card, size: size),
            ),
          ),
        ),
      );
      final sizes =
          tester
              .widgetList<Text>(find.text('♥'))
              .map((text) => text.style!.fontSize!)
              .toList()
            ..sort();
      expect(sizes, hasLength(2));
      return sizes;
    }

    final spider = await suitSizes(const CardSize(38, 53));
    final klondike = await suitSizes(const CardSize(52, 73));
    expect(spider[0], greaterThan(11));
    expect(spider[1], greaterThan(16));
    expect(klondike[0], 11);
    expect(klondike[1], 20);
  });
}
