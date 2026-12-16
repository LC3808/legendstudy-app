// 수능 LAB 메인 (Claude: UI/UX)
//
// 구성(Owner 2026-12-16):
//  1) 2×2 메뉴: [모의고사·수능 시험 보기][점수 입력] / [성적 분석][합격 가능 대학 조회]
//     - 성적 분석 / 합격 가능 대학 조회는 준비 중 → 탭하면 "서비스 준비 중이에요."
//  2) 나의 오답노트: 2×2 아래 독립 테두리 카드 → 기존 오답노트(답안 확인) 기능
//  3) 나의 성적 기록: 제목 + (우측)새로고침 + 연도·학년·과목 필터 + 기록 목록
//     (기존 자동채점 성적과 함께 조회; 하단 '모의고사로 가기' 없음)
//
// 저장·등급 산출은 Codex. 이 화면은 조회/진입/입력 화면 연결만 담당한다.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import '../../shared/widgets/shell_widgets.dart';
import '../study/study_providers.dart';
import '../study/application/study_controller.dart';
import '../study/scoring/scoring_models.dart';
import '../study/scoring/scoring_pages.dart';
import '../study/scoring/scoring_display_title.dart';
import 'manual_score/manual_score_models.dart';
import 'manual_score/manual_score_widgets.dart';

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
        Row(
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
                onTap: () => context.push('/lab/csat-mock/score-input'),
              ),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        Row(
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
        const SizedBox(height: AppTokens.space16),
        // 2) 나의 오답노트 (독립 카드)
        _WrongNoteCard(
          onTap: () => Navigator.of(context, rootNavigator: true).push(
            MaterialPageRoute<void>(builder: (_) => const WrongNotesPage()),
          ),
        ),
        const SizedBox(height: AppTokens.space24),
        // 3) 나의 성적 기록
        const MyScoreRecordSection(),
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
        color: AppTokens.surface,
        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppTokens.radiusMd),
          onTap: onTap,
          child: Container(
            height: 118,
            padding: const EdgeInsets.all(AppTokens.space16),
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
                    if (comingSoon) const _SoonBadge(),
                  ],
                ),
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
                  Text(
                    '채점한 모의고사의 틀린 문제를 다시 확인해요.',
                    style: AppTokens.secondary,
                  ),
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

/// 나의 성적 기록 — 기존 자동채점 성적을 함께 조회. 제목 우측 새로고침, 연도·학년·과목
/// 필터. (직접 입력 성적은 Codex 연동 후 같은 목록에 합류한다.)
class MyScoreRecordSection extends ConsumerStatefulWidget {
  const MyScoreRecordSection({super.key});
  @override
  ConsumerState<MyScoreRecordSection> createState() =>
      _MyScoreRecordSectionState();
}

class _MyScoreRecordSectionState extends ConsumerState<MyScoreRecordSection> {
  int? _year, _grade;
  String? _subject;
  bool _refreshing = false;

  int? _parseYear(String title) =>
      int.tryParse(RegExp(r'(20\d{2})').firstMatch(title)?.group(1) ?? '');
  int? _parseGrade(String title) =>
      int.tryParse(RegExp(r'고\s?([1-3])').firstMatch(title)?.group(1) ?? '');

  ManualGradeView _gradeView(ScoreResult? r) {
    if (r == null || !r.hasGradeBasis || r.grade == null) {
      return const ManualGradeView.none();
    }
    return ManualGradeView(
      r.grade,
      r.gradeStatus == 'estimated'
          ? ManualGradeSource.systemEstimate
          : ManualGradeSource.officialConfirmed,
    );
  }

  Future<void> _refresh() async {
    setState(() => _refreshing = true);
    try {
      await ref.read(studyControllerProvider).sync();
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final study = ref.watch(studyControllerProvider);
    final all = study.attempts.reversed.toList();
    final years =
        all.map((a) => _parseYear(a.title)).whereType<int>().toSet().toList()
          ..sort((a, b) => b.compareTo(a));
    final grades =
        all.map((a) => _parseGrade(a.title)).whereType<int>().toSet().toList()
          ..sort();
    final subjects = all
        .map((a) => a.subject)
        .whereType<String>()
        .toSet()
        .toList();
    final rows = all.where((a) {
      final y = _parseYear(a.title), g = _parseGrade(a.title);
      return (_year == null || y == _year) &&
          (_grade == null || g == _grade) &&
          (_subject == null || a.subject == _subject);
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text('나의 성적 기록', style: AppTokens.sectionTitle),
            ),
            IconButton(
              tooltip: '새로고침',
              onPressed: _refreshing ? null : _refresh,
              icon: _refreshing
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.refresh),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space8),
        Wrap(
          spacing: AppTokens.space8,
          runSpacing: AppTokens.space8,
          children: [
            _FilterDropdown(
              label: '연도',
              value: _year,
              options: [for (final y in years) (y, '$y년')],
              onChanged: (v) => setState(() => _year = v),
            ),
            _FilterDropdown(
              label: '학년',
              value: _grade,
              options: [for (final g in grades) (g, '고$g')],
              onChanged: (v) => setState(() => _grade = v),
            ),
            _FilterDropdown<String>(
              label: '과목',
              value: _subject,
              options: [for (final s in subjects) (s, s)],
              onChanged: (v) => setState(() => _subject = v),
            ),
          ],
        ),
        const SizedBox(height: AppTokens.space12),
        if (!study.ready)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: AppTokens.space24),
            child: Center(child: CircularProgressIndicator()),
          )
        else if (rows.isEmpty)
          _EmptyRecords(hasAny: all.isNotEmpty)
        else
          for (final a in rows)
            _RecordRow(
              attempt: a,
              grade: _gradeView(a.result),
              onTap: () => _openAttempt(context, study, a.id),
            ),
      ],
    );
  }

  void _openAttempt(BuildContext context, StudyController study, String id) {
    final epoch = study.viewGeneration;
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(
        builder: (_) => ListenableBuilder(
          listenable: study,
          builder: (context, _) => Scaffold(
            appBar: AppBar(title: const Text('성적 상세')),
            body: SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppTokens.space16),
                child: epoch != study.viewGeneration
                    ? const Text('계정이 변경되었어요.')
                    : ScoringAttemptView(study: study, id: id),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RecordRow extends StatelessWidget {
  const _RecordRow({
    required this.attempt,
    required this.grade,
    required this.onTap,
  });
  final ScoringAttempt attempt;
  final ManualGradeView grade;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final r = attempt.result;
    final score = r == null ? '채점 확인' : '${r.rawScore} / ${r.maxScore}점';
    return Padding(
      padding: const EdgeInsets.only(bottom: AppTokens.space8),
      child: Material(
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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        scoringResultTitleOf(attempt),
                        style: AppTokens.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Text(score, style: AppTokens.secondary),
                          const SizedBox(width: AppTokens.space12),
                          if (grade.visible) ManualGradeBadge(grade),
                        ],
                      ),
                    ],
                  ),
                ),
                const _AutoBadge(),
                const SizedBox(width: AppTokens.space8),
                const Icon(Icons.chevron_right),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// 입력 방식 배지(자동채점). 직접 입력 기록이 합류하면 '직접 입력' 배지와 구분된다.
class _AutoBadge extends StatelessWidget {
  const _AutoBadge();
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: AppTokens.background,
      borderRadius: BorderRadius.circular(AppTokens.radiusPill),
      border: Border.all(color: AppTokens.cardBorder),
    ),
    child: const Text(
      '자동채점',
      style: TextStyle(
        fontSize: 11,
        fontWeight: FontWeight.w700,
        color: AppTokens.textSecondary,
      ),
    ),
  );
}

String scoringResultTitleOf(ScoringAttempt a) {
  final base = scoringDisplayTitle(a.title);
  return a.subject == null ? base : '$base · ${a.subject}';
}

class _EmptyRecords extends StatelessWidget {
  const _EmptyRecords({required this.hasAny});
  final bool hasAny;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(AppTokens.space20),
    decoration: BoxDecoration(
      color: AppTokens.surface,
      borderRadius: BorderRadius.circular(AppTokens.radiusMd),
      border: Border.all(color: AppTokens.cardBorder),
    ),
    child: Column(
      children: [
        const Icon(Icons.inbox_outlined, color: AppTokens.textTertiary),
        const SizedBox(height: AppTokens.space8),
        Text(
          hasAny ? '조건에 맞는 성적이 없어요.' : '아직 기록한 성적이 없어요.',
          style: AppTokens.secondary,
        ),
        if (!hasAny) ...[
          const SizedBox(height: 2),
          Text(
            '시험을 보거나 점수를 입력하면 여기에 쌓여요.',
            style: AppTokens.caption,
          ),
        ],
      ],
    ),
  );
}

class _FilterDropdown<T> extends StatelessWidget {
  const _FilterDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onChanged,
  });
  final String label;
  final T? value;
  final List<(T, String)> options;
  final void Function(T?) onChanged;

  @override
  Widget build(BuildContext context) => IntrinsicWidth(
    child: DropdownButtonFormField<T?>(
      initialValue: value,
      isDense: true,
      decoration: InputDecoration(
        labelText: label,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      items: [
        DropdownMenuItem<T?>(value: null, child: Text('$label 전체')),
        for (final o in options)
          DropdownMenuItem<T?>(value: o.$1, child: Text(o.$2)),
      ],
      onChanged: onChanged,
    ),
  );
}

/// 나의 오답노트 — 채점한 모의고사의 틀린 문제를 다시 확인(기존 기능 재사용).
class WrongNotesPage extends ConsumerWidget {
  const WrongNotesPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyControllerProvider);
    return Scaffold(
      appBar: AppBar(title: const Text('나의 오답노트')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(AppTokens.space20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                '채점한 모의고사를 선택하면 틀린 문제와 미응답 문제를 다시 볼 수 있어요.',
                style: AppTokens.secondary,
              ),
              const SizedBox(height: AppTokens.space16),
              if (!study.ready)
                const Center(child: CircularProgressIndicator())
              else if (study.attempts.isEmpty)
                Text('아직 채점한 모의고사가 없어요.', style: AppTokens.secondary)
              else
                ScoringHistory(study: study),
            ],
          ),
        ),
      ),
    );
  }
}
