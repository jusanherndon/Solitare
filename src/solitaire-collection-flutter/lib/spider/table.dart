/// Spider table: landscape Variant layout and Hint/Finish.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../shared/ui/card_view.dart';
import '../shared/ui/landscape/board_metrics.dart';
import '../shared/ui/landscape/table_shell.dart';
import '../shared/ui/landscape/viewport.dart';
import '../shared/ui/table_hint.dart';
import '../shared/variant.dart';
import 'deal.dart';
import 'debug_log.dart';
import 'finish.dart';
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
    this.finishing = false,
    this.fastFinish = false,
    this.leftHanded = false,
    this.debug = false,
  });

  final GameMeta meta;
  final void Function(MetaAction action) onAction;
  final VoidCallback onStart;
  final VoidCallback onRequestNewGame;
  final bool playEnabled;
  final bool finishing;
  final bool fastFinish;
  final bool leftHanded;
  final bool debug;

  static const finishFlight = tableFinishFlight;
  static const fastFinishFlight = tableFastFinishFlight;

  @override
  State<SpiderTable> createState() => SpiderTableState();
}

class SpiderTableState extends State<SpiderTable> {
  final _hint = TableHintSession();
  TableFinishPlay? _flightPlay;
  Completer<void>? _flightDone;

  GameState get _state => widget.meta.present;

  @override
  void initState() {
    super.initState();
    _rebuildCycle();
    if (widget.finishing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_runFinish());
      });
    }
  }

  @override
  void didUpdateWidget(SpiderTable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (boardKey(oldWidget.meta.present) != boardKey(_state)) {
      _cancelGhost();
      _rebuildCycle();
    }
    if (widget.finishing && !oldWidget.finishing) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        unawaited(_runFinish());
      });
    }
  }

  var _runningFinish = false;

  Future<void> _runFinish() async {
    if (_runningFinish) return;
    _runningFinish = true;
    try {
      while (mounted && widget.finishing && !_state.won) {
        final play = nextFinishPlay(_state);
        if (play == null) break;
        final done = Completer<void>();
        _flightDone = done;
        setState(
          () => _flightPlay = TableFinishPlay(
            from: play.from,
            onto: play.onto,
            cardIndex: play.cardIndex,
          ),
        );
        await done.future;
        if (!mounted) return;
        setState(() => _flightPlay = null);
        final stepped = applyFinishStep(_state);
        widget.onAction(const FinishStepMetaAction());
        if (stepped.won || isWin(stepped.completed)) break;
        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      _runningFinish = false;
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

  void _onFlightComplete() {
    final done = _flightDone;
    _flightDone = null;
    if (done != null && !done.isCompleted) done.complete();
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
        finishing: widget.finishing,
        fastFinish: widget.fastFinish,
        leftHanded: widget.leftHanded,
        ghostPlay: _hint.ghostPlay,
        flightPlay: _flightPlay,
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
        onFlightComplete: _onFlightComplete,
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
