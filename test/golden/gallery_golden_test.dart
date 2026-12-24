@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

const _round = BorderRadius.all(Radius.circular(12));
const _photo = SizedBox(
  height: 40,
  width: double.infinity,
  child: ColoredBox(color: Color(0xFF7799BB)),
);

/// Rows, tiles and a grid, sharing one wave.
Widget lists() => ShimmerTheme(
  wave: true,
  child: Column(
    children: [
      Expanded(
        child: Shimmer(
          child: ListView(
            padding: EdgeInsets.zero,
            children: [
              for (var i = 0; i < 4; i++)
                ListTile(
                  leading: const CircleAvatar(),
                  title: Text('Title $i'),
                  subtitle: const Text('Subtitle'),
                  trailing: const Icon(Icons.chevron_right),
                ),
            ],
          ),
        ),
      ),
      Expanded(
        child: CustomScrollView(
          slivers: [
            SliverShimmer(
              sliver: SliverGrid.count(
                crossAxisCount: 3,
                childAspectRatio: 1.3,
                children: [
                  for (var i = 0; i < 6; i++)
                    Card(
                      clipBehavior: Clip.antiAlias,
                      child: Column(children: [_photo, Text('Item $i')]),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    ],
  ),
);

/// One bar for each way to change the sweep, then a mask.
Widget styles() => Column(
  crossAxisAlignment: CrossAxisAlignment.stretch,
  spacing: 8,
  children: [
    for (final style in const [
      ShimmerStyle(),
      ShimmerStyle(highlightWidth: 0.2),
      ShimmerStyle(angle: 0.7),
      ShimmerStyle(direction: ShimmerDirection.endToStart),
      ShimmerStyle(direction: ShimmerDirection.topToBottom),
      ShimmerStyle(baseColor: Color(0xFFFFB74D), highlightColor: Color(0xFFFFF3E0)),
      ShimmerStyle(
        gradient: LinearGradient(colors: [Color(0xFF6A1B9A), Color(0xFF00ACC1), Color(0xFFFFEE58)], stops: [0, 0.7, 1]),
      ),
      ShimmerStyle(boneRadius: Radius.circular(16)),
    ])
      Shimmer(style: style, child: const ShimmerBox(height: 32)),
    const Shimmer.mask(child: Text('Mask', style: TextStyle(fontSize: 32))),
  ],
);

/// Hints, clips and buttons.
Widget hints() => Shimmer(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    spacing: 8,
    children: [
      const ShimmerHint.keep(child: Text('Kept')),
      const ShimmerHint.hide(child: Text('Hidden')),
      const ShimmerHint.merge(borderRadius: _round, child: Text('Merged\ninto one')),
      ShimmerHint.replace(placeholder: const ShimmerBox.circle(size: 32), builder: (_) => const SizedBox()),
      const ClipRRect(borderRadius: _round, child: _photo),
      const PhysicalModel(
        color: Color(0xFFFFFFFF),
        borderRadius: _round,
        clipBehavior: Clip.antiAlias,
        elevation: 4,
        child: _photo,
      ),
      Transform.rotate(angle: 0.1, child: const Text('Rotated text', style: TextStyle(fontSize: 18))),
      Row(
        spacing: 8,
        children: [
          FilledButton(onPressed: () {}, child: const Text('Go')),
          OutlinedButton(onPressed: () {}, child: const Text('Go')),
          TextButton(onPressed: () {}, child: const Text('Go')),
        ],
      ),
    ],
  ),
);

void main() {
  for (final MapEntry(key: name, value: build) in {'lists': lists, 'styles': styles, 'hints': hints}.entries) {
    for (final brightness in Brightness.values) {
      testWidgets('${name}_${brightness.name}', (tester) async {
        tester.view
          ..physicalSize = const Size(360, 420)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: ShimmerTheme(
                animation: const AlwaysStoppedAnimation(0.4),
                child: Padding(padding: const EdgeInsets.all(12), child: build()),
              ),
            ),
          ),
        );
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('images/${name}_${brightness.name}.png'));
      });
    }
  }
}
