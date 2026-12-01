import 'dart:typed_data';

import 'package:flutter/widgets.dart';

import 'gemworld_mark_data.dart';

/// The GemWorld logo mark: eight faceted petals around a cut core.
///
/// Geometry comes from tool/brand/generate_brand_assets.py, which also
/// renders every launcher, splash and store icon, so the in-app mark always
/// matches them.
abstract final class GemWorldMarkPath {
  /// Brand ink and paper colours of the master logo.
  static const ink = Color(0xFF111111);
  static const paper = Color(0xFFF7F5F0);

  static final Path _unit = _build();

  static Path _build() {
    final path = Path();
    for (final poly in gemWorldMarkPolygons) {
      path.moveTo(poly[0], poly[1]);
      for (var i = 2; i < poly.length; i += 2) {
        path.lineTo(poly[i], poly[i + 1]);
      }
      path.close();
    }
    return path;
  }

  /// The mark centred in [rect], petal tips touching its shorter side.
  static Path fit(Rect rect) {
    final half = rect.shortestSide / 2;
    final c = rect.center;
    final m = Float64List(16)
      ..[0] = half
      ..[5] = half
      ..[10] = 1
      ..[12] = c.dx
      ..[13] = c.dy
      ..[15] = 1;
    return _unit.transform(m)..fillType = PathFillType.evenOdd;
  }
}

/// Paints the GemWorld mark in a [size] square.
///
/// [color] defaults to the ambient [IconTheme] colour, then brand ink.
class GemWorldMark extends StatelessWidget {
  const GemWorldMark({
    super.key,
    this.size = 24,
    this.color,
    this.semanticLabel,
  });

  final double size;
  final Color? color;

  /// Announced by screen readers; null hides the mark from them.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final paint = CustomPaint(
      size: Size.square(size),
      painter: _MarkPainter(
        color ?? IconTheme.of(context).color ?? GemWorldMarkPath.ink,
      ),
    );
    final label = semanticLabel;
    if (label == null) return ExcludeSemantics(child: paint);
    return Semantics(label: label, image: true, child: paint);
  }
}

class _MarkPainter extends CustomPainter {
  const _MarkPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawPath(
      GemWorldMarkPath.fit(Offset.zero & size),
      Paint()
        ..color = color
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_MarkPainter old) => old.color != color;
}
