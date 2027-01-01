import 'package:flutter/widgets.dart';

import '../cards.dart';
import '../pile_ref.dart';
import 'card_view.dart';

class DragVisual {
  const DragVisual({
    required this.cards,
    required this.origin,
    required this.delta,
    required this.size,
    required this.fanOffset,
    this.cardOffsets,
  });

  final List<PlayingCard> cards;
  final Offset origin;
  final Offset delta;
  final CardSize size;
  final double fanOffset;
  final List<double>? cardOffsets;

  double offsetFor(int index) {
    final offsets = cardOffsets;
    if (offsets != null && index < offsets.length) return offsets[index];
    return index * fanOffset;
  }

  double get stackSpan {
    if (cards.isEmpty) return size.height;
    return offsetFor(cards.length - 1) + size.height;
  }

  DragVisual copyWith({Offset? delta}) => DragVisual(
    cards: cards,
    origin: origin,
    delta: delta ?? this.delta,
    size: size,
    fanOffset: fanOffset,
    cardOffsets: cardOffsets,
  );
}

class DragController extends ChangeNotifier {
  DragVisual? visual;
  var holdScroll = false;

  void setHoldScroll(bool next) {
    if (holdScroll == next) return;
    holdScroll = next;
    notifyListeners();
  }

  void setVisual(DragVisual? next) {
    visual = next;
    notifyListeners();
  }

  void updateOffset(Offset delta) {
    final current = visual;
    if (current == null) return;
    visual = current.copyWith(delta: delta);
    notifyListeners();
  }
}

class DragOverlay extends StatefulWidget {
  const DragOverlay({super.key, required this.controller});
  final DragController controller;

  @override
  State<DragOverlay> createState() => _DragOverlayState();
}

class _DragOverlayState extends State<DragOverlay> {
  final _key = GlobalKey();

  Offset _toLocal(Offset global) {
    final box = _key.currentContext?.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize || !box.attached) return global;
    return box.globalToLocal(global);
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final visual = widget.controller.visual;
        if (visual == null) {
          return SizedBox.expand(key: _key);
        }
        final origin = _toLocal(visual.origin);
        final now = _toLocal(visual.origin + visual.delta);
        final delta = now - origin;
        return SizedBox.expand(
          key: _key,
          child: IgnorePointer(
            child: Stack(
              children: [
                for (var i = 0; i < visual.cards.length; i++)
                  Positioned(
                    left: origin.dx + delta.dx,
                    top: origin.dy + delta.dy + visual.offsetFor(i),
                    child: CardView(card: visual.cards[i], size: visual.size),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

Rect globalAabb(RenderBox box, Rect local) {
  final corners = [
    box.localToGlobal(local.topLeft),
    box.localToGlobal(local.topRight),
    box.localToGlobal(local.bottomLeft),
    box.localToGlobal(local.bottomRight),
  ];
  var left = corners.first.dx;
  var top = corners.first.dy;
  var right = left;
  var bottom = top;
  for (final corner in corners.skip(1)) {
    if (corner.dx < left) left = corner.dx;
    if (corner.dy < top) top = corner.dy;
    if (corner.dx > right) right = corner.dx;
    if (corner.dy > bottom) bottom = corner.dy;
  }
  return Rect.fromLTRB(left, top, right, bottom);
}

class HitRegistry {
  static const dropSlop = 12.0;

  final _boxes = <PileRef, RenderBox>{};

  void register(PileRef pile, RenderBox? box) {
    if (box == null) {
      _boxes.remove(pile);
    } else {
      _boxes[pile] = box;
    }
  }

  Rect? _rect(RenderBox box) {
    if (!box.hasSize || !box.attached) return null;
    return globalAabb(box, Offset.zero & box.size).inflate(dropSlop);
  }

  PileRef? hitTest(Offset global) {
    PileRef? best;
    var bestDist = double.infinity;
    for (final entry in _boxes.entries) {
      final rect = _rect(entry.value);
      if (rect == null || !rect.contains(global)) continue;
      final dist = (rect.center - global).distance;
      if (dist < bestDist) {
        bestDist = dist;
        best = entry.key;
      }
    }
    return best;
  }

  /// Drop onto the pile whose hit box overlaps [card] the most.
  PileRef? hitTestRect(Rect card) {
    PileRef? best;
    var bestArea = 0.0;
    for (final entry in _boxes.entries) {
      final rect = _rect(entry.value);
      if (rect == null) continue;
      final overlap = rect.intersect(card);
      if (overlap.width <= 0 || overlap.height <= 0) continue;
      final area = overlap.width * overlap.height;
      if (area > bestArea) {
        bestArea = area;
        best = entry.key;
      }
    }
    return best;
  }

  Offset? origin(PileRef pile) {
    return toGlobal(pile, Offset.zero);
  }

  Offset? toGlobal(PileRef pile, Offset local) {
    final box = _boxes[pile];
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(local);
  }

  RenderBox? boxOf(PileRef pile) {
    final box = _boxes[pile];
    if (box == null || !box.hasSize || !box.attached) return null;
    return box;
  }

  Size? size(PileRef pile) {
    final box = _boxes[pile];
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.size;
  }
}
