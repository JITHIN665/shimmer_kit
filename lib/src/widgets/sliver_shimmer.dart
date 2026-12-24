import 'package:flutter/widgets.dart';

import '../rendering/render_shimmer.dart';
import '../style/shimmer_style.dart';
import 'shimmer.dart';
import 'shimmer_core.dart';

/// The sliver version of [Shimmer], for use in a [CustomScrollView].
///
/// Only items on screen are drawn, so long lists stay cheap. The user can
/// scroll while it loads.
///
/// ```dart
/// CustomScrollView(
///   slivers: [
///     SliverShimmer(
///       enabled: articles == null,
///       sliver: SliverList.builder(
///         itemCount: articles?.length ?? 10,
///         itemBuilder: (context, i) => ArticleTile(articles?[i] ?? const Article.placeholder()),
///       ),
///     ),
///   ],
/// )
/// ```
class SliverShimmer extends StatelessWidget {
  /// Replaces the sliver's content with placeholder shapes while [enabled].
  const SliverShimmer({
    super.key,
    this.enabled = true,
    this.style,
    this.paused,
    this.animation,
    this.ignorePointer = true,
    this.semanticsLabel,
    required this.sliver,
  });

  /// See [Shimmer.enabled].
  final bool enabled;

  /// See [Shimmer.style].
  final ShimmerStyle? style;

  /// See [Shimmer.paused].
  final bool? paused;

  /// See [Shimmer.animation].
  final Animation<double>? animation;

  /// See [Shimmer.ignorePointer]. Scrolling keeps working.
  final bool ignorePointer;

  /// See [Shimmer.semanticsLabel].
  final String? semanticsLabel;

  /// The real sliver.
  final Widget sliver;

  @override
  Widget build(BuildContext context) => ShimmerCore(
    mode: ShimmerMode.skeleton,
    isSliver: true,
    enabled: enabled,
    style: style,
    paused: paused,
    animation: animation,
    ignorePointer: ignorePointer,
    semanticsLabel: semanticsLabel,
    child: sliver,
  );
}
