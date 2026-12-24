import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Ready-made widgets need no preparation. Their state survives loading: move
/// the switch or type something, then load again.
class ExistingWidgetsDemo extends StatefulWidget {
  const ExistingWidgetsDemo({super.key});

  @override
  State<ExistingWidgetsDemo> createState() => _ExistingWidgetsDemoState();
}

class _ExistingWidgetsDemoState extends State<ExistingWidgetsDemo> {
  bool _notify = true;
  bool _agree = false;
  double _volume = 0.4;

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Existing widgets',
    builder: (context, loading) => DemoBody(
      children: [
        Shimmer(
          enabled: loading,
          semanticsLabel: 'Loading settings',
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 16,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  FilledButton(onPressed: () {}, child: const Text('Save')),
                  OutlinedButton(onPressed: () {}, child: const Text('Preview')),
                  TextButton(onPressed: () {}, child: const Text('Cancel')),
                  CupertinoButton.filled(onPressed: () {}, child: const Text('Cupertino')),
                ],
              ),
              const Wrap(
                spacing: 8,
                children: [
                  Chip(label: Text('Hiking')),
                  Chip(avatar: Icon(Icons.water), label: Text('Rowing')),
                ],
              ),
              const TextField(
                decoration: InputDecoration(labelText: 'Display name', border: OutlineInputBorder()),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Notifications'),
                subtitle: const Text('Only for replies'),
                value: _notify,
                onChanged: (value) => setState(() => _notify = value),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Share my routes'),
                value: _agree,
                onChanged: (value) => setState(() => _agree = value!),
              ),
              Slider(value: _volume, onChanged: (value) => setState(() => _volume = value)),
              const Divider(),
              const ListTile(
                contentPadding: EdgeInsets.zero,
                leading: Icon(Icons.map_outlined),
                title: Text('Offline maps'),
                subtitle: Text('3 regions'),
                trailing: Icon(Icons.chevron_right),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}
