import 'dart:convert';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

import '../../../core/network/api_client.dart';
import '../../../core/network/auth_session.dart';
import '../data/wardrobe_image_cache.dart';
import '../data/wardrobe_repository.dart';

class WardrobeImage extends StatefulWidget {
  const WardrobeImage({
    super.key,
    required this.uri,
    required this.repository,
    this.fit = BoxFit.contain,
  });

  final String uri;
  final WardrobeRepository repository;
  final BoxFit fit;

  @override
  State<WardrobeImage> createState() => _WardrobeImageState();
}

class _WardrobeImageState extends State<WardrobeImage> {
  String? _key;
  late Future<Object?> _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(WardrobeImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  void _load() {
    final uri = widget.uri;
    final repository = widget.repository;
    final key = sha256
        .convert(utf8
            .encode(jsonEncode([repository.baseUrl, AuthSession.token, uri])))
        .toString();
    if (key == _key) return;
    _key = key;
    _image = kIsWeb
        ? repository.resolveImage(uri)
        : loadCachedWardrobeImage(key, () async {
            final url = await repository.resolveImage(uri);
            if (url == null) throw const ApiException('图片地址为空');
            final response = await http
                .get(Uri.parse(url))
                .timeout(const Duration(seconds: 30));
            if (response.statusCode != 200 || response.bodyBytes.isEmpty) {
              throw const ApiException('图片下载失败');
            }
            return response.bodyBytes;
          });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<Object?>(
        key: ValueKey(_key),
        future: _image,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const SizedBox.shrink();
          }
          final image = snapshot.data;
          if (image is Uint8List) {
            return Image.memory(image, fit: widget.fit, errorBuilder: _error);
          }
          if (image is String) {
            return Image.network(image, fit: widget.fit, errorBuilder: _error);
          }
          return _error(context, snapshot.error, null);
        },
      );

  Widget _error(BuildContext context, Object? error, StackTrace? trace) =>
      const Center(child: Icon(Icons.broken_image_outlined));
}
