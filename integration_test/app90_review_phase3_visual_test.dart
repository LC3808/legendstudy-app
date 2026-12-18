// Production widgets rendered with in-memory fixtures; no backend or account writes.
import 'dart:io';
import 'package:integration_test/integration_test.dart';
import '../test/app90_refined_ui_test.dart' as review;
import '../test/app90_phase3_ui_test.dart' as phase3;

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  review.nativeCapture = (name, tester) async {
    if (Platform.isAndroid) {
      await binding.convertFlutterSurfaceToImage();
      await tester.pumpAndSettle();
    }
    await binding.takeScreenshot(name);
  };
  phase3.nativeCapture = review.nativeCapture;
  review.main();
  phase3.main();
}
