import 'dart:math' as math;

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/skeleton/skeleton.dart';
import 'package:shimmer_kit/src/skeleton/skeleton_scanner.dart';
import 'package:shimmer_kit/src/widgets/shimmer_scope.dart';

const white = Color(0xFFFFFFFF);
const box = SizedBox(width: 40, height: 40);

/// Lays out [child] with its top left corner at the skeleton's origin.
Future<Skeleton> scan(WidgetTester tester, Widget child, {bool material = false}) async {
  final key = GlobalKey();
  final root = Align(
    alignment: Alignment.topLeft,
    child: RepaintBoundary(key: key, child: child),
  );
  await tester.pumpWidget(
    material
        ? MaterialApp(
            key: UniqueKey(),
            home: Material(child: root),
          )
        : Directionality(textDirection: TextDirection.ltr, child: root),
  );
  final element = key.currentContext! as Element;
  return scanSkeleton(element, space: element.renderObject! as RenderBox);
}

List<Rect> boneRects(Skeleton skeleton) => [for (final bone in skeleton.bones) bone.shape.bounds];

class _Painter extends CustomPainter {
  const _Painter();
  @override
  void paint(Canvas canvas, Size size) {}
  @override
  bool shouldRepaint(_Painter oldDelegate) => false;
}

class _DotPainter extends CustomPainter {
  const _DotPainter();
  @override
  void paint(Canvas canvas, Size size) => canvas.drawCircle(const Offset(80, 20), 5, Paint());
  @override
  bool shouldRepaint(_DotPainter oldDelegate) => false;
}

class _OddDecoration extends Decoration {
  const _OddDecoration();
  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _OddPainter();
}

class _OddPainter extends BoxPainter {
  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {}
}

void main() {
  group('text', () {
    testWidgets('one bone per line, as wide as the line', (tester) async {
      // The test font draws every glyph as a square of the font size.
      final s = await scan(tester, const SizedBox(width: 50, child: Text('aaaa bb', style: TextStyle(fontSize: 10))));
      expect(boneRects(s), hasLength(2));
      // Includes the space at the wrap, as Flutter's selection boxes do.
      expect(boneRects(s)[0].width, moreOrLessEquals(50, epsilon: 0.01));
      expect(boneRects(s)[1].width, moreOrLessEquals(20, epsilon: 0.01));
    });
    testWidgets('mixed sizes on one line make one bone', (tester) async {
      final s = await scan(
        tester,
        const Text.rich(
          TextSpan(
            style: TextStyle(fontSize: 10),
            children: [
              TextSpan(text: 'aa'),
              TextSpan(text: 'bb', style: TextStyle(fontSize: 20)),
            ],
          ),
        ),
      );
      expect(boneRects(s), hasLength(1));
    });
    testWidgets('empty text has no bone', (tester) async {
      expect((await scan(tester, const Text(''))).parts, isEmpty);
    });
    testWidgets('inline widgets are not counted twice', (tester) async {
      final s = await scan(
        tester,
        const Text.rich(
          TextSpan(
            children: [
              WidgetSpan(
                child: ColoredBox(color: white, child: box),
              ),
            ],
          ),
        ),
      );
      expect(boneRects(s), hasLength(1));
    });
  });

  group('surfaces', () {
    testWidgets('a filled container with content stays a surface', (tester) async {
      for (final widget in [
        Container(color: white, child: const Text('x')),
        Container(
          decoration: const BoxDecoration(color: white),
          child: const Text('x'),
        ),
        Container(
          decoration: const ShapeDecoration(color: white, shape: StadiumBorder()),
          child: const Text('x'),
        ),
        const PhysicalModel(color: white, child: Text('x')),
      ]) {
        final s = await scan(tester, widget);
        expect((s.surfaces.length, s.bones.length), (1, 1), reason: '$widget');
        expect(s.parts.first, isA<SurfacePart>());
      }
    });
    testWidgets('a transparent container adds nothing', (tester) async {
      final s = await scan(tester, Container(color: const Color(0x00000000), child: const Text('x')));
      expect(s.surfaces, isEmpty);
    });
    testWidgets('a filled box with nothing visible inside is a bone', (tester) async {
      for (final widget in [
        Container(width: 40, height: 40, color: white),
        const ColoredBox(color: white, child: box),
      ]) {
        final s = await scan(tester, widget);
        expect(boneRects(s), [const Rect.fromLTWH(0, 0, 40, 40)]);
        expect(s.surfaces, isEmpty);
      }
    });
    testWidgets('a card whose content is hidden stays a surface', (tester) async {
      final s = await scan(
        tester,
        const ColoredBox(
          color: white,
          child: ShimmerHint.hide(child: box),
        ),
      );
      expect((s.surfaces.length, s.bones.length), (1, 0));
    });
    testWidgets('an empty filled box behind other content is a surface', (tester) async {
      final s = await scan(
        tester,
        const SizedBox(
          width: 100,
          height: 60,
          child: Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: white)),
              Positioned(left: 10, top: 10, child: Text('x')),
            ],
          ),
        ),
      );
      expect((s.surfaces.length, s.bones.length), (1, 1));
    });
    testWidgets('a custom decoration without a clip path does not throw', (tester) async {
      final s = await scan(tester, const DecoratedBox(decoration: _OddDecoration(), child: Text('x')));
      expect((s.surfaces.length, s.bones.length), (1, 1));
    });
  });

  group('special cases', () {
    testWidgets('spacers have no bone', (tester) async {
      final s = await scan(
        tester,
        const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('a'),
            SizedBox(width: 12, height: 12),
            Padding(padding: EdgeInsets.all(4)),
          ],
        ),
      );
      expect(boneRects(s), hasLength(1));
    });
    testWidgets('hidden content has no bone', (tester) async {
      for (final widget in const [
        Opacity(opacity: 0, child: Text('x')),
        Offstage(child: Text('x')),
        Visibility.maintain(visible: false, child: Text('x')),
        FadeTransition(opacity: AlwaysStoppedAnimation(0), child: Text('x')),
      ]) {
        expect((await scan(tester, widget)).parts, isEmpty, reason: '$widget');
      }
    });
    testWidgets('IndexedStack shows only the selected child', (tester) async {
      final s = await scan(
        tester,
        const IndexedStack(
          index: 1,
          children: [
            Text('a'),
            Text('bbb', style: TextStyle(fontSize: 10)),
          ],
        ),
      );
      expect(boneRects(s).single.width, moreOrLessEquals(30, epsilon: 0.01));
    });
    testWidgets('IndexedStack without a selected child draws nothing', (tester) async {
      final s = await scan(
        tester,
        const ColoredBox(
          color: white,
          child: IndexedStack(index: null, children: [Text('a'), Text('bbb')]),
        ),
      );
      expect((s.surfaces.length, s.bones.length), (1, 0));
    });
    testWidgets('CupertinoButton.filled is one solid bone', (tester) async {
      final s = await scan(tester, CupertinoButton.filled(onPressed: () {}, child: const Text('Go')), material: true);
      expect((s.surfaces.length, s.bones.length), (0, 1));
    });
    testWidgets('Divider is kept', (tester) async {
      final s = await scan(tester, const SizedBox(width: 100, child: Divider()), material: true);
      expect(s.surfaces, hasLength(1));
    });
  });

  group('clips', () {
    testWidgets('an image in a ClipOval becomes round', (tester) async {
      final s = await scan(tester, const ClipOval(child: RawImage(width: 40, height: 40)));
      final path = s.bones.single.shape.toPath();
      expect(path.contains(const Offset(20, 20)), isTrue);
      expect(path.contains(const Offset(2, 2)), isFalse);
    });
    testWidgets('a clip is not applied when it changes nothing', (tester) async {
      final s = await scan(tester, const ClipRect(child: RawImage(width: 40, height: 40)));
      expect(s.bones.single.shape.rrect, isNotNull);
    });
    testWidgets('lists include only visible rows', (tester) async {
      final s = await scan(
        tester,
        SizedBox(
          width: 100,
          height: 100,
          child: ListView.builder(
            itemExtent: 20,
            itemCount: 1000,
            itemBuilder: (_, i) => Text('$i', style: const TextStyle(fontSize: 10)),
          ),
        ),
      );
      expect(boneRects(s), hasLength(5));
    });
  });

  group('shaped clips', () {
    // Inside the 4 pixel corner that every bone has, outside these shapes.
    const corner = Offset(3, 3), middle = Offset(20, 20);
    const image = RawImage(width: 40, height: 40);
    const round = BorderRadius.all(Radius.circular(16));
    final shapes = <String, Widget>{
      'ClipRRect': const ClipRRect(borderRadius: round, child: image),
      'ClipPath': const ClipPath(
        clipper: ShapeBorderClipper(shape: CircleBorder()),
        child: image,
      ),
      'PhysicalShape': const PhysicalShape(
        clipper: ShapeBorderClipper(shape: CircleBorder()),
        clipBehavior: Clip.antiAlias,
        color: white,
        child: image,
      ),
      'PhysicalModel': const PhysicalModel(
        borderRadius: round,
        clipBehavior: Clip.antiAlias,
        color: white,
        child: image,
      ),
      'round PhysicalModel': const PhysicalModel(
        shape: BoxShape.circle,
        clipBehavior: Clip.antiAlias,
        color: white,
        child: image,
      ),
      'Container': Container(
        clipBehavior: Clip.antiAlias,
        decoration: const BoxDecoration(color: white, borderRadius: round),
        child: image,
      ),
      'Material': const Material(borderRadius: round, clipBehavior: Clip.antiAlias, child: image),
    };
    for (final MapEntry(key: name, value: widget) in shapes.entries) {
      testWidgets('$name rounds the content', (tester) async {
        final path = (await scan(tester, widget)).bones.single.shape.toPath();
        expect((path.contains(corner), path.contains(middle)), (false, true));
      });
    }
    testWidgets('Clip.none does not clip', (tester) async {
      for (final widget in const [
        ClipRRect(borderRadius: round, clipBehavior: Clip.none, child: image),
        ClipOval(clipBehavior: Clip.none, child: image),
        PhysicalModel(borderRadius: round, color: white, child: image),
      ]) {
        final bones = (await scan(tester, widget)).bones;
        expect(bones.single.shape.rrect?.tlRadiusX, 4, reason: '$widget');
      }
    });
    testWidgets('a square bone is cut to a square', (tester) async {
      final s = await scan(
        tester,
        const SizedBox(
          width: 30,
          height: 30,
          child: ClipRect(
            child: OverflowBox(
              alignment: Alignment.topLeft,
              maxWidth: 40,
              maxHeight: 40,
              child: ShimmerBox(width: 40, height: 40, borderRadius: BorderRadius.zero),
            ),
          ),
        ),
      );
      expect(s.bones.single.shape.rrect, const RRect.fromLTRBXY(0, 0, 30, 30, 0, 0));
    });
  });

  group('decorations', () {
    testWidgets('gradient fills, borders and shadows count as surfaces', (tester) async {
      const gradient = LinearGradient(colors: [white, white]);
      const shadow = BoxShadow(blurRadius: 4);
      const side = BorderSide();
      for (final decoration in const <Decoration>[
        BoxDecoration(gradient: gradient),
        BoxDecoration(border: Border.fromBorderSide(side)),
        BoxDecoration(boxShadow: [shadow]),
        ShapeDecoration(gradient: gradient, shape: StadiumBorder()),
        ShapeDecoration(shape: StadiumBorder(side: side)),
        ShapeDecoration(shadows: [shadow], shape: StadiumBorder()),
      ]) {
        final s = await scan(tester, DecoratedBox(decoration: decoration, child: const Text('x')));
        expect((s.surfaces.length, s.bones.length), (1, 1), reason: '$decoration');
      }
    });
    testWidgets('decorations that draw nothing are left out', (tester) async {
      for (final decoration in const <Decoration>[
        BoxDecoration(),
        BoxDecoration(boxShadow: []),
        ShapeDecoration(shape: StadiumBorder()),
      ]) {
        final s = await scan(tester, DecoratedBox(decoration: decoration, child: const Text('x')));
        expect(s.surfaces, isEmpty, reason: '$decoration');
      }
    });
  });

  testWidgets('a fitted image has a bone of the size it covers', (tester) async {
    final image = (await tester.runAsync(() => createTestImage(width: 20, height: 10, cache: false)))!;
    addTearDown(image.dispose);
    Future<Rect> bone(BoxFit? fit, [AlignmentGeometry alignment = Alignment.center]) async => boneRects(
      await scan(tester, RawImage(image: image, width: 40, height: 40, fit: fit, alignment: alignment)),
    ).single;
    expect(await bone(BoxFit.contain), const Rect.fromLTWH(0, 10, 40, 20));
    expect(await bone(BoxFit.contain, Alignment.topCenter), const Rect.fromLTWH(0, 0, 40, 20));
    expect(await bone(BoxFit.none, AlignmentDirectional.bottomStart), const Rect.fromLTWH(0, 30, 20, 10));
    expect(await bone(BoxFit.cover), const Rect.fromLTWH(0, 0, 40, 40));
    expect(await bone(BoxFit.fill), const Rect.fromLTWH(0, 0, 40, 40));
  });

  testWidgets('content shown in an overlay is left out', (tester) async {
    final portal = OverlayPortalController()..show();
    final s = await scan(
      tester,
      OverlayPortal(
        controller: portal,
        overlayChildBuilder: (_) => const Positioned(left: 200, top: 200, child: Text('above')),
        child: const Text('anchor'),
      ),
      material: true,
    );
    // The overlay is drawn elsewhere, on top of the skeleton.
    expect(s.bones, hasLength(1));
  });

  group('position', () {
    testWidgets('padding and scaling are applied', (tester) async {
      final s = await scan(
        tester,
        Padding(
          padding: const EdgeInsets.all(10),
          child: Transform.scale(
            scale: 2,
            alignment: Alignment.topLeft,
            child: Container(width: 20, height: 20, color: white),
          ),
        ),
      );
      expect(boneRects(s).single, const Rect.fromLTWH(10, 10, 40, 40));
    });
    testWidgets('rotation keeps the true outline', (tester) async {
      final s = await scan(tester, Transform.rotate(angle: math.pi / 4, child: const RawImage(width: 40, height: 40)));
      final shape = s.bones.single.shape;
      expect(shape.bounds.width, greaterThan(50));
      expect(shape.toPath().contains(shape.bounds.topLeft + const Offset(4, 4)), isFalse);
    });
  });

  group('hints', () {
    testWidgets('keep, hide and merge', (tester) async {
      const content = Column(mainAxisSize: MainAxisSize.min, children: [Text('a'), Text('b')]);
      final keep = await scan(tester, const ShimmerHint.keep(child: content));
      expect((keep.kept.length, keep.bones.length), (1, 0));
      expect((await scan(tester, const ShimmerHint.hide(child: content))).parts, isEmpty);
      final merge = await scan(tester, ShimmerHint.merge(borderRadius: BorderRadius.circular(9), child: content));
      expect(merge.bones.single.shape.rrect!.tlRadiusX, 9);
    });
    testWidgets('replace does not build the content while loading', (tester) async {
      var built = 0;
      Widget tree(bool loading) => Directionality(
        textDirection: TextDirection.ltr,
        child: ShimmerScope(
          loading: loading,
          child: ShimmerHint.replace(
            placeholder: const Text('wait'),
            builder: (_) {
              built++;
              return const Text('done');
            },
          ),
        ),
      );
      await tester.pumpWidget(tree(true));
      expect((built, find.text('wait').evaluate().length), (0, 1));
      await tester.pumpWidget(tree(false));
      expect((built, find.text('done').evaluate().length), (1, 1));
    });
  });

  testWidgets('outlined buttons take the shape of their border, text buttons do not', (tester) async {
    Future<Skeleton> button(OutlinedBorder shape) => scan(
      tester,
      OutlinedButton(
        style: OutlinedButton.styleFrom(fixedSize: const Size(120, 48), shape: shape),
        onPressed: () {},
        child: const Text('Go'),
      ),
      material: true,
    );
    for (final shape in const <OutlinedBorder>[
      StadiumBorder(),
      RoundedRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
      ContinuousRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(24))),
      BeveledRectangleBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
    ]) {
      final bone = (await button(shape)).bones.single.shape;
      expect(bone.bounds.width, moreOrLessEquals(120, epsilon: 1), reason: '$shape');
      expect(bone.bounds.height, moreOrLessEquals(48, epsilon: 1), reason: '$shape');
      expect(bone.toPath().contains(bone.bounds.topLeft + const Offset(1.5, 1.5)), isFalse, reason: '$shape');
    }
    final text = await scan(tester, TextButton(onPressed: () {}, child: const Text('Go')), material: true);
    expect(text.bones.single.shape.bounds.height, lessThan(20));
  });
  testWidgets('a painter inside a button is not mistaken for a border', (tester) async {
    final s = await scan(
      tester,
      Semantics(
        button: true,
        child: const CustomPaint(
          painter: _DotPainter(),
          child: SizedBox(width: 100, height: 40, child: Text('x')),
        ),
      ),
    );
    // The label, rather than the dot or the whole button.
    expect(s.bones.single.shape.bounds.height, lessThan(20));
    expect(s.bones.single.shape.bounds.left, 0);
  });
  testWidgets('superellipse clips round the content', (tester) async {
    final s = await scan(
      tester,
      const ClipRSuperellipse(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        child: RawImage(width: 40, height: 40),
      ),
    );
    final path = s.bones.single.shape.toPath();
    expect((path.contains(const Offset(1, 1)), path.contains(const Offset(20, 20))), (false, true));
  });

  testWidgets('common widgets', (tester) async {
    // (surfaces, bones). Records behavior, including imperfect results.
    final cases = <String, (Widget, int, int)>{
      'Icon': (const Icon(Icons.add), 0, 1),
      'Card': (const Card(child: Text('x')), 1, 1),
      'ElevatedButton': (ElevatedButton(onPressed: () {}, child: const Text('Go')), 0, 1),
      'FilledButton': (FilledButton(onPressed: () {}, child: const Text('Go')), 0, 1),
      'FilledButton.icon': (
        FilledButton.icon(onPressed: () {}, icon: const Icon(Icons.add), label: const Text('Go')),
        0,
        1,
      ),
      'disabled button': (const FilledButton(onPressed: null, child: Text('Go')), 0, 1),
      'FloatingActionButton': (FloatingActionButton(onPressed: () {}, child: const Icon(Icons.add)), 0, 1),
      'OutlinedButton': (OutlinedButton(onPressed: () {}, child: const Text('Go')), 0, 1),
      'OutlinedButton.icon': (
        OutlinedButton.icon(onPressed: () {}, icon: const Icon(Icons.add), label: const Text('Go')),
        0,
        1,
      ),
      'TextButton': (TextButton(onPressed: () {}, child: const Text('Go')), 0, 1),
      'card marked as a button': (
        Semantics(
          button: true,
          child: const Card(child: Column(children: [Text('a'), Text('b'), Text('c')])),
        ),
        1,
        3,
      ),
      'ListTile': (const ListTile(leading: Icon(Icons.add), title: Text('t'), subtitle: Text('s')), 0, 3),
      'CircleAvatar': (const CircleAvatar(child: Text('A')), 1, 1),
      'Switch': (Switch(value: true, onChanged: (_) {}), 0, 1),
      'Checkbox': (Checkbox(value: true, onChanged: (_) {}), 0, 1),
      'CustomPaint leaf': (const CustomPaint(painter: _Painter(), size: Size(40, 40)), 0, 1),
      'CustomPaint, spacer child': (const CustomPaint(painter: _Painter(), child: box), 0, 1),
      'CustomPaint, text child': (const CustomPaint(painter: _Painter(), child: Text('x')), 0, 1),
      'CustomPaint, no painter': (const CustomPaint(size: Size(40, 40)), 0, 0),
    };
    for (final MapEntry(key: name, value: (widget, surfaces, bones)) in cases.entries) {
      final s = await scan(tester, widget, material: true);
      expect((s.surfaces.length, s.bones.length), (surfaces, bones), reason: name);
    }
  });

  group('content cut off by a clip', () {
    /// Shows [left] pixels of [child] at the right edge of a 100 wide window.
    Widget cut(Widget child, {double left = 12}) => SizedBox(
      width: 100,
      height: 60,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            SizedBox(width: 100 - left),
            child,
          ],
        ),
      ),
    );
    const label = Padding(padding: EdgeInsets.symmetric(horizontal: 20), child: Text('label'));

    testWidgets('a card stays a card', (tester) async {
      final s = await scan(tester, cut(const ColoredBox(color: white, child: label)));
      expect((s.surfaces.length, s.bones.length), (1, 0));
    });
    testWidgets('a painter around it does not turn solid', (tester) async {
      final s = await scan(tester, cut(const CustomPaint(painter: _Painter(), child: label)));
      expect(s.bones, isEmpty);
    });
    testWidgets('a chip does not turn solid', (tester) async {
      final chip = await scan(tester, cut(const Chip(label: Text('label')), left: 90), material: true);
      final cutChip = await scan(tester, cut(const Chip(label: Text('label'))), material: true);
      expect(chip.bones, hasLength(1));
      expect(cutChip.bones, isEmpty);
    });
    testWidgets('a card inside a card', (tester) async {
      final s = await scan(
        tester,
        cut(
          const ColoredBox(
            color: white,
            child: Padding(
              padding: EdgeInsets.only(left: 20),
              child: ColoredBox(color: white, child: label),
            ),
          ),
        ),
      );
      expect((s.surfaces.length, s.bones.length), (1, 0));
    });
    testWidgets('an empty box is still solid', (tester) async {
      final s = await scan(tester, cut(const ColoredBox(color: white, child: box)));
      expect(boneRects(s), [const Rect.fromLTRB(88, 10, 100, 50)]);
    });
    testWidgets('buttons stay solid', (tester) async {
      for (final button in [
        FilledButton(onPressed: () {}, child: const Text('label')),
        OutlinedButton(onPressed: () {}, child: const Text('label')),
      ]) {
        final s = await scan(tester, cut(button), material: true);
        expect((s.surfaces.length, s.bones.length), (0, 1), reason: '$button');
        expect(boneRects(s).single.right, moreOrLessEquals(100));
      }
      final text = await scan(tester, cut(TextButton(onPressed: () {}, child: const Text('label'))), material: true);
      expect(text.bones, isEmpty);
    });
    testWidgets('list items above the visible part of a card', (tester) async {
      final controller = ScrollController(initialScrollOffset: 60);
      addTearDown(controller.dispose);
      final s = await scan(
        tester,
        SizedBox(
          width: 100,
          height: 60,
          child: ColoredBox(
            color: white,
            child: ListView(
              controller: controller,
              padding: const EdgeInsets.only(bottom: 100),
              children: const [SizedBox(height: 50, child: Text('label'))],
            ),
          ),
        ),
      );
      expect(boneRects(s), isEmpty);
      expect(s.surfaces, hasLength(1));
    });
    testWidgets('a list without items', (tester) async {
      final s = await scan(
        tester,
        SizedBox(
          width: 100,
          height: 60,
          child: ColoredBox(color: white, child: ListView()),
        ),
      );
      expect((s.surfaces.length, s.bones.length), (1, 0));
    });
  });
}
