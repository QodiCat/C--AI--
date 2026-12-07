import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:ai_closet_app/features/wardrobe/data/wardrobe_image_cache_io.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late Directory directory;
  late WardrobeImageCache cache;
  setUp(() async {
    directory = await Directory.systemTemp.createTemp('wardrobe-image-test-');
    cache = WardrobeImageCache(() async => directory, byteLimit: 5);
  });
  tearDown(() async => directory.delete(recursive: true));

  test('coalesces downloads and reads the same image after cache recreation',
      () async {
    final download = Completer<Uint8List>();
    var requests = 0;
    Future<Uint8List> fetch() {
      requests++;
      return download.future;
    }

    final first = cache.load('image', fetch);
    final second = cache.load('image', fetch);
    expect(identical(first, second), isTrue);
    download.complete(Uint8List.fromList([1, 2, 3]));
    expect(await first, [1, 2, 3]);
    expect(await second, [1, 2, 3]);
    final reopened = WardrobeImageCache(() async => directory);
    expect(await reopened.load('image', fetch), [1, 2, 3]);
    expect(requests, 1);
  });

  test('evicts older images when bytes exceed the cache limit', () async {
    Future<Uint8List> fetch() async => Uint8List.fromList([1, 2, 3]);
    await cache.load('old', fetch);
    await File('${directory.path}/old.img')
        .setLastModified(DateTime.now().subtract(const Duration(days: 1)));
    await cache.load('new', fetch);
    expect(await File('${directory.path}/old.img').exists(), isFalse);
    expect(await File('${directory.path}/new.img').exists(), isTrue);
  });

  test('a failed fetch is retryable and does not populate disk', () async {
    await expectLater(cache.load('image', () async => throw StateError('down')),
        throwsStateError);
    expect(await File('${directory.path}/image.img').exists(), isFalse);
    expect(await cache.load('image', () async => Uint8List.fromList([1])), [1]);
  });
}
