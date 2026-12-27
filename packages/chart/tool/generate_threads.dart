// Copies data/threads/*.csv into lib/src/thread_data.dart, so that the lists
// are available everywhere without reading files. Run it from packages/chart.
import 'dart:io';

/// The text of thread_data.dart for the lists in [folder].
String generate(String folder) {
  final out = StringBuffer(
    '// Made by tool/generate_threads.dart from data/threads. Do not edit.\n',
  );
  for (final name in const ['dmc', 'anchor', 'madeira', 'cosmo']) {
    final csv = File('$folder/$name.csv').readAsStringSync();
    out.write(
      "\nconst ${name}Csv = r'''\n${csv.replaceAll('\r\n', '\n')}''';\n",
    );
  }
  return '$out';
}

void main() =>
    File('lib/src/thread_data.dart')
        .writeAsStringSync(generate('../../data/threads'));
