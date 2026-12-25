import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:chart/chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_drawing.dart';
import 'package:labra/chart/chart_look.dart';

import '../helpers.dart';

/// What the drawing looks like, with [scale] pixels for each square.
class Shot {
  Shot(this.pixels, this.width, this.scale);

  final ByteData pixels;
  final int width;
  final double scale;

  /// The colour at a point in the chart, as `0xRRGGBB`.
  int at(double x, double y) =>
      _pixel((y * scale).floor() * width + (x * scale).floor());

  int _pixel(int number) => pixels.getUint32(4 * number) >> 8;

  Iterable<int> get all => Iterable.generate(pixels.lengthInBytes ~/ 4, _pixel);
}

Future<Shot> draw(Chart chart, ChartLook look, double scale) async {
  final drawing = ChartDrawing(Marks(chart), look);
  final size = ui.Size(chart.width * scale, chart.height * scale);
  ui.Picture record() {
    final recorder = ui.PictureRecorder();
    drawing.paint(
      ui.Canvas(recorder)..scale(scale),
      ui.Offset.zero & (size / scale),
      scale,
      pixelRatio: 1,
    );
    return recorder.endRecording();
  }

  // The squares are made in the background.
  record().dispose();
  await Future<void>.delayed(const Duration(milliseconds: 100));
  final picture = record();
  final image = await picture.toImage(size.width.ceil(), size.height.ceil());
  final pixels = await image.toByteData();
  picture.dispose();
  drawing.dispose();
  return Shot(pixels!, image.width, scale);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const plain = ChartLook(squares: SquareStyle.colors, showCenter: false);
  const white = 0xffffff, yellow = 0xffe600;

  test('draws two three-quarter stitches in one square apart', () async {
    for (final scale in [12.0, 50.0, 90.0, 120.0]) {
      final shot = await draw(smallChart(), plain, scale);
      expect(shot.at(9.25, 0.25), red, reason: 'at $scale');
      expect(shot.at(9.75, 0.75), blue, reason: 'at $scale');
    }
  });

  test('highlights only one of the two', () async {
    for (final scale in [40.0, 120.0]) {
      final shot = await draw(
        smallChart(),
        plain.copyWith(highlighted: {2}, rest: RestStyle.hidden),
        scale,
      );
      expect(shot.at(9.25, 0.25), white, reason: 'at $scale');
      expect(shot.at(9.75, 0.75), yellow, reason: 'at $scale');
    }
  });

  test('one stitch of a pale colour is visible from far away', () async {
    final full = Uint16List(1000 * 1000)..fillRange(0, 1000 * 1000, 1);
    full[700 * 1000 + 300] = 2;
    final chart = Chart(
      width: 1000,
      height: 1000,
      palette: const [
        ChartColor(color: red),
        ChartColor(color: cream),
      ],
      full: full,
    );
    final without = await draw(chart, plain, 0.3);
    expect(without.all.where((color) => color == yellow), isEmpty);
    final shot = await draw(chart, plain.copyWith(highlighted: {2}), 0.3);
    expect(
      shot.all.where((color) => color == yellow).length,
      greaterThanOrEqualTo(9),
    );
    expect(shot.at(300.5, 700.5), yellow);
  });

  test('the four views show crosses, backstitch or both', () async {
    // Near enough for an edge around lines, and far away.
    for (final scale in [30.0, 3.0]) {
      // Lines have soft edges.
      Future<(int, bool)> view(LayerView layers) async {
        final shot = await draw(
          smallChart(),
          plain.copyWith(layers: layers),
          scale,
        );
        final line = shot.at(5.5, 20);
        return (shot.at(1.5, 1.5), (line & 0xff) - (line >> 16) > 60);
      }

      expect(await view(LayerView.everything), (red, true));
      expect(await view(LayerView.crosses), (red, false));
      expect(await view(LayerView.lines), (white, true));
      final (faded, hasLine) = await view(LayerView.linesOverCrosses);
      expect(faded, isNot(anyOf(red, white)));
      expect(faded >> 16, greaterThan(0xe0));
      expect(hasLine, isTrue);
    }
  });

  test('part stitches and knots can be hidden', () async {
    final shown = await draw(smallChart(), plain, 20);
    expect(shown.at(30, 5), blue);
    final hidden = await draw(
      smallChart(),
      plain.copyWith(showParts: false, showOrnaments: false),
      20,
    );
    expect(hidden.at(9.25, 0.25), white);
    expect(hidden.at(30.1, 5.1), isNot(blue));
  });

  test('symbols come with a readable size', () async {
    // The symbol of red is a square, so its middle has another colour.
    const look = ChartLook(showCenter: false);
    final far = await draw(smallChart(), look, 6);
    expect(far.at(1.5, 1.5), red);
    for (final scale in [10.0, 40.0, 120.0]) {
      final near = await draw(smallChart(), look, scale);
      expect(near.at(1.5, 1.5), isNot(red), reason: 'at $scale');
    }
  });

  test('keeps working while the look changes and after a refresh', () async {
    final drawing = ChartDrawing(Marks(smallChart()), plain);
    var ready = 0;
    drawing.addListener(() => ready++);
    void paint() => drawing.paint(
      ui.Canvas(ui.PictureRecorder()),
      const ui.Rect.fromLTWH(0, 0, 40, 40),
      10,
      pixelRatio: 1,
    );
    paint();
    // A new look before the first picture is ready.
    drawing.look = plain.copyWith(highlighted: {1});
    paint();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(ready, 1);
    paint();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(ready, 2);
    drawing.refresh();
    paint();
    // Closing it while a picture is on its way does no harm.
    drawing.dispose();
    await Future<void>.delayed(const Duration(milliseconds: 100));
  });
}
