import 'dart:io';

import 'package:flutter/services.dart';

typedef PreparedBookDocument = ({String name, String? path, String? error});

class PortableBookPreparer {
  PortableBookPreparer({
    required this.directory,
    required this.textCodecToken,
    required this.decodeNames,
    required this.convert,
    required this.extractKindle,
    this.extractPdf,
  });

  final Directory directory;
  final RootIsolateToken textCodecToken;
  final Future<List<String>> Function(List<String> names) decodeNames;
  final Future<Object?> Function(Object? a, Object? b)? convert;
  final Future<int> Function(String source, String output) extractKindle;
  final Future<void> Function(String name, String source, String output)?
      extractPdf;

  static Future<void> clearPreviousRuns(Directory directory) async {
    if (await directory.exists()) {
      try {
        await directory.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<List<PreparedBookDocument>> prepare(String name, String path) async =>
      [(name: name, path: path, error: '当前构建未包含便携格式转换模块')];
}
