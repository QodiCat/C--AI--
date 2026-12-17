import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/auth_session.dart';

String wardrobeImageKey(String baseUrl, String uri) => sha256
    .convert(utf8.encode(jsonEncode([baseUrl, AuthSession.imageScope, uri])))
    .toString();

class ImageSignatures {
  ImageSignatures({DateTime Function()? clock}) : _now = clock ?? DateTime.now;
  final DateTime Function() _now;
  final _urls = <String, ({String url, DateTime expires})>{};
  final _pending = <String, Future<String>>{};

  Future<String> resolve(ApiClient client, String uri, {bool refresh = false}) {
    // An account can reuse image bytes across sessions, but not temporary grants.
    final key = sha256
        .convert(
            utf8.encode(jsonEncode([client.baseUrl, AuthSession.token, uri])))
        .toString();
    final cached = _urls[key];
    if (!refresh && cached != null && cached.expires.isAfter(_now())) {
      return Future.value(cached.url);
    }
    _urls.remove(key);
    return _pending.putIfAbsent(
        key,
        () => _request(client, uri, key).whenComplete(() {
              _pending.remove(key);
            }));
  }

  Future<String> _request(ApiClient client, String uri, String key) async {
    final start = _now();
    final response = await client
        .get(Uri(path: '/uploads/oss-url', queryParameters: {'objectUri': uri})
            .toString())
        .timeout(const Duration(seconds: 15));
    final data = response['data'] as Map;
    final url = data['url'] as String;
    final ttl = data['expiresInSeconds'];
    if (ttl is int && ttl > 15) {
      if (_urls.length >= 512) _urls.remove(_urls.keys.first);
      _urls[key] = (url: url, expires: start.add(Duration(seconds: ttl - 15)));
    }
    return url;
  }
}
