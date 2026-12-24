import 'dart:async';

import 'package:flutter/animation.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Everything that decides where a sweep is at a given time.
@immutable
class ShimmerTiming {
  /// Creates a timing. [loops] of 0 never ends.
  const ShimmerTiming({
    required this.duration,
    this.pause = Duration.zero,
    this.curve = Curves.linear,
    this.loops = 0,
    this.reverse = false,
  });

  /// Length of one sweep.
  final Duration duration;

  /// Rest between sweeps.
  final Duration pause;

  /// Easing of one sweep.
  final Curve curve;

  /// Number of sweeps, or 0 for no end.
  final int loops;

  /// Whether every second sweep runs backwards.
  final bool reverse;

  @override
  bool operator ==(Object other) =>
      other is ShimmerTiming &&
      other.duration == duration &&
      other.pause == pause &&
      other.curve == curve &&
      other.loops == loops &&
      other.reverse == reverse;

  @override
  int get hashCode => Object.hash(duration, pause, curve, loops, reverse);
}

/// Produces the progress of a sweep, from 0 to 1.
///
/// Endless clocks with equal timing are shared, which keeps shimmers in step
/// and costs one ticker however many there are. A clock with a loop limit
/// belongs to one shimmer, so that each plays all of its sweeps.
///
/// Runs only while it has listeners, and keeps its position when it stops.
class ShimmerClock with ChangeNotifier implements ValueListenable<double> {
  ShimmerClock._(this.timing);

  /// Returns a clock for [timing]. Call [release] when done with it.
  factory ShimmerClock.obtain(ShimmerTiming timing) {
    assert(timing.duration > Duration.zero);
    final clock = timing.loops > 0 ? ShimmerClock._(timing) : _shared.putIfAbsent(timing, () => ShimmerClock._(timing));
    clock._holders++;
    return clock;
  }

  static final _shared = <ShimmerTiming, ShimmerClock>{};

  /// Number of shared clocks in use.
  @visibleForTesting
  static int get debugSharedCount => _shared.length;

  /// When this clock sweeps.
  final ShimmerTiming timing;

  late final Ticker _ticker = Ticker(_onTick, debugLabel: 'ShimmerClock');
  Timer? _rest;
  int _holders = 0;
  int _sweep = 0;
  double _fraction = 0;

  /// Position the ticker's elapsed time counts from.
  double _origin = 0;
  bool _finished = false;

  /// Whether all [ShimmerTiming.loops] have been played.
  bool get isFinished => _finished;

  @override
  double get value {
    final eased = timing.curve.transform(_fraction);
    return timing.reverse && _sweep.isOdd ? 1 - eased : eased;
  }

  /// Gives up a clock from [ShimmerClock.obtain].
  void release() {
    assert(_holders > 0);
    if (--_holders > 0) return;
    if (identical(_shared[timing], this)) _shared.remove(timing);
    dispose();
  }

  @override
  void addListener(VoidCallback listener) {
    final wasIdle = !hasListeners;
    super.addListener(listener);
    if (wasIdle) _start();
  }

  @override
  void removeListener(VoidCallback listener) {
    super.removeListener(listener);
    if (!hasListeners) _stop();
  }

  @override
  void dispose() {
    _stop();
    _ticker.dispose();
    super.dispose();
  }

  void _start() {
    if (_finished) return;
    if (_fraction >= 1) {
      _sweep++;
      _fraction = 0;
    }
    _origin = _fraction;
    unawaited(_ticker.start());
  }

  void _stop() {
    _rest?.cancel();
    _rest = null;
    if (_ticker.isActive) _ticker.stop(canceled: true);
  }

  void _onTick(Duration elapsed) {
    var position = _origin + elapsed.inMicroseconds / timing.duration.inMicroseconds;
    if (position >= 1) {
      final endless = timing.loops == 0;
      // More than one sweep can pass at once, for example after a slow frame.
      final passed = timing.pause == Duration.zero ? position.floor() : 1;
      if (!endless && _sweep + passed >= timing.loops) {
        _sweep = timing.loops - 1;
        _finished = true;
        position = 1;
        _stop();
      } else if (timing.pause > Duration.zero) {
        position = 1;
        _stop();
        // A timer rather than a ticker, so that resting produces no frames.
        _rest = Timer(timing.pause, _start);
      } else {
        _sweep += passed;
        _origin -= passed;
        position -= passed;
      }
    }
    _fraction = position;
    notifyListeners();
    // Listeners that leave during the call are still counted until it ends.
    if (!hasListeners) _stop();
  }
}
