import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

final _cache = WardrobeImageCache(() async {
  final cache = await getTemporaryDirectory();
  return Directory('${cache.path}/wardrobe-images-v1');
});

Future<Uint8List> loadCachedWardrobeImage(
        String key, Future<Uint8List> Function() fetch) =>
    _cache.load(key, fetch);

class WardrobeImageCache {
  WardrobeImageCache(this._directory, {this.byteLimit = 128 * 1024 * 1024});

  final Future<Directory> Function() _directory;
  final int byteLimit;
  final _pending = <String, Future<Uint8List>>{};
  Future<void> _diskTail = Future.value();

  Future<Uint8List> load(String key, Future<Uint8List> Function() fetch) =>
      _pending.putIfAbsent(
          key,
          () => _load(key, fetch).whenComplete(() {
                _pending.remove(key);
              }));

  Future<Uint8List> _load(
      String key, Future<Uint8List> Function() fetch) async {
    final cached = await _onDisk<Uint8List?>((directory) async {
      final file = File('${directory.path}/$key.img');
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      await file.setLastModified(DateTime.now());
      return bytes.isEmpty ? null : bytes;
    });
    if (cached != null) return cached;

    final bytes = await fetch();
    if (bytes.isNotEmpty && bytes.length <= byteLimit) {
      await _onDisk((directory) async {
        final temporary = File('${directory.path}/$key.tmp');
        await temporary.writeAsBytes(bytes, flush: true);
        await temporary.rename('${directory.path}/$key.img');
        await _prune(directory);
      });
    }
    return bytes;
  }

  Future<T?> _onDisk<T>(Future<T> Function(Directory) action) {
    final operation = _diskTail.then((_) async {
      try {
        final directory = await _directory();
        await directory.create(recursive: true);
        return await action(directory);
      } on Exception catch (error) {
        debugPrint('Wardrobe image cache unavailable: ${error.runtimeType}');
        return null;
      }
    });
    _diskTail = operation.then((_) {});
    return operation;
  }

  Future<void> _prune(Directory directory) async {
    final entries = <(File, FileStat)>[];
    var total = 0;
    await for (final file in directory.list(followLinks: false)) {
      if (file is! File) continue;
      if (file.path.endsWith('.tmp')) {
        await file.delete();
      } else if (file.path.endsWith('.img')) {
        final stat = await file.stat();
        total += stat.size;
        entries.add((file, stat));
      }
    }
    if (total <= byteLimit) return;
    entries.sort((a, b) => a.$2.modified.compareTo(b.$2.modified));
    for (final (file, stat) in entries) {
      await file.delete();
      total -= stat.size;
      if (total <= byteLimit) break;
    }
  }
}

Future<void> removeCachedWardrobeImage(String key) async {
  await _cache._onDisk((directory) async {
    final file = File('${directory.path}/$key.img');
    if (await file.exists()) await file.delete();
  });
}
