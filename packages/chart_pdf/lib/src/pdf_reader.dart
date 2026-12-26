import 'dart:async';
import 'dart:ffi' as ffi;
import 'dart:isolate';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';

import 'assembly.dart';
import 'chart_place.dart';
import 'draft.dart';
import 'pdf_file.dart';

/// The user doesn't want to wait any longer.
class PdfCancelledException implements Exception {
  const PdfCancelledException();
}

typedef _Task = Object? Function(PdfFile file, void Function(double) tell);

/// Reads a PDF in the background, so that the screen doesn't stand still.
///
/// PDFium can't work on two PDFs at once, so the next one waits until this is
/// closed. Always [close] it.
class PdfReader {
  PdfReader._(this._tasks, this._stop, this._done, this.pages);

  final SendPort _tasks;

  /// Not 0 to stop what the background is doing. It can't get a message while
  /// it works, but it can look here.
  final ffi.Pointer<ffi.Int32> _stop;
  final Completer<void> _done;

  /// The size of each page in points.
  final List<(double width, double height)> pages;

  /// The end of the last one that was opened. Null if none is open.
  static Future<void>? _last;

  /// Opens a PDF. Throws a [PdfPasswordException] if [password] isn't the right
  /// one, and a [FormatException] if the file is damaged.
  static Future<PdfReader> open(Uint8List bytes, {String password = ''}) async {
    final before = _last, done = Completer<void>();
    _last = done.future;
    if (before != null) await before;
    final stop = calloc<ffi.Int32>();
    final first = ReceivePort(), ended = ReceivePort();
    unawaited(
      ended.first.then((_) {
        calloc.free(stop);
        if (_last == done.future) _last = null;
        done.complete();
      }),
    );
    try {
      await Isolate.spawn(_work, (
        first.sendPort,
        bytes,
        password,
        stop.address,
      ), onExit: ended.sendPort);
    } catch (_) {
      ended.sendPort.send(null);
      rethrow;
    }
    // Without an answer the isolate has ended, for example without memory.
    final answer = await Future.any<Object?>([
      first.first,
      done.future.then((_) => null),
    ]);
    first.close();
    switch (answer) {
      case (final SendPort tasks, final List<(double, double)> pages):
        return PdfReader._(tasks, stop, done, pages);
      case final Exception e:
        throw e;
      default:
        throw const FormatException('The PDF can\'t be read');
    }
  }

  /// Finds the charts, the largest first.
  Future<List<PdfDraft>> find({OnProgress? onProgress}) =>
      _run((file, tell) => readDrafts(file, onProgress: tell), onProgress);

  /// See [readShownDraft].
  Future<PdfDraft?> readShown(
    List<ChartPlace> places, {
    OnProgress? onProgress,
  }) => _run(
    (file, tell) => readShownDraft(file, places, onProgress: tell),
    onProgress,
  );

  /// See [measurePlace].
  Future<ChartPlace?> measure(
    int page,
    double left,
    double top,
    double right,
    double bottom, {
    int? columns,
    int? rows,
  }) => _run(
    (file, _) => measurePlace(
      file,
      page,
      left,
      top,
      right,
      bottom,
      columns: columns,
      rows: rows,
    ),
  );

  /// A part of a page, which starts at [left], [top] in points, with [scale]
  /// pixels for each point. Gives red, green, blue and 255 for each pixel.
  Future<Uint8List> draw(
    int page,
    double left,
    double top,
    int width,
    int height,
    double scale,
  ) => _run((file, _) {
    final colors = file.draw(page, left, top, width, height, scale).colors;
    final result = Uint8List(colors.length * 4);
    for (var i = 0; i < colors.length; i++) {
      final color = colors[i];
      result[i * 4] = color >> 16;
      result[i * 4 + 1] = color >> 8;
      result[i * 4 + 2] = color;
      result[i * 4 + 3] = 255;
    }
    return result;
  });

  Future<T> _run<T>(_Task task, [OnProgress? onProgress]) async {
    if (_isClosed) throw const PdfCancelledException();
    final answers = ReceivePort();
    _tasks.send((task, answers.sendPort));
    // Whatever happens to the isolate, nobody may wait forever.
    unawaited(_done.future.then((_) => answers.close()));
    try {
      await for (final answer in answers) {
        switch (answer) {
          case final double done:
            onProgress?.call(done);
          case (final Object? result,):
            return result as T;
          case final Exception e:
            throw e;
        }
      }
      throw const PdfCancelledException();
    } finally {
      answers.close();
    }
  }

  var _isClosed = false;

  /// Stops everything, also what isn't ready yet.
  void close() {
    if (_isClosed) return;
    _isClosed = true;
    if (_done.isCompleted) return;
    _stop.value = 1;
    _tasks.send(null);
  }

  static Future<void> _work((SendPort, Uint8List, String, int) start) async {
    final (first, bytes, password, address) = start;
    final stop = ffi.Pointer<ffi.Int32>.fromAddress(address);
    PdfFile? file;
    try {
      try {
        file = PdfFile(bytes, password: password);
        final tasks = ReceivePort();
        first.send((
          tasks.sendPort,
          [for (var i = 0; i < file.pageCount; i++) file.sizeOf(i)],
        ));
        await for (final task in tasks) {
          if (task == null) break;
          final (run, answers) = task as (_Task, SendPort);
          _answer(file, run, answers, stop);
        }
        tasks.close();
      } on Exception catch (e) {
        first.send(e);
      }
    } finally {
      file?.close();
    }
  }

  static void _answer(
    PdfFile file,
    _Task run,
    SendPort answers,
    ffi.Pointer<ffi.Int32> stop,
  ) {
    void tell(double done) {
      if (stop.value != 0) throw const PdfCancelledException();
      answers.send(done);
    }

    try {
      if (stop.value != 0) throw const PdfCancelledException();
      answers.send((run(file, tell),));
    } on PdfCancelledException catch (e) {
      answers.send(e);
    } catch (e) {
      // Also a RangeError and the like, which a strange PDF can lead to.
      answers.send(FormatException('$e'));
    }
  }
}
