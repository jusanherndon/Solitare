/// Klondike table: Variant layout and Hint/Finish on the shared shell.
library;

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../shared/ui/board_metrics.dart';
import '../shared/ui/card_view.dart';
import '../shared/ui/drag_overlay.dart';
import '../shared/ui/interactive_pile.dart';
import '../shared/ui/table_shell.dart';
import '../shared/variant.dart';
import 'deal.dart';
import 'debug_log.dart';
import 'finish.dart';
import 'hint.dart';
import 'history.dart';
import 'reducer.dart';
import 'rules.dart';

class KlondikeTable extends StatefulWidget {
  const KlondikeTable({
    super.key,
    required this.meta,
    required this.onAction,
    required this.onStart,
    required this.onRequestNewGame,
    this.playEnabled = true,
    this.finishing = false,
    this.fastFinish = false,
    this.leftHanded = false,
    this.wasteOnLeft = false,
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
  final bool wasteOnLeft;
  final bool debug;

  static const finishFlight = tableFinishFlight;
  static const fastFinishFlight = tableFastFinishFlight;

  @override
  State<KlondikeTable> createState() => KlondikeTableState();
}

class KlondikeTableState extends State<KlondikeTable> {
  HintCursor? _cursor;
  TableHintPlay? _ghostPlay;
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
  void didUpdateWidget(KlondikeTable oldWidget) {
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
          () => _flightPlay = TableFinishPlay(from: play.from, onto: play.onto),
        );
        await done.future;
        if (!mounted) return;
        setState(() => _flightPlay = null);
        final stepped = applyFinishStep(_state);
        widget.onAction(const FinishStepMetaAction());
        if (isWin(stepped.foundations)) break;
        await Future<void>.delayed(Duration.zero);
      }
    } finally {
      _runningFinish = false;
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

  void _onFlightComplete() {
    final done = _flightDone;
    _flightDone = null;
    if (done != null && !done.isCompleted) done.complete();
  }

  Offset _cardOrigin(
    PileRef pile,
    int cardIndex,
    BoardMetrics metrics,
    HitRegistry hits,
  ) {
    if (pile.area == PileArea.waste && _state.drawType == DrawType.drawThree) {
      final base = hits.origin(pile) ?? Offset.zero;
      final n = _state.waste.length < 3 ? _state.waste.length : 3;
      if (n > 1) {
        return base + Offset(metrics.cardW * 0.32 * (n - 1), 0);
      }
      return base;
    }
    return defaultTableCardOrigin(pile, cardIndex, metrics, hits);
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
      felt: klondikeFelt,
      columns: _state.tableau.length,
      tableau: _state.tableau,
      cardsOn: (pile) => getPile(_state, pile),
      selectedIds: selected,
      canUndo: widget.meta.past.isNotEmpty,
      hintEnabled: !hintEmpty,
      playEnabled: widget.playEnabled,
      finishing: widget.finishing,
      fastFinish: widget.fastFinish,
      ghostPlay: _ghostPlay,
      flightPlay: _flightPlay,
      debugText: debugText,
      cardOrigin: _cardOrigin,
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
      onFlightComplete: _onFlightComplete,
      topRow: (args) => _TopRow(
        state: _state,
        metrics: args.metrics,
        card: args.card,
        selected: args.selectedIds,
        hiddenIds: args.hiddenIds,
        hits: args.hits,
        drag: args.drag,
        leftHanded: widget.leftHanded,
        wasteOnLeft: widget.wasteOnLeft,
        onTap: args.onTap,
        onAutoMove: args.onAutoMove,
        onDrop: args.onDrop,
        onDraw: () => _dispatch(const DrawAction()),
      ),
    );
  }
}

class _TopRow extends StatelessWidget {
  const _TopRow({
    required this.state,
    required this.metrics,
    required this.card,
    required this.selected,
    required this.hiddenIds,
    required this.hits,
    required this.drag,
    required this.leftHanded,
    required this.wasteOnLeft,
    required this.onTap,
    required this.onAutoMove,
    required this.onDrop,
    required this.onDraw,
  });

  final GameState state;
  final BoardMetrics metrics;
  final CardSize card;
  final Set<String> selected;
  final Set<String> hiddenIds;
  final HitRegistry hits;
  final DragController drag;
  final bool leftHanded;
  final bool wasteOnLeft;
  final void Function(PileRef pile, int? cardIndex) onTap;
  final void Function(PileRef pile, int? cardIndex) onAutoMove;
  final void Function(PileRef onto, PileRef from, int cardIndex) onDrop;
  final VoidCallback onDraw;

  @override
  Widget build(BuildContext context) {
    final spacer = SizedBox(
      width:
          (metrics.cardW * (state.drawType == DrawType.drawThree ? 0.7 : 0.35))
              .clamp(12, 48),
    );
    final stock = StockPile(
      count: state.stock.length,
      size: card,
      onDraw: onDraw,
    );
    final waste = InteractivePile(
      key: ValueKey(state.drawType),
      pile: const PileRef.waste(),
      cards: state.waste,
      size: card,
      emptyLabel: '',
      selectedIds: selected,
      hiddenIds: hiddenIds,
      hits: hits,
      drag: drag,
      onTap: onTap,
      onAutoMove: onAutoMove,
      onDrop: onDrop,
      wasteFan: state.drawType == DrawType.drawThree,
    );
    final gap = SizedBox(width: metrics.gap);
    final stockAndWaste = wasteOnLeft
        ? <Widget>[waste, gap, stock]
        : <Widget>[stock, gap, waste];
    final foundations = <Widget>[
      for (var i = 0; i < state.foundations.length; i++) ...[
        if (i > 0) SizedBox(width: metrics.gap),
        InteractivePile(
          pile: PileRef.foundation(i),
          cards: state.foundations[i],
          size: card,
          emptyLabel: state.suitOrderedFoundations
              ? (suitGlyph[orderedFoundationSuits[i]] ?? '')
              : '',
          selectedIds: selected,
          hiddenIds: hiddenIds,
          hits: hits,
          drag: drag,
          onTap: onTap,
          onAutoMove: onAutoMove,
          onDrop: onDrop,
        ),
      ],
    ];
    return Row(
      children: leftHanded
          ? [...stockAndWaste, spacer, ...foundations]
          : [...foundations, const Spacer(), ...stockAndWaste],
    );
  }
}
