import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';

import 'app.dart';
import 'app_data.dart';
import 'backup/drive.dart';
import 'backup/google_auth.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(const [
      'DejaVu Sans',
      'Bizzilla Symbols',
    ], await rootBundle.loadString('assets/DEJAVU_LICENSE.txt'));
  });
  final folder = await getApplicationSupportDirectory();
  final client = http.Client();
  final auth = GoogleAuth.forThisDevice(folder, client);
  runApp(
    LabraApp(
      data: await AppData.load(
        folder.path,
        drive: auth == null ? null : Drive(client, auth),
      ),
    ),
  );
}
