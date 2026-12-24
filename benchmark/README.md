# Benchmark

Compares shimmer_kit with `shimmer` and `skeletonizer` on the same content. Not part of the published package.

```bash
flutter build macos --profile
python3 tool/bench.py build/macos/Build/Products/Profile/shimmer_benchmark.app/Contents/MacOS/shimmer_benchmark results/mine.json
```

One pass takes about 75 seconds. Leave the window uncovered. Add `REVERSE=1` for a second pass in the opposite order, and only trust differences that appear in both. Cases marked `INVALID` were throttled by the system.

`ONLY=100cards_100:kit` runs selected cases, and `MS=5000` measures each for longer.

## Integration test

Runs a small feed on a real device, simulator or desktop: typing, tapping, scrolling and navigating while it loads, and counting frames.

```bash
flutter test integration_test/app_test.dart -d macos
```
