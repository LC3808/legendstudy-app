import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../../essay/shared_history.dart';
import '../../essay/evaluation_report.dart';
import '../../essay/university_progress.dart';
import '../../internal_grades/analysis_evidence.dart';
import '../../internal_grades/learning_insight_summary.dart';
import '../../lab/mock_results_panel.dart';
import '../../study/scoring/mock_result_history.dart';
import '../../study/domain/study_models.dart';

typedef MiniPoint = ({String title, String short, num? value, String text});

class HomeMiniChart extends StatefulWidget {
  const HomeMiniChart({
    super.key,
    required this.points,
    required this.ceiling,
    this.grade = false,
  });
  final List<MiniPoint> points;
  final num ceiling;
  final bool grade;
  @override
  State<HomeMiniChart> createState() => _MiniState();
}

class _MiniState extends State<HomeMiniChart> {
  String? selected;
  @override
  Widget build(BuildContext context) {
    final valid = widget.points.where((p) => p.value != null);
    if (valid.length < 2) return const SizedBox.shrink();
    final chosen =
        valid.where((p) => p.title == selected).firstOrNull ?? valid.last;
    final primary = Theme.of(context).colorScheme.primary;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(
            '${chosen.title} · ${chosen.text}',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: primary),
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final width = (c.maxWidth / widget.points.length).clamp(
              48.0,
              100.0,
            );
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              reverse: true,
              child: Row(
                children: [
                  for (final p in widget.points)
                    SizedBox(
                      width: width,
                      child: Semantics(
                        selected: p == chosen,
                        label: '${p.title} ${p.text}',
                        button: true,
                        child: InkWell(
                          onTap: p.value == null
                              ? null
                              : () => setState(() => selected = p.title),
                          child: ExcludeSemantics(
                            child: Column(
                              children: [
                                SizedBox(
                                  height: 46,
                                  child: Align(
                                    alignment: Alignment.bottomCenter,
                                    child: p.value == null
                                        ? const Text('—')
                                        : AnimatedContainer(
                                            duration:
                                                MediaQuery.disableAnimationsOf(
                                                  context,
                                                )
                                                ? Duration.zero
                                                : const Duration(
                                                    milliseconds: 180,
                                                  ),
                                            width: 22,
                                            height:
                                                ((widget.grade
                                                            ? widget.ceiling +
                                                                  1 -
                                                                  p.value!
                                                            : p.value!) /
                                                        widget.ceiling)
                                                    .clamp(0.0, 1.0) *
                                                42,
                                            decoration: BoxDecoration(
                                              color: primary.withValues(
                                                alpha: p == chosen ? 1 : 0.32,
                                              ),
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  p.short,
                                  style: Theme.of(context).textTheme.labelSmall,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        if (widget.grade)
          const Text('등급 숫자가 작을수록 높은 막대', style: AppTokens.caption),
      ],
    );
  }
}

class TermMiniChart extends StatelessWidget {
  const TermMiniChart(this.metrics, this.scheme, {super.key});
  final List<Map<String, dynamic>> metrics;
  final String scheme;
  @override
  Widget build(BuildContext context) {
    final terms = <int, MiniPoint>{};
    for (final m in metrics) {
      if (m['scheme'] != scheme) continue;
      final parts = '${m["group"]}'.split(':');
      if (parts.length != 4 || parts.first != 'term') continue;
      final year = int.tryParse(parts[1]), semester = int.tryParse(parts[3]);
      if (year == null || semester == null || semester < 1 || semester > 2) {
        continue;
      }
      final a = m['average'];
      final v =
          a is num &&
              a.isFinite &&
              a >= 1 &&
              a <= (scheme == 'rank5' ? 5 : 9) &&
              m['missing_count'] == 0
          ? a
          : null;
      final k = year * 2 + semester;
      if (terms.containsKey(k)) return const SizedBox.shrink();
      terms[k] = (
        title: '$year년 $semester학기',
        short: '${year % 100}-$semester',
        value: v,
        text: v == null ? '기록 부족' : '${v.toStringAsFixed(2)}등급',
      );
    }
    final keys = terms.keys.toList()..sort();
    return HomeMiniChart(
      points: [
        for (final k in keys.reversed.take(6).toList().reversed) terms[k]!,
      ],
      ceiling: scheme == 'rank5' ? 5 : 9,
      grade: true,
    );
  }
}

class StudyMini extends StatelessWidget {
  const StudyMini(this.week, this.day, this.goal, {super.key});
  final List<int> week;
  final DateTime day;
  final Map<String, dynamic>? goal;
  @override
  Widget build(BuildContext context) {
    if (week.length != 7 || !week.any((v) => v > 0)) {
      return const SizedBox.shrink();
    }
    final total = week.skip(7 - day.weekday).fold<int>(0, (a, b) => a + b);
    final max = week.reduce((a, b) => a > b ? a : b);
    final dates = List.generate(7, (i) => day.subtract(Duration(days: 6 - i)));
    String target(String key, int actual) {
      final minutes = goal?[key];
      return minutes is num && minutes > 0
          ? ' · 목표 ${observe("S6", (actual * 100 / (minutes * 60000)).floor(), key == "daily_minutes" ? "오늘" : "이번 주", [("study_summary", null), (key, goal?["revision"]?.toString())]).value}%'
          : '';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '이번 주 ${studyDuration(total)}${target("weekly_minutes", total)}',
          style: AppTokens.cardTitle,
        ),
        if (target('daily_minutes', week.last).isNotEmpty)
          Text('오늘${target("daily_minutes", week.last)}'),
        HomeMiniChart(
          ceiling: max,
          points: [
            for (int i = 0; i < 7; i++)
              (
                title: '${dates[i].month}/${dates[i].day} 공부',
                short: '월화수목금토일'[dates[i].weekday - 1],
                text: week[i] == 0 ? '기록 없음' : studyDuration(week[i]),
                value: week[i] == 0 ? null : week[i],
              ),
          ],
        ),
      ],
    );
  }
}

final _recent = FutureProvider.autoDispose
    .family<List<MockResultRecord>, String>((ref, owner) async {
      final repo = ref.watch(mockResultRepositoryProvider)();
      if (repo.owner != owner) throw StateError('ACCOUNT_CHANGED');
      final result = await repo.results(const MockResultQuery());
      if (repo.owner != owner) throw StateError('ACCOUNT_CHANGED');
      return result.take(20).toList();
    }, retry: (_, _) => null);

final _lastFeedback = FutureProvider.autoDispose
    .family<List<String>, (String, String)>((ref, key) async {
      final client = ref.watch(supabaseClientProvider);
      if (client == null) return [];
      final history = SharedEssayHistory(client, key.$1);
      final data = await history.evaluationReport(false, key.$2, exam: true);
      history.checkOwner();
      final current = data.report, prior = data.before;
      final improved = prior == null
          ? null
          : compareEvaluationReports(prior, current)
                ?.where(
                  (c) =>
                      c.direction == 'IMPROVED' &&
                      c.after.name == c.before.name,
                )
                .firstOrNull;
      final action = [
        ...current.actions,
        ...current.weaknesses.map((w) => w.action),
      ].where((t) => t.trim().isNotEmpty).firstOrNull;
      return [
        if (improved != null) '개선 · ${improved.after.name}',
        if (action != null) '다음 답안 · $action',
      ];
    }, retry: (_, _) => null);

class _LatestTask extends ConsumerWidget {
  const _LatestTask(this.owner, this.question);
  final String owner, question;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final value = ref.watch(_lastFeedback((owner, question)));
    if (value.isLoading) return const LinearProgressIndicator();
    final lines = value.asData?.value;
    if (lines == null || lines.isEmpty) {
      return const Text('비교할 평가 요소나 저장된 개선 과제를 확인할 수 없어요.');
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final line in lines)
          Text(line, maxLines: 3, overflow: TextOverflow.ellipsis),
      ],
    );
  }
}

class HomeLabInsight extends ConsumerWidget {
  const HomeLabInsight({super.key, required this.fallback, this.essay = false});
  final Widget fallback;
  final bool essay;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authStateProvider);
    final id = auth.asData?.value.userId;
    if (id == null || auth.isLoading || auth.hasError) return fallback;
    if (essay) {
      final history = ref.watch(sharedEssayHistoryProvider(id)).asData?.value;
      if (history == null) return fallback;
      final schools = essayProgress(history).entries.toList()
        ..sort((a, b) => b.value.latest!.compareTo(a.value.latest!));
      if (schools.isEmpty) return fallback;
      final recent = schools.first;
      final question = history
          .where(
            (r) =>
                r.exam &&
                r.title.trim() == recent.key &&
                r.at == recent.value.latest,
          )
          .expand((r) => r.evaluations)
          .where((e) => e['state'] == 'COMPLETED')
          .firstOrNull?['id'];
      return DailyUtilityCard(
        title: '논술 LAB',
        icon: Icons.edit_note,
        action: TextButton(
          onPressed: () => context.push('/lab/essay/growth'),
          child: const Text('성장 보기'),
        ),
        body: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(recent.key, style: AppTokens.cardTitle),
            Text(
              '조회한 첨삭 완료 ${recent.value.completed.length}문항 · 재작성 ${recent.value.rewritten.length}문항',
            ),
            if (question is String)
              ExpansionTile(
                key: ValueKey((id, question)),
                title: const Text('최근 첨삭 첫 문항 · 개선과 과제'),
                children: [_LatestTask(id, question)],
              ),
            TextButton(
              onPressed: () => context.push('/lab/essay'),
              child: const Text('논술 학습 이어가기'),
            ),
          ],
        ),
      );
    }
    final data = ref.watch(_recent(id)).asData?.value;
    if (data == null || data.isEmpty) return fallback;
    final m = data.first;
    final changes = mockLearningChanges(
      data,
      DateTime.now().millisecondsSinceEpoch,
    );
    return DailyUtilityCard(
      title: '나의 수능',
      icon: Icons.fact_check_outlined,
      action: TextButton(
        onPressed: () async {
          await context.push('/lab/csat-mock');
          if (context.mounted) ref.invalidate(_recent(id));
        },
        child: const Text('수능 LAB'),
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '${m.subject ?? m.title} · ${m.rawScore}/${m.maxScore}점',
            style: AppTokens.cardTitle,
          ),
          Text(
            '${m.examDate ?? m.title} · ${m.gradeKind == "confirmed" && m.actualGrade == null ? "확정 " : ""}${m.gradeLabel}',
          ),
          if (changes.isNotEmpty)
            Text('최근 채점 조회분 · 공식 첫 채점', style: AppTokens.caption),
          for (final c in changes.take(2))
            Text('${c.label}  ${c.previous} → ${c.current}등급'),
        ],
      ),
    );
  }
}
