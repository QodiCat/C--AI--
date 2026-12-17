import "dart:typed_data";
import "package:flutter/material.dart";

class WardrobeItem {
  const WardrobeItem(this.name, this.category, this.color, this.icon, this.tint,
      {this.image, this.imageUri, this.data = const {}});
  final String name, category, color;
  final IconData icon;
  final Color tint;
  final Uint8List? image;
  final String? imageUri;
  final Map<String, dynamic> data;

  static String? thumbnailUri(Map<String, dynamic> data) {
    final uri = data['thumbnailImageUrl'] as String?;
    return uri != null && uri.isNotEmpty ? uri : null;
  }

  static String? preferredImageUri(Map<String, dynamic> data) {
    final cutout = data["cutoutImageUrl"] as String?;
    final original = data["originalImageUrl"] as String?;
    if (cutout?.isNotEmpty == true) return cutout;
    return original?.isNotEmpty == true ? original : null;
  }
}
