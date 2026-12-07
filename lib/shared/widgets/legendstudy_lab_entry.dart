import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'shell_widgets.dart';

/// Native material browsing first. Feedback remains on the existing server HOLD.
class LegendStudyLabEntry extends StatelessWidget {
  const LegendStudyLabEntry({super.key});

  @override
  Widget build(BuildContext context) => CompactUtilityCard(
    title: '논술 LAB',
    body: '대학별 평가 기준에 맞춰 내 답안을 점검하고, 직접 고쳐써보세요',
    action: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Primary: in-app native 논술 LAB route (not an external URL).
        FilledButton(
          style: FilledButton.styleFrom(
            minimumSize: const Size(48, 48),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            textStyle: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          onPressed: () => context.push('/lab/essay'),
          child: const Text('논술 LAB 시작하기'),
        ),
        const SizedBox(height: AppTokens.space12),
        Text(
          '논술 LAB은 웹페이지에서 보면 더 편해요.',
          style: AppTokens.caption.copyWith(color: AppTokens.textSecondary),
        ),
      ],
    ),
  );
}
