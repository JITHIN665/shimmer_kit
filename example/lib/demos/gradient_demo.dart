import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Two colors are usually enough. A gradient gives full control.
class GradientDemo extends StatefulWidget {
  const GradientDemo({super.key});

  @override
  State<GradientDemo> createState() => _GradientDemoState();
}

class _GradientDemoState extends State<GradientDemo> {
  double _width = 0.6;
  double _degrees = 20;

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Custom gradients',
    builder: (context, loading) => DemoBody(
      children: [
        for (final (name, style) in [
          (
            'Two colors',
            ShimmerStyle(
              baseColor: const Color(0xFFE8C9A0),
              highlightColor: const Color(0xFFFFF4E0),
              highlightWidth: _width,
            ),
          ),
          (
            'Strong contrast',
            ShimmerStyle(
              baseColor: const Color(0xFF2C5650),
              highlightColor: const Color(0xFF9AD0C2),
              highlightWidth: _width,
            ),
          ),
          (
            'A gradient with several colors',
            const ShimmerStyle(
              gradient: LinearGradient(
                colors: [Color(0xFF4B3F72), Color(0xFFF2A07B), Color(0xFFFFE3B8), Color(0xFF4B3F72)],
                stops: [0, 0.45, 0.6, 1],
              ),
            ),
          ),
        ]) ...[
          Caption(name),
          Shimmer(
            enabled: loading,
            // One style for the angle, merged with the colors above.
            style: style.merge(ShimmerStyle(angle: _degrees * math.pi / 180)),
            child: const _Sample(),
          ),
        ],
        const Divider(),
        LabeledSlider(
          label: 'Highlight width',
          valueText: '${(_width * 100).round()}%',
          value: _width,
          min: 0.1,
          max: 1,
          onChanged: (value) => setState(() => _width = value),
        ),
        LabeledSlider(
          label: 'Angle',
          valueText: '${_degrees.round()}°',
          value: _degrees,
          min: -60,
          max: 60,
          onChanged: (value) => setState(() => _degrees = value),
        ),
      ],
    ),
  );
}

class _Sample extends StatelessWidget {
  const _Sample();

  @override
  Widget build(BuildContext context) => const ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Icon(Icons.landscape, size: 48),
    title: Text('A place worth the climb'),
    subtitle: Text('Two hours from the last bus stop'),
  );
}
