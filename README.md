# shimmer_kit

Turns your real widgets into an animated loading skeleton. There is no second layout to build or keep in sync.

- **Uses your real layout.** Text becomes one bar per line, images keep their shape, cards keep their background. Nothing moves when loading ends.
- **In step by default.** Separate shimmers move together, or share one highlight that crosses the whole screen.
- **Adjustable.** Keep, hide, merge or replace any part, or build a skeleton by hand.
- **No design system needed.** Works with Material, Cupertino or your own widgets. Depends only on Flutter.
- **Rests when unseen.** Shimmers that are scrolled away or in a hidden tab stop animating.
- **Accessible.** Follows the reduced motion setting and hides placeholder text from screen readers.

![Three screens, first as skeletons and then loaded](screenshots/overview.gif)

## Quick start

```bash
flutter pub add shimmer_kit
```

Wrap a widget, and turn `enabled` off when the data arrives:

```dart
import 'package:shimmer_kit/shimmer_kit.dart';

Shimmer(
  enabled: user == null,
  child: UserCard(user: user ?? const User(name: 'Somebody Here')),
)
```

The child is really built and laid out while loading, so give it placeholder data of about the right length. If that is not possible, see [`ShimmerHint.replace`](#adjusting-the-result).

Requires Flutter 3.38.1 or later.

## Examples

Each picture was made from the code below it. `loading` is a `bool` in your state.

### Any widget

Wrap it. Text, pictures and icons become shapes, and the card stays a card.

![Any widget, loading and loaded](doc/images/card.gif)

```dart
Shimmer(
  enabled: loading,
  child: const Card(
    child: ListTile(
      leading: CircleAvatar(backgroundImage: AssetImage('assets/morning.jpg')),
      title: Text('Maya Lindqvist'),
      subtitle: Text('Trail runner, Umeå'),
      trailing: Icon(Icons.call),
    ),
  ),
)
```

### Text

One bar for each real line, as long as the line.

![Text, loading and loaded](doc/images/text.gif)

```dart
Shimmer(
  enabled: loading,
  child: const Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text('The quiet side of the lake', style: TextStyle(fontSize: 20)),
      SizedBox(height: 8),
      Text('The ferry runs twice a day until October. After that, the north shore belongs to those who walk.'),
    ],
  ),
)
```

### Pictures

A picture keeps its size and its clip, whether rounded, round or any other shape.

![Pictures, loading and loaded](doc/images/image.gif)

```dart
Shimmer(
  enabled: loading,
  child: Row(
    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
    children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: Image.asset('assets/lake.jpg', width: 140, height: 96, fit: BoxFit.cover),
      ),
      ClipOval(child: Image.asset('assets/dusk.jpg', width: 96, height: 96, fit: BoxFit.cover)),
    ],
  ),
)
```

For a picture from the network, show the shimmer until its first frame arrives:

```dart
Image.network(
  url,
  width: 96,
  height: 96,
  fit: BoxFit.cover,
  frameBuilder: (context, child, frame, wasSynchronouslyLoaded) => Shimmer(enabled: frame == null, child: child),
  // Without this, a failed image would shimmer forever.
  errorBuilder: (context, error, stackTrace) => const Icon(Icons.broken_image_outlined),
)
```

Give the image a size. Before it loads, Flutter does not know it.

### Buttons and controls

Buttons turn solid in their own shape. A switch becomes a block, and a chip shows only its label.

![Buttons and controls, loading and loaded](doc/images/controls.gif)

```dart
Shimmer(
  enabled: loading,
  child: Column(
    children: [
      Row(
        spacing: 8,
        children: [
          FilledButton(onPressed: () {}, child: const Text('Save')),
          OutlinedButton(onPressed: () {}, child: const Text('Preview')),
          const Chip(label: Text('Hiking')),
        ],
      ),
      SwitchListTile(
        contentPadding: EdgeInsets.zero,
        title: const Text('Notifications'),
        value: true,
        onChanged: (value) {},
      ),
    ],
  ),
)
```

### Lists

Use `SliverShimmer` in a `CustomScrollView`. The user can scroll while it loads. A `Shimmer` around a whole `ListView` works too, but blocks scrolling until loading ends.

![Lists, loading and loaded](doc/images/list.gif)

```dart
CustomScrollView(
  slivers: [
    SliverShimmer(
      enabled: loading,
      sliver: SliverList.builder(
        itemCount: 20,
        itemBuilder: (context, index) => ListTile(
          leading: const Icon(Icons.mail_outline),
          title: Text('Message ${index + 1}'),
          subtitle: const Text('Let me know if that works.'),
        ),
      ),
    ),
  ],
)
```

### One wave across many

Each tile has its own `Shimmer`. With `wave`, a single highlight crosses all of them.

![One wave across many, loading and loaded](doc/images/wave.gif)

```dart
ShimmerTheme(
  wave: true,
  child: Row(
    spacing: 12,
    children: [
      for (final picture in ['morning', 'dusk', 'lake'])
        Expanded(
          child: Shimmer(
            enabled: loading,
            child: Column(
              spacing: 8,
              children: [
                Image.asset('assets/$picture.jpg', height: 90, fit: BoxFit.cover),
                Text(picture),
              ],
            ),
          ),
        ),
    ],
  ),
)
```

## Adjusting the result

Put a `ShimmerHint` around part of the child. It has no effect once loading ends.

### `ShimmerHint.keep`

Shows the real widget while the rest loads. It can be tapped and focused.

![ShimmerHint.keep, loading and loaded](doc/images/keep.gif)

```dart
Shimmer(
  enabled: loading,
  child: ListTile(
    title: const Text('Evening print, framed'),
    subtitle: const Text('Ships within three days'),
    trailing: ShimmerHint.keep(
      child: IconButton(onPressed: () {}, icon: const Icon(Icons.favorite_border)),
    ),
  ),
)
```

### `ShimmerHint.merge`

Draws everything inside as one shape. Without it, only the letters in this avatar would become a placeholder.

![ShimmerHint.merge, loading and loaded](doc/images/merge.gif)

```dart
Shimmer(
  enabled: loading,
  child: const ListTile(
    leading: ShimmerHint.merge(
      borderRadius: BorderRadius.all(Radius.circular(20)),
      child: CircleAvatar(child: Text('TA')),
    ),
    title: Text('Tomás Arriaga'),
    subtitle: Text('Boat builder in Puerto Montt'),
  ),
)
```

### `ShimmerHint.hide`

Leaves the space empty while loading.

![ShimmerHint.hide, loading and loaded](doc/images/hide.gif)

```dart
Shimmer(
  enabled: loading,
  child: const ListTile(
    title: Text('Lake crossing'),
    subtitle: Text('3.1 km'),
    trailing: ShimmerHint.hide(child: Chip(label: Text('New'))),
  ),
)
```

### `ShimmerHint.replace`

Shows your placeholder, and builds the real widget only once loading ends. Use it when the widget cannot be built without its data.

![ShimmerHint.replace, loading and loaded](doc/images/replace.gif)

```dart
Shimmer(
  enabled: loading,
  child: ListTile(
    title: const Text('Total'),
    trailing: ShimmerHint.replace(
      placeholder: const ShimmerText(width: 72),
      builder: (context) => Text(order!.price),
    ),
  ),
)
```

## Without a real widget

### `ShimmerBox` and `ShimmerText`

Build a skeleton by hand when there is no real widget yet. They join the `Shimmer` around them, or animate alone.

![ShimmerBox and ShimmerText, as a skeleton](doc/images/by_hand.gif)

```dart
const Shimmer(
  child: Column(
    spacing: 16,
    children: [
      Row(
        spacing: 12,
        children: [
          ShimmerBox.circle(size: 48),
          Expanded(child: ShimmerText(lines: 2)),
        ],
      ),
      Row(
        spacing: 12,
        children: [
          Expanded(child: ShimmerBox(height: 56, borderRadius: BorderRadius.all(Radius.circular(12)))),
          ShimmerBox.shape(width: 96, height: 40, shape: StadiumBorder()),
          ShimmerBox.shape(width: 56, height: 56, shape: StarBorder()),
        ],
      ),
    ],
  ),
)
```

### `Shimmer.mask`

Colors the pixels of a logo or a title instead of replacing them.

![Shimmer.mask, loading and loaded](doc/images/mask.gif)

```dart
Shimmer.mask(
  enabled: loading,
  style: const ShimmerStyle(baseColor: Color(0xFF2C5650), highlightColor: Color(0xFF9AD0C2)),
  child: const Text('Northshore', style: TextStyle(fontSize: 40, fontWeight: FontWeight.bold)),
)
```

## Style

Set a `ShimmerStyle` on one shimmer, or on many with `ShimmerTheme`. These examples share a small tile:

```dart
class PlaceTile extends StatelessWidget {
  const PlaceTile({super.key});

  @override
  Widget build(BuildContext context) => const ListTile(
    leading: Icon(Icons.landscape, size: 48),
    title: Text('A place worth the climb'),
    subtitle: Text('Two hours from the bus'),
  );
}
```

### Colors and gradients

Set two colors, or a gradient for more. `angle` tilts the highlight.

![Colors and gradients, loading and loaded](doc/images/colors.gif)

```dart
Column(
  spacing: 16,
  children: [
    Shimmer(
      enabled: loading,
      style: const ShimmerStyle(baseColor: Color(0xFFE8C9A0), highlightColor: Color(0xFFFFF4E0)),
      child: const PlaceTile(),
    ),
    Shimmer(
      enabled: loading,
      style: const ShimmerStyle(
        angle: 0.35,
        gradient: LinearGradient(
          colors: [Color(0xFF4B3F72), Color(0xFFF2A07B), Color(0xFFFFE3B8), Color(0xFF4B3F72)],
        ),
      ),
      child: const PlaceTile(),
    ),
  ],
)
```

### Direction

`startToEnd`, `endToStart`, `topToBottom` or `bottomToTop`. The first two follow the reading direction.

![Direction, loading and loaded](doc/images/direction.gif)

```dart
Shimmer(
  enabled: loading,
  style: const ShimmerStyle(direction: ShimmerDirection.topToBottom),
  child: const PlaceTile(),
)
```

### Dark mode

Light or dark is detected from the text color around the shimmer. `ShimmerTheme` sets your own colors for both, for every shimmer below it.

![Dark mode, loading and loaded](doc/images/dark.gif)

```dart
ShimmerTheme(
  style: const ShimmerStyle(baseColor: Color(0xFFCFE3DF), highlightColor: Color(0xFFF1FAF8)),
  darkStyle: const ShimmerStyle(baseColor: Color(0xFF23413C), highlightColor: Color(0xFF3A6A62)),
  child: Shimmer(enabled: loading, child: const PlaceTile()),
)
```

Set `ShimmerTheme.brightness` to decide it yourself.

### All style options

| `ShimmerStyle` | Default | |
|---|---|---|
| `baseColor`, `highlightColor` | Grays for light or dark | |
| `highlightWidth` | 0.6 | Share of the sweep, up to 1 |
| `gradient` | | Several colors, instead of the three above |
| `direction` | `startToEnd` | Follows the reading direction |
| `angle` | 0 | Tilt in radians |
| `duration`, `pause` | 1.5 s, none | One sweep, and the rest after it |
| `curve` | `Curves.linear` | |
| `loops` | `ShimmerStyle.forever` | Number of sweeps |
| `reverse` | false | Back and forth |
| `boneRadius` | 4 | Corners of shapes without their own |

## Animation

Two diagonal sweeps with a rest between them, then still:

```dart
const Shimmer(
  style: ShimmerStyle(
    angle: 0.35,
    duration: Duration(milliseconds: 1200),
    pause: Duration(milliseconds: 600),
    curve: Curves.easeInOut,
    loops: 2,
  ),
  child: ShimmerBox(height: 80),
)
```

`paused: true` freezes a shimmer. To control the position yourself, pass an `animation` that runs from 0 to 1, such as an `AnimationController`. It replaces the timing in the style.

Shimmers with the same timing move in step. Those with a limited number of loops start on their own.

## Accessibility

- With reduced motion turned on, the skeleton stands still.
- While loading, screen readers skip the placeholder content. Set `semanticsLabel`, for example to "Loading profile", to have something read instead. Nothing is read by default, because the package has no translations.
- Taps and keyboard focus are blocked while loading, except in `ShimmerHint.keep`. Set `ignorePointer: false` to allow taps.
- `Shimmer.mask` changes neither input nor what screen readers see.

## Testing

An endless animation never settles, so `pumpAndSettle` times out. Use `pump` with a duration, or freeze the shimmer:

```dart
await tester.pumpWidget(ShimmerTheme(paused: true, child: app));
```

For golden tests, pass `animation: const AlwaysStoppedAnimation(0.5)`.

## Known limitations

- A `CustomPaint` becomes one block, because its drawing cannot be read. Use a hint for something better.
- If something inside the child changes without the `Shimmer` being rebuilt or laid out, the skeleton catches up at the next sweep. When it is paused, or under reduced motion, it waits for the next rebuild.
- `Shimmer.mask` needs an offscreen layer. Avoid using many at once.

## Performance

- A shimmer that is scrolled out of view or in a hidden tab produces no frames. With 100 of them on a page, the app's processor use stayed at 0 to 0.5%.
- The child is read when it is rebuilt, laid out or scrolled, and once per sweep. Between those, each frame only redraws the shapes.
- With `enabled: false` there is no animation, timer or extra drawing.
- For long lists prefer `SliverShimmer`, which reads and draws only what is on screen.

Measured on an Apple M4 MacBook Air with Flutter 3.41.9 in profile mode. Phones have not been measured yet.

## Compatibility

- Flutter 3.38.1 or later, on every platform Flutter supports. The package has no platform code.
- Tested automatically on macOS and in Chrome with Flutter 3.38.9, 3.41.9 and 3.50.4.
- Works with Flutter's built-in Material and Cupertino libraries, and with the separate `material_ui` and `cupertino_ui` packages.
- The example app was also run on an iPhone simulator, an Android emulator and the web, including WebAssembly.
- Not tested yet: physical phones, Windows and Linux.

## API reference

| Class | Purpose |
|---|---|
| `Shimmer` | Shows its child as a skeleton. `Shimmer.mask` colors its pixels instead |
| `SliverShimmer` | The same for slivers |
| `ShimmerHint` | Adjusts part of a skeleton |
| `ShimmerBox` | One shape. Also `.circle` and `.shape` |
| `ShimmerText` | Lines as tall as real text |
| `ShimmerStyle` | Colors, direction and timing |
| `ShimmerTheme` | Style, wave and animation for everything below it |
| `ShimmerDirection` | The four directions |

Every member is documented in the API docs.

## FAQ

**Why does my widget crash while loading?**
It is really built, so it needs data. Pass placeholder data, or use `ShimmerHint.replace`.

**Why can't I scroll my list while it loads?**
`Shimmer` blocks touch input. Use `SliverShimmer`.

**Why is only the letter of my avatar a placeholder?**
Backgrounds that hold content are kept, as on a card. Wrap the avatar in `ShimmerHint.merge`.

**Does my widget keep its state?**
Yes, turning `enabled` on or off does not recreate it. The exception is the content of `ShimmerHint.replace`.

**Why does nothing move?**
Reduced motion may be turned on, a `ShimmerTheme` may be paused, or `loops` has been reached.

## Example

The [example app](example) has fifteen screens: text, images, lists, grids, a dashboard, dark mode, animation controls and more.

## Contributing

Bug reports and pull requests are welcome. See [CONTRIBUTING.md](CONTRIBUTING.md).

## License

BSD 3-Clause or MIT, whichever you prefer. See [LICENSE](LICENSE).
