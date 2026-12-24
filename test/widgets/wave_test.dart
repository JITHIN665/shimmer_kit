import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

const style = ShimmerStyle(
  baseColor: Color(0xFF101010),
  highlightColor: Color(0xFFF0F0F0),
  highlightWidth: 0.5,
  angle: 0.3,
);

/// Pixels of a 200 by 120 area holding [child].
Future<Uint8List> shoot(WidgetTester tester, Widget child, {TextDirection direction = TextDirection.ltr}) async {
  final key = GlobalKey();
  await tester.pumpWidget(
    Directionality(
      textDirection: direction,
      child: Align(
        alignment: Alignment.topLeft,
        child: RepaintBoundary(
          key: key,
          child: SizedBox(width: 200, height: 120, child: child),
        ),
      ),
    ),
  );
  final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
  final data = await tester.runAsync<ByteData?>(() async {
    final image = await boundary.toImage();
    final data = await image.toByteData();
    image.dispose();
    return data;
  });
  return data!.buffer.asUint8List();
}

int worst(Uint8List a, Uint8List b) {
  var result = 0;
  for (var i = 0; i < a.length; i++) {
    result = math.max(result, (a[i] - b[i]).abs());
  }
  return result;
}

const square = SizedBox.expand(child: ColoredBox(color: Color(0xFFFF0000)));

/// Four tiles, each passed through [wrap].
Widget tiles(Widget Function(Widget) wrap) => Column(
  children: [
    for (var y = 0; y < 2; y++)
      Expanded(
        child: Row(
          children: [
            for (var x = 0; x < 2; x++)
              Expanded(
                child: Padding(padding: const EdgeInsets.all(6), child: wrap(square)),
              ),
          ],
        ),
      ),
  ],
);

Widget theme(Widget child, {double at = 0.4, bool? wave}) =>
    ShimmerTheme(style: style, animation: AlwaysStoppedAnimation(at), wave: wave, child: child);

void main() {
  testWidgets('separate shimmers look like one shimmer around them', (tester) async {
    for (final direction in TextDirection.values) {
      for (final at in [0.2, 0.5, 0.8]) {
        final one = await shoot(
          tester,
          theme(Shimmer(child: tiles((t) => t)), at: at),
          direction: direction,
        );
        final many = await shoot(
          tester,
          theme(tiles((t) => Shimmer(child: t)), at: at, wave: true),
          direction: direction,
        );
        final apart = await shoot(
          tester,
          theme(tiles((t) => Shimmer(child: t)), at: at),
          direction: direction,
        );
        expect(worst(one, many), lessThanOrEqualTo(1), reason: '$direction at $at');
        expect(worst(one, apart), greaterThan(20), reason: 'the comparison must be able to fail');
      }
    }
  });
  testWidgets('works for masks', (tester) async {
    final one = await shoot(tester, theme(Shimmer.mask(child: tiles((t) => t))));
    final many = await shoot(tester, theme(tiles((t) => Shimmer.mask(child: t)), wave: true));
    expect(worst(one, many), lessThanOrEqualTo(1));
  });
  testWidgets('works through a transform', (tester) async {
    Widget scaled(Widget child) => Transform.scale(scale: 0.5, child: child);
    final one = await shoot(tester, theme(Shimmer(child: scaled(square))));
    final outside = await shoot(tester, theme(scaled(const Shimmer(child: square)), wave: true));
    expect(worst(one, outside), lessThanOrEqualTo(1));
  });
  testWidgets('an inner theme keeps the wave, or turns it off', (tester) async {
    Widget nested(bool? inner) => theme(
      ShimmerTheme(
        wave: inner,
        child: tiles((t) => Shimmer(child: t)),
      ),
      wave: true,
    );
    final wave = await shoot(tester, theme(tiles((t) => Shimmer(child: t)), wave: true));
    final apart = await shoot(tester, theme(tiles((t) => Shimmer(child: t))));
    expect(worst(await shoot(tester, nested(null)), wave), 0);
    expect(worst(await shoot(tester, nested(false)), apart), 0);
  });
  testWidgets('stays in place while content scrolls', (tester) async {
    final controller = ScrollController();
    addTearDown(controller.dispose);
    Widget list() => theme(
      ListView(
        controller: controller,
        children: [for (var i = 0; i < 20; i++) const SizedBox(height: 40, child: Shimmer(child: square))],
      ),
      wave: true,
    );
    final before = await shoot(tester, list());
    controller.jumpTo(80);
    await tester.pump();
    // Rows are alike, so a sweep fixed to the list looks exactly the same.
    final after = await shoot(tester, list());
    expect(worst(before, after), lessThanOrEqualTo(1));
  });
  testWidgets('can sit between slivers', (tester) async {
    await shoot(
      tester,
      CustomScrollView(
        slivers: [
          theme(
            SliverList.list(
              children: const [SizedBox(height: 40, child: Shimmer(child: square))],
            ),
            wave: true,
          ),
        ],
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
