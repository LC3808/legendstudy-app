// Run only in the isolated APP96 QA application. No sign-in, live writes,
// external scoring. Test text input does not exercise the OS IME.
import 'package:integration_test/integration_test.dart';

import '../test/app96_connections_test.dart' as connections;
import '../test/app96_grade_explorer_test.dart' as grades;
import '../test/app96_mock_loss_test.dart' as exams;
import '../test/app96_review_timeline_test.dart' as notes;

void main() {
  if (!const bool.fromEnvironment('APP96_QA')) return;
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  binding.testTextInput.register();
  connections.main();
  grades.main();
  exams.main();
  notes.main();
}
