/// Hint cursor and ghost play for a Variant table.
library;

import '../play.dart';
import 'table_shell.dart';

class TableHintSession {
  HintCursor? cursor;
  TableHintPlay? ghostPlay;

  bool get hintEmpty => cursor?.isEmpty ?? true;

  void rebuild(List<HintPlay> plays) {
    cursor = HintCursor(plays);
  }

  void cancelGhost({bool advance = false}) {
    if (advance) cursor?.advance();
    ghostPlay = null;
  }

  void onHint(List<HintPlay> Function() cycle) {
    final next = cursor ?? HintCursor(cycle());
    cursor = next;
    if (next.isEmpty) return;
    if (ghostPlay != null) {
      cancelGhost(advance: true);
      return;
    }
    final play = next.current;
    if (play == null) return;
    ghostPlay = TableHintPlay(
      from: play.from,
      cardIndex: play.cardIndex,
      onto: play.onto,
    );
  }

  void onGhostComplete() {
    cursor?.advance();
    ghostPlay = null;
  }
}
