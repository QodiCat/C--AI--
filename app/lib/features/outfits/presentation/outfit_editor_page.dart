import 'package:flutter/material.dart';
import '../../../core/network/api_client.dart';
import 'outfit_images.dart';

class OutfitEditorPage extends StatefulWidget {
  const OutfitEditorPage(
      {super.key,
      required this.client,
      this.outfit,
      this.categories = const []});
  final ApiClient client;
  final Map<String, dynamic>? outfit;
  final List<String> categories;
  @override
  State<OutfitEditorPage> createState() => _OutfitEditorPageState();
}

class _OutfitEditorPageState extends State<OutfitEditorPage> {
  late final catalog = OutfitCatalog(widget.client);
  late final name =
      TextEditingController(text: widget.outfit?['name'] as String? ?? '');
  late final scene =
      TextEditingController(text: widget.outfit?['scene'] as String? ?? '');
  late final style =
      TextEditingController(text: widget.outfit?['style'] as String? ?? '');
  late final category =
      TextEditingController(text: widget.outfit?['category'] as String? ?? '');
  late final season =
      TextEditingController(text: widget.outfit?['season'] as String? ?? '');
  late final selected = outfitItemIds(widget.outfit?['itemIds']).toSet();
  final search = TextEditingController();
  static const pageSize = 12;
  int limit = pageSize;

  final scrollController = ScrollController();
  bool get creating => widget.outfit == null;
  bool showFieldErrors = false;
  String? get nameError => name.text.trim().isEmpty ? '请填写搭配名称' : null;
  String? get categoryError {
    final value = category.text.trim();
    if (creating && value.isEmpty) return '请选择或填写分类';
    if (value.length > 50) return '分类名称最多 50 个字符';
    return null;
  }

  bool saving = false;
  @override
  void dispose() {
    scrollController.dispose();
    search.dispose();
    name.dispose();
    scene.dispose();
    style.dispose();
    category.dispose();
    season.dispose();
    super.dispose();
  }

  Future<void> save() async {
    if (saving) return;
    FocusScope.of(context).unfocus();
    final messenger = ScaffoldMessenger.of(context);
    messenger.removeCurrentSnackBar();
    if (nameError != null || categoryError != null) {
      setState(() => showFieldErrors = true);
      scrollController.animateTo(0,
          duration: const Duration(milliseconds: 250), curve: Curves.easeOut);
      return;
    }
    if (selected.length < (creating ? 2 : 1)) {
      messenger.showSnackBar(
          SnackBar(content: Text(creating ? '请至少选择两件单品' : '请至少保留一件单品')));
      return;
    }
    setState(() => saving = true);
    try {
      final body = {
        'name': name.text.trim(),
        'scene': scene.text.trim(),
        'style': style.text.trim(),
        'category': category.text.trim(),
        'season': season.text.trim(),
        'itemIds': selected.toList(),
      };
      if (creating) {
        await widget.client.post('/outfits', body: body);
      } else {
        await widget.client
            .patch('/outfits/${widget.outfit!['id']}', body: body);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text(e.toString())));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
      appBar: AppBar(
        title: Text(creating ? '手动添加搭配' : '编辑搭配'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: FilledButton(
              style: FilledButton.styleFrom(
                minimumSize: const Size(88, 40),
                padding: const EdgeInsets.symmetric(horizontal: 14),
              ),
              onPressed: saving ? null : save,
              child: Text(saving ? '保存中…' : '保存搭配'),
            ),
          ),
        ],
      ),
      body: ListView(
          controller: scrollController,
          padding: const EdgeInsets.all(20),
          children: [
            TextField(
                controller: name,
                enabled: !saving,
                onChanged: showFieldErrors ? (_) => setState(() {}) : null,
                decoration: InputDecoration(
                    labelText: '搭配名称（必填）',
                    errorText: showFieldErrors ? nameError : null)),
            TextField(
                controller: category,
                enabled: !saving,
                maxLength: 50,
                onChanged: showFieldErrors ? (_) => setState(() {}) : null,
                decoration: InputDecoration(
                    labelText: creating ? '分类（必填）' : '分类（可选）',
                    hintText: '可自定义，例如：上班、周末、运动',
                    errorText: showFieldErrors ? categoryError : null)),
            if (widget.categories.isNotEmpty)
              Wrap(
                  spacing: 8,
                  children: widget.categories
                      .map((value) => ActionChip(
                          label: Text(value),
                          onPressed: saving
                              ? null
                              : () => setState(() => category.text = value)))
                      .toList()),
            TextField(
                controller: scene,
                enabled: !saving,
                decoration: const InputDecoration(labelText: '场景（可选）')),
            TextField(
                controller: style,
                enabled: !saving,
                decoration: const InputDecoration(labelText: '风格（可选）')),
            TextField(
                controller: season,
                enabled: !saving,
                decoration: const InputDecoration(labelText: '季节（可选）')),
            const SizedBox(height: 16),
            Text('已选择 ${selected.length} 件'),
            if (selected.isNotEmpty)
              OutfitImages(ids: selected.toList(), catalog: catalog),
            const SizedBox(height: 16),
            FutureBuilder<List<Map<String, dynamic>>>(
                future: catalog.items(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Text('衣橱加载失败，请返回重试');
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  final items = snapshot.data!
                      .where((item) =>
                          item['managementStatus'] == 'normal' &&
                              item['wearableStatus'] == 'wearable' ||
                          selected.contains(item['id']))
                      .toList();
                  final availableIds =
                      snapshot.data!.map((item) => item['id']).toSet();
                  items.addAll(selected
                      .where((id) => !availableIds.contains(id))
                      .map((id) => <String, dynamic>{
                            'id': id,
                            'name': '已删除单品（点击移除）',
                            'originalImageUrl': ''
                          }));
                  if (items.isEmpty) return const Text('暂无可穿衣物，请先添加到衣橱。');
                  final terms =
                      search.text.trim().toLowerCase().split(RegExp(r'\s+'));
                  final matches = items.where((item) {
                    final description = [
                      item['name'],
                      item['categoryLevel1'],
                      item['categoryLevel2'],
                      item['primaryColor'],
                      item['secondaryColor'],
                    ].whereType<String>().join(' ').toLowerCase();
                    return terms.every(description.contains);
                  }).toList();
                  return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        TextField(
                          controller: search,
                          enabled: !saving,
                          onChanged: (_) => setState(() => limit = pageSize),
                          decoration: InputDecoration(
                            labelText: '筛选衣物',
                            hintText: '名称、分类、颜色，空格分隔',
                            prefixIcon: const Icon(Icons.search),
                            suffixIcon: search.text.isEmpty
                                ? null
                                : IconButton(
                                    tooltip: '清空筛选',
                                    icon: const Icon(Icons.clear),
                                    onPressed: () => setState(() {
                                      search.clear();
                                      limit = pageSize;
                                    }),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        if (matches.isEmpty) const Text('没有匹配的衣物，请换个关键词'),
                        Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: matches.take(limit).map((item) {
                              final id = item['id'] as String;
                              return SizedBox(
                                  width: 130,
                                  child: Card(
                                      color: selected.contains(id)
                                          ? Theme.of(context)
                                              .colorScheme
                                              .secondaryContainer
                                          : null,
                                      child: InkWell(
                                          key: ValueKey("outfit-item-$id"),
                                          onTap: saving
                                              ? null
                                              : () => setState(() {
                                                    if (!selected.add(id)) {
                                                      selected.remove(id);
                                                    }
                                                  }),
                                          child: Padding(
                                              padding: const EdgeInsets.all(8),
                                              child: Column(children: [
                                                GarmentImage(
                                                    item: item,
                                                    catalog: catalog),
                                                Text(item['name'] as String,
                                                    maxLines: 2),
                                                Icon(selected.contains(id)
                                                    ? Icons.check_circle
                                                    : Icons
                                                        .radio_button_unchecked)
                                              ])))));
                            }).toList()),
                        if (matches.length > limit)
                          Center(
                              child: TextButton(
                            onPressed: () => setState(() => limit += pageSize),
                            child: Text('显示更多（剩余 ${matches.length - limit} 件）'),
                          )),
                      ]);
                }),
          ]));
}
