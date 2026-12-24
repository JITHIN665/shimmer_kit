import 'dart:typed_data';

import 'package:flutter/rendering.dart';

/// Finds the outline that [painter] draws around a box of [size], if any.
///
/// Material draws the border of an outlined button with a private painter. Its
/// shape is only visible in what it paints, so this lets it paint onto a
/// canvas that takes notes instead.
Path? probeBorder(CustomPainter painter, Size size) {
  if (size.isEmpty) return null;
  final canvas = _ProbeCanvas(Offset.zero & size);
  painter.paint(canvas, size);
  return canvas.outline;
}

class _ProbeCanvas implements Canvas {
  _ProbeCanvas(this.area);

  final Rect area;
  Path? outline;

  void _offer(Rect bounds, Paint paint, void Function(Path path) add) {
    if (outline != null || paint.color.a == 0) return;
    // Borders are drawn up to a few pixels inside or outside the edge.
    const slack = 4.0;
    final hugsEdge =
        (bounds.left - area.left).abs() <= slack &&
        (bounds.top - area.top).abs() <= slack &&
        (bounds.right - area.right).abs() <= slack &&
        (bounds.bottom - area.bottom).abs() <= slack;
    if (hugsEdge) add(outline = Path());
  }

  @override
  void drawRRect(RRect rrect, Paint paint) => _offer(rrect.outerRect, paint, (path) => path.addRRect(rrect));

  @override
  void drawDRRect(RRect outer, RRect inner, Paint paint) =>
      _offer(outer.outerRect, paint, (path) => path.addRRect(outer));

  @override
  void drawRSuperellipse(RSuperellipse rsuperellipse, Paint paint) =>
      _offer(rsuperellipse.outerRect, paint, (path) => path.addRSuperellipse(rsuperellipse));

  @override
  void drawRect(Rect rect, Paint paint) => _offer(rect, paint, (path) => path.addRect(rect));

  @override
  void drawOval(Rect rect, Paint paint) => _offer(rect, paint, (path) => path.addOval(rect));

  @override
  void drawCircle(Offset c, double radius, Paint paint) => drawOval(Rect.fromCircle(center: c, radius: radius), paint);

  @override
  void drawPath(Path path, Paint paint) =>
      _offer(path.getBounds(), paint, (outline) => outline.addPath(path, Offset.zero));

  @override
  int getSaveCount() => 1;

  @override
  Rect getLocalClipBounds() => area;

  @override
  Rect getDestinationClipBounds() => area;

  @override
  Float64List getTransform() => Matrix4.identity().storage;

  // Everything else returns nothing and does not matter here.
  @override
  void noSuchMethod(Invocation invocation) {}
}
