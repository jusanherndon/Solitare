/// Spider Loss: no active Hint and no legal Stock deal.
/// Repeats of a seen face-up table do not block a Loss.
library;

import 'hint.dart';
import 'rules.dart';

bool isLoss(GameState state) =>
    !state.won && !hasActiveHint(state) && !canDealStock(state);
