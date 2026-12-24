import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

/// A feed that loads, with a search box and a retry button that work meanwhile.
class FeedPage extends StatefulWidget {
  const FeedPage({super.key});
  @override
  State<FeedPage> createState() => FeedPageState();
}

class FeedPageState extends State<FeedPage> {
  bool loading = true;
  int retries = 0, likes = 0;
  final search = TextEditingController();

  @override
  void dispose() {
    search.dispose();
    super.dispose();
  }

  void finish() => setState(() => loading = false);
  void reload() => setState(() => loading = true);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Feed')),
    body: CustomScrollView(
      slivers: [
        SliverShimmer(
          enabled: loading,
          semanticsLabel: 'Loading feed',
          sliver: SliverList.builder(
            itemCount: 40,
            itemBuilder: (_, i) => switch (i) {
              0 => ShimmerHint.keep(
                child: TextField(key: const Key('search'), controller: search),
              ),
              1 => ShimmerHint.keep(
                child: TextButton(onPressed: () => setState(() => retries++), child: Text('Retry $retries')),
              ),
              2 => FilledButton(onPressed: () => setState(() => likes++), child: Text('Like $likes')),
              _ => ListTile(
                leading: const CircleAvatar(child: Icon(Icons.person)),
                title: Text(loading ? 'Placeholder name' : 'Person $i'),
                subtitle: const Text('Something they wrote'),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => Scaffold(appBar: AppBar(), body: Text('Detail $i')),
                  ),
                ),
              ),
            },
          ),
        ),
      ],
    ),
  );
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  /// Lets real time pass while the app draws its own frames.
  Future<int> frames(WidgetTester tester, Duration time) async {
    var count = 0;
    var counting = true;
    void onFrame(List<FrameTiming> timings) => counting ? count += timings.length : null;
    SchedulerBinding.instance.addTimingsCallback(onFrame);
    // Timings arrive in batches, up to a second late.
    await tester.runAsync(() => Future<void>.delayed(time + const Duration(milliseconds: 1200)));
    counting = false;
    SchedulerBinding.instance.removeTimingsCallback(onFrame);
    return count;
  }

  testWidgets('a feed loads while the user works with it', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: FeedPage()));
    final page = tester.state<FeedPageState>(find.byType(FeedPage));
    Future<void> pass() => tester.pump(const Duration(milliseconds: 400));
    await pass();

    // Kept content works, the rest does not.
    await tester.tap(find.text('Retry 0'));
    await tester.tap(find.text('Like 0'), warnIfMissed: false);
    await tester.enterText(find.byKey(const Key('search')), 'hills');
    await pass();
    expect((page.retries, page.likes), (1, 0));
    expect(tester.takeException(), isNull);

    // Scrolls while loading.
    final list = find.byType(CustomScrollView);
    await tester.fling(list, const Offset(0, -400), 1500);
    final position = tester.state<ScrollableState>(find.byType(Scrollable).first).position;
    // The shimmer never settles, so wait for the list alone.
    while (position.isScrollingNotifier.value) {
      await pass();
    }
    final scrolled = position.pixels;
    expect(scrolled, greaterThan(100));

    // Loading ends: same scroll position, real content, no more frames.
    page.finish();
    await tester.pumpAndSettle();
    expect(position.pixels, closeTo(scrolled, 1));
    expect(find.text('Placeholder name'), findsNothing);
    expect(SchedulerBinding.instance.hasScheduledFrame, isFalse);

    // Navigates, and what the user typed is still there.
    await tester.tap(find.byType(ListTile).at(2));
    await tester.pumpAndSettle();
    expect(find.textContaining('Detail'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.byKey(const Key('search')), -300, scrollable: find.byType(Scrollable).first);
    await tester.pumpAndSettle();
    expect(find.text('hills'), findsOneWidget);
    await tester.tap(find.text('Like 0'));
    await tester.pumpAndSettle();
    expect(find.text('Like 1'), findsOneWidget);

    // Loads again without losing anything.
    page.reload();
    await pass();
    await tester.tap(find.text('Retry 1'));
    await pass();
    expect((page.retries, page.likes), (2, 1));
    page.finish();
    await tester.pumpAndSettle();
    expect(find.text('hills'), findsOneWidget);
    expect(find.text('Retry 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('draws frames only while something moves', (tester) async {
    final binding = IntegrationTestWidgetsFlutterBinding.instance;
    binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fullyLive;
    addTearDown(() => binding.framePolicy = LiveTestWidgetsFlutterBindingFramePolicy.fadePointers);
    Widget app({bool enabled = true, bool paused = false}) => MaterialApp(
      home: Shimmer(
        enabled: enabled,
        paused: paused,
        child: const Center(child: ShimmerBox(width: 200, height: 200)),
      ),
    );
    const second = Duration(seconds: 1);
    await tester.pumpWidget(app());
    final moving = await frames(tester, second);
    await tester.pumpWidget(app(paused: true));
    await tester.pump();
    await frames(tester, Duration.zero);
    final paused = await frames(tester, second);
    await tester.pumpWidget(app(enabled: false));
    await tester.pump();
    await frames(tester, Duration.zero);
    final off = await frames(tester, second);
    // ignore: avoid_print
    print('FRAMES moving $moving, paused $paused, off $off');
    expect(moving, greaterThan(30));
    expect((paused, off), (0, 0));
  });
}
