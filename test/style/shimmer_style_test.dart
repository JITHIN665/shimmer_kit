import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

const red = Color(0xFFFF0000), blue = Color(0xFF0000FF);
const g = LinearGradient(colors: [red, blue]);

void main() {
  test('nearest value wins, unset values fall through', () {
    const near = ShimmerStyle(baseColor: red);
    const far = ShimmerStyle(baseColor: blue, highlightColor: blue, duration: Duration(seconds: 2));
    expect(near.merge(far), const ShimmerStyle(baseColor: red, highlightColor: blue, duration: Duration(seconds: 2)));
  });
  test('colors over a gradient drop the gradient', () {
    final m = const ShimmerStyle(baseColor: red).merge(const ShimmerStyle(gradient: g));
    expect(m, const ShimmerStyle(baseColor: red));
  });
  test('a gradient over colors drops the colors', () {
    final m = const ShimmerStyle(gradient: g).merge(const ShimmerStyle(baseColor: red, highlightWidth: .3));
    expect(m, const ShimmerStyle(gradient: g));
  });
  test('a child can restore endless looping under a finite theme', () {
    final m = const ShimmerStyle(loops: ShimmerStyle.forever).merge(const ShimmerStyle(loops: 2));
    expect(m.loops, ShimmerStyle.forever);
  });
  test('equality and invalid values', () {
    expect(const ShimmerStyle(angle: .2).hashCode, const ShimmerStyle(angle: .2).hashCode);
    expect(() => ShimmerStyle(gradient: g, baseColor: red), throwsAssertionError);
    expect(() => ShimmerStyle(highlightWidth: 0), throwsAssertionError);
    expect(() => ShimmerStyle(angle: 2), throwsAssertionError);
    expect(() => ShimmerStyle(loops: -1), throwsAssertionError);
  });
}
