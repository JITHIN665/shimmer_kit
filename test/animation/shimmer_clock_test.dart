import 'package:flutter/animation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/src/animation/shimmer_clock.dart';

const second = Duration(seconds: 1);
Duration ms(int value) => Duration(milliseconds: value);

void main() {
  void noop() {}

  /// Runs [body] with a listening clock and cleans up after it.
  Future<void> withClock(WidgetTester tester, ShimmerTiming timing, Future<void> Function(ShimmerClock) body) async {
    final clock = ShimmerClock.obtain(timing)..addListener(noop);
    await tester.pump(); // The ticker counts from the first frame.
    await body(clock);
    clock
      ..removeListener(noop)
      ..release();
    expect(ShimmerClock.debugSharedCount, 0);
    expect(SchedulerBinding.instance.transientCallbackCount, 0);
  }

  Matcher near(double value) => moreOrLessEquals(value, epsilon: 0.001);

  testWidgets('sweeps from 0 to 1 and repeats without drifting', (tester) async {
    await withClock(tester, const ShimmerTiming(duration: second), (clock) async {
      await tester.pump(ms(250));
      expect(clock.value, near(0.25));
      await tester.pump(ms(900));
      expect(clock.value, near(0.15));
      await tester.pump(ms(3000));
      expect(clock.value, near(0.15));
    });
  });

  testWidgets('applies the curve', (tester) async {
    await withClock(tester, const ShimmerTiming(duration: second, curve: Curves.easeIn), (clock) async {
      await tester.pump(ms(500));
      expect(clock.value, near(Curves.easeIn.transform(0.5)));
    });
  });

  testWidgets('reverse runs every second sweep backwards', (tester) async {
    await withClock(tester, const ShimmerTiming(duration: second, reverse: true), (clock) async {
      await tester.pump(ms(1250));
      expect(clock.value, near(0.75));
      await tester.pump(ms(1000));
      expect(clock.value, near(0.25));
    });
  });

  testWidgets('a pause produces no frames, then sweeps again', (tester) async {
    await withClock(tester, ShimmerTiming(duration: second, pause: ms(400)), (clock) async {
      await tester.pump(second);
      expect(clock.value, 1);
      await tester.pump(ms(100));
      expect(tester.binding.hasScheduledFrame, isFalse);
      await tester.pump(ms(300));
      expect(tester.binding.hasScheduledFrame, isTrue);
      await tester.pump(ms(500));
      expect(clock.value, near(0.5));
    });
  });

  testWidgets('stops after its loops, also when frames are slow', (tester) async {
    for (final step in [ms(100), ms(5000)]) {
      await withClock(tester, const ShimmerTiming(duration: second, loops: 2), (clock) async {
        await tester.pump(ms(900));
        expect(clock.isFinished, isFalse);
        for (var i = 0; i < 12; i++) {
          await tester.pump(step);
        }
        expect((clock.isFinished, clock.value), (true, 1));
        expect(tester.binding.hasScheduledFrame, isFalse);
      });
    }
  });

  testWidgets('loops and pause combine', (tester) async {
    await withClock(tester, ShimmerTiming(duration: second, loops: 2, pause: ms(500)), (clock) async {
      await tester.pump(second);
      expect(clock.isFinished, isFalse);
      await tester.pump(ms(500));
      await tester.pump(ms(500));
      expect(clock.value, near(0.5));
      await tester.pump(ms(500));
      expect(clock.isFinished, isTrue);
    });
  });

  testWidgets('endless clocks are shared, limited ones are not', (tester) async {
    const endless = ShimmerTiming(duration: second);
    const limited = ShimmerTiming(duration: second, loops: 3);
    final clocks = [
      for (final t in [endless, endless, limited, limited]) ShimmerClock.obtain(t),
    ];
    expect(identical(clocks[0], clocks[1]), isTrue);
    expect(identical(clocks[2], clocks[3]), isFalse);
    expect(ShimmerClock.debugSharedCount, 1);
    for (final clock in clocks) {
      clock.release();
    }
    expect(ShimmerClock.debugSharedCount, 0);
  });

  testWidgets('keeps its position while nobody listens', (tester) async {
    await withClock(tester, const ShimmerTiming(duration: second), (clock) async {
      await tester.pump(ms(400));
      clock.removeListener(noop);
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
      await tester.pump(ms(700));
      clock.addListener(noop);
      await tester.pump();
      expect(clock.value, near(0.4));
    });
  });
}
