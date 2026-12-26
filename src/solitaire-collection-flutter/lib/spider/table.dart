/// Spider table: Variant layout and Hint on the shared shell.
library;

import 'package:flutter/widgets.dart';

import '../shared/ui/board_metrics.dart';
import '../shared/ui/card_view.dart';
import '../shared/ui/table_shell.dart';
import '../shared/variant.dart';
import 'deal.dart';
import 'debug_log.dart';
import 'hint.dart';
import 'history.dart';
import 'reducer.dart';
import 'rules.dart';

class SpiderTable extends StatefulWidget {
  const SpiderTable({
    super.key,
    required this.meta,
    required this.onAction,
    required this.onStart,
    required this.onRequestNewGame,
    this.playEnabled = true,
    this.debug = false,
  });

  final GameMeta meta;
  final void Function(MetaAction action) onAction;
  final VoidCallback onStart;
  final VoidCallback onRequestNewGame;
  final bool playEnabled;
  final bool debug;

  @override
  State<SpiderTable> createState() => SpiderTableState();
}

class SpiderTableState extends State<SpiderTable> {
  HintCursor? _cursor;
  TableHintPlay? _ghostPlay;

  GameState get _state => widget.meta.present;

  @override
  void initState() {
    super.initState();
    _rebuildCycle();
  }

  @override
  void didUpdateWidget(SpiderTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (boardKey(oldWidget.meta.present) != boardKey(_state)) {
      _cancelGhost();
      _rebuildCycle();
    }
  }

  void _rebuildCycle() {
    _cursor = HintCursor(hintCycle(_state));
  }

  void _cancelGhost({bool advance = false}) {
    if (advance) _cursor?.advance();
    _ghostPlay = null;
  }

  void _dispatch(GameAction action) {
    setState(() => _cancelGhost());
    widget.onAction(GameMetaAction(action));
  }

  void _onHint() {
    final cursor = _cursor ?? HintCursor(hintCycle(_state));
    _cursor = cursor;
    if (cursor.isEmpty) return;
    if (_ghostPlay != null) {
      setState(() => _cancelGhost(advance: true));
      return;
    }
    final play = cursor.current;
    if (play == null) return;
    setState(() {
      _ghostPlay = TableHintPlay(
        from: play.from,
        cardIndex: play.cardIndex,
        onto: play.onto,
      );
    });
  }

  void _onGhostComplete() {
    if (!mounted) return;
    setState(() {
      _cursor?.advance();
      _ghostPlay = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final selected = selectedCardIds(_state);
    final hintEmpty = _cursor?.isEmpty ?? true;
    final debugText = widget.debug
        ? [
            debugGameLine(_state, undos: widget.meta.past.length),
            ?debugLastMove(widget.meta),
          ].join('\n')
        : null;

    return TableShell(
      felt: spiderFelt,
      columns: _state.tableau.length,
      tableau: _state.tableau,
      cardsOn: (pile) => getPile(_state, pile),
      selectedIds: selected,
      canUndo: widget.meta.past.isNotEmpty,
      hintEnabled: !hintEmpty,
      playEnabled: widget.playEnabled,
      ghostPlay: _ghostPlay,
      debugText: debugText,
      onHint: _onHint,
      onUndo: () {
        setState(() => _cancelGhost());
        widget.onAction(const UndoMetaAction());
      },
      onNewGame: () {
        setState(() => _cancelGhost());
        widget.onRequestNewGame();
      },
      onStart: () {
        setState(() => _cancelGhost());
        widget.onStart();
      },
      onTap: (pile, i) => _dispatch(TapAction(pile, i)),
      onAutoMove: (pile, i) => _dispatch(AutoMoveAction(pile, i)),
      onDrop: (onto, from, i) =>
          _dispatch(DropAction(onto, from: from, cardIndex: i)),
      onGhostComplete: _onGhostComplete,
      topRow: (args) => _TopRow(
        state: _state,
        metrics: args.metrics,
        card: args.card,
        onDeal: () => _dispatch(const DealAction()),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({
    required this.state,
    required this.metrics,
    required this.card,
    required this.onDeal,
  });

  final GameState state;
  final BoardMetrics metrics;
  final CardSize card;
  final VoidCallback onDeal;

  @override
  Widget build(BuildContext context) {
    final stockStep = (metrics.cardW * 0.12).clamp(3.0, 10.0);
    final dealsLeft = state.stock.length ~/ spiderDealSize;
    return Row(
      children: [
        for (var i = 0; i < spiderCompletedCount; i++) ...[
          if (i > 0) SizedBox(width: metrics.gap),
          CardView(
            card: i < state.completed.length ? state.completed[i].last : null,
            size: card,
          ),
        ],
        const Spacer(),
        GestureDetector(
          onTap: onDeal,
          child: SizedBox(
            width:
                metrics.cardW + stockStep * (dealsLeft > 0 ? dealsLeft - 1 : 0),
            height: metrics.cardH,
            child: dealsLeft == 0
                ? CardView(size: card)
                : Stack(
                    children: [
                      for (var i = 0; i < dealsLeft; i++)
                        Positioned(
                          left: i * stockStep,
                          child: CardView(
                            card: PlayingCard(
                              id: 'spider-stock-$i',
                              suit: 'spades',
                              rank: 1,
                              faceUp: false,
                            ),
                            size: card,
                          ),
                        ),
                    ],
                  ),
          ),
        ),
      ],
    );
  }
}
