import 'package:arjun_guruji/core/reader/reader_page.dart';
import 'package:arjun_guruji/features/Astottaras/domain/entity/astottara.dart';
import 'package:flutter/material.dart';

/// Opens an astottara in the reader. One without text yet opens nothing.
void openAstottara(BuildContext context, Astottara astottara) {
  final content = astottara.content;
  if (content == null) return;
  Navigator.push(
    context,
    MaterialPageRoute(
      builder: (_) => ReaderPage(kind: 'astottara', title: astottara.title, content: content),
    ),
  );
}
