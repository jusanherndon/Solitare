/// On-device files directory for Resume and Settings.
library;

import 'dart:io';

import 'package:flutter/services.dart';

const hostChannel = 'solitaire/host';
const desktopStorageDir = 'solitaire_collection';

Future<Directory> appStorageDir() async {
  late final Directory dir;
  if (Platform.isAndroid || Platform.isIOS) {
    const ch = MethodChannel(hostChannel);
    final path = await ch.invokeMethod<String>('filesDir');
    dir = Directory(path!);
  } else {
    final home = Platform.environment['HOME'] ?? Directory.systemTemp.path;
    dir = Directory('$home/.local/share/$desktopStorageDir');
  }
  await dir.create(recursive: true);
  return dir;
}
