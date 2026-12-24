import 'package:flutter/material.dart';
import 'package:shimmer_kit/shimmer_kit.dart';

import '../demo_page.dart';

/// A placeholder for each image until its own first frame is ready.
class ImageDemo extends StatelessWidget {
  const ImageDemo({super.key});

  @override
  Widget build(BuildContext context) => DemoPage(
    title: 'Images',
    builder: (context, loading) => DemoBody(
      children: [
        const Caption('Rounded'),
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 3 / 2,
            child: LoadingImage('assets/morning.jpg', loading: loading),
          ),
        ),
        const Caption('Round, tilted and cut'),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            ClipOval(child: LoadingImage('assets/dusk.jpg', loading: loading, size: 88)),
            Transform.rotate(angle: 0.12, child: LoadingImage('assets/lake.jpg', loading: loading, size: 80)),
            ClipPath(
              clipper: const ShapeBorderClipper(shape: StarBorder(points: 6, innerRadiusRatio: 0.7)),
              child: LoadingImage('assets/morning.jpg', loading: loading, size: 88),
            ),
          ],
        ),
      ],
    ),
  );
}

/// With `Image.network` this works the same way. Leave out [loading] then:
/// `frame` is null until the picture has arrived.
class LoadingImage extends StatelessWidget {
  const LoadingImage(this.asset, {super.key, required this.loading, this.size});

  final String asset;
  final bool loading;
  final double? size;

  @override
  Widget build(BuildContext context) => Image.asset(
    asset,
    width: size,
    height: size,
    fit: BoxFit.cover,
    excludeFromSemantics: true,
    frameBuilder: (context, child, frame, _) => Shimmer(enabled: loading || frame == null, child: child),
  );
}
