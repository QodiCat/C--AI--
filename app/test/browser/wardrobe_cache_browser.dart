@TestOn('browser')
library;

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:ai_closet_app/core/network/api_client.dart';
import 'package:ai_closet_app/features/wardrobe/data/wardrobe_image_loader.dart';
import 'package:ai_closet_app/features/wardrobe/data/wardrobe_repository.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:ai_closet_app/features/wardrobe/data/wardrobe_image_cache_web.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test(
      'browser reuses previews and full images without signing or downloading again',
      () async {
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawRect(const ui.Rect.fromLTWH(0, 0, 800, 400),
        ui.Paint()..color = const ui.Color(0x80113377));
    final picture = recorder.endRecording();
    final image = await picture.toImage(800, 400);
    final bytes = (await image.toByteData(format: ui.ImageByteFormat.png))!
        .buffer
        .asUint8List();
    image.dispose();
    picture.dispose();

    var signatures = 0, downloads = 0;
    final name = 'preview-test-${DateTime.now().microsecondsSinceEpoch}';
    final repo = WardrobeRepository(ApiClient(
        baseUrl: 'https://test.invalid',
        httpClient: MockClient((request) async {
          signatures++;
          return http.Response(
              '{"success":true,"data":{"url":"https://images.invalid/picture"}}',
              200);
        })));
    WardrobeImageLoader fresh() => WardrobeImageLoader(
        store: BrowserImageCache(name: name).load,
        client: MockClient((request) async {
          downloads++;
          return http.Response.bytes(bytes, 200);
        }));
    const uri = 'oss://bucket/fixture';
    final loader = fresh();
    final pair = await Future.wait(
        [loader.load(repo, uri, thumbnail: true), loader.load(repo, uri)]);
    final codec = await ui.instantiateImageCodec(pair.first);
    final small = (await codec.getNextFrame()).image;
    expect([small.width, small.height], [384, 192]);
    small.dispose();
    codec.dispose();
    expect(pair.last, bytes);
    final reopened = fresh();
    expect(await reopened.load(repo, uri, thumbnail: true), pair.first);
    expect(await reopened.load(repo, uri), bytes);
    expect(signatures, 1);
    expect(downloads, 1);
  });

  test(
      'IndexedDB survives recreation, touches reads and evicts least recently used bytes',
      () async {
    final name = 'test-images-${DateTime.now().microsecondsSinceEpoch}';
    final first = BrowserImageCache(name: name, byteLimit: 4);
    final second = BrowserImageCache(name: name, byteLimit: 4);
    Future<Uint8List> missing() async => throw StateError('unexpected network');
    await first.load('one', () async => Uint8List.fromList([1, 2]));
    await first.load('two', () async => Uint8List.fromList([3, 4]));
    await Future<void>.delayed(const Duration(milliseconds: 10));
    expect(await second.load('one', missing), [1, 2]);
    await second.load('three', () async => Uint8List.fromList([5, 6]));
    expect(await first.load('one', missing), [1, 2]);
    expect(await first.load('three', missing), [5, 6]);
    await expectLater(first.load('two', missing), throwsStateError);
  });
}
