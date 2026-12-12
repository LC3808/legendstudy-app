// Native-device rendering of production widgets with synthetic, in-memory data.
// No authentication, production reads/writes, or persisted device state mutation.
import 'dart:io';
import 'package:integration_test/integration_test.dart';
import '../test/app90_refined_ui_test.dart' as preview;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  preview.nativeCapture = (name, tester) async {
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
    }
    await binding.takeScreenshot(name);
  };
  preview.main();
}
