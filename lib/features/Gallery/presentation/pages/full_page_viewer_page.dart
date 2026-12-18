import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:photo_view/photo_view.dart';
import 'package:photo_view/photo_view_gallery.dart';
import 'package:share_plus/share_plus.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

class FullScreenImageViewer extends StatefulWidget {
  final List<String> imageUrls;
  final int initialIndex;

  /// Shows a Share button for photos that live on the web (not bundled ones).
  final bool canShare;

  const FullScreenImageViewer({
    super.key,
    required this.imageUrls,
    required this.initialIndex,
    this.canShare = false,
  });

  @override
  FullScreenImageViewerState createState() => FullScreenImageViewerState();
}

class FullScreenImageViewerState extends State<FullScreenImageViewer> {
  bool _showControls = true; // ✅ Controls Visibility Toggle
  late int _current = widget.initialIndex;

  // Created once here. A controller made inside build() starts again at the
  // first photo on every rebuild (for example when tapping to hide controls).
  late final PageController _pageController = PageController(
    initialPage: widget.initialIndex,
  );

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          /// 🖼 Full-Screen Image Viewer with Swipe & Zoom
          GestureDetector(
            onTap: () => setState(
              () => _showControls = !_showControls,
            ), // 👆 Tap to Hide/Show Controls
            child: PhotoViewGallery.builder(
              itemCount: widget.imageUrls.length,
              pageController: _pageController,
              onPageChanged: (i) => setState(() => _current = i),
              builder: (context, index) {
                return PhotoViewGalleryPageOptions(
                  imageProvider: widget.imageUrls[index].startsWith('assets/')
                      ? AssetImage(widget.imageUrls[index]) as ImageProvider
                      : CachedNetworkImageProvider(widget.imageUrls[index]),
                  minScale: PhotoViewComputedScale.contained,
                  maxScale: PhotoViewComputedScale.covered * 2.5,
                  heroAttributes: PhotoViewHeroAttributes(tag: "hero_$index"),
                );
              },
            ),
          ),

          /// 🔼 Close Button (Visible when _showControls is true)
          if (_showControls)
            Positioned(
              top: 40,
              right: 20,
              child: IconButton(
                tooltip: context.tr('gallery.closePhoto'),
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                icon: const Icon(Icons.close, color: Colors.white, size: 30),
                onPressed: () => Navigator.pop(context),
              ),
            ),

          if (_showControls && widget.imageUrls.length > 1)
            Positioned(
              top: 40,
              left: 20,
              child: Container(
                constraints: const BoxConstraints(minHeight: 48),
                alignment: Alignment.center,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Text(
                  context.tr('viewer.count', {'i': _current + 1, 'n': widget.imageUrls.length}),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
              ),
            ),

          /// 📤 Share (web photos only)
          if (_showControls &&
              widget.canShare &&
              !widget.imageUrls[_current].startsWith('assets/'))
            Positioned(
              bottom: 30,
              right: 20,
              child: FilledButton.icon(
                onPressed: () => _share(widget.imageUrls[_current]),
                icon: const Icon(Icons.share),
                label: Text(context.tr('events.share')),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.amber[400],
                  foregroundColor: Colors.black,
                  minimumSize: const Size(48, 48),
                  textStyle: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _share(String url) async {
    try {
      await Share.shareUri(Uri.parse(url));
    } catch (_) {}
  }

  // Removed save image method
  // Future<void> _saveImage(String url) async {
  //   try {
  //     print("url: $url");
  //     // final response = await http.get(Uri.parse(url));
  //     // final Uint8List bytes = response.bodyBytes;
  //     // final result =
  //     // await ImageGallerySaver.saveImage(bytes, name: "downloaded_image");
  //     // if (result['isSuccess']) {
  //     //   Fluttertoast.showToast(msg: "✅ Image saved to gallery!");
  //     // } else {
  //     //   Fluttertoast.showToast(msg: "❌ Failed to save image!");
  //     // }
  //   } catch (e) {
  //     Fluttertoast.showToast(msg: "⚠ Error: $e");
  //   }
  // }
}
