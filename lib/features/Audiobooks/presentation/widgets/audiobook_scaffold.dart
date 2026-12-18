import 'package:arjun_guruji/core/widgets/gradient_app_bar.dart';
import 'package:arjun_guruji/core/widgets/gradient_background.dart';
import 'package:arjun_guruji/features/Audiobooks/data/audiobook_catalog.dart';
import 'package:arjun_guruji/features/Audiobooks/domain/audiobook_progress.dart';
import 'package:arjun_guruji/injection_container.dart';
import 'package:flutter/material.dart';
import 'package:arjun_guruji/core/i18n/language_scope.dart';

/// The navy-to-blue page used by the shelf and the book page.
class AudiobookScaffold extends StatelessWidget {
  final String title;
  final Widget child;
  const AudiobookScaffold(
      {super.key, required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: GradientAppBar(title: title, showBackButton: true),
      body: GradientBackground(child: SafeArea(child: child)),
    );
  }
}

/// The catalogue and progress store, from the app's service locator unless given.
class AudiobookDeps {
  final AudiobookCatalog catalog;
  final AudiobookProgressStore store;
  AudiobookDeps({AudiobookCatalog? catalog, AudiobookProgressStore? store})
      : catalog = catalog ?? AudiobookCatalog.instance,
        store = store ?? sl<AudiobookProgressStore>();
}

/// Shown while the chapter list loads, or when it cannot.
class AudiobookMessage extends StatelessWidget {
  final String text;
  final VoidCallback? onRetry;
  const AudiobookMessage({super.key, required this.text, this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.white, fontSize: 18)),
            if (onRetry != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onRetry,
                icon: const Icon(Icons.refresh),
                label: Text(context.tr('common.tryAgain'), style: const TextStyle(fontSize: 16)),
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
