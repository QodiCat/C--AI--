import 'dart:typed_data';

Future<Uint8List> loadCachedWardrobeImage(
        String key, Future<Uint8List> Function() fetch) =>
    fetch();

Future<void> removeCachedWardrobeImage(String key) async {}
