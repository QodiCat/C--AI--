import 'dart:convert';

import 'package:ai_closet_app/core/network/api_client.dart';
import 'package:ai_closet_app/core/theme/app_theme.dart';
import 'package:ai_closet_app/features/wardrobe/presentation/wardrobe_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  Future<void> showWardrobe(WidgetTester tester, {bool empty = false}) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          final data = request.url.path == '/me'
              ? {'wardrobeDisplayPreferences': '{}'}
              : [
                  if (!empty)
                    {
                      'id': '1',
                      'name': '纯棉衬衫',
                      'categoryLevel1': '上装',
                      'primaryColor': '白色',
                      'originalImageUrl': ''
                    },
                ];
          return http.Response.bytes(
              utf8.encode(jsonEncode({'success': true, 'data': data})), 200,
              headers: {'content-type': 'application/json; charset=utf-8'});
        }));
    await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(), home: WardrobePage(client: client)));
    await tester.pumpAndSettle();
  }

  testWidgets('white wardrobe opens add choices from the empty state',
      (tester) async {
    await showWardrobe(tester, empty: true);
    final theme = Theme.of(tester.element(find.byType(WardrobePage)));
    expect(theme.scaffoldBackgroundColor, Colors.white);
    expect(theme.colorScheme.surface, Colors.white);
    expect(theme.navigationBarTheme.backgroundColor, Colors.white);
    await tester.tap(find.text('添加第一件衣物'));
    await tester.pumpAndSettle();
    expect(find.text('拍照添加'), findsOneWidget);
    expect(find.text('从相册添加'), findsOneWidget);
  });

  testWidgets('filter empty state can restore the wardrobe', (tester) async {
    await showWardrobe(tester);
    expect(find.text('纯棉衬衫'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '外套');
    await tester.pumpAndSettle();
    await tester.tap(find.text('调整筛选'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('重置筛选'));
    await tester.pumpAndSettle();
    expect(find.text('纯棉衬衫'), findsOneWidget);
  });
}
