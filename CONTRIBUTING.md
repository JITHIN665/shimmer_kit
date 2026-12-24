# Contributing

Bug reports are most useful with a small widget that shows the problem, your Flutter version and the platform.

## Before opening a pull request

```bash
dart format lib test example
flutter analyze
flutter test --exclude-tags golden
flutter test --exclude-tags golden --platform chrome
(cd example && flutter test)
```

- Add a test that fails without your change.
- Document every public member.
- Import only `widgets.dart` and lower layers in `lib/`, never Material or Cupertino.
- Add no dependencies.
- Discuss API changes in an issue first. Note them in `CHANGELOG.md`.

## Reference images

Text is drawn slightly differently on each system, so the images are compared on macOS with Flutter 3.38.9:

```bash
flutter test --tags golden
flutter test --tags golden --update-goldens
```

Look at every changed image before committing it.

## Performance changes

Measure before and after with the app in `benchmark/`, and see its README. Trust only differences that appear in both run orders.

## Where things are

| Folder in `lib/src` | |
|---|---|
| `widgets` | Public widgets |
| `style` | Style, defaults and the geometry of the sweep |
| `skeleton` | Reads the laid-out child and decides what to draw |
| `rendering` | Draws the skeleton, handles input, and rests while unseen |
| `animation` | The clock that keeps shimmers in step |

## Versions

During 0.x, breaking changes raise the minor version. From 1.0 they need a major version, after a deprecation period.
