import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Cards keep their background, so the page already has its final structure.
class DashboardDemo extends StatelessWidget {
  const DashboardDemo({super.key});

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Dashboard',
    builder: (context, loading) => DemoBody(
      children: [
        Shimmer(
          enabled: loading,
          semanticsLabel: 'Loading dashboard',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 12,
            children: [
              // Headings do not depend on the data, so they can stay.
              const ShimmerHint.keep(child: Caption('This week')),
              const Row(
                spacing: 12,
                children: [
                  Expanded(
                    child: _Stat(icon: Icons.route, value: '42 km', label: 'Distance'),
                  ),
                  Expanded(
                    child: _Stat(icon: Icons.timer_outlined, value: '5 h', label: 'Moving'),
                  ),
                ],
              ),
              Card(
                margin: EdgeInsets.zero,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    spacing: 16,
                    children: [
                      const Text('Distance per day'),
                      SizedBox(height: 120, child: _bars(context)),
                    ],
                  ),
                ),
              ),
              const ShimmerHint.keep(child: Caption('Latest')),
              for (final (icon, name, distance) in const [
                (Icons.directions_run, 'Morning loop', '8.2 km'),
                (Icons.directions_bike, 'To the harbor', '21.4 km'),
                (Icons.rowing, 'Lake crossing', '3.1 km'),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon),
                  title: Text(name),
                  trailing: Text(distance),
                ),
            ],
          ),
        ),
      ],
    ),
  );

  Widget _bars(BuildContext context) => Row(
    crossAxisAlignment: CrossAxisAlignment.end,
    spacing: 8,
    children: [
      for (final share in const [0.4, 0.7, 0.3, 0.9, 0.55, 1.0, 0.6])
        Expanded(
          child: FractionallySizedBox(
            heightFactor: share,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primary,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
              ),
            ),
          ),
        ),
    ],
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Card(
    margin: EdgeInsets.zero,
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 4,
        children: [
          Icon(icon),
          Text(value, style: Theme.of(context).textTheme.headlineSmall),
          Text(label),
        ],
      ),
    ),
  );
}
