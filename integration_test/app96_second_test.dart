import '../test/app96_grade_goal_test.dart' as grades;

import 'package:integration_test/integration_test.dart';

import '../test/app96_home_interaction_test.dart' as home;

void main() {
  if (!const bool.fromEnvironment('APP96_QA')) return;
  IntegrationTestWidgetsFlutterBinding.ensureInitialized().testTextInput
      .register();
  if (!const bool.fromEnvironment('APP96_ONLY_GOAL')) home.main();
  if (!const bool.fromEnvironment('APP96_ONLY_HOME')) grades.main();
}
