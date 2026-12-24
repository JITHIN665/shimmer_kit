import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/style/resolved_shimmer_style.dart';

const red = Color(0xFFFF0000), green = Color(0xFF00FF00), blue = Color(0xFF0000FF);
const gradient = LinearGradient(colors: [red, green, blue], stops: [0, 0.2, 1]);

/// Checks colors, stops and width of the band.
void expectBand(ResolvedShimmerStyle style, List<Color> colors, List<double>? stops, [double? width]) {
  expect(style.colors, colors);
  expect(style.stops, stops);
  if (width != null) expect(style.bandWidth, width);
}

ResolvedShimmerStyle resolve([ShimmerStyle? style, Brightness brightness = Brightness.light]) =>
    ResolvedShimmerStyle(style, brightness);

void main() {
  test('defaults differ by brightness only in color', () {
    final light = resolve(), dark = resolve(null, Brightness.dark);
    expect(light.colors, hasLength(3));
    expect(light.colors, isNot(dark.colors));
    expect(light.colors.first.computeLuminance(), greaterThan(dark.colors.first.computeLuminance()));
    expect((light.bandWidth, light.timing, light.boneRadius), (dark.bandWidth, dark.timing, dark.boneRadius));
  });
  test('a gradient keeps its colors and stops, and fills the band', () {
    final style = resolve(const ShimmerStyle(gradient: gradient));
    expectBand(style, [red, green, blue], [0, 0.2, 1], 1);
  });
  test('equal settings are equal, any difference is not', () {
    const styles = [
      ShimmerStyle(),
      ShimmerStyle(baseColor: red),
      ShimmerStyle(highlightColor: red),
      ShimmerStyle(highlightWidth: 0.2),
      ShimmerStyle(gradient: gradient),
      ShimmerStyle(gradient: LinearGradient(colors: [red, green, blue])),
      ShimmerStyle(direction: ShimmerDirection.bottomToTop),
      ShimmerStyle(angle: 0.2),
      ShimmerStyle(duration: Duration(seconds: 9)),
      ShimmerStyle(pause: Duration(seconds: 9)),
      ShimmerStyle(curve: Curves.ease),
      ShimmerStyle(loops: 3),
      ShimmerStyle(reverse: true),
      ShimmerStyle(boneRadius: Radius.circular(9)),
    ];
    for (final a in styles) {
      expect(resolve(a).hashCode, resolve(a).hashCode);
      for (final b in styles) {
        expect(resolve(a) == resolve(b), identical(a, b), reason: '$a and $b');
        expect(a == b, identical(a, b), reason: '$a and $b');
      }
    }
  });

  group('recoloring one bone', () {
    test('changes nothing without colors', () {
      final style = resolve();
      expect(style.recolored(const ShimmerStyle(boneRadius: Radius.circular(9))), same(style));
    });
    test('fills in the color that is missing', () {
      final style = resolve(const ShimmerStyle(baseColor: red, highlightColor: green));
      expect(style.recolored(const ShimmerStyle(baseColor: blue)).colors, [blue, green, blue]);
      expect(style.recolored(const ShimmerStyle(highlightColor: blue)).colors, [red, blue, red]);
    });
    test('can take or replace a gradient', () {
      final plain = resolve().recolored(const ShimmerStyle(gradient: gradient));
      expectBand(plain, [red, green, blue], [0, 0.2, 1], 1);
      final replaced = resolve(const ShimmerStyle(gradient: gradient)).recolored(const ShimmerStyle(baseColor: blue));
      expectBand(replaced, [blue, green, blue], null);
    });
    test('can change the width alone', () {
      final style = resolve(const ShimmerStyle(gradient: gradient)).recolored(const ShimmerStyle(highlightWidth: 0.3));
      expectBand(style, [red, green, blue], [0, 0.2, 1], 0.3);
    });
    test('never changes the movement', () {
      final style = resolve(const ShimmerStyle(angle: 0.3, duration: Duration(seconds: 3)));
      final own = style.recolored(const ShimmerStyle(baseColor: red, angle: 1, duration: Duration(seconds: 1)));
      expect((own.angle, own.timing, own.direction), (style.angle, style.timing, style.direction));
    });
  });
}
