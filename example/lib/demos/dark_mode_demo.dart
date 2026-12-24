import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Without any setup, colors follow the surroundings. A `ShimmerTheme` near the
/// top of an app sets both looks at once.
class DarkModeDemo extends StatelessWidget {
  const DarkModeDemo({super.key});

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Dark mode',
    builder: (context, loading) => DemoBody(
      children: [
        const Caption('Default colors'),
        _Panel(brightness: Brightness.light, loading: loading),
        _Panel(brightness: Brightness.dark, loading: loading),
        const Caption('Your own, through ShimmerTheme'),
        ShimmerTheme(
          style: const ShimmerStyle(baseColor: Color(0xFFCFE3DF), highlightColor: Color(0xFFF1FAF8)),
          darkStyle: const ShimmerStyle(baseColor: Color(0xFF23413C), highlightColor: Color(0xFF3A6A62)),
          child: Column(
            spacing: 16,
            children: [
              _Panel(brightness: Brightness.light, loading: loading),
              _Panel(brightness: Brightness.dark, loading: loading),
            ],
          ),
        ),
      ],
    ),
  );
}

class _Panel extends StatelessWidget {
  const _Panel({required this.brightness, required this.loading});

  final Brightness brightness;
  final bool loading;

  @override
  Widget build(BuildContext context) => Theme(
    data: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2C5650), brightness: brightness),
    ),
    child: Material(
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      child: Shimmer(
        enabled: loading,
        child: ListTile(
          leading: Icon(brightness == Brightness.dark ? Icons.nightlight : Icons.wb_sunny),
          title: Text(brightness == Brightness.dark ? 'Dark surroundings' : 'Light surroundings'),
          subtitle: const Text('Detected from the text color'),
        ),
      ),
    ),
  );
}
