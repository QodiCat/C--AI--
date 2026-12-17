import "package:flutter/material.dart";

import "../../core/network/api_client.dart";
import "../profile/presentation/profile_page.dart";
import "../today_recommendation/presentation/today_recommendation_page.dart";
import "../wardrobe/presentation/wardrobe_page.dart";
import "../wear_history/presentation/wear_history_page.dart";
import "../outfits/presentation/my_outfits_page.dart";

enum _Tab { wardrobe, today, outfits, history, profile }

class AppShellPage extends StatefulWidget {
  const AppShellPage({super.key, required this.onLogout, this.client});
  final ApiClient? client;
  final VoidCallback onLogout;

  @override
  State<AppShellPage> createState() => _AppShellPageState();
}

class _AppShellPageState extends State<AppShellPage> {
  _Tab current = _Tab.wardrobe;
  final visited = {_Tab.wardrobe};
  final revisions = {for (final tab in _Tab.values) tab: 0};

  // Do not load inactive tabs. Writes invalidate only their dependents.
  void invalidate(Set<_Tab> tabs) {
    if (!mounted) return;
    setState(() {
      for (final tab in tabs) {
        if (tab == current) {
          revisions[tab] = revisions[tab]! + 1;
        } else {
          visited.remove(tab);
        }
      }
    });
  }

  Widget page(_Tab tab) => switch (tab) {
        _Tab.wardrobe => WardrobePage(
            client: widget.client,
            onItemsChanged: () => invalidate(
                {_Tab.today, _Tab.outfits, _Tab.history, _Tab.profile})),
        _Tab.today => TodayRecommendationPage(
            client: widget.client,
            onSaved: () =>
                invalidate({_Tab.outfits, _Tab.history, _Tab.profile})),
        _Tab.outfits => MyOutfitsPage(
            client: widget.client,
            onChanged: () => invalidate({_Tab.history, _Tab.profile})),
        _Tab.history =>
          WearHistoryPage(onRecorded: () => invalidate({_Tab.profile})),
        _Tab.profile => ProfilePage(
            onLogout: widget.onLogout,
            onDisplayChanged: () => invalidate({_Tab.wardrobe})),
      };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
          child: IndexedStack(
        index: current.index,
        children: [
          for (final tab in _Tab.values)
            TickerMode(
              key: ValueKey((tab, revisions[tab])),
              enabled: tab == current,
              child:
                  visited.contains(tab) ? page(tab) : const SizedBox.shrink(),
            )
        ],
      )),
      bottomNavigationBar: Container(
          decoration: BoxDecoration(
              border: Border(
                  top: BorderSide(color: Theme.of(context).dividerColor))),
          child: NavigationBar(
            selectedIndex: current.index,
            onDestinationSelected: (value) {
              if (current.index == value) return;
              FocusScope.of(context).unfocus();
              setState(() {
                current = _Tab.values[value];
                visited.add(current);
              });
            },
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.checkroom_outlined),
                selectedIcon: Icon(Icons.checkroom),
                label: "衣橱",
              ),
              NavigationDestination(
                icon: Icon(Icons.auto_awesome_outlined),
                selectedIcon: Icon(Icons.auto_awesome),
                label: "今日 AI 搭配",
              ),
              NavigationDestination(
                icon: Icon(Icons.collections_bookmark_outlined),
                selectedIcon: Icon(Icons.collections_bookmark),
                label: "我的搭配",
              ),
              NavigationDestination(
                icon: Icon(Icons.calendar_month_outlined),
                selectedIcon: Icon(Icons.calendar_month),
                label: "记录",
              ),
              NavigationDestination(
                icon: Icon(Icons.person_outline),
                selectedIcon: Icon(Icons.person),
                label: "我的",
              ),
            ],
          )),
    );
  }
}
