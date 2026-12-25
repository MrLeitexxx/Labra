import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app.dart';

void main() {
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'DejaVu Sans',
      'Bizzilla Symbols',
    ], await rootBundle.loadString('assets/DEJAVU_LICENSE.txt'));
  });
  runApp(const LabraApp());
}
