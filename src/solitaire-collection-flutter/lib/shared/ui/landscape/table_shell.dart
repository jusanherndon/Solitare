/// Landscape table: metrics, Tableau, side dock, drag, and Hint ghost.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../cards.dart';
import '../../pile_ref.dart';
import '../card_view.dart';
import '../drag_overlay.dart';
import '../interactive_pile.dart';
import '../table_play.dart';
import 'board_metrics.dart';

export '../table_play.dart';

const tableDockReserve = 50.0;
const tableTopGap = 2.0;
const tableTableauGap = 6.0;
const tableBottomGap = 12.0;
const _dockH = 42.0;
const _menuReserve = 40.0;

class TableTopRowArgs {
  const TableTopRowArgs({
    required this.metrics,
    required this.card,
    required this.hits,
    required this.drag,
    required this.selectedIds,
    required this.hiddenIds,
    required this.onTap,
    required this.onAutoMove,
    required this.onDrop,
  });

  final BoardMetrics metrics;
  final CardSize card;
  final HitRegistry hits;
  final DragController drag;
  final Set<String> selectedIds;
  final Set<String> hiddenIds;
  final void Function(PileRef pile, int? cardIndex) onTap;
  final void Function(PileRef pile, int? cardIndex) onAutoMove;
  final void Function(PileRef onto, PileRef from, int cardIndex) onDrop;
}

typedef TableTopRowBuilder = Widget Function(TableTopRowArgs args);

typedef TableCardOrigin =
    Offset Function(
      PileRef pile,
      int cardIndex,
      BoardMetrics metrics,
      HitRegistry hits,
    );

Offset defaultTableCardOrigin(
  PileRef pile,
  int cardIndex,
  BoardMetrics metrics,
  HitRegistry hits,
) {
  if (pile.area == 'tableau') {
    final box = hits.size(pile);
    final dx = box == null ? 0.0 : (box.width - metrics.cardW) / 2;
    return hits.toGlobal(pile, Offset(dx, cardIndex * metrics.fan)) ??
        Offset.zero;
  }
  return hits.origin(pile) ?? Offset.zero;
}

class TableShell extends StatefulWidget {
  const TableShell({
    super.key,
    required this.felt,
    required this.columns,
    required this.tableau,
    required this.cardsOn,
    required this.topRow,
    required this.selectedIds,
    required this.canUndo,
    required this.hintEnabled,
    required this.onHint,
    required this.onUndo,
    required this.onNewGame,
    required this.onStart,
    required this.onTap,
    required this.onAutoMove,
    required this.onDrop,
    this.playEnabled = true,
    this.finishing = false,
    this.fastFinish = false,
    this.leftHanded = false,
    this.hiddenIds = const {},
    this.ghostPlay,
    this.flightPlay,
    this.debugText,
    this.cardOrigin,
    this.onGhostComplete,
    this.onFlightComplete,
  });

  final Color felt;
  final int columns;
  final List<List<PlayingCard>> tableau;
  final List<PlayingCard> Function(PileRef pile) cardsOn;
  final TableTopRowBuilder topRow;
  final Set<String> selectedIds;
  final Set<String> hiddenIds;
  final bool canUndo;
  final bool hintEnabled;
  final bool playEnabled;
  final bool finishing;
  final bool fastFinish;
  final bool leftHanded;
  final TableHintPlay? ghostPlay;
  final TableFinishPlay? flightPlay;
  final String? debugText;
  final TableCardOrigin? cardOrigin;
  final VoidCallback onHint;
  final VoidCallback onUndo;
  final VoidCallback onNewGame;
  final VoidCallback onStart;
  final void Function(PileRef pile, int? cardIndex) onTap;
  final void Function(PileRef pile, int? cardIndex) onAutoMove;
  final void Function(PileRef onto, PileRef from, int cardIndex) onDrop;
  final VoidCallback? onGhostComplete;
  final VoidCallback? onFlightComplete;

  @override
  State<TableShell> createState() => _TableShellState();
}

class _TableShellState extends State<TableShell> with TickerProviderStateMixin {
  final hits = HitRegistry();
  final drag = DragController();
  final _overlayKey = GlobalKey();
  late final AnimationController _ghost;
  late final AnimationController _flight;
  var _menuOpen = false;

  Duration get _finishFlight =>
      widget.fastFinish ? tableFastFinishFlight : tableFinishFlight;

  var _downFan = 0.0;

  TableCardOrigin get _origin => widget.cardOrigin ?? _mixedCardOrigin;

  Offset _mixedCardOrigin(
    PileRef pile,
    int cardIndex,
    BoardMetrics metrics,
    HitRegistry hits,
  ) {
    if (pile.area == 'tableau') {
      final box = hits.size(pile);
      final dx = box == null ? 0.0 : (box.width - metrics.cardW) / 2;
      final cards = widget.cardsOn(pile);
      final top = _cardTop(cards, cardIndex, metrics.fan, _downFan);
      return hits.toGlobal(pile, Offset(dx, top)) ?? Offset.zero;
    }
    return hits.origin(pile) ?? Offset.zero;
  }

  Offset _overlayLocal(Offset global) {
    final box = _overlayKey.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return global;
    return box.globalToLocal(global);
  }

  @override
  void initState() {
    super.initState();
    _ghost = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 480),
    );
    _ghost.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onGhostComplete?.call();
      }
    });
    _flight = AnimationController(vsync: this, duration: _finishFlight);
    _flight.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        widget.onFlightComplete?.call();
      }
    });
    if (widget.ghostPlay != null) {
      _ghost.forward(from: 0);
    }
    if (widget.flightPlay != null) {
      _flight.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(TableShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.fastFinish != oldWidget.fastFinish) {
      _flight.duration = _finishFlight;
    }
    if (widget.ghostPlay != oldWidget.ghostPlay) {
      if (widget.ghostPlay == null) {
        _ghost.stop();
        _ghost.reset();
      } else {
        _ghost.forward(from: 0);
      }
    }
    if (widget.flightPlay != oldWidget.flightPlay &&
        widget.flightPlay != null) {
      _flight.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _ghost.dispose();
    _flight.dispose();
    drag.dispose();
    super.dispose();
  }

  double _tableauTop(BoardMetrics metrics) {
    return metrics.insets.top + tableTopGap + metrics.topRowH + tableTableauGap;
  }

  double _dockTop(BoardMetrics metrics, Size size) {
    return size.height -
        metrics.insets.bottom -
        12 -
        (widget.leftHanded ? tableDockReserve : 0);
  }

  double _availHeight(BoardMetrics metrics, Size size) {
    final bottomReserve =
        metrics.insets.bottom + 12 + (widget.leftHanded ? tableDockReserve : 0);
    return size.height - _tableauTop(metrics) - bottomReserve;
  }

  double _cardTop(
    List<PlayingCard> pile,
    int index,
    double upFan,
    double downFan,
  ) {
    var top = 0.0;
    for (var i = 0; i < index && i < pile.length; i++) {
      top += pile[i].faceUp ? upFan : downFan;
    }
    return top;
  }

  double _stackHeight(
    List<PlayingCard> pile,
    BoardMetrics layout,
    double downFan,
  ) {
    if (pile.isEmpty) return layout.cardH;
    return _cardTop(pile, pile.length - 1, layout.fan, downFan) + layout.cardH;
  }

  double _longestStack(BoardMetrics layout, double downFan) {
    var longest = layout.cardH;
    for (final pile in widget.tableau) {
      final stackH = _stackHeight(pile, layout, downFan);
      if (stackH > longest) longest = stackH;
    }
    return longest;
  }

  bool _tableauReachesDock(BoardMetrics metrics, Size size, {double? downFan}) {
    final tableauTop = _tableauTop(metrics);
    final dockTop = _dockTop(metrics, size);
    final packed = downFan ?? metrics.fan;
    for (final pile in widget.tableau) {
      if (tableauTop + _stackHeight(pile, metrics, packed) > dockTop) {
        return true;
      }
    }
    return false;
  }

  double _fitFan({
    required double lo,
    required double hi,
    required double avail,
    required double Function(double fan) heightAt,
  }) {
    if (heightAt(hi) <= avail) return hi;
    if (heightAt(lo) > avail) return lo;
    var low = lo;
    var high = hi;
    for (var i = 0; i < 20; i++) {
      final mid = (low + high) / 2;
      if (heightAt(mid) <= avail) {
        low = mid;
      } else {
        high = mid;
      }
    }
    return low;
  }

  ({double up, double down}) _fittedFans(BoardMetrics metrics, Size size) {
    final avail = _availHeight(metrics, size);
    if (_longestStack(metrics, metrics.fan) <= avail) {
      return (up: metrics.fan, down: metrics.fan);
    }
    const minDownFan = 4.0;
    final fittedDown = _fitFan(
      lo: minDownFan,
      hi: metrics.fan,
      avail: avail,
      heightAt: (down) => _longestStack(metrics, down),
    );
    if (_longestStack(metrics, fittedDown) <= avail) {
      return (up: metrics.fan, down: fittedDown);
    }
    final readable = readableFanFor(metrics.cardW, metrics.cardH);
    final fittedUp = _fitFan(
      lo: readable,
      hi: metrics.fan,
      avail: avail,
      heightAt: (up) => _longestStack(metrics.withFan(up), minDownFan),
    );
    return (up: fittedUp, down: minDownFan);
  }

  Widget _pile({
    required int index,
    required CardSize card,
    required BoardMetrics layout,
    required double downFan,
    required Set<String> hidden,
  }) {
    return InteractivePile(
      pile: PileRef.tableau(index),
      cards: widget.tableau[index],
      size: card,
      fanOffset: layout.fan,
      downFanOffset: downFan,
      emptyLabel: ' ',
      selectedIds: widget.selectedIds,
      hiddenIds: hidden,
      hits: hits,
      drag: drag,
      expandHitBox: true,
      onTap: widget.onTap,
      onAutoMove: widget.onAutoMove,
      onDrop: widget.onDrop,
    );
  }

  Widget _tableauBoard({
    required CardSize card,
    required BoardMetrics layout,
    required double downFan,
    required Set<String> hidden,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (var i = 0; i < widget.tableau.length; i++)
          Expanded(
            child: _pile(
              index: i,
              card: card,
              layout: layout,
              downFan: downFan,
              hidden: hidden,
            ),
          ),
      ],
    );
  }

  List<PlayingCard> _ghostCards(TableHintPlay play) {
    final pile = widget.cardsOn(play.from);
    if (play.from.area == 'tableau') {
      return pile.sublist(play.cardIndex);
    }
    if (pile.isEmpty) return const [];
    return [pile.last];
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final metrics = computeBoardMetrics(
      size: media.size,
      padding: media.padding,
      fontScale: media.textScaler.scale(1),
      touch: coarsePointer() || media.size.shortestSide <= 500,
      columns: widget.columns,
      chromeTop: 0,
      chromeBottom: widget.leftHanded ? tableDockReserve : 0,
      chromeRight: widget.leftHanded ? 0 : tableDockReserve,
    );
    final needsFit = _tableauReachesDock(metrics, media.size);
    final fans = needsFit
        ? _fittedFans(metrics, media.size)
        : (up: metrics.fan, down: metrics.fan);
    final layout = fans.up == metrics.fan ? metrics : metrics.withFan(fans.up);
    _downFan = fans.down;
    final overflow = _tableauReachesDock(
      layout,
      media.size,
      downFan: fans.down,
    );
    if (!overflow && _menuOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _menuOpen) setState(() => _menuOpen = false);
      });
    }
    final dockHidden = overflow && !_menuOpen;
    final card = CardSize(layout.cardW, layout.cardH);
    final topCard = CardSize(layout.topCardW, layout.topCardH);
    final play = widget.ghostPlay;
    final hidden = <String>{...widget.hiddenIds};
    final flightPlay = widget.flightPlay;
    if (flightPlay != null) {
      final pile = widget.cardsOn(flightPlay.from);
      if (pile.isNotEmpty) hidden.add(pile.last.id);
    }

    return AbsorbPointer(
      absorbing: !widget.playEnabled || widget.finishing,
      child: ColoredBox(
        color: widget.felt,
        child: Stack(
          key: _overlayKey,
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                metrics.pad + metrics.insets.left,
                metrics.insets.top + tableTopGap,
                metrics.pad +
                    metrics.insets.right +
                    (widget.leftHanded
                        ? 0
                        : (dockHidden ? _menuReserve : tableDockReserve)),
                metrics.insets.bottom +
                    tableBottomGap +
                    (widget.leftHanded
                        ? (dockHidden ? _menuReserve : tableDockReserve)
                        : 0),
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: metrics.boardMax),
                  child: Column(
                    children: [
                      widget.topRow(
                        TableTopRowArgs(
                          metrics: layout,
                          card: topCard,
                          hits: hits,
                          drag: drag,
                          selectedIds: widget.selectedIds,
                          hiddenIds: hidden,
                          onTap: widget.onTap,
                          onAutoMove: widget.onAutoMove,
                          onDrop: widget.onDrop,
                        ),
                      ),
                      const SizedBox(height: tableTableauGap),
                      Expanded(
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final longest = _longestStack(layout, fans.down);
                            return ListenableBuilder(
                              listenable: drag,
                              builder: (context, _) {
                                return SingleChildScrollView(
                                  physics: drag.holdScroll
                                      ? const NeverScrollableScrollPhysics()
                                      : const ClampingScrollPhysics(),
                                  child: SizedBox(
                                    height: math.max(
                                      constraints.maxHeight,
                                      longest,
                                    ),
                                    child: _tableauBoard(
                                      card: card,
                                      layout: layout,
                                      downFan: fans.down,
                                      hidden: hidden,
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (!dockHidden)
              _ThumbDock(
                insets: media.padding,
                leftHanded: widget.leftHanded,
                canUndo: widget.canUndo,
                hintEnabled: widget.hintEnabled,
                onHint: widget.onHint,
                onUndo: widget.onUndo,
                onNewGame: widget.onNewGame,
                onStart: widget.onStart,
              ),
            if (overflow)
              _MenuChip(
                insets: media.padding,
                onTap: () => setState(() => _menuOpen = !_menuOpen),
              ),
            DragOverlay(controller: drag),
            if (play != null)
              AnimatedBuilder(
                animation: _ghost,
                builder: (context, _) {
                  final t = Curves.easeInOut.transform(_ghost.value);
                  final from = _overlayLocal(
                    _origin(play.from, play.cardIndex, layout, hits),
                  );
                  final destIdx = play.onto.area == 'tableau'
                      ? widget.cardsOn(play.onto).length
                      : 0;
                  final to = _overlayLocal(
                    _origin(play.onto, destIdx, layout, hits),
                  );
                  final pos = Offset.lerp(from, to, t)!;
                  final cards = _ghostCards(play);
                  return IgnorePointer(
                    child: Opacity(
                      opacity: (1 - (t - 0.75).clamp(0.0, 1.0) * 4).clamp(
                        0.0,
                        0.85,
                      ),
                      child: Stack(
                        children: [
                          for (var i = 0; i < cards.length; i++)
                            Positioned(
                              left: pos.dx,
                              top: pos.dy + i * layout.fan,
                              child: CardView(card: cards[i], size: card),
                            ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            if (widget.debugText != null)
              Positioned(
                left: metrics.insets.left + 12,
                right: metrics.insets.right + 12,
                top: metrics.insets.top + tableTopGap,
                child: IgnorePointer(
                  child: Text(
                    widget.debugText!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Color(0xFFFFE082),
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            if (widget.flightPlay != null)
              AnimatedBuilder(
                animation: _flight,
                builder: (context, _) {
                  final flight = widget.flightPlay!;
                  final t = Curves.easeInOut.transform(_flight.value);
                  final fromPile = widget.cardsOn(flight.from);
                  if (fromPile.isEmpty) return const SizedBox.shrink();
                  final from = _overlayLocal(
                    _origin(flight.from, fromPile.length - 1, layout, hits),
                  );
                  final to = _overlayLocal(
                    _origin(flight.onto, 0, layout, hits),
                  );
                  final pos = Offset.lerp(from, to, t)!;
                  return IgnorePointer(
                    child: Stack(
                      children: [
                        Positioned(
                          left: pos.dx,
                          top: pos.dy,
                          child: CardView(card: fromPile.last, size: card),
                        ),
                      ],
                    ),
                  );
                },
              ),
          ],
        ),
      ),
    );
  }
}

class _MenuChip extends StatelessWidget {
  const _MenuChip({required this.insets, required this.onTap});

  final EdgeInsets insets;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: insets.left + 8,
      right: insets.right + 8,
      bottom: insets.bottom + 4,
      child: Align(
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: onTap,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xF2143D28),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFD54F), width: 2),
            ),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 8),
              child: Text(
                'Menu',
                style: TextStyle(
                  color: Color(0xFFFFFFFF),
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                  height: 1.15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ThumbDock extends StatelessWidget {
  const _ThumbDock({
    required this.insets,
    required this.leftHanded,
    required this.canUndo,
    required this.hintEnabled,
    required this.onHint,
    required this.onUndo,
    required this.onNewGame,
    required this.onStart,
  });

  final EdgeInsets insets;
  final bool leftHanded;
  final bool canUndo;
  final bool hintEnabled;
  final VoidCallback onHint;
  final VoidCallback onUndo;
  final VoidCallback onNewGame;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      _tile('Hint', onHint, enabled: hintEnabled),
      const SizedBox(width: 8, height: 8),
      _tile('Undo', onUndo, enabled: canUndo),
      const SizedBox(width: 8, height: 8),
      _tile('New Game', onNewGame),
      const SizedBox(width: 8, height: 8),
      _tile('Start', onStart),
    ];
    if (leftHanded) {
      return Positioned(
        left: insets.left + 8,
        right: insets.right + 8,
        bottom: insets.bottom + 4,
        child: SizedBox(
          height: _dockH,
          child: Row(children: tiles),
        ),
      );
    }
    return Positioned(
      top: insets.top + tableTopGap,
      bottom: insets.bottom + 8,
      right: insets.right + 4,
      child: SizedBox(
        width: _dockH,
        child: Column(children: tiles),
      ),
    );
  }

  Widget _tile(String label, VoidCallback onTap, {bool enabled = true}) {
    return Expanded(
      child: GestureDetector(
        onTap: enabled ? onTap : null,
        child: Opacity(
          opacity: enabled ? 1 : 0.35,
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0xF2143D28),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFFFD54F), width: 2),
            ),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    textAlign: TextAlign.center,
                    maxLines: 1,
                    softWrap: false,
                    style: const TextStyle(
                      color: Color(0xFFFFFFFF),
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
