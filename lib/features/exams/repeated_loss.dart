import '../../core/theme/app_theme.dart';
import '../internal_grades/analysis_evidence.dart';

import 'package:flutter/material.dart';

import '../study/scoring/mock_result_history.dart';
import '../study/scoring/scoring_models.dart';
import 'mock_loss.dart';

typedef LossScope = ({
  String subject,
  String label,
  int year,
  int grade,
  String variant,
  num maximum,
});
typedef LossExam = ({
  MockResultRecord record,
  ScoreResult score,
  String version,
});
typedef LossSlice = ({MockResultRecord record, LossSummary summary});

/// A retake cannot stand in for a missing first submission. Avoid choosing
/// between conflicting first attempts even when the scores happen to match.
Map<LossScope, List<MockResultRecord>> lossScopes(
  Iterable<MockResultRecord> rows,
) {
  final groups = <LossScope, Map<String, MockResultRecord?>>{};
  for (final r in rows) {
    if (r.attemptNumber != 1 ||
        r.subjectId == null ||
        r.subjectId!.isEmpty ||
        r.gradeLevel == null ||
        r.academicYear == null ||
        r.variant.isEmpty ||
        r.keyId.isEmpty) {
      continue;
    }
    final key = (
      subject: r.subjectId!,
      label: r.subject ?? '',
      year: r.academicYear!,
      grade: r.gradeLevel!,
      variant: r.variant,
      maximum: r.maxScore,
    );
    final exams = groups.putIfAbsent(key, () => {});
    exams[r.examId] = exams.containsKey(r.examId) ? null : r;
  }
  final output = <LossScope, List<MockResultRecord>>{};
  for (final entry in groups.entries) {
    final exams = entry.value.values.whereType<MockResultRecord>().toList()
      ..sort((a, b) => a.submittedAt.compareTo(b.submittedAt));
    if (exams.length >= 2) output[entry.key] = exams;
  }
  return output;
}

class RepeatedBand {
  RepeatedBand(this.points, this.version, this.exams);
  final num points;
  final String version;
  final List<LossSlice> exams;
  AnalysisEvidence get evidence => observe(
    'M6',
    percent,
    period,
    exams.map((e) => (e.record.id, e.record.revision)),
    partial: true,
  );
  int get loss => exams.fold(0, (n, e) => n + e.summary.loss);
  int get total => exams.fold(0, (n, e) => n + e.summary.total);
  int get missedCount => exams.where((e) => e.summary.loss > 0).length;
  int get count => exams.fold(0, (n, e) => n + e.summary.answers.length);
  double get percent => ((loss * 1000 + total ~/ 2) ~/ total) / 10;
  String get period => '${day(exams.first.record)} ~ ${day(exams.last.record)}';
  String day(MockResultRecord r) => r.submittedAt
      .toUtc()
      .add(const Duration(hours: 9))
      .toIso8601String()
      .split('T')
      .first;
}

List<RepeatedBand> repeatedLoss(List<LossExam> exams) {
  final out = <RepeatedBand>[];
  final versions = exams
      .map((x) => x.version)
      .where((x) => x.isNotEmpty)
      .toSet();
  for (final version in versions) {
    final matched = exams
        .where(
          (e) =>
              e.version == version &&
              e.score.maxScore == e.record.maxScore &&
              e.score.rawScore == e.record.rawScore,
        )
        .toList();
    final records = lossScopes(matched.map((e) => e.record));
    for (final group in records.values) {
      final buckets = <num, List<LossSlice>>{};
      for (final record in group) {
        final result = matched
            .singleWhere((x) => identical(x.record, record))
            .score;
        for (final p in result.answers.map((q) => q.points).toSet()) {
          buckets.putIfAbsent(p, () => []).add((
            record: record,
            summary: LossSummary(result.answers.where((q) => q.points == p)),
          ));
        }
      }
      for (final p in buckets.keys.toList()..sort()) {
        if (buckets[p]!.length >= 2) {
          out.add(RepeatedBand(p, version, buckets[p]!));
        }
      }
    }
  }
  return out;
}

class RepeatedLossPanel extends StatefulWidget {
  const RepeatedLossPanel({
    super.key,
    required this.rows,
    required this.fetch,
    required this.open,
  });
  final List<MockResultRecord> rows;
  final Future<ScoringAttempt> Function(MockResultRecord) fetch;
  final ValueChanged<MockResultRecord> open;
  @override
  State<RepeatedLossPanel> createState() => _RepeatedLossState();
}

class _RepeatedLossState extends State<RepeatedLossPanel> {
  bool busy = false, failed = false;
  LossScope? selected;
  List<RepeatedBand> results = [];
  Future<void> analyze(LossScope scope, List<MockResultRecord> group) async {
    setState(() {
      busy = true;
      failed = false;
      selected = scope;
      results = [];
    });
    try {
      final data = <LossExam>[];
      for (final r in group) {
        if (!mounted) return;
        final attempt = await widget.fetch(r);
        if (!mounted) return;
        scoringCheck(attempt.id == r.id && attempt.result != null);
        data.add((
          record: r,
          score: attempt.result!,
          version: attempt.draft.availability.scoringVersion,
        ));
      }
      results = repeatedLoss(data);
    } catch (_) {
      failed = true;
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final groups = lossScopes(widget.rows);
    if (groups.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      title: const Text('배점별 취약점 분석'),
      subtitle: const Text('현재 목록 · 시험별 첫 응시 기준'),
      children: [
        const Text('같은 과목·학년도·학년·시험지 유형·만점·채점 방식만 비교해요. 배점은 난이도를 뜻하지 않아요.'),
        for (final e in groups.entries)
          ListTile(
            selected: e.key == selected,
            title: Text('${e.key.label} · 고${e.key.grade} · ${e.key.year}학년도'),
            subtitle: Text(
              '${e.key.variant == 'common' ? '공통' : e.key.variant} · ${e.key.maximum}점 만점 · ${e.value.length}개 시험',
            ),
            trailing: e.key == selected
                ? const Icon(Icons.check, semanticLabel: '선택됨')
                : const Icon(Icons.analytics_outlined),
            onTap: busy ? null : () => analyze(e.key, e.value),
          ),
        if (busy)
          const LinearProgressIndicator()
        else if (failed)
          const Text('시험 상세를 불러오지 못했어요. 다시 선택해 주세요.')
        else if (selected != null && results.isEmpty)
          const Text('같은 기준의 배점이 두 시험 이상 필요해요.')
        else
          for (final band in results)
            ExpansionTile(
              title: Text(
                '${scoreText(band.points)}점 문항 · 감점률 ${band.evidence.value!.toStringAsFixed(1)}%',
              ),
              subtitle: Text(
                '감점 ${scoreValue(band.loss)} / ${scoreValue(band.total)}점 · ${band.count}문항\n${band.exams.length}개 시험 중 ${band.missedCount}개에서 감점',
              ),
              children: [
                Text('${band.period} · 제출일순'),
                if (band.exams.length < 3 || band.count < 10)
                  const Text('시험 3회, 같은 배점 10문항이 모이기 전에는 수치만 비교해요.'),
                const ExpansionTile(
                  leading: Icon(Icons.info_outline),
                  title: Text('감점률 계산 기준'),
                  children: [Text('감점률 = 감점 ÷ 해당 배점의 총점 × 100')],
                ),
                for (final e in band.exams)
                  ListTile(
                    title: Text('${band.day(e.record)} · ${e.record.title}'),
                    subtitle: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(e.summary.label),
                        ExcludeSemantics(
                          child: LinearProgressIndicator(
                            color: AppTokens.analysisLoss,
                            value: e.summary.loss / e.summary.total,
                          ),
                        ),
                        if (e.summary.missed.isNotEmpty)
                          Text(
                            '오답·미응답 ${e.summary.missed.map((q) => q.number).join(", ")}번 · 결과에서 복습',
                          ),
                      ],
                    ),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => widget.open(e.record),
                  ),
              ],
            ),
      ],
    );
  }
}
