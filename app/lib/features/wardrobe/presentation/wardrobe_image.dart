import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../data/image_signatures.dart';
import '../data/wardrobe_image_loader.dart';
import '../data/wardrobe_repository.dart';

class WardrobeImage extends StatefulWidget {
  const WardrobeImage({
    super.key,
    required this.uri,
    required this.repository,
    this.thumbnail = false,
    this.fit = BoxFit.contain,
  });

  final String uri;
  final WardrobeRepository repository;
  final bool thumbnail;
  final BoxFit fit;

  @override
  State<WardrobeImage> createState() => _WardrobeImageState();
}

class _WardrobeImageState extends State<WardrobeImage> {
  String? _key;
  late Future<Uint8List> _image;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void didUpdateWidget(WardrobeImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    _load();
  }

  void _load() {
    final key =
        '${wardrobeImageKey(widget.repository.baseUrl, widget.uri)}:${widget.thumbnail}';
    if (key == _key) return;
    _key = key;
    _image = WardrobeImageLoader.shared
        .load(widget.repository, widget.uri, thumbnail: widget.thumbnail);
  }

  static const placeholder = ColoredBox(
    color: ClosetColors.mist,
    child:
        Center(child: Icon(Icons.image_outlined, color: ClosetColors.silver)),
  );

  @override
  Widget build(BuildContext context) => FutureBuilder<Uint8List>(
        key: ValueKey(_key),
        future: _image,
        builder: (context, snapshot) {
          if (snapshot.hasError) return _error();
          if (!snapshot.hasData) return placeholder;
          return Image.memory(snapshot.data!,
              fit: widget.fit,
              errorBuilder: (_, error, trace) => _error(),
              frameBuilder: (context, child, frame, synchronous) {
                if (synchronous) return child;
                return Stack(fit: StackFit.expand, children: [
                  if (frame == null) placeholder,
                  AnimatedOpacity(
                    opacity: frame == null ? 0 : 1,
                    duration: const Duration(milliseconds: 180),
                    child: child,
                  ),
                ]);
              });
        },
      );

  Widget _error() => Center(
        child: IconButton(
          icon: const Icon(Icons.refresh),
          tooltip: '图片加载失败，点击重试',
          onPressed: () async {
            final failed = _key;
            await WardrobeImageLoader.shared
                .evict(widget.repository, widget.uri);
            if (!mounted || failed != _key) return;
            setState(() {
              _key = null;
              _load();
            });
          },
        ),
      );
}
