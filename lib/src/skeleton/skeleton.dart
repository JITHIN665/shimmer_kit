import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../style/shimmer_style.dart';

/// An outline in the skeleton's own coordinates.
///
/// Stays a rounded rectangle where possible, since those are cheaper to draw
/// than paths.
@immutable
class SkeletonShape {
  /// Wraps a rounded rectangle.
  SkeletonShape.rrect(RRect this.rrect) : path = null, bounds = rrect.outerRect;

  /// Wraps any other outline.
  SkeletonShape.path(Path this.path) : rrect = null, bounds = path.getBounds();

  /// The outline, if it is an upright rounded rectangle.
  final RRect? rrect;

  /// The outline, if it is anything else.
  final Path? path;

  /// The smallest rectangle around the outline.
  final Rect bounds;

  /// The outline as a path.
  Path toPath() => path ?? (Path()..addRRect(rrect!));

  /// This shape after applying [transform].
  SkeletonShape transformed(Matrix4 transform) {
    final offset = MatrixUtils.getAsTranslation(transform);
    if (offset == null) return SkeletonShape.path(toPath().transform(transform.storage));
    return rrect != null ? SkeletonShape.rrect(rrect!.shift(offset)) : SkeletonShape.path(path!.shift(offset));
  }

  /// The part of this shape inside [clip], or null if nothing is left.
  SkeletonShape? clippedTo(SkeletonShape clip) {
    if (!bounds.overlaps(clip.bounds)) return null;
    final clipIsRect = clip.rrect?.isRect ?? false;
    if (clipIsRect) {
      if (clip.bounds.expandToInclude(bounds) == clip.bounds) return this;
      if (rrect?.isRect ?? false) {
        return SkeletonShape.rrect(RRect.fromRectAndRadius(bounds.intersect(clip.bounds), Radius.zero));
      }
    }
    final result = Path.combine(PathOperation.intersect, toPath(), clip.toPath());
    return result.getBounds().isEmpty ? null : SkeletonShape.path(result);
  }
}

/// One drawable piece of a skeleton.
sealed class SkeletonPart {
  const SkeletonPart();
}

/// A placeholder that takes the shimmer's moving gradient.
final class BonePart extends SkeletonPart {
  /// Creates a bone.
  const BonePart(this.shape, {this.style});

  /// The outline to fill.
  final SkeletonShape shape;

  /// Color overrides for this bone alone.
  final ShimmerStyle? style;
}

/// A background that keeps its real look, such as a card.
final class SurfacePart extends SkeletonPart {
  /// Creates a surface.
  const SurfacePart({
    required this.shape,
    required this.transform,
    required this.size,
    required this.clips,
    this.decoration,
    this.color,
    this.elevation = 0,
    this.shadowColor,
  });

  /// The visible outline, in skeleton coordinates.
  final SkeletonShape shape;

  /// Maps the surface's own coordinates to the skeleton's.
  final Matrix4 transform;

  /// Size in the surface's own coordinates.
  final Size size;

  /// Clips to apply, in skeleton coordinates.
  final List<SkeletonShape> clips;

  /// Painted at [size], when the surface comes from a decoration.
  final Decoration? decoration;

  /// Fills the shape, when there is no [decoration].
  final Color? color;

  /// Shadow depth.
  final double elevation;

  /// Shadow color.
  final Color? shadowColor;
}

/// Real content that is shown during loading.
final class KeptPart extends SkeletonPart {
  /// Creates a kept part.
  const KeptPart({required this.renderObject, required this.transform, required this.clips});

  /// What to paint.
  final RenderObject renderObject;

  /// Maps the content's coordinates to the skeleton's.
  final Matrix4 transform;

  /// Clips to apply, in skeleton coordinates.
  final List<SkeletonShape> clips;
}

/// Everything needed to draw a skeleton, in paint order.
@immutable
class Skeleton {
  /// Creates a skeleton.
  Skeleton(List<SkeletonPart> parts) : parts = List.unmodifiable(parts);

  /// The pieces, first painted first.
  final List<SkeletonPart> parts;

  /// The placeholders among [parts].
  Iterable<BonePart> get bones => parts.whereType();

  /// The backgrounds among [parts].
  Iterable<SurfacePart> get surfaces => parts.whereType();

  /// The real content among [parts].
  Iterable<KeptPart> get kept => parts.whereType();
}
