# Labra

Stitch from a cross stitch chart and mark what is done, on Windows and Android. Works offline.

*Labra* is Maltese for needle.

**Test version.** The [website](https://mrleitexxx.github.io/Labra-site/) has the downloads, and [this page](docs/TESTING.md) says how you can help. The app opens charts from Bizzilla, Pattern Maker, PCStitch and FlossCross, OXS files and PDF charts. It highlights colours, shows backstitch on its own, and marks what is done. New here? Open the sample pattern on the first screen, or read the help in the app. See the [roadmap](docs/ROADMAP.md) and the [feature list](docs/FEATURES.md).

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
dart test packages/chart packages/chart_files
cd packages/chart_pdf
dart test
cd ../../app
flutter test
```

To see screens with your own files without starting the app, or to measure the speed, read the start of `app/tool/look_test.dart`, `app/tool/look_pdf_test.dart` and `app/tool/speed.dart`. The tools in `packages/chart_pdf/tool` show what Labra finds in a PDF. `open.dart` is the one to start with.

## Structure

| Folder | Contents |
|---|---|
| `app` | The app |
| `packages/chart` | A chart, its stitches and what is done. No screen code |
| `packages/chart_files` | Reads chart files, writes OXS, and reads and writes Labra's own projects |
| `packages/chart_pdf` | Reads charts from PDFs, with Google's PDFium |
| `data/threads` | Thread lists of DMC, Anchor, Madeira and Cosmo |
| `branding` | Icon. `python branding/render.py` makes all sizes |
| `docs` | Roadmap, feature list, [project file format](docs/LABRA_FORMAT.md), [PDF trial](docs/PDF_TRIAL.md) and [how to make a release](docs/RELEASE.md) |
| `tool` | Scripts for a release and for the website's help |
| `tool/pdf_trial` | The trial with PDFs. Not part of the app |
| `test_files` | Patterns to test with. Git ignores them, because many are copyrighted |

## Licence

GNU General Public License, version 3 or later. See [LICENSE](LICENSE), and [CREDITS.md](CREDITS.md) for work by others.
