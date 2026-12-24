import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

const red = Color(0xFFFF0000), green = Color(0xFF00FF00), blue = Color(0xFF0000FF), white = Color(0xFFFFFFFF);
const thirds = LinearGradient(colors: [red, red, green, green, blue, blue], stops: [0, 0.33, 0.34, 0.66, 0.67, 1]);
const solid = ShimmerBox(width: 100, height: 100, borderRadius: BorderRadius.zero);

/// Reads pixels of a white 100x100 area holding [child].
Future<Color Function(int x, int y)> pixels(
  WidgetTester tester,
  Widget child, {
  TextDirection direction = TextDirection.ltr,
}) async {
  const key = GlobalObjectKey('pixels');
  await tester.pumpWidget(
    Directionality(
      textDirection: direction,
      child: Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(
          key: key,
          child: ColoredBox(
            color: white,
            child: SizedBox.square(
              dimension: 100,
              child: Align(alignment: Alignment.topLeft, child: child),
            ),
          ),
        ),
      ),
    ),
  );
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

/// Counts painters that are still in use.
class CountedDecoration extends Decoration {
  const CountedDecoration();
  static int alive = 0;
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _CountedPainter();
}

class _CountedPainter extends BoxPainter {
  _CountedPainter() {
    CountedDecoration.alive++;
  }
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {}
  @override
  void dispose() {
    CountedDecoration.alive--;
    super.dispose();
  }
}

void main() {
  group('custom gradients', () {
    const middle = AlwaysStoppedAnimation(0.5);

    testWidgets('colors and stops land where they should, in both reading directions', (tester) async {
      const shimmer = Shimmer(
        style: ShimmerStyle(gradient: thirds),
        animation: middle,
        child: solid,
      );
      var at = await pixels(tester, shimmer);
      expect([at(10, 50), at(50, 50), at(90, 50)], [red, green, blue]);
      at = await pixels(tester, shimmer, direction: TextDirection.rtl);
      expect([at(10, 50), at(50, 50), at(90, 50)], [blue, green, red]);
    });
    testWidgets('follow the direction', (tester) async {
      for (final (direction, colors) in [
        (ShimmerDirection.endToStart, [blue, red, green, green]),
        (ShimmerDirection.topToBottom, [green, green, red, blue]),
        (ShimmerDirection.bottomToTop, [green, green, blue, red]),
      ]) {
        final at = await pixels(
          tester,
          Shimmer(
            style: ShimmerStyle(gradient: thirds, direction: direction),
            animation: middle,
            child: solid,
          ),
        );
        expect([at(10, 50), at(90, 50), at(50, 10), at(50, 90)], colors, reason: '$direction');
      }
    });
    testWidgets('work for a mask, and for one bone alone', (tester) async {
      for (final widget in const [
        Shimmer.mask(
          style: ShimmerStyle(gradient: thirds),
          animation: middle,
          child: ColoredBox(color: white, child: SizedBox.square(dimension: 100)),
        ),
        Shimmer(
          animation: middle,
          child: ShimmerBox(width: 100, height: 100, style: ShimmerStyle(gradient: thirds)),
        ),
        ShimmerTheme(
          animation: middle,
          child: ShimmerBox(width: 100, height: 100, style: ShimmerStyle(gradient: thirds)),
        ),
      ]) {
        final at = await pixels(tester, widget);
        expect([at(10, 50), at(50, 50), at(90, 50)], [red, green, blue], reason: '$widget');
      }
    });
    testWidgets('a still mask takes the first color', (tester) async {
      final at = await pixels(
        tester,
        const Shimmer.mask(
          style: ShimmerStyle(gradient: thirds, duration: Duration.zero),
          child: ColoredBox(color: white, child: SizedBox.square(dimension: 60)),
        ),
      );
      expect([at(5, 30), at(55, 30), at(80, 30)], [red, red, white]);
    });
  });

  group('kept content', () {
    testWidgets('is painted and tapped where it is, when rotated and scaled', (tester) async {
      var taps = 0;
      final at = await pixels(
        tester,
        Shimmer(
          child: Transform.rotate(
            angle: math.pi / 2,
            child: SizedBox(
              width: 100,
              height: 100,
              child: Align(
                alignment: Alignment.topLeft,
                child: ShimmerHint.keep(
                  child: GestureDetector(
                    onTap: () => taps++,
                    child: const ColoredBox(color: blue, child: SizedBox(width: 60, height: 20)),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      // A quarter turn moves the top left corner to the top right.
      expect([at(90, 30), at(30, 10)], [blue, white]);
      await tester.tapAt(const Offset(90, 30));
      expect(taps, 1);
      await tester.tapAt(const Offset(30, 10));
      expect(taps, 1);
    });
    testWidgets('can grow while a still skeleton shows, and moves what is below', (tester) async {
      late StateSetter set;
      var height = 20.0, taps = 0;
      // A fixed size, so that the shimmer itself need not lay out again.
      final shimmer = SizedBox.square(
        dimension: 100,
        child: Shimmer(
          style: const ShimmerStyle(duration: Duration.zero, baseColor: red),
          child: Column(
            children: [
              ShimmerHint.keep(
                child: StatefulBuilder(
                  builder: (_, setState) {
                    set = setState;
                    return SizedBox(width: 100, height: height);
                  },
                ),
              ),
              const ShimmerBox(width: 100, height: 20, borderRadius: BorderRadius.zero),
              ShimmerHint.keep(
                child: GestureDetector(
                  onTap: () => taps++,
                  child: const ColoredBox(color: blue, child: SizedBox(width: 100, height: 20)),
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      );
      var at = await pixels(tester, shimmer);
      expect([at(50, 30), at(50, 50), at(50, 70)], [red, blue, white]);
      set(() => height = 40);
      at = await pixels(tester, shimmer);
      expect([at(50, 30), at(50, 50), at(50, 70)], [white, red, blue]);
      await tester.tapAt(const Offset(50, 50));
      expect(taps, 0);
      await tester.tapAt(const Offset(50, 70));
      expect(taps, 1);
    });
    testWidgets('keeps the clip around it, for painting and tapping', (tester) async {
      var taps = 0;
      final at = await pixels(
        tester,
        Shimmer(
          child: ClipOval(
            child: ShimmerHint.keep(
              child: GestureDetector(
                onTap: () => taps++,
                child: const ColoredBox(color: blue, child: SizedBox.square(dimension: 100)),
              ),
            ),
          ),
        ),
      );
      expect([at(50, 50), at(4, 4)], [blue, white]);
      await tester.tapAt(const Offset(4, 4));
      expect(taps, 0);
      await tester.tapAt(const Offset(50, 50));
      expect(taps, 1);
    });
  });

  group('after loading, nothing is lost', () {
    const square = ColoredBox(color: blue, child: SizedBox.square(dimension: 60));
    Future<Color Function(int, int)> after(WidgetTester tester, Widget child) async {
      for (final loading in [false, true]) {
        await pixels(tester, Shimmer(enabled: loading, child: child));
      }
      return pixels(tester, Shimmer(enabled: false, child: child));
    }

    testWidgets('kept content below other layers', (tester) async {
      for (final wrap in <Widget Function(Widget)>[
        (child) => Opacity(opacity: 0.999, child: child),
        (child) => RepaintBoundary(child: RepaintBoundary(child: child)),
        (child) => ListView(children: [child]),
      ]) {
        final child = wrap(
          const Align(
            alignment: Alignment.topLeft,
            child: ShimmerHint.keep(child: square),
          ),
        );
        final at = await after(tester, child);
        expect(at(30, 30).b, greaterThan(0.99), reason: '$child');
        expect(at(30, 30).r, lessThan(0.01), reason: '$child');
        await tester.pumpWidget(const SizedBox());
      }
    });
    testWidgets('the shape around an inner shimmer that is still loading', (tester) async {
      final at = await after(
        tester,
        const ClipOval(
          child: Shimmer(
            style: ShimmerStyle(baseColor: red, duration: Duration.zero),
            child: ShimmerBox(width: 60, height: 60, borderRadius: BorderRadius.zero),
          ),
        ),
      );
      expect([at(30, 30), at(3, 3)], [red, white]);
    });
  });

  testWidgets('a card is cut to the rounded shape around it', (tester) async {
    final at = await pixels(
      tester,
      const Shimmer(
        child: ClipRRect(
          borderRadius: BorderRadius.all(Radius.circular(30)),
          child: DecoratedBox(
            decoration: BoxDecoration(color: blue),
            child: SizedBox.square(dimension: 100, child: Center(child: ShimmerBox.circle(size: 20))),
          ),
        ),
      ),
    );
    expect([at(3, 3), at(50, 5)], [white, blue]);
  });

  testWidgets('a sliver lets taps through when asked', (tester) async {
    var taps = 0;
    await tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: CustomScrollView(
          slivers: [
            SliverShimmer(
              ignorePointer: false,
              sliver: SliverToBoxAdapter(
                child: GestureDetector(
                  onTap: () => taps++,
                  child: Container(height: 50, color: blue),
                ),
              ),
            ),
          ],
        ),
      ),
    );
    await tester.tapAt(const Offset(20, 20));
    expect(taps, 1);
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('bones answer intrinsic and dry layout questions', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: IntrinsicHeight(
            child: IntrinsicWidth(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [ShimmerBox(width: 30, height: 50), ShimmerBox(width: 20)],
              ),
            ),
          ),
        ),
      ),
    );
    expect(tester.getSize(find.byType(Row)), const Size(50, 50));
    expect(tester.getSize(find.byType(ShimmerBox).last), const Size(20, 50));
    final bone = tester.renderObject<RenderBox>(find.byType(ShimmerBox).first);
    expect(bone.getDryLayout(const BoxConstraints()), const Size(30, 50));
    expect((bone.getMinIntrinsicHeight(9), bone.getMinIntrinsicWidth(9)), (50, 30));
    expect((bone.getMaxIntrinsicHeight(9), bone.getMaxIntrinsicWidth(9)), (50, 30));
    await tester.pumpWidget(const SizedBox());
  });

  testWidgets('changing only the theme reaches everything below', (tester) async {
    Widget tree(ShimmerTheme theme) => theme;
    const child = Shimmer(child: solid);
    var at = await pixels(tester, tree(const ShimmerTheme(animation: AlwaysStoppedAnimation(0), child: child)));
    final before = at(50, 50);
    at = await pixels(tester, tree(const ShimmerTheme(animation: AlwaysStoppedAnimation(0.5), child: child)));
    expect(at(50, 50), isNot(before));
    at = await pixels(
      tester,
      tree(
        const ShimmerTheme(
          animation: AlwaysStoppedAnimation(0),
          style: ShimmerStyle(baseColor: red),
          child: child,
        ),
      ),
    );
    expect(at(50, 50), red);
  });

  testWidgets('decoration painters are released', (tester) async {
    Widget page(int i) => Shimmer(
      key: const ValueKey('same'),
      style: ShimmerStyle(boneRadius: Radius.circular(i.toDouble())),
      child: const DecoratedBox(
        decoration: CountedDecoration(),
        child: SizedBox.square(dimension: 50, child: ShimmerHint.hide(child: ShimmerBox())),
      ),
    );
    CountedDecoration.alive = 0;
    for (var i = 0; i < 3; i++) {
      await tester.pumpWidget(page(i));
      expect(CountedDecoration.alive, 1);
    }
    await tester.pumpWidget(const SizedBox());
    expect(CountedDecoration.alive, 0);
  });

  testWidgets('a wave can be turned on and off alone', (tester) async {
    const child = Align(
      alignment: Alignment.centerRight,
      child: SizedBox(width: 20, child: Shimmer(child: ShimmerBox(height: 20))),
    );
    Widget theme(bool wave) => ShimmerTheme(
      animation: const AlwaysStoppedAnimation(0.5),
      style: const ShimmerStyle(baseColor: red, highlightColor: blue),
      wave: wave,
      child: child,
    );
    // Alone, the highlight is in the middle of the small box. As part of the
    // wave it is in the middle of the page, out of the box's reach.
    for (final wave in [false, true, false]) {
      final at = await pixels(tester, theme(wave));
      expect(at(90, 50).b, wave ? lessThan(0.4) : greaterThan(0.9), reason: 'wave $wave');
    }
  });
}
