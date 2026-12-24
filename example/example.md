# Example

```dart
import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

void main() => runApp(const MaterialApp(home: ContactPage()));

class ContactPage extends StatefulWidget {
  const ContactPage({super.key});

  @override
  State<ContactPage> createState() => _ContactPageState();
}

class _ContactPageState extends State<ContactPage> {
  bool _loading = true;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: Shimmer(
        enabled: _loading,
        semanticsLabel: 'Loading contact',
        child: const Card(
          child: ListTile(
            leading: Icon(Icons.person, size: 40),
            title: Text('Maya Lindqvist'),
            subtitle: Text('Trail runner, Umeå'),
          ),
        ),
      ),
    ),
    floatingActionButton: FloatingActionButton(
      onPressed: () => setState(() => _loading = !_loading),
      child: const Icon(Icons.refresh),
    ),
  );
}
```

This folder also contains an app with fifteen screens, each in its own file under `lib/demos/`: basic use, existing widgets, text, images, a profile, a product card, a list, a grid, a dashboard, a nested layout, gradients, directions, dark mode, animation controls and custom compositions.

```bash
flutter run
```
