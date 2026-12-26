import 'dart:ui' as ui;

import 'package:chart/chart.dart';

import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:labra/chart/chart_drawing.dart';
import 'package:labra/chart/chart_look.dart';
import 'package:labra/chart/stitch_colors.dart';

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
  final shot = await shoot(drawing, scale);
  drawing.dispose();
  return shot;
}

/// Only the first [columns] and as many rows, or everything.
Future<Shot> shoot(ChartDrawing drawing, double scale, {int? columns}) async {
  final chart = drawing.chart;
  final size = ui.Size(
    (columns ?? chart.width) * scale,
    (columns ?? chart.height) * scale,
  );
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

  test('beads have views of their own', () async {
    for (final scale in [60.0, 30.0]) {
      Future<(int, int, int)> view(ChartLook look) async {
        final shot = await draw(beadChart(), look, scale);
        // A cross, beside the hole of a bead, and a knot.
        return (shot.at(1.5, 0.5), shot.at(2.5, 1.7), shot.at(30.5, 5.5));
      }

      const colors = ChartLook(squares: SquareStyle.colors, showCenter: false);
      Future<(int, int, int)> layers(LayerView layers) =>
          view(colors.copyWith(layers: layers));
      expect(await layers(LayerView.everything), (red, cream, blue));
      expect(await layers(LayerView.crosses), (red, red, blue));
      expect(await layers(LayerView.lines), (white, white, white));
      expect(await layers(LayerView.beads), (white, cream, white));
      final (cross, bead, knot) = await layers(LayerView.beadsOverCrosses);
      expect(cross >> 16, greaterThan(0xe0));
      expect(cross, isNot(white));
      expect(bead, cream);
      expect(knot, isNot(anyOf(blue, white)));
      // The switch for knots and beads doesn't make this view empty.
      final off = colors.copyWith(
        layers: LayerView.beads,
        showOrnaments: false,
      );
      expect((await view(off)).$2, cream);
    }
  });

  test('beads can be seen from far away', () async {
    // Too small there to have an exact colour.
    for (final (layers, isShown) in [
      (LayerView.beads, true),
      (LayerView.beadsOverCrosses, true),
      (LayerView.lines, false),
    ]) {
      final look = ChartLook(layers: layers, showCenter: false);
      final shot = await draw(beadChart(), look, 3);
      expect(shot.at(20.5, 30.5) == white, !isShown, reason: layers.name);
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

  test('only symbols are grey from far away, and clear when near', () async {
    const symbols = ChartLook(squares: SquareStyle.symbols, showCenter: false);
    final far = await draw(smallChart(), symbols, 4);
    final grey = far.at(1.5, 1.5);
    expect(lightness(grey), inInclusiveRange(100, 220));
    expect(far.at(6.5, 6.5), white);
    // Around the symbol, the square is white. This is cream, because the
    // symbol of red nearly fills the square.
    for (final scale in [12.0, 50.0, 120.0]) {
      final near = await draw(smallChart(), symbols, scale);
      final row = [
        for (var x = 1; x < scale; x++) near.at(38 + x / scale, 38.5),
      ];
      expect(row, contains(white), reason: 'at $scale');
      expect(row, contains(isNot(white)), reason: 'at $scale');
    }
  });

  test('dark fabric keeps threads, and shows dark lines', () async {
    const dark = ChartLook(
      squares: SquareStyle.colors,
      showCenter: false,
      isDark: true,
    );
    final chart = smallChart().changed(
      palette: [
        ...smallChart().palette.take(3),
        const ChartColor(color: 0x101010),
      ],
    );
    final shot = await draw(chart, dark, 40);
    const paper = StitchColors.darkPaper & 0xffffff;
    expect(shot.at(6.5, 6.5), paper);
    expect(shot.at(1.5, 1.5), red);
    expect(lightness(shot.at(5.5, 20)), greaterThan(lightness(paper) + 40));
    // What is done goes back into the dark.
    final marks = Marks(chart)..put([1 * 40 + 1], Mark.done);
    final drawing = ChartDrawing(marks, dark);
    final done = await shoot(drawing, 40);
    drawing.dispose();
    expect(lightness(done.at(1.5, 1.5)), lessThan(lightness(red)));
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

  group('marks', () {
    final chart = smallChart();
    final part = chart.firstPart;

    test('drawing only what changed looks the same as drawing all', () async {
      final looks = [
        const ChartLook(),
        const ChartLook(done: DoneStyle.crossed, highlighted: {1}),
        const ChartLook(highlighted: {2, 4}, rest: RestStyle.hidden),
        const ChartLook(layers: LayerView.linesOverCrosses),
      ];
      for (final look in looks) {
        for (final scale in [0.7, 3.0, 6.0, 12.0, 30.0, 100.0]) {
          final history = MarkHistory(Marks(chart))
            ..put([1, part + 1, chart.firstPiece], Mark.done, DateTime(2026));
          final drawing = ChartDrawing(history.marks, look);
          // All changes that look different so close are in these squares.
          final columns = scale == 100 ? 10 : null;
          await shoot(drawing, scale, columns: columns);
          // Everything that it keeps for later has to go or change now.
          drawing.marksChanged(history.undo()!);
          history.begin(Mark.done, DateTime(2026));
          drawing.marksChanged(
            history.add([
              0, 41, part, chart.firstPiece + 4, chart.firstOrnament, //
            ]),
          );
          history
            ..end()
            ..put([42], Mark.parkedTopLeft, DateTime(2026))
            ..put([900], Mark.mistake, DateTime(2026));
          final changed = await shoot(drawing, scale, columns: columns);
          drawing.dispose();
          final fresh = ChartDrawing(history.marks, look);
          final expected = await shoot(fresh, scale, columns: columns);
          fresh.dispose();
          expect(
            listEquals(
              Uint32List.sublistView(changed.pixels),
              Uint32List.sublistView(expected.pixels),
            ),
            isTrue,
            reason: 'at $scale, ${looks.indexOf(look)}',
          );
        }
      }
    });

    test('a very large change also shows everywhere', () async {
      final big = Chart(
        width: 300,
        height: 100,
        palette: const [ChartColor(color: red)],
        full: Uint16List(30000)..fillRange(0, 30000, 1),
      );
      final history = MarkHistory(Marks(big));
      final drawing = ChartDrawing(
        history.marks,
        plain.copyWith(done: DoneStyle.hidden),
      );
      expect((await shoot(drawing, 3)).at(280.5, 50.5), red);
      history.begin(Mark.done, DateTime(2026));
      drawing.marksChanged(history.add(Iterable.generate(30000)));
      expect((await shoot(drawing, 3)).at(280.5, 50.5), white);
      drawing.dispose();
    });

    test('done stitches look as the user wants', () async {
      for (final scale in [6.0, 20.0]) {
        Future<Shot> view(DoneStyle done, {ChartLook look = plain}) async {
          final marks = Marks(chart)..put([41, part], Mark.done);
          final drawing = ChartDrawing(marks, look.copyWith(done: done));
          final shot = await shoot(drawing, scale);
          drawing.dispose();
          return shot;
        }

        final faded = await view(DoneStyle.faded);
        expect(faded.at(1.3, 1.5), isNot(anyOf(red, white)));
        expect(faded.at(2.3, 1.5), red);
        expect((await view(DoneStyle.filled)).at(1.3, 1.5), red);
        expect((await view(DoneStyle.hidden)).at(1.3, 1.5), white);
        if (scale < 10) continue;
        // Only one of the two part stitches is done.
        expect(faded.at(9.25, 0.25), isNot(anyOf(red, white)));
        expect(faded.at(9.75, 0.75), blue);
        // The cross goes from corner to corner.
        final crossed = await view(DoneStyle.crossed);
        expect(crossed.at(1.15, 1.15), isNot(crossed.at(1.3, 1.55)));
      }
    });

    test('mistakes and parked threads can be seen from far away', () async {
      final big = Chart(
        width: 400,
        height: 400,
        palette: const [ChartColor(color: red)],
        full: Uint16List(160000)..fillRange(0, 160000, 1),
      );
      final marks = Marks(big)
        ..put([200 * 400 + 100], Mark.mistake)
        ..put([200 * 400 + 300], Mark.parkedTopLeft);
      final drawing = ChartDrawing(marks, plain);
      final shot = await shoot(drawing, 1);
      drawing.dispose();
      final mistake = ChartDrawing.mistakeColor.toARGB32() & 0xffffff;
      final parked = ChartDrawing.parkedColor.toARGB32() & 0xffffff;
      expect(shot.at(100.5, 200.5), mistake);
      expect(shot.at(302.5, 202.5), parked);
      expect(shot.all.where((color) => color == parked).length, greaterThan(9));
    });
  });
}
