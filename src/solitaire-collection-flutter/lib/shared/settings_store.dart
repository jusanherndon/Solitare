import 'dart:convert';
import 'dart:io';

import 'app_storage.dart';

abstract class SettingsStore {
  Future<bool> loadDrawThree();
  Future<void> saveDrawThree(bool drawThree);
  Future<bool> loadFastFinish();
  Future<void> saveFastFinish(bool fastFinish);
  Future<bool> loadLeftHanded();
  Future<void> saveLeftHanded(bool leftHanded);
  Future<bool> loadWasteOnLeft();
  Future<void> saveWasteOnLeft(bool wasteOnLeft);
  Future<bool> loadSuitOrder();
  Future<void> saveSuitOrder(bool suitOrder);
  Future<bool> loadDebug();
  Future<void> saveDebug(bool debug);
  Future<int> loadSpiderSuits();
  Future<void> saveSpiderSuits(int suits);
  Future<String> loadLastVariant();
  Future<void> saveLastVariant(String variantId);
}

int normalizeSpiderSuits(int suits) => suits == 2 || suits == 4 ? suits : 1;

String normalizeLastVariant(String? variantId) =>
    variantId == 'spider' ? 'spider' : 'klondike';

class MemorySettingsStore implements SettingsStore {
  MemorySettingsStore({
    bool drawThree = false,
    bool fastFinish = false,
    bool leftHanded = false,
    bool wasteOnLeft = false,
    bool suitOrder = false,
    bool debug = false,
    int spiderSuits = 1,
    String lastVariant = 'klondike',
  }) : _drawThree = drawThree,
       _fastFinish = fastFinish,
       _leftHanded = leftHanded,
       _wasteOnLeft = wasteOnLeft,
       _suitOrder = suitOrder,
       _debug = debug,
       _spiderSuits = normalizeSpiderSuits(spiderSuits),
       _lastVariant = normalizeLastVariant(lastVariant);

  bool _drawThree;
  bool _fastFinish;
  bool _leftHanded;
  bool _wasteOnLeft;
  bool _suitOrder;
  bool _debug;
  int _spiderSuits;
  String _lastVariant;

  @override
  Future<bool> loadDrawThree() async => _drawThree;

  @override
  Future<void> saveDrawThree(bool drawThree) async => _drawThree = drawThree;

  @override
  Future<bool> loadFastFinish() async => _fastFinish;

  @override
  Future<void> saveFastFinish(bool fastFinish) async =>
      _fastFinish = fastFinish;

  @override
  Future<bool> loadLeftHanded() async => _leftHanded;

  @override
  Future<void> saveLeftHanded(bool leftHanded) async =>
      _leftHanded = leftHanded;

  @override
  Future<bool> loadWasteOnLeft() async => _wasteOnLeft;

  @override
  Future<void> saveWasteOnLeft(bool wasteOnLeft) async =>
      _wasteOnLeft = wasteOnLeft;

  @override
  Future<bool> loadSuitOrder() async => _suitOrder;

  @override
  Future<void> saveSuitOrder(bool suitOrder) async => _suitOrder = suitOrder;

  @override
  Future<bool> loadDebug() async => _debug;

  @override
  Future<void> saveDebug(bool debug) async => _debug = debug;

  @override
  Future<int> loadSpiderSuits() async => _spiderSuits;

  @override
  Future<void> saveSpiderSuits(int suits) async =>
      _spiderSuits = normalizeSpiderSuits(suits);

  @override
  Future<String> loadLastVariant() async => _lastVariant;

  @override
  Future<void> saveLastVariant(String variantId) async =>
      _lastVariant = normalizeLastVariant(variantId);
}

class FileSettingsStore implements SettingsStore {
  Future<File> _file() async {
    final dir = await appStorageDir();
    return File('${dir.path}/settings.json');
  }

  Future<Map<String, Object?>> _load() async {
    const defaults = <String, Object?>{
      'drawThree': false,
      'fastFinish': false,
      'leftHanded': false,
      'wasteOnLeft': false,
      'suitOrder': false,
      'debug': false,
      'spiderSuits': 1,
      'lastVariant': 'klondike',
    };
    final file = await _file();
    if (!file.existsSync()) return Map<String, Object?>.from(defaults);
    try {
      final decoded = jsonDecode(file.readAsStringSync());
      if (decoded is! Map) return Map<String, Object?>.from(defaults);
      return {
        for (final e in defaults.entries)
          e.key: e.key == 'spiderSuits'
              ? normalizeSpiderSuits(
                  decoded[e.key] is int ? decoded[e.key] as int : 1,
                )
              : e.key == 'lastVariant'
              ? normalizeLastVariant(
                  decoded[e.key] is String ? decoded[e.key] as String : null,
                )
              : decoded[e.key] == true,
      };
    } on Object {
      return Map<String, Object?>.from(defaults);
    }
  }

  Future<void> _save(Map<String, Object?> values) async {
    final file = await _file();
    await file.writeAsString(
      jsonEncode({
        'drawThree': values['drawThree'] == true,
        'fastFinish': values['fastFinish'] == true,
        'leftHanded': values['leftHanded'] == true,
        'wasteOnLeft': values['wasteOnLeft'] == true,
        'suitOrder': values['suitOrder'] == true,
        'debug': values['debug'] == true,
        'spiderSuits': normalizeSpiderSuits(
          values['spiderSuits'] is int ? values['spiderSuits'] as int : 1,
        ),
        'lastVariant': normalizeLastVariant(
          values['lastVariant'] is String
              ? values['lastVariant'] as String
              : null,
        ),
      }),
    );
  }

  @override
  Future<bool> loadDrawThree() async => (await _load())['drawThree'] == true;

  @override
  Future<void> saveDrawThree(bool drawThree) async {
    final values = await _load();
    values['drawThree'] = drawThree;
    await _save(values);
  }

  @override
  Future<bool> loadFastFinish() async => (await _load())['fastFinish'] == true;

  @override
  Future<void> saveFastFinish(bool fastFinish) async {
    final values = await _load();
    values['fastFinish'] = fastFinish;
    await _save(values);
  }

  @override
  Future<bool> loadLeftHanded() async => (await _load())['leftHanded'] == true;

  @override
  Future<void> saveLeftHanded(bool leftHanded) async {
    final values = await _load();
    values['leftHanded'] = leftHanded;
    await _save(values);
  }

  @override
  Future<bool> loadWasteOnLeft() async =>
      (await _load())['wasteOnLeft'] == true;

  @override
  Future<void> saveWasteOnLeft(bool wasteOnLeft) async {
    final values = await _load();
    values['wasteOnLeft'] = wasteOnLeft;
    await _save(values);
  }

  @override
  Future<bool> loadSuitOrder() async => (await _load())['suitOrder'] == true;

  @override
  Future<void> saveSuitOrder(bool suitOrder) async {
    final values = await _load();
    values['suitOrder'] = suitOrder;
    await _save(values);
  }

  @override
  Future<bool> loadDebug() async => (await _load())['debug'] == true;

  @override
  Future<void> saveDebug(bool debug) async {
    final values = await _load();
    values['debug'] = debug;
    await _save(values);
  }

  @override
  Future<int> loadSpiderSuits() async =>
      normalizeSpiderSuits((await _load())['spiderSuits'] as int? ?? 1);

  @override
  Future<void> saveSpiderSuits(int suits) async {
    final values = await _load();
    values['spiderSuits'] = normalizeSpiderSuits(suits);
    await _save(values);
  }

  @override
  Future<String> loadLastVariant() async =>
      normalizeLastVariant((await _load())['lastVariant'] as String?);

  @override
  Future<void> saveLastVariant(String variantId) async {
    final values = await _load();
    values['lastVariant'] = normalizeLastVariant(variantId);
    await _save(values);
  }
}
