import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import 'shimmer_direction.dart';

/// How a shimmer looks and moves.
///
/// Every field is optional. Unset fields are taken from the nearest
/// `ShimmerTheme`, then from the package defaults.
@immutable
class ShimmerStyle with Diagnosticable {
  /// Creates a style. Set either [gradient] or the individual colors, not both.
  const ShimmerStyle({
    this.baseColor,
    this.highlightColor,
    this.highlightWidth,
    this.gradient,
    this.direction,
    this.angle,
    this.duration,
    this.pause,
    this.curve,
    this.loops,
    this.reverse,
    this.boneRadius,
  }) : assert(
         gradient == null || (baseColor == null && highlightColor == null && highlightWidth == null),
         'Set either gradient, or baseColor, highlightColor and highlightWidth.',
       ),
       assert(
         highlightWidth == null || (highlightWidth > 0 && highlightWidth <= 1),
         'highlightWidth must be in (0, 1].',
       ),
       assert(angle == null || (angle > -1.5707 && angle < 1.5707), 'angle must be between -pi/2 and pi/2.'),
       assert(loops == null || loops >= 0, 'loops must be positive, or ShimmerStyle.forever.');

  /// Value for [loops] that repeats without end. This is the default.
  static const int forever = 0;

  /// Color of the placeholders away from the highlight.
  final Color? baseColor;

  /// Color at the center of the moving highlight.
  final Color? highlightColor;

  /// Width of the highlight as a fraction of the sweep, in (0, 1].
  final double? highlightWidth;

  /// Colors and stops of the whole sweep, for full control.
  ///
  /// Replaces [baseColor], [highlightColor] and [highlightWidth]. Movement
  /// comes from [direction] and [angle], so leave the gradient's own `begin`
  /// and `end` at their defaults. Changing them fails an assertion.
  final LinearGradient? gradient;

  /// Direction of travel. Defaults to [ShimmerDirection.startToEnd].
  final ShimmerDirection? direction;

  /// Tilt of the sweep in radians, for diagonal shimmers. Mirrored in RTL.
  final double? angle;

  /// Length of one sweep. [Duration.zero] shows a still skeleton.
  final Duration? duration;

  /// Rest between sweeps. No frames are produced while resting.
  final Duration? pause;

  /// Easing applied to each sweep.
  final Curve? curve;

  /// Number of sweeps before stopping, or [forever].
  final int? loops;

  /// Whether every second sweep travels backwards.
  final bool? reverse;

  /// Corner radius of generated placeholders that have no shape of their own.
  final Radius? boneRadius;

  /// Returns this style with unset fields filled in from [other].
  ///
  /// A [gradient] and the individual colors replace each other as a group, so
  /// colors set here are never mixed with a gradient set in [other].
  ShimmerStyle merge(ShimmerStyle? other) {
    if (other == null) return this;
    final hasColors = baseColor != null || highlightColor != null || highlightWidth != null;
    return ShimmerStyle(
      baseColor: gradient != null ? null : baseColor ?? other.baseColor,
      highlightColor: gradient != null ? null : highlightColor ?? other.highlightColor,
      highlightWidth: gradient != null ? null : highlightWidth ?? other.highlightWidth,
      gradient: gradient ?? (hasColors ? null : other.gradient),
      direction: direction ?? other.direction,
      angle: angle ?? other.angle,
      duration: duration ?? other.duration,
      pause: pause ?? other.pause,
      curve: curve ?? other.curve,
      loops: loops ?? other.loops,
      reverse: reverse ?? other.reverse,
      boneRadius: boneRadius ?? other.boneRadius,
    );
  }

  List<Object?> get _fields => [
    baseColor, highlightColor, highlightWidth, gradient, direction, angle,
    duration, pause, curve, loops, reverse, boneRadius, //
  ];

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(ColorProperty('baseColor', baseColor, defaultValue: null))
      ..add(ColorProperty('highlightColor', highlightColor, defaultValue: null))
      ..add(DoubleProperty('highlightWidth', highlightWidth, defaultValue: null))
      ..add(DiagnosticsProperty<LinearGradient>('gradient', gradient, defaultValue: null))
      ..add(EnumProperty<ShimmerDirection>('direction', direction, defaultValue: null))
      ..add(DoubleProperty('angle', angle, defaultValue: null))
      ..add(DiagnosticsProperty<Duration>('duration', duration, defaultValue: null))
      ..add(DiagnosticsProperty<Duration>('pause', pause, defaultValue: null))
      ..add(DiagnosticsProperty<Curve>('curve', curve, defaultValue: null))
      ..add(IntProperty('loops', loops, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('reverse', reverse, defaultValue: null))
      ..add(DiagnosticsProperty<Radius>('boneRadius', boneRadius, defaultValue: null));
  }

  @override
  bool operator ==(Object other) => other is ShimmerStyle && listEquals(other._fields, _fields);

  @override
  int get hashCode => Object.hashAll(_fields);
}
