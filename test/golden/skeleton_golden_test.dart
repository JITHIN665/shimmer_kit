@Tags(['golden'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

/// The same page as real widgets and as hand-placed bones, at a fixed moment.
Widget page(Brightness brightness, TextDirection direction) => MaterialApp(
  debugShowCheckedModeBanner: false,
  theme: ThemeData(brightness: brightness),
  home: Directionality(
    textDirection: direction,
    child: Scaffold(
      body: ShimmerTheme(
        animation: const AlwaysStoppedAnimation(0.4),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Shimmer(
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        const CircleAvatar(child: Text('A')),
                        const SizedBox(width: 12),
                        const Expanded(child: Text('Name\nSecond line')),
                        FilledButton(onPressed: () {}, child: const Text('Go')),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              const Shimmer(
                child: Row(
                  children: [
                    ShimmerBox.circle(size: 40),
                    SizedBox(width: 12),
                    Expanded(child: ShimmerText(lines: 3)),
                    SizedBox(width: 12),
                    ShimmerBox.shape(width: 70, height: 36, shape: StadiumBorder()),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  ),
);

void main() {
  for (final brightness in Brightness.values) {
    for (final direction in TextDirection.values) {
      final name = '${brightness.name}_${direction.name}';
      testWidgets(name, (tester) async {
        tester.view
          ..physicalSize = const Size(360, 200)
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(page(brightness, direction));
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('images/$name.png'));
      });
    }
  }
}
