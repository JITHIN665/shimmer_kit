// Guards against wasted work by counting it. Timing depends on the machine, so
// it is measured by the app in benchmark/ instead.
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/rendering/render_shimmer.dart';

class Work {
  int builds = 0, layouts = 0, paints = 0;
  @override
  String toString() => 'builds $builds, layouts $layouts, paints $paints';
}

/// Counts the work done on it.
class Probe extends StatelessWidget {
  const Probe(this.work, {super.key, this.child});
  final Work work;
  final Widget? child;
  @override
  Widget build(BuildContext context) {
    work.builds++;
    return _RenderProbeWidget(work, child ?? const SizedBox(width: 20, height: 20, child: Text('x')));
  }
}

class _RenderProbeWidget extends SingleChildRenderObjectWidget {
  const _RenderProbeWidget(this.work, Widget child) : super(child: child);
  final Work work;
  @override
  RenderObject createRenderObject(BuildContext context) => _RenderProbe(work);
}

class _RenderProbe extends RenderProxyBox {
  _RenderProbe(this.work);
  final Work work;
  @override
  void performLayout() {
    work.layouts++;
    super.performLayout();
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    work.paints++;
    super.paint(context, offset);
  }
}

Widget app(Widget child) => Directionality(textDirection: TextDirection.ltr, child: child);

int scans(WidgetTester tester) => tester
    .renderObjectList<RenderShimmer>(find.byType(RawShimmer, skipOffstage: false))
    .fold(0, (sum, shimmer) => sum + shimmer.debugScanCount);

void main() {
  testWidgets('a hundred shimmers: one ticker, no builds, layouts or paints of content', (tester) async {
    for (final mask in [false, true]) {
      final work = Work();
      Widget wrap(Widget child) => mask ? Shimmer.mask(child: child) : Shimmer(child: child);
      await tester.pumpWidget(app(Wrap(children: [for (var i = 0; i < 100; i++) wrap(Probe(work))])));
      final before = '$work';
      // Less than one sweep.
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
        expect(SchedulerBinding.instance.transientCallbackCount, 1);
      }
      expect('$work', before);
      if (!mask) expect(scans(tester), 100, reason: 'one scan each');
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('a disabled shimmer does nothing', (tester) async {
    await tester.pumpWidget(app(const Shimmer(enabled: false, child: Text('x'))));
    expect((scans(tester), SchedulerBinding.instance.transientCallbackCount), (0, 0));
    expect(tester.binding.hasScheduledFrame, isFalse);
    expect(tester.renderObject(find.byType(RawShimmer)).isRepaintBoundary, isFalse);
  });

  testWidgets('scrolling does not rescan items that have their own shimmer', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        ListView.builder(
          controller: controller,
          itemCount: 1000,
          itemExtent: 100,
          itemBuilder: (_, i) => Shimmer(child: Text('$i')),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 16));
    final before = scans(tester);
    // Less than one item, so nothing new comes into view but the seventh.
    for (var offset = 5.0; offset <= 90; offset += 5) {
      controller.jumpTo(offset);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(scans(tester) - before, 1);
    expect(find.byType(RawShimmer, skipOffstage: false).evaluate().length, lessThan(15));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('scrolling inside one shimmer scans at most once per frame', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app(
        Shimmer(
          child: ListView.builder(controller: controller, itemCount: 1000, itemBuilder: (_, i) => Text('$i')),
        ),
      ),
    );
    final before = scans(tester);
    for (var i = 1; i <= 10; i++) {
      controller.jumpTo(i * 30);
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(scans(tester) - before, lessThanOrEqualTo(10));
    await tester.pumpWidget(const SizedBox());
  });
}
