import 'package:flutter/material.dart';

/// The app's brand colours: navy to royal blue gradient, yellow accent.
class Brand {
  Brand._();

  static const Color navy = Color(0xFF010036);
  static const Color royal = Color(0xFF332FFF);
  static const Color yellow = Color(0xFFFFD146);

  static const LinearGradient gradient = LinearGradient(
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
    colors: [navy, royal],
  );
}
