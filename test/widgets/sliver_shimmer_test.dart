import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/rendering/render_sliver_shimmer.dart';
import 'package:shimmer_kit/src/skeleton/skeleton.dart';
import 'package:shimmer_kit/src/skeleton/skeleton_scanner.dart';

class Row1 extends StatefulWidget {
  const Row1(this.index, {super.key});
  final int index;
  static int created = 0;
  @override
  State<Row1> createState() => _Row1State();
}

class _Row1State extends State<Row1> {
  @override
  void initState() {
    super.initState();
    Row1.created++;
  }

  @override
  Widget build(BuildContext context) => SizedBox(height: 100, width: 100, child: Text('row ${widget.index}'));
}

Widget app(
  List<Widget> slivers, {
  ScrollController? controller,
  Axis axis = Axis.vertical,
  bool reverse = false,
  bool shrinkWrap = false,
}) => Directionality(
  textDirection: TextDirection.ltr,
  child: CustomScrollView(
    controller: controller,
    scrollDirection: axis,
    reverse: reverse,
    shrinkWrap: shrinkWrap,
    slivers: slivers,
  ),
);

Widget rows({int count = 100}) => SliverList.builder(itemCount: count, itemBuilder: (_, i) => Row1(i));

Skeleton scan(WidgetTester tester) {
  final element = tester.element(find.byType(RawSliverShimmer));
  return scanSkeleton(element, space: element.renderObject!);
}

void main() {
  final render = find.byType(RawSliverShimmer);

  testWidgets('scans only rows on screen, wherever the list is', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(app([SliverShimmer(sliver: rows())], controller: controller));
    // The screen is 600 high. More rows than that are laid out ahead of time.
    expect(scan(tester).bones, hasLength(6));
    expect(find.byType(Row1, skipOffstage: false).evaluate().length, greaterThan(6));
    controller.jumpTo(3050);
    await tester.pump();
    final bones = scan(tester).bones.toList();
    expect(bones, hasLength(7));
    expect(bones[1].shape.bounds.top, inInclusiveRange(50, 60));
  });

  testWidgets('scrolls by hand while loading, and blocks taps', (tester) async {
    var taps = 0;
    final controller = ScrollController();
    addTearDown(controller.dispose);
    await tester.pumpWidget(
      app([
        SliverShimmer(
          sliver: SliverList.builder(
            itemCount: 50,
            itemBuilder: (_, i) => GestureDetector(onTap: () => taps++, child: Row1(i)),
          ),
        ),
      ], controller: controller),
    );
    await tester.tapAt(const Offset(50, 50));
    await tester.dragFrom(const Offset(50, 400), const Offset(0, -200));
    expect((taps, controller.offset > 100), (0, true));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('kept content can be tapped in every scroll direction', (tester) async {
    for (final axis in Axis.values) {
      for (final reverse in [false, true]) {
        final tapped = <int>[];
        await tester.pumpWidget(
          app(
            [
              SliverShimmer(
                sliver: SliverList.builder(
                  itemCount: 3,
                  itemBuilder: (_, i) => ShimmerHint.keep(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => tapped.add(i),
                      child: Row1(i),
                    ),
                  ),
                ),
              ),
            ],
            axis: axis,
            reverse: reverse,
          ),
        );
        for (var i = 0; i < 3; i++) {
          final along = 100.0 * i + 50;
          await tester.tapAt(switch ((axis, reverse)) {
            (Axis.vertical, false) => Offset(50, along),
            (Axis.vertical, true) => Offset(50, 600 - along),
            (Axis.horizontal, false) => Offset(along, 50),
            (Axis.horizontal, true) => Offset(800 - along, 50),
          });
        }
        expect(tapped, [0, 1, 2], reason: '$axis reverse: $reverse');
        await tester.pumpWidget(const SizedBox());
      }
    }
  });

  testWidgets('keeps item state and layout when toggled', (tester) async {
    Row1.created = 0;
    Widget tree(bool on) => app([SliverShimmer(enabled: on, sliver: rows(count: 3))]);
    await tester.pumpWidget(tree(true));
    final positions = [for (final e in find.byType(Row1).evaluate()) tester.getRect(find.byWidget(e.widget))];
    await tester.pumpWidget(tree(false));
    expect((Row1.created, SchedulerBinding.instance.transientCallbackCount), (3, 0));
    expect([for (final e in find.byType(Row1).evaluate()) tester.getRect(find.byWidget(e.widget))], positions);
    expect(tester.widget<RawSliverShimmer>(render).config.progress, isNull);
  });

  testWidgets('works beside other slivers, shrink-wrapped, grouped and empty', (tester) async {
    for (final shrinkWrap in [false, true]) {
      await tester.pumpWidget(
        app([
          const SliverToBoxAdapter(child: SizedBox(height: 50)),
          SliverShimmer(
            sliver: SliverMainAxisGroup(
              slivers: [
                SliverPadding(padding: const EdgeInsets.all(8), sliver: rows(count: 2)),
                SliverGrid.count(crossAxisCount: 2, childAspectRatio: 8, children: const [Text('a'), Text('b')]),
              ],
            ),
          ),
          const SliverToBoxAdapter(child: SizedBox(height: 50)),
        ], shrinkWrap: shrinkWrap),
      );
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      expect(scan(tester).bones, hasLength(4));
      expect(scan(tester).bones.first.shape.bounds.topLeft, within(distance: 3, from: const Offset(8, 9)));
      await tester.pumpWidget(app([SliverShimmer(sliver: rows(count: 0))], shrinkWrap: shrinkWrap));
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    }
  });

  testWidgets('announces its label and hides placeholder text', (tester) async {
    final handle = tester.ensureSemantics();
    Widget tree(bool on) =>
        app([SliverShimmer(enabled: on, semanticsLabel: 'Loading articles', sliver: rows(count: 2))]);
    await tester.pumpWidget(tree(true));
    expect(find.bySemanticsLabel('Loading articles'), findsOneWidget);
    expect(find.bySemanticsLabel('row 0'), findsNothing);
    await tester.pumpWidget(tree(false));
    expect(find.bySemanticsLabel('Loading articles'), findsNothing);
    expect(find.bySemanticsLabel('row 0'), findsOneWidget);
    handle.dispose();
  });

  testWidgets('does not repaint its neighbors', (tester) async {
    var paints = 0;
    await tester.pumpWidget(
      app([
        SliverToBoxAdapter(
          child: CustomPaint(painter: _CountingPainter(() => paints++), size: const Size(10, 10)),
        ),
        SliverShimmer(sliver: rows(count: 3)),
      ]),
    );
    final before = paints;
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    expect(paints, before);
    expect(tester.renderObject<RenderSliver>(render).isRepaintBoundary, isTrue);
    await tester.pumpWidget(const SizedBox());
  });
}

class _CountingPainter extends CustomPainter {
  _CountingPainter(this.onPaint);
  final VoidCallback onPaint;
  @override
  void paint(Canvas canvas, Size size) => onPaint();
  @override
  bool shouldRepaint(_CountingPainter oldDelegate) => false;
}
