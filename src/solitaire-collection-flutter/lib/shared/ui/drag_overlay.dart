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
  });

  final List<PlayingCard> cards;
  final Offset origin;
  final Offset delta;
  final CardSize size;
  final double fanOffset;

  DragVisual copyWith({Offset? delta}) => DragVisual(
    cards: cards,
    origin: origin,
    delta: delta ?? this.delta,
    size: size,
    fanOffset: fanOffset,
  );
}

class DragController extends ChangeNotifier {
  DragVisual? visual;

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

class DragOverlay extends StatelessWidget {
  const DragOverlay({super.key, required this.controller});
  final DragController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final visual = controller.visual;
        if (visual == null) return const SizedBox.shrink();
        return IgnorePointer(
          child: Stack(
            children: [
              for (var i = 0; i < visual.cards.length; i++)
                Positioned(
                  left: visual.origin.dx + visual.delta.dx,
                  top:
                      visual.origin.dy + visual.delta.dy + i * visual.fanOffset,
                  child: CardView(card: visual.cards[i], size: visual.size),
                ),
            ],
          ),
        );
      },
    );
  }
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
    final origin = box.localToGlobal(Offset.zero);
    return (origin & box.size).inflate(dropSlop);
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
    final box = _boxes[pile];
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.localToGlobal(Offset.zero);
  }

  Size? size(PileRef pile) {
    final box = _boxes[pile];
    if (box == null || !box.hasSize || !box.attached) return null;
    return box.size;
  }
}
