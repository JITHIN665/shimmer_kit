import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/rendering/render_shimmer.dart';
import 'package:shimmer_kit/src/rendering/visibility.dart';

const step = Duration(milliseconds: 16);
const shimmer = Shimmer(child: SizedBox(width: 100, height: 100, child: Text('x')));

Widget app(Widget child) => Directionality(textDirection: TextDirection.ltr, child: child);
int get tickers => SchedulerBinding.instance.transientCallbackCount;
double? progress(WidgetTester tester, int index) => tester
    .renderObjectList<RenderShimmer>(find.byType(RawShimmer, skipOffstage: false))
    .elementAt(index)
    .progress
    ?.value;

/// Runs a few frames, enough to fall asleep or wake up.
Future<void> settle(WidgetTester tester) async {
  for (var i = 0; i < 10; i++) {
    await tester.pump(step);
  }
}

void main() {
  tearDown(() => expect(SleepingShimmers.debugCount, 0, reason: 'a removed shimmer is still tracked'));
  Future<void> clear(WidgetTester tester) => tester.pumpWidget(const SizedBox());

  Future<void> expectAnimating(WidgetTester tester, bool animating, String reason) async {
    await settle(tester);
    expect((tickers > 0, tester.binding.hasScheduledFrame), (animating, animating), reason: reason);
  }

  testWidgets('sleeps when scrolled off a page and wakes when scrolled back', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    for (final wrap in <Widget Function(Widget)>[(c) => Shimmer(child: c), (c) => Shimmer.mask(child: c)]) {
      await tester.pumpWidget(
        app(
          SingleChildScrollView(
            controller: controller,
            child: Column(
              children: [
                wrap(const SizedBox(width: 100, height: 100, child: Text('x'))),
                const SizedBox(height: 3000),
              ],
            ),
          ),
        ),
      );
      await expectAnimating(tester, true, 'visible');
      controller.jumpTo(50);
      await expectAnimating(tester, true, 'partly visible');
      controller.jumpTo(500);
      await expectAnimating(tester, false, 'scrolled away');
      controller.jumpTo(99);
      await expectAnimating(tester, true, 'back, by one pixel');
      await clear(tester);
    }
  });

  testWidgets('sleeps while hidden by a parent', (tester) async {
    final parents = <String, Widget Function(bool visible)>{
      'Offstage': (v) => Offstage(offstage: !v, child: shimmer),
      'IndexedStack': (v) => IndexedStack(index: v ? 1 : 0, children: const [SizedBox(), shimmer]),
      'Visibility.maintain': (v) => Visibility.maintain(visible: v, child: shimmer),
      'Opacity': (v) => Opacity(opacity: v ? 1 : 0, child: shimmer),
      'moved off the screen': (v) => Transform.translate(offset: Offset(v ? 0 : 5000, 0), child: shimmer),
      'clipped away': (v) => ClipRect(
        child: SizedBox(
          width: 100,
          height: v ? 100 : 0,
          child: const OverflowBox(maxHeight: 100, child: shimmer),
        ),
      ),
    };
    for (final MapEntry(key: name, value: parent) in parents.entries) {
      for (final visible in [false, true, false, true]) {
        await tester.pumpWidget(app(Align(alignment: Alignment.topLeft, child: parent(visible))));
        await expectAnimating(tester, visible, '$name, visible: $visible');
      }
      await clear(tester);
    }
  });

  testWidgets('list items laid out ahead of time do not animate', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(ListView.builder(controller: controller, itemCount: 50, itemBuilder: (_, _) => shimmer)),
    );
    await settle(tester);
    final built = find.byType(RawShimmer, skipOffstage: false).evaluate().length;
    // The screen is 600 high.
    expect((built > 6, SleepingShimmers.debugCount), (true, built - 6));
    controller.jumpTo(1000);
    await settle(tester);
    final now = find.byType(RawShimmer, skipOffstage: false).evaluate().length;
    expect(SleepingShimmers.debugCount, now - 6);
    await clear(tester);
  });

  testWidgets('a sliver shimmer sleeps too', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        CustomScrollView(
          controller: controller,
          slivers: const [
            SliverShimmer(
              sliver: SliverToBoxAdapter(child: SizedBox(height: 100, child: Text('x'))),
            ),
            SliverToBoxAdapter(child: SizedBox(height: 3000)),
          ],
        ),
      ),
    );
    await expectAnimating(tester, true, 'visible');
    controller.jumpTo(150);
    await expectAnimating(tester, false, 'scrolled away');
    controller.jumpTo(0);
    await expectAnimating(tester, true, 'back');
    await clear(tester);
  });

  testWidgets('keeps animating under a pinned header, which may be transparent', (tester) async {
    final controller = ScrollController(initialScrollOffset: 60);
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: CustomScrollView(
          controller: controller,
          slivers: const [
            SliverAppBar(pinned: true, toolbarHeight: 100, backgroundColor: Colors.transparent),
            SliverToBoxAdapter(child: SizedBox(height: 60, child: shimmer)),
            SliverToBoxAdapter(child: SizedBox(height: 3000)),
          ],
        ),
      ),
    );
    await settle(tester);
    expect(SleepingShimmers.debugCount, 0);
    await clear(tester);
  });

  testWidgets('rejoins the others in step', (tester) async {
    Widget tree(bool visible) => app(
      Column(
        children: [
          shimmer,
          Offstage(offstage: !visible, child: shimmer),
        ],
      ),
    );
    await tester.pumpWidget(tree(false));
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pumpWidget(tree(true));
    await settle(tester);
    expect(progress(tester, 1), progress(tester, 0));
    expect(SleepingShimmers.debugCount, 0);
    await clear(tester);
  });

  testWidgets('a limited shimmer saves its sweeps until it is seen', (tester) async {
    const limited = Shimmer(style: ShimmerStyle(loops: 1), child: Text('x'));
    Widget tree(bool visible) => app(Offstage(offstage: !visible, child: limited));
    await tester.pumpWidget(tree(false));
    await settle(tester);
    await tester.pump(const Duration(seconds: 5));
    await tester.pump(const Duration(seconds: 5));
    await tester.pumpWidget(tree(true));
    await settle(tester);
    expect(progress(tester, 0), lessThan(0.2));
    await clear(tester);
  });

  testWidgets('changes while asleep are safe', (tester) async {
    Widget tree({required bool visible, bool enabled = true, bool paused = false, int millis = 1500}) => app(
      Offstage(
        offstage: !visible,
        child: Shimmer(
          enabled: enabled,
          paused: paused,
          style: ShimmerStyle(duration: Duration(milliseconds: millis)),
          child: const Text('x'),
        ),
      ),
    );
    await tester.pumpWidget(tree(visible: false));
    await expectAnimating(tester, false, 'hidden');
    await tester.pumpWidget(tree(visible: false, millis: 900));
    await expectAnimating(tester, false, 'hidden, new timing');
    await tester.pumpWidget(tree(visible: false, enabled: false));
    await expectAnimating(tester, false, 'hidden, off');
    expect(SleepingShimmers.debugCount, 0);
    await tester.pumpWidget(tree(visible: false, paused: true));
    await tester.pumpWidget(tree(visible: true, paused: true));
    await expectAnimating(tester, false, 'visible, paused');
    await tester.pumpWidget(tree(visible: true));
    await expectAnimating(tester, true, 'visible');
    await clear(tester);
  });
}
