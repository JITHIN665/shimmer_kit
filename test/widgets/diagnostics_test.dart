import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';
import 'package:shimmer_kit/src/rendering/render_shimmer.dart';

/// What Flutter's inspector lists for [object].
List<String> describe(Diagnosticable object) => [
  for (final property in object.toDiagnosticsNode().getProperties())
    if (!property.isFiltered(DiagnosticLevel.info)) property.name!,
];

void main() {
  test('the inspector lists what was set, and nothing else', () {
    expect(describe(const ShimmerStyle()), isEmpty);
    expect(describe(const ShimmerStyle(angle: 0.2, loops: 2, reverse: true)), ['angle', 'loops', 'reverse']);
    expect(describe(const ShimmerBox(width: 2)), ['width']);
    expect(describe(const ShimmerBox.circle(size: 2)), ['width', 'height', 'shape']);
    expect(describe(const ShimmerText(lines: 2)), ['lines']);
    expect(describe(const ShimmerTheme(wave: true, child: SizedBox())), ['style', 'wave']);
  });
  testWidgets('the render object reports its mode and size', (tester) async {
    await tester.pumpWidget(const Shimmer(child: ShimmerBox(width: 20, height: 20)));
    expect(describe(tester.renderObject(find.byType(RawShimmer))), containsAll(['mode', 'parts']));
  });
}
