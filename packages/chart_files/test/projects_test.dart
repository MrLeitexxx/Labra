import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';
// ignore: implementation_imports
import 'package:chart/src/symbol_data.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

Uint8List _zip(Map<String, Object> files) {
  final archive = Archive();
  files.forEach(
    (name, content) => archive.add(
      ArchiveFile.bytes(
        name,
        content is Uint8List ? content : utf8.encode(jsonEncode(content)),
      ),
    ),
  );
  return ZipEncoder().encodeBytes(archive);
}

Map<String, Object> _color(String code, String color) => {
  'color': color,
  'threads': [
    {'brand': 'DMC', 'code': code, 'name': 'Name $code', 'strands': 2},
  ],
};

Map<String, Object> _bizzillaChart(String title, String stage) => {
  'title': title,
  'stage': stage,
  'width': 4,
  'height': 2,
  'fabric': {'name': 'Aida', 'countPerInch': 14, 'color': '#FFFFFF'},
  'palette': [
    {
      'index': 1,
      ..._color('310', '#000000'),
      'symbol': {'id': 'x', 'path': 'M0 0L10 10'},
    },
  ],
  'fullStitches': [
    [
      [3, 1],
      [1, 0],
    ],
    [
      [4, 0],
    ],
  ],
  'partStitches': [
    {
      ..._color('310', '#000000'),
      'stitches': [
        [0, 1, 'tl tr bl'],
        [1, 1, 'tr bl'],
      ],
    },
    {
      ..._color('444', '#FFD600'),
      'stitches': [
        [0, 1, 'br'],
      ],
    },
  ],
  'backstitches': [
    {
      ..._color('444', '#FFD600'),
      'lines': [
        [0, 0, 2.5, 0],
      ],
    },
  ],
  'ornaments': <Object>[],
};

Uint8List _bizzilla({int major = 1}) => _zip({
  'manifest.json': {
    'format': 'bizzilla',
    'version': {'major': major, 'minor': 9},
    'id': 'a',
    'charts': [
      {'id': 'a', 'file': 'charts/a.json'},
      {'id': 'b', 'file': 'charts/b.json'},
    ],
  },
  'charts/a.json': _bizzillaChart('Draft', 'draft'),
  'charts/b.json': _bizzillaChart('Boat', 'pattern'),
});

/// A pattern from Bizzilla with some other [fields].
OpenedChart _openWith(Map<String, Object?> fields) => openCharts(
  _zip({
    'manifest.json': {
      'format': 'bizzilla',
      'version': {'major': 1, 'minor': 4},
      'id': 'a',
      'charts': [
        {'id': 'a', 'file': 'charts/a.json'},
      ],
    },
    'charts/a.json': {..._bizzillaChart('Boat', 'pattern'), ...fields},
  }),
).single;

/// Has every kind of stitch, and squares that hold several.
LabraProject _project() {
  final chart = Chart(
    title: 'Boat',
    author: 'Ann',
    copyright: '© 2026',
    width: 3,
    height: 2,
    fabric: const Fabric(name: 'Linen', countPerInch: 12.5, color: 0xfff8e7),
    palette: const [
      ChartColor(
        color: 0,
        threads: [Thread(brand: 'DMC', code: '310', name: 'Black', strands: 2)],
        symbol: 'M0 0L10 10',
        lineColor: 0x00ffff,
        lineStrands: 1,
      ),
      ChartColor(
        color: 0xff0000,
        threads: [
          Thread(code: '9'),
          Thread(brand: 'Anchor', code: '46'),
        ],
      ),
    ],
    full: Uint16List.fromList([1, 0, 2, 0, 0, 1]),
    parts: {
      4: const [
        PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
        PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
      ],
      0: const [
        PartStitch.quarter(Corner.topRight, 2),
        PartStitch.petite(Corner.bottomLeft, 1),
      ],
      1: const [
        PartStitch.half(slash: true, color: 1),
        PartStitch.half(slash: false, color: 2),
      ],
    },
    lines: const [
      LineStitch(0, 0, 3, 0, 1),
      LineStitch(0.5, 0.25, 2, 2, 2, kind: LineKind.straight),
    ],
    ornaments: const [
      Ornament(OrnamentKind.knot, 1.5, 1, 2),
      Ornament(OrnamentKind.bead, 1, 1, 1, millimetres: 2.5),
    ],
  );
  final second = chart.stitchesIn(4)[1];
  return LabraProject(
    id: 'p-1',
    title: 'My boat',
    marks: Marks(chart)
      ..put([0, second], Mark.done, when: DateTime.utc(2026, 12, 26))
      ..put([chart.firstPiece + 1], Mark.done),
    original: OriginalFile('Вишивка.pdf', utf8.encode('%PDF-')),
    extra: const {'later': 1},
    otherFiles: {
      'later.bin': Uint8List.fromList([1, 2]),
    },
  );
}

void main() {
  group('Bizzilla', () {
    test('finished patterns come first', () {
      final charts = openCharts(_bizzilla());
      expect(charts.map((c) => c.chart.title), ['Boat', 'Draft']);
    });

    test('keeps every stitch, and colours that the list lacks', () {
      final opened = openCharts(_bizzilla()).first;
      final chart = opened.chart;
      expect(opened.problems, isEmpty);
      expect(chart.full, [1, 1, 1, 0, 0, 0, 0, 0]);
      expect(chart.palette.map((c) => c.code), ['DMC 310', 'DMC 444']);
      expect(chart.palette.first.symbol, 'M0 0L10 10');
      expect(chart.stitchesIn(4).map(chart.colorOf), [1, 2]);
      expect(chart.parts.map((p) => p.kind), [
        PartKind.threeQuarter,
        PartKind.quarter,
        PartKind.half,
      ]);
      expect(chart.lines.single.color, 2);
    });

    test('who made it, if the file says it', () {
      final before = openCharts(_bizzilla()).first.chart;
      expect((before.author, before.copyright), ('', ''));
      final chart = _openWith({'author': 'Ann', 'copyright': '2026 Ann'}).chart;
      expect((chart.author, chart.copyright), ('Ann', '2026 Ann'));
    });

    test('reads French knots and beads, and counts other kinds', () {
      final opened = _openWith({
        'ornaments': [
          {
            ..._color('310', '#000000'),
            'kind': 'knot',
            'points': [
              [3, 0.5],
              [4, 2],
            ],
          },
          {
            ..._color('310', '#000000'),
            'kind': 'bead',
            'points': [
              [0, 0],
            ],
          },
          // This colour isn't anywhere else.
          {
            ..._color('666', '#E31D42'),
            'symbol': {'id': 'y', 'path': 'M0 5L10 5'},
            'kind': 'bead',
            'size': 2.5,
            'points': [
              [1.5, 1],
            ],
          },
          {
            ..._color('700', '#07731B'),
            'kind': 'tassel',
            'points': [
              [1, 1],
              [2, 1],
              [3, 1],
            ],
          },
          {'kind': 'ribbon', 'path': 'M0 0'},
          {'kind': 5, 'points': <Object>[]},
          'later',
        ],
      });
      final chart = opened.chart;
      expect(
        chart.ornaments.map((o) => (o.kind, o.x, o.y, o.color, o.millimetres)),
        [
          (OrnamentKind.knot, 3.0, 0.5, 1, null),
          (OrnamentKind.knot, 4.0, 2.0, 1, null),
          (OrnamentKind.bead, 0.0, 0.0, 1, null),
          (OrnamentKind.bead, 1.5, 1.0, 3, 2.5),
        ],
      );
      // Nothing can be shown in the colour of the unknown kind.
      expect(chart.palette.map((c) => c.code), [
        'DMC 310',
        'DMC 444',
        'DMC 666',
      ]);
      expect(chart.palette.last.color, 0xe31d42);
      expect(chart.palette.last.symbol, 'M0 5L10 5');
      expect(
        '${opened.problems}',
        [
          '3 × unknownStitch (tassel)',
          '1 × unknownStitch (ribbon)',
          '2 × unknownStitch',
        ].toString(),
      );
    });

    test('older files may lack the list of knots and beads', () {
      final opened = _openWith({'ornaments': null});
      expect(opened.chart.ornaments, isEmpty);
      expect(opened.problems, isEmpty);
    });

    test('refuses damaged knots and beads', () {
      for (final wrong in <Map<String, Object?>>[
        {'points': null},
        {
          'points': [
            [1],
          ],
        },
        {
          'points': [
            [4.5, 1],
          ],
        },
        {
          'points': [
            [1, -0.5],
          ],
        },
        {'size': 0},
        {'size': 'large'},
      ]) {
        expect(
          () => _openWith({
            'ornaments': [
              {
                ..._color('310', '#000000'),
                'kind': 'bead',
                'points': [
                  [1, 1],
                ],
                ...wrong,
              },
            ],
          }),
          throwsFormatException,
          reason: '$wrong',
        );
      }
    });

    // Bizzilla gives the first plain symbols to the darkest colours, but if
    // there are too few plain ones, first to those with the most full and part
    // stitches.
    test('knots and beads do not change who gets which symbol', () {
      const colors = plainSymbolCount + 1;
      String code(int i) => '${1000 + i}';
      String shade(int i) => '#0000${i.toRadixString(16).padLeft(2, '0')}';
      List<String?> symbols(List<Object> ornaments) => _openWith({
        'width': 2 * colors - 1,
        'height': 1,
        'palette': [
          for (var i = 0; i < colors; i++)
            {'index': i + 1, ..._color(code(i), shade(i))},
        ],
        // The darkest colour has the fewest.
        'fullStitches': [
          [
            for (var i = 0; i < colors; i++) [i == 0 ? 1 : 2, i + 1],
          ],
        ],
        'partStitches': <Object>[],
        'backstitches': <Object>[],
        'ornaments': ornaments,
      }).chart.palette.map((color) => color.symbol).toList();

      final without = symbols([]);
      expect(without.first, symbolData[plainSymbolCount]);
      expect(without.skip(1), symbolData.take(plainSymbolCount));
      expect(
        symbols([
          for (final kind in ['knot', 'bead'])
            {
              ..._color(code(0), shade(0)),
              'kind': kind,
              'points': [
                for (var x = 0; x < 9; x++) [x, 0.5],
              ],
            },
        ]),
        without,
      );
    });

    test('a missing colour gets a new symbol if its own is taken', () {
      final chart = _openWith({
        'ornaments': [
          {
            ..._color('666', '#E31D42'),
            'symbol': {'id': 'x', 'path': 'M0 0L10 10'},
            'kind': 'knot',
            'points': [
              [1, 1],
            ],
          },
        ],
      }).chart;
      // The darker of the two without one gets the first.
      expect(chart.palette.map((c) => (c.code, c.symbol)), [
        ('DMC 310', 'M0 0L10 10'),
        ('DMC 444', symbolData[1]),
        ('DMC 666', symbolData[0]),
      ]);
    });

    test('says so if it is too new', () {
      expect(
        () => openCharts(_bizzilla(major: 2)),
        throwsA(isA<NewerFileException>()),
      );
    });
  });

  group('Labra', () {
    test('nothing changes by saving and opening', () {
      final project = _project();
      final copy = LabraProject.decode(project.encode());
      expect((copy.id, copy.title), (project.id, project.title));
      expect(copy.original!.name, 'Вишивка.pdf');
      expect(copy.original!.bytes, project.original!.bytes);
      expect(copy.extra, project.extra);
      expect(copy.otherFiles, project.otherFiles);

      final a = project.chart, b = copy.chart;
      expect((b.title, b.author, b.copyright), ('Boat', 'Ann', '© 2026'));
      expect(b.fabric.countPerInch, 12.5);
      expect(b.palette.first.threads.single.strands, 2);
      expect(b.palette.first.lineColor, 0x00ffff);
      expect(b.palette.last.threads.first.strands, isNull);
      expect(b.full, a.full);
      expect(b.partCells, a.partCells);
      expect(b.parts, a.parts);
      expect('${b.lines}', '${a.lines}');
      expect(b.ornaments.last.millimetres, 2.5);
      expect(copy.marks.toRuns(), project.marks.toRuns());
      // The same bytes again, so that nothing slowly drifts.
      expect(
        LabraProject.decode(copy.encode()).marks.toRuns(),
        project.marks.toRuns(),
      );
    });

    test('two three-quarter stitches in a square stay separate', () {
      final copy = LabraProject.decode(_project().encode());
      final [first, second] = copy.chart.stitchesIn(4);
      expect(copy.marks.isDone(first), isFalse);
      expect(copy.marks.isDone(second), isTrue);
      expect(copy.chart.colorOf(first), 1);
      expect(copy.chart.colorOf(second), 2);
    });

    test('damaged files fail with a message, whatever is wrong', () {
      final good = _project().encode();
      final random = Random(1);
      for (var i = 0; i < 1500; i++) {
        final bad = Uint8List.fromList(good);
        for (var n = random.nextInt(4); n >= 0; n--) {
          bad[random.nextInt(bad.length)] = random.nextInt(256);
        }
        final cut = i.isEven
            ? bad
            : Uint8List.sublistView(bad, 0, random.nextInt(bad.length));
        try {
          openCharts(cut);
        } on FormatException {
          // As it should be.
        } on UnsupportedFileException {
          // The beginning is damaged, so it isn't recognised.
        }
      }
    });

    test('wrong contents are refused', () {
      final zip = ZipDecoder().decodeBytes(_project().encode());
      final files = {
        for (final file in zip) file.name: file.readBytes()! as Object,
      };
      final chart = jsonDecode(
        utf8.decode(files['chart.json']! as Uint8List),
      ) as Map<String, Object?>;
      for (final (key, value) in [
        ('width', 4),
        ('width', 1 << 30),
        ('full', <Object>[]),
        (
          'full',
          [
            [6, 9],
          ],
        ),
        (
          'parts',
          [
            [0, 0, 'half', 'topLeft', 1],
          ],
        ),
        (
          'parts',
          [
            [0, 5, 'quarter', 'topLeft', 1],
          ],
        ),
        (
          'lines',
          [
            [0, 0, 9, 9, 'backstitch', 1],
          ],
        ),
        (
          'ornaments',
          [
            [0, 0, 'hat', 1],
          ],
        ),
        ('palette', 5),
      ]) {
        final bad = _zip({
          ...files,
          'chart.json': <String, Object?>{...chart, key: value},
        });
        expect(
          () => openCharts(bad),
          throwsFormatException,
          reason: '$key $value',
        );
      }
    });
  });

  test('recognises files by what is in them', () {
    Uint8List text(String text) => latin1.encode(text);
    final kinds = {
      _bizzilla(): FileKind.bizzilla,
      _project().encode(): FileKind.labra,
      _zip({'pattern.json': 1}): FileKind.embroiderly,
      _zip({'word/document.xml': 1}): FileKind.unknown,
      text('%PDF-1.7'): FileKind.pdf,
      text('\xef\xbb\xbf<?xml?>\n<chart>'): FileKind.oxs,
      text('<xs:schema xmlns:xs="x">'): FileKind.unknown,
      text('<cstitch version="0.9.8">'): FileKind.cstitch,
      text('PCStitch 7 Pattern File'): FileKind.pcStitch,
      text('\x10\x05\x80\x03'): FileKind.patternMaker,
      text('Ursa Version 2022'): FileKind.winStitch,
      text('XSPPLAT\x00'): FileKind.crossStitchProfessional,
      text('{"sv":1,"software":"FlossCross"}'): FileKind.flossCross,
      text('{"a":1}'): FileKind.unknown,
      text('\xff\xd8\xff\xe0'): FileKind.picture,
      text(''): FileKind.unknown,
      text('hello'): FileKind.unknown,
    };
    kinds.forEach((bytes, kind) => expect(FileKind.of(bytes), kind));
  });
}
