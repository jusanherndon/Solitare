/// PROTOTYPE — pure Klondike rules helpers. No Flutter.
library;

const suits = ['spades', 'hearts', 'diamonds', 'clubs'];

/// Foundation slots left to right when Suit order is on.
const orderedFoundationSuits = ['spades', 'hearts', 'clubs', 'diamonds'];

const rankLabel = {
  1: 'A',
  2: '2',
  3: '3',
  4: '4',
  5: '5',
  6: '6',
  7: '7',
  8: '8',
  9: '9',
  10: '10',
  11: 'J',
  12: 'Q',
  13: 'K',
};

const suitGlyph = {'spades': '♠', 'hearts': '♥', 'diamonds': '♦', 'clubs': '♣'};

class PlayingCard {
  const PlayingCard({
    required this.id,
    required this.suit,
    required this.rank,
    required this.faceUp,
  });

  final String id;
  final String suit;
  final int rank;
  final bool faceUp;

  PlayingCard copyWith({bool? faceUp}) => PlayingCard(
    id: id,
    suit: suit,
    rank: rank,
    faceUp: faceUp ?? this.faceUp,
  );
}

enum PileArea { stock, waste, foundation, tableau }

enum DrawType { drawOne, drawThree }

const _absent = Object();

class PileRef {
  const PileRef._(this.area, this.index);
  const PileRef.stock() : this._(PileArea.stock, 0);
  const PileRef.waste() : this._(PileArea.waste, 0);
  const PileRef.foundation(int index) : this._(PileArea.foundation, index);
  const PileRef.tableau(int index) : this._(PileArea.tableau, index);

  final PileArea area;
  final int index;

  bool sameAs(PileRef other) {
    if (area != other.area) return false;
    if (area == PileArea.foundation || area == PileArea.tableau) {
      return index == other.index;
    }
    return true;
  }

  @override
  bool operator ==(Object other) => other is PileRef && sameAs(other);

  @override
  int get hashCode => Object.hash(area, index);
}

class Selection {
  const Selection({required this.from, required this.cardIndex});
  final PileRef from;
  final int cardIndex;
}

/// Do not Hint the reverse of this play while the card still sits at [onto].
class HintLoopStop {
  const HintLoopStop({
    required this.cardId,
    required this.from,
    required this.onto,
  });

  final String cardId;
  final PileRef from;
  final PileRef onto;

  @override
  bool operator ==(Object other) =>
      other is HintLoopStop &&
      cardId == other.cardId &&
      from == other.from &&
      onto == other.onto;

  @override
  int get hashCode => Object.hash(cardId, from, onto);
}

class GameState {
  const GameState({
    required this.stock,
    required this.waste,
    required this.foundations,
    required this.tableau,
    this.selection,
    this.won = false,
    this.drawType = DrawType.drawOne,
    this.seenFaceUp = const {},
    this.hintLoopStops = const [],
    this.seed,
    this.suitOrderedFoundations = false,
  });

  final List<PlayingCard> stock;
  final List<PlayingCard> waste;
  final List<List<PlayingCard>> foundations;
  final List<List<PlayingCard>> tableau;
  final Selection? selection;
  final bool won;
  final DrawType drawType;
  final Set<String> seenFaceUp;
  final List<HintLoopStop> hintLoopStops;
  final int? seed;
  final bool suitOrderedFoundations;

  GameState copyWith({
    List<PlayingCard>? stock,
    List<PlayingCard>? waste,
    List<List<PlayingCard>>? foundations,
    List<List<PlayingCard>>? tableau,
    Object? selection = _absent,
    bool? won,
    DrawType? drawType,
    Set<String>? seenFaceUp,
    List<HintLoopStop>? hintLoopStops,
    Object? seed = _absent,
    bool? suitOrderedFoundations,
  }) {
    return GameState(
      stock: stock ?? this.stock,
      waste: waste ?? this.waste,
      foundations: foundations ?? this.foundations,
      tableau: tableau ?? this.tableau,
      selection: identical(selection, _absent)
          ? this.selection
          : selection as Selection?,
      won: won ?? this.won,
      drawType: drawType ?? this.drawType,
      seenFaceUp: seenFaceUp ?? this.seenFaceUp,
      hintLoopStops: hintLoopStops ?? this.hintLoopStops,
      seed: identical(seed, _absent) ? this.seed : seed as int?,
      suitOrderedFoundations:
          suitOrderedFoundations ?? this.suitOrderedFoundations,
    );
  }
}

bool isRed(String suit) => suit == 'hearts' || suit == 'diamonds';

bool canStackOnTableau(PlayingCard moving, PlayingCard? target) {
  if (target == null) return moving.rank == 13;
  return isRed(moving.suit) != isRed(target.suit) &&
      moving.rank == target.rank - 1;
}

String? requiredFoundationSuit(GameState state, int index) =>
    state.suitOrderedFoundations ? orderedFoundationSuits[index] : null;

bool canStackOnFoundation(
  PlayingCard moving,
  List<PlayingCard> pile, {
  String? suit,
}) {
  if (pile.isEmpty) {
    if (moving.rank != 1) return false;
    return suit == null || moving.suit == suit;
  }
  final top = pile.last;
  return moving.suit == top.suit && moving.rank == top.rank + 1;
}

bool canStackOnFoundationSlot(GameState state, int index, PlayingCard moving) =>
    canStackOnFoundation(
      moving,
      state.foundations[index],
      suit: requiredFoundationSuit(state, index),
    );

List<PlayingCard> getPile(GameState state, PileRef pile) {
  switch (pile.area) {
    case PileArea.stock:
      return state.stock;
    case PileArea.waste:
      return state.waste;
    case PileArea.foundation:
      return state.foundations[pile.index];
    case PileArea.tableau:
      return state.tableau[pile.index];
  }
}

bool isWin(List<List<PlayingCard>> foundations) =>
    foundations.every((p) => p.length == 13);

bool tableauRunIsLegal(List<PlayingCard> pile, int cardIndex) {
  if (cardIndex < 0 || cardIndex >= pile.length) return false;
  if (!pile[cardIndex].faceUp) return false;
  for (var i = cardIndex; i < pile.length - 1; i++) {
    final a = pile[i];
    final b = pile[i + 1];
    if (!b.faceUp) return false;
    if (!canStackOnTableau(b, a)) return false;
  }
  return true;
}

bool canMoveOnto(List<PlayingCard> moving, PileRef onto, GameState state) {
  if (moving.isEmpty) return false;
  final head = moving.first;
  switch (onto.area) {
    case PileArea.foundation:
      if (moving.length != 1) return false;
      return canStackOnFoundationSlot(state, onto.index, head);
    case PileArea.tableau:
      final pile = state.tableau[onto.index];
      final target = pile.isEmpty ? null : pile.last;
      return canStackOnTableau(head, target);
    case PileArea.stock:
    case PileArea.waste:
      return false;
  }
}

bool hasTableauOrFoundationMove(GameState state) {
  bool consider(List<PlayingCard> moving, PileRef from) {
    for (var i = 0; i < 4; i++) {
      final onto = PileRef.foundation(i);
      if (from.sameAs(onto)) continue;
      if (canMoveOnto(moving, onto, state)) return true;
    }
    for (var i = 0; i < 7; i++) {
      final onto = PileRef.tableau(i);
      if (from.sameAs(onto)) continue;
      if (canMoveOnto(moving, onto, state)) return true;
    }
    return false;
  }

  if (state.waste.isNotEmpty) {
    if (consider([state.waste.last], const PileRef.waste())) return true;
  }
  for (var i = 0; i < 4; i++) {
    final pile = state.foundations[i];
    if (pile.isEmpty) continue;
    if (consider([pile.last], PileRef.foundation(i))) return true;
  }
  for (var i = 0; i < 7; i++) {
    final pile = state.tableau[i];
    for (var idx = 0; idx < pile.length; idx++) {
      if (!tableauRunIsLegal(pile, idx)) continue;
      if (consider(pile.sublist(idx), PileRef.tableau(i))) return true;
    }
  }
  return false;
}

String _cardKey(PlayingCard c) => '${c.suit}-${c.rank}';

/// Face-up table for Hint new/repeat and loss: Waste, Foundations, face-up Tableau.
String faceUpTableKey(GameState state) => [
  [for (final c in state.waste) _cardKey(c)],
  [
    for (final p in state.foundations) [for (final c in p) _cardKey(c)],
  ],
  [
    for (final p in state.tableau)
      [for (final c in p.where((c) => c.faceUp)) _cardKey(c)],
  ],
].toString();

PileRef _remapFoundation(PileRef pile, List<int> oldToNew) {
  if (pile.area != PileArea.foundation) return pile;
  return PileRef.foundation(oldToNew[pile.index]);
}

/// Put each Foundation on its Suit-order slot, or leave piles in place when off.
GameState withSuitOrderedFoundations(GameState state, bool ordered) {
  if (!ordered) {
    return state.suitOrderedFoundations
        ? state.copyWith(suitOrderedFoundations: false)
        : state;
  }
  final old = state.foundations;
  final used = <int>{};
  final next = <List<PlayingCard>>[];
  final oldToNew = List<int>.filled(4, 0);
  for (var slot = 0; slot < 4; slot++) {
    final suit = orderedFoundationSuits[slot];
    var found = -1;
    for (var i = 0; i < 4; i++) {
      if (used.contains(i)) continue;
      if (old[i].isNotEmpty && old[i].first.suit == suit) {
        found = i;
        break;
      }
    }
    if (found < 0) {
      for (var i = 0; i < 4; i++) {
        if (used.contains(i)) continue;
        if (old[i].isEmpty) {
          found = i;
          break;
        }
      }
    }
    if (found < 0) {
      for (var i = 0; i < 4; i++) {
        if (!used.contains(i)) {
          found = i;
          break;
        }
      }
    }
    used.add(found);
    oldToNew[found] = slot;
    next.add(old[found]);
  }
  final selection = state.selection;
  return state.copyWith(
    foundations: next,
    suitOrderedFoundations: true,
    selection: selection == null
        ? null
        : Selection(
            from: _remapFoundation(selection.from, oldToNew),
            cardIndex: selection.cardIndex,
          ),
    hintLoopStops: [
      for (final stop in state.hintLoopStops)
        HintLoopStop(
          cardId: stop.cardId,
          from: _remapFoundation(stop.from, oldToNew),
          onto: _remapFoundation(stop.onto, oldToNew),
        ),
    ],
  );
}
