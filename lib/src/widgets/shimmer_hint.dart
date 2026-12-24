import 'package:flutter/widgets.dart';

import '../rendering/render_kept.dart';
import 'shimmer_scope.dart';

/// What a [ShimmerHint] asks the scanner to do. Internal.
enum HintKind {
  /// Show the real widget.
  keep,

  /// Draw nothing.
  hide,

  /// Draw one shape for the subtree.
  merge,

  /// Swap in a placeholder.
  replace,
}

/// Adjusts how an enclosing `Shimmer` treats part of its child.
///
/// Has no effect when nothing is loading, or without a `Shimmer`.
class ShimmerHint extends StatelessWidget {
  const ShimmerHint._(this._kind, {super.key, this.child, this.placeholder, this.builder, this.borderRadius});

  /// Shows the real widget while loading. It can still be tapped
  /// and focused.
  const ShimmerHint.keep({Key? key, required Widget child}) : this._(HintKind.keep, key: key, child: child);

  /// Keeps the space but draws nothing while loading.
  const ShimmerHint.hide({Key? key, required Widget child}) : this._(HintKind.hide, key: key, child: child);

  /// Draws the whole subtree as one shape while loading.
  const ShimmerHint.merge({Key? key, BorderRadiusGeometry? borderRadius, required Widget child})
    : this._(HintKind.merge, key: key, child: child, borderRadius: borderRadius);

  /// Shows [placeholder] while loading and calls [builder] only afterwards.
  ///
  /// For widgets that cannot be built without their data. State below
  /// [builder] starts fresh when loading ends.
  const ShimmerHint.replace({Key? key, required Widget placeholder, required WidgetBuilder builder})
    : this._(HintKind.replace, key: key, placeholder: placeholder, builder: builder);

  final HintKind _kind;

  /// The real content, for every variant except [ShimmerHint.replace].
  final Widget? child;

  /// Stands in for the content while loading.
  final Widget? placeholder;

  /// Builds the real content once loading ends.
  final WidgetBuilder? builder;

  /// Corner radius of a merged shape.
  final BorderRadiusGeometry? borderRadius;

  @override
  Widget build(BuildContext context) {
    return switch (_kind) {
      // Outside the skeleton's scope, since what is inside behaves normally.
      HintKind.keep => ShimmerScope(
        loading: null,
        child: Focus(
          parentNode: ShimmerScope.outerFocusOf(context),
          canRequestFocus: false,
          skipTraversal: true,
          includeSemantics: false,
          child: RawKept(child: _ownSemantics(ShimmerScope.isLoading(context), child!)),
        ),
      ),
      HintKind.hide || HintKind.merge => child!,
      HintKind.replace => ShimmerScope.isLoading(context) ? placeholder! : Builder(builder: builder!),
    };
  }

  /// Lets screen readers follow changes in [child] although everything around
  /// it is skipped.
  ///
  /// Flutter passes a change up to the nearest container, or for some widgets,
  /// such as text fields, to the second nearest.
  static Widget _ownSemantics(bool loading, Widget child) => Semantics(
    container: loading,
    child: Semantics(container: loading, child: child),
  );
}

/// Internal access to a hint's kind, kept off the public class.
HintKind hintKindOf(ShimmerHint hint) => hint._kind;
