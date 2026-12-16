import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/features/Lyrics/domain/entity/lyrics.dart';
import 'package:flutter/material.dart';

/// Opens a song's lyrics in the reader.
void openLyric(BuildContext context, Lyrics lyrics) {
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ReaderPage(
        kind: 'lyrics',
        content: lyrics.content ?? '',
        title: lyrics.title,
      ),
    ),
  );
}
