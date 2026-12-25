/// Spider Loss: no useful Tableau move and no legal Stock deal.
/// Idle same-suit rehomes do not block a Loss.
library;

import 'rules.dart';

bool isLoss(GameState state) =>
    !state.won && !hasProgressTableauMove(state) && !canDealStock(state);
