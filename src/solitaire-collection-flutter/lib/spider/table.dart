/// Spider table: landscape Variant layout and Hint.
library;

import 'package:flutter/widgets.dart';

import '../shared/ui/card_view.dart';
import '../shared/ui/landscape/board_metrics.dart';
import '../shared/ui/landscape/table_shell.dart';
import '../shared/ui/landscape/viewport.dart';
import '../shared/ui/table_hint.dart';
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
    this.leftHanded = false,
    this.debug = false,
  });

  final GameMeta meta;
  final void Function(MetaAction action) onAction;
  final VoidCallback onStart;
  final VoidCallback onRequestNewGame;
  final bool playEnabled;
  final bool leftHanded;
  final bool debug;

  @override
  State<SpiderTable> createState() => SpiderTableState();
}

class SpiderTableState extends State<SpiderTable> {
  final _hint = TableHintSession();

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
    _hint.rebuild(hintCycle(_state));
  }

  void _cancelGhost({bool advance = false}) {
    _hint.cancelGhost(advance: advance);
  }

  void _dispatch(GameAction action) {
    setState(() => _cancelGhost());
    widget.onAction(GameMetaAction(action));
  }

  int? _moveIndex(PileRef pile, int? cardIndex) {
    if (cardIndex == null || pile.area != PileArea.tableau) return cardIndex;
    return tableauMoveIndex(getPile(_state, pile), cardIndex);
  }

  void _onHint() {
    setState(() => _hint.onHint(() => hintCycle(_state)));
  }

  void _onGhostComplete() {
    if (!mounted) return;
    setState(() => _hint.onGhostComplete());
  }

  @override
  Widget build(BuildContext context) {
    final selected = selectedCardIds(_state);
    final hintEmpty = _hint.hintEmpty;
    final debugText = widget.debug
        ? [
            debugGameLine(_state, undos: widget.meta.past.length),
            ?debugLastMove(widget.meta),
          ].join('\n')
        : null;

    return LandscapeViewport(
      child: TableShell(
        felt: spiderFelt,
        columns: _state.tableau.length,
        tableau: _state.tableau,
        cardsOn: (pile) => getPile(_state, pile),
        selectedIds: selected,
        canUndo: widget.meta.past.isNotEmpty,
        hintEnabled: !hintEmpty,
        playEnabled: widget.playEnabled,
        leftHanded: widget.leftHanded,
        ghostPlay: _hint.ghostPlay,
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
        onTap: (pile, i) => _dispatch(TapAction(pile, _moveIndex(pile, i))),
        onAutoMove: (pile, i) =>
            _dispatch(AutoMoveAction(pile, _moveIndex(pile, i))),
        onDrop: (onto, from, i) => _dispatch(
          DropAction(onto, from: from, cardIndex: _moveIndex(from, i)),
        ),
        onGhostComplete: _onGhostComplete,
        topRow: (args) => _TopRow(
          state: _state,
          metrics: args.metrics,
          onDeal: () => _dispatch(const DealAction()),
        ),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({
    required this.state,
    required this.metrics,
    required this.onDeal,
  });

  final GameState state;
  final BoardMetrics metrics;
  final VoidCallback onDeal;

  @override
  Widget build(BuildContext context) {
    final card = CardSize(metrics.topCardW, metrics.topCardH);
    final stockCard = CardSize(metrics.stockCardW, metrics.stockCardH);
    final stockStep = (metrics.stockCardW * 0.12).clamp(3.0, 10.0);
    final dealsLeft = state.stock.length ~/ spiderDealSize;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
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
                metrics.stockCardW +
                stockStep * (dealsLeft > 0 ? dealsLeft - 1 : 0),
            height: metrics.stockCardH,
            child: dealsLeft == 0
                ? CardView(size: stockCard)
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
                            size: stockCard,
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
