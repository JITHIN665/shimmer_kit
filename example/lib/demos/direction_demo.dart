import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// `startToEnd` follows the reading direction, so it turns around in Arabic or
/// Hebrew without extra work.
class DirectionDemo extends StatefulWidget {
  const DirectionDemo({super.key});

  @override
  State<DirectionDemo> createState() => _DirectionDemoState();
}

class _DirectionDemoState extends State<DirectionDemo> {
  bool _rightToLeft = false;

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Directions',
    builder: (context, loading) => DemoBody(
      children: [
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Right to left'),
          value: _rightToLeft,
          onChanged: (value) => setState(() => _rightToLeft = value),
        ),
        Directionality(
          textDirection: _rightToLeft ? TextDirection.rtl : TextDirection.ltr,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              for (final (direction, name) in const [
                (ShimmerDirection.startToEnd, 'startToEnd'),
                (ShimmerDirection.endToStart, 'endToStart'),
                (ShimmerDirection.topToBottom, 'topToBottom'),
                (ShimmerDirection.bottomToTop, 'bottomToTop'),
              ]) ...[
                Caption(name),
                Shimmer(
                  enabled: loading,
                  style: ShimmerStyle(direction: direction),
                  child: const Card(
                    margin: EdgeInsets.zero,
                    child: Padding(
                      padding: EdgeInsets.all(16),
                      child: Row(
                        spacing: 16,
                        children: [
                          Icon(Icons.terrain, size: 72),
                          Expanded(child: Text('Steep at first, then gentle all the way down to the old mill.')),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    ),
  );
}
