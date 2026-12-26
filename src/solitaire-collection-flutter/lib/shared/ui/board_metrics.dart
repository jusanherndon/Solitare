/// Board sizing — phone fills the screen.
library;

import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

const cardRatio = 1.4;
const refCardW = 64.0;

class Insets {
  const Insets({
    required this.top,
    required this.bottom,
    required this.left,
    required this.right,
  });
  final double top;
  final double bottom;
  final double left;
  final double right;
}

class BoardMetrics {
  const BoardMetrics({
    required this.width,
    required this.height,
    required this.landscape,
    required this.uiScale,
    required this.boardMax,
    required this.gap,
    required this.pad,
    required this.cardW,
    required this.cardH,
    required this.topCardW,
    required this.topCardH,
    required this.fan,
    required this.insets,
    required this.touch,
  });

  final double width;
  final double height;
  final bool landscape;
  final double uiScale;
  final double boardMax;
  final double gap;
  final double pad;
  final double cardW;
  final double cardH;
  final double topCardW;
  final double topCardH;
  final double fan;
  final Insets insets;
  final bool touch;

  BoardMetrics withFan(double fan) => BoardMetrics(
    width: width,
    height: height,
    landscape: landscape,
    uiScale: uiScale,
    boardMax: boardMax,
    gap: gap,
    pad: pad,
    cardW: cardW,
    cardH: cardH,
    topCardW: topCardW,
    topCardH: topCardH,
    fan: fan,
    insets: insets,
    touch: touch,
  );
}

bool coarsePointer() {
  return defaultTargetPlatform == TargetPlatform.android ||
      defaultTargetPlatform == TargetPlatform.iOS;
}

BoardMetrics computeBoardMetrics({
  required Size size,
  required EdgeInsets padding,
  required double fontScale,
  required bool touch,
  int columns = 7,
  int fanSlots = 6,
  double chromeTop = 0,
  double chromeBottom = 0,
  double chromeLeft = 0,
  double chromeRight = 0,
}) {
  final width = size.width;
  final height = size.height;
  final insets = Insets(
    top: padding.top,
    bottom: padding.bottom,
    left: padding.left,
    right: padding.right,
  );
  final landscape = width > height;
  final short = math.min(width, height);

  final fanRatio = landscape ? (touch ? 0.3 : 0.34) : (touch ? 0.45 : 0.36);
  final minCard = touch ? 36.0 : 32.0;
  final maxCard = touch
      ? 128.0
      : math.min(120.0, math.max(92.0, short * 0.1)).roundToDouble();

  final pad = columns >= 10 ? (touch ? 2.0 : 6.0) : (touch ? 6.0 : 12.0);
  final gap = columns >= 10 ? (touch ? 2.0 : 4.0) : (touch ? 4.0 : 8.0);
  final gaps = math.max(0, columns - 1);
  final chromeH =
      insets.top +
      insets.bottom +
      chromeTop +
      chromeBottom +
      8 +
      12 +
      10 +
      (landscape ? 12 : 16) +
      (touch ? 16 : 12);

  final availW = math.max(
    0.0,
    width - insets.left - insets.right - pad * 2 - chromeLeft - chromeRight,
  );
  final availH = math.max(0.0, height - chromeH);

  double fanFor(double w) {
    final inner = math.max(8.0, w - math.max(3.0, w * 0.05) * 2);
    final label = math.min(
      (inner * 0.7).roundToDouble(),
      math.max(11.0, (w * 0.24).roundToDouble()),
    );
    final inset = math.max(3.0, (w * 0.05).roundToDouble());
    final readable = label * 2 + inset + 6;
    return math.max(readable, (w * cardRatio * fanRatio).roundToDouble());
  }

  double heightFor(double w) {
    final h = w * cardRatio;
    return h + h + fanFor(w) * fanSlots;
  }

  var cardW = ((availW - gap * gaps) / columns).floorToDouble();
  cardW = math.min(cardW, maxCard);
  while (cardW > minCard && heightFor(cardW) > availH) {
    cardW -= 1;
  }
  cardW = cardW.clamp(minCard, maxCard);

  final cardH = cardW * cardRatio;
  final maxFan = fanSlots <= 0
      ? fanFor(cardW)
      : ((availH - cardH - cardH) / fanSlots).floorToDouble();
  final fan = math.max(
    8.0,
    math.min(fanFor(cardW), maxFan > 0 ? maxFan : fanFor(cardW)),
  );
  final boardMax = columns * cardW + gaps * gap + pad * 2;
  final chromeScale = math.max(
    0.9,
    math.min(touch ? 1.15 : 1.05, cardW / refCardW),
  );
  final uiScale = chromeScale * fontScale;

  return BoardMetrics(
    width: width,
    height: height,
    landscape: landscape,
    uiScale: uiScale,
    boardMax: boardMax,
    gap: gap,
    pad: pad,
    cardW: cardW,
    cardH: cardH,
    topCardW: cardW,
    topCardH: cardH,
    fan: fan,
    insets: insets,
    touch: touch,
  );
}
