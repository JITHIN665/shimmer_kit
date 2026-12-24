import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../rendering/render_bone.dart';
import '../style/shimmer_style.dart';
import '../widgets/shimmer_hint.dart';
import 'border_probe.dart';
import 'skeleton.dart';

/// Reads the laid-out subtree of [root] into a [Skeleton].
///
/// Coordinates are relative to [space], the render object of [root]. Layout
/// must be up to date. Nothing is modified.
///
/// Elements are visited rather than render objects alone, because some
/// widgets, such as [ColoredBox], have a private render object while their
/// configuration is public.
Skeleton scanSkeleton(
  Element root, {
  required RenderObject space,
  Radius boneRadius = const Radius.circular(4),
  TextDirection textDirection = TextDirection.ltr,
}) {
  final scanner = _Scanner(space, boneRadius, textDirection);
  root.visitChildren((child) => scanner.visit(child, _Frame(space, Matrix4.identity(), const [])));
  return Skeleton(scanner.finish());
}

/// Render objects that draw nothing without a child, such as spacers.
///
/// Matched by exact type: a subclass may well paint something.
const Set<Type> _layoutOnly = {
  RenderAbsorbPointer,
  RenderAspectRatio,
  RenderConstrainedBox,
  RenderConstrainedOverflowBox,
  RenderExcludeSemantics,
  RenderFlex,
  RenderFractionallySizedOverflowBox,
  RenderIgnorePointer,
  RenderLimitedBox,
  RenderListBody,
  RenderMergeSemantics,
  RenderMetaData,
  RenderMouseRegion,
  RenderPadding,
  RenderPointerListener,
  RenderPositionedBox,
  RenderRepaintBoundary,
  RenderSemanticsAnnotations,
  RenderSemanticsGestureHandler,
  RenderStack,
  RenderTransform,
  RenderWrap,
};

/// Where the walk currently is.
class _Frame {
  const _Frame(this.renderObject, this.transform, this.clips);

  final RenderObject renderObject;
  final Matrix4 transform;
  final List<SkeletonShape> clips;
}

class _Scanner {
  _Scanner(this.space, this.boneRadius, this.textDirection);

  final RenderObject space;
  final Radius boneRadius;
  final TextDirection textDirection;

  final _parts = <SkeletonPart>[];

  /// Counts content left out on purpose, so its parent is not mistaken for an
  /// empty box.
  var _omitted = 0;

  /// Counts content that exists but is cut off or scrolled out of view. Its
  /// parent is not empty either, and must look the same as when it is in view.
  var _cutOff = 0;

  /// Filled boxes with nothing visible inside, by index. They are drawn as bones unless later
  /// content turns out to sit on top of them.
  final _leafFills = <int, SurfacePart>{};

  List<SkeletonPart> finish() {
    for (final MapEntry(key: index, value: surface) in _leafFills.entries) {
      final area = surface.shape.bounds;
      final isBackdrop = _parts.skip(index + 1).any((part) {
        final bounds = switch (part) {
          BonePart(:final shape) || SurfacePart(:final shape) => shape.bounds,
          KeptPart(:final renderObject, :final transform) => MatrixUtils.transformRect(
            transform,
            renderObject.paintBounds,
          ),
        };
        return bounds != area && area.expandToInclude(bounds) == area;
      });
      if (isBackdrop) _parts[index] = surface;
    }
    return _parts;
  }

  void visit(Element element, _Frame parent) {
    final widget = element.widget;
    if (_isHidden(widget)) {
      _omitted++;
      return;
    }

    if (widget is ShimmerHint) {
      switch (hintKindOf(widget)) {
        case HintKind.hide:
          _omitted++;
          return;
        case HintKind.keep:
          final frame = _enter(element.findRenderObject(), parent);
          if (frame != null) {
            _parts.add(KeptPart(renderObject: frame.renderObject, transform: frame.transform, clips: frame.clips));
          }
          return;
        case HintKind.merge:
          final frame = _enter(element.findRenderObject(), parent);
          if (frame != null) _addWholeBone(frame, widget.borderRadius);
          return;
        case HintKind.replace:
          break;
      }
    }

    // An icon is a glyph in a RichText. One square reads better than a line.
    if (widget is Icon) {
      final frame = _enter(element.findRenderObject(), parent);
      if (frame != null && widget.icon != null) _addWholeBone(frame);
      return;
    }

    if (element is! RenderObjectElement) {
      element.visitChildren((child) => visit(child, parent));
      return;
    }

    final frame = _enter(element.renderObject, parent);
    if (frame == null) return;
    final hasChild = _hasRenderChild(element);
    final surface = _addOwnPaint(widget, frame, hasChild: hasChild);
    final surfaceIndex = _parts.length - 1;
    final before = (_parts.length, _omitted, _cutOff);
    // Items may be scrolled out of view, so a scrolling area is never empty.
    if (frame.renderObject is RenderAbstractViewport) _cutOff++;
    final childFrame = _clipForChildren(frame);
    element.visitChildren((child) {
      if (_isUnselected(child, frame.renderObject)) {
        _omitted++;
      } else {
        visit(child, childFrame);
      }
    });
    if (widget is Semantics && (widget.properties.button ?? false)) {
      _solidifyButton(before.$1, frame, labelIsCutOff: _cutOff != before.$3);
    }
    if ((_parts.length, _omitted, _cutOff) != before) return;

    // Nothing visible inside, so the box itself is the content.
    final renderObject = frame.renderObject;
    if (surface != null) {
      final bone = _clip(surface.shape, surface.clips);
      if (bone != null) {
        _parts[surfaceIndex] = BonePart(bone);
        _leafFills[surfaceIndex] = surface;
      }
    } else if (hasChild &&
        renderObject is RenderCustomPaint &&
        (renderObject.painter != null || renderObject.foregroundPainter != null)) {
      _addWholeBone(frame);
    }
  }

  /// Replaces a filled or outlined button and its label with one bone in its
  /// shape.
  ///
  /// Whole cards can be marked as buttons too, so this applies only when there
  /// is no more inside than an icon and a label.
  void _solidifyButton(int start, _Frame frame, {required bool labelIsCutOff}) {
    final parts = _parts.sublist(start);
    if (parts.isEmpty && !labelIsCutOff) return;
    final background = parts.firstOrNull;
    final contents = background is SurfacePart ? parts.skip(1) : parts;
    if (contents.length > 2 || contents.any((part) => part is! BonePart)) return;
    final bone = background is SurfacePart
        ? _clip(background.shape, background.clips)
        : _paintedBorder(frame.renderObject, frame);
    if (bone == null) return;
    _parts
      ..removeRange(start, _parts.length)
      ..add(BonePart(bone));
    _leafFills.removeWhere((index, _) => index >= start);
  }

  /// The border drawn by a painter directly around the content of [button].
  SkeletonShape? _paintedBorder(RenderObject button, _Frame frame) {
    RenderObject? node = button;
    while (node != null) {
      if (node is RenderCustomPaint) {
        for (final painter in [node.foregroundPainter, node.painter]) {
          final outline = painter == null ? null : probeBorder(painter, node.size);
          if (outline != null) {
            return _clip(SkeletonShape.path(outline).transformed(node.getTransformTo(space)), frame.clips);
          }
        }
      }
      RenderObject? only;
      var count = 0;
      node.visitChildren((child) {
        only = child;
        count++;
      });
      node = count == 1 ? only : null;
    }
    return null;
  }

  bool _isHidden(Widget widget) => switch (widget) {
    Offstage(:final offstage) => offstage,
    SliverOffstage(:final offstage) => offstage,
    Visibility(:final visible) => !visible,
    SliverVisibility(:final visible) => !visible,
    Opacity(:final opacity) => opacity == 0,
    SliverOpacity(:final opacity) => opacity == 0,
    FadeTransition(:final opacity) => opacity.value == 0,
    SliverFadeTransition(:final opacity) => opacity.value == 0,
    _ => false,
  };

  /// Whether [child] is one that an [IndexedStack] does not show.
  bool _isUnselected(Element child, RenderObject parent) {
    if (parent is! RenderIndexedStack) return false;
    final index = parent.index;
    if (index == null) return true;
    var selected = parent.firstChild;
    for (var i = 0; i < index && selected != null; i++) {
      selected = parent.childAfter(selected);
    }
    return !identical(child.findRenderObject(), selected);
  }

  /// Moves into [target], or returns null if it cannot be seen.
  _Frame? _enter(RenderObject? target, _Frame from) {
    if (target == null || !target.attached) return null;
    if (target is RenderBox && !target.hasSize) return null;
    if (target is RenderSliver && !(target.geometry?.visible ?? false)) return null;
    final parent = target.parent;
    if (parent == null) return null;

    final Matrix4 toParent;
    if (identical(parent, from.renderObject)) {
      toParent = from.transform;
    } else {
      // Something between has no element of its own.
      if (!_isInside(parent)) return null;
      toParent = parent.getTransformTo(space);
    }
    final transform = toParent.clone();
    parent.applyPaintTransform(target, transform);
    if (parent is RenderSliver && target is RenderBox && !_isOnScreen(target, parent)) return null;

    var clips = from.clips;
    final clip = parent.describeApproximatePaintClip(target);
    if (clip != null) {
      clips = [...clips, SkeletonShape.rrect(RRect.fromRectAndRadius(clip, Radius.zero)).transformed(toParent)];
    }
    return _Frame(target, transform, clips);
  }

  /// Whether [item] is visible, as opposed to laid out ahead of time or kept
  /// alive. Slivers do not clip, so this has to be checked.
  bool _isOnScreen(RenderBox item, RenderSliver sliver) {
    final parentData = item.parentData;
    if (parentData is KeepAliveParentDataMixin && parentData.keptAlive) return false;
    final toSliver = Matrix4.identity();
    sliver.applyPaintTransform(item, toSliver);
    return MatrixUtils.transformRect(toSliver, Offset.zero & item.size).overlaps(sliver.paintBounds);
  }

  /// Whether [node] is below [space]. Overlay content, for one, may not be.
  bool _isInside(RenderObject node) {
    RenderObject? current = node;
    while (current != null) {
      if (identical(current, space)) return true;
      current = current.parent;
    }
    return false;
  }

  bool _hasRenderChild(Element element) {
    var found = false;
    void look(Element child) {
      if (found) return;
      if (child is RenderObjectElement) {
        found = true;
      } else {
        child.visitChildren(look);
      }
    }

    element.visitChildren(look);
    return found;
  }

  /// Adds the shaped clips that [RenderObject.describeApproximatePaintClip]
  /// only reports as rectangles.
  _Frame _clipForChildren(_Frame frame) {
    final Path? clip = switch (frame.renderObject) {
      RenderClipRRect(:final clipBehavior, :final clipper, :final size, :final borderRadius)
          when clipBehavior != Clip.none =>
        Path()..addRRect(clipper?.getClip(size) ?? borderRadius.resolve(textDirection).toRRect(Offset.zero & size)),
      RenderClipRSuperellipse(:final clipBehavior, :final clipper, :final size, :final borderRadius)
          when clipBehavior != Clip.none =>
        Path()..addRSuperellipse(
          clipper?.getClip(size) ?? borderRadius.resolve(textDirection).toRSuperellipse(Offset.zero & size),
        ),
      RenderClipOval(:final clipBehavior, :final clipper, :final size) when clipBehavior != Clip.none =>
        Path()..addOval(clipper?.getClip(size) ?? Offset.zero & size),
      RenderClipPath(:final clipBehavior, :final clipper?, :final size) when clipBehavior != Clip.none =>
        clipper.getClip(size),
      RenderPhysicalShape(:final clipBehavior, :final clipper?, :final size) when clipBehavior != Clip.none =>
        clipper.getClip(size),
      final RenderPhysicalModel model when model.clipBehavior != Clip.none => _modelOutline(model),
      _ => null,
    };
    if (clip == null) return frame;
    return _Frame(frame.renderObject, frame.transform, [
      ...frame.clips,
      SkeletonShape.path(clip).transformed(frame.transform),
    ]);
  }

  /// Adds what the widget itself paints. Returns the surface if it is a filled
  /// one, which may yet turn out to be empty.
  SurfacePart? _addOwnPaint(Widget widget, _Frame frame, {required bool hasChild}) {
    final box = frame.renderObject;
    if (box is! RenderBox) return null;
    final rect = Offset.zero & box.size;

    if (box is RenderBone) {
      for (final outline in box.outlinesFor(boneRadius)) {
        _addBone(outline, frame, box.style);
      }
    } else if (box is RenderParagraph) {
      _addTextLines(box, frame);
    } else if (box is RenderImage) {
      _addBone(SkeletonShape.rrect(RRect.fromRectAndRadius(_imageRect(box), boneRadius)), frame);
    } else if (box is RenderDecoratedBox) {
      final decoration = box.decoration;
      return _addSurface(
        frame,
        outline: _decorationOutline(decoration, rect),
        decoration: decoration,
        isFilled: _isFilled(decoration),
        isVisible: _isVisible(decoration),
      );
    } else if (widget is ColoredBox) {
      return _addSurface(
        frame,
        outline: Path()..addRect(rect),
        color: widget.color,
        isFilled: widget.color.a > 0,
        isVisible: widget.color.a > 0,
      );
    } else if (box is RenderPhysicalModel) {
      return _addSurface(
        frame,
        outline: _modelOutline(box),
        color: box.color,
        elevation: box.elevation,
        shadowColor: box.shadowColor,
        isFilled: box.color.a > 0,
        isVisible: box.color.a > 0,
      );
    } else if (box is RenderPhysicalShape) {
      return _addSurface(
        frame,
        outline: box.clipper?.getClip(box.size) ?? (Path()..addRect(rect)),
        color: box.color,
        elevation: box.elevation,
        shadowColor: box.shadowColor,
        isFilled: box.color.a > 0,
        isVisible: box.color.a > 0,
      );
    } else if (!hasChild) {
      final drawsNothing =
          _layoutOnly.contains(box.runtimeType) ||
          (box is RenderCustomPaint && box.painter == null && box.foregroundPainter == null);
      if (!drawsNothing) _addWholeBone(frame);
    }
    return null;
  }

  void _addTextLines(RenderParagraph paragraph, _Frame frame) {
    final text = paragraph.text.toPlainText(includeSemanticsLabels: false);
    final lines = <Rect>[];
    var start = 0;
    // Inline widgets are visited as children, so leave out their characters.
    for (final segment in text.split(String.fromCharCode(PlaceholderSpan.placeholderCodeUnit))) {
      final end = start + segment.length;
      if (segment.trim().isNotEmpty) {
        for (final box in paragraph.getBoxesForSelection(TextSelection(baseOffset: start, extentOffset: end))) {
          final rect = box.toRect();
          final last = lines.lastOrNull;
          // Runs on one line differ in height, so compare by overlap.
          if (last != null && rect.center.dy > last.top && rect.center.dy < last.bottom) {
            lines.last = last.expandToInclude(rect);
          } else {
            lines.add(rect);
          }
        }
      }
      start = end + 1;
    }
    for (final line in lines) {
      final visible = line.intersect(Offset.zero & paragraph.size);
      if (visible.width <= 0 || visible.height <= 0) continue;
      final inset = visible.height * 0.15;
      _addBone(
        SkeletonShape.rrect(
          RRect.fromLTRBR(visible.left, visible.top + inset, visible.right, visible.bottom - inset, boneRadius),
        ),
        frame,
      );
    }
  }

  /// The area an image covers inside its box, or the whole box before it loads.
  Rect _imageRect(RenderImage box) {
    final rect = Offset.zero & box.size;
    final image = box.image;
    final fit = box.fit;
    if (image == null || fit == null || box.size.isEmpty) return rect;
    final source = Size(image.width / box.scale, image.height / box.scale);
    final fitted = applyBoxFit(fit, source, box.size).destination;
    return box.alignment.resolve(textDirection).inscribe(fitted, rect).intersect(rect);
  }

  Path _modelOutline(RenderPhysicalModel model) {
    final rect = Offset.zero & model.size;
    return model.shape == BoxShape.circle
        ? (Path()..addOval(rect))
        : (Path()..addRRect((model.borderRadius ?? BorderRadius.zero).toRRect(rect)));
  }

  Path _decorationOutline(Decoration decoration, Rect rect) {
    if (decoration is BoxDecoration && decoration.shape == BoxShape.circle) {
      return Path()..addOval(Rect.fromCircle(center: rect.center, radius: rect.shortestSide / 2));
    }
    return switch (decoration) {
      BoxDecoration() || ShapeDecoration() => decoration.getClipPath(rect, textDirection),
      // Custom decorations need not support getClipPath, and throw by default.
      _ => Path()..addRect(rect),
    };
  }

  bool _isFilled(Decoration decoration) => switch (decoration) {
    BoxDecoration(:final color, :final gradient, :final image) =>
      (color != null && color.a > 0) || gradient != null || image != null,
    ShapeDecoration(:final color, :final gradient, :final image) =>
      (color != null && color.a > 0) || gradient != null || image != null,
    _ => true,
  };

  bool _isVisible(Decoration decoration) =>
      _isFilled(decoration) ||
      switch (decoration) {
        BoxDecoration(:final border, :final boxShadow) => border != null || (boxShadow?.isNotEmpty ?? false),
        ShapeDecoration(:final shape, :final shadows) =>
          (shape is OutlinedBorder && shape.side != BorderSide.none) || (shadows?.isNotEmpty ?? false),
        _ => true,
      };

  SurfacePart? _addSurface(
    _Frame frame, {
    required Path outline,
    required bool isFilled,
    required bool isVisible,
    Decoration? decoration,
    Color? color,
    double elevation = 0,
    Color? shadowColor,
  }) {
    if (!isVisible) return null;
    final size = (frame.renderObject as RenderBox).size;
    // A divider has no height, yet its border shows.
    if (size.isEmpty && isFilled) return null;
    final shape = SkeletonShape.path(outline).transformed(frame.transform);
    if (frame.clips.any((clip) => !clip.bounds.inflate(1).overlaps(shape.bounds.inflate(1)))) {
      _cutOff++;
      return null;
    }
    final surface = SurfacePart(
      shape: shape,
      transform: frame.transform,
      size: size,
      clips: frame.clips,
      decoration: decoration,
      color: color,
      elevation: elevation,
      shadowColor: shadowColor,
    );
    _parts.add(surface);
    return isFilled ? surface : null;
  }

  void _addWholeBone(_Frame frame, [BorderRadiusGeometry? borderRadius]) {
    final box = frame.renderObject;
    if (box is! RenderBox) return;
    final rect = Offset.zero & box.size;
    _addBone(
      SkeletonShape.rrect(
        borderRadius?.resolve(textDirection).toRRect(rect) ?? RRect.fromRectAndRadius(rect, boneRadius),
      ),
      frame,
    );
  }

  void _addBone(SkeletonShape local, _Frame frame, [ShimmerStyle? style]) {
    if (local.bounds.isEmpty) return;
    final shape = _clip(local.transformed(frame.transform), frame.clips);
    if (shape == null) {
      _cutOff++;
    } else {
      _parts.add(BonePart(shape, style: style));
    }
  }

  SkeletonShape? _clip(SkeletonShape shape, List<SkeletonShape> clips) {
    SkeletonShape? result = shape;
    for (final clip in clips) {
      result = result?.clippedTo(clip);
    }
    return result;
  }
}
