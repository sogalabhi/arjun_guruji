import 'package:arjun_guruji/features/Audiobooks/domain/audiobook.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// An audiobook's cover: the copy bundled with the app when there is one,
/// otherwise the cover from the web.
class AudiobookCover extends StatelessWidget {
  final Audiobook book;
  final double width;
  final double height;
  const AudiobookCover(
      {super.key, required this.book, required this.width, required this.height});

  @override
  Widget build(BuildContext context) {
    final asset = book.coverAsset;
    if (asset != null) {
      return Image.asset(asset, width: width, height: height, fit: BoxFit.cover);
    }
    final box = Container(
      width: width,
      height: height,
      color: Colors.white12,
      alignment: Alignment.center,
      child: const Icon(Icons.headphones_rounded, color: Colors.white70, size: 36),
    );
    if (book.coverUrl.isEmpty) return box;
    return CachedNetworkImage(
      imageUrl: book.coverUrl,
      width: width,
      height: height,
      fit: BoxFit.cover,
      memCacheWidth: (width * 3).round(),
      placeholder: (_, __) => box,
      errorWidget: (_, __, ___) => box,
    );
  }
}
