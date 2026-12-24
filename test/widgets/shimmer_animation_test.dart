import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/animation/shimmer_clock.dart';
import 'package:shimmer_kit/src/rendering/render_shimmer.dart';

const red = Color(0xFFFF0000), blue = Color(0xFF0000FF), green = Color(0xFF00FF00);
Duration ms(int value) => Duration(milliseconds: value);

Widget app(Widget child, {bool still = false}) => MediaQuery(
  data: MediaQueryData(disableAnimations: still),
  child: Directionality(textDirection: TextDirection.ltr, child: child),
);

List<RenderShimmer> shimmers(WidgetTester tester) =>
    tester.renderObjectList<RenderShimmer>(find.byType(RawShimmer, skipOffstage: false)).toList();
double? progress(WidgetTester tester, [int index = 0]) => shimmers(tester)[index].progress?.value;
int get tickers => SchedulerBinding.instance.transientCallbackCount;

void main() {
  tearDown(() => expect(ShimmerClock.debugSharedCount, 0, reason: 'a shimmer leaked its clock'));

  Future<void> clear(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  group('synchronization', () {
    testWidgets('a late arrival joins in step', (tester) async {
      Widget tree(int count) =>
          app(Column(children: [for (var i = 0; i < count; i++) const Shimmer(child: Text('x'))]));
      await tester.pumpWidget(tree(1));
      await tester.pump(ms(600));
      await tester.pumpWidget(tree(2));
      await tester.pump(ms(100));
      expect(progress(tester, 0), greaterThan(0.4));
      expect(progress(tester, 1), progress(tester, 0));
      await clear(tester);
    });
    testWidgets('a hundred shimmers use one ticker', (tester) async {
      await tester.pumpWidget(
        app(Wrap(children: [for (var i = 0; i < 100; i++) const Shimmer(child: SizedBox(width: 9, height: 9))])),
      );
      expect(tickers, 1);
      await clear(tester);
      expect(tickers, 0);
    });
    testWidgets('loop limits play from their own start', (tester) async {
      const limited = Shimmer(style: ShimmerStyle(loops: 1), child: Text('x'));
      await tester.pumpWidget(app(const Column(children: [limited])));
      await tester.pump(ms(750));
      await tester.pumpWidget(app(const Column(children: [limited, limited])));
      await tester.pump(ms(10));
      expect(progress(tester, 0), greaterThan(0.4));
      expect(progress(tester, 1), lessThan(0.1));
      await tester.pump(ms(2000));
      await tester.pump(ms(2000));
      expect(tickers, 0);
      await clear(tester);
    });
    testWidgets('enabling again restarts a finished shimmer', (tester) async {
      Widget tree(bool on) => app(Shimmer(enabled: on, style: const ShimmerStyle(loops: 1), child: const Text('x')));
      await tester.pumpWidget(tree(true));
      await tester.pump(ms(1600));
      expect((progress(tester), tickers), (1, 0));
      await tester.pumpWidget(tree(false));
      await tester.pumpWidget(tree(true));
      expect((progress(tester), tickers), (0, 1));
      await clear(tester);
    });
  });

  group('pausing', () {
    testWidgets('freezes in place without frames, then continues', (tester) async {
      Widget tree({bool? paused}) => app(Shimmer(paused: paused, child: const Text('x')));
      await tester.pumpWidget(tree());
      await tester.pump(ms(600));
      final before = progress(tester)!;
      expect(before, greaterThan(0.3));
      await tester.pumpWidget(tree(paused: true));
      expect(tickers, 0);
      await tester.pump(ms(500));
      expect(progress(tester), before);
      await tester.pumpWidget(tree(paused: false));
      await tester.pump();
      expect(progress(tester), moreOrLessEquals(before, epsilon: 0.001));
      await tester.pump(ms(150));
      expect(progress(tester), moreOrLessEquals(before + 0.1, epsilon: 0.001));
      await clear(tester);
    });
    testWidgets('resuming rejoins the others', (tester) async {
      Widget tree(bool paused) => app(
        Column(
          children: [
            const Shimmer(child: Text('x')),
            Shimmer(paused: paused, child: const Text('x')),
          ],
        ),
      );
      await tester.pumpWidget(tree(false));
      await tester.pumpWidget(tree(true));
      await tester.pump(ms(500));
      expect(progress(tester, 1), isNot(progress(tester, 0)));
      await tester.pumpWidget(tree(false));
      expect(progress(tester, 1), progress(tester, 0));
      await clear(tester);
    });
    testWidgets('wins over an external animation', (tester) async {
      final controller = AnimationController(vsync: tester, value: 0.2);
      addTearDown(controller.dispose);
      Widget tree(bool paused) => app(Shimmer(paused: paused, animation: controller, child: const Text('x')));
      await tester.pumpWidget(tree(false));
      await tester.pumpWidget(tree(true));
      controller.value = 0.8;
      expect(progress(tester), 0.2);
      await tester.pumpWidget(tree(false));
      expect(progress(tester), 0.8);
      await clear(tester);
    });
    testWidgets('hidden routes do not tick', (tester) async {
      Widget tree(bool visible) => app(
        TickerMode(
          enabled: visible,
          child: const Shimmer(child: Text('x')),
        ),
      );
      await tester.pumpWidget(tree(true));
      expect(tickers, 1);
      await tester.pumpWidget(tree(false));
      expect(tickers, 0);
      await tester.pumpWidget(tree(true));
      expect(tickers, 1);
      await clear(tester);
    });
  });

  testWidgets('reduced motion wins over an external animation', (tester) async {
    await tester.pumpWidget(app(const Shimmer(animation: AlwaysStoppedAnimation(0.5), child: Text('x')), still: true));
    expect(shimmers(tester).single.progress, isNull);
  });

  testWidgets('a zero duration is a still skeleton', (tester) async {
    await tester.pumpWidget(
      app(
        const Shimmer(
          style: ShimmerStyle(duration: Duration.zero),
          child: Text('x'),
        ),
      ),
    );
    expect((shimmers(tester).single.progress, tickers), (null, 0));
  });

  testWidgets('reverse sweeps still notice changes below, once per sweep', (tester) async {
    await tester.pumpWidget(app(const Shimmer(style: ShimmerStyle(reverse: true), child: Text('x'))));
    final start = shimmers(tester).single.debugScanCount;
    for (var i = 0; i < 60; i++) {
      await tester.pump(ms(100));
    }
    // Six seconds hold four sweeps of 1.5 seconds.
    expect(shimmers(tester).single.debugScanCount - start, inInclusiveRange(3, 5));
    await clear(tester);
  });

  group('theme', () {
    Future<RenderShimmer> pump(WidgetTester tester, Widget Function(Widget shimmer) wrap, [ShimmerStyle? style]) async {
      await tester.pumpWidget(app(wrap(Shimmer(style: style, child: const Text('x')))));
      return shimmers(tester).single;
    }

    testWidgets('widget, then nearest theme, then outer theme', (tester) async {
      final s = await pump(
        tester,
        (child) => ShimmerTheme(
          style: const ShimmerStyle(baseColor: red, highlightColor: red, angle: 0.1),
          child: ShimmerTheme(
            style: const ShimmerStyle(highlightColor: green),
            child: child,
          ),
        ),
        const ShimmerStyle(angle: 0.2),
      );
      expect(s.style.colors, [red, green, red]);
      expect(s.style.angle, 0.2);
      await clear(tester);
    });
    testWidgets('dark style applies over the light one, across nested themes', (tester) async {
      Widget themes(Brightness brightness, Widget child) => ShimmerTheme(
        brightness: brightness,
        style: const ShimmerStyle(baseColor: red, angle: 0.3),
        darkStyle: const ShimmerStyle(baseColor: blue),
        child: ShimmerTheme(
          style: const ShimmerStyle(highlightColor: green),
          child: child,
        ),
      );
      var s = await pump(tester, (child) => themes(Brightness.light, child));
      expect(s.style.colors, [red, green, red]);
      s = await pump(tester, (child) => themes(Brightness.dark, child));
      expect((s.style.colors.first, s.style.angle), (blue, 0.3));
      await clear(tester);
    });
    testWidgets('explicit brightness beats detection', (tester) async {
      Widget wrap(Brightness? brightness, Widget child) => DefaultTextStyle(
        style: const TextStyle(color: Color(0xFFFFFFFF)),
        child: ShimmerTheme(brightness: brightness, child: child),
      );
      var s = await pump(tester, (child) => wrap(null, child));
      expect(s.style.colors.first.computeLuminance(), lessThan(0.2));
      s = await pump(tester, (child) => wrap(Brightness.light, child));
      expect(s.style.colors.first.computeLuminance(), greaterThan(0.5));
      await clear(tester);
    });
    testWidgets('pauses and drives everything below, unless overridden', (tester) async {
      await tester.pumpWidget(
        app(
          const ShimmerTheme(
            paused: true,
            child: Column(
              children: [
                Shimmer(child: Text('x')),
                Shimmer(paused: false, child: Text('x')),
              ],
            ),
          ),
        ),
      );
      await tester.pump(ms(300));
      expect(progress(tester, 0), 0);
      expect(progress(tester, 1), greaterThan(0));
      await tester.pumpWidget(
        app(
          const ShimmerTheme(
            animation: AlwaysStoppedAnimation(0.5),
            child: Shimmer(child: Text('x')),
          ),
        ),
      );
      expect((progress(tester), tickers), (0.5, 0));
    });
    testWidgets('changing the timing swaps clocks cleanly', (tester) async {
      Widget tree(int millis) => app(
        ShimmerTheme(
          style: ShimmerStyle(duration: ms(millis)),
          child: const Shimmer(child: Text('x')),
        ),
      );
      for (final millis in [500, 900, 500]) {
        await tester.pumpWidget(tree(millis));
        await tester.pump(ms(50));
        expect((ShimmerClock.debugSharedCount, tickers), (1, 1));
      }
      expect(tester.takeException(), isNull);
      await clear(tester);
    });
  });
}
