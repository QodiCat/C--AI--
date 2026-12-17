import 'dart:convert';

import 'package:ai_closet_app/core/network/api_client.dart';
import 'package:ai_closet_app/features/app_shell/app_shell_page.dart';
import 'package:ai_closet_app/features/today_recommendation/presentation/today_recommendation_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  testWidgets('tabs load lazily, retain filters, and reload changed outfits',
      (tester) async {
    final calls = <String, int>{};
    final client = ApiClient(
        baseUrl: 'http://localhost',
        httpClient: MockClient((request) async {
          final path = request.url.path;
          calls.update(path, (count) => count + 1, ifAbsent: () => 1);
          final data =
              path == '/me' ? {'wardrobeDisplayPreferences': '{}'} : [];
          return http.Response(
              jsonEncode({'success': true, 'data': data}), 200);
        }));
    await tester.pumpWidget(
        MaterialApp(home: AppShellPage(client: client, onLogout: () {})));
    await tester.pumpAndSettle();
    expect(calls, {'/items': 1, '/me': 1});
    await tester.enterText(find.byType(TextField), '白色');
    Future<void> select(String tab) async {
      await tester.tap(find
          .descendant(of: find.byType(NavigationBar), matching: find.text(tab))
          .first);
      await tester.pumpAndSettle();
    }

    await select('我的搭配');
    await select('衣橱');
    expect(find.text('白色'), findsOneWidget);
    await select('我的搭配');
    expect(calls, {'/items': 1, '/me': 1, '/outfits': 1});
    await select('今日 AI 搭配');
    tester
        .widget<TodayRecommendationPage>(find.byType(TodayRecommendationPage))
        .onSaved!();
    await tester.pumpAndSettle();
    await select('我的搭配');
    expect(calls['/outfits'], 2);
    await select('衣橱');
    expect(calls['/items'], 1);
    expect(find.text('白色'), findsOneWidget);
  });
}
