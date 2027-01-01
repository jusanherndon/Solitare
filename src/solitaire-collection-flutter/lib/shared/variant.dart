/// Collection registry entry. Play rules stay in the Variant adapter.
library;

import 'package:flutter/widgets.dart';

enum VariantOrientation { portrait, landscape }

class VariantInfo {
  const VariantInfo({
    required this.id,
    required this.title,
    required this.felt,
    required this.playable,
    required this.orientation,
  });

  final String id;
  final String title;
  final Color felt;
  final bool playable;
  final VariantOrientation orientation;
}

const klondikeVariantId = 'klondike';
const spiderVariantId = 'spider';

const klondikeFelt = Color(0xFF1F6B45);
const spiderFelt = Color(0xFF1A4558);

const collectionVariants = [
  VariantInfo(
    id: klondikeVariantId,
    title: 'Klondike',
    felt: klondikeFelt,
    playable: true,
    orientation: VariantOrientation.portrait,
  ),
  VariantInfo(
    id: spiderVariantId,
    title: 'Spider',
    felt: spiderFelt,
    playable: true,
    orientation: VariantOrientation.landscape,
  ),
];

VariantInfo variantById(String id) =>
    collectionVariants.firstWhere((variant) => variant.id == id);
