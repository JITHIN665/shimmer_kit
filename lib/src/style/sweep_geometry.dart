import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';

import 'resolved_shimmer_style.dart';
import 'shimmer_direction.dart';

/// Where the band starts and ends when the sweep is at [progress].
///
/// The band begins just outside [area] at 0 and has just left it at 1.
(Offset, Offset) sweepBand(ResolvedShimmerStyle style, Rect area, TextDirection textDirection, double progress) {
  final rtl = textDirection == TextDirection.rtl;
  final heading = switch (style.direction) {
    ShimmerDirection.startToEnd => rtl ? math.pi : 0.0,
    ShimmerDirection.endToStart => rtl ? 0.0 : math.pi,
    ShimmerDirection.topToBottom => math.pi / 2,
    ShimmerDirection.bottomToTop => -math.pi / 2,
  };
  final axis = Offset.fromDirection(heading + (rtl ? -style.angle : style.angle));
  // Length of the area's shadow on the axis, so corners are always reached.
  final reach = area.width * axis.dx.abs() + area.height * axis.dy.abs();
  final band = reach * style.bandWidth;
  final middle = area.center + axis * ((reach + band) * (progress - 0.5));
  return (middle - axis * (band / 2), middle + axis * (band / 2));
}

/// The gradient for [progress], in the coordinates of [area].
///
/// [transform], a 4 by 4 matrix, maps those to the coordinates being painted in.
ui.Shader sweepShader(
  ResolvedShimmerStyle style,
  Rect area,
  TextDirection textDirection,
  double progress, [
  Float64List? transform,
]) {
  final (from, to) = sweepBand(style, area, textDirection, progress);
  final count = style.colors.length;
  return ui.Gradient.linear(
    from,
    to,
    style.colors,
    style.stops ?? [for (var i = 0; i < count; i++) count == 1 ? 0 : i / (count - 1)],
    TileMode.clamp,
    transform,
  );
}
