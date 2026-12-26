import 'dart:convert';
import 'dart:io';

import 'package:archive/archive.dart';
import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

/// Other people may write programs from that document, so it must be right.
void main() {
  test('the examples in docs/LABRA_FORMAT.md are a project', () {
    // The tests run from the main folder or from this package's.
    final document = [
      'docs/LABRA_FORMAT.md',
      '../../docs/LABRA_FORMAT.md',
    ].map(File.new).firstWhere((file) => file.existsSync());
    final [manifest, chart, marks, history] = [
      for (final match in RegExp(
        '```json\r?\n(.*?)```',
        dotAll: true,
      ).allMatches(document.readAsStringSync()))
        utf8.encode(match[1]!),
    ];
    final archive = Archive()
      ..add(ArchiveFile.bytes('manifest.json', manifest))
      ..add(ArchiveFile.bytes('chart.json', chart))
      ..add(ArchiveFile.bytes('marks.json', marks))
      ..add(ArchiveFile.bytes('history.json', history));

    final project = LabraProject.decode(ZipEncoder().encodeBytes(archive));
    expect(project.title, 'Cottage');
    expect(project.chart.full, [1, 0, 0, 0]);
    expect(project.chart.partCells, [1]);
    expect(
      project.chart.parts.single,
      const PartStitch.threeQuarter(bare: Corner.bottomRight, color: 1),
    );
    expect(project.chart.pieces, hasLength(2));
    expect(project.chart.ornaments.single.kind, OrnamentKind.knot);
    expect(project.marks.isDone(0), isTrue);
    expect(project.marks.changedAt(0), DateTime.utc(2026, 12, 25, 12));
    expect(project.history.canUndo, isTrue);
  });
}
