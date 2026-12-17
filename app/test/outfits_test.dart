import 'dart:convert';

import 'package:ai_closet_app/core/network/api_client.dart';
import 'package:ai_closet_app/core/theme/app_theme.dart';
import 'package:ai_closet_app/features/outfits/presentation/my_outfits_page.dart';
import 'package:ai_closet_app/features/outfits/presentation/outfit_editor_page.dart';
import 'package:ai_closet_app/features/outfits/presentation/outfit_images.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  final items = [
    {
      'id': 'shirt',
      'name': '白衬衫',
      'categoryLevel1': '上装',
      'primaryColor': '白色',
      'managementStatus': 'normal',
      'wearableStatus': 'wearable',
      'originalImageUrl': ''
    },
    {
      'id': 'pants',
      'name': '黑裤子',
      'managementStatus': 'normal',
      'wearableStatus': 'wearable',
      'originalImageUrl': ''
    },
    {
      'id': 'shoes',
      'name': '运动鞋',
      'managementStatus': 'normal',
      'wearableStatus': 'wearable',
      'originalImageUrl': ''
    },
  ];
  http.Response response(dynamic data) =>
      http.Response(jsonEncode({'success': true, 'data': data}), 200,
          headers: {'content-type': 'application/json; charset=utf-8'});

  testWidgets(
      'save stays at the top right while scrolling and reports errors in place',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.method == 'GET') {
            return response([
              for (var i = 0; i < 56; i++) {...items.first, 'id': 'shirt-$i'},
            ]);
          }
          return http.Response(
              '{"success":false,"error":{"message":"save failed"}}', 500);
        }));
    await tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: Scaffold(
            body: Builder(
                builder: (context) => TextButton(
                      onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) =>
                                  OutfitEditorPage(client: client))),
                      child: const Text('手动添加'),
                    )))));
    await tester.tap(find.text('手动添加'));
    await tester.pumpAndSettle();
    final save = find.text('保存搭配');
    final position = tester.getCenter(save);
    expect(position.dx, greaterThan(tester.getRect(find.text('手动添加搭配')).right));
    expect(find.widgetWithText(AppBar, '保存搭配'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, '搭配名称（必填）'), '周末出游');
    await tester.enterText(find.widgetWithText(TextField, '分类（必填）'), '休闲');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('请至少选择两件单品'), findsOneWidget);
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpAndSettle();

    for (final i in [2, 3]) {
      final item = find.byKey(ValueKey('outfit-item-shirt-$i'));
      await Scrollable.ensureVisible(tester.element(item), alignment: 0.5);
      await tester.pumpAndSettle();
      await tester.tap(item);
      await tester.pumpAndSettle();
    }
    expect(find.text('显示更多（剩余 44 件）').hitTestable(), findsNothing);
    expect(find.text('搭配名称（必填）').hitTestable(), findsNothing);
    expect(tester.getCenter(save), position);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('save failed'), findsOneWidget);
    expect(save.hitTestable(), findsOneWidget);
    expect(find.byIcon(Icons.check_circle), findsNWidgets(2));
  });

  testWidgets('filter garments and expand results', (tester) async {
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((_) async => response([
              for (var i = 0; i < 12; i++) {...items[1], 'id': 'pants-$i'},
              items.first,
            ])));
    await tester
        .pumpWidget(MaterialApp(home: OutfitEditorPage(client: client)));
    await tester.pumpAndSettle();
    final field = find.widgetWithText(TextField, '筛选衣物');
    expect(find.text('白衬衫'), findsNothing);
    final more = find.text('显示更多（剩余 1 件）');
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.ensureVisible(more);
    await tester.pumpAndSettle();
    await tester.tap(more);
    await tester.pumpAndSettle();
    expect(find.text('白衬衫'), findsOneWidget);
    await tester.ensureVisible(field);
    await tester.enterText(field, '上装 白色');
    await tester.pumpAndSettle();
    expect(find.text('白衬衫'), findsOneWidget);
    expect(find.text('黑裤子'), findsNothing);
    await tester.enterText(field, '上装 黑色');
    await tester.pumpAndSettle();
    expect(find.text('没有匹配的衣物，请换个关键词'), findsOneWidget);
    await tester.tap(find.byTooltip('清空筛选'));
    await tester.pumpAndSettle();
    expect(more, findsOneWidget);
  });

  testWidgets(
      'saved outfits skip missing and discarded garments without leaving gaps',
      (tester) async {
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.url.path == '/items') {
            return response([
              ...items,
              {'id': 'old', 'name': '旧外套', 'managementStatus': 'discarded'},
            ]);
          }
          return response([
            {
              'id': 'outfit',
              'name': '通勤组合',
              'source': 'manual',
              'itemIds': '["shirt","removed","old","shoes","pants"]'
            }
          ]);
        }));
    await tester.pumpWidget(MaterialApp(home: MyOutfitsPage(client: client)));
    await tester.pumpAndSettle();
    expect(find.text('通勤组合'), findsOneWidget);
    expect(find.byType(GarmentImage), findsNothing);
    await tester.tap(find.text('通勤组合'));
    await tester.pumpAndSettle();
    for (final name in ['白衬衫', '黑裤子', '运动鞋']) {
      expect(find.text(name), findsOneWidget);
    }
    expect(find.text('单品已删除'), findsNothing);
    expect(find.text('旧外套'), findsNothing);
    expect(find.byType(GarmentImage), findsNWidgets(3));
    expect(find.byIcon(Icons.image_not_supported_outlined), findsNWidgets(3));
    final shirt = tester.getTopLeft(find.text('白衬衫'));
    final shoes = tester.getTopLeft(find.text('运动鞋'));
    expect(shoes.dy, shirt.dy);
    expect(shoes.dx - shirt.dx, 110);
    expect(tester.getTopLeft(find.text('黑裤子')).dx, greaterThan(shoes.dx));
  });

  testWidgets(
      'manual creation rejects blank name or category and accepts a category chip',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 740));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final posts = <Map<String, dynamic>>[];
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.method == 'GET') return response(items);
          posts.add(jsonDecode(request.body) as Map<String, dynamic>);
          return response({'id': 'new-outfit'});
        }));
    await tester.pumpWidget(MaterialApp(
        home: OutfitEditorPage(client: client, categories: const ['周末'])));
    await tester.pumpAndSettle();

    Future<void> tapVisible(Finder target) async {
      tester.testTextInput.hide();
      await tester.pumpAndSettle();
      await tester.dragUntilVisible(
          target, find.byType(ListView), const Offset(0, -250));
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    void expectFieldError(Finder field, String message) {
      expect(field.hitTestable(), findsOneWidget);
      final error = find.text(message);
      expect(error, findsOneWidget);
      final viewport = tester.getRect(find.byType(ListView));
      expect(viewport.contains(tester.getCenter(error)), isTrue);
      expect(posts, isEmpty);
    }

    final name = find.widgetWithText(TextField, '搭配名称（必填）');
    final category = find.widgetWithText(TextField, '分类（必填）');
    final save = find.text('保存搭配');
    await tester.enterText(name, '   ');
    await tester.enterText(category, '通勤');
    await tapVisible(find.byKey(const ValueKey('outfit-item-shirt')));
    await tapVisible(find.byKey(const ValueKey('outfit-item-pants')));
    await tester.tap(save);
    await tester.pumpAndSettle();
    expectFieldError(name, '请填写搭配名称');

    await tester.enterText(name, '春日出游');
    await tester.enterText(category, '   ');
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('请填写搭配名称'), findsNothing);
    expectFieldError(category, '请选择或填写分类');

    await tapVisible(find.widgetWithText(ActionChip, '周末'));
    expect(find.text('请选择或填写分类'), findsNothing);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(posts.single['category'], '周末');
    expect(posts.single['itemIds'], ['shirt', 'pants']);
  });

  testWidgets('manual outfit saves precisely the selected garments',
      (tester) async {
    Map<String, dynamic>? saved;
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          if (request.method == 'GET') return response(items);
          expect(request.url.path, '/outfits');
          saved = jsonDecode(request.body) as Map<String, dynamic>;
          return response({'id': 'new-outfit'});
        }));
    await tester
        .pumpWidget(MaterialApp(home: OutfitEditorPage(client: client)));
    await tester.pumpAndSettle();
    await tester.enterText(
        find.widgetWithText(TextField, '搭配名称（必填）'), ' 我的通勤搭配 ');
    await tester.enterText(find.widgetWithText(TextField, '分类（必填）'), ' 通勤 ');
    tester.testTextInput.hide();
    await tester.pump();
    await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('outfit-item-shirt'))),
        alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('outfit-item-shirt')));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, '筛选衣物'), '裤子');
    tester.testTextInput.hide();
    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
        tester.element(find.byKey(const ValueKey('outfit-item-pants'))),
        alignment: 0.5);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('outfit-item-pants')));
    await tester.pumpAndSettle();
    expect(find.text('已选择 2 件'), findsOneWidget);
    await tester.tap(find.text('保存搭配'));
    await tester.pumpAndSettle();
    expect(saved?['name'], '我的通勤搭配');
    expect(saved?['category'], '通勤');
    for (final field in ['scene', 'style', 'season']) {
      expect(saved?[field], isEmpty);
    }
    expect(saved?['itemIds'], ['shirt', 'pants']);
  });
}
