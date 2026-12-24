import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../animation/shimmer_clock.dart';
import '../rendering/render_shimmer.dart';
import '../rendering/render_sliver_shimmer.dart';
import '../style/resolved_shimmer_style.dart';
import '../style/shimmer_style.dart';
import 'shimmer_scope.dart';
import 'shimmer_theme.dart';

/// What `Shimmer` and `SliverShimmer` have in common.
class ShimmerCore extends StatefulWidget {
  /// Creates the shared part of a shimmer.
  const ShimmerCore({
    super.key,
    required this.mode,
    required this.isSliver,
    required this.enabled,
    required this.style,
    required this.paused,
    required this.animation,
    required this.ignorePointer,
    required this.semanticsLabel,
    required this.child,
  });

  /// What to draw while [enabled].
  final ShimmerMode mode;

  /// Whether [child] is a sliver.
  final bool isSliver;

  /// Whether to shimmer.
  final bool enabled;

  /// The widget's own style.
  final ShimmerStyle? style;

  /// Whether to freeze.
  final bool? paused;

  /// Replaces the clock.
  final Animation<double>? animation;

  /// Whether to block input.
  final bool ignorePointer;

  /// Read by screen readers instead of the child.
  final String? semanticsLabel;

  /// The real content.
  final Widget child;

  @override
  State<ShimmerCore> createState() => _ShimmerCoreState();
}

class _ShimmerCoreState extends State<ShimmerCore> with WidgetsBindingObserver {
  final _renderKey = GlobalKey();

  ShimmerClock? _clock;
  ValueListenable<double>? _progress;
  late ResolvedShimmerStyle _style;
  late bool _covered;
  bool _isFirstUpdate = true;
  bool _frozen = false;
  bool _blocksFocus = false;

  bool get _active => widget.enabled && !_covered;
  bool get _wantsFocusBlocked => _active && widget.mode == ShimmerMode.skeleton && widget.ignorePointer;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  // MediaQuery does not report the iOS setting, nor changes to it.
  @override
  void didChangeAccessibilityFeatures() => setState(_update);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isFirst = _isFirstUpdate;
    _isFirstUpdate = false;
    _update();
    if (isFirst) _blocksFocus = _wantsFocusBlocked;
    _updateFocusBlock();
  }

  @override
  void didUpdateWidget(ShimmerCore oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
    _updateFocusBlock();
  }

  /// Blocks focus one frame late. Kept content then has time to move out of
  /// the blocked area, and a focused text field in it stays focused.
  void _updateFocusBlock() {
    if (!_wantsFocusBlocked) {
      _blocksFocus = false;
    } else if (!_blocksFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _wantsFocusBlocked && !_blocksFocus) setState(() => _blocksFocus = true);
      });
    }
  }

  void _update() {
    final theme = ShimmerThemeScope.maybeOf(context);
    // An outer skeleton draws this subtree itself.
    _covered = ShimmerScope.isLoading(context);
    _style = ShimmerThemeScope.resolve(context, widget.style);

    final timing = _style.timing;
    final animation = widget.animation ?? theme?.animation;
    final still =
        (MediaQuery.maybeDisableAnimationsOf(context) ?? false) ||
        WidgetsBinding.instance.platformDispatcher.accessibilityFeatures.reduceMotion;
    final moves = _active && !still && (animation != null || timing.duration > Duration.zero);

    if (!moves || animation != null) {
      _clock?.release();
      _clock = null;
    } else if (_clock?.timing != timing) {
      _clock?.release();
      _clock = ShimmerClock.obtain(timing);
      _frozen = false;
    }

    final ValueListenable<double>? source = moves ? animation ?? _clock : null;
    // A hidden route needs no frames. Its position does not matter either.
    // Its replacement, TickerMode.valuesOf, is missing from Flutter 3.38.
    // ignore: deprecated_member_use
    final freeze = (widget.paused ?? theme?.paused ?? false) || !TickerMode.of(context);
    if (source == null || !freeze) {
      _progress = source;
      _frozen = false;
    } else if (!_frozen) {
      _progress = AlwaysStoppedAnimation(source.value);
      _frozen = true;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _clock?.release();
    super.dispose();
  }

  bool _onScroll(Notification notification) {
    if (notification is ScrollUpdateNotification || notification is ScrollMetricsNotification) {
      final renderObject = _renderKey.currentContext?.findRenderObject();
      if (renderObject is RenderShimmerMixin) renderObject.invalidateSkeleton();
    }
    return false;
  }

  @override
  Widget build(BuildContext context) {
    final skeleton = _active && widget.mode == ShimmerMode.skeleton;
    final config = ShimmerConfig(
      mode: _active ? widget.mode : ShimmerMode.off,
      style: _style,
      progress: _progress,
      textDirection: Directionality.maybeOf(context) ?? TextDirection.ltr,
      ignorePointer: widget.ignorePointer,
      semanticsLabel: widget.semanticsLabel,
      wave: ShimmerThemeScope.maybeOf(context)?.wave,
    );
    // The same widgets in every state, so the child keeps its own.
    final content = NotificationListener<Notification>(
      onNotification: _onScroll,
      child: ExcludeFocus(excluding: _blocksFocus, child: widget.child),
    );
    return ShimmerScope(
      loading: _covered || skeleton,
      outerFocus: _covered
          ? ShimmerScope.outerFocusOf(context)
          : _wantsFocusBlocked
          ? Focus.maybeOf(context, scopeOk: true, createDependency: false)
          : null,
      child: widget.isSliver
          ? RawSliverShimmer(key: _renderKey, config: config, child: content)
          : RawShimmer(key: _renderKey, config: config, child: content),
    );
  }
}
