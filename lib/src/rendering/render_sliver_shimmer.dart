import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'render_shimmer.dart';

/// Connects [RenderSliverShimmer] to the widget tree.
class RawSliverShimmer extends SingleChildRenderObjectWidget {
  /// Creates a raw sliver shimmer.
  const RawSliverShimmer({super.key, required this.config, super.child});

  /// What to draw.
  final ShimmerConfig config;

  @override
  RenderSliverShimmer createRenderObject(BuildContext context) => RenderSliverShimmer(context as Element, config);

  @override
  void updateRenderObject(BuildContext context, RenderSliverShimmer renderObject) => renderObject.update(config);
}

/// The sliver counterpart of [RenderShimmer].
class RenderSliverShimmer extends RenderProxySliver with RenderShimmerMixin {
  /// Creates the render object for [element].
  RenderSliverShimmer(Element element, ShimmerConfig config) {
    initShimmer(element, config);
  }

  @override
  bool get hasVisibleArea => (geometry?.paintExtent ?? 0) > 0 && constraints.crossAxisExtent > 0;

  /// The size of the viewport rather than of the visible part, which changes
  /// while scrolling and would make the highlight jump.
  @override
  Rect get ownSweepArea {
    final along = constraints.viewportMainAxisExtent;
    if (!along.isFinite) return paintBounds;
    return Offset.zero &
        switch (constraints.axis) {
          Axis.vertical => Size(constraints.crossAxisExtent, along),
          Axis.horizontal => Size(along, constraints.crossAxisExtent),
        };
  }

  @override
  bool hitTest(SliverHitTestResult result, {required double mainAxisPosition, required double crossAxisPosition}) {
    if (!blocksPointer) {
      return super.hitTest(result, mainAxisPosition: mainAxisPosition, crossAxisPosition: crossAxisPosition);
    }
    final extent = geometry!.hitTestExtent;
    if (mainAxisPosition < 0 || mainAxisPosition >= extent) return false;
    if (crossAxisPosition < 0 || crossAxisPosition >= constraints.crossAxisExtent) return false;
    final growsForward = switch (applyGrowthDirectionToAxisDirection(
      constraints.axisDirection,
      constraints.growthDirection,
    )) {
      AxisDirection.down || AxisDirection.right => true,
      AxisDirection.up || AxisDirection.left => false,
    };
    final along = growsForward ? mainAxisPosition : geometry!.paintExtent - mainAxisPosition;
    final position = switch (constraints.axis) {
      Axis.vertical => Offset(crossAxisPosition, along),
      Axis.horizontal => Offset(along, crossAxisPosition),
    };
    return hitTestKept(BoxHitTestResult.wrap(result), position);
  }
}
