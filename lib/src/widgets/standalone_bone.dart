import 'package:flutter/widgets.dart';

import '../style/shimmer_style.dart';
import 'shimmer.dart';
import 'shimmer_scope.dart';
import 'shimmer_theme.dart';

/// Gives a hand-placed bone an animation if nothing around it provides one.
///
/// No file here may have a name ending in `host.dart`. Flutter's browser test
/// runner serves its own file for those, and tests then hang.
class StandaloneBone extends StatelessWidget {
  /// Creates a host.
  const StandaloneBone({super.key, required this.style, required this.builder});

  /// The bone's own style.
  final ShimmerStyle? style;

  /// Builds the bone from the style to hand to a skeleton, and the color and
  /// radius to use without one.
  final Widget Function(ShimmerStyle? style, Color color, Radius boneRadius) builder;

  @override
  Widget build(BuildContext context) {
    final resolved = ShimmerThemeScope.resolve(context, style);
    final bone = builder(style, resolved.colors.first, resolved.boneRadius);
    return ShimmerScope.exists(context) ? bone : Shimmer(style: style, child: bone);
  }
}
