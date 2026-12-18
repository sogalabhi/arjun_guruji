import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A chapter number inside a ring that fills as the chapter is heard.
class ChapterRing extends StatelessWidget {
  final double fraction;
  final int number;
  final bool current;
  final Color track;
  final Color fill;
  final Color textColor;

  const ChapterRing({
    super.key,
    required this.fraction,
    required this.number,
    this.current = false,
    this.track = const Color(0x38FFFFFF),
    this.fill = const Color(0xFFFFD146),
    this.textColor = Colors.white,
  });

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: SizedBox(
        width: 44,
        height: 44,
        child: CustomPaint(
          painter: _RingPainter(fraction.clamp(0.0, 1.0), track, fill),
          child: Center(
            child: Text(
              '$number',
              style: TextStyle(
                fontSize: 16,
                fontWeight: current ? FontWeight.w700 : FontWeight.w500,
                color: current ? fill : textColor,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  final double fraction;
  final Color track;
  final Color fill;
  _RingPainter(this.fraction, this.track, this.fill);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final r = rect.deflate(3);
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3
      ..color = track;
    canvas.drawArc(r, 0, math.pi * 2, false, base);
    if (fraction > 0) {
      canvas.drawArc(
          r,
          -math.pi / 2,
          math.pi * 2 * fraction,
          false,
          base
            ..color = fill
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(_RingPainter o) =>
      o.fraction != fraction || o.track != track || o.fill != fill;
}
