import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/rendering/render_bone.dart';
import 'package:shimmer_kit/src/rendering/render_shimmer.dart';
import 'package:shimmer_kit/src/skeleton/skeleton.dart';
import 'package:shimmer_kit/src/skeleton/skeleton_scanner.dart';

const red = Color(0xFFFF0000);

Widget app(Widget child, {TextDirection direction = TextDirection.ltr, bool still = false, double scale = 1}) =>
    MediaQuery(
      data: MediaQueryData(disableAnimations: still, textScaler: TextScaler.linear(scale)),
      child: Directionality(
        textDirection: direction,
        child: Align(alignment: Alignment.topLeft, child: child),
      ),
    );

List<BonePart> bones(WidgetTester tester) {
  final element = tester.element(find.byType(RawShimmer).first);
  return scanSkeleton(element, space: element.renderObject! as RenderBox).bones.toList();
}

void main() {
  group('ShimmerBox', () {
    testWidgets('sizes, corners and shapes reach the skeleton', (tester) async {
      await tester.pumpWidget(
        app(
          const Shimmer(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ShimmerBox(width: 50, height: 20),
                ShimmerBox(width: 50, height: 20, borderRadius: BorderRadius.all(Radius.circular(9))),
                ShimmerBox.circle(size: 30),
                ShimmerBox.shape(width: 60, height: 20, shape: StadiumBorder()),
              ],
            ),
          ),
        ),
      );
      final found = bones(tester);
      expect(
        [for (final b in found) b.shape.bounds.size],
        const [Size(50, 20), Size(50, 20), Size(30, 30), Size(60, 20)],
      );
      expect((found[0].shape.rrect!.tlRadiusX, found[1].shape.rrect!.tlRadiusX), (4, 9));
      expect(found[2].shape.toPath().contains(found[2].shape.bounds.topLeft + const Offset(1, 1)), isFalse);
    });
    testWidgets('fills bounded space', (tester) async {
      await tester.pumpWidget(app(const SizedBox(width: 80, height: 30, child: ShimmerBox())));
      expect(tester.getSize(find.byType(RawBone)), const Size(80, 30));
    });
    testWidgets('explains a missing size', (tester) async {
      for (final (widget, hint) in [
        (const Row(children: [ShimmerBox(height: 10)]), 'Expanded'),
        (const Column(children: [ShimmerBox(width: 10)]), 'Set a height'),
      ]) {
        await tester.pumpWidget(app(widget));
        expect(tester.takeException().toString(), contains(hint));
        await tester.pumpWidget(const SizedBox());
      }
    });
    testWidgets('animates alone, and joins a shimmer without adding another', (tester) async {
      await tester.pumpWidget(app(const ShimmerBox.circle(size: 10)));
      expect(find.byType(RawShimmer), findsOneWidget);
      expect(SchedulerBinding.instance.transientCallbackCount, 1);
      for (final parent in <Widget Function(Widget)>[
        (child) => Shimmer(child: child),
        (child) => Shimmer.mask(child: child),
        (child) => Shimmer(enabled: false, child: child),
      ]) {
        await tester.pumpWidget(app(parent(const ShimmerBox.circle(size: 10))));
        expect(find.byType(RawShimmer), findsOneWidget);
      }
      await tester.pumpWidget(app(const Shimmer(child: ShimmerHint.keep(child: ShimmerBox.circle(size: 10)))));
      expect(find.byType(RawShimmer), findsNWidgets(2));
    });
    testWidgets('has its own colors inside a shimmer', (tester) async {
      await tester.pumpWidget(
        app(
          const Shimmer(
            child: Row(
              children: [
                ShimmerBox.circle(size: 10),
                ShimmerBox.circle(size: 10, style: ShimmerStyle(baseColor: red)),
              ],
            ),
          ),
          still: true,
        ),
      );
      expect(
        find.byType(RawShimmer),
        paints
          ..path()
          ..path(color: red),
      );
    });
    testWidgets('a change shows at once, even in a still skeleton', (tester) async {
      // Rebuilds only the box, so the shimmer itself is not updated.
      late StateSetter set;
      var color = red;
      await tester.pumpWidget(
        app(
          Shimmer(
            child: StatefulBuilder(
              builder: (_, setState) {
                set = setState;
                return ShimmerBox(width: 9, height: 9, style: ShimmerStyle(baseColor: color));
              },
            ),
          ),
          still: true,
        ),
      );
      expect(find.byType(RawShimmer), paints..rrect(color: red));
      set(() => color = Colors.green.shade500);
      await tester.pump();
      expect(find.byType(RawShimmer), paints..rrect(color: Colors.green.shade500));
    });
  });

  group('ShimmerText', () {
    testWidgets('is exactly as tall as the text it replaces', (tester) async {
      const styles = [
        TextStyle(fontSize: 16),
        TextStyle(fontSize: 22, height: 1.6),
        TextStyle(fontSize: 13, fontWeight: FontWeight.w700),
      ];
      for (final textStyle in styles) {
        for (final scale in [1.0, 1.7]) {
          for (final lines in [1, 3]) {
            await tester.pumpWidget(
              app(
                Column(
                  children: [
                    Text(List.filled(lines, 'x').join('\n'), style: textStyle),
                    ShimmerText(lines: lines, width: 50, textStyle: textStyle),
                  ],
                ),
                scale: scale,
              ),
            );
            expect(
              tester.getSize(find.byType(RawBone)).height,
              tester.getSize(find.byType(Text)).height,
              reason: '$textStyle x$scale, $lines lines',
            );
          }
        }
      }
    });
    testWidgets('follows the ambient text style', (tester) async {
      await tester.pumpWidget(
        app(const DefaultTextStyle(style: TextStyle(fontSize: 40, height: 1), child: ShimmerText(width: 10))),
      );
      expect(tester.getSize(find.byType(RawBone)).height, 40);
    });
    testWidgets('shortens the last of several lines, from the reading side', (tester) async {
      Future<List<Rect>> lines(int count, TextDirection direction) async {
        await tester.pumpWidget(
          app(
            Shimmer(child: ShimmerText(lines: count, width: 100, lastLineFraction: 0.5)),
            direction: direction,
          ),
        );
        return [for (final b in bones(tester)) b.shape.bounds];
      }

      expect((await lines(1, TextDirection.ltr)).single.width, 100);
      final ltr = await lines(3, TextDirection.ltr);
      expect([for (final r in ltr) r.width], [100, 100, 50]);
      expect((ltr.last.left, ltr.last.right), (0, 50));
      final rtl = await lines(3, TextDirection.rtl);
      expect((rtl.last.left, rtl.last.right), (50, 100));
    });
    testWidgets('rejects invalid values', (tester) async {
      expect(() => ShimmerText(lines: 0), throwsAssertionError);
      expect(() => ShimmerText(lastLineFraction: 0), throwsAssertionError);
    });
  });
}
