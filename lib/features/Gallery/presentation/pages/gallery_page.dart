import 'package:arjun_guruji/core/widgets/brand_colors.dart';
import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/Gallery/data/gallery_repository.dart';
import 'package:arjun_guruji/features/Gallery/domain/gallery_photo.dart';
import 'package:arjun_guruji/features/Gallery/presentation/pages/full_page_viewer_page.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_staggered_grid_view/flutter_staggered_grid_view.dart';

/// Photos of Guruji: one grid, tap for the full screen viewer.
class GalleryPage extends StatefulWidget {
  final GalleryRepository? repository;
  const GalleryPage({super.key, this.repository});

  @override
  State<GalleryPage> createState() => _GalleryPageState();
}

class _GalleryPageState extends State<GalleryPage> {
  late final GalleryRepository _repository =
      widget.repository ?? GalleryRepository();
  late Future<GalleryResult> _result = _repository.load();

  void _reload() {
    setState(() {
      _result = _repository.load();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const GradientAppBar(title: 'Gallery'),
      body: GradientBackground(
        child: FutureBuilder<GalleryResult>(
          future: _result,
          builder: (context, snapshot) {
            if (snapshot.connectionState != ConnectionState.done) {
              return const _Loading();
            }
            if (snapshot.hasError || snapshot.data == null) {
              return _Message(
                title: 'Could not load the photos',
                text: 'Please check your internet connection and try again.',
                onRetry: _reload,
              );
            }
            final result = snapshot.data!;
            if (result.photos.isEmpty) {
              return const _Message(
                title: 'No photos yet',
                text: 'Photos will appear here soon.',
              );
            }
            return _Grid(result: result, onRetry: _reload);
          },
        ),
      ),
    );
  }
}

class _Grid extends StatelessWidget {
  final GalleryResult result;
  final VoidCallback onRetry;
  const _Grid({required this.result, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final photos = result.photos;
    final columns = MediaQuery.of(context).size.width > 600 ? 4 : 2;
    return Column(
      children: [
        if (result.isStale)
          _StaleBanner(source: result.source, onRetry: onRetry),
        Expanded(
          child: MasonryGridView.count(
            padding: const EdgeInsets.all(8),
            crossAxisCount: columns,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            itemCount: photos.length,
            itemBuilder: (context, index) => _Tile(
              photo: photos[index],
              index: index,
              total: photos.length,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => FullScreenImageViewer(
                    imageUrls: [for (final p in photos) p.full],
                    initialIndex: index,
                    canShare: true,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  final GalleryPhoto photo;
  final int index;
  final int total;
  final VoidCallback onTap;
  const _Tile({
    required this.photo,
    required this.index,
    required this.total,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final label = photo.caption.isEmpty
        ? 'Photo ${index + 1} of $total'
        : 'Photo ${index + 1} of $total: ${photo.caption}';
    final box = AspectRatio(
      aspectRatio: photo.aspectRatio ?? 1,
      child: photo.isAsset
          ? Image.asset(
              photo.thumb,
              fit: BoxFit.cover,
              cacheWidth: 600,
              errorBuilder: (_, __, ___) => const _Broken(),
            )
          : CachedNetworkImage(
              imageUrl: photo.thumb,
              fit: BoxFit.cover,
              memCacheWidth: 600,
              fadeInDuration: MediaQuery.of(context).disableAnimations
                  ? Duration.zero
                  : const Duration(milliseconds: 200),
              placeholder: (_, __) =>
                  const ColoredBox(color: Color(0x33FFFFFF)),
              errorWidget: (_, __, ___) => const _Broken(),
            ),
    );
    return Semantics(
      button: true,
      label: 'Open $label',
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Material(
          color: const Color(0x33FFFFFF),
          child: InkWell(onTap: onTap, child: box),
        ),
      ),
    );
  }
}

class _Broken extends StatelessWidget {
  const _Broken();
  @override
  Widget build(BuildContext context) => const ColoredBox(
        color: Color(0x33FFFFFF),
        child: Center(
          child: Icon(Icons.broken_image, size: 48, color: Colors.white70),
        ),
      );
}

class _Loading extends StatelessWidget {
  const _Loading();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Loading photos',
      child: GridView.count(
        padding: const EdgeInsets.all(8),
        crossAxisCount: MediaQuery.of(context).size.width > 600 ? 4 : 2,
        mainAxisSpacing: 8,
        crossAxisSpacing: 8,
        children: List.generate(
          6,
          (_) => DecoratedBox(
            decoration: BoxDecoration(
              color: const Color(0x33FFFFFF),
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
    );
  }
}

class _StaleBanner extends StatelessWidget {
  final GallerySource source;
  final VoidCallback onRetry;
  const _StaleBanner({required this.source, required this.onRetry});

  @override
  Widget build(BuildContext context) {
    final saved = source == GallerySource.saved;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(8, 8, 8, 0),
      padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              saved
                  ? 'You are offline. Showing the photos saved earlier.'
                  : 'You are offline. Showing the photos in the app.',
              style: const TextStyle(color: Colors.white, fontSize: 16),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            style: TextButton.styleFrom(
              foregroundColor: Brand.yellow,
              minimumSize: const Size(48, 48),
              textStyle: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
            child: const Text('Try again'),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final String title;
  final String text;
  final VoidCallback? onRetry;
  const _Message({required this.title, required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              text,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.white70, fontSize: 16),
            ),
            if (onRetry != null) ...[
              const SizedBox(height: 24),
              FilledButton(
                onPressed: onRetry,
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.yellow,
                  foregroundColor: Brand.navy,
                  minimumSize: const Size(48, 48),
                  textStyle: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                child: const Text('Try again'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
