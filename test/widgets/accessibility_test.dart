import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

int get tickers => SchedulerBinding.instance.transientCallbackCount;

void disposeLater(List<FocusNode> nodes) {
  for (final node in nodes) {
    addTearDown(node.dispose);
  }
}

/// Labels of everything a screen reader can reach, in reading order.
List<String> spoken(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    if (node.attached && node.label.isNotEmpty) node.label,
];

void main() {
  group('reduced motion', () {
    testWidgets('the iOS setting holds still, and can change while loading', (tester) async {
      final dispatcher = tester.platformDispatcher;
      addTearDown(dispatcher.clearAccessibilityFeaturesTestValue);
      dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      await tester.pumpWidget(const MaterialApp(home: Shimmer(child: Text('x'))));
      await tester.pumpAndSettle();
      expect(tickers, 0);
      dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures();
      await tester.pump();
      expect(tickers, 1);
      dispatcher.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(reduceMotion: true);
      await tester.pump();
      expect(tickers, 0);
    });
  });

  group('keyboard', () {
    Widget page({required bool loading, required FocusNode kept, required FocusNode covered, FocusNode? before}) =>
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                TextButton(focusNode: before, onPressed: () {}, child: const Text('before')),
                Shimmer(
                  enabled: loading,
                  child: Column(
                    children: [
                      TextButton(focusNode: covered, onPressed: () {}, child: const Text('covered')),
                      ShimmerHint.keep(child: TextField(focusNode: kept)),
                    ],
                  ),
                ),
                TextButton(onPressed: () {}, child: const Text('after')),
              ],
            ),
          ),
        );

    testWidgets('Tab reaches kept content and skips the rest', (tester) async {
      final kept = FocusNode(), covered = FocusNode(), before = FocusNode();
      disposeLater([kept, covered, before]);
      await tester.pumpWidget(page(loading: true, kept: kept, covered: covered, before: before));
      before.requestFocus();
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pump();
      expect((covered.hasFocus, kept.hasFocus), (false, true));
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('typing in kept content survives loading starting and ending', (tester) async {
      final kept = FocusNode(), covered = FocusNode();
      disposeLater([kept, covered]);
      await tester.pumpWidget(page(loading: false, kept: kept, covered: covered));
      await tester.enterText(find.byType(TextField), 'abc');
      expect(kept.hasFocus, isTrue);
      for (final loading in [true, false, true]) {
        await tester.pumpWidget(page(loading: loading, kept: kept, covered: covered));
        await tester.pump();
        expect(kept.hasPrimaryFocus, isTrue, reason: 'loading: $loading');
      }
      expect(find.text('abc'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    });

    testWidgets('covered content loses focus when loading starts', (tester) async {
      final kept = FocusNode(), covered = FocusNode();
      disposeLater([kept, covered]);
      await tester.pumpWidget(page(loading: false, kept: kept, covered: covered));
      covered.requestFocus();
      await tester.pump();
      expect(covered.hasFocus, isTrue);
      await tester.pumpWidget(page(loading: true, kept: kept, covered: covered));
      await tester.pump();
      expect(covered.hasFocus, isFalse);
      covered.requestFocus();
      await tester.pump();
      expect(covered.hasFocus, isFalse);
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('autofocus works in kept content and nowhere else', (tester) async {
    final kept = FocusNode(), covered = FocusNode();
    disposeLater([kept, covered]);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Shimmer(
            child: Column(
              children: [
                TextField(focusNode: covered, autofocus: true),
                ShimmerHint.keep(child: TextField(focusNode: kept, autofocus: true)),
              ],
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump();
    expect((covered.hasFocus, kept.hasFocus), (false, true));
    await tester.pumpWidget(const SizedBox());
  });

  group('screen readers', () {
    Widget page({required bool loading, String? label, bool keep = true}) => MaterialApp(
      home: Scaffold(
        body: Column(
          children: [
            const Text('Title'),
            Shimmer(
              enabled: loading,
              semanticsLabel: label,
              child: Column(
                children: [
                  const Text('Placeholder name'),
                  if (keep)
                    ShimmerHint.keep(
                      child: TextButton(onPressed: () {}, child: const Text('Cancel')),
                    ),
                ],
              ),
            ),
            const Text('Footer'),
          ],
        ),
      ),
    );

    testWidgets('hear the label and kept content, never placeholder data', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(page(loading: true, label: 'Loading profile'));
      expect(spoken(tester), ['Title', 'Loading profile', 'Cancel', 'Footer']);
      await tester.pumpWidget(page(loading: true));
      expect(spoken(tester), ['Title', 'Cancel', 'Footer']);
      await tester.pumpWidget(page(loading: false, label: 'Loading profile'));
      expect(spoken(tester), ['Title', 'Placeholder name', 'Cancel', 'Footer']);
      handle.dispose();
    });
    testWidgets('follow kept content that comes and goes', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(page(loading: true, keep: false));
      expect(spoken(tester), ['Title', 'Footer']);
      await tester.pumpWidget(page(loading: true));
      expect(spoken(tester), ['Title', 'Cancel', 'Footer']);
      await tester.pumpWidget(page(loading: true, keep: false));
      expect(spoken(tester), ['Title', 'Footer']);
      handle.dispose();
      await tester.pumpWidget(const SizedBox());
    });
    testWidgets('keep hearing kept content inside a card, whatever changes', (tester) async {
      final field = TextEditingController(text: 'first');
      addTearDown(field.dispose);
      late StateSetter setKept;
      late StateSetter setCard;
      var kept = 'Retry', card = 'card';
      final content = StatefulBuilder(
        builder: (_, setState) {
          setCard = setState;
          return Semantics(
            container: true,
            label: card,
            child: Column(
              children: [
                const Text('Placeholder name'),
                ShimmerHint.keep(
                  child: StatefulBuilder(
                    builder: (_, setState) {
                      setKept = setState;
                      return Text(kept);
                    },
                  ),
                ),
                ShimmerHint.keep(
                  child: TextField(
                    controller: field,
                    decoration: const InputDecoration(labelText: 'Search'),
                  ),
                ),
              ],
            ),
          );
        },
      );
      Widget page(bool loading) => MaterialApp(
        home: Material(
          child: Shimmer(enabled: loading, semanticsLabel: 'Loading', child: content),
        ),
      );
      String heard() => spoken(tester).join(', ');
      Iterable<String> values() =>
          tester.semantics.simulatedAccessibilityTraversal().map((node) => node.value).where((value) => value != '');

      await tester.pumpWidget(page(false));
      for (var round = 0; round < 2; round++) {
        await tester.pumpWidget(page(true));
        expect(heard(), 'Loading, $kept, Search');
        setCard(() => card = 'card $round');
        await tester.pump();
        expect(heard(), 'Loading, $kept, Search', reason: 'the card changed');
        setKept(() => kept = 'Retry $round');
        await tester.pump();
        expect(heard(), 'Loading, Retry $round, Search', reason: 'kept text changed');
        await tester.enterText(find.byType(TextField), 'typed $round');
        await tester.pump();
        expect(values(), ['typed $round']);
        await tester.pumpWidget(page(false));
        expect(heard(), allOf(contains('card $round'), contains('Placeholder name'), contains('Retry $round')));
      }
    });
    testWidgets('hear a kept label that changes without a new layout', (tester) async {
      late StateSetter set;
      var label = 'Off';
      Widget page(bool loading) => MaterialApp(
        home: Shimmer(
          enabled: loading,
          child: Card(
            child: ShimmerHint.keep(
              child: StatefulBuilder(
                builder: (_, setState) {
                  set = setState;
                  return Semantics(label: label, child: const SizedBox(width: 50, height: 50));
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpWidget(page(false));
      await tester.pumpWidget(page(true));
      expect(spoken(tester), ['Off']);
      set(() => label = 'On');
      await tester.pump();
      expect(spoken(tester), ['On']);
    });
    testWidgets('do not merge kept content into a skipped tile that changes', (tester) async {
      late StateSetter set;
      var hint = 'a';
      final content = StatefulBuilder(
        builder: (_, setState) {
          set = setState;
          return MergeSemantics(
            child: Semantics(
              container: true,
              hint: hint,
              child: const ShimmerHint.keep(child: Text('Kept')),
            ),
          );
        },
      );
      Widget page(bool loading) => MaterialApp(
        home: Shimmer(enabled: loading, semanticsLabel: 'Loading', child: content),
      );
      await tester.pumpWidget(page(false));
      await tester.pumpWidget(page(true));
      set(() => hint = 'b');
      await tester.pump();
      expect(spoken(tester), ['Loading', 'Kept']);
      expect(tester.getSemantics(find.text('Kept')).isMergedIntoParent, isFalse);
    });
    testWidgets('are not interrupted by the animation', (tester) async {
      final handle = tester.ensureSemantics();
      await tester.pumpWidget(page(loading: true, label: 'Loading profile'));
      var updates = 0;
      final owner = tester.binding.rootPipelineOwner;
      void count() => updates++;
      void visit(PipelineOwner node) {
        node.semanticsOwner?.addListener(count);
        node.visitChildren(visit);
      }

      visit(owner);
      for (var i = 0; i < 60; i++) {
        await tester.pump(const Duration(milliseconds: 16));
      }
      expect(updates, 0);
      handle.dispose();
      await tester.pumpWidget(const SizedBox());
    });
  });

  testWidgets('no layout shift at any text size', (tester) async {
    const scalers = [TextScaler.noScaling, TextScaler.linear(2), TextScaler.linear(3.2)];
    for (final scaler in scalers) {
      for (final bold in [false, true]) {
        final sizes = <Size>{};
        for (final loading in [true, false]) {
          await tester.pumpWidget(
            MediaQuery(
              data: MediaQueryData(textScaler: scaler, boldText: bold),
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Center(
                  child: Shimmer(enabled: loading, child: const Text('Some text that wraps when it gets large')),
                ),
              ),
            ),
          );
          sizes.add(tester.getSize(find.byType(Shimmer)));
        }
        expect(sizes, hasLength(1), reason: '$scaler, bold: $bold');
      }
    }
  });

  testWidgets('needs nothing above it, not even Directionality', (tester) async {
    await tester.pumpWidget(const Shimmer(child: ColoredBox(color: Color(0xFFFF0000))));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const Center(child: ShimmerText(lines: 2, width: 50)));
    await tester.pump(const Duration(milliseconds: 100));
    await tester.pumpWidget(const Center(child: ShimmerBox.circle(size: 20)));
    await tester.pump(const Duration(milliseconds: 100));
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
  });
}
