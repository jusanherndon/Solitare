/// Spider rules.
library;

import '../shared/cards.dart';
import '../shared/pile_ref.dart';

export '../shared/cards.dart';
export '../shared/pile_ref.dart';

/// Spider pile areas. Shared [PileRef.area] stores these strings.
abstract final class PileArea {
  static const stock = 'stock';
  static const tableau = 'tableau';
  static const completed = 'completed';
}

enum SuitCount { one, two, four }

const spiderTableauCount = 10;
const spiderCompletedCount = 8;
const spiderDealSize = 10;

const _absent = Object();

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
    required this.tableau,
    required this.completed,
    this.selection,
    this.won = false,
    this.suitCount = SuitCount.one,
    this.seed,
    this.seenFaceUp = const {},
    this.hintLoopStops = const [],
  });

  final List<PlayingCard> stock;
  final List<List<PlayingCard>> tableau;
  final List<List<PlayingCard>> completed;
  final Selection? selection;
  final bool won;
  final SuitCount suitCount;
  final int? seed;
  final Set<String> seenFaceUp;
  final List<HintLoopStop> hintLoopStops;

  GameState copyWith({
    List<PlayingCard>? stock,
    List<List<PlayingCard>>? tableau,
    List<List<PlayingCard>>? completed,
    Object? selection = _absent,
    bool? won,
    SuitCount? suitCount,
    Object? seed = _absent,
    Set<String>? seenFaceUp,
    List<HintLoopStop>? hintLoopStops,
  }) {
    return GameState(
      stock: stock ?? this.stock,
      tableau: tableau ?? this.tableau,
      completed: completed ?? this.completed,
      selection: identical(selection, _absent)
          ? this.selection
          : selection as Selection?,
      won: won ?? this.won,
      suitCount: suitCount ?? this.suitCount,
      seed: identical(seed, _absent) ? this.seed : seed as int?,
      seenFaceUp: seenFaceUp ?? this.seenFaceUp,
      hintLoopStops: hintLoopStops ?? this.hintLoopStops,
    );
  }
}

String _cardKey(PlayingCard c) => '${c.suit}-${c.rank}';

/// Face-up table for Hint new/repeat: face-up Tableau and completed runs.
String faceUpTableKey(GameState state) => [
  [
    for (final p in state.tableau)
      [for (final c in p.where((c) => c.faceUp)) _cardKey(c)],
  ],
  [
    for (final p in state.completed) [for (final c in p) _cardKey(c)],
  ],
].toString();

int suitCountValue(SuitCount suitCount) => switch (suitCount) {
  SuitCount.one => 1,
  SuitCount.two => 2,
  SuitCount.four => 4,
};

String suitCountLabel(SuitCount suitCount) => switch (suitCount) {
  SuitCount.one => '1-suit',
  SuitCount.two => '2-suit',
  SuitCount.four => '4-suit',
};

bool canStackOnTableau(PlayingCard moving, PlayingCard? target) {
  if (target == null) return true;
  return moving.rank == target.rank - 1;
}

List<PlayingCard> getPile(GameState state, PileRef pile) {
  switch (pile.area) {
    case PileArea.stock:
      return state.stock;
    case PileArea.tableau:
      return state.tableau[pile.index];
    case PileArea.completed:
      return state.completed[pile.index];
    default:
      throw ArgumentError.value(pile.area, 'pile.area');
  }
}

bool isWin(List<List<PlayingCard>> completed) =>
    completed.length >= spiderCompletedCount;

bool tableauRunIsLegal(List<PlayingCard> pile, int cardIndex) {
  if (cardIndex < 0 || cardIndex >= pile.length) return false;
  if (!pile[cardIndex].faceUp) return false;
  for (var i = cardIndex; i < pile.length - 1; i++) {
    final a = pile[i];
    final b = pile[i + 1];
    if (!b.faceUp) return false;
    if (a.suit != b.suit) return false;
    if (b.rank != a.rank - 1) return false;
  }
  return true;
}

bool canMoveOnto(List<PlayingCard> moving, PileRef onto, GameState state) {
  if (moving.isEmpty) return false;
  if (onto.area != PileArea.tableau) return false;
  final pile = state.tableau[onto.index];
  final target = pile.isEmpty ? null : pile.last;
  if (target != null && !target.faceUp) return false;
  return canStackOnTableau(moving.first, target);
}

bool tableauHasEmpty(GameState state) =>
    state.tableau.any((pile) => pile.isEmpty);

bool canDealStock(GameState state) =>
    state.stock.length >= spiderDealSize && !tableauHasEmpty(state);

bool hasTableauMove(GameState state) {
  for (var from = 0; from < state.tableau.length; from++) {
    final pile = state.tableau[from];
    for (var idx = 0; idx < pile.length; idx++) {
      if (!tableauRunIsLegal(pile, idx)) continue;
      final moving = pile.sublist(idx);
      for (var onto = 0; onto < state.tableau.length; onto++) {
        if (onto == from) continue;
        if (canMoveOnto(moving, PileRef.tableau(onto), state)) return true;
      }
    }
  }
  return false;
}

/// Face-up same-suit descending suffix length.
int sameSuitSuffixLength(List<PlayingCard> pile) {
  if (pile.isEmpty || !pile.last.faceUp) return 0;
  var n = 1;
  for (var i = pile.length - 2; i >= 0; i--) {
    final parent = pile[i];
    final child = pile[i + 1];
    if (!parent.faceUp) break;
    if (parent.suit != child.suit) break;
    if (child.rank != parent.rank - 1) break;
    n++;
  }
  return n;
}

bool tableauMoveLengthensSuitRun(
  GameState state,
  int from,
  int cardIndex,
  int onto,
) {
  final moving = state.tableau[from].sublist(cardIndex);
  return sameSuitSuffixLength([...state.tableau[onto], ...moving]) >
      sameSuitSuffixLength(state.tableau[from]);
}

/// Same-suit run already on its parent, hopped onto another card of that
/// rank, without finishing a King-to-Ace run or growing a suit sequence.
bool isIdleSameSuitRehome(GameState state, int from, int cardIndex, int onto) {
  if (cardIndex <= 0) return false;
  final pile = state.tableau[from];
  if (cardIndex >= pile.length) return false;
  final parent = pile[cardIndex - 1];
  final moving = pile[cardIndex];
  if (!parent.faceUp) return false;
  if (parent.suit != moving.suit) return false;
  if (parent.rank != moving.rank + 1) return false;
  final dest = state.tableau[onto];
  if (dest.isEmpty) return false;
  if (dest.last.rank != parent.rank) return false;
  if (completedRunAt([...dest, ...pile.sublist(cardIndex)])) return false;
  return !tableauMoveLengthensSuitRun(state, from, cardIndex, onto);
}

bool hasProgressTableauMove(GameState state) {
  for (var from = 0; from < state.tableau.length; from++) {
    final pile = state.tableau[from];
    for (var idx = 0; idx < pile.length; idx++) {
      if (!tableauRunIsLegal(pile, idx)) continue;
      final moving = pile.sublist(idx);
      for (var onto = 0; onto < state.tableau.length; onto++) {
        if (onto == from) continue;
        if (!canMoveOnto(moving, PileRef.tableau(onto), state)) continue;
        if (isIdleSameSuitRehome(state, from, idx, onto)) continue;
        return true;
      }
    }
  }
  return false;
}

bool completedRunAt(List<PlayingCard> pile) {
  if (pile.length < 13) return false;
  final start = pile.length - 13;
  if (pile[start].rank != 13) return false;
  final suit = pile[start].suit;
  for (var i = 0; i < 13; i++) {
    final card = pile[start + i];
    if (!card.faceUp) return false;
    if (card.suit != suit) return false;
    if (card.rank != 13 - i) return false;
  }
  return true;
}
