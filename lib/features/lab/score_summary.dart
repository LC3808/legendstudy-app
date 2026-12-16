import '../../core/theme/app_theme.dart';
import '../../shared/widgets/shell_widgets.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../study/study_providers.dart';
import '../../core/supabase/supabase_providers.dart';
import 'mock_results_panel.dart';
import '../study/scoring/scoring_display_title.dart';
import '../study/scoring/scoring_models.dart';
import '../study/scoring/practice_grade.dart';
import '../study/scoring/scoring_pages.dart';

String mockScoreSummary(List<ScoringAttempt> attempts, {bool compact = false}) {
  final rows =
      attempts
          .where(
            (a) => a.outcome == ScoringOutcome.complete && a.result != null,
          )
          .toList()
        ..sort(
          (a, b) => (b.result!.submittedAt ?? b.completedAt ?? DateTime(1970))
              .compareTo(
                a.result!.submittedAt ?? a.completedAt ?? DateTime(1970),
              ),
        );
  if (rows.isEmpty) return '성적을 입력해 주세요.';
  final a = rows.first, r = rows.first.result!;
  final grade = PracticeGrade.forAttempt(a)?.label ?? r.gradeLabel;
  if (compact) {
    final subject = a.subject?.trim();
    final label = subject == null || subject.isEmpty
        ? scoringDisplayTitle(a.title)
        : subject;
    return '$label · ${r.rawScore}/${r.maxScore}점 · $grade';
  }
  return '${a.subject ?? a.title} · ${r.rawScore}/${r.maxScore}점 · $grade';
}

/// Bounded snapshot of confirmed results, not cross-exam growth inference.
String mockScoreComment(List<ScoringAttempt> attempts) {
  final rows =
      attempts
          .where(
            (a) => a.outcome == ScoringOutcome.complete && a.result != null,
          )
          .toList()
        ..sort(
          (a, b) => (b.result!.submittedAt ?? b.completedAt ?? DateTime(1970))
              .compareTo(
                a.result!.submittedAt ?? a.completedAt ?? DateTime(1970),
              ),
        );
  if (rows.isEmpty) return '분석할 성적이 아직 부족해요.';
  final result = rows.first.result!;
  final correct = result.answers.where((a) => a.isCorrect).length;
  return '최근 결과는 ${result.answers.length}문항 중 $correct문항 정답이에요.';
}

class MyScoreSummary extends ConsumerWidget {
  const MyScoreSummary({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyControllerProvider);
    return Column(
      children: [
        ListTile(
          key: const Key('my-essay-lab'),
          contentPadding: EdgeInsets.zero,
          title: const Text('논술 LAB'),
          subtitle: const Text('성장 분석과 첨삭 기록'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/lab/essay/growth'),
        ),
        const Divider(),
        ListTile(
          key: const Key('my-school-lab'),
          contentPadding: EdgeInsets.zero,
          title: const Text('내신 LAB'),
          subtitle: const Text('내신 성적 분석 · 준비 중'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/lab/school-scores'),
        ),
        const Divider(),
        ListTile(
          key: const Key('my-mock-lab'),
          contentPadding: EdgeInsets.zero,
          title: const Text('수능 LAB'),
          subtitle: Text(
            !study.ready ? '성적 확인 중' : mockScoreSummary(study.attempts),
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => context.push('/lab/scores'),
        ),
      ],
    );
  }
}

class ScoreOverviewPage extends ConsumerWidget {
  const ScoreOverviewPage({super.key, this.inLab = false});
  final bool inLab;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyControllerProvider);
    final auth = ref.watch(authStateProvider);
    final owner = auth.value?.userId;
    final children = <Widget>[
      if (inLab && owner == null)
        const Text('나의 성적 기록', style: AppTokens.sectionTitle),
      if (auth.hasError) ...[
        const Text('로그인 상태를 확인하지 못했어요.'),
        TextButton(
          onPressed: () => ref.invalidate(authStateProvider),
          child: const Text('다시 시도'),
        ),
      ] else if (!study.ready || auth.isLoading)
        const LinearProgressIndicator()
      else if (owner != null && study.signedInOwner != owner)
        const LinearProgressIndicator()
      else if (owner != null)
        MockResultsPanel(
          key: ValueKey(owner),
          owner: owner,
          study: study,
          inLab: inLab,
        )
      else ...[
        const Text('로그인 전 결과는 이 기기에만 보관돼요.'),
        Text(mockScoreSummary(study.attempts)),
        ScoringHistory(study: study),
      ],
      if (!inLab && owner == null)
        TextButton(
          onPressed: () {
            study.selectMock(true);
            context.go('/study');
          },
          child: const Text('모의고사로 가기'),
        ),
    ];
    return inLab
        ? Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: children,
          )
        : ShellPage(children: children);
  }
}

class SchoolScorePage extends StatelessWidget {
  const SchoolScorePage({super.key});
  @override
  Widget build(BuildContext context) =>
      const ShellPage(children: [Text('내신 성적 입력과 상세 분석은 아직 지원하지 않아요.')]);
}
