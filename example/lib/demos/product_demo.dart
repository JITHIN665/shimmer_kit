import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// All four hints on one card.
class ProductDemo extends StatefulWidget {
  const ProductDemo({super.key});

  @override
  State<ProductDemo> createState() => _ProductDemoState();
}

class _ProductDemoState extends State<ProductDemo> {
  bool _saved = false;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return DemoPage(
      title: 'Product card',
      builder: (context, loading) => DemoBody(
        children: [
          Shimmer(
            enabled: loading,
            semanticsLabel: 'Loading product',
            child: Card(
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Stack(
                    children: [
                      Image.asset(
                        'assets/dusk.jpg',
                        height: 200,
                        width: double.infinity,
                        fit: BoxFit.cover,
                        excludeFromSemantics: true,
                      ),
                      // Stays visible and works while the rest loads.
                      PositionedDirectional(
                        top: 8,
                        end: 8,
                        child: ShimmerHint.keep(
                          child: IconButton.filledTonal(
                            tooltip: 'Save',
                            isSelected: _saved,
                            icon: const Icon(Icons.favorite_border),
                            selectedIcon: const Icon(Icons.favorite),
                            onPressed: () => setState(() => _saved = !_saved),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      spacing: 12,
                      children: [
                        Text('Evening print, framed', style: styles.titleLarge),
                        // Five stars and a number read better as one bar.
                        const ShimmerHint.merge(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(Icons.star, size: 18),
                              Icon(Icons.star, size: 18),
                              Icon(Icons.star, size: 18),
                              Icon(Icons.star, size: 18),
                              Icon(Icons.star_half, size: 18),
                              Text(' 4.6'),
                            ],
                          ),
                        ),
                        const Text('Printed on cotton paper, 40 by 60 cm. Ships flat within three days.'),
                        // Leaves its space empty.
                        const ShimmerHint.hide(child: Text('Free returns for 30 days')),
                        Wrap(
                          spacing: 16,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            // Not built until there is a price.
                            ShimmerHint.replace(
                              placeholder: const ShimmerText(width: 72),
                              builder: (_) => Text('€ 48.00', style: styles.titleLarge),
                            ),
                            FilledButton(onPressed: () {}, child: const Text('Add to cart')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
