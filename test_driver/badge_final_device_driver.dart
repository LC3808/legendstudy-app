import 'dart:convert';
import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final directory = Directory(
    Platform.environment['APP90_SCREENSHOT_DIR'] ?? 'build/badge-final-device',
  )..createSync(recursive: true);
  await integrationDriver(
    onScreenshot: (name, bytes, [args]) async {
      await File('${directory.path}/$name.png').writeAsBytes(bytes);
      return true;
    },
    responseDataCallback: (data) async {
      await File('${directory.path}/performance.json')
          .writeAsString(const JsonEncoder.withIndent('  ').convert(data));
    },
  );
}
