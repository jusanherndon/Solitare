import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

import '../cards.dart';
import '../pile_ref.dart';
import 'card_view.dart';
import 'drag_overlay.dart';

const dragThreshold = 14.0;
const doubleTapMs = 350;

class InteractivePile extends StatefulWidget {
  const InteractivePile({
    super.key,
    required this.pile,
    required this.cards,
    required this.size,
    this.emptyLabel,
    this.fanOffset = 0,
    this.downFanOffset,
    this.cardTops,
    required this.onTap,
    required this.onAutoMove,
    required this.onDrop,
    required this.hits,
    required this.drag,
    this.selectedIds = const {},
    this.hiddenIds = const {},
    this.wasteFan = false,
    this.expandHitBox = false,
  });

  final PileRef pile;
  final List<PlayingCard> cards;
  final CardSize size;
  final String? emptyLabel;
  final double fanOffset;
  final double? downFanOffset;
  final List<double>? cardTops;
  final void Function(PileRef pile, int? cardIndex) onTap;
  final void Function(PileRef pile, int? cardIndex) onAutoMove;
  final void Function(PileRef onto, PileRef from, int cardIndex) onDrop;
  final HitRegistry hits;
  final DragController drag;
  final Set<String> selectedIds;
  final Set<String> hiddenIds;
  final bool wasteFan;
  final bool expandHitBox;

  @override
  State<InteractivePile> createState() => _InteractivePileState();
}

class _InteractivePileState extends State<InteractivePile> {
  final _key = GlobalKey();
  _Gesture? _gesture;
  DateTime? _lastTapAt;
  int? _lastTapIndex;
  int? _pointer;

  @override
  void dispose() {
    _unbindPointer();
    widget.drag.setHoldScroll(false);
    widget.hits.register(widget.pile, null);
    super.dispose();
  }

  void _registerBox() {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    widget.hits.register(widget.pile, box);
  }

  double get _downFan => widget.downFanOffset ?? widget.fanOffset;

  double _gapAfter(int index) {
    final tops = widget.cardTops;
    if (tops != null && index + 1 < tops.length) {
      return tops[index + 1] - tops[index];
    }
    return widget.cards[index].faceUp ? widget.fanOffset : _downFan;
  }

  double _cardTop(int index) {
    final tops = widget.cardTops;
    if (tops != null && index < tops.length) return tops[index];
    var top = 0.0;
    for (var i = 0; i < index; i++) {
      top += _gapAfter(i);
    }
    return top;
  }

  int _readableTailStart() {
    final cards = widget.cards;
    final tops = widget.cardTops;
    if (tops == null || cards.length < 2) return 0;
    for (var i = 0; i < cards.length - 1; i++) {
      if (tops[i + 1] - tops[i] + 0.1 >= widget.fanOffset) return i;
    }
    return cards.length - 1;
  }

  int _firstFaceUpIndex() {
    final cards = widget.cards;
    for (var i = 0; i < cards.length; i++) {
      if (cards[i].faceUp) return i;
    }
    return cards.isEmpty ? 0 : cards.length - 1;
  }

  int _pickIndex(double localY) {
    final cards = widget.cards;
    if (cards.isEmpty) return 0;
    if (widget.wasteFan) return cards.length - 1;
    final fan = widget.fanOffset;
    if (fan <= 0) return cards.length - 1;
    final tailStart = _readableTailStart();
    if (tailStart > 0 && localY < _cardTop(tailStart)) {
      return _firstFaceUpIndex();
    }
    var idx = 0;
    for (var i = 0; i < cards.length; i++) {
      if (localY >= _cardTop(i)) idx = i;
    }
    while (idx < cards.length - 1 && !cards[idx].faceUp) {
      idx++;
    }
    if (!cards[idx].faceUp) idx = cards.length - 1;
    return idx;
  }

  double _wasteFanX() => widget.size.width * 0.32;

  int _wasteFanCount() {
    if (!widget.wasteFan || widget.cards.isEmpty) return 0;
    return widget.cards.length < 3 ? widget.cards.length : 3;
  }

  Offset _topOrigin(Offset pileOrigin) {
    final n = _wasteFanCount();
    if (n <= 1) return pileOrigin;
    return pileOrigin + Offset(_wasteFanX() * (n - 1), 0);
  }

  Offset _toGlobal(RenderBox? box, Offset local, Offset fallback) {
    if (box == null || !box.hasSize || !box.attached) return fallback;
    return box.localToGlobal(local);
  }

  void _fireTapOrDouble(int cardIndex) {
    final now = DateTime.now();
    final prev = _lastTapAt;
    if (prev != null &&
        now.difference(prev).inMilliseconds <= doubleTapMs &&
        _lastTapIndex == cardIndex) {
      _lastTapAt = null;
      _lastTapIndex = null;
      widget.onAutoMove(widget.pile, cardIndex);
      return;
    }
    _lastTapAt = now;
    _lastTapIndex = cardIndex;
    widget.onTap(widget.pile, cardIndex);
  }

  void _bindPointer(int pointer) {
    _unbindPointer();
    _pointer = pointer;
    GestureBinding.instance.pointerRouter.addRoute(pointer, _route);
  }

  void _unbindPointer() {
    final pointer = _pointer;
    if (pointer == null) return;
    GestureBinding.instance.pointerRouter.removeRoute(pointer, _route);
    _pointer = null;
  }

  void _route(PointerEvent event) {
    if (event is PointerMoveEvent) {
      _onMove(event.position);
    } else if (event is PointerUpEvent || event is PointerCancelEvent) {
      _unbindPointer();
      _onEnd(event.position);
    }
  }

  double _stackHeight() {
    final fan = widget.fanOffset;
    final cards = widget.cards;
    if (fan > 0) {
      if (cards.isEmpty) return widget.size.height;
      return (_cardTop(cards.length - 1) + widget.size.height).clamp(
        widget.size.height,
        double.infinity,
      );
    }
    return widget.size.height;
  }

  double _stackWidth() {
    final fanCount = _wasteFanCount();
    if (fanCount > 1) {
      return widget.size.width + _wasteFanX() * (fanCount - 1);
    }
    return widget.size.width;
  }

  Offset _cardLocal(Offset local, Size boxSize) {
    if (!widget.expandHitBox) return local;
    final dx = (boxSize.width - _stackWidth()) / 2;
    return local - Offset(dx, 0);
  }

  bool _onCards(Offset cardLocal) {
    return cardLocal.dx >= 0 &&
        cardLocal.dx <= _stackWidth() &&
        cardLocal.dy >= 0 &&
        cardLocal.dy <= _stackHeight();
  }

  void _onDown(Offset global, Offset local) {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    final boxSize = box?.size ?? Size(_stackWidth(), _stackHeight());
    final cardLocal = _cardLocal(local, boxSize);
    final localPile = widget.expandHitBox
        ? Offset((boxSize.width - _stackWidth()) / 2, 0)
        : Offset.zero;
    _gesture = _Gesture(
      start: global,
      cardIndex: _pickIndex(cardLocal.dy),
      pileOrigin: _toGlobal(box, _topOrigin(localPile), global - local),
      canDrag: _onCards(cardLocal),
    );
  }

  void _onMove(Offset global) {
    final g = _gesture;
    if (g == null) return;
    final delta = global - g.start;
    if (!g.canDrag) return;
    if (!g.dragging && delta.distance >= dragThreshold) {
      g.dragging = true;
      final cards = widget.cards;
      final lifted = widget.fanOffset > 0
          ? cards.sublist(g.cardIndex)
          : (cards.isEmpty ? const <PlayingCard>[] : [cards.last]);
      if (lifted.isEmpty) return;
      final box = _key.currentContext?.findRenderObject() as RenderBox?;
      final localPile = widget.expandHitBox && box != null
          ? Offset((box.size.width - _stackWidth()) / 2, 0)
          : Offset.zero;
      final localCard =
          _topOrigin(localPile) +
          Offset(0, widget.fanOffset > 0 ? _cardTop(g.cardIndex) : 0);
      widget.drag.setVisual(
        DragVisual(
          cards: lifted,
          origin: _toGlobal(box, localCard, g.pileOrigin),
          delta: delta,
          size: widget.size,
          fanOffset: widget.fanOffset,
          cardOffsets: [
            for (var i = 0; i < lifted.length; i++)
              _cardTop(g.cardIndex + i) - _cardTop(g.cardIndex),
          ],
        ),
      );
      setState(() {});
    }
    if (g.dragging) {
      widget.drag.updateOffset(delta);
    }
  }

  void _onEnd(Offset global) {
    final g = _gesture;
    final visual = widget.drag.visual;
    _gesture = null;
    widget.drag.setVisual(null);
    widget.drag.setHoldScroll(false);
    if (mounted && g?.dragging == true) setState(() {});
    if (g == null) return;

    if (g.dragging) {
      var target = widget.hits.hitTest(global);
      if (target == null && visual != null) {
        final fan = visual.fanOffset;
        final box = _key.currentContext?.findRenderObject() as RenderBox?;
        final localSize = Size(visual.size.width, visual.stackSpan);
        late final Rect cardRect;
        if (box != null && box.hasSize && box.attached) {
          final localPile = widget.expandHitBox
              ? Offset((box.size.width - _stackWidth()) / 2, 0)
              : Offset.zero;
          final localCard =
              _topOrigin(localPile) +
              Offset(0, fan > 0 ? _cardTop(g.cardIndex) : 0);
          cardRect = globalAabb(box, localCard & localSize).shift(
            (visual.origin + visual.delta) - box.localToGlobal(localCard),
          );
        } else {
          cardRect = Rect.fromLTWH(
            visual.origin.dx + visual.delta.dx,
            visual.origin.dy + visual.delta.dy,
            localSize.width,
            localSize.height,
          );
        }
        target = widget.hits.hitTestRect(cardRect);
      }
      if (target != null && !target.sameAs(widget.pile)) {
        widget.onDrop(target, widget.pile, g.cardIndex);
        _lastTapAt = null;
        return;
      }
      if ((global - g.start).distance < dragThreshold * 2) {
        _fireTapOrDouble(g.cardIndex);
      }
      return;
    }
    if (!g.canDrag) return;
    _fireTapOrDouble(g.cardIndex);
  }

  @override
  Widget build(BuildContext context) {
    _registerBox();
    WidgetsBinding.instance.addPostFrameCallback((_) => _registerBox());
    final dragging = widget.drag.visual != null && _gesture?.dragging == true;
    final fan = widget.fanOffset;
    final cards = widget.cards;
    final height = _stackHeight();
    final fanCount = _wasteFanCount();
    final fanX = _wasteFanX();
    final width = _stackWidth();
    final fanCards = fanCount > 1
        ? widget.cards.sublist(widget.cards.length - fanCount)
        : const <PlayingCard>[];

    final stack = SizedBox(
      width: width,
      height: height,
      child: fan > 0
          ? Stack(
              clipBehavior: Clip.none,
              children: [
                if (cards.isEmpty)
                  CardView(size: widget.size, emptyLabel: widget.emptyLabel)
                else
                  for (var i = 0; i < cards.length; i++)
                    Positioned(
                      top: _cardTop(i),
                      left: 0,
                      child: Opacity(
                        opacity:
                            (dragging && i >= _gesture!.cardIndex) ||
                                widget.hiddenIds.contains(cards[i].id)
                            ? 0
                            : 1,
                        child: CardView(
                          card: cards[i],
                          size: widget.size,
                          selected: widget.selectedIds.contains(cards[i].id),
                        ),
                      ),
                    ),
              ],
            )
          : fanCount > 1
          ? Stack(
              clipBehavior: Clip.none,
              children: [
                for (var i = 0; i < fanCards.length; i++)
                  Positioned(
                    left: i * fanX,
                    top: 0,
                    child: Opacity(
                      opacity:
                          (dragging && i == fanCards.length - 1) ||
                              widget.hiddenIds.contains(fanCards[i].id)
                          ? 0
                          : 1,
                      child: CardView(
                        card: fanCards[i],
                        size: widget.size,
                        selected: widget.selectedIds.contains(fanCards[i].id),
                      ),
                    ),
                  ),
              ],
            )
          : Opacity(
              opacity: dragging ? 0 : 1,
              child: CardView(
                card: () {
                  for (var i = cards.length - 1; i >= 0; i--) {
                    if (!widget.hiddenIds.contains(cards[i].id)) {
                      return cards[i];
                    }
                  }
                  return null;
                }(),
                size: widget.size,
                emptyLabel: widget.emptyLabel,
                selected:
                    cards.isNotEmpty &&
                    !widget.hiddenIds.contains(cards.last.id) &&
                    widget.selectedIds.contains(cards.last.id),
              ),
            ),
    );

    final child = widget.expandHitBox
        ? LayoutBuilder(
            builder: (context, constraints) {
              return SizedBox(
                width: constraints.maxWidth,
                height: math.max(constraints.maxHeight, height),
                child: Align(alignment: Alignment.topCenter, child: stack),
              );
            },
          )
        : stack;

    return Listener(
      key: _key,
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        _bindPointer(e.pointer);
        _onDown(e.position, e.localPosition);
        if (_gesture?.canDrag == true) widget.drag.setHoldScroll(true);
      },
      child: child,
    );
  }
}

class StockPile extends StatelessWidget {
  const StockPile({
    super.key,
    required this.count,
    required this.size,
    required this.onDraw,
  });

  final int count;
  final CardSize size;
  final VoidCallback onDraw;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onDraw,
      child: CardView(
        card: count > 0
            ? const PlayingCard(
                id: 'stock',
                suit: 'spades',
                rank: 1,
                faceUp: false,
              )
            : null,
        size: size,
        emptyLabel: count > 0 ? null : '↻',
      ),
    );
  }
}

class _Gesture {
  _Gesture({
    required this.start,
    required this.cardIndex,
    required this.pileOrigin,
    required this.canDrag,
  });

  final Offset start;
  final int cardIndex;
  final Offset pileOrigin;
  final bool canDrag;
  bool dragging = false;
}
