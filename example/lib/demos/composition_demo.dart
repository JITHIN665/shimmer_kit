import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Skeletons without a real widget behind them, and a mask over real pixels.
class CompositionDemo extends StatelessWidget {
  const CompositionDemo({super.key});

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Custom compositions',
    builder: (context, loading) => DemoBody(
      children: [
        const Caption('A conversation, built from shapes'),
        if (loading)
          const Shimmer(
            semanticsLabel: 'Loading conversation',
            child: Column(
              spacing: 12,
              children: [
                _BubbleBones(width: 220, lines: 2),
                _BubbleBones(width: 160, lines: 1, mine: true),
                _BubbleBones(width: 240, lines: 3),
              ],
            ),
          )
        else
          const Column(
            spacing: 12,
            children: [
              _Bubble('The wind drops after four. Shall we go then?'),
              _Bubble('Yes! Bring the map', mine: true),
              _Bubble('Already packed. I will be at the jetty with the small boat and two paddles.'),
            ],
          ),
        const Divider(),
        const Caption('Any shape'),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ShimmerBox.circle(size: 56),
            ShimmerBox(width: 56, height: 56, borderRadius: BorderRadius.all(Radius.circular(12))),
            ShimmerBox.shape(width: 80, height: 40, shape: StadiumBorder()),
            ShimmerBox.shape(width: 64, height: 64, shape: StarBorder()),
          ],
        ),
        const Divider(),
        const Caption('Shimmer.mask colors the pixels of its child'),
        Center(
          child: Shimmer.mask(
            enabled: loading,
            style: const ShimmerStyle(baseColor: Color(0xFF2C5650), highlightColor: Color(0xFF9AD0C2)),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              spacing: 12,
              children: [
                Icon(Icons.sailing, size: 48),
                Flexible(
                  child: Text('Northshore', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}

class _BubbleBones extends StatelessWidget {
  const _BubbleBones({required this.width, required this.lines, this.mine = false});

  final double width;
  final int lines;
  final bool mine;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 8,
    children: [
      if (!mine) const ShimmerBox.circle(size: 32),
      Flexible(
        child: ShimmerText(width: width, lines: lines),
      ),
    ],
  );
}

class _Bubble extends StatelessWidget {
  const _Bubble(this.text, {this.mine = false});

  final String text;
  final bool mine;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisAlignment: mine ? MainAxisAlignment.end : MainAxisAlignment.start,
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 8,
      children: [
        if (!mine) const CircleAvatar(radius: 16, child: Icon(Icons.person, size: 18)),
        Flexible(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 260),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: mine ? colors.primaryContainer : colors.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(padding: const EdgeInsets.all(12), child: Text(text)),
            ),
          ),
        ),
      ],
    );
  }
}
