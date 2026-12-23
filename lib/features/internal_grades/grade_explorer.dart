import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'internal_grades.dart';
import 'lab_presentation.dart';

int _term(GradeCourse c) =>
    (c.context['academic_year'] as int) * 2 +
    (c.context['semester'] as int) -
    1;
String _period(int t) => '${t ~/ 2}년 ${t % 2 + 1}학기';
String _subject(GradeCourse c) =>
    (c.values['subject_group'] as String?) ?? '미분류';
num _weight(GradeCourse c) => (c.values['credits'] ?? c.values['units']) as num;
String _fmt(num v) => v.toStringAsFixed(2);
num _mean(Iterable<GradeCourse> rows) =>
    gradeMetrics(rows).firstWhere((m) => m['group'] == 'overall')['average']
        as num;

/// All hypothetical grades live only for this open analysis. Never write to
/// records or the inactive scenario contract.
class GradeExplorer extends StatefulWidget {
  const GradeExplorer({
    super.key,
    required this.repository,
    required this.scheme,
    required this.overall,
  });
  final GradeRepository repository;
  final String scheme;
  final Map<String, dynamic>? overall;
  @override
  State<GradeExplorer> createState() => _GradeExplorerState();
}

class _GradeExplorerState extends State<GradeExplorer> {
  late final records = widget.repository.list();
  final assumed = <String, int>{};
  int? selected;
  String? subject;
  bool simulate = false, table = false;

  @override
  Widget build(BuildContext context) => FutureBuilder<List<GradeCourse>>(
    future: records,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Text('성적을 불러오지 못했어요. 상단에서 새로고침해 주세요.');
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final scoped = activeGradeCourses(snapshot.requireData)
          .where((r) => r.values['scheme'] == widget.scheme)
          .toList();
      final rows =
          scoped
              .where(
                (r) =>
                    r.values['rank_grade'] is num &&
                    (r.values['credits'] ?? r.values['units']) != null,
              )
              .toList()
            ..sort((a, b) => _term(b).compareTo(_term(a)));
      if (rows.isEmpty) return const Text('학점 또는 이수단위와 석차등급을 입력해 주세요.');
      final actual = widget.overall?['average'];
      if (actual != _mean(rows) ||
          widget.overall?['eligible_count'] != rows.length) {
        return const Text('성적과 분석의 기준이 달라요. 상단에서 새로고침해 주세요.');
      }
      final terms = rows.map(_term).toSet();
      final t = selected ?? terms.first;
      final termRows = rows.where((r) => _term(r) == t).toList();
      final scale = widget.scheme == 'rank5' ? 5 : 9;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final mode in [false, true])
                ChoiceChip(
                  label: Text(mode ? '성적 시뮬레이터' : '교과별 강약점'),
                  selected: simulate == mode,
                  onSelected: (_) => setState(() => simulate = mode),
                ),
            ],
          ),
          const SizedBox(height: 12),
          DropdownButton<int>(
            isExpanded: true,
            value: t,
            items: [
              for (final term in terms)
                DropdownMenuItem(value: term, child: Text(_period(term))),
            ],
            onChanged: (v) => setState(() {
              selected = v;
              subject = null;
            }),
          ),
          const SizedBox(height: 12),
          if (scoped.length != rows.length)
            Text('등급 또는 학점·단위 누락 ${scoped.length - rows.length}과목 제외 · 입력분 기준'),
          if (simulate)
            ...simulation(rows, termRows, actual as num, scale)
          else
            ...comparison(rows, termRows, t, scale, scoped),
        ],
      );
    },
  );

  List<Widget> simulation(
    List<GradeCourse> rows,
    List<GradeCourse> current,
    num actual,
    int scale,
  ) {
    final total = rows.fold<num>(0, (sum, r) => sum + _weight(r));
    final simulated = rows
        .map(
          (r) => assumed.containsKey(r.id)
              ? GradeCourse(
                  id: r.id,
                  revision: r.revision,
                  context: r.context,
                  values: {...r.values, 'rank_grade': assumed[r.id]},
                )
              : r,
        )
        .toList();
    final forecast = _mean(simulated);
    final period = _term(current.first);
    return [
      LabSurface(
        color: AppTokens.primarySoft,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('누적 실제 평균 ${_fmt(actual)}등급', style: LabText.card),
            Semantics(
              liveRegion: true,
              child: Text('가정 ${_fmt(forecast)}등급', style: LabText.section),
            ),
            Text(
              '전체 ${rows.length}과목 중 ${assumed.length}개 변경 · ${_fmt((actual - forecast).abs())}등급 ${forecast < actual
                  ? '개선'
                  : forecast > actual
                  ? '하락'
                  : '차이'}',
            ),
            const Text(
              '모든 학기의 가정을 반영해요. 실제 성적에 저장하거나 대학별 환산에 사용하지 않아요.',
              style: AppTokens.secondary,
            ),
            TextButton(
              onPressed: assumed.isEmpty ? null : () => setState(assumed.clear),
              child: const Text('가정 초기화'),
            ),
          ],
        ),
      ),
      const SizedBox(height: 16),
      _TermGoal(
        key: ValueKey(period),
        term: period,
        scale: scale,
        actual: _mean(current),
        forecast: _mean(simulated.where((r) => _term(r) == period)),
      ),
      const SizedBox(height: 16),
      for (final r in current) ...[
        LabSurface(
          outlined: true,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${r.values['subject_name']} · ${_weight(r)}${r.values['credits'] == null ? '단위' : '학점'}',
                style: LabText.card,
              ),
              Text('실제 ${r.values['rank_grade']}등급'),
              Semantics(
                label: "${r.values['subject_name']} 가정 등급",
                child: DropdownButton<int>(
                  isExpanded: true,
                  value:
                      assumed[r.id] ?? (r.values['rank_grade'] as num).toInt(),
                  items: [
                    for (var i = 1; i <= scale; i++)
                      DropdownMenuItem(value: i, child: Text('가정 $i등급')),
                  ],
                  onChanged: (v) => setState(() {
                    if (v == r.values['rank_grade']) {
                      assumed.remove(r.id);
                    } else {
                      assumed[r.id] = v!;
                    }
                  }),
                ),
              ),
              if (r.values['rank_grade'] == 1)
                const Text('이미 1등급이에요.')
              else ...[
                Text('한 등급 개선 시 누적 평균 ${_fmt(_weight(r) / total)}등급 개선'),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: _weight(r) / total,
                    minHeight: 8,
                    backgroundColor: AppTokens.primarySoft,
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
      ],
    ];
  }

  List<Widget> comparison(
    List<GradeCourse> rows,
    List<GradeCourse> current,
    int t,
    int scale,
    List<GradeCourse> scoped,
  ) {
    final mean = _mean(current);
    final names = current.map(_subject).where((s) => s != '미분류').toSet();
    if (names.isEmpty) return [const Text('교과를 분류하면 학기별로 비교할 수 있어요.')];
    final values = {
      for (final s in names) s: _mean(current.where((r) => _subject(r) == s)),
    };
    final sorted = values.values.toList()..sort();
    final name = subject ?? names.first;
    final history = rows.where((r) => _subject(r) == name && _term(r) <= t);
    final points = [
      for (final term in history.map(_term).toSet().toList().reversed)
        LabGradePoint(
          _period(term),
          _mean(history.where((r) => _term(r) == term)).toDouble(),
          term,
        ),
    ];
    final range = points.map((p) => p.value!).toList()..sort();
    final span = t - points.first.order;
    final incomplete =
        scoped.where((r) => _subject(r) == name && _term(r) <= t).length !=
        history.length;
    final speed = span == 0 || incomplete
        ? null
        : (points.first.value! - points.last.value!) / span;
    return [
      LabSurface(
        outlined: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('학기 평균 ${_fmt(mean)}등급', style: LabText.section),
            Text(
              '내 기록 ${current.length}과목 · 낮을수록 우수',
              style: AppTokens.secondary,
            ),
            if (names.length >= 2)
              Text('교과 간 최대 차이 ${_fmt(sorted.last - sorted.first)}등급'),
            TextButton(
              onPressed: () => setState(() => table = !table),
              child: Text(table ? '그래프 보기' : '표 보기'),
            ),
            for (final e in values.entries)
              TextButton(
                onPressed: () => setState(() => subject = e.key),
                style: TextButton.styleFrom(
                  backgroundColor: name == e.key ? AppTokens.primarySoft : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '${e.key} · ${_fmt(e.value)}등급 ${name == e.key ? '✓' : ''}',
                      style: LabText.card,
                    ),
                    Text(
                      e.value == mean
                          ? '전체 평균과 같음'
                          : '전체보다 ${_fmt((mean - e.value).abs())}등급 ${e.value < mean ? '우수' : '낮음'}',
                    ),
                    if (!table)
                      ExcludeSemantics(
                        child: LayoutBuilder(
                          builder: (context, box) => Stack(
                            children: [
                              LinearProgressIndicator(
                                value: (scale - e.value) / (scale - 1),
                                minHeight: 12,
                                backgroundColor: AppTokens.groupBorder,
                              ),
                              Positioned(
                                left:
                                    (box.maxWidth - 2) *
                                    (scale - mean) /
                                    (scale - 1),
                                child: Container(
                                  color: AppTokens.textPrimary,
                                  width: 2,
                                  height: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            if (!table)
              const Text('검은 선은 내 학기 평균이에요.', style: AppTokens.secondary),
          ],
        ),
      ),
      const SizedBox(height: 16),
      LabSurface(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('$name · ${points.length}학기', style: LabText.section),
            for (final r in current.where((r) => _subject(r) == name))
              Text(
                "${r.values['subject_name']} · ${_weight(r)}${r.values['credits'] == null ? '단위' : '학점'} · ${r.values['rank_grade']}등급",
              ),
            if (incomplete)
              const Text('이 교과에 누락된 기록이 있어 학기별 변화를 비교하지 않아요.')
            else if (speed == null)
              const Text('두 학기부터 변화량을 확인할 수 있어요.')
            else ...[
              const SizedBox(height: 12),
              if (table)
                for (final p in points) Text('${p.label} · ${_fmt(p.value!)}등급')
              else
                LabGradeTrend(points: points, rankScale: scale),
              Text(
                '첫 기록부터 $span학기 동안 학기당 ${_fmt(speed.abs())}등급 ${speed > 0
                    ? '개선'
                    : speed < 0
                    ? '하락'
                    : '변화'}',
              ),
              if (points.length >= 3)
                Text('성적 범위 ${_fmt(range.first)}~${_fmt(range.last)}등급')
              else
                const Text('세 학기부터 성적 범위를 확인할 수 있어요.'),
            ],
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => context.push(
                    Uri(
                      path: '/materials',
                      queryParameters: {'q': name},
                    ).toString(),
                  ),
                  child: Text('$name 자료 검색'),
                ),
                TextButton(
                  onPressed: () => context.push('/wrong-notes'),
                  child: const Text('오답노트'),
                ),
                TextButton(
                  onPressed: () => context.push('/lab/csat-mock'),
                  child: const Text('수능 LAB'),
                ),
                FilledButton(
                  onPressed: () => context.go('/study'),
                  child: const Text('학습으로 이동'),
                ),
              ],
            ),
          ],
        ),
      ),
    ];
  }
}

/// An optional per-term target. Changing term, scheme, page, account or data
/// discards this field. No persistent admissions scenario is involved.
class _TermGoal extends StatefulWidget {
  const _TermGoal({
    super.key,
    required this.term,
    required this.scale,
    required this.actual,
    required this.forecast,
  });
  final int term, scale;
  final num actual, forecast;
  @override
  State<_TermGoal> createState() => _TermGoalState();
}

class _TermGoalState extends State<_TermGoal> {
  String text = '';
  String describe(String label, num value, int target) {
    final delta = (value * 100).round() - target;
    if (delta == 0) return '$label · 목표와 같아요';
    return '$label · ${_fmt(delta.abs() / 100)}등급 ${delta > 0 ? '개선 필요' : '목표 초과 달성'}';
  }

  @override
  Widget build(BuildContext context) {
    final goal = RegExp(r'^[1-9](?:[.][0-9]{1,2})?$').hasMatch(text)
        ? double.tryParse(text)
        : null;
    final target = goal == null || goal > widget.scale
        ? null
        : (goal * 100).round();
    return LabSurface(
      outlined: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('${_period(widget.term)} 목표', style: LabText.card),
          const Text(
            '이 화면에서만 비교해요. 학기를 바꾸면 목표가 지워져요.',
            style: AppTokens.secondary,
          ),
          const SizedBox(height: 12),
          TextField(
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (v) => setState(() => text = v.trim()),
            decoration: InputDecoration(
              labelText: '목표 평균등급',
              hintText: '1~${widget.scale}등급',
              errorMaxLines: 3,
              errorText: text.isNotEmpty && target == null
                  ? '1~${widget.scale} 범위로 소수 둘째 자리까지 입력해 주세요.'
                  : null,
            ),
          ),
          if (target != null)
            Semantics(
              liveRegion: true,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    describe(
                      '실제 ${_fmt(widget.actual)}',
                      widget.actual,
                      target,
                    ),
                  ),
                  Text(
                    describe(
                      '가정 ${_fmt(widget.forecast)}',
                      widget.forecast,
                      target,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
