import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

import '../rendering/render_shimmer.dart';
import '../style/resolved_shimmer_style.dart';
import '../style/shimmer_style.dart';

/// Sets the look, and optionally the timing, of every shimmer below it.
///
/// Optional: shimmers work without one. Nested themes merge, nearest first.
///
/// ```dart
/// ShimmerTheme(
///   style: const ShimmerStyle(duration: Duration(seconds: 2)),
///   darkStyle: const ShimmerStyle(baseColor: Color(0xFF2A2A2E)),
///   child: const MyApp(),
/// )
/// ```
class ShimmerTheme extends StatelessWidget {
  /// Creates a theme.
  const ShimmerTheme({
    super.key,
    this.style = const ShimmerStyle(),
    this.darkStyle,
    this.brightness,
    this.paused,
    this.animation,
    this.wave,
    required this.child,
  });

  /// Style for light surroundings, and the fallback for [darkStyle].
  final ShimmerStyle style;

  /// Fields that differ in dark surroundings. Merged over [style].
  final ShimmerStyle? darkStyle;

  /// Overrides brightness detection.
  ///
  /// By default brightness is inferred from the ambient text color, then from
  /// the platform, because this package does not read any design system.
  final Brightness? brightness;

  /// Freezes every shimmer below. See `Shimmer.paused`.
  final bool? paused;

  /// Drives every shimmer below. See `Shimmer.animation`.
  final Animation<double>? animation;

  /// Whether one highlight travels across everything below as a whole.
  ///
  /// Each shimmer then shows its part of a single sweep over the area of this
  /// theme, so the light passes from one widget to the next. Normally every
  /// shimmer sweeps across itself.
  ///
  /// The sweep covers more distance in the same time, so a longer
  /// [ShimmerStyle.duration] often looks better. Shimmers must have equal
  /// timing to line up. False turns off the wave of an outer theme.
  final bool? wave;

  /// The subtree the theme applies to.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final outer = ShimmerThemeScope.maybeOf(context);
    return ShimmerThemeScope(
      light: style.merge(outer?.light),
      dark: (darkStyle?.merge(style) ?? style).merge(outer?.dark),
      brightness: brightness ?? outer?.brightness,
      paused: paused ?? outer?.paused,
      animation: animation ?? outer?.animation,
      wave: switch (wave) {
        true => WaveAnchor(context),
        false => null,
        null => outer?.wave,
      },
      child: child,
    );
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(DiagnosticsProperty<ShimmerStyle>('style', style))
      ..add(DiagnosticsProperty<ShimmerStyle>('darkStyle', darkStyle, defaultValue: null))
      ..add(EnumProperty<Brightness>('brightness', brightness, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('paused', paused, defaultValue: null))
      ..add(DiagnosticsProperty<bool>('wave', wave, defaultValue: null))
      ..add(DiagnosticsProperty<Animation<double>>('animation', animation, defaultValue: null));
  }
}

/// The merged result of all enclosing [ShimmerTheme]s. Internal.
class ShimmerThemeScope extends InheritedWidget {
  /// Creates a scope.
  const ShimmerThemeScope({
    super.key,
    required this.light,
    required this.dark,
    required this.brightness,
    required this.paused,
    required this.animation,
    required this.wave,
    required super.child,
  });

  /// Merged style for light surroundings.
  final ShimmerStyle light;

  /// Merged style for dark surroundings.
  final ShimmerStyle dark;

  /// Nearest explicit brightness.
  final Brightness? brightness;

  /// Nearest explicit pause.
  final bool? paused;

  /// Nearest explicit animation.
  final Animation<double>? animation;

  /// Area of the nearest shared sweep.
  final WaveAnchor? wave;

  /// The nearest scope, if any.
  static ShimmerThemeScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ShimmerThemeScope>();

  /// Combines [style], the themes around [context] and the defaults.
  static ResolvedShimmerStyle resolve(BuildContext context, ShimmerStyle? style) {
    final theme = maybeOf(context);
    final brightness = theme?.brightness ?? inferBrightness(context);
    final themed = brightness == Brightness.dark ? theme?.dark : theme?.light;
    return ResolvedShimmerStyle((style ?? const ShimmerStyle()).merge(themed), brightness);
  }

  @override
  bool updateShouldNotify(ShimmerThemeScope oldWidget) =>
      light != oldWidget.light ||
      dark != oldWidget.dark ||
      brightness != oldWidget.brightness ||
      paused != oldWidget.paused ||
      animation != oldWidget.animation ||
      wave != oldWidget.wave;
}
