import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/rendering/render_bone.dart';
import 'package:shimmer_kit/src/rendering/render_shimmer.dart';
import 'package:shimmer_kit/src/skeleton/skeleton_scanner.dart';

/// Builds the same widgets for the same seed.
class TreeMaker {
  TreeMaker(int seed) : _random = Random(seed);
  final Random _random;

  T _pick<T>(List<T> options) => options[_random.nextInt(options.length)];
  double _size() => 10.0 + _random.nextInt(50);
  Color _color() => Color(0xFF000000 | _random.nextInt(0xFFFFFF));
  BorderRadius _radius() => BorderRadius.circular(_random.nextInt(20).toDouble());

  Widget make(int depth) => depth == 0 ? _leaf() : _branch(depth - 1);

  Widget _leaf() => _pick<Widget Function()>([
    () => Text(_pick(['Short', 'Some longer text that may wrap', '', 'سلام', '👩‍👩‍👧 x'])),
    () => const Icon(Icons.add),
    () => SizedBox(width: _size(), height: _size()),
    () => Container(width: _size(), height: _size(), color: _color()),
    () => ShimmerBox(width: _size(), height: _size()),
    () => SizedBox(
      width: _size(),
      child: ShimmerText(lines: 1 + _random.nextInt(3)),
    ),
    () => FilledButton(onPressed: () {}, child: const Text('Go')),
    () => OutlinedButton(onPressed: () {}, child: const Text('Go')),
    () => CupertinoButton(onPressed: () {}, child: const Text('Go')),
    () => Switch(value: true, onChanged: (_) {}),
    () => Checkbox(value: false, onChanged: (_) {}),
    () => const CircleAvatar(child: Text('A')),
    () => const Chip(label: Text('Chip')),
    () => const Placeholder(fallbackWidth: 40, fallbackHeight: 30),
    () => const SizedBox.shrink(),
  ])();

  Widget _branch(int depth) => _pick<Widget Function()>([
    () => Column(mainAxisSize: MainAxisSize.min, children: [make(depth), make(depth), make(depth)]),
    () => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(child: make(depth)),
        Flexible(child: make(depth)),
      ],
    ),
    () => Wrap(children: [make(depth), make(depth)]),
    () => Stack(children: [make(depth), make(depth)]),
    () => Padding(padding: EdgeInsets.all(_size() / 8), child: make(depth)),
    () => Card(child: make(depth)),
    () => Container(
      decoration: BoxDecoration(
        color: _color(),
        borderRadius: _radius(),
        border: Border.all(color: _color()),
      ),
      child: make(depth),
    ),
    () => ClipRRect(borderRadius: _radius(), child: make(depth)),
    () => ClipOval(child: make(depth)),
    () => PhysicalModel(color: _color(), elevation: 3, clipBehavior: Clip.antiAlias, child: make(depth)),
    () => Transform.rotate(angle: _random.nextDouble(), child: make(depth)),
    () => Transform.scale(scale: _random.nextDouble() * 2, child: make(depth)),
    () => Opacity(opacity: _pick([0, 0.5, 1]), child: make(depth)),
    () => SizedBox(width: 120, height: 60, child: ListView(children: [make(depth), make(depth), make(depth)])),
    () => LayoutBuilder(builder: (_, _) => make(0)),
    () => FittedBox(child: make(depth)),
    () => ShimmerHint.keep(child: make(depth)),
    () => ShimmerHint.hide(child: make(depth)),
    () => ShimmerHint.merge(child: make(depth)),
    () => Shimmer(child: make(depth)),
    () => Shimmer.mask(child: make(depth)),
  ])();
}

/// Labels of everything a screen reader can reach, in reading order.
List<String> spoken(WidgetTester tester) => [
  for (final node in tester.semantics.simulatedAccessibilityTraversal())
    if (node.attached && node.label.isNotEmpty) node.label,
];

void main() {
  // Bugs hide in combinations nobody thought of. A failure names its seed, so
  // it can be repeated.
  for (var group = 0; group < 6; group++) {
    testWidgets('random trees ${group * 25} to ${group * 25 + 24} survive loading unchanged', (tester) async {
      tester.view
        ..physicalSize = const Size(300, 400)
        ..devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      for (var seed = group * 25; seed < group * 25 + 25; seed++) {
        final key = GlobalKey();
        Widget page(Widget Function(Widget child) wrap) => MaterialApp(
          key: ValueKey(seed),
          home: ShimmerTheme(
            animation: const AlwaysStoppedAnimation(0.5),
            child: Material(
              child: RepaintBoundary(
                key: key,
                child: SingleChildScrollView(
                  child: Align(alignment: Alignment.topLeft, child: wrap(TreeMaker(seed).make(3))),
                ),
              ),
            ),
          ),
        );
        Future<Uint8List> picture() async {
          final boundary = tester.renderObject<RenderRepaintBoundary>(find.byKey(key));
          final data = await tester.runAsync<ByteData?>(() async {
            final image = await boundary.toImage();
            final data = await image.toByteData();
            image.dispose();
            return data;
          });
          return data!.buffer.asUint8List();
        }

        const outer = ValueKey('outer');
        await tester.pumpWidget(page((child) => KeyedSubtree(key: outer, child: child)));
        expect(tester.takeException(), isNull, reason: 'seed $seed is not a valid tree');
        final size = tester.getSize(find.byKey(outer));
        final plain = await picture();
        final hasBones = find.byType(RawBone).evaluate().isNotEmpty;
        await tester.pumpWidget(const SizedBox());

        await tester.pumpWidget(page((child) => Shimmer(key: outer, enabled: false, child: child)));
        final idle = await picture();
        final spokenIdle = spoken(tester);
        // Hand-placed bones move by themselves, but not inside an idle shimmer.
        if (!hasBones) expect(idle, plain, reason: 'seed $seed looks different when never loading');

        for (final loading in [true, false]) {
          await tester.pumpWidget(page((child) => Shimmer(key: outer, enabled: loading, child: child)));
          await tester.pump();
          expect(tester.takeException(), isNull, reason: 'seed $seed, loading $loading');
          expect(tester.getSize(find.byKey(outer)), size, reason: 'seed $seed, loading $loading');
          if (loading) {
            final shimmer = find.descendant(of: find.byKey(outer), matching: find.byType(RawShimmer)).first;
            final skeleton = scanSkeleton(tester.element(shimmer), space: tester.renderObject(shimmer));
            for (final bone in skeleton.bones) {
              expect(bone.shape.bounds.isFinite && !bone.shape.bounds.isEmpty, isTrue, reason: 'seed $seed');
            }
          } else {
            expect(await picture(), idle, reason: 'seed $seed looks different after loading');
            expect(spoken(tester), spokenIdle, reason: 'seed $seed sounds different after loading');
          }
        }
        await tester.pumpWidget(const SizedBox());
      }
    });
  }
}
