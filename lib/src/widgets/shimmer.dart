import 'package:flutter/widgets.dart';

import '../rendering/render_shimmer.dart';
import '../style/shimmer_style.dart';
import 'shimmer_core.dart';
import 'shimmer_theme.dart';

/// Shows [child] as an animated skeleton while [enabled] is true.
///
/// The child is laid out as usual, so nothing moves when loading ends, and its
/// state is kept. It must be able to build while loading, so give it
/// placeholder data.
///
/// It stops animating while it is hidden or scrolled out of view.
///
/// Endless shimmers with equal timing move together. To make one highlight
/// travel across several of them, see [ShimmerTheme.wave].
///
/// ```dart
/// Shimmer(
///   enabled: user == null,
///   child: UserCard(user: user ?? const User.placeholder()),
/// )
/// ```
class Shimmer extends StatelessWidget {
  /// Replaces the child's content with placeholder shapes while [enabled].
  const Shimmer({
    super.key,
    this.enabled = true,
    this.style,
    this.paused,
    this.animation,
    this.ignorePointer = true,
    this.semanticsLabel,
    required this.child,
  }) : _mode = ShimmerMode.skeleton;

  /// Recolors the child's own pixels instead of replacing them.
  ///
  /// Suits text and icons on a transparent background. An opaque background
  /// is recolored too and hides what is on it. The child stays interactive and
  /// readable by screen readers. Costs one offscreen layer each, so avoid using
  /// many at once.
  const Shimmer.mask({super.key, this.enabled = true, this.style, this.paused, this.animation, required this.child})
    : _mode = ShimmerMode.mask,
      ignorePointer = false,
      semanticsLabel = null;

  /// Whether to shimmer. When false the child is shown as is.
  final bool enabled;

  /// Overrides fields of the ambient [ShimmerTheme].
  final ShimmerStyle? style;

  /// Freezes the animation at its current position.
  ///
  /// On resuming, it rejoins any other shimmers it moves together with.
  final bool? paused;

  /// Drives the sweep from 0 to 1 yourself, for example with an
  /// [AnimationController]. The style's timing fields are then unused.
  ///
  /// Pass an [AlwaysStoppedAnimation] for repeatable golden tests. Under
  /// reduced motion the skeleton stays still regardless.
  final Animation<double>? animation;

  /// Whether to block taps, scrolling and keyboard focus while [enabled].
  ///
  /// `ShimmerHint.keep` exempts part of the child. To scroll a list while it
  /// loads, use `SliverShimmer`.
  final bool ignorePointer;

  /// Read by screen readers in place of the child while [enabled].
  ///
  /// The package has no translations, so nothing is announced by default.
  final String? semanticsLabel;

  /// The real content.
  final Widget child;

  final ShimmerMode _mode;

  @override
  Widget build(BuildContext context) => ShimmerCore(
    mode: _mode,
    isSliver: false,
    enabled: enabled,
    style: style,
    paused: paused,
    animation: animation,
    ignorePointer: ignorePointer,
    semanticsLabel: semanticsLabel,
    child: child,
  );
}
