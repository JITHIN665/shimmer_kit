import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// The smallest useful example. The skeleton comes from the real widgets.
class BasicDemo extends StatelessWidget {
  const BasicDemo({super.key});

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Basic',
    builder: (context, loading) => DemoBody(
      children: [
        Shimmer(
          enabled: loading,
          semanticsLabel: 'Loading contact',
          child: const Card(
            child: ListTile(
              leading: CircleAvatar(backgroundImage: AssetImage('assets/morning.jpg')),
              title: Text('Maya Lindqvist'),
              subtitle: Text('Trail runner, Umeå'),
              trailing: Icon(Icons.call),
            ),
          ),
        ),
      ],
    ),
  );
}
