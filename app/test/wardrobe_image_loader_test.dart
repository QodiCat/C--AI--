import 'dart:convert';
import 'dart:typed_data';

import 'package:ai_closet_app/core/network/api_client.dart';
import 'package:ai_closet_app/core/network/auth_session.dart';
import 'package:ai_closet_app/features/wardrobe/data/image_signatures.dart';
import 'package:ai_closet_app/features/wardrobe/data/wardrobe_image_loader.dart';
import 'package:ai_closet_app/features/wardrobe/data/wardrobe_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<Uint8List> noDisk(String key, Future<Uint8List> Function() fetch) =>
    fetch();

ApiClient signingClient(String Function() issue) => ApiClient(
    baseUrl: 'https://fixture.invalid',
    httpClient: MockClient((request) async {
      expect(request.url.path, '/uploads/oss-url');
      return http.Response(
          jsonEncode({
            'success': true,
            'data': {'url': issue(), 'expiresInSeconds': 60}
          }),
          200);
    }));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  tearDown(AuthSession.clear);

  test('coalesces signatures, expires early and does not reuse across sessions',
      () async {
    var now = DateTime.utc(2026);
    final cache = ImageSignatures(clock: () => now);
    var calls = 0;
    final client = signingClient(() => 'https://images.invalid/${++calls}');
    const uri = 'oss://test/shirt';
    final results =
        await Future.wait(List.generate(12, (_) => cache.resolve(client, uri)));
    expect(results.toSet(), hasLength(1));
    now = now.add(const Duration(seconds: 44));
    await cache.resolve(client, uri);
    expect(calls, 1);
    now = now.add(const Duration(seconds: 1));
    await cache.resolve(client, uri);
    expect(calls, 2);
    await AuthSession.save('next-session', userId: 'other');
    await cache.resolve(client, uri);
    expect(calls, 3);
  });

  test('stable bytes per account and server, older sessions remain isolated',
      () async {
    const uri = 'oss://test/shirt';
    String key() => wardrobeImageKey('server', uri);
    await AuthSession.save('session-a', userId: 'a');
    final a = key();
    await AuthSession.restore();
    expect(key(), a);
    expect(wardrobeImageKey('another-server', uri), isNot(a));
    await AuthSession.clear();
    expect(key(), isNot(a));
    await AuthSession.save('session-b', userId: 'b');
    expect(key(), isNot(a));
    await AuthSession.save('session-c', userId: 'a');
    expect(key(), a);
    await AuthSession.save('older');
    final older = key();
    await AuthSession.save('different');
    expect(key(), isNot(older));
  });

  test(
      '12 distinct images, 4 concurrent, repeated requests share downloads and memory',
      () async {
    final repo =
        WardrobeRepository(signingClient(() => 'https://images.invalid/file'));
    var active = 0, peak = 0, requests = 0;
    final loader = WardrobeImageLoader(
        store: noDisk,
        client: MockClient((request) async {
          requests++;
          active++;
          if (active > peak) peak = active;
          await Future<void>.delayed(const Duration(milliseconds: 5));
          active--;
          return http.Response.bytes([1, 2], 200);
        }));
    Future<List<Uint8List>> batch() => Future.wait(
        List.generate(12, (i) => loader.load(repo, 'oss://test/batch/$i')));
    await Future.wait([batch(), batch()]);
    expect(peak, 4);
    expect(requests, 12);
    await batch();
    expect(requests, 12);
  });

  test('refreshes a refused URL once and does not cache a failed download',
      () async {
    var signed = 0, gets = 0;
    final repo = WardrobeRepository(
        signingClient(() => 'https://images.invalid/${++signed}'));
    final loader = WardrobeImageLoader(
        store: noDisk,
        client: MockClient((request) async {
          gets++;
          return http.Response.bytes([1], gets <= 2 ? 403 : 200);
        }));
    const uri = 'oss://test/expired';
    await expectLater(loader.load(repo, uri), throwsA(isA<ApiException>()));
    expect(signed, 2);
    expect(gets, 2);
    expect(await loader.load(repo, uri), [1]);
    expect(gets, 3);
  });
}
