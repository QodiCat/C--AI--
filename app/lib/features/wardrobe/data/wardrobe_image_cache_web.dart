import 'dart:async';
import 'dart:js_interop';

import 'package:flutter/foundation.dart';
import 'package:web/web.dart' as web;

final _cache = BrowserImageCache();

Future<Uint8List> loadCachedWardrobeImage(
        String key, Future<Uint8List> Function() fetch) =>
    _cache.load(key, fetch);

/// Only image bytes and opaque keys are persisted, never signed URLs.
/// A separate metadata store keeps eviction from loading every image.
class BrowserImageCache {
  BrowserImageCache(
      {this.name = 'wardrobe-images-v1', this.byteLimit = 128 * 1024 * 1024});
  final String name;
  final int byteLimit;
  Future<web.IDBDatabase>? _opening;
  static const _images = 'images';
  static const _usage = 'usage';

  Future<web.IDBDatabase> _open() {
    final completer = Completer<web.IDBDatabase>();
    final request = web.window.indexedDB.open(name, 1);
    request.onupgradeneeded = ((web.Event event) {
      final db = request.result as web.IDBDatabase;
      db.createObjectStore(_images);
      db.createObjectStore(_usage);
    }).toJS;
    request.onsuccess = ((web.Event event) {
      final db = request.result as web.IDBDatabase;
      db.onversionchange = ((web.Event event) {
        db.close();
        _opening = null;
      }).toJS;
      completer.complete(db);
    }).toJS;
    request.onerror = ((web.Event event) {
      completer.completeError(StateError('图片缓存打开失败'));
    }).toJS;
    return completer.future;
  }

  Future<void> _transaction(
      void Function(web.IDBObjectStore, web.IDBObjectStore) run) async {
    final db = await (_opening ??= _open());
    final tx = db.transaction([_images.toJS, _usage.toJS].toJS, 'readwrite');
    final done = Completer<void>();
    tx.oncomplete = ((web.Event event) => done.complete()).toJS;
    tx.onabort =
        ((web.Event event) => done.completeError(StateError('图片缓存事务失败'))).toJS;
    run(tx.objectStore(_images), tx.objectStore(_usage));
    await done.future;
  }

  JSAny _metadata(String key, int length) =>
      [key, length, DateTime.now().microsecondsSinceEpoch].jsify()!;

  Future<Uint8List?> _read(String key) async {
    Uint8List? result;
    await _transaction((images, usage) {
      final read = images.get(key.toJS);
      read.onsuccess = ((web.Event event) {
        final value = read.result;
        if (value == null) return;
        final bytes = (value as JSUint8Array).toDart;
        if (bytes.isEmpty) return;
        result = bytes;
        usage.put(_metadata(key, bytes.length), key.toJS);
      }).toJS;
    });
    return result;
  }

  Future<void> _write(String key, Uint8List bytes) =>
      _transaction((images, usage) {
        images.put(bytes.toJS, key.toJS);
        usage.put(_metadata(key, bytes.length), key.toJS);
        final all = usage.getAll();
        all.onsuccess = ((web.Event event) {
          final records = (all.result.dartify() as List).cast<List>();
          var total = records.fold<int>(0, (sum, row) => sum + (row[1] as int));
          if (total <= byteLimit) return;
          records.sort((a, b) => (a[2] as int).compareTo(b[2] as int));
          for (final row in records) {
            if (total <= byteLimit) break;
            final old = (row[0] as String).toJS;
            if (row[0] == key) continue;
            images.delete(old);
            usage.delete(old);
            total -= row[1] as int;
          }
        }).toJS;
      });

  Future<Uint8List> load(String key, Future<Uint8List> Function() fetch) async {
    try {
      final hit = await _read(key).timeout(const Duration(seconds: 3));
      if (hit != null) return hit;
    } catch (error) {
      _opening = null;
      debugPrint('Wardrobe IndexedDB read unavailable: ${error.runtimeType}');
      return fetch();
    }
    final bytes = await fetch();
    if (bytes.isNotEmpty && bytes.length <= byteLimit) {
      try {
        await _write(key, bytes).timeout(const Duration(seconds: 3));
      } catch (error) {
        debugPrint(
            'Wardrobe IndexedDB write unavailable: ${error.runtimeType}');
      }
    }
    return bytes;
  }
}

Future<void> removeCachedWardrobeImage(String key) async {
  try {
    await _cache._transaction((images, usage) {
      images.delete(key.toJS);
      usage.delete(key.toJS);
    }).timeout(const Duration(seconds: 3));
  } catch (error) {
    debugPrint('Wardrobe IndexedDB eviction unavailable: ${error.runtimeType}');
  }
}
