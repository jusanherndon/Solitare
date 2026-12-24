/// Spider Loss: no legal Tableau move and no legal Stock deal.
library;

import 'rules.dart';

bool isLoss(GameState state) =>
    !state.won && !hasTableauMove(state) && !canDealStock(state);
