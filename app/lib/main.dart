import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'app_data.dart';
import 'files/incoming_files.dart';

Future<void> main(List<String> arguments) async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'DejaVu Sans',
      'Bizzilla Symbols',
    ], await rootBundle.loadString('assets/DEJAVU_LICENSE.txt'));
    yield LicenseEntryWithLineBreaks(const [
      'CosmoToRGB',
    ], await rootBundle.loadString('assets/COSMO_LICENSE.txt'));
    // It comes as a built library, so Flutter doesn't know its licences.
    final pdfium = await rootBundle.loadString('assets/PDFIUM_LICENSES.txt');
    for (final licence in pdfium.split('======== next ========')) {
      yield LicenseEntryWithLineBreaks(const ['PDFium'], licence.trim());
    }
  });
  final folder = await getApplicationSupportDirectory();
  runApp(
    LabraApp(
      data: await AppData.load(folder.path),
      files: IncomingFiles(arguments),
    ),
  );
}
