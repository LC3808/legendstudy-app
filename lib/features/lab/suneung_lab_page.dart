import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/shell_widgets.dart';
import '../study/study_providers.dart';
import '../../core/supabase/supabase_providers.dart';
import '../wrong_notes/wrong_note_host.dart';
import 'manual_score/manual_score_widgets.dart';
import 'score_summary.dart';

class SuneungLabPage extends ConsumerWidget {
  const SuneungLabPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ShellPage(
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: AppTokens.space16),
          child: Text(
            '모의고사·수능 성적을 기록하고 한눈에 살펴보세요.',
            style: AppTokens.secondary,
          ),
        ),
        // 1) 2×2 메뉴
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MenuTile(
                  icon: Icons.menu_book_outlined,
                  label: '모의고사·수능\n시험 보기',
                  onTap: () {
                    ref.read(studyControllerProvider).selectMock(true);
                    context.go('/study');
                  },
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: _MenuTile(
                  icon: Icons.edit_note_outlined,
                  label: '점수 입력',
                  onTap: () => context.push(
                    ref.read(authStateProvider).asData?.value.userId == null
                        ? '/auth'
                        : '/lab/csat-mock/score-input',
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: _MenuTile(
                  icon: Icons.insights_outlined,
                  label: '성적 분석',
                  comingSoon: true,
                  onTap: () => showComingSoon(context),
                ),
              ),
              const SizedBox(width: AppTokens.space12),
              Expanded(
                child: _MenuTile(
                  icon: Icons.school_outlined,
                  label: '합격 가능\n대학 조회',
                  comingSoon: true,
                  onTap: () => showComingSoon(context),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space16),
        // 2) 나의 오답노트 (독립 카드)
        if (ref.watch(wrongNoteEnabledProvider))
          _WrongNoteCard(onTap: () => context.push('/wrong-notes')),
        const SizedBox(height: AppTokens.space24),
        // 3) 나의 성적 기록
        const ScoreOverviewPage(inLab: true),
      ],
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({
    required this.icon,
    required this.label,
    required this.onTap,
    this.comingSoon = false,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool comingSoon;

  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: comingSoon ? '$label, 준비 중' : label.replaceAll('\n', ' '),
    child: ExcludeSemantics(
      child: Material(
        color: comingSoon ? const Color(0xffeef2f6) : AppTokens.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 104),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              border: Border.all(color: AppTokens.majorSurfaceBorder),
              boxShadow: AppTokens.majorSurfaceShadow,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: AppTokens.primaryInk),
                    const Spacer(),
                    if (comingSoon)
                      const Flexible(flex: 5, child: _SoonBadge()),
                  ],
                ),
                const SizedBox(height: 8),
                const Spacer(),
                Text(
                  label,
                  style: AppTokens.cardTitle.copyWith(
                    color: AppTokens.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class _SoonBadge extends StatelessWidget {
  const _SoonBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: AppTokens.background,
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      border: Border.all(color: AppTokens.cardBorder),
    ),
    child: const Text(
      '준비 중',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppTokens.textSecondary,
      ),
    ),
  );
}

class _WrongNoteCard extends StatelessWidget {
  const _WrongNoteCard({required this.onTap});
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: AppTokens.surface,
    borderRadius: BorderRadius.circular(AppTokens.radiusMd),
    child: InkWell(
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(AppTokens.space16),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          border: Border.all(color: AppTokens.cardBorder),
        ),
        child: Row(
          children: [
            const Icon(Icons.rule_folder_outlined, color: AppTokens.primaryInk),
            const SizedBox(width: AppTokens.space12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('나의 오답노트', style: AppTokens.cardTitle),
                  const SizedBox(height: 2),
                  Text('틀린 문제를 다시 확인해요.', style: AppTokens.secondary),
                ],
              ),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    ),
  );
}
