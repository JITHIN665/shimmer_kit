import 'package:flutter/material.dart';

import 'demos/animation_demo.dart';
import 'demos/basic_demo.dart';
import 'demos/composition_demo.dart';
import 'demos/dark_mode_demo.dart';
import 'demos/dashboard_demo.dart';
import 'demos/direction_demo.dart';
import 'demos/existing_widgets_demo.dart';
import 'demos/gradient_demo.dart';
import 'demos/grid_demo.dart';
import 'demos/image_demo.dart';
import 'demos/list_demo.dart';
import 'demos/nested_demo.dart';
import 'demos/product_demo.dart';
import 'demos/profile_demo.dart';
import 'demos/text_demo.dart';

void main() => runApp(const ExampleApp());

/// One entry on the home screen.
typedef Demo = ({String title, String summary, IconData icon, WidgetBuilder page});

final List<Demo> demos = [
  (title: 'Basic', summary: 'Wrap a widget, done', icon: Icons.auto_awesome, page: (_) => const BasicDemo()),
  (
    title: 'Existing widgets',
    summary: 'Buttons, switches, chips and fields',
    icon: Icons.widgets_outlined,
    page: (_) => const ExistingWidgetsDemo(),
  ),
  (title: 'Text', summary: 'One bar per real line', icon: Icons.notes, page: (_) => const TextDemo()),
  (title: 'Images', summary: 'Until each picture arrives', icon: Icons.image_outlined, page: (_) => const ImageDemo()),
  (title: 'Profile', summary: 'A page with a header', icon: Icons.person_outline, page: (_) => const ProfileDemo()),
  (
    title: 'Product card',
    summary: 'Merged, hidden and kept parts',
    icon: Icons.shopping_bag_outlined,
    page: (_) => const ProductDemo(),
  ),
  (title: 'List', summary: 'Scrolls while it loads', icon: Icons.list, page: (_) => const ListDemo()),
  (title: 'Grid', summary: 'One wave across all tiles', icon: Icons.grid_view, page: (_) => const GridDemo()),
  (
    title: 'Dashboard',
    summary: 'Numbers, a chart and a feed',
    icon: Icons.insights,
    page: (_) => const DashboardDemo(),
  ),
  (
    title: 'Complex nested layout',
    summary: 'Lists in lists, loading in stages',
    icon: Icons.account_tree_outlined,
    page: (_) => const NestedDemo(),
  ),
  (
    title: 'Custom gradients',
    summary: 'Colors, width and angle',
    icon: Icons.gradient,
    page: (_) => const GradientDemo(),
  ),
  (
    title: 'Directions',
    summary: 'Horizontal, vertical and right to left',
    icon: Icons.swap_calls,
    page: (_) => const DirectionDemo(),
  ),
  (
    title: 'Dark mode',
    summary: 'Detected, or styled by you',
    icon: Icons.dark_mode_outlined,
    page: (_) => const DarkModeDemo(),
  ),
  (
    title: 'Animation controls',
    summary: 'Speed, pauses, loops and seeking',
    icon: Icons.tune,
    page: (_) => const AnimationDemo(),
  ),
  (
    title: 'Custom compositions',
    summary: 'Skeletons built by hand, and masks',
    icon: Icons.extension_outlined,
    page: (_) => const CompositionDemo(),
  ),
];

class ExampleApp extends StatelessWidget {
  const ExampleApp({super.key});

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF2C5650), brightness: brightness),
  );

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'shimmer_kit',
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: const HomePage(),
  );
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('shimmer_kit')),
    body: ListView.builder(
      itemCount: demos.length,
      itemBuilder: (context, index) {
        final demo = demos[index];
        return ListTile(
          leading: Icon(demo.icon),
          title: Text(demo.title),
          subtitle: Text(demo.summary),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: demo.page)),
        );
      },
    ),
  );
}
