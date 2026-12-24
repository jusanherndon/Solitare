/// Shared playing-card identity. No Flutter, no Variant rules.
library;

const suits = ['spades', 'hearts', 'diamonds', 'clubs'];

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

bool isRed(String suit) => suit == 'hearts' || suit == 'diamonds';
