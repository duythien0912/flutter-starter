# Widget previews

A preview renders a real widget or page with test data, headless, and saves a PNG. It is
how you see a UI change without a device, and how you catch overflow before review.

```
make previews
open build/previews/index.html
```

The run takes about 10 seconds. Output in `build/previews/` (gitignored):

- one PNG per entry, language and device: `<entry>__<lang>_<w>x<h>.png`
- `index.html`: the gallery, grouped by entry, with every language and device in a row
- `composite.png`: every entry on the 390 px phone, vi and en side by side, in one tall image

## What it checks

Each entry renders in `vi` and `en` on a 390x844 and a 360x640 phone (`kPhone`,
`kSmallPhone`). A render fails the run when it raises `RenderFlex overflowed` or any
exception. Real fonts (Roboto and Material Icons) are loaded, so text is readable and
not placeholder squares.

The fonts come from `test/fixtures/fonts` if present, otherwise from the Flutter SDK
cache.

## Add a preview

Add a `PreviewEntry` to `test/previews/registry.dart`, or to a new file under
`test/previews/entries/` and spread the list into the registry.

```dart
PreviewEntry(
  'Profile page',
  (context) => const ProfileView(user: _user),
  group: 'Profile',
  scaffold: false, // the page has its own Scaffold
),
```

| Field | Use |
| --- | --- |
| `name` | Unique. Also the file name |
| `group` | Gallery section |
| `frameHeight` | Short components: avoids a mostly empty full-screen frame |
| `scaffold` | `false` when the builder returns its own `Scaffold` |
| `prepare` | Fake channels or DI before the pump (may be async). Register cleanup with `addTearDown` |
| `interact` | After the first render: type, tap, open a sheet. For state a page keeps itself |

Rules:

- Preview the real widget in context, not a copy drawn for the gallery.
- Cover the matrix: data empty, one, many, long text, large numbers, and each enum variant.
- Sheets and dialogs render inline in the frame. Build the sheet body widget directly.
- A Cubit-backed page: give it a fake repository or a fixed state, not the network.
  `entries/feature_previews.dart` does this for every feature screen, with the fakes and
  seeded cubits in `feature_fakes.dart`. A page that reads the cubit from `getIt` gets it
  registered in `prepare`.
- A page that pads for the status bar gets `fakeSystemInsets` in `prepare`, so the
  safe area shows as on a phone.
- Preview code lives under `test/`. Never add preview hooks to `lib/`.

## Look at the output

A green run is not enough. Open the PNGs and check for placeholder squares instead of
text, blank frames, overflow stripes and clipped content. The test font is Roboto, so
widths differ a little from the device font.

Compare against the design export for the screen, side by side.

## Files

| File | Role |
| --- | --- |
| `previews_test.dart` | Runner: renders every entry, writes the gallery |
| `registry.dart` | List of entries |
| `entries/` | Entry definitions (`shared_ui_previews.dart`, `feature_previews.dart`) |
| `feature_fakes.dart` | Fake repositories, seeded cubits and platform fakes for the feature pages |
| `preview_entry.dart` | `PreviewEntry` |
| `preview_widgets.dart` | Layout helpers (`PreviewColumn`) |
| `gallery_writer.dart` | `index.html` and `composite.png` |

Previews carry the `previews` tag, so `make test` and `make check` skip them.
