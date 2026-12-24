part of 'admissions.dart';

// No school identifiers, transcript source images, raw answers or inferred grades.
({List<Json> courses, int incomplete}) admissionCourses(
  List<GradeCourse> records,
  int scale, {
  bool allSubjects = false,
  bool enrollment = false,
  bool distributionRule = false,
  bool historical = false,
  bool relative = false,
  bool achievementOnly = false,
  bool rankFirst = false,
  bool includeBand = false,
}) {
  final courses = <Json>[];
  var incomplete = 0;
  final replaced = records
      .map((r) => r.values['replaces_course_key'])
      .whereType<String>()
      .toSet();
  for (final row in records) {
    if (replaced.contains(row.id)) continue;
    final v = row.values, c = row.context;
    final subject = switch ((v['subject_group'] as String?)?.trim()) {
      '도덕' => '사회',
      final other => other,
    };
    if (!allSubjects &&
            !const {'국어', '영어', '수학', '과학', '사회', '한국사'}.contains(subject) ||
        const {'not_taken', 'not_completed'}.contains(v['completion_status']) ||
        v['scheme'] == 'pass') {
      continue;
    }
    final useBand = distributionRule && scale == 5;
    if (scale == 5 &&
        !useBand &&
        (v['category'] == 'convergence' ||
            '${v["subject_name"]}'
                .replaceAll(' ', '')
                .contains(RegExp('과학탐구실험|융합선택')))) {
      continue;
    }
    final grade = v['rank_grade'];
    final career = rankFirst
        ? grade == null
        : achievementOnly ||
              v['scheme'] == 'achievement' ||
              (useBand && grade == null) ||
              v['category'] == 'career';
    final credits = v['credits'] ?? v['units'];
    final rank = switch (v['scheme']) {
      'rank9' => 9,
      'rank5' => 5,
      'achievement' when career && c['curriculum'] == '2015' => 9,
      'achievement' when career && c['curriculum'] == '2022' => 5,
      _ => null,
    };
    if (rank != null && rank != scale) {
      incomplete++;
      continue;
    }
    if (credits is! num ||
        credits <= 0 ||
        rank == null ||
        c['grade'] == null ||
        c['semester'] == null ||
        const {'retaken', 'substituted'}.contains(v['completion_status']) ||
        (rankFirst
            ? grade == null
                  ? !const {'A', 'B', 'C', 'D', 'E'}.contains(v['achievement'])
                  : grade is! int || grade < 1 || grade > scale
            : scale == 9 &&
                  (career && !(distributionRule && grade != null)
                      ? !const {'A', 'B', 'C'}.contains(v['achievement'])
                      : grade == null))) {
      incomplete++;
      continue;
    }
    courses.add({
      'subject': subject,
      'name': v['subject_name'] ?? subject,
      'scale': rank,
      if (includeBand &&
          const {
            'achievement_ac',
            'achievement_ae',
            'standard',
          }.contains(v['course_profile']))
        'band': v['course_profile'] == 'achievement_ac' ? 3 : 5,
      'year': c['grade'],
      'term': c['semester'],
      if (enrollment &&
          (!historical || !career) &&
          v['enrollment_count'] != null)
        'enrollment': v['enrollment_count'],
      if (historical) 'entry_year': c['entry_year'],
      if (relative && v['raw_score'] != null) 'raw': v['raw_score'],
      if (relative && v['mean'] != null) 'mean': v['mean'],
      'credits': credits,
      if (v['achievement_distribution'] is Map)
        'distribution': v['achievement_distribution'],
      if (v['category'] != null) 'category': v['category'],
      'kind': career ? 'career' : 'rank',
      if (career || (!rankFirst && scale == 5)) 'achievement': v['achievement'],
      if (!career ||
          (!rankFirst && (scale == 5 || (distributionRule && grade != null))))
        'grade': grade,
    });
  }
  return (courses: courses, incomplete: incomplete);
}

final _courses = FutureProvider.autoDispose.family<List<GradeCourse>, String>((
  ref,
  key,
) async {
  final owner = key;
  if ((await ref.watch(internalCapabilitiesProvider.future))['grades'] !=
          true ||
      !ref.mounted) {
    throw const BackendUnavailable('grades');
  }
  final source = ref.watch(internalGradeRepositoryProvider);
  if (source.owner != owner) throw const SignedOutException();
  final records = await source.list();
  if (source.owner != owner) throw const SignedOutException();
  return records;
}, retry: (_, _) => null);

class _ExamSource {
  _ExamSource(this.name, this.year, this.id, this.origin);
  final String id, origin;
  final String name;
  final int? year;
  final grades = <String, int>{};
  final subjects = <String>{};
  final records = <MockResultRecord>[];
  void add(String? subject, int? grade) {
    if (subject != null &&
        const {
          '국어 · 화법과 작문',
          '국어 · 언어와 매체',
          '수학 · 미적분',
          '수학 · 기하',
          '수학 · 확률과 통계',
        }.contains(subject)) {
      subject = subject.split(' · ').first;
    }
    if (!subjects.add(subject ?? '')) {
      for (final key in switch (subject) {
        '국어' => ['g_ko'],
        '수학' => ['g_math'],
        '영어' => ['g_en', 'english'],
        '한국사' => ['history'],
        _ => const <String>[],
      }) {
        grades.remove(key);
      }
      return;
    }
    if (grade == null || grade < 1 || grade > 9) return;
    switch (subject) {
      case '국어':
        grades['g_ko'] = grade;
      case '수학':
        grades['g_math'] = grade;
      case '영어':
        grades['g_en'] = grade;
        grades['english'] = grade;
      case '한국사':
        grades['history'] = grade;
    }
  }
}

final _exams = FutureProvider.autoDispose.family<List<_ExamSource>, String>((
  ref,
  owner,
) async {
  final getResults = ref.watch(mockResultRepositoryProvider);
  final manual = ref.watch(manualScoreControllerProvider);
  final all = <_ExamSource>[];
  var errors = 0;
  try {
    final source = getResults();
    if (source.owner != owner) throw const SignedOutException();
    final records = await source.results(const MockResultQuery());
    if (source.owner != owner) throw const SignedOutException();
    final groups = <String, _ExamSource>{};
    for (final r in records) {
      final exam = groups.putIfAbsent(
        r.examId,
        () => _ExamSource('자동채점 · ${r.title}', r.year, r.examId, '자동채점'),
      );
      exam.records.add(r);
      exam.add(
        r.subject,
        r.actualGrade ??
            (r.gradeKind == 'confirmed' && r.best == r.worst ? r.best : null),
      );
    }
    all.addAll(groups.values);
  } catch (_) {
    errors++;
  }
  try {
    final groups = <String, _ExamSource>{};
    for (final r in await manual.list()) {
      final exam = groups.putIfAbsent(
        r.examId,
        () => _ExamSource('직접 입력 · ${r.title}', r.year, r.examId, '직접 기록'),
      );
      final verified =
          r.grade.source == ManualGradeSource.student ||
          (r.grade.source == ManualGradeSource.officialConfirmed &&
              (r.grade.worst == null || r.grade.worst == r.grade.grade));
      exam.add(r.input.subjectLabel, verified ? r.grade.grade : null);
    }
    all.addAll(groups.values);
  } catch (_) {
    errors++;
  }
  if (errors == 2) throw const BackendUnavailable('scores');
  return all;
}, retry: (_, _) => null);

class _ScoreField extends StatelessWidget {
  const _ScoreField(
    this.field,
    this.value,
    this.onChanged, {
    super.key,
    this.current,
    this.locked = false,
  });
  final Json field;
  final bool locked;
  final num? value, current;
  final void Function(num?, bool) onChanged;
  @override
  Widget build(BuildContext context) {
    final label = field['label'] as String;
    final options = names(field['options']);
    final min = field['min'] as num?, max = field['max'] as num?;
    final whole = (field['step'] ?? 1) == 1;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: stack([
        Text(label, style: AppTokens.cardTitle),
        if (current != null)
          Text(
            '현재 ${options.isEmpty ? current : options[current!.toInt()]}',
            style: AppTokens.secondary,
          ),
        if (locked)
          Text('$value · 수능 LAB 성적')
        else if (options.length > 10)
          DropdownButtonFormField<int>(
            initialValue: value?.toInt() ?? options.length,
            isExpanded: true,
            itemHeight: null,
            items: [
              DropdownMenuItem(
                value: options.length,
                child: Text(current == null ? '미입력' : '현재 유지'),
              ),
              for (final (index, label) in options.indexed)
                DropdownMenuItem(
                  value: index,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: Text(label),
                  ),
                ),
            ],
            onChanged: (choice) =>
                onChanged(choice == options.length ? null : choice, true),
          )
        else if (options.isNotEmpty)
          choices(
            [...options, current == null ? '미입력' : '현재 유지'],
            value?.toInt() ?? options.length,
            (choice) =>
                onChanged(choice == options.length ? null : choice, true),
          )
        else
          TextFormField(
            initialValue: value?.toString(),
            keyboardType: TextInputType.numberWithOptions(decimal: !whole),
            decoration: InputDecoration(
              hintText: min != null && max != null ? '$min ~ $max' : '입력',
              errorMaxLines: 3,
            ),
            autovalidateMode: AutovalidateMode.onUserInteraction,
            validator: (v) =>
                v == null || v.trim().isEmpty || _valid(v, whole, min, max)
                ? null
                : '입력 범위${min != null && max != null ? ' $min~$max' : ''}${whole ? '와 정수 여부' : ''}를 확인하세요.',
            onChanged: (raw) {
              final text = raw.trim();
              onChanged(
                num.tryParse(text),
                text.isEmpty || _valid(text, whole, min, max),
              );
            },
          ),
      ]),
    );
  }

  bool _valid(String text, bool whole, num? min, num? max) {
    final n = num.tryParse(text.trim());
    return RegExp(r'^\d+(?:\.\d+)?$').hasMatch(text.trim()) &&
        n != null &&
        n.isFinite &&
        (min == null || n >= min) &&
        (max == null || n <= max) &&
        (!whole || n % 1 == 0) &&
        _onStep(n, min ?? 0);
  }

  bool _onStep(num value, num min) {
    final steps = (value - min) / ((field['step'] as num?) ?? 1);
    return (steps - steps.round()).abs() < 1e-7;
  }
}

String? _importConfirmation(Json rule) {
  final plan = const {'plan_ab', 'plan_top3'}.contains(rule['formula']);
  if (!plan && rule['mode'] != 'd6school' && rule['mode'] != 'd6focus') {
    return null;
  }
  for (final f in rows(rule['fields'])) {
    if (f['key'] == 'confirmed' &&
        (plan || names(f['options']).elementAtOrNull(1) == '확인했어요')) {
      return f['label'] as String?;
    }
  }
  return null;
}

class _CoursePicker extends StatefulWidget {
  const _CoursePicker(this.records, this.scale, this.rule, this.apply);
  final List<GradeCourse> records;
  final int scale;
  final Json rule;
  final ValueChanged<List<Json>> apply;
  @override
  State<_CoursePicker> createState() => _CoursePickerState();
}

class _CoursePickerState extends State<_CoursePicker> {
  int? year;
  bool confirmed = false;
  final edits = <int, Json?>{};
  void change(int i, Json? row) => setState(() {
    edits[i] = row;
    confirmed = false;
  });
  @override
  void didUpdateWidget(_CoursePicker oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.records != oldWidget.records) {
      year = null;
      edits.clear();
      confirmed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final years = widget.records
        .map((e) => e.context['entry_year'] as int?)
        .toSet()
        .toList();
    final chosen = years.length == 1 ? years.single : year;
    final historical = '${widget.rule['formula']}'.startsWith('d5cmp_');
    final lastEntry = historical ? (widget.rule['year'] as int) - 3 : 0;
    final firstEntry =
        const {
              'd5cmp_sg',
              'd5cmp_sg23',
              'd5cmp_hy23',
              'd5cmp_korea25',
            }.contains(widget.rule['formula']) ||
            (widget.rule['formula'] == 'd5cmp_korea' &&
                widget.rule['year'] == 2024)
        ? lastEntry
        : 2019;
    final wrongYear =
        historical &&
        (chosen != null || years.length == 1) &&
        (chosen == null || chosen < firstEntry || chosen > lastEntry);
    final planAB = widget.rule['formula'] == 'plan_ab';
    final topThree = widget.rule['formula'] == 'plan_top3';
    final rankFirst =
        topThree || widget.rule['formula'] == 'rank_or_achievement_attendance';
    final data = admissionCourses(
      widget.records.where((e) => e.context['entry_year'] == chosen).toList(),
      widget.scale,
      rankFirst: rankFirst,
      includeBand: planAB,
      distributionRule:
          planAB ||
          topThree ||
          widget.rule['formula'] == 'knu' ||
          const {
            'd4region-school',
            'd5region-school',
            'd6school',
            'd6focus',
          }.contains(widget.rule['mode']),
      enrollment: const {
        'choice_matrix',
        'career_four',
        'd5cmp_korea25',
      }.contains(widget.rule['formula']),
      historical: historical,
      relative: widget.rule['formula'] == 'relative_mean' && widget.scale == 5,
      allSubjects: widget.rule['all_subjects'] == true,
      achievementOnly:
          widget.rule['achievement_only'] == true ||
          widget.rule['formula'] == 'gc-ach',
    );
    final split = const {
      'common_split',
      'choice_matrix',
      'category_split5',
    }.contains(widget.rule['formula']);
    final courses = [
      for (final c in data.courses)
        if (split && c['category'] != 'convergence')
          {...c, 'category': c['kind'] == 'career' ? 'career' : null}
        else
          c,
    ];
    final included = [
      for (final (i, row) in courses.indexed)
        if (edits.containsKey(i)) edits[i] else row,
    ].whereType<Json>().toList();
    final rankOnly =
        widget.scale == 5 &&
        const {
          'knu',
          'credit_trunc',
          'equal_groups',
          'rank_absence',
          'credit_minimum',
          'rank_intervals',
          'category_split5',
          'attendance_credit',
          'rank_85',
          'attendance_50',
        }.contains(widget.rule['formula']);
    final weighted = widget.rule['formula'] == 'weighted';
    bool usesAchievement(Json course) =>
        weighted &&
        (widget.rule['achievement_only'] == true ||
            course['category'] == 'career');
    final missingEnrollment =
        widget.rule['formula'] == 'd5cmp_korea25' &&
        included.any(
          (c) =>
              c['kind'] == 'rank' &&
              !(c['year'] == 3 && c['term'] == 2) &&
              (c['enrollment'] is! int || (c['enrollment'] as int) < 1),
        );
    final more =
        missingEnrollment ||
        (split && included.any((c) => c['category'] == null)) ||
        widget.scale == 5 &&
            included.any(
              (c) =>
                  (weighted && !usesAchievement(c) && c['grade'] == null) ||
                  (c['grade'] == null &&
                      !(c['kind'] == 'career' &&
                          (widget.rule['achievement_only'] == true ||
                              const {
                                'd5region-school',
                                'd6school',
                                'd6focus',
                              }.contains(widget.rule['mode']) ||
                              planAB ||
                              topThree ||
                              widget.rule['formula'] == 'knu' ||
                              widget.rule['formula'] == 'gc-ach' ||
                              widget.rule['formula'] == 'weighted'))) ||
                  !rankOnly &&
                      (!weighted || usesAchievement(c)) &&
                      !(rankFirst && c['grade'] != null) &&
                      !const {
                        'A',
                        'B',
                        'C',
                        'D',
                        'E',
                      }.contains(c['achievement']),
            );
    return stack([
      if (years.length > 1) ...[
        const Text('입학 연도'),
        choices(
          [for (final y in years) '$y년'],
          years.indexOf(chosen),
          (i) => setState(() {
            year = years[i];
            edits.clear();
            confirmed = false;
          }),
        ),
      ],
      if (wrongYear)
        Text(
          '이 입결은 ${firstEntry == lastEntry ? "$lastEntry년" : "$firstEntry~$lastEntry년"} 고교 입학생의 9등급제 내신만 비교할 수 있어요.',
        )
      else if (data.incomplete != 0)
        Text('등급·이수단위 확인이 필요한 ${data.incomplete}과목을 내신 LAB에서 확인하세요.')
      else if (courses.isEmpty && (years.length < 2 || year != null))
        const Text('반영할 성적을 내신 LAB에서 입력해 주세요.')
      else if (courses.isNotEmpty) ...[
        if (missingEnrollment)
          const Text('소인수 과목 보정을 위해 내신 LAB에서 석차등급 과목의 수강자 수를 입력해 주세요.'),
        if (split)
          const Text(
            '학생부를 보고 공통과목과 일반선택을 구분해 주세요. 이 구분은 이번 계산에만 반영되며 홈에서 자동으로 갱신되지 않아요.',
          ),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: Text('반영 후보 ${courses.length}과목 확인'),
          initiallyExpanded: more,
          children: [
            for (final (i, row) in courses.indexed)
              Builder(
                builder: (_) {
                  final c = edits.containsKey(i) ? edits[i] : row;
                  return stack([
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      controlAffinity: ListTileControlAffinity.leading,
                      value: c != null,
                      onChanged: historical
                          ? null
                          : (v) => change(i, v == true ? row : null),
                      title: Text(
                        join([
                          '고${row['year']} ${row['term']}학기',
                          row['name'],
                          '${row['credits']}학점',
                          if (widget.scale == 9)
                            row['grade'] == null
                                ? '${rankFirst ? '성취도' : '진로'} ${row['achievement']}'
                                : '${row['grade']}등급',
                        ]),
                      ),
                    ),
                    if (split &&
                        c != null &&
                        c['kind'] == 'rank' &&
                        c['category'] != 'convergence')
                      choices(
                        ['공통과목', '일반선택'],
                        [
                          'common',
                          'general',
                        ].indexOf(c['category'] as String? ?? ''),
                        (j) => change(i, {
                          ...c,
                          'category': ['common', 'general'][j],
                        }),
                      ),
                    if (c != null && widget.scale == 5) ...[
                      if (!usesAchievement(c) &&
                          !(widget.rule['formula'] == 'knu' &&
                              row['grade'] == null) &&
                          !(const {
                                'd4region-school',
                                'd5region-school',
                                'd6school',
                                'd6focus',
                              }.contains(widget.rule['mode']) &&
                              row['grade'] == null))
                        choices(
                          [for (int j = 1; j <= 5; j++) '$j등급'],
                          (c['grade'] as int? ?? 0) - 1,
                          (j) => change(i, {...c, 'grade': j + 1}),
                        ),
                      if (!rankOnly &&
                          (!weighted || usesAchievement(c)) &&
                          !(rankFirst && c['grade'] != null)) ...[
                        const Text('성취도'),
                        choices(
                          'ABCDE'.split(''),
                          'ABCDE'.indexOf(c['achievement'] as String? ?? '?'),
                          (j) => change(i, {...c, 'achievement': 'ABCDE'[j]}),
                        ),
                      ],
                    ],
                  ]);
                },
              ),
          ],
        ),
        Text(
          topThree
              ? '보통교과는 석차등급을 먼저 사용해요. 사회·과학 융합선택은 상위 3과목을 반영해요.'
              : planAB
              ? '융합선택·체육·예술·과학탐구실험도 포함하고 성취도 평가 단계를 확인하세요.'
              : rankFirst
              ? '전 교과의 석차등급을 먼저 반영하고, 등급이 없을 때만 성취도를 써요.'
              : rankOnly
              ? '석차등급이 있는 과목만 반영해요. 반영 학기와 등급을 확인하세요.'
              : widget.scale == 5
              ? '도덕은 사회에 포함해요. 반영 과목과 필요한 등급·성취도를 확인하세요.'
              : '도덕은 사회, 성취도만 있는 과목은 진로선택으로 반영해요.',
          style: AppTokens.secondary,
        ),
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: Text(_importConfirmation(widget.rule) ?? '학기와 반영 과목을 확인했어요'),
          value: confirmed,
          onChanged: (v) => setState(() => confirmed = v == true),
        ),
        OutlinedButton(
          onPressed: !confirmed || more || included.isEmpty
              ? null
              : () {
                  widget.apply(included);
                  setState(() => confirmed = false);
                },
          child: Text('내신 ${included.length}과목 불러오기'),
        ),
      ],
    ]);
  }
}
