# Solitaire Collection

A free, no-account, on-device app for phones that holds solitaire variants. Klondike and Spider are the variants you can play. This glossary is the language for the spec.

## Language

**Variant**:
A kind of solitaire the app can hold. Klondike and Spider are variants. Draw-one and draw-three are types of a Klondike Game, not variants. 1-suit, 2-suit, and 4-suit are types of a Spider Game, not variants.
_Avoid_: game, mode, ruleset

**Collection screen**:
The screen the app opens to. Each Variant has its own start page; swipe left or right to move between them. Klondike and Spider are playable. First launch opens Klondike. After that the app opens on the last Variant that was played.
_Avoid_: home, menu, title screen

**Game**:
One deal of a Variant, from the opening layout until New Game, a win, or a loss. A Klondike Game has Stock, Waste, four Foundations, and seven Tableau piles. A Spider Game has Stock, ten Tableau piles, and eight completed runs.
_Avoid_: round, session, match

**Stock**:
The face-down pile a Variant deals from during play. In Klondike a Stock tap draws onto the Waste. In Spider a Stock tap deals one card onto every Tableau pile.
_Avoid_: deck, draw pile

**Waste**:
The Klondike face-up pile that receives cards drawn from the Stock.
_Avoid_: discard, talon

**Foundation**:
One of four Klondike build piles, Ace through King of a single suit.
_Avoid_: home, suit pile

**Tableau**:
The columns where a Variant builds. Klondike has seven columns that build down in alternating color. Spider has ten columns that build down regardless of suit.
_Avoid_: cascade, column (as the pile name)

**Completed run**:
A Spider King-to-Ace sequence of one suit that leaves the Tableau. Eight completed runs win a Spider Game.
_Avoid_: foundation, suit pile, finished stack

**Undo**:
Reversal of the last successful move, draw, Stock deal, Stock recycle, or auto-move in the current Game. Selection-only taps are not Undo.
_Avoid_: rewind, back

**Resume**:
Restoring an unfinished Game, including the Undo stack, from that Variant's start page. Selection and in-progress drag are not part of Resume. A win or a loss is not unfinished — Resume does not apply. Each Variant keeps its own unfinished Game.
_Avoid_: save, checkpoint, continue (as the feature name)

**Klondike start**:
The Klondike page on the Collection screen, for starting a Klondike Game. Each Variant has its own start page.
_Avoid_: Start screen, home screen, home, menu, title screen

**Spider start**:
The Spider page on the Collection screen, for starting a Spider Game.
_Avoid_: Start screen, home screen, home, menu, title screen

**Settings**:
The screen reached from a Variant start that holds options for the next deal. Shared options are Fast Finish, Left-handed, and Debug. Left-handed puts Hint, Undo, New Game, and Start on the left of the screen; Klondike Left-handed also puts Stock and Waste on the left. Klondike adds Draw-three, Waste on left, and Suit order. Spider adds 1-suit, 2-suit, and 4-suit. Not on the table.
_Avoid_: options, preferences, settings menu

**Draw-one**:
A Klondike Game type whose Stock tap turns one card onto the Waste.
_Avoid_: draw 1, single draw

**Draw-three**:
A Klondike Game type whose Stock tap turns up to three cards onto the Waste, fanned face-up. Only the Waste top is playable.
_Avoid_: draw 3, 3-card draw, hard mode (as the type name)

**1-suit**:
A Spider Game type that uses one suit.
_Avoid_: easy spider, single suit (as the type name)

**2-suit**:
A Spider Game type that uses Spades and Hearts.
_Avoid_: medium spider

**4-suit**:
A Spider Game type that uses four suits.
_Avoid_: hard spider, four suit (as the type name)

**Auto-move**:
A double-tap or double-click that sends a card or run to the play Hint would show. Spider Auto-move prefers a Tableau card pile over an empty pile when both are legal for that card. Cards do not fly by themselves.
_Avoid_: hint, autocomplete, auto-complete

**Hint**:
A table-chrome control that previews a legal play from face-up cards without making it. Spider Hint shows new Tableau plays and hides the reverse of the last play while that card still sits. Spider Hint shows a play that finishes a King-to-Ace run first. Spider Hint also skips a same-suit run already sitting on its parent when the destination is another card of that same rank, unless that play finishes a King-to-Ace run. When no ordinary Hint remains and Stock cannot deal, Hint shows a same-suit hop that grows a longer suit sequence, so a useful drag does not leave the table looking stalled. When Hint looks at plays onto an empty Tableau pile, it shows a King first, then a mismatched run from a stack before a single card. If Stock can deal and every remaining play is a mixed-suit shuffle that does not uncover, finish a run, or build in suit, Hint stops so the player can ask for more cards. If every remaining play would repeat a seen face-up table, Hint stops.
_Avoid_: auto-move, autocomplete, tip, suggest

**Finish**:
A mid-Game overlay that offers to complete a win when the remaining plays can finish the Game. In Klondike those plays go onto the Foundations. In Spider, Stock must be empty. After each Spider move, Finish may search when the table looks close: at least four completed runs and at most ten face-down Tableau cards. That search uses beneficial face-up Tableau plays that complete a run, uncover, or grow a longer suit sequence, looking for a path to eight completed runs.
_Avoid_: autocomplete, auto-complete, auto-win

**Win**:
A finished Game. A Klondike Win has all four Foundations complete, Ace through King of each suit. A Spider Win has eight completed runs.
_Avoid_: victory, clear

**Winning deal**:
An opening layout from which at least one sequence of legal plays reaches a win under a given Game type. A Klondike layout that can be finished draw-one is not thereby a winning deal for draw-three. A Spider layout is a winning deal only for its suit count. The player can still lose.
_Avoid_: guaranteed win (as in the player cannot lose), solvable seed, winning Game

**Loss**:
A Game that is not a win and has no remaining useful play. In Klondike that means no active Hint (a new play Hint would show — a reverse-stop does not count while Hint hides it; Hint still shows that reverse, or a last-resort Tableau-run rehome or Foundation pull other than an Ace-down when draw or recycle cannot help **and** that play exposes a face-down card, makes Stock or Waste playable, or unlocks a new greedy Hint), and no Stock or Waste card that draw or recycle can turn up as the Waste top and play onto the current Tableau or a Foundation. A buried draw-three card the stride never turns up does not block a loss. Repeats of a seen face-up table do not block a loss. King-empty hops, Foundation Ace-downs, and last-resort churn that cannot uncover a follow-up do not block a loss. In Spider that means no active Hint (a new play Hint would show, including a last-resort same-suit hop that grows a longer suit sequence) and no legal Stock deal. Repeats of a seen face-up table do not block a Loss. A same-suit run hopped onto another card of the same rank does not block a Loss unless that play finishes a King-to-Ace run or grows a longer suit sequence.
_Avoid_: stuck, fail, game over (as the outcome name)
