import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'render_shimmer.dart';

/// Holds content that an enclosing skeleton shows for real.
///
/// A layer of its own lets it repaint while the rest of the child cannot.
class RawKept extends SingleChildRenderObjectWidget {
  /// Creates a holder.
  const RawKept({super.key, super.child});

  @override
  RenderKept createRenderObject(BuildContext context) => RenderKept();
}

/// Render object of [RawKept].
class RenderKept extends RenderRepaintBoundary {
  static bool _isSparing = false;

  /// Clears what screen readers know about [root] and everything below it,
  /// apart from kept content.
  ///
  /// A skeleton presents kept content directly and skips what is around it.
  /// Flutter still has data for those skipped objects, and would use it to
  /// claim the content back when one of them changes.
  static void clearSemanticsAround(RenderObject root) {
    _isSparing = true;
    try {
      root.clearSemantics();
    } finally {
      _isSparing = false;
    }
  }

  /// The skeleton showing this, if any.
  RenderShimmerMixin? shownBy;

  // The way up leads through objects that the skeleton skips, so a change here
  // would not reach it.
  @override
  void markNeedsSemanticsUpdate() {
    super.markNeedsSemanticsUpdate();
    shownBy?.markNeedsSemanticsUpdate();
  }

  // What is around this may move too.
  @override
  void performLayout() {
    super.performLayout();
    shownBy?.invalidateSkeleton();
  }

  @override
  void clearSemantics() {
    if (!_isSparing) super.clearSemantics();
  }
}
