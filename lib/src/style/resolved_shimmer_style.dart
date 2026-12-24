import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../animation/shimmer_clock.dart';
import 'shimmer_direction.dart';
import 'shimmer_style.dart';

const _light = ShimmerStyle(baseColor: Color(0xFFE2E2E8), highlightColor: Color(0xFFF6F6FA));
const _dark = ShimmerStyle(baseColor: Color(0xFF2C2C32), highlightColor: Color(0xFF404048));

/// A [ShimmerStyle] with every value decided. Internal.
@immutable
class ResolvedShimmerStyle {
  /// Fills the gaps in [style] with the defaults for [brightness].
  factory ResolvedShimmerStyle(ShimmerStyle? style, Brightness brightness) {
    final s = (style ?? const ShimmerStyle()).merge(brightness == Brightness.dark ? _dark : _light);
    final gradient = s.gradient;
    assert(
      gradient == null || (gradient.begin == Alignment.centerLeft && gradient.end == Alignment.centerRight),
      'ShimmerStyle.gradient uses only colors and stops. Set direction and angle on the ShimmerStyle instead of '
      'begin and end on the gradient.',
    );
    return ResolvedShimmerStyle._(
      colors: gradient?.colors ?? [s.baseColor!, s.highlightColor!, s.baseColor!],
      stops: gradient?.stops,
      bandWidth: gradient != null ? 1 : s.highlightWidth ?? 0.6,
      direction: s.direction ?? ShimmerDirection.startToEnd,
      angle: s.angle ?? 0,
      timing: ShimmerTiming(
        duration: s.duration ?? const Duration(milliseconds: 1500),
        pause: s.pause ?? Duration.zero,
        curve: s.curve ?? Curves.linear,
        loops: s.loops ?? ShimmerStyle.forever,
        reverse: s.reverse ?? false,
      ),
      boneRadius: s.boneRadius ?? const Radius.circular(4),
    );
  }

  const ResolvedShimmerStyle._({
    required this.colors,
    required this.stops,
    required this.bandWidth,
    required this.direction,
    required this.angle,
    required this.timing,
    required this.boneRadius,
  });

  /// This style with the colors of [style], where it sets any.
  ResolvedShimmerStyle recolored(ShimmerStyle style) {
    final gradient = style.gradient;
    final sameColors = gradient == null && style.baseColor == null && style.highlightColor == null;
    if (sameColors && style.highlightWidth == null) return this;
    final base = style.baseColor ?? colors.first;
    return ResolvedShimmerStyle._(
      colors:
          gradient?.colors ?? (sameColors ? colors : [base, style.highlightColor ?? colors[colors.length ~/ 2], base]),
      stops: gradient != null ? gradient.stops : (sameColors ? stops : null),
      bandWidth: gradient != null ? 1 : style.highlightWidth ?? bandWidth,
      direction: direction,
      angle: angle,
      timing: timing,
      boneRadius: boneRadius,
    );
  }

  /// Colors across the moving band. The first also fills a still skeleton.
  final List<Color> colors;

  /// Positions of [colors] in the band, or null for an even spread.
  final List<double>? stops;

  /// Width of the band relative to the swept area.
  final double bandWidth;

  /// Direction of travel.
  final ShimmerDirection direction;

  /// Tilt in radians.
  final double angle;

  /// When and how the sweep moves.
  final ShimmerTiming timing;

  /// Corner radius of generated bones.
  final Radius boneRadius;

  List<Object?> get _scalars => [bandWidth, direction, angle, timing, boneRadius];

  @override
  bool operator ==(Object other) =>
      other is ResolvedShimmerStyle &&
      listEquals(other.colors, colors) &&
      listEquals(other.stops, stops) &&
      listEquals(other._scalars, _scalars);

  @override
  int get hashCode => Object.hash(Object.hashAll(colors), Object.hashAll(stops ?? const []), Object.hashAll(_scalars));
}

/// Guesses the brightness of the surroundings without reading a design system.
///
/// Light text means a dark background, in Material and Cupertino alike.
Brightness inferBrightness(BuildContext context) {
  final color = DefaultTextStyle.of(context).style.color;
  if (color != null) return color.computeLuminance() > 0.5 ? Brightness.dark : Brightness.light;
  return MediaQuery.maybePlatformBrightnessOf(context) ?? Brightness.light;
}
