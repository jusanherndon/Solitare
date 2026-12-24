/// Collection screen: swipe between Variant start pages.
library;

import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../../klondike/deal.dart';
import '../../klondike/rules.dart';
import '../../shared/ui/board_metrics.dart';
import '../../shared/ui/card_view.dart';
import '../../shared/variant.dart';
import 'about_copy.dart';
import 'chrome_nav.dart';

const _cream = Color(0xFFF7F3EA);
const _gold = Color(0xFFFFD54F);

class CollectionScreen extends StatefulWidget {
  const CollectionScreen({
    super.key,
    required this.nav,
    this.page = 0,
    this.onPage,
  });

  final ChromeNav nav;
  final int page;
  final ValueChanged<int>? onPage;

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  late final PageController _controller = PageController(
    initialPage: widget.page,
  );
  late int _page = widget.page;

  @override
  void didUpdateWidget(CollectionScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.page != _page && widget.page != oldWidget.page) {
      _page = widget.page;
      if (_controller.hasClients) {
        _controller.jumpToPage(widget.page);
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    return PageView(
      controller: _controller,
      onPageChanged: (i) {
        setState(() => _page = i);
        widget.onPage?.call(i);
      },
      children: [
        for (final variant in collectionVariants)
          switch (variant.id) {
            klondikeVariantId => _KlondikeStartPage(
              nav: widget.nav,
              page: _page,
              onSelectPage: _goTo,
            ),
            spiderVariantId => _SpiderStartPage(
              nav: widget.nav,
              page: _page,
              onSelectPage: _goTo,
            ),
            _ => const SizedBox.shrink(),
          },
      ],
    );
  }
}

class _KlondikeStartPage extends StatelessWidget {
  const _KlondikeStartPage({
    required this.nav,
    required this.page,
    required this.onSelectPage,
  });

  final ChromeNav nav;
  final int page;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    return _StartPage(
      felt: klondikeFelt,
      backdrop: const _KlondikeBoardBackdrop(),
      pageLabel: '1 / 2',
      title: klondikeStartTitle,
      page: page,
      onSelectPage: onSelectPage,
      bottomInset: nav.bottomInset,
      actions: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _StartBtn(
                  'New Game',
                  filled: true,
                  onTap: nav.onNewGame,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _StartBtn('Winning deal', onTap: nav.onWinningDeal),
              ),
            ],
          ),
          if (nav.showResume) ...[
            const SizedBox(height: 10),
            _StartBtn('Resume', onTap: nav.onResume),
          ],
          const SizedBox(height: 10),
          _StartBtn('Settings', onTap: nav.onSettings),
          const SizedBox(height: 10),
          _StartBtn('About', onTap: nav.onAbout),
        ],
      ),
    );
  }
}

class _SpiderStartPage extends StatelessWidget {
  const _SpiderStartPage({
    required this.nav,
    required this.page,
    required this.onSelectPage,
  });

  final ChromeNav nav;
  final int page;
  final ValueChanged<int> onSelectPage;

  @override
  Widget build(BuildContext context) {
    return _StartPage(
      felt: spiderFelt,
      backdrop: const _SpiderBoardBackdrop(),
      pageLabel: '2 / 2',
      title: spiderStartTitle,
      page: page,
      onSelectPage: onSelectPage,
      bottomInset: nav.bottomInset,
      actions: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: _StartBtn('New Game', filled: true, onTap: () {}),
              ),
              const SizedBox(width: 8),
              Expanded(child: _StartBtn('Winning deal', onTap: () {})),
            ],
          ),
          const SizedBox(height: 10),
          _StartBtn('Settings', onTap: nav.onSettings),
          const SizedBox(height: 10),
          _StartBtn('About', onTap: nav.onAbout),
          const SizedBox(height: 10),
          const Text(
            'Spider stub — play is not built yet.',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Color(0xCCF7F3EA),
              fontSize: 15,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _StartPage extends StatelessWidget {
  const _StartPage({
    required this.felt,
    required this.backdrop,
    required this.pageLabel,
    required this.title,
    required this.page,
    required this.onSelectPage,
    required this.bottomInset,
    required this.actions,
  });

  final Color felt;
  final Widget backdrop;
  final String pageLabel;
  final String title;
  final int page;
  final ValueChanged<int> onSelectPage;
  final double bottomInset;
  final Widget actions;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: felt,
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(child: backdrop),
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  felt.withValues(alpha: 0.28),
                  felt.withValues(alpha: 0.62),
                  felt.withValues(alpha: 0.78),
                ],
              ),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              28,
              MediaQuery.paddingOf(context).top + 20,
              28,
              bottomInset + 20,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  pageLabel,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xCCF7F3EA),
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const Spacer(),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: _cream,
                    fontSize: 36,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                actions,
                const SizedBox(height: 18),
                _Dots(
                  count: collectionVariants.length,
                  page: page,
                  onSelect: onSelectPage,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _KlondikeBoardBackdrop extends StatelessWidget {
  const _KlondikeBoardBackdrop();

  @override
  Widget build(BuildContext context) {
    final game = dealGame(seed: 11);
    return Opacity(
      opacity: 0.42,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          10,
          MediaQuery.paddingOf(context).top + 28,
          10,
          8,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final layout = _BoardLayout.forWidth(
              constraints.maxWidth,
              columns: 7,
            );
            return FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.topCenter,
              child: SizedBox(
                width: constraints.maxWidth,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        _card(
                          game.stock.isEmpty ? null : game.stock.last,
                          layout,
                        ),
                        SizedBox(width: layout.gap),
                        _card(null, layout),
                        const Spacer(),
                        for (var i = 0; i < 4; i++) ...[
                          if (i > 0) SizedBox(width: layout.gap),
                          _card(null, layout),
                        ],
                      ],
                    ),
                    SizedBox(height: layout.gap * 2),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < game.tableau.length; i++) ...[
                          if (i > 0) SizedBox(width: layout.gap),
                          _PileFan(cards: game.tableau[i], layout: layout),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _SpiderBoardBackdrop extends StatelessWidget {
  const _SpiderBoardBackdrop();

  @override
  Widget build(BuildContext context) {
    final tableau = _spiderTableau();
    return Opacity(
      opacity: 0.42,
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          2,
          MediaQuery.paddingOf(context).top + 22,
          2,
          8,
        ),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final metrics = computeBoardMetrics(
              size: Size(constraints.maxWidth, constraints.maxHeight),
              padding: EdgeInsets.zero,
              fontScale: 1,
              touch: true,
              columns: 10,
              fanSlots: 5,
            );
            final card = CardSize(metrics.cardW, metrics.cardH);
            final runW = math.max(22.0, metrics.cardW * 0.78);
            final runH = runW * cardRatio;
            final runGap = 3.0;
            final stockStep = math.max(3.0, metrics.cardW * 0.12);
            final topH = metrics.cardH;
            final fanAvail = math.max(
              metrics.cardH,
              constraints.maxHeight - topH - metrics.gap * 2,
            );
            final fan = math.max(
              8.0,
              math.min(metrics.cardH * 0.42, (fanAvail - metrics.cardH) / 5),
            );
            return Column(
              children: [
                SizedBox(
                  height: topH,
                  child: Row(
                    children: [
                      for (var i = 0; i < 8; i++) ...[
                        if (i > 0) SizedBox(width: runGap),
                        CardView(size: CardSize(runW, runH)),
                      ],
                      const Spacer(),
                      SizedBox(
                        width: metrics.cardW + stockStep * 4,
                        height: metrics.cardH,
                        child: Stack(
                          children: [
                            for (var i = 0; i < 5; i++)
                              Positioned(
                                left: i * stockStep,
                                child: CardView(
                                  card: PlayingCard(
                                    id: 'spider-stock-$i',
                                    suit: 'spades',
                                    rank: 1,
                                    faceUp: false,
                                  ),
                                  size: card,
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: metrics.gap * 2),
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      for (var i = 0; i < tableau.length; i++) ...[
                        if (i > 0) SizedBox(width: metrics.gap),
                        Expanded(
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: _SpiderPileFan(
                              cards: tableau[i],
                              size: card,
                              fan: fan,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _BoardLayout {
  const _BoardLayout({
    required this.pad,
    required this.gap,
    required this.cardW,
    required this.cardH,
    required this.fan,
  });

  factory _BoardLayout.forWidth(double width, {required int columns}) {
    const pad = 0.0;
    final gap = columns >= 10 ? 3.0 : 5.0;
    final cardW = math.max(
      16.0,
      ((width - gap * (columns - 1)) / columns).floorToDouble(),
    );
    return _BoardLayout(
      pad: pad,
      gap: gap,
      cardW: cardW,
      cardH: cardW * 1.4,
      fan: math.max(8.0, cardW * 0.28),
    );
  }

  final double pad;
  final double gap;
  final double cardW;
  final double cardH;
  final double fan;

  CardSize get size => CardSize(cardW, cardH);
}

class _SpiderPileFan extends StatelessWidget {
  const _SpiderPileFan({
    required this.cards,
    required this.size,
    required this.fan,
  });

  final List<PlayingCard> cards;
  final CardSize size;
  final double fan;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return CardView(size: size);
    }
    final height = size.height + fan * (cards.length - 1);
    return SizedBox(
      width: size.width,
      height: height,
      child: Stack(
        children: [
          for (var i = 0; i < cards.length; i++)
            Positioned(
              top: i * fan,
              child: CardView(card: cards[i], size: size),
            ),
        ],
      ),
    );
  }
}

class _PileFan extends StatelessWidget {
  const _PileFan({required this.cards, required this.layout});

  final List<PlayingCard> cards;
  final _BoardLayout layout;

  @override
  Widget build(BuildContext context) {
    if (cards.isEmpty) {
      return _card(null, layout);
    }
    final height = layout.cardH + layout.fan * (cards.length - 1);
    return SizedBox(
      width: layout.cardW,
      height: height,
      child: Stack(
        children: [
          for (var i = 0; i < cards.length; i++)
            Positioned(top: i * layout.fan, child: _card(cards[i], layout)),
        ],
      ),
    );
  }
}

Widget _card(PlayingCard? card, _BoardLayout layout) {
  return CardView(card: card, size: layout.size);
}

List<List<PlayingCard>> _spiderTableau() {
  var n = 0;
  PlayingCard next({required bool faceUp}) {
    final card = PlayingCard(
      id: 'spider-$n',
      suit: suits[n % suits.length],
      rank: (n % 13) + 1,
      faceUp: faceUp,
    );
    n += 1;
    return card;
  }

  return [
    for (var col = 0; col < 10; col++)
      [
        for (var i = 0; i < (col < 4 ? 6 : 5); i++)
          next(faceUp: i == (col < 4 ? 5 : 4)),
      ],
  ];
}

class _Dots extends StatelessWidget {
  const _Dots({
    required this.count,
    required this.page,
    required this.onSelect,
  });
  final int count;
  final int page;
  final ValueChanged<int> onSelect;

  static final _labels = [
    for (final variant in collectionVariants) variant.title,
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        for (var i = 0; i < count; i++)
          Semantics(
            button: true,
            selected: i == page,
            label: _labels[i],
            child: GestureDetector(
              key: ValueKey('collection-page-$i'),
              behavior: HitTestBehavior.opaque,
              onTap: () => onSelect(i),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 6,
                  vertical: 10,
                ),
                child: Container(
                  width: i == page ? 18 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: i == page ? _gold : const Color(0x66FFFFFF),
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

class _StartBtn extends StatelessWidget {
  const _StartBtn(this.label, {required this.onTap, this.filled = false});
  final String label;
  final VoidCallback onTap;
  final bool filled;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: filled ? const Color(0xFF143D28) : const Color(0x59000000),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: filled ? _gold : const Color(0x40FFFFFF)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Color(0xFFFFFFFF),
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}
