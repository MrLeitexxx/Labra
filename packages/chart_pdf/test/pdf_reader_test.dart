@TestOn('vm')
library;

import 'dart:convert';
import 'dart:typed_data';

import 'package:chart_pdf/chart_pdf.dart';
import 'package:test/test.dart';

import 'locked_pdf.dart';
import 'pdf_maker.dart';

final _bytes =
    (PdfMaker()
          ..page()
          ..chart(columns: 40, rows: 50)
          ..page()
          ..list())
        .build();

void main() {
  test('finds charts in the background, and says how far it is', () async {
    final reader = await PdfReader.open(_bytes);
    addTearDown(reader.close);
    expect(reader.pages, [(595.0, 842.0), (595.0, 842.0)]);
    final steps = <double>[];
    final draft = (await reader.find(onProgress: steps.add)).single;
    expect(steps, isNotEmpty);
    expect(steps, orderedEquals([...steps]..sort()));
    // What belongs together still does after the way from the background.
    final thread = draft.symbols.first.thread!;
    expect(draft.threads.any((t) => identical(t, thread)), isTrue);
    expect(draft.build().chart.palette, hasLength(3));

    final place = draft.places.single;
    final again = await reader.readShown([place]);
    expect(again!.full, draft.full);
    expect(
      (await reader.measure(
        0,
        place.left - 3,
        place.top + 2,
        place.right,
        place.bottom,
      ))!.columns,
      40,
    );
    final pixels = await reader.draw(0, 0, 0, 60, 84, .1);
    expect(pixels, hasLength(60 * 84 * 4));
    expect(pixels.take(4), [255, 255, 255, 255]);
  });

  test('asks for the password', () async {
    final locked = base64Decode(lockedPdf);
    await expectLater(
      PdfReader.open(locked),
      throwsA(isA<PdfPasswordException>()),
    );
    await expectLater(
      PdfReader.open(locked, password: 'wrong'),
      throwsA(isA<PdfPasswordException>()),
    );
    final reader = await PdfReader.open(locked, password: 'stitch è');
    expect(reader.pages, hasLength(1));
    reader.close();
  });

  test('a file that is no PDF gives an error', () async {
    await expectLater(
      PdfReader.open(Uint8List.fromList([1, 2, 3])),
      throwsFormatException,
    );
  });

  test('stops when it is closed, and then the next one can start', () async {
    final first = await PdfReader.open(_bytes);
    final second = PdfReader.open(_bytes);
    final found = first.find(onProgress: (_) => first.close());
    await expectLater(found, throwsA(isA<PdfCancelledException>()));
    await expectLater(first.find(), throwsA(isA<PdfCancelledException>()));
    final reader = await second;
    expect(await reader.find(), hasLength(1));
    reader.close();
  });
}
