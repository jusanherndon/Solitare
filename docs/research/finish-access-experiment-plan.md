# Finish hidden-card experiment

Paused plan for branch `experiment/finish-hidden-cards`. Live **Finish** stays unchanged until a gate is chosen.

## Goal

Figure out a **Finish** gate that can deduce which cards are missing from the playable board, whether those cards sit in the Stock or face-down on the Tableau, and use a threshold so auto-finish can fire faster than today’s empty-Stock wait.

The live overlay should lag behind a full-knowledge forced win. If the engine offers **Finish** before a human can see the endgame, that is less fun. Experiments with different amounts of hidden-card access should narrow down what feels fair.

**Finish** may draw and recycle Stock when the remaining win is only draws plus Foundation plays.

## What Finish does today

[`canFinish`](../../src/klondike-table-flutter/lib/game/finish.dart) requires an empty Stock, then peels Waste top and Tableau tops onto Foundations. Face-down Tableau cards may flip as tops leave. That peel already uses hidden identities: the overlay can appear while the player still cannot see those cards.

The earlier probe in [`loss-hint-finish-playthroughs.md`](loss-hint-finish-playthroughs.md) found peel-Finish ready with up to 6 Tableau cards still face-down. The spec still describes Finish as Foundation plays only, with Stock empty.

## Hidden-card inventory

Add a small helper (new file next to Finish, e.g. [`lib/game/hidden_cards.dart`](../../src/klondike-table-flutter/lib/game/hidden_cards.dart)) that, from any `GameState`, reports:

- Face-up cards: Waste, Foundations, face-up Tableau
- Missing cards: the rest of the 52, which a player can deduce as a set
- Counts only for location: Stock length, Waste length, face-down count per Tableau pile
- Engine-only identities: which missing cards sit in Stock vs face-down Tableau

The player-knowable set of missing cards is the deduction layer. Whether a given missing card is in Stock or under a Tableau pile is hidden unless Stock is empty (then every missing card is face-down on Tableau) or every Tableau card is face-up (then every missing card is in Stock or already on the Waste).

## Mechanical finish with draws

Extend the Finish simulator so a candidate gate may:

1. Play Waste top or a Tableau top to a Foundation when legal (same order as [`nextFinishPlay`](../../src/klondike-table-flutter/lib/game/finish.dart))
2. Otherwise draw, or recycle when Stock is empty and Waste is not
3. Flip a Tableau card when it becomes the top
4. Repeat until a win, or fail if no Foundation play and no draw/recycle remains

Draw-three must use the real [`draw`](../../src/klondike-table-flutter/lib/game/reducer.dart) stride: only the Waste top is playable, and a buried fan card counts only when that stride turns it up.

Greedy “Foundation if possible, else draw/recycle” is the right policy for this restricted move set. Tableau-to-Tableau plays stay forbidden, same as today’s Finish.

This simulator is experiment-only at first. Live Finish animation in [`klondike_table.dart`](../../src/klondike-table-flutter/lib/ui/klondike_table.dart) still flies Foundation plays only; draw flights wait until a gate is chosen.

## Access tiers to compare

Each tier answers: “could this knowledge finish the Game with only Foundation plays and Stock draws?”

```mermaid
flowchart TD
  table[Current table]
  inventory[Hidden-card inventory]
  oracle[Oracle: full identities and Stock order]
  peekTableau[Peek face-down Tableau only after Stock is empty]
  visibleTableau[All Tableau face-up then peek Stock order]
  playerSet[Player set of missing cards plus counts]
  lag[Lag thresholds on hidden or off-Foundation counts]
  live[Live Finish unchanged]
  table --> inventory
  inventory --> oracle
  inventory --> peekTableau
  inventory --> visibleTableau
  inventory --> playerSet
  oracle --> lag
  peekTableau --> lag
  visibleTableau --> lag
  playerSet --> lag
  lag --> live
```

- **Oracle.** Full identities and Stock order, draws allowed. Earliest mechanical win. This is the ceiling the live overlay should lag behind.
- **Current peel.** Stock empty, Foundation peel, peek on flip. Today’s live gate.
- **Stock-empty peel with draws unused.** Same as current; baseline.
- **All Tableau face-up, draws allowed, peek Stock order.** Player can see the whole Tableau; remaining work is drawing. Still peeks Stock order.
- **All cards face-up.** Stock empty and every Tableau card face-up, then Foundation peel. Classic “puzzle is over” moment; little or no peek.
- **Player-visible missing set.** Use only the missing-card set and pile counts. Without placement, a forced win is rare until cards are visible; measure how often this is even true.
- **Oracle plus lag.** Oracle is true, and also a player-visible threshold holds. Candidate thresholds: total hidden cards (Stock + face-down Tableau) `<= T`, Tableau face-down `<= T`, cards still off Foundations `<= T`, for several `T` values.

The live overlay should not use the oracle. Fun candidates are the ones that fire after a human-visible milestone, or after hidden counts drop under a threshold, while still beating today’s empty-Stock wait.

## Probe, do not ship the overlay yet

Reuse [`playthrough_probe.dart`](../../src/klondike-table-flutter/lib/game/playthrough_probe.dart) and [`tool/probe_playthroughs.dart`](../../src/klondike-table-flutter/tool/probe_playthroughs.dart):

- After each Hint-follow step, record the first moment each candidate gate holds
- Snapshot face-up count, face-down count, Stock length, and cards off Foundations
- Report how many steps earlier each gate is than live Finish, and how often it would fire in Games that later lose or loop
- Run draw-one and draw-three samples, plus replay seeds such as 21 (early peel) and 34

Write the numbers to a research note under `docs/research/`. Keep [`canFinish`](../../src/klondike-table-flutter/lib/game/finish.dart) and the overlay on the current spec until those numbers pick a lag rule.

## Playtest aid

If Debug is on, show the missing-card set, Stock vs face-down counts, and which experimental gates would currently fire. That lets you feel whether a gate is ahead of what you can see. No Settings change for the live Finish rule in this experiment.

## Out of scope until a gate is chosen

- Changing the live Finish overlay, spec, or Resume behavior
- Teaching Finish to play Tableau-to-Tableau
- Merging **winning deal** search into Finish

## Work items

- [ ] Add a hidden-card inventory: player-visible missing set, pile counts, and engine-only Stock vs face-down Tableau identities.
- [ ] Add an experiment-only mechanical Finish simulator that may draw/recycle Stock, peel Foundations, and respect draw-three stride.
- [ ] Implement candidate gates for oracle, current peel, all-Tableau-face-up, all-cards-face-up, player-visible missing set, and oracle-plus-lag thresholds.
- [ ] Extend the Hint-follow probe to record when each candidate first holds, then run draw-one and draw-three samples.
- [ ] Write the comparison, including how far each gate leads the player-visible endgame, to `docs/research/`.
- [ ] When Debug is on, show missing cards, hidden counts, and which experimental gates would fire.
