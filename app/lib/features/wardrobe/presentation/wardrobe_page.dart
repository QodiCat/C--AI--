import "../../../core/theme/app_theme.dart";
import "../models/wardrobe_tag_statistics.dart";
import "wardrobe_tag_statistics_sheet.dart";
import "wardrobe_add_choice.dart";
import "package:image_picker/image_picker.dart";
import "package:flutter/material.dart";

import "../../../core/network/api_client.dart";
import "../../../core/network/app_config.dart";
import "../data/wardrobe_repository.dart";
import "../data/wardrobe_display_repository.dart";
import "../models/wardrobe_display_preferences.dart";
import "wardrobe_display_settings_page.dart";
import "batch_upload_page.dart";

import "../models/wardrobe_item.dart";
import "upload_processing_page.dart";
import "item_detail_page.dart";
import "wardrobe_card.dart";

class WardrobePage extends StatefulWidget {
  const WardrobePage({super.key, this.client, this.onItemsChanged});
  final VoidCallback? onItemsChanged;
  final ApiClient? client;
  @override
  State<WardrobePage> createState() => _WardrobePageState();
}

class _WardrobePageState extends State<WardrobePage> {
  String category = "全部";
  int columns = 2;
  String? season;
  String? tag;
  final search = TextEditingController();
  WardrobeDisplayPreferences display = const WardrobeDisplayPreferences();
  List<String> get categories => ["全部", ...display.visibleCategories];
  final items = <WardrobeItem>[];
  bool loading = true;
  String? loadError;
  late final client = widget.client ?? ApiClient(baseUrl: AppConfig.apiBaseUrl);
  late final repository = WardrobeRepository(client);
  late final displayRepository = WardrobeDisplayRepository(client);

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  Future<void> _loadItems() async {
    try {
      final responses = await Future.wait<dynamic>(
          [repository.fetchItems(), displayRepository.fetch()]);
      final rows = responses[0] as List<dynamic>;
      final preferences = responses[1] as WardrobeDisplayPreferences;
      final loaded = <WardrobeItem>[];
      for (final row in rows) {
        if (row["managementStatus"] == "discarded") continue;
        itemCustomTags(row["customTags"]);
        final data = Map<String, dynamic>.from(row as Map);
        loaded.add(WardrobeItem(
            row["name"] as String,
            row["categoryLevel1"] as String,
            row["primaryColor"] as String,
            Icons.checkroom,
            ClosetColors.mist,
            imageUri: WardrobeItem.preferredImageUri(data),
            data: data));
      }
      if (mounted) {
        setState(() {
          display = preferences;
          if (!categories.contains(category)) category = "全部";
          if (season != null &&
              display.seasons.isNotEmpty &&
              !display.seasons.contains(season)) {
            season = null;
          }
          items
            ..clear()
            ..addAll(loaded);
          loading = false;
          loadError = null;
        });
      }
    } catch (error) {
      if (mounted) {
        setState(() {
          loading = false;
          loadError = "衣橱加载失败，请检查网络后重试";
        });
      }
    }
  }

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  List<WardrobeItem> get visibleItems => filteredItems
      .where((item) => WardrobeTagStatistics.matches(item.data, tag))
      .toList();

  List<WardrobeItem> get filteredItems => items.where((item) {
        final q = search.text.trim().toLowerCase();
        return display.matches(item.data) &&
            (category == "全部" || item.category == category) &&
            (season == null ||
                WardrobeDisplayPreferences.itemSeasons(item.data["seasons"])
                    .contains(season!)) &&
            (q.isEmpty ||
                item.name.toLowerCase().contains(q) ||
                item.color.contains(q));
      }).toList();

  @override
  Widget build(BuildContext context) => _buildPage(visibleItems);

  Widget _buildPage(List<WardrobeItem> visible) => Scaffold(
          body:
              CustomScrollView(key: const ValueKey("wardrobe-page"), slivers: [
        SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 14),
            sliver: SliverToBoxAdapter(
                child: Row(children: [
              Expanded(
                  child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                    Text("我的衣橱",
                        style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 4),
                    Wrap(spacing: 10, runSpacing: 2, children: [
                      Text("共 ${visible.length} 件单品",
                          style: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w600)),
                      Text(display.summary,
                          style: const TextStyle(
                              fontSize: 12, color: ClosetColors.muted)),
                    ])
                  ])),
              IconButton(
                  onPressed: loading ? null : _showWardrobeSettings,
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: "衣橱显示设置"),
              IconButton.filled(
                  onPressed: _showAddChoices,
                  icon: const Icon(Icons.add),
                  tooltip: "添加衣物"),
            ]))),
        SliverToBoxAdapter(
            child: SizedBox(
                height: 48,
                child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    scrollDirection: Axis.horizontal,
                    itemCount: categories.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 7),
                    itemBuilder: (_, i) {
                      final value = categories[i];
                      return ChoiceChip(
                          label: Text(value),
                          selected: category == value,
                          onSelected: (_) => setState(() => category = value),
                          showCheckmark: false,
                          selectedColor: ClosetColors.ink,
                          labelStyle: Theme.of(context)
                              .textTheme
                              .labelLarge
                              ?.copyWith(
                                  color: category == value
                                      ? Colors.white
                                      : ClosetColors.muted,
                                  fontWeight: FontWeight.w600));
                    }))),
        SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            sliver: SliverToBoxAdapter(
                child: TextField(
                    controller: search,
                    onChanged: (_) => setState(() {}),
                    decoration: InputDecoration(
                        hintText: "搜索衣物名称、颜色…",
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: IconButton(
                            tooltip: "搜索与筛选",
                            icon: const Icon(Icons.tune),
                            onPressed: _showFilters))))),
        if (tag != null)
          SliverToBoxAdapter(
              child: Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: InputChip(
                          label: Text(tag!.isEmpty ? "未设置标签" : "标签：$tag"),
                          onDeleted: () => setState(() => tag = null))))),
        if (loading)
          const SliverFillRemaining(
              child: Center(child: CircularProgressIndicator()))
        else if (loadError != null)
          SliverFillRemaining(
              child: Center(
                  child: TextButton(
                      onPressed: _loadItems, child: Text(loadError!))))
        else if (visible.isEmpty)
          SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Icon(Icons.checkroom_outlined,
                    size: 48, color: ClosetColors.muted),
                const SizedBox(height: 16),
                Text(items.isEmpty ? "衣橱还是空的" : "没有找到符合条件的衣物",
                    style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                if (items.isEmpty)
                  FilledButton.icon(
                      onPressed: _showAddChoices,
                      icon: const Icon(Icons.add),
                      label: const Text("添加第一件衣物"))
                else
                  TextButton(
                      onPressed: _showFilters, child: const Text("调整筛选")),
              ])))
        else
          SliverPadding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
              sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate(
                      (context, i) => WardrobeCard(
                          compact: columns > 2,
                          repository: repository,
                          item: visible[i],
                          onTap: () async {
                            var changed = false;
                            await Navigator.push(
                                context,
                                MaterialPageRoute(
                                    builder: (_) => ItemDetailPage(
                                        item: visible[i],
                                        onChanged: () => changed = true,
                                        repository: repository)));
                            if (mounted && changed) {
                              widget.onItemsChanged?.call();
                              await _loadItems();
                            }
                          }),
                      childCount: visible.length),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: columns,
                      childAspectRatio: .79,
                      crossAxisSpacing: columns > 2 ? 6 : 12,
                      mainAxisSpacing: columns > 2 ? 6 : 12))),
      ]));

  Future<void> _editDisplay() async {
    final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
            builder: (_) =>
                WardrobeDisplaySettingsPage(repository: displayRepository)));
    if (saved == true && mounted) {
      await _loadItems();
    }
  }

  Future<void> _showWardrobeSettings() async {
    final openDisplaySettings = await showModalBottomSheet<String>(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        builder: (sheetContext) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("衣橱设置", style: Theme.of(context).textTheme.titleLarge),
                  const SizedBox(height: 16),
                  const Text("视图大小"),
                  const SizedBox(height: 8),
                  Wrap(spacing: 8, children: [
                    for (final count in [2, 3, 4])
                      ChoiceChip(
                        label: Text("$count 列"),
                        selected: columns == count,
                        showCheckmark: false,
                        onSelected: (_) => setState(() => columns = count),
                      ),
                  ]),
                  const SizedBox(height: 8),
                  ListTile(
                    leading: const Icon(Icons.label_outline),
                    title: const Text("自定义标签统计"),
                    trailing: const Icon(Icons.chevron_right),
                    enabled: !loading && loadError == null,
                    onTap: () => Navigator.pop(sheetContext, "tags"),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.checkroom_outlined),
                    title: const Text("类型与季节显示"),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => Navigator.pop(sheetContext, "display"),
                  ),
                ])));
    if (!mounted) return;
    if (openDisplaySettings == "display") {
      await _editDisplay();
      return;
    }
    if (openDisplaySettings == "tags") {
      final selection = await showModalBottomSheet<WardrobeTagSelection>(
          context: context,
          isScrollControlled: true,
          builder: (_) => FractionallySizedBox(
              heightFactor: .8,
              child: WardrobeTagStatisticsSheet(
                  selectedTag: tag,
                  statistics: WardrobeTagStatistics(
                      filteredItems.map((item) => item.data)))));
      if (selection != null && mounted) setState(() => tag = selection.tag);
    }
  }

  Future<void> _showAddChoices() async {
    final source = await showModalBottomSheet<String>(
        context: context,
        shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
        builder: (c) => Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                      color: ClosetColors.silver,
                      borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 20),
              const Text("添加衣物",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.w800)),
              const SizedBox(height: 4),
              const Text("选择一种方式开始添加",
                  style: TextStyle(color: ClosetColors.muted)),
              const SizedBox(height: 20),
              Row(children: [
                Expanded(
                    child: WardrobeAddChoice(
                        icon: Icons.photo_camera_outlined,
                        title: "拍照添加",
                        subtitle: "拍摄衣物照片\nAI自动识别与抠图",
                        onTap: () => Navigator.pop(c, "camera"))),
                const SizedBox(width: 12),
                Expanded(
                    child: WardrobeAddChoice(
                        icon: Icons.photo_library_outlined,
                        title: "从相册添加",
                        subtitle: "选择已有图片\n批量识别衣物",
                        onTap: () => Navigator.pop(c, "gallery")))
              ]),
            ])));
    if (source == null) return;
    try {
      final picker = ImagePicker();
      final List<XFile> files;
      if (source == "camera") {
        final file = await picker.pickImage(
            source: ImageSource.camera,
            maxWidth: 1900,
            maxHeight: 1900,
            imageQuality: 85);
        files = file == null ? [] : [file];
      } else {
        files = await picker.pickMultiImage(
            maxWidth: 1900, maxHeight: 1900, imageQuality: 85);
      }
      if (files.isEmpty || !mounted) return;
      if (files.length > 9) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("每批最多选择 9 张图片，请重新选择")));
        return;
      }
      final photos = <BatchPhoto>[];
      for (final file in files) {
        final bytes = await file.readAsBytes();
        if (bytes.length > 10 * 1024 * 1024) {
          if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("${file.name} 超过 10 MB，请重新选择")));
          }
          return;
        }
        final extension = file.name.split(".").last.toLowerCase();
        photos.add(BatchPhoto(
            bytes,
            file.name,
            extension == "png"
                ? "image/png"
                : extension == "webp"
                    ? "image/webp"
                    : "image/jpeg"));
      }
      if (!mounted) return;
      if (photos.length == 1) {
        final photo = photos.first;
        final saved = await Navigator.push<WardrobeItem>(
            context,
            MaterialPageRoute(
                builder: (_) => UploadProcessingPage(
                    image: photo.bytes,
                    fileName: photo.name,
                    contentType: photo.contentType)));
        if (saved == null) return;
      } else {
        await Navigator.push<void>(context,
            MaterialPageRoute(builder: (_) => BatchUploadPage(photos: photos)));
        if (!photos.any((photo) => photo.saved)) return;
      }
      if (!mounted) return;
      widget.onItemsChanged?.call();
      await _loadItems();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(const SnackBar(content: Text("无法读取图片，请检查权限后重试")));
      }
    }
  }

  void _showFilters() => showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (c) => Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("搜索与筛选",
                    style:
                        TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                const SizedBox(height: 18),
                const Text("颜色", style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                    spacing: 8,
                    children: ["米白", "黑色", "灰色", "蓝色", "卡其"]
                        .map((e) => FilterChip(
                            label: Text(e),
                            selected: search.text == e,
                            onSelected: (_) {
                              setState(() => search.text = e);
                              Navigator.pop(c);
                            }))
                        .toList()),
                const SizedBox(height: 14),
                const Text("季节", style: TextStyle(fontWeight: FontWeight.w700)),
                const SizedBox(height: 8),
                Wrap(
                    spacing: 8,
                    children: (display.seasons.isEmpty
                            ? WardrobeDisplayPreferences.allSeasons
                            : display.seasons)
                        .map((value) => ChoiceChip(
                            label: Text(value),
                            selected: season == value,
                            onSelected: (selected) {
                              setState(() => season = selected ? value : null);
                              Navigator.pop(c);
                            }))
                        .toList()),
                const SizedBox(height: 16),
                OutlinedButton(
                    onPressed: () {
                      setState(() {
                        search.clear();
                        category = "全部";
                        season = null;
                        tag = null;
                      });
                      Navigator.pop(c);
                    },
                    child: const Text("重置筛选")),
              ])));
}
