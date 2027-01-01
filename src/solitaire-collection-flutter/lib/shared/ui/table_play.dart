/// Hint ghost and Finish flight plays shared by portrait and landscape tables.
library;

import '../pile_ref.dart';

const tableFinishFlight = Duration(milliseconds: 650);
const tableFastFinishFlight = Duration(milliseconds: 325);

class TableHintPlay {
  const TableHintPlay({
    required this.from,
    required this.cardIndex,
    required this.onto,
  });

  final PileRef from;
  final int cardIndex;
  final PileRef onto;
}

class TableFinishPlay {
  const TableFinishPlay({
    required this.from,
    required this.onto,
    this.cardIndex,
  });

  final PileRef from;
  final PileRef onto;
  final int? cardIndex;
}
