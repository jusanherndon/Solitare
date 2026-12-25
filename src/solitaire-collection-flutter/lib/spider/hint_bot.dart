/// Search Spider openings for a win. Not shipped to the table.
library;

import 'deal.dart';
import 'hint.dart';
import 'history.dart';
import 'loss.dart';
import 'reducer.dart';
import 'rules.dart';

enum HintBotResult { win, skip }

/// Search from a dealt seed. A win means this opening is a winning deal
/// the bot can finish. Skip means the search budget ran out or no win was found.
HintBotResult followHints(
  int seed, {
  SuitCount suitCount = SuitCount.one,
  int maxNodes = 60000,
}) {
  return followHintsOn(
    dealGame(seed: seed, suitCount: suitCount),
    maxNodes: maxNodes,
  );
}

HintBotResult followHintsOn(GameState start, {int maxNodes = 60000}) {
  if (_beam(start, maxNodes: maxNodes)) return HintBotResult.win;
  if (_dfs(start, maxNodes: maxNodes ~/ 2)) return HintBotResult.win;
  return HintBotResult.skip;
}

bool _beam(GameState start, {required int maxNodes}) {
  const width = 80;
  const maxDepth = 700;
  var beam = <GameState>[start];
  final seen = <String>{boardKey(start)};
  var nodes = 0;
  for (var depth = 0; depth < maxDepth; depth++) {
    final nextBeam = <({int score, GameState state})>[];
    for (final state in beam) {
      if (state.won) return true;
      if (isLoss(state)) continue;
      for (final next in _successors(state)) {
        if (nodes++ >= maxNodes) return false;
        if (next.won) return true;
        if (!seen.add(boardKey(next))) continue;
        nextBeam.add((score: _heuristic(next), state: next));
      }
    }
    if (nextBeam.isEmpty) return false;
    nextBeam.sort((a, b) => b.score.compareTo(a.score));
    beam = [for (final row in nextBeam.take(width)) row.state];
  }
  return beam.any((state) => state.won);
}

bool _dfs(GameState start, {required int maxNodes}) {
  final seen = <String>{};
  final stack = <GameState>[start];
  var nodes = 0;
  while (stack.isNotEmpty) {
    if (nodes >= maxNodes) return false;
    final state = stack.removeLast();
    if (state.won) return true;
    nodes++;
    if (isLoss(state)) continue;
    if (!seen.add(boardKey(state))) continue;
    final nexts = _successors(state);
    for (var i = nexts.length - 1; i >= 0; i--) {
      stack.add(nexts[i]);
    }
  }
  return false;
}

List<GameState> _successors(GameState state) {
  final ranked = <({int score, GameState next})>[];
  final hints = hintCycle(state);
  final plays = hints.isNotEmpty ? hints : legalHintPlays(state);
  for (final play in plays) {
    final next = applyDrop(state, play.onto, play.from, play.cardIndex);
    if (identical(next, state)) continue;
    ranked.add((score: _score(state, next, play), next: next));
  }
  if (canDealStock(state)) {
    ranked.add((
      score: _stockScore(state, hints.isEmpty),
      next: dealStock(state),
    ));
  }
  ranked.sort((a, b) => b.score.compareTo(a.score));
  return [for (final row in ranked) row.next];
}

int _score(GameState before, GameState after, HintPlay play) {
  var score = _heuristic(after) - _heuristic(before);
  score += (after.completed.length - before.completed.length) * 10000;
  final dest = before.tableau[play.onto.index];
  final moving = before.tableau[play.from.index][play.cardIndex];
  if (dest.isNotEmpty && dest.last.suit == moving.suit) {
    score += 60;
  }
  return score;
}

int _stockScore(GameState state, bool hintWaitingOnDeal) {
  if (hintWaitingOnDeal) return 800;
  final hints = hintCycle(state);
  final productive = hints.any((play) => isBeneficialHint(state, play));
  return productive ? 10 : 400;
}

int _heuristic(GameState state) {
  return state.completed.length * 20000 +
      (54 - _faceDown(state)) * 80 +
      _sameSuitRuns(state) * 140 +
      _empty(state) * 50 +
      _revealedAces(state) * 30;
}

int _faceDown(GameState state) {
  var n = 0;
  for (final pile in state.tableau) {
    for (final card in pile) {
      if (!card.faceUp) n++;
    }
  }
  return n;
}

int _sameSuitRuns(GameState state) {
  var n = 0;
  for (final pile in state.tableau) {
    for (var i = 0; i < pile.length - 1; i++) {
      final a = pile[i];
      final b = pile[i + 1];
      if (a.faceUp && b.faceUp && a.suit == b.suit && b.rank == a.rank - 1) {
        n++;
      }
    }
  }
  return n;
}

int _empty(GameState state) =>
    state.tableau.where((pile) => pile.isEmpty).length;

int _revealedAces(GameState state) {
  var n = 0;
  for (final pile in state.tableau) {
    if (pile.isNotEmpty && pile.last.faceUp && pile.last.rank == 1) n++;
  }
  return n;
}
