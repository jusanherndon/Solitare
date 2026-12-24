/// Collection registry entry. Play rules stay in the Variant adapter.
library;

import 'package:flutter/widgets.dart';

class VariantInfo {
  const VariantInfo({
    required this.id,
    required this.title,
    required this.felt,
    required this.playable,
  });

  final String id;
  final String title;
  final Color felt;
  final bool playable;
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
  ),
  VariantInfo(
    id: spiderVariantId,
    title: 'Spider',
    felt: spiderFelt,
    playable: false,
  ),
];

VariantInfo variantById(String id) =>
    collectionVariants.firstWhere((variant) => variant.id == id);
