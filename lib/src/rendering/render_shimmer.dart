import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import '../skeleton/skeleton.dart';
import '../skeleton/skeleton_scanner.dart';
import '../style/resolved_shimmer_style.dart';
import '../style/shimmer_style.dart';
import '../style/sweep_geometry.dart';
import 'render_kept.dart';
import 'visibility.dart';

/// What a [RenderShimmer] is doing.
enum ShimmerMode {
  /// Showing the child as is.
  off,

  /// Drawing a skeleton in place of the child.
  skeleton,

  /// Recoloring the child's pixels.
  mask,
}

/// Marks the area that one sweep crosses for several shimmers.
class WaveAnchor {
  /// Creates an anchor at [context].
  WaveAnchor(this.context);

  /// The element whose render object covers the area.
  final BuildContext context;

  /// The box to sweep across, or null if there is none yet.
  RenderBox? get box {
    if (!context.mounted) return null;
    var node = context.findRenderObject();
    // A sliver has no fixed size, so use what is around it.
    while (node != null && node is! RenderBox) {
      node = node.parent;
    }
    return node is RenderBox && node.attached && node.hasSize && !node.size.isEmpty ? node : null;
  }

  @override
  bool operator ==(Object other) => other is WaveAnchor && identical(other.context, context);

  @override
  int get hashCode => identityHashCode(context);
}

/// Everything a render object needs to draw a shimmer.
@immutable
class ShimmerConfig {
  /// Creates a configuration.
  const ShimmerConfig({
    required this.mode,
    required this.style,
    required this.progress,
    required this.textDirection,
    required this.ignorePointer,
    required this.semanticsLabel,
    required this.wave,
  });

  /// What to draw.
  final ShimmerMode mode;

  /// Colors, shape and sweep.
  final ResolvedShimmerStyle style;

  /// Position of the sweep from 0 to 1, or null to hold still without one.
  final ValueListenable<double>? progress;

  /// Reading direction, for the sweep and directional shapes.
  final TextDirection textDirection;

  /// Whether only kept content can be tapped while a skeleton is showing.
  final bool ignorePointer;

  /// Announced instead of the child while a skeleton is showing.
  final String? semanticsLabel;

  /// The area to sweep across, or null for the shimmer's own.
  final WaveAnchor? wave;
}

/// Connects [RenderShimmer] to the widget tree.
class RawShimmer extends SingleChildRenderObjectWidget {
  /// Creates a raw shimmer.
  const RawShimmer({super.key, required this.config, super.child});

  /// What to draw.
  final ShimmerConfig config;

  @override
  RenderShimmer createRenderObject(BuildContext context) => RenderShimmer(context as Element, config);

  @override
  void updateRenderObject(BuildContext context, RenderShimmer renderObject) => renderObject.update(config);
}

/// Draws the child, its skeleton, or the child recolored, depending on the
/// mode.
///
/// The child is laid out in every mode, so the size never depends on it.
class RenderShimmer extends RenderProxyBox with RenderShimmerMixin {
  /// Creates the render object for [element].
  RenderShimmer(Element element, ShimmerConfig config) {
    initShimmer(element, config);
  }

  @override
  bool get hasVisibleArea => !size.isEmpty;

  @override
  Rect get ownSweepArea => Offset.zero & size;

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!blocksPointer) return super.hitTest(result, position: position);
    return size.contains(position) && hitTestKept(result, position);
  }
}

/// The parts of a shimmer that boxes and slivers share.
///
/// While it cannot be seen it stops listening to the animation, so that it
/// causes no frames.
mixin RenderShimmerMixin on RenderObject implements Sleeper {
  late final Element _element;
  late ShimmerConfig _config;

  Skeleton? _skeleton;
  final _painters = <SurfacePart, BoxPainter>{};
  final _maskLayer = LayerHandle<ShaderMaskLayer>();
  double _lastProgress = 0;
  bool _wasFalling = false;
  int _ticksToClipCheck = 0;
  List<RenderObject> _keptContent = const [];

  /// Kept content drawn by a skeleton since it started showing.
  ///
  /// Its layer was taken out of the layer it normally belongs to.
  final _borrowed = <RenderObject>{};

  /// Whether the child was last presented to screen readers as a whole.
  bool _hasStaleSemantics = false;

  /// How often the child was scanned.
  @visibleForTesting
  int debugScanCount = 0;

  /// Sets the first configuration. Call from the constructor.
  @protected
  void initShimmer(Element element, ShimmerConfig config) {
    _element = element;
    _config = config;
    _mode = config.mode;
    markNeedsCompositingBitsUpdate();
  }

  /// Whether there is anything to draw on.
  @protected
  bool get hasVisibleArea;

  /// The area to sweep across, unless the configuration names another.
  @protected
  Rect get ownSweepArea;

  /// Current colors, shape and sweep.
  ResolvedShimmerStyle get style => _config.style;

  /// Current position of the sweep.
  ValueListenable<double>? get progress => _config.progress;

  /// What is being drawn.
  ShimmerMode get mode => _mode;
  // Read by RenderObject's constructor, before there is a configuration.
  ShimmerMode _mode = ShimmerMode.off;

  /// Applies [config]. A rebuild usually means new content below, so this also
  /// rescans.
  void update(ShimmerConfig config) {
    final old = _config;
    final swapsProgress = attached && !identical(config.progress, old.progress);
    if (swapsProgress) _stopListening();
    _config = config;
    _mode = config.mode;
    if (swapsProgress) _startListening();
    if (config.mode != old.mode) {
      _maskLayer.layer = null;
      // The mode decides isRepaintBoundary and alwaysNeedsCompositing.
      markNeedsCompositingBitsUpdate();
      // Flutter compares with the last time this was painted. An outer skeleton
      // may have prevented that, and then the ancestors would not be told.
      parent?.markNeedsCompositingBitsUpdate();
      if (old.mode == ShimmerMode.skeleton) _returnBorrowed();
      _hasStaleSemantics = config.mode == ShimmerMode.skeleton;
    }
    if (config.mode != old.mode ||
        config.textDirection != old.textDirection ||
        config.semanticsLabel != old.semanticsLabel) {
      markNeedsSemanticsUpdate();
    }
    if (config.mode != ShimmerMode.off || old.mode != ShimmerMode.off) {
      _forgetSkeleton();
      markNeedsPaint();
    }
  }

  /// Rescans the child before the next paint.
  void invalidateSkeleton() {
    if (mode != ShimmerMode.skeleton) return;
    _forgetSkeleton();
    markNeedsPaint();
  }

  void _forgetSkeleton() {
    _skeleton = null;
    for (final painter in _painters.values) {
      painter.dispose();
    }
    _painters.clear();
  }

  /// Makes the layers around borrowed content take it back. They would
  /// otherwise be reused as they are, without it.
  void _returnBorrowed() {
    for (final content in _borrowed) {
      if (content.attached) content.parent?.markNeedsPaint();
    }
    _borrowed.clear();
    _setShown(const []);
  }

  void _setShown(List<RenderObject> kept) {
    for (final content in _keptContent) {
      if (content is RenderKept && identical(content.shownBy, this)) content.shownBy = null;
    }
    for (final content in kept) {
      if (content is RenderKept) content.shownBy = this;
    }
    _keptContent = kept;
  }

  void _startListening() => progress?.addListener(_onTick);

  void _stopListening() {
    progress?.removeListener(_onTick);
    SleepingShimmers.remove(this);
  }

  // The layer goes away when a parent stops painting this, as Offstage and
  // IndexedStack do. Scrolling content away need not remove it.
  bool get _isPainted => (mode == ShimmerMode.mask ? _maskLayer.layer : layer)?.attached ?? false;

  @override
  bool get isOnScreen => _isPainted && isWithinClips(this);

  /// Whether to stop, judged often enough to save work but not every frame,
  /// since looking at every clip costs more than it saves.
  bool _shouldSleep() {
    if (!_isPainted) return true;
    if (_ticksToClipCheck-- > 0) return false;
    _ticksToClipCheck = 7;
    return !isWithinClips(this);
  }

  @override
  void wake() {
    _startListening();
    markNeedsPaint();
  }

  void _onTick() {
    if (_shouldSleep()) {
      _stopListening();
      SleepingShimmers.add(this);
      return;
    }
    final value = progress!.value;
    switch (mode) {
      case ShimmerMode.off:
        break;
      case ShimmerMode.skeleton:
        // Content can change below without telling us. Looking again once per
        // sweep limits how long an outdated skeleton can stay.
        if (_startsNewSweep(value)) _forgetSkeleton();
        markNeedsPaint();
      case ShimmerMode.mask:
        // Only the layer changes, so the child need not repaint.
        final layer = _maskLayer.layer;
        layer == null ? markNeedsPaint() : layer.shader = _shader();
    }
    _lastProgress = value;
  }

  /// Whether [value] jumped back to the start or turned around.
  bool _startsNewSweep(double value) {
    if (value < _lastProgress - 0.5) return true;
    if (value == _lastProgress) return false;
    final falling = value < _lastProgress;
    final turned = falling != _wasFalling;
    _wasFalling = falling;
    return turned;
  }

  Shader _shader([ResolvedShimmerStyle? style]) {
    var area = ownSweepArea;
    Matrix4? transform;
    final wave = _config.wave?.box;
    if (wave != null) {
      // The gradient is laid out in the wave's coordinates, then mapped here.
      final toWave = getTransformTo(wave);
      if (toWave.invert() != 0) {
        area = Offset.zero & wave.size;
        transform = toWave;
      }
    }
    return sweepShader(style ?? this.style, area, _config.textDirection, progress!.value, transform?.storage);
  }

  Paint _bonePaint(ResolvedShimmerStyle style) =>
      progress == null ? (Paint()..color = style.colors.first) : (Paint()..shader = _shader(style));

  // A skeleton repaints every frame, which must not drag its surroundings in.
  @override
  bool get isRepaintBoundary => mode == ShimmerMode.skeleton;

  @override
  bool get alwaysNeedsCompositing => mode == ShimmerMode.mask;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _startListening();
  }

  @override
  void detach() {
    _stopListening();
    super.detach();
  }

  @override
  void dispose() {
    _forgetSkeleton();
    _setShown(const []);
    _borrowed.clear();
    _maskLayer.layer = null;
    super.dispose();
  }

  @override
  void performLayout() {
    super.performLayout();
    _forgetSkeleton();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    switch (hasVisibleArea ? mode : ShimmerMode.off) {
      case ShimmerMode.off:
        super.paint(context, offset);
      case ShimmerMode.skeleton:
        _paintSkeleton(context, offset);
      case ShimmerMode.mask:
        final layer = _maskLayer.layer ??= ShaderMaskLayer();
        final size = ownSweepArea.size;
        layer
          ..shader = progress == null
              ? LinearGradient(colors: [style.colors.first, style.colors.first]).createShader(Offset.zero & size)
              : _shader()
          ..maskRect = offset & size
          ..blendMode = BlendMode.srcIn;
        context.pushLayer(layer, super.paint, offset);
    }
  }

  Skeleton _scan() {
    debugScanCount++;
    final skeleton = scanSkeleton(
      _element,
      space: this,
      boneRadius: style.boneRadius,
      textDirection: _config.textDirection,
    );
    // Screen readers see kept content only.
    if (_hasStaleSemantics) {
      _hasStaleSemantics = false;
      visitChildren(RenderKept.clearSemanticsAround);
      markNeedsSemanticsUpdate();
    }
    final kept = [for (final part in skeleton.kept) part.renderObject];
    if (!listEquals(kept, _keptContent)) {
      _setShown(kept);
      _borrowed
        ..removeWhere((content) => !content.attached)
        ..addAll(kept);
      markNeedsSemanticsUpdate();
    }
    return skeleton;
  }

  void _paintSkeleton(PaintingContext context, Offset offset) {
    final skeleton = _skeleton ??= _scan();
    final bonePaint = _bonePaint(style);
    final ownPaints = <ShimmerStyle, Paint>{};

    // Kept content may end the current canvas, so each run of plain drawing
    // saves and restores its own.
    Canvas? canvas;
    for (final part in skeleton.parts) {
      if (part is KeptPart) {
        canvas?.restore();
        canvas = null;
        _paintKept(context, offset, part, part.clips);
        continue;
      }
      canvas ??= context.canvas
        ..save()
        ..translate(offset.dx, offset.dy);
      if (part is BonePart) {
        final own = part.style;
        final paint = own == null ? bonePaint : ownPaints[own] ??= _bonePaint(style.recolored(own));
        final rrect = part.shape.rrect;
        rrect != null ? canvas.drawRRect(rrect, paint) : canvas.drawPath(part.shape.path!, paint);
      } else if (part is SurfacePart) {
        _paintSurface(canvas, part);
      }
    }
    canvas?.restore();
  }

  void _paintSurface(Canvas canvas, SurfacePart part) {
    canvas.save();
    for (final clip in part.clips) {
      clip.rrect != null ? canvas.clipRRect(clip.rrect!) : canvas.clipPath(clip.path!);
    }
    final decoration = part.decoration;
    if (decoration != null) {
      canvas.transform(part.transform.storage);
      final painter = _painters[part] ??= decoration.createBoxPainter(markNeedsPaint);
      painter.paint(canvas, Offset.zero, ImageConfiguration(size: part.size, textDirection: _config.textDirection));
    } else {
      final path = part.shape.toPath();
      final color = part.color!;
      if (part.elevation > 0) {
        canvas.drawShadow(path, part.shadowColor ?? const Color(0xFF000000), part.elevation, color.a < 1);
      }
      canvas.drawPath(path, Paint()..color = color);
    }
    canvas.restore();
  }

  void _paintKept(PaintingContext context, Offset offset, KeptPart part, List<SkeletonShape> clips) {
    if (clips.isNotEmpty) {
      context.pushClipPath(
        true,
        offset,
        clips.first.bounds,
        clips.first.toPath(),
        (context, offset) => _paintKept(context, offset, part, clips.sublist(1)),
      );
      return;
    }
    final shift = MatrixUtils.getAsTranslation(part.transform);
    if (shift != null) {
      context.paintChild(part.renderObject, offset + shift);
    } else {
      context.pushTransform(
        true,
        offset,
        part.transform,
        (context, offset) => context.paintChild(part.renderObject, offset),
      );
    }
  }

  /// Whether taps must not reach the child, apart from kept content.
  @protected
  bool get blocksPointer => mode == ShimmerMode.skeleton && _config.ignorePointer;

  /// Hit tests kept content only.
  @protected
  bool hitTestKept(BoxHitTestResult result, Offset position) {
    for (final part in (_skeleton?.kept.toList() ?? const <KeptPart>[]).reversed) {
      final target = part.renderObject;
      if (target is! RenderBox || part.clips.any((clip) => !clip.toPath().contains(position))) continue;
      final hit = result.addWithPaintTransform(
        transform: part.transform,
        position: position,
        hitTest: (result, position) => target.hitTest(result, position: position),
      );
      if (hit) return true;
    }
    return false;
  }

  @override
  void describeSemanticsConfiguration(SemanticsConfiguration config) {
    super.describeSemanticsConfiguration(config);
    final label = _config.semanticsLabel;
    if (mode != ShimmerMode.skeleton || label == null) return;
    config
      ..isSemanticBoundary = true
      ..explicitChildNodes = true
      ..label = label
      ..textDirection = _config.textDirection;
  }

  @override
  void visitChildrenForSemantics(RenderObjectVisitor visitor) {
    if (mode != ShimmerMode.skeleton) return super.visitChildrenForSemantics(visitor);
    for (final part in _skeleton?.kept ?? const <KeptPart>[]) {
      if (part.renderObject.attached) visitor(part.renderObject);
    }
  }

  @override
  void debugFillProperties(DiagnosticPropertiesBuilder properties) {
    super.debugFillProperties(properties);
    properties
      ..add(EnumProperty<ShimmerMode>('mode', mode))
      ..add(IntProperty('parts', _skeleton?.parts.length, defaultValue: null));
  }
}
