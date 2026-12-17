import 'dart:convert';

import 'package:ai_closet_app/core/network/api_client.dart';
import 'package:ai_closet_app/core/theme/app_theme.dart';
import 'package:ai_closet_app/features/outfits/presentation/my_outfits_page.dart';
import 'package:ai_closet_app/features/outfits/presentation/outfit_editor_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

http.Response response(dynamic data) =>
    http.Response(jsonEncode({'success': true, 'data': data}), 200,
        headers: {'content-type': 'application/json; charset=utf-8'});

void main() {
  testWidgets('compact outfit headers and independent collapsed cards',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    var itemLoads = 0;
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.url.path == '/items') {
            itemLoads++;
            return response([]);
          }
          return response([
            {
              'id': 'coat',
              'name': '大衣马甲衬衫叠穿',
              'source': 'manual',
              'category': '重要场合',
              'scene': '约会',
              'itemIds': '[]',
            },
            {'id': 'other', 'name': '另一套搭配', 'scene': '通勤', 'itemIds': '[]'},
          ]);
        }));
    await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(), home: MyOutfitsPage(client: client)));
    await tester.pumpAndSettle();

    final title = find.text('大衣马甲衬衫叠穿');
    final tag = find.widgetWithText(Chip, '重要场合');
    final add = tester.getCenter(find.text('手动添加'));
    final heading = tester.getCenter(find.text('我的搭配'));
    expect(add.dx, greaterThan(heading.dx));
    expect(add.dy, closeTo(heading.dy, 2));
    expect(tester.getCenter(tag).dx, greaterThan(tester.getCenter(title).dx));
    expect(tester.getCenter(tag).dy, closeTo(tester.getCenter(title).dy, 2));
    expect(itemLoads, 0);
    expect(find.text('约会'), findsNothing);
    expect(find.text('编辑'), findsNothing);
    expect(find.text('删除'), findsNothing);

    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(itemLoads, 1);
    expect(find.text('手动搭配'), findsNothing);
    expect(find.text('约会'), findsOneWidget);
    expect(find.text('通勤'), findsNothing);
    expect(find.byKey(const ValueKey('edit-coat')), findsOneWidget);
    expect(find.byKey(const ValueKey('delete-coat')), findsOneWidget);

    await tester.tap(find.text('另一套搭配'));
    await tester.pumpAndSettle();
    expect(find.text('约会'), findsOneWidget);
    expect(find.text('通勤'), findsOneWidget);
    await tester.tap(title);
    await tester.pumpAndSettle();
    expect(find.text('约会'), findsNothing);
    expect(find.text('通勤'), findsOneWidget);
    expect(tag, findsOneWidget);
  });

  testWidgets(
      'manual entry and all outfits remain available without a category',
      (tester) async {
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.url.path == '/items') return response([]);
          return response([
            {'id': 'a', 'name': '日常搭配', 'category': '', 'itemIds': '[]'},
            {'id': 'b', 'name': '正装搭配', 'category': '重要场合', 'itemIds': '[]'},
          ]);
        }));
    await tester.pumpWidget(MaterialApp(home: MyOutfitsPage(client: client)));
    await tester.pumpAndSettle();
    expect(find.text('今日 AI 搭配'), findsNothing);
    expect(find.text('未分类'), findsNothing);
    expect(find.text('日常搭配'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '重要场合'));
    await tester.pumpAndSettle();
    expect(find.text('日常搭配'), findsNothing);
    expect(find.text('正装搭配'), findsOneWidget);
    await tester.tap(find.widgetWithText(ChoiceChip, '全部'));
    await tester.pumpAndSettle();
    expect(find.text('日常搭配'), findsOneWidget);
    await tester.tap(find.text('手动添加'));
    await tester.pumpAndSettle();
    expect(find.byType(OutfitEditorPage), findsOneWidget);
  });

  testWidgets(
      'categories filter outfits and deletion needs explicit confirmation',
      (tester) async {
    bool deleted = false;
    int deletes = 0;
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.method == 'DELETE') {
            deletes++;
            deleted = true;
            expect(request.url.path, '/outfits/weekend');
            return response({'deleted': true});
          }
          if (request.url.path == '/items') return response([]);
          return response([
            {'id': 'work', 'name': '上班搭配', 'category': '通勤', 'itemIds': '[]'},
            if (!deleted)
              {
                'id': 'weekend',
                'name': '周末搭配',
                'category': '休闲',
                'itemIds': '[]'
              },
          ]);
        }));
    await tester.pumpWidget(MaterialApp(home: MyOutfitsPage(client: client)));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ChoiceChip, '休闲'));
    await tester.pumpAndSettle();
    expect(find.text('上班搭配'), findsNothing);
    expect(find.text('周末搭配'), findsOneWidget);
    await tester.tap(find.text('周末搭配'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.byKey(const ValueKey('delete-weekend')));
    await tester.tap(find.byKey(const ValueKey('delete-weekend')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('取消'));
    await tester.pumpAndSettle();
    expect(deletes, 0);
    await tester.tap(find.byKey(const ValueKey('delete-weekend')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('确认删除'));
    await tester.pumpAndSettle();
    expect(deletes, 1);
    expect(find.text('周末搭配'), findsNothing);
  });

  testWidgets('empty outfits keep their actions after every item is removed',
      (tester) async {
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          if (request.url.path == '/items') return response([]);
          return response([
            {
              'id': 'existing',
              'name': '旧搭配',
              'itemIds': ['removed']
            }
          ]);
        }));
    await tester.pumpWidget(MaterialApp(home: MyOutfitsPage(client: client)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('旧搭配'));
    await tester.pumpAndSettle();
    expect(find.text('单品已删除'), findsNothing);
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNothing);
    expect(find.text('删除'), findsOneWidget);
    await tester.tap(find.text('编辑'));
    await tester.pumpAndSettle();
    expect(find.text('已选择 0 件'), findsOneWidget);
    await tester.tap(find.text('保存搭配'));
    await tester.pumpAndSettle();
    expect(find.text('请至少保留一件单品'), findsOneWidget);
  });

  testWidgets('failed item lookup does not clear or submit an existing outfit',
      (tester) async {
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          expect(request.method, 'GET');
          return http.Response('unavailable', 503);
        }));
    await tester.pumpWidget(MaterialApp(
        home: OutfitEditorPage(client: client, outfit: const {
      'id': 'existing',
      'name': '旧搭配',
      'itemIds': ['shirt']
    })));
    await tester.pumpAndSettle();
    expect(find.text('衣橱加载失败，请返回重试'), findsOneWidget);
    expect(find.text('已选择 0 件'), findsNothing);
    expect(
        tester
            .widget<FilledButton>(find.widgetWithText(FilledButton, '保存搭配'))
            .onPressed,
        isNull);
  });

  testWidgets(
      'editing initializes existing selections and updates classification',
      (tester) async {
    Map<String, dynamic>? saved;
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.method == 'GET') {
            return response([
              for (final id in ['shirt', 'pants', 'shoes'])
                {
                  'id': id,
                  'name': id,
                  'managementStatus': 'normal',
                  'wearableStatus': 'wearable',
                  'originalImageUrl': ''
                },
            ]);
          }
          expect(request.method, 'PATCH');
          expect(request.url.path, '/outfits/existing');
          saved = jsonDecode(request.body) as Map<String, dynamic>;
          return response({'id': 'existing'});
        }));
    await tester.pumpWidget(MaterialApp(
        home: OutfitEditorPage(client: client, outfit: const {
      'id': 'existing',
      'name': '旧搭配',
      'category': '上班',
      'season': '秋',
      'itemIds': '["shirt","removed","pants"]',
    })));
    await tester.pumpAndSettle();
    expect(find.text('已选择 2 件'), findsOneWidget);
    expect(find.text('已删除单品（点击移除）'), findsNothing);
    expect(find.byKey(const ValueKey('outfit-item-removed')), findsNothing);
    await tester.enterText(find.byType(TextField).at(0), '新搭配');
    await tester.enterText(find.widgetWithText(TextField, '分类（可选）'), '周末');
    tester.testTextInput.hide();
    await tester.pump();
    await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('outfit-item-pants'))),
        alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('outfit-item-pants')));
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('outfit-item-shoes'))),
        alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('outfit-item-shoes')));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(AppBar, '保存搭配'), findsOneWidget);
    await tester.tap(find.text('保存搭配'));
    await tester.pumpAndSettle();
    expect(saved?['name'], '新搭配');
    expect(saved?['category'], '周末');
    expect(saved?['season'], '秋');
    expect(saved?['itemIds'], ['shirt', 'shoes']);
  });
}
