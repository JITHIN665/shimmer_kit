import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Bars follow the real lines: their number, length and alignment.
class TextDemo extends StatelessWidget {
  const TextDemo({super.key});

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    return DemoPage(
      title: 'Text',
      builder: (context, loading) => DemoBody(
        children: [
          Shimmer(
            enabled: loading,
            semanticsLabel: 'Loading article',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: [
                Text('The quiet side of the lake', style: styles.headlineMedium),
                const Text(
                  'The ferry runs twice a day until October. After that the north shore belongs to the people who '
                  'live there, and to anyone willing to walk the eleven kilometers around.',
                ),
                const Text('Centered lines stay\ncentered', textAlign: TextAlign.center),
                Text.rich(
                  TextSpan(
                    text: 'Mixed ',
                    children: [
                      TextSpan(text: 'sizes', style: styles.headlineSmall),
                      const TextSpan(text: ' on one line, with an icon '),
                      const WidgetSpan(child: Icon(Icons.sailing, size: 18)),
                    ],
                  ),
                ),
                const Text(
                  'This one is cut off after a single line, so its skeleton has a single bar as well, however long '
                  'the sentence is.',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const Divider(),
          const Caption('No text to measure yet? ShimmerText(lines: 3)'),
          const ShimmerText(lines: 3),
        ],
      ),
    );
  }
}
