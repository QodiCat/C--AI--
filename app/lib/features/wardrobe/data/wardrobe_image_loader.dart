import 'dart:async';
import 'dart:collection';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/auth_session.dart';
import 'image_signatures.dart';
import 'wardrobe_image_cache.dart';
import 'wardrobe_repository.dart';
import 'wardrobe_thumbnail.dart';

typedef ImageStore = Future<Uint8List> Function(
    String key, Future<Uint8List> Function() fetch);

class _Pool {
  _Pool(this.available);
  int available;
  final waiting = Queue<Completer<void>>();

  Future<T> run<T>(Future<T> Function() task) async {
    if (available > 0) {
      available--;
    } else {
      final slot = Completer<void>();
      waiting.addLast(slot);
      await slot.future;
    }
    try {
      return await task();
    } finally {
      if (waiting.isEmpty) {
        available++;
      } else {
        waiting.removeFirst().complete();
      }
    }
  }
}

class WardrobeImageLoader {
  WardrobeImageLoader(
      {http.Client? client,
      this.store = loadCachedWardrobeImage,
      this.memoryLimit = 16 * 1024 * 1024})
      : _client = client ?? http.Client();
  static final shared = WardrobeImageLoader();
  final http.Client _client;
  final ImageStore store;
  final int memoryLimit;
  final _connections = _Pool(4);
  final _resizes = _Pool(2);
  final _pending = <String, Future<Uint8List>>{};
  final _memory = <String, Uint8List>{};
  int _size = 0;

  Future<void> evict(WardrobeRepository repository, String uri) async {
    final key = wardrobeImageKey(repository.baseUrl, uri);
    for (final variant in [key, '$key-thumb384']) {
      _size -= _memory.remove(variant)?.length ?? 0;
      await removeCachedWardrobeImage(variant);
    }
  }

  Future<Uint8List> load(WardrobeRepository repository, String uri,
      {bool thumbnail = false}) {
    final key = wardrobeImageKey(repository.baseUrl, uri);
    final session = AuthSession.token;
    Future<Uint8List> original() => _cached(
        key,
        () => _connections.run(() async {
              for (var attempt = 0; attempt < 2; attempt++) {
                if (session != AuthSession.token) {
                  throw const ApiException('登录状态已改变');
                }
                final url =
                    await repository.resolveImage(uri, refresh: attempt > 0);
                if (url == null) throw const ApiException('图片地址为空');
                final response = await _client
                    .get(Uri.parse(url))
                    .timeout(const Duration(seconds: 30));
                if (response.statusCode == 200 &&
                    response.bodyBytes.isNotEmpty) {
                  return response.bodyBytes;
                }
                if (!uri.startsWith('oss://') ||
                    ![401, 403].contains(response.statusCode)) {
                  break;
                }
              }
              throw const ApiException('图片下载失败');
            }));
    if (!thumbnail) return original();
    return _cached('$key-thumb384', () async {
      final bytes = await original();
      return _resizes.run(() => createWardrobeThumbnail(bytes));
    });
  }

  Future<Uint8List> _cached(String key, Future<Uint8List> Function() fetch) {
    final hit = _memory.remove(key);
    if (hit != null) {
      _memory[key] = hit;
      return Future.value(hit);
    }
    return _pending.putIfAbsent(
        key,
        () => store(key, fetch).then((bytes) {
              if (bytes.length <= memoryLimit) {
                while (_size + bytes.length > memoryLimit) {
                  _size -= _memory.remove(_memory.keys.first)!.length;
                }
                _memory[key] = bytes;
                _size += bytes.length;
              }
              return bytes;
            }).whenComplete(() {
              _pending.remove(key);
            }));
  }
}
