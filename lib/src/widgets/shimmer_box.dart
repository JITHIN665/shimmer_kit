import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../rendering/render_bone.dart';
import '../style/shimmer_style.dart';
import 'standalone_bone.dart';

/// A single placeholder shape, for skeletons built by hand.
///
/// Joins the enclosing `Shimmer`, or animates by itself if there is none.
/// An unset [width] or [height] fills the available space, which must be
/// bounded in that direction.
///
/// ```dart
/// const Shimmer(
///   child: Row(
///     children: [
///       ShimmerBox.circle(size: 48),
///       SizedBox(width: 12),
///       Expanded(child: ShimmerBox(height: 48)),
///     ],
///   ),
/// )
/// ```
class ShimmerBox extends StatelessWidget {
  /// A rectangle with optional rounded corners.
  const ShimmerBox({super.key, this.width, this.height, this.borderRadius, this.style}) : shape = null;

  /// A circle with a diameter of [size].
  const ShimmerBox.circle({super.key, required double size, this.style})
    : width = size,
      height = size,
      borderRadius = null,
      shape = const CircleBorder();

  /// Any [ShapeBorder], such as [StadiumBorder].
  const ShimmerBox.shape({super.key, this.width, this.height, required ShapeBorder this.shape, this.style})
    : borderRadius = null;

  /// Width in logical pixels.
  final double? width;

  /// Height in logical pixels.
  final double? height;

  /// Corner radius. Defaults to [ShimmerStyle.boneRadius].
  final BorderRadiusGeometry? borderRadius;

  /// Custom outline, set by [ShimmerBox.circle] and [ShimmerBox.shape].
  final ShapeBorder? shape;

  /// Style overrides. Inside a `Shimmer` only colors and radius apply.
  final ShimmerStyle? style;

  @override
  Widget build(BuildContext context) => StandaloneBone(
    style: style,
    builder: (style, color, radius) => RawBone(
      width: width,
      height: height,
      borderRadius: borderRadius,
      shape: shape,
      style: style,
      color: color,
      boneRadius: radius,
    ),
  );

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DoubleProperty('width', width, defaultValue: null))
      ..add(DoubleProperty('height', height, defaultValue: null))
      ..add(DiagnosticsProperty<ShapeBorder>('shape', shape, defaultValue: null));
  }
}
