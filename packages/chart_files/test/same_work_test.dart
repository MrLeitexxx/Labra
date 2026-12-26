import 'dart:typed_data';

import 'package:chart/chart.dart';
import 'package:chart_files/chart_files.dart';
import 'package:test/test.dart';

void main() {
  final when = DateTime.utc(2026, 12, 26, 10);
  LabraProject project({int color = 1, String title = 'A'}) => LabraProject(
    id: 'a',
    title: title,
    marks: Marks(
      Chart(
        width: 2,
        height: 1,
        palette: const [ChartColor(color: 0), ChartColor(color: 1)],
        full: Uint16List.fromList([1, color]),
      ),
    ),
  );

  test('tells whether two copies have the same chart and marks', () {
    final one = project();
    expect(one.marks.lastChange, isNull);
    expect(one.hasSameWork(project(title: 'B')), isTrue);
    expect(one.hasSameWork(project(color: 2)), isFalse);

    final other = project();
    other.marks.put([1], Mark.done, when: when);
    expect(other.marks.lastChange, when);
    expect(one.hasSameWork(other), isFalse);
    expect(LabraProject.decode(other.encode()).hasSameWork(other), isTrue);

    // Also if the stitches are the same, but were made at another time.
    one.marks.put([1], Mark.done);
    expect(one.hasSameWork(other), isFalse);
  });
}
