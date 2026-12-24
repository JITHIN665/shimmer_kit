import 'package:flutter/rendering.dart';

/// Whether any of [target] falls inside every clip above it.
///
/// Reads the last layout, so call it between frames or after painting.
/// Opaque widgets on top are not considered.
bool isWithinClips(RenderObject target) {
  if (!_isLaidOut(target)) return false;
  var rect = target.paintBounds;
  var node = target;
  for (var parent = node.parent; parent != null; parent = node.parent) {
    final clip = _clipFor(parent, node);
    final transform = Matrix4.identity();
    parent.applyPaintTransform(node, transform);
    rect = MatrixUtils.transformRect(transform, rect);
    if (clip != null) rect = rect.intersect(clip);
    // Also true for NaN, which a degenerate transform can produce.
    if (!(rect.width > 0 && rect.height > 0)) return false;
    node = parent;
  }
  return rect.overlaps(node.paintBounds);
}

bool _isLaidOut(RenderObject target) => switch (target) {
  RenderBox() => target.hasSize,
  RenderSliver() => target.geometry != null,
  _ => true,
};

Rect? _clipFor(RenderObject parent, RenderObject child) {
  // Its own answer leaves out what is under a pinned header, which may be
  // see-through.
  if (parent is RenderViewportBase) return parent.clipBehavior == Clip.none ? null : Offset.zero & parent.size;
  return parent.describeApproximatePaintClip(child);
}

/// Something that can stop animating while it cannot be seen.
abstract interface class Sleeper {
  /// Whether it can be seen, judged after a frame was painted.
  bool get isOnScreen;

  /// Resumes the animation. Already removed from [SleepingShimmers].
  void wake();
}

/// Looks after everything that is asleep.
///
/// Whatever makes a shimmer visible again, such as scrolling, also produces a
/// frame. Checking after each frame is therefore enough, and costs nothing
/// while the screen is still.
abstract final class SleepingShimmers {
  static final _sleepers = <Sleeper>{};
  static bool _installed = false;

  /// How many are asleep.
  static int get debugCount => _sleepers.length;

  /// Watches [sleeper] until it wakes or is removed.
  static void add(Sleeper sleeper) {
    _sleepers.add(sleeper);
    if (_installed) return;
    _installed = true;
    // Cannot be removed again, hence once. Runs after painting, because the
    // framework registered its own callback first.
    RendererBinding.instance.addPersistentFrameCallback((_) => _check());
  }

  /// Stops watching [sleeper].
  static void remove(Sleeper sleeper) => _sleepers.remove(sleeper);

  /// Whether [sleeper] is asleep.
  static bool contains(Sleeper sleeper) => _sleepers.contains(sleeper);

  static void _check() {
    if (_sleepers.isEmpty) return;
    for (final sleeper in _sleepers.where((sleeper) => sleeper.isOnScreen).toList()) {
      _sleepers.remove(sleeper);
      sleeper.wake();
    }
  }
}
