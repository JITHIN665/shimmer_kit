import 'package:flutter/widgets.dart';

import '../skeleton/skeleton.dart';
import '../style/shimmer_style.dart';
import 'render_shimmer.dart';

/// Lays out one placeholder, or a stack of text lines.
///
/// An enclosing skeleton reads [RenderBone.outlinesFor] and draws it. Anywhere
/// else it paints itself in [color].
class RawBone extends LeafRenderObjectWidget {
  /// Creates a bone.
  const RawBone({
    super.key,
    this.width,
    this.height,
    this.borderRadius,
    this.shape,
    this.lines,
    this.lastLineFraction = 1,
    this.style,
    required this.color,
    required this.boneRadius,
  });

  /// Fixed width, or null to fill.
  final double? width;

  /// Fixed height, or null to fill.
  final double? height;

  /// Corners, when there is no [shape].
  final BorderRadiusGeometry? borderRadius;

  /// Custom outline.
  final ShapeBorder? shape;

  /// Number of text lines, or null for a single box.
  final int? lines;

  /// Length of the last of several lines.
  final double lastLineFraction;

  /// Color overrides for an enclosing skeleton to apply.
  final ShimmerStyle? style;

  /// Fill used outside a skeleton.
  final Color color;

  /// Corners used when nothing else is set.
  final Radius boneRadius;

  @override
  RenderBone createRenderObject(BuildContext context) => RenderBone(this, Directionality.maybeOf(context));

  @override
  void updateRenderObject(BuildContext context, RenderBone renderObject) =>
      renderObject.update(this, Directionality.maybeOf(context));
}

/// Render object of [RawBone].
class RenderBone extends RenderBox {
  /// Creates a render object with the settings of [_bone].
  RenderBone(this._bone, TextDirection? textDirection) : _textDirection = textDirection ?? TextDirection.ltr;

  RawBone _bone;
  TextDirection _textDirection;

  /// Color overrides for an enclosing skeleton to apply.
  ShimmerStyle? get style => _bone.style;

  /// Applies new settings.
  void update(RawBone bone, TextDirection? textDirection) {
    final needsLayout = bone.width != _bone.width || bone.height != _bone.height;
    final looksSame =
        bone.borderRadius == _bone.borderRadius &&
        bone.shape == _bone.shape &&
        bone.lines == _bone.lines &&
        bone.lastLineFraction == _bone.lastLineFraction &&
        bone.style == _bone.style &&
        textDirection == _textDirection;
    _bone = bone;
    _textDirection = textDirection ?? TextDirection.ltr;
    needsLayout ? markNeedsLayout() : markNeedsPaint();
    if (needsLayout || !looksSame) _invalidateSkeleton();
  }

  /// An enclosing skeleton draws this bone, so repainting it is not enough.
  void _invalidateSkeleton() {
    for (RenderObject? node = parent; node != null; node = node.parent) {
      if (node is RenderShimmerMixin) node.invalidateSkeleton();
    }
  }

  /// The outlines at the current size. [fallbackRadius] applies when the bone
  /// sets no corners itself.
  List<SkeletonShape> outlinesFor(Radius fallbackRadius) {
    final rect = Offset.zero & size;
    final radius = _bone.style?.boneRadius ?? fallbackRadius;
    final lines = _bone.lines;
    if (lines != null) {
      final height = size.height / lines;
      return [
        for (var i = 0; i < lines; i++) SkeletonShape.rrect(_line(i, height, isLast: i > 0 && i == lines - 1, radius)),
      ];
    }
    final shape = _bone.shape;
    if (shape != null) return [SkeletonShape.path(shape.getOuterPath(rect, textDirection: _textDirection))];
    final corners = _bone.borderRadius?.resolve(_textDirection) ?? BorderRadius.all(radius);
    return [SkeletonShape.rrect(corners.toRRect(rect))];
  }

  RRect _line(int index, double height, Radius radius, {required bool isLast}) {
    final width = isLast ? size.width * _bone.lastLineFraction : size.width;
    final left = _textDirection == TextDirection.rtl ? size.width - width : 0.0;
    // The same proportions the scanner uses for real text.
    return RRect.fromRectAndRadius(Rect.fromLTWH(left, height * (index + 0.15), width, height * 0.7), radius);
  }

  Size _sizeFor(BoxConstraints constraints) =>
      constraints.constrain(Size(_bone.width ?? constraints.maxWidth, _bone.height ?? constraints.maxHeight));

  @override
  Size computeDryLayout(BoxConstraints constraints) => _sizeFor(constraints);

  @override
  void performLayout() {
    final wanted = _sizeFor(constraints);
    if (!wanted.isFinite) {
      final missing = wanted.width.isFinite ? 'height' : 'width';
      size = constraints.constrain(
        Size(wanted.width.isFinite ? wanted.width : 0, wanted.height.isFinite ? wanted.height : 0),
      );
      throw FlutterError.fromParts([
        ErrorSummary('A shimmer placeholder has no $missing and nothing limits it.'),
        ErrorDescription('Without a $missing it fills the space available, which is unlimited here.'),
        ErrorHint(
          missing == 'width'
              ? 'Set a width, or wrap it in Expanded if it is inside a Row.'
              : 'Set a height. This is common inside a Column or a ListView.',
        ),
      ]);
    }
    size = wanted;
  }

  @override
  double computeMinIntrinsicWidth(double height) => _bone.width ?? 0;

  @override
  double computeMaxIntrinsicWidth(double height) => _bone.width ?? 0;

  @override
  double computeMinIntrinsicHeight(double width) => _bone.height ?? 0;

  @override
  double computeMaxIntrinsicHeight(double width) => _bone.height ?? 0;

  @override
  void paint(PaintingContext context, Offset offset) {
    if (size.isEmpty) return;
    final paint = Paint()..color = _bone.color;
    for (final outline in outlinesFor(_bone.boneRadius)) {
      context.canvas.drawPath(outline.toPath().shift(offset), paint);
    }
  }
}
