import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../core/theme/app_theme.dart';
import 'analysis_evidence.dart';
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
  String goalSubject = '';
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
                  label: Text(mode ? '성적 시뮬레이터' : '교과별 강점과 약점', softWrap: true),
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
              if (t != v) assumed.clear();
              selected = v;
              subject = null;
              goalSubject = '';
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
    final groups = current
        .map(_subject)
        .where((s) => s.isNotEmpty && s != '미분류')
        .toSet();
    bool included(GradeCourse r) =>
        _term(r) == period &&
        (goalSubject.isEmpty || _subject(r) == goalSubject);
    final repo = widget.repository;

    return [
      if (groups.isNotEmpty)
        DropdownButtonFormField<String>(
          key: ValueKey((period, widget.scheme)),
          initialValue: goalSubject,
          isExpanded: true,
          decoration: const InputDecoration(labelText: '목표 적용 범위'),
          items: [
            const DropdownMenuItem(value: '', child: Text('학기 전체')),
            for (final g in groups) DropdownMenuItem(value: g, child: Text(g)),
          ],
          onChanged: (v) => setState(() => goalSubject = v ?? ''),
        ),
      if (groups.isNotEmpty) const SizedBox(height: 12),
      _TermGoal(
        key: ValueKey((period, scale, goalSubject, repo.owner, repo)),
        subject: goalSubject,
        store:
            const bool.fromEnvironment('APP96_QA') &&
                const bool.fromEnvironment('APP96_GOALS') &&
                repo is GradeTargetStore
            ? repo as GradeTargetStore
            : null,
        term: period,
        scale: scale,
        actual: _mean(current.where(included)),
        forecast: _mean(simulated.where(included)),
      ),
      if (rows.length != current.length || goalSubject.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text('누적 평균 · 실제 ${_fmt(actual)} → 예상 ${_fmt(forecast)}등급'),
        ),
      const SizedBox(height: 16),
      Text('과목별 내신 반영 효과', style: LabText.card),
      const Text(
        '한 등급 올렸을 때 누적 평균이 얼마나 좋아지는지 보여줘요.',
        style: AppTokens.secondary,
      ),
      OutlinedButton(
        onPressed: () => setState(() {
          for (final r in current.where(included)) {
            final rank = (r.values['rank_grade'] as num).toInt();
            assumed[r.id] = rank > 1 ? rank - 1 : 1;
          }
        }),
        child: const Text('선택 범위 모두 실제보다 한 등급 올리기'),
      ),
      for (final r in current.where(included)) _gradeRow(r, scale, total, rows),
      OutlinedButton(
        onPressed: assumed.isEmpty ? null : () => setState(assumed.clear),
        child: const Text('시뮬레이션 초기화'),
      ),
    ];
  }

  Widget _gradeRow(
    GradeCourse r,
    int scale,
    num total,
    List<GradeCourse> rows,
  ) {
    final name = r.values['subject_name'];
    final rank = (r.values['rank_grade'] as num).toInt();
    final changed = assumed.containsKey(r.id);
    final impact = rank == 1
        ? null
        : observe(
            'G7',
            _weight(r) / total,
            '누적 · $scale등급제 · $name',
            rows.map((v) => (v.id, v.revision.toString())),
          ).value!;
    final description = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$name', style: LabText.card),
        Text(
          '${_weight(r)}${r.values['credits'] == null ? '단위' : '학점'} · 실제 $rank등급',
          style: AppTokens.secondary,
        ),
        Text(
          impact == null ? '이미 1등급이에요.' : '누적 평균 ${_fmt(impact)}등급 개선',
          style: impact == null
              ? AppTokens.caption
              : AppTokens.caption.copyWith(
                  color: AppTokens.analysisImprovement,
                  fontWeight: FontWeight.w700,
                ),
        ),
      ],
    );
    final adjust = Semantics(
      label: '$name 예상 등급',
      child: DropdownButton<int>(
        key: ValueKey('grade-${r.id}'),
        isExpanded: true,
        itemHeight: null,
        value: assumed[r.id] ?? rank,
        style: LabText.card.copyWith(
          fontFamily: Theme.of(context).textTheme.bodyMedium?.fontFamily,
          color: changed ? AppTokens.primary : AppTokens.textPrimary,
        ),
        items: [
          for (int i = 1; i <= scale; i++)
            DropdownMenuItem(
              value: i,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text('예상 $i등급'),
              ),
            ),
        ],
        onChanged: (v) {
          if (v == null) return;
          setState(() {
            if (v == rank) {
              assumed.remove(r.id);
            } else {
              assumed[r.id] = v;
            }
          });
        },
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppTokens.groupBorder)),
      ),
      child: LayoutBuilder(
        builder: (context, size) =>
            MediaQuery.textScalerOf(context).scale(15) > 18 ||
                size.maxWidth < 286
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [description, adjust],
              )
            : Row(
                children: [
                  Expanded(child: description),
                  const SizedBox(width: 12),
                  SizedBox(width: 120, child: adjust),
                ],
              ),
      ),
    );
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
    final plot = [
      for (final (i, p) in points.indexed) ...[
        if (i > 0 && p.order > points[i - 1].order + 1)
          LabGradePoint(
            p.order == points[i - 1].order + 2 ? _period(p.order - 1) : '기록 없음',
            null,
            p.order - 1,
          ),
        p,
      ],
    ];
    final range = points.map((p) => p.value!).toList()..sort();
    final span = t - points.first.order;
    final incomplete =
        scoped.where((r) => _subject(r) == name && _term(r) <= t).length !=
        history.length;
    final speed = span == 0 || incomplete
        ? null
        : (points.first.value! - points.last.value!) / span;
    final inputs = current.map((r) => (r.id, r.revision.toString()));
    final previous = history.map((r) => (r.id, r.revision.toString()));
    final label = '${_period(t)} · $scale등급제';
    final spanLabel = '${points.first.label} ~ $label · $name';
    final evidence = [
      observe(
        'G1',
        _mean(rows),
        '누적 · $scale등급제',
        rows.map((r) => (r.id, r.revision.toString())),
      ),
      observe('G3', values[name]! - mean, '$label · $name', inputs),
      observe(
        'G4',
        names.length < 2 ? null : sorted.last - sorted.first,
        label,
        inputs,
        samples: names.length,
      ),
      observe(
        'G5',
        speed,
        spanLabel,
        previous,
        samples: points.length,
        comparison: true,
      ),
      observe(
        'G6',
        points.length >= 3 && !incomplete ? range.last - range.first : null,
        spanLabel,
        previous,
        samples: points.length,
      ),
    ];
    return [
      LabSurface(
        outlined: true,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('학기 평균 ${_fmt(mean)}등급', style: LabText.section),
            Text(
              '내 기록 ${current.length}과목 · 등급 숫자가 작을수록 우수',
              style: AppTokens.secondary,
            ),
            ExpansionTile(
              title: const Text('분석 기준과 대상'),
              children: [
                if (names.length >= 2)
                  const Text(
                    '교과별 성적 차이는 이번 학기 가장 높은 교과 평균과 가장 낮은 교과 평균의 차이예요.',
                  ),
                for (final e in evidence)
                  ListTile(
                    title: Text(e.basis),
                    subtitle: Text(
                      '${e.period} · 분석 대상 ${e.samples}개 · ${e.value == null ? "기록 부족" : _fmt(e.value!) + e.unit}',
                    ),
                  ),
              ],
            ),
            if (names.length >= 2)
              Text('교과별 성적 차이 ${_fmt(sorted.last - sorted.first)}등급'),
            OutlinedButton.icon(
              onPressed: () => setState(() => table = !table),
              icon: Icon(table ? Icons.bar_chart : Icons.table_rows_outlined),
              label: Text(table ? '그래프 보기' : '표 보기'),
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
                          : '전체보다 ${_fmt((mean - e.value).abs())}등급 ${e.value < mean ? '우수' : '부족'}',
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
              const Text('세로선은 내 학기 평균이에요.', style: AppTokens.secondary),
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
                LabGradeTrend(points: plot, rankScale: scale),
              Text(
                '학기당 평균 변화 · $span학기 간격 · ${_fmt(speed.abs())}등급 ${speed > 0
                    ? '개선'
                    : speed < 0
                    ? '악화'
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

/// Only an explicit save sends the typed target. No course, actual grade or
/// hypothetical value enters the target RPC.
class _TermGoal extends StatefulWidget {
  const _TermGoal({
    super.key,
    required this.term,
    required this.scale,
    required this.actual,
    required this.forecast,
    required this.subject,
    required this.store,
  });
  final int term, scale;
  final num actual, forecast;
  final String subject;
  final GradeTargetStore? store;
  @override
  State<_TermGoal> createState() => _TermGoalState();
}

class _TermGoalState extends State<_TermGoal> {
  final input = TextEditingController();
  final focus = FocusNode();
  String get text => input.text.trim().replaceAll(',', '.');
  int? revision, saved;
  bool busy = false, failed = false;

  @override
  void initState() {
    super.initState();
    focus.addListener(() {
      if (!focus.hasFocus && input.text.contains(',')) input.text = text;
    });
    if (widget.store != null) sync();
  }

  @override
  void dispose() {
    focus.dispose();
    input.dispose();
    super.dispose();
  }

  Future<void> sync({int? target, bool remove = false}) async {
    final write = target != null || remove;
    if (busy || (write && (revision == null || failed))) return;
    setState(() => busy = true);
    final year = widget.term ~/ 2, semester = widget.term % 2 + 1;
    try {
      final data = await widget.store!.gradeTarget({
        'p_year': year,
        'p_semester': semester,
        'p_scale': widget.scale,
        'p_subject': widget.subject,
        if (write) ...{
          'p_expected': revision,
          'p_target': target,
          'p_delete': remove,
        },
      });
      if (!mounted) return;
      if (data is! Map || data['revision'] is! int) {
        throw const FormatException();
      }
      final next = data['revision'] as int;
      final value = data['target_hundredths'];
      if (next < 0 ||
          (write && (next != revision! + 1 || target != value)) ||
          (next == 0 && data.length != 1) ||
          (next > 0 &&
              (data['academic_year'] != year ||
                  data['semester'] != semester ||
                  data['scale'] != widget.scale ||
                  data['subject_group'] != widget.subject ||
                  data['deleted'] != (value == null) ||
                  DateTime.tryParse('${data['recorded_at']}') == null)) ||
          (value != null &&
              (value is! int || value < 100 || value > 100 * widget.scale))) {
        throw const FormatException();
      }
      setState(() {
        revision = next;
        saved = value as int?;
        input.text = saved == null ? '' : _fmt(saved! / 100);
        failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String describe(String label, num value, int target) {
    final delta = (value * 100).round() - target;
    if (delta == 0) return '$label · 목표와 같아요';
    return '$label · ${_fmt(delta.abs() / 100)}등급 ${delta > 0 ? '개선 필요' : '목표 초과 달성'}';
  }

  @override
  Widget build(BuildContext context) {
    final stored = saved == null
        ? null
        : observe(
            'G8',
            ((widget.actual * 100).round() - saved!) / 100,
            _period(widget.term),
            [
              ('grade_metrics/${widget.scale}/${widget.subject}', null),
              (
                'grade_goal/${widget.scale}/${widget.subject}',
                revision?.toString(),
              ),
            ],
          );
    final goal = RegExp(r'^[1-9](?:[.][0-9]{1,2})?$').hasMatch(text)
        ? double.tryParse(text)
        : null;
    final target = goal == null || goal > widget.scale
        ? null
        : (goal * 100).round();
    final difference =
        ((widget.actual * 100).round() - (widget.forecast * 100).round());
    final effect = difference == 0
        ? '변화 없음'
        : '${_fmt(difference.abs() / 100)}등급 ${difference > 0 ? '개선' : '악화'}';
    final motion = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 200);
    Widget score(String label, num? n, Color color) {
      return Semantics(
        liveRegion: label == '예상',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              n == null ? '$label 평균 미설정' : '$label 평균 ${_fmt(n)}등급',
              style: LabText.card.copyWith(color: color),
            ),
            const SizedBox(height: 6),
            if (n != null)
              ExcludeSemantics(
                child: TweenAnimationBuilder<double>(
                  duration: motion,
                  tween: Tween(
                    end: ((widget.scale - n) / (widget.scale - 1)).toDouble(),
                  ),
                  builder: (_, v, _) => LinearProgressIndicator(
                    value: v,
                    color: color,
                    backgroundColor: AppTokens.groupBorder,
                    minHeight: 6,
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return LabSurface(
      outlined: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${_period(widget.term)} · ${widget.subject.isEmpty ? "전체" : widget.subject}',
            style: AppTokens.secondary,
          ),
          const SizedBox(height: 8),
          Text('시뮬레이션 · $effect', style: LabText.section),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (context, box) {
              final scores = [
                score('실제', widget.actual, AppTokens.analysisActual),
                score('예상', widget.forecast, AppTokens.analysisForecast),
                score(
                  '목표',
                  target == null ? null : target / 100,
                  AppTokens.analysisGoal,
                ),
              ];
              return box.maxWidth >= 416 &&
                      MediaQuery.textScalerOf(context).scale(14) <= 17
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final item in scores)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.only(right: 8),
                              child: item,
                            ),
                          ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        for (final item in scores)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: item,
                          ),
                      ],
                    );
            },
          ),
          const SizedBox(height: 8),
          Text(
            widget.store == null
                ? '예상 등급과 목표는 여기서만 비교해요.'
                : '예상 등급은 시뮬레이션에만 쓰여요. 목표만 계정에 저장해요.',
            style: AppTokens.caption,
          ),
          const SizedBox(height: 12),
          TextField(
            controller: input,
            focusNode: focus,
            enabled: !busy,
            textInputAction: TextInputAction.done,
            scrollPadding: const EdgeInsets.only(bottom: 96),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: '목표 평균등급',
              hintText: '1~${widget.scale}등급',
              errorMaxLines: 3,
              errorText: text.isNotEmpty && target == null
                  ? '1~${widget.scale} 범위로 소수 둘째 자리까지 입력해 주세요.'
                  : null,
            ),
          ),
          if (widget.store != null) ...[
            const SizedBox(height: 8),
            if (busy)
              const LinearProgressIndicator()
            else if (failed)
              const Text('목표를 확인하지 못했어요. 다시 불러온 뒤 저장해 주세요.')
            else if (revision != null)
              Text(
                stored == null ? '저장된 목표 없음' : '저장된 목표 ${_fmt(saved! / 100)}등급',
              ),

            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: [
                FilledButton(
                  onPressed:
                      busy ||
                          failed ||
                          revision == null ||
                          target == null ||
                          target == saved
                      ? null
                      : () => sync(target: target),
                  child: Text(saved == null ? '목표 저장' : '목표 수정'),
                ),
                if (saved != null)
                  TextButton(
                    onPressed: busy || failed ? null : () => sync(remove: true),
                    child: const Text('목표 삭제'),
                  ),
                if (failed)
                  TextButton(
                    onPressed: busy ? null : () => sync(),
                    child: const Text('다시 불러오기'),
                  ),
              ],
            ),
          ],
          AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 180),
            child: target == null
                ? const SizedBox.shrink()
                : Semantics(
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
                            '예상 ${_fmt(widget.forecast)}',
                            widget.forecast,
                            target,
                          ),
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
