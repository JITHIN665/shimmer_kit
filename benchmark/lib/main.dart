// Compares shimmer_kit with other packages on the same content.
// Run it through tool/bench.py, which also samples CPU, GPU and memory.
import 'dart:io';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart' as other;
import 'package:shimmer_kit/shimmer_kit.dart' as kit;
import 'package:skeletonizer/skeletonizer.dart' as skel;

const base = Color(0xFFE2E2E8), highlight = Color(0xFFF6F6FA);
const all = ['static', 'shimmer', 'skeletonizer', 'kit'];

/// (scenario, kinds).
const cases = <(String, List<String>)>[
  ('10cards_1', all),
  ('100cards_1', all),
  ('100cards_100', [...all, 'kit_wave']),
  ('list_items', all), // every row of a scrolling list has its own shimmer
  ('list_whole', ['shimmer', 'skeletonizer', 'kit', 'kit_sliver']), // one around the list
  ('offscreen', all), // 100 shimmers, all scrolled out of view
  ('hidden_tab', all), // 100 shimmers in the hidden child of an IndexedStack
];

final env = Platform.environment;
void emit(String line) => stdout.writeln(line);

void main() => runApp(const MaterialApp(debugShowCheckedModeBanner: false, home: Scaffold(body: Bench())));

class Card1 extends StatelessWidget {
  const Card1({super.key, this.surface = true});
  final bool surface;
  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsets.all(2),
    padding: const EdgeInsets.all(4),
    decoration: surface ? BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(8)) : null,
    child: Row(
      children: [
        Container(
          width: 20,
          height: 20,
          decoration: const BoxDecoration(color: Colors.blue, shape: BoxShape.circle),
        ),
        const SizedBox(width: 4),
        const Expanded(
          child: Text(
            'Title of card and more words here',
            maxLines: 2,
            overflow: TextOverflow.clip,
            style: TextStyle(fontSize: 9),
          ),
        ),
      ],
    ),
  );
}

class Bench extends StatefulWidget {
  const Bench({super.key});
  @override
  State<Bench> createState() => _BenchState();
}

class _BenchState extends State<Bench> with SingleTickerProviderStateMixin {
  // Keeps frames coming, so that the static baseline can be timed too.
  late final pulse = AnimationController(vsync: this, duration: const Duration(seconds: 1));
  final scroll = ScrollController();
  String scenario = cases.first.$1, kind = 'static';
  bool recording = false;
  final frames = <FrameTiming>[];

  bool get idle => scenario == 'offscreen' || scenario == 'hidden_tab';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addTimingsCallback((t) {
      if (recording) frames.addAll(t);
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => run());
  }

  Future<void> run() async {
    await Future<void>.delayed(const Duration(seconds: 2));
    if (!mounted) return;
    final v = View.of(context);
    emit(
      'ENV os=${Platform.operatingSystem} size=${v.physicalSize.width}x${v.physicalSize.height} '
      'dpr=${v.devicePixelRatio} hz=${v.display.refreshRate} profile=$kProfile',
    );
    final only = env['ONLY'];
    var combos = [
      for (final (s, kinds) in cases)
        for (final k in kinds)
          if (only == null || only.split(',').contains('$s:$k')) (s, k),
    ];
    if (env['REVERSE'] == '1') combos = combos.reversed.toList();
    final length = Duration(milliseconds: int.parse(env['MS'] ?? '1900'));
    for (final (s, k) in combos) {
      setState(() {
        scenario = s;
        kind = k;
      });
      idle ? pulse.stop() : pulse.repeat().ignore();
      await Future<void>.delayed(const Duration(milliseconds: 500));
      if (s.startsWith('list')) {
        scroll.jumpTo(0);
        scroll.animateTo(2600, duration: length, curve: Curves.linear).ignore();
      }
      frames.clear();
      recording = true;
      emit('BEGIN $s $k ${DateTime.now().millisecondsSinceEpoch}');
      await Future<void>.delayed(length);
      recording = false;
      emit('END $s $k ${DateTime.now().millisecondsSinceEpoch}');
      String q(int Function(FrameTiming) f) {
        final l = frames.map(f).toList()..sort();
        if (l.isEmpty) return 'none';
        int p(double z) => l[((l.length - 1) * z).round()];
        return '${p(.5)}/${p(.9)}/${p(.99)}';
      }

      emit(
        'RESULT $s $k n=${frames.length} ui=${q((f) => f.buildDuration.inMicroseconds)} '
        'raster=${q((f) => f.rasterDuration.inMicroseconds)}',
      );
    }
    emit('DONE');
    await stdout.flush();
    // Lets the runner read CPU and memory of the last case.
    await Future<void>.delayed(const Duration(milliseconds: 500));
    exit(0);
  }

  Widget wrap(Widget child) => switch (kind) {
    'shimmer' => other.Shimmer.fromColors(baseColor: base, highlightColor: highlight, child: child),
    'skeletonizer' => skel.Skeletonizer(child: child),
    'kit' || 'kit_wave' => kit.Shimmer(ignorePointer: false, child: child),
    _ => child,
  };

  // An opaque card under shimmer's mask is one flat block, so it gets none.
  Widget card() => Card1(surface: kind != 'shimmer');

  Widget grid({required bool each}) {
    final page = Column(
      children: [
        for (var r = 0; r < 10; r++)
          Expanded(
            child: Row(
              children: [for (var i = 0; i < 10; i++) Expanded(child: each ? wrap(card()) : card())],
            ),
          ),
      ],
    );
    return each ? page : wrap(page);
  }

  Widget list(Widget Function(Widget) each) => ListView.builder(
    controller: scroll,
    itemCount: 1000,
    itemExtent: 40,
    itemBuilder: (_, _) => each(card()),
  );

  Widget page() => switch (scenario) {
    '10cards_1' => wrap(Column(children: [for (var r = 0; r < 10; r++) Expanded(child: card())])),
    '100cards_1' => grid(each: false),
    '100cards_100' => grid(each: true),
    'list_items' => list(wrap),
    'list_whole' when kind == 'kit_sliver' => CustomScrollView(
      controller: scroll,
      slivers: [
        kit.SliverShimmer(
          sliver: SliverFixedExtentList.builder(itemCount: 1000, itemExtent: 40, itemBuilder: (_, _) => card()),
        ),
      ],
    ),
    'list_whole' => wrap(list((c) => c)),
    'offscreen' => SingleChildScrollView(
      child: Column(children: [const SizedBox(height: 2000), SizedBox(height: 600, child: grid(each: true))]),
    ),
    _ => IndexedStack(children: [const SizedBox.expand(), grid(each: true)]),
  };

  @override
  Widget build(BuildContext context) => ColoredBox(
    color: const Color(0xFFE8E8EC),
    child: KeyedSubtree(
      key: ValueKey('$scenario$kind'),
      child: kit.ShimmerTheme(wave: kind == 'kit_wave', child: page()),
    ),
  );
}

const kProfile = bool.fromEnvironment('dart.vm.profile');
