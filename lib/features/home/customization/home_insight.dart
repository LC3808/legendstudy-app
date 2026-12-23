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
import '../../internal_grades/lab_presentation.dart';
import '../../internal_grades/learning_insight_summary.dart';
import '../../lab/mock_results_panel.dart';
import '../../study/scoring/mock_result_history.dart';
import '../../study/domain/study_models.dart';

typedef MiniPoint = ({String title, String short, num? value, String text});

class HomeMiniChart extends StatefulWidget {
  const HomeMiniChart({super.key, required this.points, required this.ceiling});
  final List<MiniPoint> points;
  final num ceiling;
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
                                                (p.value! / widget.ceiling)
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
      ],
    );
  }
}

/// Display the last six semester slots. A missing semester is an explicit gap.
List<LabGradePoint> homeGradeTerms(
  List<Map<String, dynamic>> metrics,
  String scheme,
) {
  final values = <int, double?>{};
  for (final row in metrics) {
    if (row['scheme'] != scheme) continue;
    final parts = '${row["group"]}'.split(':');
    if (parts.length != 4 || parts.first != 'term') continue;
    final year = int.tryParse(parts[1]), semester = int.tryParse(parts[3]);
    if (year == null || semester == null || semester < 1 || semester > 2) {
      continue;
    }
    final k = year * 2 + semester - 1;
    final v = row['average'];
    values[k] =
        !values.containsKey(k) &&
            v is num &&
            v.isFinite &&
            v >= 1 &&
            v <= (scheme == 'rank5' ? 5 : 9) &&
            row['missing_count'] == 0 &&
            row['eligible_count'] != 0
        ? v.toDouble()
        : null;
  }
  if (values.isEmpty) return [];
  final keys = values.keys.toList()..sort();
  return [
    for (
      var t = keys.first.clamp(keys.last - 5, keys.last);
      t <= keys.last;
      t++
    )
      LabGradePoint('${t ~/ 2 % 100}-${t % 2 + 1}', values[t], t),
  ];
}

class TermMiniChart extends StatefulWidget {
  const TermMiniChart(this.metrics, this.scheme, {super.key});
  final List<Map<String, dynamic>> metrics;
  final String scheme;
  @override
  State<TermMiniChart> createState() => _TermState();
}

class _TermState extends State<TermMiniChart> {
  int? selected;
  @override
  Widget build(BuildContext context) {
    final terms = homeGradeTerms(widget.metrics, widget.scheme);
    if (terms.where((t) => t.value != null).length < 2) {
      return const SizedBox.shrink();
    }
    final index = terms.indexWhere(
      (t) => t.order == selected && t.value != null,
    );
    final active = index >= 0
        ? index
        : terms.lastIndexWhere((t) => t.value != null);
    String title(LabGradePoint p) =>
        '${p.order ~/ 2}년 ${p.order % 2 + 1}학기 · ${p.value == null ? "기록 없음" : "${p.value!.toStringAsFixed(2)}등급"}';
    final scale = widget.scheme == 'rank5' ? 5 : 9;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 6),
        Semantics(
          liveRegion: true,
          child: Text(
            '${title(terms[active])} · 위로 갈수록 우수',
            style: Theme.of(context).textTheme.labelLarge
                ?.copyWith(color: AppTokens.primary),
          ),
        ),
        LayoutBuilder(
          builder: (context, c) {
            final painter = GradeLinePainter(terms, scale, active: active);
            final (best, span) = painter.limits;
            final axisWidth = MediaQuery.textScalerOf(context).scale(36);
            final cell = ((c.maxWidth - axisWidth) / terms.length).clamp(
              MediaQuery.textScalerOf(context).scale(28).clamp(48.0, 90.0),
              double.infinity,
            );
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: axisWidth,
                  height: 66,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      for (final n in [best, best + span])
                        SizedBox(
                          height: 24,
                          child: Center(
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                n.toStringAsFixed(2),
                                style: AppTokens.caption,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    reverse: true,
                    child: SizedBox(
                      width: cell * terms.length,
                      child: Stack(
                        children: [
                          Positioned(
                            top: 0,
                            left: 0,
                            right: 0,
                            height: 66,
                            child: CustomPaint(painter: painter),
                          ),
                          Row(
                            children: [
                              for (final (i, p) in terms.indexed)
                                Expanded(
                                  child: Semantics(
                                    button: p.value != null,
                                    selected: i == active,
                                    label: title(p),
                                    child: InkWell(
                                      onTap: p.value == null
                                          ? null
                                          : () => setState(
                                              () => selected = p.order,
                                            ),
                                      child: ExcludeSemantics(
                                        child: Padding(
                                          padding: const EdgeInsets.only(
                                            top: 67,
                                            bottom: 4,
                                          ),
                                          child: Text(
                                            p.value == null ? '—' : p.label,
                                            textAlign: TextAlign.center,
                                            style: AppTokens.caption.copyWith(
                                              color: i == active
                                                  ? AppTokens.primary
                                                  : AppTokens.textSecondary,
                                              fontWeight: i == active
                                                  ? FontWeight.bold
                                                  : FontWeight.normal,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ],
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

final recentHomeMockProvider = FutureProvider.autoDispose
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
              '첨삭 완료 ${recent.value.completed.length}문항 · 재작성 ${recent.value.rewritten.length}문항',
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
    final data = ref.watch(recentHomeMockProvider(id)).asData?.value;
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
          if (context.mounted) ref.invalidate(recentHomeMockProvider(id));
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
