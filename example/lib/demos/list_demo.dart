import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// `SliverShimmer` keeps the list scrollable. Only rows on screen are read and
/// drawn, however long the list is.
class ListDemo extends StatelessWidget {
  const ListDemo({super.key});

  static const _subjects = [
    'Tide times for the weekend',
    'Your boots are ready',
    'Photos from Saturday',
    'Route change on day two',
    'Hut key, code and stove',
  ];

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'List',
    builder: (context, loading) => CustomScrollView(
      slivers: [
        SliverPadding(
          padding: pagePadding(context),
          sliver: SliverShimmer(
            enabled: loading,
            semanticsLabel: 'Loading messages',
            sliver: SliverList.builder(
              itemCount: 100,
              itemBuilder: (context, index) => ListTile(
                contentPadding: EdgeInsets.zero,
                // Without the hint, the circle keeps its color and only the
                // number becomes a placeholder.
                leading: ShimmerHint.merge(
                  borderRadius: BorderRadius.circular(20),
                  child: CircleAvatar(child: Text('${index + 1}')),
                ),
                title: Text(_subjects[index % _subjects.length]),
                subtitle: const Text('Let me know if that works for you.'),
                trailing: const Text('09:41'),
              ),
            ),
          ),
        ),
      ],
    ),
  );
}
