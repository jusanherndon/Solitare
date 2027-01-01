/// Solitaire Collection app: Collection screen and table.
library;

import 'dart:async';
import 'dart:math';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import 'klondike/deal.dart';
import 'klondike/debug_log.dart';
import 'klondike/history.dart';
import 'klondike/resume_store.dart';
import 'klondike/rules.dart';
import 'shared/settings_store.dart';
import 'klondike/adapter.dart';
import 'host.dart' as host;
import 'shared/variant.dart';
import 'spider/adapter.dart';
import 'spider/deal.dart' as spider_deal;
import 'spider/debug_log.dart' as spider_debug;
import 'spider/history.dart' as spider;
import 'spider/rules.dart' as spider_rules;
import 'spider/table.dart';
import 'spider/winning_deal.dart' as spider_winning;
import 'shared/ui/landscape/viewport.dart';
import 'ui/chrome/chrome_nav.dart';
import 'ui/chrome/collection_screen.dart';
import 'ui/chrome/chrome.dart';
import 'klondike/table.dart';

void main() {
  runApp(SolitaireCollectionApp());
}

enum _Screen {
  collection,
  about,
  settings,
  table,
  finish,
  finishing,
  win,
  loss,
}

class SolitaireCollectionApp extends StatelessWidget {
  SolitaireCollectionApp({
    super.key,
    ResumeStore? store,
    SettingsStore? settings,
    host.OpenUrl? openUrl,
    Random? winningDealRandom,
  }) : store = store ?? FileResumeStore(),
       settings = settings ?? FileSettingsStore(),
       openUrl = openUrl ?? host.openUrl,
       winningDealRandom = winningDealRandom ?? Random();

  final ResumeStore store;
  final SettingsStore settings;
  final host.OpenUrl openUrl;
  final Random winningDealRandom;

  @override
  Widget build(BuildContext context) {
    return WidgetsApp(
      color: const Color(0xFF1F6B45),
      debugShowCheckedModeBanner: false,
      pageRouteBuilder: <T>(settings, builder) {
        return PageRouteBuilder<T>(
          settings: settings,
          pageBuilder: (context, _, _) => builder(context),
        );
      },
      home: CollectionSession(
        store: store,
        settings: settings,
        openUrl: openUrl,
        winningDealRandom: winningDealRandom,
      ),
    );
  }
}

class CollectionSession extends StatefulWidget {
  const CollectionSession({
    super.key,
    required this.store,
    required this.settings,
    required this.openUrl,
    required this.winningDealRandom,
  });

  final ResumeStore store;
  final SettingsStore settings;
  final host.OpenUrl openUrl;
  final Random winningDealRandom;

  @override
  State<CollectionSession> createState() => _CollectionSessionState();
}

class _CollectionSessionState extends State<CollectionSession> {
  _Screen _screen = _Screen.collection;
  int _collectionPage = 0;
  String _playVariant = klondikeVariantId;
  GameMeta? _saved;
  GameMeta? _table;
  spider.GameMeta? _spiderSaved;
  spider.GameMeta? _spiderTable;
  bool _confirm = false;
  bool _confirmWinning = false;
  bool _booted = false;
  bool _drawThree = false;
  bool _fastFinish = false;
  bool _leftHanded = false;
  bool _wasteOnLeft = false;
  bool _suitOrder = false;
  bool _debug = false;
  int _spiderSuits = 1;
  String? _debugNotice;
  final _klondike = const KlondikeAdapter();
  final _spider = const SpiderAdapter();

  bool get _onSpiderPage =>
      collectionVariants[_collectionPage].id == spiderVariantId;

  bool get _playingSpider => _playVariant == spiderVariantId;

  /// Settings Debug follows the Collection page. Table overlays follow the Game.
  bool get _debugSpider => switch (_screen) {
    _Screen.table ||
    _Screen.finish ||
    _Screen.finishing ||
    _Screen.win ||
    _Screen.loss => _playingSpider,
    _Screen.collection || _Screen.about || _Screen.settings => _onSpiderPage,
  };

  GameMeta? get _debugKlondikeMeta => _table ?? _saved;

  spider.GameMeta? get _debugSpiderMeta => _spiderTable ?? _spiderSaved;

  spider_rules.SuitCount get _suitCount => switch (_spiderSuits) {
    2 => spider_rules.SuitCount.two,
    4 => spider_rules.SuitCount.four,
    _ => spider_rules.SuitCount.one,
  };

  @override
  void initState() {
    super.initState();
    unawaited(_boot());
  }

  Future<void> _boot() async {
    GameMeta? saved;
    spider.GameMeta? spiderSaved;
    var drawThree = false;
    var fastFinish = false;
    var leftHanded = false;
    var wasteOnLeft = false;
    var suitOrder = false;
    var debug = false;
    var spiderSuits = 1;
    var lastVariant = klondikeVariantId;
    try {
      saved = await widget.store.load(klondikeVariantId);
      spiderSaved = await widget.store.loadSpider();
      drawThree = await widget.settings.loadDrawThree();
      fastFinish = await widget.settings.loadFastFinish();
      leftHanded = await widget.settings.loadLeftHanded();
      wasteOnLeft = await widget.settings.loadWasteOnLeft();
      suitOrder = await widget.settings.loadSuitOrder();
      debug = await widget.settings.loadDebug();
      spiderSuits = await widget.settings.loadSpiderSuits();
      lastVariant = await widget.settings.loadLastVariant();
    } on Object {
      // File stores need dart:io; still open the Collection screen.
    }
    if (!mounted) return;
    setState(() {
      _saved = saved == null
          ? null
          : _klondike.applySuitOrder(saved, suitOrder);
      _spiderSaved = spiderSaved;
      _drawThree = drawThree;
      _fastFinish = fastFinish;
      _leftHanded = leftHanded;
      _wasteOnLeft = wasteOnLeft;
      _suitOrder = suitOrder;
      _debug = debug;
      _spiderSuits = spiderSuits;
      _collectionPage = lastVariant == spiderVariantId ? 1 : 0;
      _playVariant = lastVariant == spiderVariantId
          ? spiderVariantId
          : klondikeVariantId;
      _booted = true;
    });
  }

  Future<void> _rememberVariant(String variantId) {
    return widget.settings.saveLastVariant(variantId);
  }

  Future<void> _persistUnfinished(GameMeta meta) async {
    _saved = meta;
    await widget.store.save(meta, klondikeVariantId);
  }

  Future<void> _persistSpider(spider.GameMeta meta) async {
    _spiderSaved = meta;
    await widget.store.saveSpider(meta);
  }

  Future<void> _clearSaved() async {
    _saved = null;
    await widget.store.clear(klondikeVariantId);
  }

  Future<void> _clearSpiderSaved() async {
    _spiderSaved = null;
    await widget.store.clearSpider();
  }

  void _dealToTable({bool fromPool = false, int? seed}) {
    final spiderDeal =
        _onSpiderPage || (_playingSpider && _screen != _Screen.collection);
    if (spiderDeal) {
      _dealSpider(fromPool: fromPool, seed: seed);
      return;
    }
    final drawType = _drawThree ? DrawType.drawThree : DrawType.drawOne;
    final used = fromPool
        ? _klondike.winningDealSeed(drawType, widget.winningDealRandom)
        : seed ?? DateTime.now().millisecondsSinceEpoch;
    final meta = _klondike.deal(
      seed: used,
      drawType: drawType,
      suitOrderedFoundations: _suitOrder,
    );
    unawaited(_rememberVariant(klondikeVariantId));
    setState(() {
      _playVariant = klondikeVariantId;
      _table = meta;
      _spiderTable = null;
      _screen = _Screen.table;
      _confirm = false;
      _confirmWinning = false;
      _debugNotice = null;
    });
    unawaited(_persistUnfinished(meta));
  }

  void _dealSpider({bool fromPool = false, int? seed}) {
    final used = fromPool
        ? spider_winning.pickWinningDealSeed(
            _suitCount,
            widget.winningDealRandom,
          )
        : seed ?? DateTime.now().millisecondsSinceEpoch;
    final meta = _spider.deal(seed: used, suitCount: _suitCount);
    unawaited(_rememberVariant(spiderVariantId));
    setState(() {
      _playVariant = spiderVariantId;
      _spiderTable = meta;
      _table = null;
      _screen = _Screen.table;
      _confirm = false;
      _confirmWinning = false;
      _debugNotice = null;
    });
    unawaited(_persistSpider(meta));
  }

  Future<void> _setDebugNotice(String notice) async {
    if (!mounted) return;
    setState(() => _debugNotice = notice);
  }

  Future<void> _copySeed() async {
    final seed = _debugSpider
        ? _debugSpiderMeta?.present.seed
        : _debugKlondikeMeta?.present.seed;
    if (seed == null) {
      await _setDebugNotice('No seed. Deal a Game first.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: '$seed'));
    await _setDebugNotice('Copied seed $seed');
  }

  Future<void> _dealClipboardSeed() async {
    final data = await Clipboard.getData('text/plain');
    final seed = int.tryParse(data?.text?.trim() ?? '');
    if (seed == null) {
      await _setDebugNotice('Clipboard is not a seed.');
      return;
    }
    _dealToTable(seed: seed);
    await _setDebugNotice('Dealt seed $seed');
  }

  Future<void> _copyGame() async {
    if (_debugSpider) {
      final table = _debugSpiderMeta;
      if (table == null) {
        await _setDebugNotice('No Game to copy.');
        return;
      }
      await Clipboard.setData(ClipboardData(text: _spider.encode(table)));
      await _setDebugNotice('Copied Game snapshot');
      return;
    }
    final table = _debugKlondikeMeta;
    if (table == null) {
      await _setDebugNotice('No Game to copy.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: _klondike.encode(table)));
    await _setDebugNotice('Copied Game snapshot');
  }

  Future<void> _loadGame() async {
    final data = await Clipboard.getData('text/plain');
    final raw = data?.text;
    if (raw == null || raw.trim().isEmpty) {
      await _setDebugNotice('Clipboard is empty.');
      return;
    }
    try {
      if (_debugSpider) {
        final meta = _spider.decode(raw);
        setState(() {
          _playVariant = spiderVariantId;
          _spiderTable = meta;
          _table = null;
          _screen = _spiderPlayScreen(meta);
          _confirm = false;
          _confirmWinning = false;
          _debugNotice = 'Loaded Game';
        });
        if (_screen == _Screen.win || _screen == _Screen.loss) {
          unawaited(_clearSpiderSaved());
          return;
        }
        unawaited(_persistSpider(meta));
        return;
      }
      final meta = _klondike.applySuitOrder(_klondike.decode(raw), _suitOrder);
      setState(() {
        _playVariant = klondikeVariantId;
        _table = meta;
        _spiderTable = null;
        _screen = _playScreen(meta);
        _confirm = false;
        _confirmWinning = false;
        _debugNotice = 'Loaded Game';
      });
      if (_screen == _Screen.win || _screen == _Screen.loss) {
        unawaited(_clearSaved());
        return;
      }
      unawaited(_persistUnfinished(meta));
    } on Object {
      await _setDebugNotice('Clipboard is not a Game snapshot.');
    }
  }

  Future<void> _copyMoves() async {
    if (_debugSpider) {
      final table = _debugSpiderMeta;
      if (table == null) {
        await _setDebugNotice('No Game. Deal one, or load a snapshot.');
        return;
      }
      await Clipboard.setData(
        ClipboardData(text: spider_debug.debugMoveLog(table)),
      );
      await _setDebugNotice('Copied moves');
      return;
    }
    final table = _debugKlondikeMeta;
    if (table == null) {
      await _setDebugNotice('No Game. Deal one, or load a snapshot.');
      return;
    }
    await Clipboard.setData(ClipboardData(text: debugMoveLog(table)));
    await _setDebugNotice('Copied moves');
  }

  bool _offersFinish(GameMeta meta) =>
      _klondike.canFinish(meta.present) &&
      !meta.finishContinued &&
      !_klondike.won(meta.present);

  bool _offersSpiderFinish(spider.GameMeta meta) =>
      _spider.canFinish(meta.present) &&
      !meta.finishContinued &&
      !_spider.won(meta.present);

  _Screen _playScreen(GameMeta meta) {
    if (_klondike.won(meta.present)) return _Screen.win;
    if (_offersFinish(meta)) return _Screen.finish;
    if (_klondike.isLoss(meta.present)) return _Screen.loss;
    return _Screen.table;
  }

  _Screen _spiderPlayScreen(spider.GameMeta meta) {
    if (_spider.won(meta.present)) return _Screen.win;
    if (_offersSpiderFinish(meta)) return _Screen.finish;
    if (_spider.isLoss(meta.present)) return _Screen.loss;
    return _Screen.table;
  }

  void _onAction(MetaAction action) {
    final current = _table;
    if (current == null) return;
    final next = _klondike.reduce(current, action);
    if (_screen == _Screen.finishing) {
      setState(() => _table = next);
      if (next.present.won) {
        setState(() => _screen = _Screen.win);
        unawaited(_clearSaved());
      }
      return;
    }
    final screen = _playScreen(next);
    setState(() {
      _table = next;
      _screen = screen;
    });
    if (screen == _Screen.win || screen == _Screen.loss) {
      unawaited(_clearSaved());
      return;
    }
    unawaited(_persistUnfinished(next));
  }

  void _onSpiderAction(spider.MetaAction action) {
    final current = _spiderTable;
    if (current == null) return;
    final next = _spider.reduce(current, action);
    if (_screen == _Screen.finishing) {
      setState(() => _spiderTable = next);
      if (next.present.won) {
        setState(() => _screen = _Screen.win);
        unawaited(_clearSpiderSaved());
      }
      return;
    }
    final screen = _spiderPlayScreen(next);
    setState(() {
      _spiderTable = next;
      _screen = screen;
    });
    if (screen == _Screen.win || screen == _Screen.loss) {
      unawaited(_clearSpiderSaved());
      return;
    }
    unawaited(_persistSpider(next));
  }

  bool get _wouldDiscard {
    if (_screen == _Screen.table ||
        _screen == _Screen.finish ||
        _screen == _Screen.finishing) {
      return true;
    }
    if (_onSpiderPage) return _spiderSaved != null;
    return _saved != null;
  }

  void _requestDeal({required bool fromPool, required bool wouldDiscard}) {
    if (wouldDiscard) {
      setState(() {
        _confirm = true;
        _confirmWinning = fromPool;
      });
      return;
    }
    _dealToTable(fromPool: fromPool);
  }

  int get _startPage => _playingSpider ? 1 : 0;

  ChromeNav _nav(BuildContext context) {
    return ChromeNav(
      showResume: _onSpiderPage ? _spiderSaved != null : _saved != null,
      bottomInset: MediaQuery.paddingOf(context).bottom,
      onNewGame: () =>
          _requestDeal(fromPool: false, wouldDiscard: _wouldDiscard),
      onWinningDeal: () =>
          _requestDeal(fromPool: true, wouldDiscard: _wouldDiscard),
      onResume: () => setState(() {
        if (_onSpiderPage) {
          final saved = _spiderSaved;
          if (saved == null) return;
          unawaited(_rememberVariant(spiderVariantId));
          _playVariant = spiderVariantId;
          _spiderTable = saved;
          _table = null;
          _screen = _spiderPlayScreen(saved);
          return;
        }
        final saved = _saved;
        if (saved == null) return;
        final table = _klondike.applySuitOrder(saved, _suitOrder);
        unawaited(_rememberVariant(klondikeVariantId));
        _playVariant = klondikeVariantId;
        _table = table;
        _spiderTable = null;
        _screen = _playScreen(table);
      }),
      onAbout: () => setState(() => _screen = _Screen.about),
      onSettings: () => setState(() => _screen = _Screen.settings),
      settingsVariantId: collectionVariants[_collectionPage].id,
      drawThree: _drawThree,
      onToggleDrawThree: () {
        final next = !_drawThree;
        setState(() => _drawThree = next);
        unawaited(widget.settings.saveDrawThree(next));
      },
      fastFinish: _fastFinish,
      onToggleFastFinish: () {
        final next = !_fastFinish;
        setState(() => _fastFinish = next);
        unawaited(widget.settings.saveFastFinish(next));
      },
      leftHanded: _leftHanded,
      onToggleLeftHanded: () {
        final next = !_leftHanded;
        setState(() => _leftHanded = next);
        unawaited(widget.settings.saveLeftHanded(next));
      },
      wasteOnLeft: _wasteOnLeft,
      onToggleWasteOnLeft: () {
        final next = !_wasteOnLeft;
        setState(() => _wasteOnLeft = next);
        unawaited(widget.settings.saveWasteOnLeft(next));
      },
      suitOrder: _suitOrder,
      onToggleSuitOrder: () {
        final next = !_suitOrder;
        setState(() {
          _suitOrder = next;
          final table = _table;
          if (table != null) {
            _table = _klondike.applySuitOrder(table, next);
          }
          final saved = _saved;
          if (saved != null) {
            _saved = _klondike.applySuitOrder(saved, next);
          }
        });
        unawaited(widget.settings.saveSuitOrder(next));
        final saved = _saved;
        if (saved != null) unawaited(_persistUnfinished(saved));
      },
      spiderSuits: _spiderSuits,
      onSpiderSuits: (suits) {
        final next = normalizeSpiderSuits(suits);
        setState(() => _spiderSuits = next);
        unawaited(widget.settings.saveSpiderSuits(next));
      },
      debug: _debug,
      onToggleDebug: () {
        final next = !_debug;
        setState(() {
          _debug = next;
          _debugNotice = null;
        });
        unawaited(widget.settings.saveDebug(next));
      },
      debugLine: _debugSpider
          ? (_debugSpiderMeta == null
                ? null
                : spider_deal.debugGameLine(
                    _debugSpiderMeta!.present,
                    undos: _debugSpiderMeta!.past.length,
                  ))
          : (_debugKlondikeMeta == null
                ? null
                : debugGameLine(
                    _debugKlondikeMeta!.present,
                    undos: _debugKlondikeMeta!.past.length,
                  )),
      debugNotice: _debugNotice,
      onCopySeed: () {
        unawaited(_copySeed());
      },
      onDealClipboardSeed: () {
        unawaited(_dealClipboardSeed());
      },
      onCopyGame: () {
        unawaited(_copyGame());
      },
      onLoadGame: () {
        unawaited(_loadGame());
      },
      onCopyMoves: () {
        unawaited(_copyMoves());
      },
      onBackToStart: () => setState(() {
        _screen = _Screen.collection;
      }),
      onSupport: () {
        unawaited(widget.openUrl(host.supportMailto));
      },
      onSource: () {
        unawaited(widget.openUrl(host.sourceUrl));
      },
      onPrivacy: () {
        unawaited(widget.openUrl(host.privacyUrl));
      },
      onWinStart: () {
        if (_playingSpider) {
          unawaited(_clearSpiderSaved());
        } else {
          unawaited(_clearSaved());
        }
        setState(() {
          _table = null;
          _spiderTable = null;
          _collectionPage = _startPage;
          _screen = _Screen.collection;
        });
      },
      onWinNewGame: () => _dealToTable(),
      onWinWinningDeal: () => _dealToTable(fromPool: true),
      onLossStart: () {
        if (_playingSpider) {
          unawaited(_clearSpiderSaved());
        } else {
          unawaited(_clearSaved());
        }
        setState(() {
          _table = null;
          _spiderTable = null;
          _collectionPage = _startPage;
          _screen = _Screen.collection;
        });
      },
      onLossNewGame: () => _dealToTable(),
      onLossWinningDeal: () => _dealToTable(fromPool: true),
      onLossUndo: () {
        if (_playingSpider) {
          _onSpiderAction(const spider.UndoMetaAction());
          return;
        }
        _onAction(const UndoMetaAction());
      },
      confirmActionLabel: _confirmWinning ? 'Winning deal' : 'New Game',
      onConfirmDiscard: () => _dealToTable(fromPool: _confirmWinning),
      onCancelConfirm: () => setState(() {
        _confirm = false;
        _confirmWinning = false;
      }),
      onFinish: () => setState(() => _screen = _Screen.finishing),
      onContinueFinish: () {
        if (_playingSpider) {
          _onSpiderAction(const spider.ContinueFinishMetaAction());
          return;
        }
        _onAction(const ContinueFinishMetaAction());
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!_booted) {
      return const ColoredBox(color: Color(0xFF1F6B45));
    }
    final nav = _nav(context);
    final table = _table;
    final spiderTable = _spiderTable;
    final showTable =
        _screen != _Screen.collection &&
        _screen != _Screen.about &&
        _screen != _Screen.settings;
    return ColoredBox(
      color: _playingSpider ? spiderFelt : const Color(0xFF1F6B45),
      child: Stack(
        children: [
          if (showTable && _playingSpider && spiderTable != null)
            LandscapeViewport(
              child: Stack(
                children: [
                  SpiderTable(
                    meta: spiderTable,
                    playEnabled: _screen == _Screen.table,
                    finishing: _screen == _Screen.finishing,
                    fastFinish: _fastFinish,
                    leftHanded: _leftHanded,
                    debug: _debug,
                    onAction: _onSpiderAction,
                    onStart: () {
                      final m = _spiderTable;
                      if (m == null) return;
                      unawaited(_persistSpider(m));
                      setState(() {
                        _confirm = false;
                        _collectionPage = 1;
                        _screen = _Screen.collection;
                      });
                    },
                    onRequestNewGame: () =>
                        _requestDeal(fromPool: false, wouldDiscard: true),
                  ),
                  if (_screen == _Screen.finish) FinishOverlay(nav: nav),
                  if (_screen == _Screen.win) WinOverlay(nav: nav),
                  if (_screen == _Screen.loss) LossOverlay(nav: nav),
                ],
              ),
            ),
          if (showTable && !_playingSpider && table != null)
            Stack(
              children: [
                KlondikeTable(
                  meta: table,
                  playEnabled: _screen == _Screen.table,
                  finishing: _screen == _Screen.finishing,
                  fastFinish: _fastFinish,
                  leftHanded: _leftHanded,
                  wasteOnLeft: _wasteOnLeft,
                  debug: _debug,
                  onAction: _onAction,
                  onStart: () {
                    final m = _table;
                    if (m == null) return;
                    unawaited(_persistUnfinished(m));
                    setState(() {
                      _confirm = false;
                      _collectionPage = 0;
                      _screen = _Screen.collection;
                    });
                  },
                  onRequestNewGame: () =>
                      _requestDeal(fromPool: false, wouldDiscard: true),
                ),
                if (_screen == _Screen.finish) FinishOverlay(nav: nav),
                if (_screen == _Screen.win) WinOverlay(nav: nav),
                if (_screen == _Screen.loss) LossOverlay(nav: nav),
              ],
            ),
          if (_screen == _Screen.collection)
            CollectionScreen(
              nav: nav,
              page: _collectionPage,
              onPage: (i) => setState(() => _collectionPage = i),
            ),
          if (_screen == _Screen.about) AboutScreen(nav: nav),
          if (_screen == _Screen.settings) SettingsScreen(nav: nav),
          if (_confirm) ConfirmOverlay(nav: nav),
        ],
      ),
    );
  }
}
