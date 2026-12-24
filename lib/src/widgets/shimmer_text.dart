import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../rendering/render_bone.dart';
import '../style/shimmer_style.dart';
import 'standalone_bone.dart';

/// Placeholder lines that take the same height as real text.
///
/// ```dart
/// const ShimmerText(lines: 3, textStyle: TextStyle(fontSize: 16))
/// ```
class ShimmerText extends StatelessWidget {
  /// Creates [lines] placeholder lines.
  const ShimmerText({super.key, this.lines = 1, this.width, this.lastLineFraction = 0.6, this.textStyle, this.style})
    : assert(lines > 0, 'lines must be at least 1.'),
      assert(lastLineFraction > 0 && lastLineFraction <= 1, 'lastLineFraction must be in (0, 1].');

  /// Number of lines.
  final int lines;

  /// Width of a full line. Fills the available width if unset.
  final double? width;

  /// Length of the last line relative to the others. Unused for one line.
  final double lastLineFraction;

  /// Style of the text being stood in for. Sets the line height, together with
  /// the user's text size. Merged over the ambient [DefaultTextStyle].
  final TextStyle? textStyle;

  /// Style overrides. Inside a `Shimmer` only colors and radius apply.
  final ShimmerStyle? style;

  /// Measures blank text the way [Text] would lay it out.
  double _measureHeight(BuildContext context) {
    final defaults = DefaultTextStyle.of(context);
    var effective = textStyle;
    if (effective == null || effective.inherit) effective = defaults.style.merge(effective);
    if (MediaQuery.boldTextOf(context)) effective = effective.merge(const TextStyle(fontWeight: FontWeight.bold));
    final painter = TextPainter(
      text: TextSpan(text: List.filled(lines, ' ').join('\n'), style: effective),
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      textScaler: MediaQuery.textScalerOf(context),
      textHeightBehavior: defaults.textHeightBehavior ?? DefaultTextHeightBehavior.maybeOf(context),
      locale: Localizations.maybeLocaleOf(context),
    )..layout();
    final height = painter.height;
    painter.dispose();
    return height;
  }

  @override
  Widget build(BuildContext context) {
    final height = _measureHeight(context);
    return StandaloneBone(
      style: style,
      builder: (style, color, radius) => RawBone(
        width: width,
        height: height,
        lines: lines,
        lastLineFraction: lastLineFraction,
        style: style,
        color: color,
        boneRadius: radius,
      ),
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(IntProperty('lines', lines))
      ..add(DoubleProperty('width', width, defaultValue: null));
  }
}
