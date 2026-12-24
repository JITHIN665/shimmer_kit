import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// Placeholder data gives the skeleton its shape before the real data exists.
class ProfileDemo extends StatelessWidget {
  const ProfileDemo({super.key});

  static const _placeholder = Profile('Somebody Here', 'What they do, and where', 100, 100, 10);
  static const _loaded = Profile('Tomás Arriaga', 'Boat builder in Puerto Montt', 312, 1840, 27);

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Profile',
    builder: (context, loading) => DemoBody(
      children: [
        Shimmer(
          enabled: loading,
          semanticsLabel: 'Loading profile',
          child: ProfileHeader(profile: loading ? _placeholder : _loaded),
        ),
      ],
    ),
  );
}

class Profile {
  const Profile(this.name, this.about, this.following, this.followers, this.projects);

  final String name;
  final String about;
  final int following;
  final int followers;
  final int projects;
}

class ProfileHeader extends StatelessWidget {
  const ProfileHeader({super.key, required this.profile});

  final Profile profile;

  @override
  Widget build(BuildContext context) {
    final styles = Theme.of(context).textTheme;
    Widget count(int value, String label) => Column(
      children: [
        Text('$value', style: styles.titleMedium),
        Text(label, style: styles.bodySmall),
      ],
    );
    return Column(
      spacing: 16,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Image.asset(
            'assets/lake.jpg',
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
            excludeFromSemantics: true,
          ),
        ),
        // Merged, since a letter inside a circle makes a poor placeholder.
        const ShimmerHint.merge(
          borderRadius: BorderRadius.all(Radius.circular(44)),
          child: CircleAvatar(radius: 44, child: Text('TA', style: TextStyle(fontSize: 28))),
        ),
        Text(profile.name, style: styles.headlineSmall),
        Text(profile.about, textAlign: TextAlign.center),
        Wrap(
          spacing: 32,
          runSpacing: 8,
          alignment: WrapAlignment.center,
          children: [
            count(profile.following, 'Following'),
            count(profile.followers, 'Followers'),
            count(profile.projects, 'Projects'),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            FilledButton(onPressed: () {}, child: const Text('Follow')),
            OutlinedButton(onPressed: () {}, child: const Text('Message')),
          ],
        ),
      ],
    );
  }
}
