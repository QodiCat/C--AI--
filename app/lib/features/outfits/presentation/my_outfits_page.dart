import 'package:flutter/material.dart';

import '../../../core/network/api_client.dart';
import '../../../core/network/app_config.dart';
import 'outfit_images.dart';
import 'outfit_editor_page.dart';

class MyOutfitsPage extends StatefulWidget {
  const MyOutfitsPage({super.key, this.client, this.onChanged});
  final VoidCallback? onChanged;
  final ApiClient? client;
  @override
  State<MyOutfitsPage> createState() => _MyOutfitsPageState();
}

class _MyOutfitsPageState extends State<MyOutfitsPage> {
  late final client = widget.client ?? ApiClient(baseUrl: AppConfig.apiBaseUrl);
  late OutfitCatalog catalog = OutfitCatalog(client);
  List<dynamic>? outfits;
  String? error;
  String? filter;
  final deleting = <String>{};
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final response = await client.get('/outfits');
      if (mounted) {
        setState(() {
          outfits = response['data'] as List;
          catalog = OutfitCatalog(client);
          error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => error = e.toString());
    }
  }

  List<String> get categories => (outfits ?? [])
      .map((outfit) => outfit['category'] as String? ?? '')
      .where((category) => category.isNotEmpty)
      .toSet()
      .toList()
    ..sort();

  Future<void> openEditor([Map<String, dynamic>? outfit]) async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => OutfitEditorPage(
          client: client, outfit: outfit, categories: categories),
    ));
    if (saved == true && mounted) {
      widget.onChanged?.call();
      await load();
    }
  }

  Future<void> remove(Map<String, dynamic> outfit) async {
    final confirmed = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
              title: const Text('删除搭配'),
              content: Text('确认删除“${outfit['name']}”？衣橱里的衣物和已有穿搭记录会保留。'),
              actions: [
                TextButton(
                    onPressed: () => Navigator.pop(dialogContext, false),
                    child: const Text('取消')),
                FilledButton(
                    onPressed: () => Navigator.pop(dialogContext, true),
                    child: const Text('确认删除')),
              ],
            ));
    if (confirmed != true || !mounted) return;
    final id = outfit['id'] as String;
    setState(() => deleting.add(id));
    try {
      await client.delete('/outfits/$id');
      if (mounted) {
        widget.onChanged?.call();
        await load();
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => deleting.remove(id));
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      body: RefreshIndicator(
          onRefresh: load,
          child: ListView(padding: const EdgeInsets.all(20), children: [
            Row(children: [
              Expanded(
                  child: Text('我的搭配',
                      style: Theme.of(context).textTheme.headlineMedium)),
              const SizedBox(width: 8),
              FilledButton.icon(
                  onPressed: () => openEditor(),
                  icon: const Icon(Icons.add),
                  label: const Text('手动添加')),
            ]),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              ChoiceChip(
                  label: const Text('全部'),
                  selected: filter == null,
                  onSelected: (_) => setState(() => filter = null)),
              ...categories.map((category) => ChoiceChip(
                  label: Text(category),
                  selected: filter == category,
                  onSelected: (_) => setState(() => filter = category))),
            ]),
            if (filter != null &&
                outfits != null &&
                !outfits!.any((o) => (o['category'] ?? '') == filter))
              const Padding(
                  padding: EdgeInsets.all(16), child: Text('这个分类还没有搭配')),
            if (error != null) TextButton(onPressed: load, child: Text(error!)),
            if (outfits == null && error == null)
              const Center(child: CircularProgressIndicator()),
            if (outfits?.isEmpty == true)
              const Padding(
                  padding: EdgeInsets.all(24),
                  child: Text('还没有搭配，点击「手动添加」创建第一套搭配。')),
            ...?outfits
                ?.where(
                    (o) => filter == null || (o['category'] ?? '') == filter)
                .map((raw) => buildOutfitCard(raw as Map<String, dynamic>)),
          ])));

  Widget buildOutfitCard(Map<String, dynamic> outfit) {
    final id = outfit['id'] as String;
    final name = outfit['name'] as String? ?? '';
    final category = outfit['category'] as String? ?? '';
    final details = [
      if (outfit['source'] != null && outfit['source'] != 'manual') 'AI 搭配',
      outfit['scene'],
      outfit['style'],
      outfit['season'],
    ].whereType<String>().where((value) => value.isNotEmpty).join(' · ');

    return Card(
      key: PageStorageKey('outfit-$id'),
      clipBehavior: Clip.antiAlias,
      child: ExpansionTile(
        tilePadding: const EdgeInsets.only(left: 16, right: 12),
        shape: const Border(),
        collapsedShape: const Border(),
        title: Row(children: [
          Expanded(
            child: Text(name.isEmpty ? '未命名搭配' : name,
                style: Theme.of(context)
                    .textTheme
                    .titleMedium
                    ?.copyWith(fontWeight: FontWeight.w600)),
          ),
          if (category.isNotEmpty) ...[
            const SizedBox(width: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 112),
              child: Chip(
                  label: Text(category,
                      maxLines: 1, overflow: TextOverflow.ellipsis)),
            ),
          ],
        ]),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        expandedAlignment: Alignment.centerLeft,
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
        children: [
          if (details.isNotEmpty) ...[
            Text(details),
            const SizedBox(height: 12),
          ],
          OutfitImages(ids: outfitItemIds(outfit['itemIds']), catalog: catalog),
          Wrap(spacing: 8, children: [
            TextButton.icon(
                key: ValueKey('edit-$id'),
                onPressed:
                    deleting.contains(id) ? null : () => openEditor(outfit),
                icon: const Icon(Icons.edit_outlined),
                label: const Text('编辑')),
            TextButton.icon(
                key: ValueKey('delete-$id'),
                onPressed: deleting.contains(id) ? null : () => remove(outfit),
                icon: const Icon(Icons.delete_outline),
                label: const Text('删除')),
          ]),
        ],
      ),
    );
  }
}
