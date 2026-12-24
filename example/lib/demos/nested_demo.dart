import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// A search box that works from the start, a sideways list inside a vertical
/// one, and pictures that keep loading after the text has arrived.
class NestedDemo extends StatefulWidget {
  const NestedDemo({super.key});

  @override
  State<NestedDemo> createState() => _NestedDemoState();
}

class _NestedDemoState extends State<NestedDemo> {
  final _search = TextEditingController();
  bool _picturesReady = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Complex nested layout',
    builder: (context, loading) => CustomScrollView(
      slivers: [
        SliverPadding(
          padding: pagePadding(context),
          sliver: SliverShimmer(
            enabled: loading,
            semanticsLabel: 'Loading trips',
            sliver: SliverList.list(
              children: [
                ShimmerHint.keep(
                  child: TextField(
                    controller: _search,
                    decoration: const InputDecoration(
                      labelText: 'Search trips',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                ShimmerHint.keep(
                  child: SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Pictures ready'),
                    value: _picturesReady,
                    onChanged: (value) => setState(() => _picturesReady = value),
                  ),
                ),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    spacing: 8,
                    children: [
                      for (final name in const ['Coast', 'Forest', 'Islands', 'High passes', 'Winter'])
                        Chip(label: Text(name)),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                for (final (title, picture) in const [
                  ('Three days on the ridge', 'assets/morning.jpg'),
                  ('Across by rowing boat', 'assets/lake.jpg'),
                  ('Home before dark', 'assets/dusk.jpg'),
                ])
                  _Trip(title: title, picture: picture, pictureReady: _picturesReady),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _Trip extends StatelessWidget {
  const _Trip({required this.title, required this.picture, required this.pictureReady});

  final String title;
  final String picture;
  final bool pictureReady;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.symmetric(vertical: 8),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 12,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            // Follows the outer shimmer first, then goes on alone.
            child: Shimmer(
              enabled: !pictureReady,
              child: Image.asset(
                picture,
                height: 140,
                width: double.infinity,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
              ),
            ),
          ),
          Text(title, style: Theme.of(context).textTheme.titleMedium),
          Row(
            spacing: 8,
            children: [
              const ShimmerHint.merge(
                borderRadius: BorderRadius.all(Radius.circular(14)),
                child: CircleAvatar(radius: 14, child: Icon(Icons.person, size: 16)),
              ),
              const Expanded(child: Text('Ines and 4 others')),
              IconButton(tooltip: 'Comment', onPressed: () {}, icon: const Icon(Icons.mode_comment_outlined)),
            ],
          ),
        ],
      ),
    ),
  );
}
