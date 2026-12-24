import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/rendering/render_shimmer.dart';

const base = Color(0xFF101010);
const style = ShimmerStyle(baseColor: base, highlightColor: Color(0xFFF0F0F0));
const frozen = AlwaysStoppedAnimation(0.5);

Widget app(Widget child) => Directionality(
  textDirection: TextDirection.ltr,
  child: Align(alignment: Alignment.topLeft, child: child),
);

RenderShimmer renderShimmer(WidgetTester tester) => tester.renderObject(find.byType(RawShimmer).first);

/// Reads pixels of a 100x100 white area holding [child].
Future<Color Function(int x, int y)> pixels(WidgetTester tester, Widget child) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    app(
      RepaintBoundary(
        key: key,
        child: ColoredBox(
          color: const Color(0xFFFFFFFF),
          child: SizedBox(
            width: 100,
            height: 100,
            child: Align(alignment: Alignment.topLeft, child: child),
          ),
        ),
      ),
    ),
  );
  return read(tester, key);
}

Future<Color Function(int x, int y)> read(WidgetTester tester, GlobalKey key) async {
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final data = (await tester.runAsync<ByteData?>(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data;
  }))!;
  return (int x, int y) {
    final i = (y * 100 + x) * 4;
    return Color.fromARGB(data.getUint8(i + 3), data.getUint8(i), data.getUint8(i + 1), data.getUint8(i + 2));
  };
}

class Counter extends StatefulWidget {
  const Counter({super.key});
  @override
  State<Counter> createState() => CounterState();
}

class CounterState extends State<Counter> {
  static int created = 0;
  int count = 0;
  @override
  void initState() {
    super.initState();
    created++;
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
    behavior: HitTestBehavior.opaque,
    onTap: () => setState(() => count++),
    child: SizedBox(width: 80, height: 20, child: Text('$count')),
  );
}

class PaintCounter extends CustomPainter {
  PaintCounter(this.onPaint);
  final VoidCallback onPaint;
  @override
  void paint(Canvas canvas, Size size) {
    onPaint();
    canvas.drawRect(Offset.zero & size, Paint());
  }

  @override
  bool shouldRepaint(PaintCounter oldDelegate) => false;
}

void main() {
  group('drawing', () {
    testWidgets('bones take the gradient, surfaces keep their color', (tester) async {
      final at = await pixels(
        tester,
        Shimmer(
          style: style,
          animation: frozen,
          child: Container(
            width: 100,
            height: 60,
            color: const Color(0xFF00FF00),
            alignment: Alignment.center,
            child: Container(width: 100, height: 20, color: const Color(0xFFFF0000)),
          ),
        ),
      );
      expect(at(50, 5), const Color(0xFF00FF00));
      expect(at(50, 30).r, greaterThan(0.85), reason: 'highlight in the middle');
      expect(at(6, 30).r, lessThan(0.15), reason: 'base at the edge');
      expect(at(50, 80), const Color(0xFFFFFFFF), reason: 'nothing outside');
    });
    testWidgets('position in the parent does not matter', (tester) async {
      final at = await pixels(
        tester,
        Padding(
          padding: const EdgeInsets.only(left: 50, top: 50),
          child: Shimmer(
            style: style,
            animation: frozen,
            child: Container(width: 50, height: 50, color: base),
          ),
        ),
      );
      expect(at(75, 75).r, greaterThan(0.85));
      expect(at(25, 25), const Color(0xFFFFFFFF));
    });
    testWidgets('kept content is real, in place and tappable', (tester) async {
      var taps = 0;
      final at = await pixels(
        tester,
        Shimmer(
          style: style,
          animation: frozen,
          child: Column(
            children: [
              Container(width: 100, height: 20, color: base),
              ShimmerHint.keep(
                child: GestureDetector(
                  onTap: () => taps++,
                  child: Container(width: 100, height: 20, color: const Color(0xFF0000FF)),
                ),
              ),
              Container(width: 100, height: 20, color: base),
            ],
          ),
        ),
      );
      expect(at(50, 30), const Color(0xFF0000FF));
      expect(at(50, 10).r, greaterThan(0.85));
      expect(at(50, 50).r, greaterThan(0.85), reason: 'drawing continues after kept content');
      await tester.tapAt(const Offset(50, 30));
      expect(taps, 1);
    });
    testWidgets('mask recolors pixels and leaves gaps', (tester) async {
      final at = await pixels(
        tester,
        Shimmer.mask(
          style: style,
          animation: frozen,
          child: SizedBox(
            width: 100,
            height: 40,
            child: Align(
              alignment: Alignment.topCenter,
              child: Container(width: 20, height: 20, color: const Color(0xFFFF0000)),
            ),
          ),
        ),
      );
      expect(at(50, 10).r, greaterThan(0.85));
      expect(at(50, 10).g, greaterThan(0.85));
      expect(at(50, 30), const Color(0xFFFFFFFF));
    });
    testWidgets('off paints the child', (tester) async {
      final at = await pixels(
        tester,
        Shimmer(enabled: false, child: Container(width: 50, height: 50, color: const Color(0xFFFF0000))),
      );
      expect(at(25, 25), const Color(0xFFFF0000));
    });
  });

  group('layout and state', () {
    testWidgets('size matches the child in every mode', (tester) async {
      const child = SizedBox(width: 73, child: Text('some words here'));
      Size? expected;
      for (final widget in const [
        Shimmer(enabled: false, child: child),
        Shimmer(child: child),
        Shimmer.mask(child: child),
      ]) {
        await tester.pumpWidget(app(widget));
        expected ??= tester.getSize(find.byType(Shimmer));
        expect(tester.getSize(find.byType(Shimmer)), expected);
      }
    });
    testWidgets('toggling keeps state and repaints the real child', (tester) async {
      CounterState.created = 0;
      for (final on in [false, true, false, true, false]) {
        await tester.pumpWidget(app(Shimmer(enabled: on, child: const Counter())));
        await tester.pump(const Duration(milliseconds: 100));
      }
      expect(CounterState.created, 1);
      await tester.tap(find.byType(Counter));
      await tester.pump();
      expect(find.text('1'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
    testWidgets('survives moving in the tree', (tester) async {
      final key = GlobalKey();
      await tester.pumpWidget(app(Shimmer(key: key, child: const Counter())));
      await tester.pumpWidget(
        app(
          Padding(
            padding: const EdgeInsets.all(8),
            child: Shimmer(key: key, child: const Counter()),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      expect(tester.takeException(), isNull);
    });
  });

  group('input and semantics', () {
    testWidgets('taps are blocked unless allowed', (tester) async {
      Future<int> tapWith({required bool ignore}) async {
        await tester.pumpWidget(app(Shimmer(key: UniqueKey(), ignorePointer: ignore, child: const Counter())));
        await tester.tapAt(const Offset(10, 10));
        return tester.state<CounterState>(find.byType(Counter)).count;
      }

      expect(await tapWith(ignore: true), 0);
      expect(await tapWith(ignore: false), 1);
    });
    testWidgets('focus is blocked while loading', (tester) async {
      final node = FocusNode();
      addTearDown(node.dispose);
      Widget tree(bool on) => app(
        Shimmer(
          enabled: on,
          child: Focus(focusNode: node, child: const Text('x')),
        ),
      );
      await tester.pumpWidget(tree(true));
      node.requestFocus();
      await tester.pump();
      expect(node.hasFocus, isFalse);
      await tester.pumpWidget(tree(false));
      node.requestFocus();
      await tester.pump();
      expect(node.hasFocus, isTrue);
    });
    testWidgets('screen readers get the label, then the content', (tester) async {
      final handle = tester.ensureSemantics();
      Widget tree(bool on) => app(Shimmer(enabled: on, semanticsLabel: 'Loading', child: const Text('Secret')));
      await tester.pumpWidget(tree(true));
      expect(find.bySemanticsLabel('Loading'), findsOneWidget);
      expect(find.bySemanticsLabel('Secret'), findsNothing);
      await tester.pumpWidget(tree(false));
      expect(find.bySemanticsLabel('Loading'), findsNothing);
      expect(find.bySemanticsLabel('Secret'), findsOneWidget);
      handle.dispose();
    });
    testWidgets('kept content stays readable', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(
        app(
          const Shimmer(
            child: Column(
              children: [
                Text('Secret'),
                ShimmerHint.keep(child: Text('Logo')),
              ],
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 16));
      expect(find.bySemanticsLabel('Secret'), findsNothing);
      expect(find.bySemanticsLabel('Logo'), findsOneWidget);
      expect(tester.takeException(), isNull);
      handle.dispose();
    });
  });

  group('efficiency', () {
    testWidgets('off schedules no frames', (tester) async {
      await tester.pumpWidget(app(const Shimmer(enabled: false, child: Text('x'))));
      expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);
      await tester.pumpWidget(app(const Shimmer(child: Text('x'))));
      expect(SchedulerBinding.instance.hasScheduledFrame, isTrue);
      await tester.pumpWidget(app(const Shimmer(enabled: false, child: Text('x'))));
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
    });
    testWidgets('reduced motion holds still', (tester) async {
      await tester.pumpWidget(
        MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: app(const Shimmer(child: Text('x'))),
        ),
      );
      expect(SchedulerBinding.instance.transientCallbackCount, 0);
    });
    testWidgets('ticks neither build, scan nor paint the child or its neighbors', (tester) async {
      var builds = 0, childPaints = 0, neighborPaints = 0;
      await tester.pumpWidget(
        app(
          Column(
            children: [
              CustomPaint(size: const Size(20, 20), painter: PaintCounter(() => neighborPaints++)),
              Shimmer(
                child: Builder(
                  builder: (_) {
                    builds++;
                    return CustomPaint(size: const Size(20, 20), painter: PaintCounter(() => childPaints++));
                  },
                ),
              ),
            ],
          ),
        ),
      );
      final scans = renderShimmer(tester).debugScanCount;
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect((builds, childPaints, neighborPaints), (1, 0, 1));
      expect(renderShimmer(tester).debugScanCount, scans);
    });
    testWidgets('mask ticks do not repaint the child', (tester) async {
      var paints = 0;
      await tester.pumpWidget(
        app(
          Shimmer.mask(
            child: CustomPaint(size: const Size(20, 20), painter: PaintCounter(() => paints++)),
          ),
        ),
      );
      for (var i = 0; i < 30; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(paints, 1);
    });
  });

  group('changes below', () {
    testWidgets('an unannounced change is picked up on the next sweep', (tester) async {
      final text = ValueNotifier('a');
      addTearDown(text.dispose);
      await tester.pumpWidget(
        app(
          Shimmer(
            child: SizedBox(
              width: 300,
              height: 40,
              child: RepaintBoundary(
                child: ValueListenableBuilder(valueListenable: text, builder: (_, value, _) => Text(value)),
              ),
            ),
          ),
        ),
      );
      final scans = renderShimmer(tester).debugScanCount;
      text.value = 'a longer text';
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 1300));
      await tester.pump(const Duration(milliseconds: 200));
      expect(renderShimmer(tester).debugScanCount, greaterThan(scans));
    });
    testWidgets('scrolling inside moves the bones', (tester) async {
      final controller = ScrollController();
      addTearDown(controller.dispose);
      await tester.pumpWidget(
        app(
          SizedBox(
            height: 100,
            child: Shimmer(
              ignorePointer: false,
              child: ListView.builder(controller: controller, itemExtent: 30, itemBuilder: (_, i) => Text('$i')),
            ),
          ),
        ),
      );
      final scans = renderShimmer(tester).debugScanCount;
      controller.jumpTo(10);
      await tester.pump();
      expect(renderShimmer(tester).debugScanCount, greaterThan(scans));
    });
  });

  testWidgets('an inner shimmer follows the outer one', (tester) async {
    await tester.pumpWidget(app(const Shimmer(child: Shimmer(child: Text('x')))));
    expect(SchedulerBinding.instance.transientCallbackCount, 1);
    expect(tester.renderObject<RenderShimmer>(find.byType(RawShimmer).last).mode, ShimmerMode.off);
  });

  testWidgets('light and dark are inferred in Material and Cupertino', (tester) async {
    for (final dark in [false, true]) {
      final brightness = dark ? Brightness.dark : Brightness.light;
      const child = Shimmer(child: Text('x'));
      for (final widget in [
        MaterialApp(
          key: UniqueKey(),
          theme: ThemeData(brightness: brightness),
          home: const Scaffold(body: child),
        ),
        CupertinoApp(
          key: UniqueKey(),
          theme: CupertinoThemeData(brightness: brightness),
          home: const CupertinoPageScaffold(child: child),
        ),
      ]) {
        await tester.pumpWidget(widget);
        expect(renderShimmer(tester).style.colors.first.computeLuminance() < 0.2, dark);
      }
    }
  });
}
