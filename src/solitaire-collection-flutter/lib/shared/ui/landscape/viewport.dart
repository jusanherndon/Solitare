/// Presents a landscape table on a portrait window by rotating the long side.
library;

import 'package:flutter/widgets.dart';

class LandscapeViewport extends StatelessWidget {
  const LandscapeViewport({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width >= media.size.height) return child;
    final viewSize = Size(media.size.height, media.size.width);
    final viewPadding = EdgeInsets.fromLTRB(
      media.padding.top,
      media.padding.right,
      media.padding.bottom,
      media.padding.left,
    );
    return RotatedBox(
      quarterTurns: 1,
      child: SizedBox(
        width: viewSize.width,
        height: viewSize.height,
        child: MediaQuery(
          data: media.copyWith(size: viewSize, padding: viewPadding),
          child: child,
        ),
      ),
    );
  }
}
