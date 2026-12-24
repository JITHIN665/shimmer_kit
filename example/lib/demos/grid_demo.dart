import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Every tile has its own `Shimmer`, as if each loaded alone. `wave` makes
/// them share one highlight that crosses the whole grid.
class GridDemo extends StatelessWidget {
  const GridDemo({super.key});

  static const _pictures = ['assets/morning.jpg', 'assets/dusk.jpg', 'assets/lake.jpg'];

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Grid',
    builder: (context, loading) => ShimmerTheme(
      wave: true,
      child: GridView.builder(
        padding: pagePadding(context),
        gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
          maxCrossAxisExtent: 220,
          // Room for larger text.
          mainAxisExtent: 132 + MediaQuery.textScalerOf(context).scale(44),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
        ),
        itemCount: 24,
        itemBuilder: (context, index) => Shimmer(
          enabled: loading,
          child: Card(
            margin: EdgeInsets.zero,
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Image.asset(
                    _pictures[index % _pictures.length],
                    width: double.infinity,
                    fit: BoxFit.cover,
                    excludeFromSemantics: true,
                  ),
                ),
                Padding(padding: const EdgeInsets.all(12), child: Text('Album ${index + 1}')),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
