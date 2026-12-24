import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/style/resolved_shimmer_style.dart';
import 'package:shimmer_kit/src/style/sweep_geometry.dart';

const area = Rect.fromLTWH(10, 20, 100, 50);

(Offset, Offset) band(ShimmerStyle style, double progress, [TextDirection direction = TextDirection.ltr]) =>
    sweepBand(ResolvedShimmerStyle(style, Brightness.light), area, direction, progress);

void main() {
  test('starts just outside and ends just outside', () {
    const style = ShimmerStyle(highlightWidth: 0.5);
    expect(band(style, 0).$2.dx, moreOrLessEquals(area.left));
    expect(band(style, 1).$1.dx, moreOrLessEquals(area.right));
    expect(band(style, 0.5).$1.dx, moreOrLessEquals(35));
    expect(band(style, 0.5).$2.dx, moreOrLessEquals(85));
  });
  test('follows the reading direction', () {
    double travel(ShimmerDirection d, TextDirection t) =>
        band(ShimmerStyle(direction: d), 1, t).$1.dx - band(ShimmerStyle(direction: d), 0, t).$1.dx;
    expect(travel(ShimmerDirection.startToEnd, TextDirection.ltr), greaterThan(0));
    expect(travel(ShimmerDirection.startToEnd, TextDirection.rtl), lessThan(0));
    expect(travel(ShimmerDirection.endToStart, TextDirection.ltr), lessThan(0));
    expect(travel(ShimmerDirection.endToStart, TextDirection.rtl), greaterThan(0));
  });
  test('vertical sweeps move only vertically', () {
    for (final (direction, down) in [(ShimmerDirection.topToBottom, true), (ShimmerDirection.bottomToTop, false)]) {
      final (from, to) = band(ShimmerStyle(direction: direction), 0.3);
      expect(from.dx, moreOrLessEquals(to.dx));
      expect(to.dy > from.dy, down);
      expect(band(ShimmerStyle(direction: direction), 0.6).$1.dy > from.dy, down);
    }
  });
  test('a tilt is mirrored in RTL', () {
    final (a, b) = band(const ShimmerStyle(angle: 0.4), 0.5);
    final (c, d) = band(const ShimmerStyle(angle: 0.4), 0.5, TextDirection.rtl);
    expect((b - a).direction, moreOrLessEquals(0.4));
    expect((b - a).dy, moreOrLessEquals((d - c).dy));
    expect((b - a).dx, moreOrLessEquals(-(d - c).dx));
  });
  test('a tilted sweep still clears every corner', () {
    for (final angle in [0.3, 0.8, 1.4]) {
      final (a, b) = band(ShimmerStyle(angle: angle), 0);
      final axis = Offset.fromDirection(angle);
      double along(Offset p) => p.dx * axis.dx + p.dy * axis.dy;
      final nearest = [area.topLeft, area.topRight, area.bottomLeft, area.bottomRight].map(along).reduce(math.min);
      expect(along(b), lessThanOrEqualTo(nearest + 0.001));
      expect(along(a), lessThan(along(b)));
    }
  });
  test('gradient begin and end are rejected', () {
    const gradient = LinearGradient(begin: Alignment.topCenter, colors: [Color(0xFF000000), Color(0xFFFFFFFF)]);
    expect(() => ResolvedShimmerStyle(const ShimmerStyle(gradient: gradient), Brightness.light), throwsAssertionError);
  });
}
