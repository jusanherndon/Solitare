import 'package:solitaire_collection/spider/rules.dart';

PlayingCard c(String suit, int rank, {bool faceUp = true, String? id}) =>
    PlayingCard(
      id: id ?? '$suit-$rank',
      suit: suit,
      rank: rank,
      faceUp: faceUp,
    );

List<List<PlayingCard>> emptyTableau() => [
  for (var i = 0; i < spiderTableauCount; i++) <PlayingCard>[],
];

GameState board({
  List<PlayingCard> stock = const [],
  List<List<PlayingCard>>? tableau,
  List<List<PlayingCard>> completed = const [],
  bool won = false,
  SuitCount suitCount = SuitCount.one,
  Set<String>? seenFaceUp,
  List<HintLoopStop> hintLoopStops = const [],
}) {
  final state = GameState(
    stock: stock,
    tableau: tableau ?? emptyTableau(),
    completed: completed,
    won: won,
    suitCount: suitCount,
    hintLoopStops: hintLoopStops,
  );
  return state.copyWith(seenFaceUp: seenFaceUp ?? {faceUpTableKey(state)});
}
