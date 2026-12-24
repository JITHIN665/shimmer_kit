import 'dart:math' as math;

import 'package:flutter/material.dart';

/// The frame around every demo: a title, and a switch between loading and
/// loaded.
class DemoPage extends StatefulWidget {
  const DemoPage({super.key, required this.title, required this.builder});

  final String title;
  final Widget Function(BuildContext context, bool loading) builder;

  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  bool _loading = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.title)),
    body: widget.builder(context, _loading),
    bottomNavigationBar: Material(
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: SafeArea(
        top: false,
        child: SwitchListTile(
          title: const Text('Loading'),
          value: _loading,
          onChanged: (value) => setState(() => _loading = value),
        ),
      ),
    ),
  );
}

/// Side margins that keep content readable on wide screens.
EdgeInsets pagePadding(BuildContext context) =>
    EdgeInsets.symmetric(horizontal: math.max(16, (MediaQuery.sizeOf(context).width - 640) / 2), vertical: 16);

/// A scrolling column of [children] with even gaps.
class DemoBody extends StatelessWidget {
  const DemoBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    padding: pagePadding(context),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: 16, children: children),
  );
}

/// A small heading above part of a demo.
class Caption extends StatelessWidget {
  const Caption(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Text(text, style: Theme.of(context).textTheme.titleSmall);
}

/// A slider with its name and current value.
class LabeledSlider extends StatelessWidget {
  const LabeledSlider({
    super.key,
    required this.label,
    required this.valueText,
    required this.value,
    required this.min,
    required this.max,
    required this.onChanged,
  });

  final String label;
  final String valueText;
  final double value;
  final double min;
  final double max;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(
        children: [
          Expanded(child: Text(label)),
          Text(valueText),
        ],
      ),
      Slider(
        value: value,
        min: min,
        max: max,
        semanticFormatterCallback: (_) => '$label $valueText',
        onChanged: onChanged,
      ),
    ],
  );
}
