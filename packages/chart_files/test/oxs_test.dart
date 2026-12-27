import 'dart:convert';
import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

const _palette = '''
<palette>
<palette_item index="0" number="cloth" name="cloth" color="FFF8E7" comments="Linen"/>
<palette_item index="1" number="DMC    943" name="Turquoise" color="23725C" strands="2" bsstrands="1" bscolor="00FFFF"/>
<palette_item index="2" number="  310" name="Black" color="212121" strands="1"/>
<palette_item index="7" number="DMC 823 + DMC 3799" name="Navy + Gray" color="#223344" strands="2"/>
</palette>''';

OpenedChart _open(
  String body, {
  String size = 'chartwidth="5" chartheight="4"',
}) {
  final text =
      '<?xml version="1.0" encoding="UTF-8"?>\n'
      '<chart><properties $size charttitle="Fish &amp; chips" author="Ann" '
      'stitchesperinch="16"/>$_palette$body</chart>';
  return openCharts(utf8.encode(text)).single;
}

void main() {
  test('chart, fabric and threads', () {
    final chart = _open('').chart;
    expect((chart.width, chart.height), (5, 4));
    expect((chart.title, chart.author), ('Fish & chips', 'Ann'));
    expect(chart.fabric.countPerInch, 16);
    expect((chart.fabric.name, chart.fabric.color), ('Linen', 0xfff8e7));
    final [turquoise, black, blend] = chart.palette;
    expect(turquoise.code, 'DMC 943');
    expect(turquoise.threads.single.strands, 2);
    expect((turquoise.lineColor, turquoise.lineStrands), (0x00ffff, 1));
    expect((black.threads.single.brand, black.code), ('', '310'));
    expect(blend.code, 'DMC 823 + DMC 3799');
    expect(blend.threads.map((t) => t.name), ['Navy', 'Gray']);
    expect(blend.color, 0x223344);
  });

  test('blends that are written as separate items', () {
    final text =
        '<chart><properties chartwidth="1" chartheight="1"/><palette>'
        '<palette_item index="1" number="Mixed" color="A9353E">'
        '<blend number="DMC 326" name="Rose" strands="1"/>'
        '<blend number="Anchor 9" name="Red" strands="2"/>'
        '</palette_item></palette></chart>';
    final color = openCharts(utf8.encode(text)).single.chart.palette.single;
    expect(color.code, 'DMC 326 + Anchor 9');
    expect(color.threads.map((t) => t.strands), [1, 2]);
  });

  test('two colours in one square are two stitches', () {
    final opened = _open(
      '<partstitches>'
      '<partstitch x="1" y="0" palindex1="1" palindex2="2" direction="1"/>'
      '<partstitch x="2" y="0" palindex1="1" palindex2="2" direction="2"/>'
      '</partstitches>',
    );
    final chart = opened.chart;
    final [a, b, c, d] = chart.parts;
    expect(chart.stitchesIn(1).map(chart.colorOf), [1, 2]);
    expect((a.kind, a.ownCorner), (PartKind.threeQuarter, Corner.bottomLeft));
    expect((b.kind, b.ownCorner), (PartKind.threeQuarter, Corner.topRight));
    expect((c.ownCorner, d.ownCorner), (Corner.topLeft, Corner.bottomRight));
    expect(opened.problems.single.kind, ProblemKind.unclearPart);
    expect(opened.problems.single.count, 2);
    expect(chart.unclear, {1, 2});
    final project = LabraProject(
      id: 'a',
      title: '',
      marks: PairStyle.darkLarge.applyTo(MarkHistory(opened.marks)).marks,
    );
    final saved = LabraProject.decode(project.encode()).chart;
    expect(saved.unclear, {1, 2});
    expect(PairStyle.of(saved), PairStyle.darkLarge);
  });

  test('all other kinds of stitches', () {
    final opened = _open(
      '<fullstitches><stitch x="0" y="0" palindex="7"/>'
      '<stitch x="4" y="3" palindex="1"/><stitch x="1" y="1" palindex="0"/>'
      '</fullstitches><partstitches>'
      '<partstitch x="0" y="1" palindex1="1" palindex2="0" direction="3"/>'
      '<partstitch x="0" y="1" palindex1="2" palindex2="0" direction="4"/>'
      '</partstitches><backstitches>'
      '<backstitch x1="0" y1="0" x2="2,5" y2="0" palindex="2"/>'
      '</backstitches><ornaments_inc_knots_and_beads>'
      '<object x1="1" y1="1,5" palindex="1" objecttype="knot"/>'
      '<object x1="2.5" y1="1" palindex="1" objecttype="bead3mm"/>'
      '<object x1="3.5" y1="1" palindex="2" objecttype="quarter"/>'
      '<object x1="3.25" y1="1.75" palindex="2" objecttype="quarter" petit="true"/>'
      '<object x1="4" y1="1" palindex="2" objecttype="tent" direction="2"/>'
      '<object x1="4" y1="2" palindex="2" objecttype="fullcross"/>'
      '</ornaments_inc_knots_and_beads>',
    );
    expect(opened.problems, isEmpty);
    final chart = opened.chart;
    expect(chart.full[0], 3);
    expect(chart.full[19], 1);
    expect(chart.full[14], 2);
    expect(chart.full.where((cell) => cell != 0), hasLength(3));
    expect(chart.parts.map((p) => '$p'), [
      'half topRight bottomLeft: 1',
      'half topLeft bottomRight: 2',
      'quarter topRight: 2',
      'petite bottomLeft: 2',
      'half topRight bottomLeft: 2',
    ]);
    expect(chart.lines.single.x2, 2.5);
    final [knot, bead] = chart.ornaments;
    expect((knot.kind, knot.x, knot.y), (OrnamentKind.knot, 1, 1.5));
    expect((bead.kind, bead.millimetres), (OrnamentKind.bead, 3));
  });

  test('stitches that are done, each on its own', () {
    final opened = _open(
      '<fullstitches><stitch x="0" y="0" palindex="1" marked="true"/>'
      '<stitch x="1" y="0" palindex="1"/></fullstitches><partstitches>'
      '<partstitch x="2" y="0" palindex1="1" palindex2="0" direction="3" marked="true"/>'
      '<partstitch x="3" y="0" palindex1="1" palindex2="0" direction="3"/>'
      '<partstitch x="4" y="0" palindex1="1" palindex2="0" direction="3" marked="true"/>'
      '</partstitches><backstitches>'
      '<backstitch x1="0" y1="1" x2="2" y2="1" palindex="2"/>'
      '<backstitch x1="0" y1="2" x2="3" y2="2" palindex="2" marked="true"/>'
      '</backstitches>',
    );
    final [turquoise, black, _] = opened.chart.count(opened.marks);
    expect((turquoise.all.full, turquoise.done.full), (2, 1));
    expect((turquoise.all.parts, turquoise.done.parts), (3, 2));
    expect((black.all.length, black.done.length), (5, 3));
    expect(opened.marks.changedAt(0), isNull);
  });

  test('Bizzilla says which of two stitches is the three-quarter one', () {
    final opened = _open(
      '<partstitches>'
      '<partstitch x="0" y="0" palindex1="1" palindex2="2" direction="1" threequarter="1"/>'
      '<partstitch x="1" y="0" palindex1="1" palindex2="2" direction="2" threequarter="2"/>'
      '<partstitch x="2" y="0" palindex1="1" palindex2="0" direction="1" threequarter="2"/>'
      '</partstitches>',
    );
    expect(opened.problems, isEmpty);
    expect(opened.chart.unclear, isEmpty);
    expect(
      opened.chart.parts,
      unorderedEquals(const [
        PartStitch.threeQuarter(bare: Corner.topRight, color: 1),
        PartStitch.quarter(Corner.topRight, 2),
        PartStitch.quarter(Corner.topLeft, 1),
        PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
        // Alone in its square there is nothing to tell apart.
        PartStitch.threeQuarter(bare: Corner.topRight, color: 1),
      ]),
    );
  });

  test('sizes of beads that are not whole', () {
    final opened = _open(
      '<ornaments_inc_knots_and_beads>'
      '<object x1="1" y1="1" palindex="1" objecttype="bead2.5mm"/>'
      '<object x1="2" y1="1" palindex="1" objecttype="bead2."/>'
      '</ornaments_inc_knots_and_beads>',
    );
    expect(opened.chart.ornaments.single.millimetres, 2.5);
    expect('${opened.problems}', '[1 × unknownStitch (bead2.)]');
  });

  test('what cannot be read is counted, not hidden', () {
    final opened = _open(
      '<fullstitches><stitch x="0" y="0" palindex="1"/>'
      '<stitch x="0" y="0" palindex="2"/><stitch x="9" y="0" palindex="1"/>'
      '<stitch x="1" y="0" palindex="5"/></fullstitches>'
      '<backstitches><backstitch x1="0" y1="0" x2="1" y2="0" palindex="1" objecttype="daisy"/>'
      '<backstitch x1="0" y1="0" x2="99" y2="0" palindex="1"/></backstitches>'
      '<ornaments_inc_knots_and_beads>'
      '<object x1="1" y1="1" palindex="1" objecttype="queen3x3"/>'
      '<object x1="2" y1="1" palindex="1" objecttype="queen3x3"/>'
      '</ornaments_inc_knots_and_beads>',
    );
    expect(
      {for (final p in opened.problems) '$p'},
      {
        '2 × outside',
        '1 × unknownColor',
        '1 × twice',
        '1 × unknownStitch (daisy)',
        '2 × unknownStitch (queen3x3)',
      },
    );
    expect(opened.chart.lines, hasLength(1));
  });

  test('squares that count from 1', () {
    final opened = _open(
      '<fullstitches><stitch x="1" y="1" palindex="1"/>'
      '<stitch x="5" y="4" palindex="2"/></fullstitches>',
    );
    expect(opened.problems, isEmpty);
    expect((opened.chart.full.first, opened.chart.full.last), (1, 2));
  });

  test('text in UTF-16 and with a byte order mark', () {
    const text =
        '<?xml version="1.0"?><chart><properties chartwidth="2" '
        'chartheight="1" charttitle="Вишивка"/></chart>';
    final utf16 = BytesBuilder()..add([0xff, 0xfe]);
    for (final unit in text.codeUnits) {
      utf16.add([unit & 0xff, unit >> 8]);
    }
    for (final bytes in [
      utf16.toBytes(),
      Uint8List.fromList([0xef, 0xbb, 0xbf, ...utf8.encode(text)]),
    ]) {
      expect(openCharts(bytes).single.chart.title, 'Вишивка');
    }
  });

  test('files without a sensible chart are refused', () {
    for (final text in [
      '<chart></chart>',
      '<chart><properties chartwidth="0" chartheight="5"/></chart>',
      '<chart><properties chartwidth="99999" chartheight="99999"/></chart>',
      '<chart><properties chartwidth="NaN" chartheight="5"/></chart>',
      '<chart><properties chartwidth="5" chartheight="5"',
    ]) {
      expect(
        () => openCharts(utf8.encode(text)),
        throwsFormatException,
        reason: text,
      );
    }
  });

  test('two colours in one square, as FlossCross writes them', () {
    final opened = _open(
      '<fullstitches>'
      '<stitch x="0" y="0" palindex="1" palindex2="2" objecttype="bi1"/>'
      '<stitch x="1" y="0" palindex="1" palindex2="2" objecttype="bi2"/>'
      '</fullstitches><partstitches>'
      '<partstitch x="2" y="0" palindex1="1" palindex2="2" direction="1" objecttype="qf1"/>'
      '<partstitch x="3" y="0" palindex1="1" palindex2="2" direction="2" objecttype="qf4"/>'
      '</partstitches>',
    );
    final Chart(:full, :parts, :partCells) = opened.chart;
    expect(full, everyElement(0));
    List<PartStitch> at(int cell) => [
      for (final (i, stitch) in parts.indexed)
        if (partCells[i] == cell) stitch,
    ];
    expect(
      at(0),
      unorderedEquals(const [
        PartStitch.half(slash: true, color: 1),
        PartStitch.half(slash: false, color: 2),
      ]),
    );
    expect(
      at(2),
      unorderedEquals(const [
        PartStitch.threeQuarter(bare: Corner.topRight, color: 1),
        PartStitch.quarter(Corner.topRight, 2),
      ]),
    );
    expect(
      at(3),
      unorderedEquals(const [
        PartStitch.quarter(Corner.topLeft, 1),
        PartStitch.threeQuarter(bare: Corner.topLeft, color: 2),
      ]),
    );
    expect('${opened.problems}', '[1 × unknownStitch (bi2)]');
  });
}
