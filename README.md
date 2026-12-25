# Labra

Stitch from a cross stitch chart and mark what is done, on Windows and Android. Works offline.

*Labra* is Maltese for needle.

**Early version.** The app starts, but can't open charts yet. See the [roadmap](docs/ROADMAP.md) and the [feature list](docs/FEATURES.md).

## Building

You need [Flutter](https://docs.flutter.dev/get-started/install) 3.50.3 or later, with the tools for the system you build for.

```
flutter pub get
cd app
flutter run
```

Before sending a change, run these from the main folder:

```
dart format .
flutter analyze
cd app
flutter test
```

## Structure

| Folder | Contents |
|---|---|
| `app` | The app |
| `branding` | Icon. `python branding/render.py` makes all sizes |
| `docs` | Roadmap, feature list and notes on the test files |
| `test_files` | Patterns to test with. Git ignores them, because many are copyrighted |

## Licence

GNU General Public License, version 3 or later. See [LICENSE](LICENSE).
