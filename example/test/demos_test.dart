import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit_example/main.dart';

/// Scrolls to the end and back, so that everything is laid out and drawn.
Future<void> look(WidgetTester tester) async {
  await tester.pump(const Duration(milliseconds: 100));
  for (final distance in [-600.0, -600.0, 1200.0]) {
    await tester.drag(find.byType(Scaffold), Offset(0, distance), warnIfMissed: false);
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  test('there are fifteen demos', () => expect(demos, hasLength(15)));

  for (final demo in demos) {
    for (final (name, size, scale, direction, brightness) in const [
      ('on a phone', Size(390, 844), 1.0, TextDirection.ltr, Brightness.light),
      ('on a small dark phone, right to left', Size(320, 568), 1.0, TextDirection.rtl, Brightness.dark),
      ('with double text size', Size(360, 700), 2.0, TextDirection.ltr, Brightness.light),
      ('on a wide window', Size(1280, 800), 1.0, TextDirection.ltr, Brightness.light),
    ]) {
      testWidgets('${demo.title} $name', (tester) async {
        tester.view
          ..physicalSize = size
          ..devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
              child: Directionality(textDirection: direction, child: child!),
            ),
            home: Builder(builder: demo.page),
          ),
        );
        await look(tester);
        await tester.tap(find.widgetWithText(SwitchListTile, 'Loading'));
        await look(tester);
        await tester.tap(find.widgetWithText(SwitchListTile, 'Loading'));
        await look(tester);
        await tester.pumpWidget(const SizedBox());
      });
    }
  }

  testWidgets('every demo opens from the home screen', (tester) async {
    await tester.pumpWidget(const ExampleApp());
    for (final demo in demos) {
      await tester.scrollUntilVisible(find.text(demo.title), 100, scrollable: find.byType(Scrollable).first);
      await tester.tap(find.text(demo.title));
      // A shimmer never settles, so give the transition a fixed time.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byWidgetPredicate((widget) => widget is Shimmer || widget is SliverShimmer), findsWidgets);
      await tester.pageBack();
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(HomePage), findsOneWidget);
    }
  });
}
