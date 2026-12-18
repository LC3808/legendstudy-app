import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'scoring_display_title.dart';

/// Exam identity without a competing warning-colored card.
class ExamTitleBanner extends StatelessWidget {
  const ExamTitleBanner({super.key, required this.title, this.subject});
  final String title;
  final String? subject;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: AppTokens.space8),
    child: Text(
      scoringResultTitle(title, subject),
      style: Theme.of(context).textTheme.titleLarge,
    ),
  );
}
