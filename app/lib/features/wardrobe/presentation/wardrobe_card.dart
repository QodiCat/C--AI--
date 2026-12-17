import "../../../core/theme/app_theme.dart";
import "package:flutter/material.dart";
import "../data/wardrobe_repository.dart";
import "../models/wardrobe_item.dart";
import "wardrobe_image.dart";

class WardrobeCard extends StatelessWidget {
  const WardrobeCard(
      {super.key,
      required this.item,
      required this.repository,
      required this.onTap,
      this.compact = false});
  final WardrobeItem item;
  final WardrobeRepository repository;
  final bool compact;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(compact ? 10 : 16),
          side: const BorderSide(color: ClosetColors.line)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
          onTap: onTap,
          child:
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
                child: Container(
                    width: double.infinity,
                    color: item.tint,
                    child: item.imageUri != null
                        ? WardrobeImage(
                            uri: WardrobeItem.thumbnailUri(item.data) ??
                                item.imageUri!,
                            thumbnail: true,
                            repository: repository)
                        : item.image != null
                            ? Image.memory(item.image!, fit: BoxFit.cover)
                            : Icon(item.icon,
                                size: compact ? 28 : 48,
                                color: ClosetColors.muted))),
            Padding(
                padding: EdgeInsets.all(compact ? 6 : 12),
                child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                              fontSize: compact ? 12 : 15,
                              fontWeight: FontWeight.w700)),
                      if (!compact) const SizedBox(height: 3),
                      if (!compact)
                        Text("${item.category} · ${item.color}",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                                fontSize: 12, color: ClosetColors.muted))
                    ])),
          ])));
}
