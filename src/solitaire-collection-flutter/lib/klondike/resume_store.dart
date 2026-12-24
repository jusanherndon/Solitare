import 'dart:io';

import '../shared/app_storage.dart';
import '../shared/variant.dart';
import '../spider/codec.dart' as spider_codec;
import '../spider/history.dart' as spider;
import 'codec.dart';
import 'history.dart';

abstract class ResumeStore {
  Future<GameMeta?> load([String variantId = klondikeVariantId]);
  Future<void> save(GameMeta meta, [String variantId = klondikeVariantId]);
  Future<void> clear([String variantId = klondikeVariantId]);
  Future<spider.GameMeta?> loadSpider();
  Future<void> saveSpider(spider.GameMeta meta);
  Future<void> clearSpider();
}

class MemoryResumeStore implements ResumeStore {
  final _slots = <String, GameMeta>{};
  spider.GameMeta? _spider;

  @override
  Future<GameMeta?> load([String variantId = klondikeVariantId]) async =>
      _slots[variantId];

  @override
  Future<void> save(
    GameMeta meta, [
    String variantId = klondikeVariantId,
  ]) async => _slots[variantId] = meta;

  @override
  Future<void> clear([String variantId = klondikeVariantId]) async {
    _slots.remove(variantId);
  }

  @override
  Future<spider.GameMeta?> loadSpider() async => _spider;

  @override
  Future<void> saveSpider(spider.GameMeta meta) async => _spider = meta;

  @override
  Future<void> clearSpider() async => _spider = null;
}

class FileResumeStore implements ResumeStore {
  Future<File> _file(String variantId) async {
    final dir = await appStorageDir();
    return File('${dir.path}/resume-$variantId.json');
  }

  Future<File> _legacyKlondikeFile() async {
    final dir = await appStorageDir();
    return File('${dir.path}/resume.json');
  }

  @override
  Future<GameMeta?> load([String variantId = klondikeVariantId]) async {
    final file = await _file(variantId);
    if (file.existsSync()) {
      try {
        return decodeMeta(file.readAsStringSync());
      } on Object {
        return null;
      }
    }
    if (variantId != klondikeVariantId) return null;
    final legacy = await _legacyKlondikeFile();
    if (!legacy.existsSync()) return null;
    try {
      return decodeMeta(legacy.readAsStringSync());
    } on Object {
      return null;
    }
  }

  @override
  Future<void> save(
    GameMeta meta, [
    String variantId = klondikeVariantId,
  ]) async {
    final file = await _file(variantId);
    await file.writeAsString(encodeMeta(meta));
    if (variantId == klondikeVariantId) {
      final legacy = await _legacyKlondikeFile();
      if (legacy.existsSync()) await legacy.delete();
    }
  }

  @override
  Future<void> clear([String variantId = klondikeVariantId]) async {
    final file = await _file(variantId);
    if (file.existsSync()) await file.delete();
    if (variantId == klondikeVariantId) {
      final legacy = await _legacyKlondikeFile();
      if (legacy.existsSync()) await legacy.delete();
    }
  }

  @override
  Future<spider.GameMeta?> loadSpider() async {
    final file = await _file(spiderVariantId);
    if (!file.existsSync()) return null;
    try {
      return spider_codec.decodeMeta(file.readAsStringSync());
    } on Object {
      return null;
    }
  }

  @override
  Future<void> saveSpider(spider.GameMeta meta) async {
    final file = await _file(spiderVariantId);
    await file.writeAsString(spider_codec.encodeMeta(meta));
  }

  @override
  Future<void> clearSpider() async {
    final file = await _file(spiderVariantId);
    if (file.existsSync()) await file.delete();
  }
}
