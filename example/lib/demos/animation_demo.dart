import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Timing through `ShimmerStyle`, or a position that you control yourself.
class AnimationDemo extends StatefulWidget {
  const AnimationDemo({super.key});

  @override
  State<AnimationDemo> createState() => _AnimationDemoState();
}

class _AnimationDemoState extends State<AnimationDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _position = AnimationController(vsync: this, value: 0.5);

  double _seconds = 1.5;
  double _pause = 0;
  int _loops = ShimmerStyle.forever;
  bool _reverse = false;
  bool _eased = false;
  bool _paused = false;

  @override
  void dispose() {
    _position.dispose();
    super.dispose();
  }

  static Duration _duration(double seconds) => Duration(milliseconds: (seconds * 1000).round());

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Animation controls',
    builder: (context, loading) => DemoBody(
      children: [
        Shimmer(
          enabled: loading,
          paused: _paused,
          style: ShimmerStyle(
            duration: _duration(_seconds),
            pause: _duration(_pause),
            loops: _loops,
            reverse: _reverse,
            curve: _eased ? Curves.easeInOut : Curves.linear,
          ),
          child: const _Sample(),
        ),
        LabeledSlider(
          label: 'One sweep',
          valueText: '${_seconds.toStringAsFixed(1)} s',
          value: _seconds,
          min: 0.5,
          max: 4,
          onChanged: (value) => setState(() => _seconds = value),
        ),
        LabeledSlider(
          label: 'Pause between sweeps',
          valueText: '${_pause.toStringAsFixed(1)} s',
          value: _pause,
          min: 0,
          max: 3,
          onChanged: (value) => setState(() => _pause = value),
        ),
        SegmentedButton<int>(
          segments: const [
            ButtonSegment(value: 1, label: Text('Once')),
            ButtonSegment(value: 3, label: Text('3 times')),
            ButtonSegment(value: ShimmerStyle.forever, label: Text('Forever')),
          ],
          selected: {_loops},
          onSelectionChanged: (value) => setState(() => _loops = value.first),
        ),
        for (final (label, value, change) in <(String, bool, ValueChanged<bool>)>[
          ('Back and forth', _reverse, (value) => _reverse = value),
          ('Ease in and out', _eased, (value) => _eased = value),
          ('Paused', _paused, (value) => _paused = value),
        ])
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(label),
            value: value,
            onChanged: (value) => setState(() => change(value)),
          ),
        const Divider(),
        const Caption('Driven by your own animation'),
        Shimmer(enabled: loading, animation: _position, child: const _Sample()),
        AnimatedBuilder(
          animation: _position,
          builder: (context, _) => LabeledSlider(
            label: 'Position',
            valueText: '${(_position.value * 100).round()}%',
            value: _position.value,
            min: 0,
            max: 1,
            onChanged: (value) => _position.value = value,
          ),
        ),
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: OutlinedButton(
            onPressed: () {
              _position.value = 0;
              _position.animateTo(1, duration: const Duration(seconds: 2));
            },
            child: const Text('Play once'),
          ),
        ),
      ],
    ),
  );
}

class _Sample extends StatelessWidget {
  const _Sample();

  @override
  Widget build(BuildContext context) => const Card(
    margin: EdgeInsets.zero,
    child: ListTile(
      leading: Icon(Icons.hiking, size: 40),
      title: Text('Up through the pines'),
      subtitle: Text('Back along the river before breakfast'),
    ),
  );
}
