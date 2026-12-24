part of 'admissions.dart';

const admissionsScoreEnabled =
    bool.fromEnvironment('APP96_QA') &&
    bool.fromEnvironment('APP96_ADMISSIONS');

class AdmissionScoreButton extends ConsumerWidget {
  const AdmissionScoreButton({this.scope, super.key});
  final Json? scope;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!admissionsScoreEnabled) return const SizedBox.shrink();
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const SizedBox.shrink();
    return TextButton.icon(
      icon: const Icon(Icons.calculate_outlined),
      label: Text(scope == null ? '대학별 반영점수' : '나의 환산점수'),
      onPressed: () => Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) =>
              NestedPage(title: '대학별 반영점수', child: _Rules(owner, scope)),
        ),
      ),
    );
  }
}

Json _ruleScope(Json? row) => {
  for (final key in [
    'university_id',
    'year',
    'campus_id',
    'unit_id',
    'track_ids',
    'manual_unit',
  ])
    if (row?[key] != null) key: row![key],
};
final _rules = FutureProvider.autoDispose.family<List<Json>, (String, String)>((
  ref,
  key,
) async {
  final (owner, scope) = key;
  if (!admissionsScoreEnabled || ref.watch(ownerProvider) != owner) {
    throw const SignedOutException();
  }
  final response = await ref.watch(admissionsRpcProvider)('score', {
    'p_request': jsonDecode(scope),
  });
  return rows((response as Json)['rules']);
}, retry: (_, _) => null);

String _stage(Json rule) => switch (rule['stage']) {
  'faq' => '입학처 자주 묻는 질문',
  'draft' => '모집요강(안) · 확정 전',
  'statistics' => '공식 입시 통계',
  'plan' => '시행계획 · 변경될 수 있어요',
  'guide' => '확정 모집요강',
  _ => '대입정보포털 공개 전형 기준 · 확정 모집요강 확인',
};

Widget _heading(Json rule) => stack([
  Text(
    join(['${rule['year']}학년도', rule['phase'], _stage(rule)]),
    style: AppTokens.secondary.copyWith(color: AppTokens.primaryInk),
  ),
  const SizedBox(height: 6),
  Text(
    join([rule['university'], rule['campus']]),
    style: AppTokens.sectionTitle,
  ),
  Text(join([rule['track'], rule['scope']]), style: AppTokens.cardTitle),
  if (rule['inactive'] == true) const Text('자료 확인용 · 목표 등록 대기'),
]);

class _Rules extends ConsumerStatefulWidget {
  const _Rules(this.owner, this.scope);
  final String owner;
  final Json? scope;
  @override
  ConsumerState<_Rules> createState() => _RulesState();
}

// Normalize once per fetched list. Include unit names for the university-only
// comparison view when a rule has no link to the present-day department ID.
String admissionSearchKey(Json rule) => [
  rule['year'],
  rule['university'],
  rule['scope'],
  rule['track'],
  rule['phase'],
  rule['campus'],
  for (final f in rows(rule['fields']))
    if (f['key'] == 'department') ...names(f['options']),
].join(' ').toLowerCase();

class _RulesState extends ConsumerState<_Rules> {
  int limit = 12;
  bool all = false, comparison = false;
  String query = '';
  int? year;
  List<Json>? source;
  List<(Json, String)> index = [];
  void changeMode({bool browse = false, bool history = false}) => setState(() {
    all = browse;
    comparison = history;
    limit = 12;
    query = '';
    year = null;
  });

  void open(Json rule, Json? goal) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => NestedPage(
          title: rule['mode'] == 'information'
              ? '전형과 자격 확인'
              : rule['mode'] == 'indicator'
              ? '공식 입결 비교'
              : rule['mode'].toString().endsWith('minimum')
              ? '수능 최저 확인'
              : '나의 환산점수',
          child: rule['fields'] is List
              ? _Calculator(widget.owner, rule, goal)
              : _RuleDetail(widget.owner, rule),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(ownerProvider) != widget.owner) {
      return const EmptyState('계정이 바뀌었어요. 다시 열어 주세요.');
    }
    final scope = widget.scope;
    final provider = _rules((
      widget.owner,
      jsonEncode(
        comparison
            ? {'university_id': scope!['university_id']}
            : all || scope == null
            ? {'summary': true}
            : _ruleScope(scope),
      ),
    ));
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: stack([
          if (scope != null) ...[
            Text(
              join([
                scope['name'],
                scope['unit'] ?? scope['manual_unit'],
                scope['campus'],
                if (scope['year'] != null) '${scope['year']}학년도',
                ...(scope['tracks'] as List? ?? []).whereType<String>(),
              ]),
              style: AppTokens.cardTitle,
            ),
            choices(
              [
                '선택한 대학·학년도',
                if (scope['university_id'] != null) '이 대학 입결 비교',
                '전체 대학',
              ],
              comparison
                  ? 1
                  : all
                  ? scope['university_id'] != null
                        ? 2
                        : 1
                  : 0,
              (i) => changeMode(
                history: i == 1 && scope['university_id'] != null,
                browse: i > 0 && (i > 1 || scope['university_id'] == null),
              ),
            ),
          ],
          if (!comparison) _OfficialBrowser(widget.owner),
          Text(
            comparison
                ? '과거 학년도와 전형을 고른 뒤 당시 모집단위를 직접 선택하세요. 비교 결과는 현재 목표에 저장되지 않아요.'
                : '모집단위와 캠퍼스가 해당하는 전형을 직접 선택하세요. 목표 정보는 바뀌지 않아요.',
          ),
          const SizedBox(height: 12),
          TextField(
            key: ValueKey((all, comparison)),
            decoration: InputDecoration(
              hintText: comparison ? '학년도·전형·모집단위' : '대학·전형·학년도',
              prefixIcon: const Icon(Icons.search),
            ),
            onChanged: (v) => setState(() {
              query = v.trim().toLowerCase();
              limit = 12;
            }),
          ),
          const SizedBox(height: 12),
          ref
              .watch(provider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => retry(() => ref.invalidate(provider)),
                data: (rules) {
                  if (!identical(source, rules)) {
                    source = rules;
                    index = [for (final r in rules) (r, admissionSearchKey(r))];
                  }
                  final eligible = index.where((pair) {
                    final r = pair.$1;
                    if (scope == null || all) return true;
                    if (r['university_id'] != scope['university_id']) {
                      return false;
                    }
                    if (comparison) {
                      return r['has_benchmarks'] == true ||
                          r['mode'] == 'indicator';
                    }
                    return scope['year'] == null || scope['year'] == r['year'];
                  }).toList();
                  final years =
                      eligible
                          .map((pair) => pair.$1['year'] as int)
                          .toSet()
                          .toList()
                        ..sort((a, b) => b.compareTo(a));
                  final words = query.split(RegExp(r'\s+'));
                  final matches = eligible
                      .where(
                        (pair) =>
                            (!comparison ||
                                year == null ||
                                pair.$1['year'] == year) &&
                            words.every(pair.$2.contains),
                      )
                      .take(limit + 1)
                      .toList();
                  return stack([
                    if (comparison && years.isNotEmpty)
                      choices(
                        ['전체 연도', for (final y in years) '$y학년도'],
                        year == null ? 0 : years.indexOf(year!) + 1,
                        (i) => setState(() {
                          year = i == 0 ? null : years[i - 1];
                          limit = 12;
                        }),
                      ),
                    if (matches.isEmpty)
                      if (comparison && eligible.isEmpty)
                        _OfficialBrowser(
                          widget.owner,
                          historyId: scope!['university_id'] as String,
                        )
                      else
                        EmptyState(
                          scope != null &&
                                  !all &&
                                  !comparison &&
                                  eligible.isEmpty
                              ? '선택한 학년도와 모집단위에 맞는 환산 기준이 없어요. 이 대학 입결 비교에서 과거 자료를 확인하세요.'
                              : '일치하는 전형이 없어요. 검색어나 학년도를 확인하세요.',
                        ),
                    for (final (rule, _) in matches.take(limit))
                      card([
                        _heading(rule),
                        OutlinedButton(
                          onPressed: () =>
                              open(rule, all || comparison ? null : scope),
                          child: Text(
                            comparison || rule['mode'] == 'indicator'
                                ? '공식 입결 비교'
                                : rule['mode'] == 'information'
                                ? '전형과 자격 확인'
                                : rule['mode'].toString().endsWith('minimum')
                                ? '수능 최저 확인'
                                : rule['school'] == true
                                ? '학생부교과 환산'
                                : '수능 환산',
                          ),
                        ),
                      ]),
                    if (matches.length > limit)
                      TextButton(
                        onPressed: () => setState(() => limit += 12),
                        child: const Text('전형 더 보기'),
                      ),
                  ]);
                },
              ),
        ]),
      ),
    );
  }
}

class _RuleDetail extends ConsumerWidget {
  const _RuleDetail(this.owner, this.summary);
  final String owner;
  final Json summary;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (ref.watch(ownerProvider) != owner) {
      return const EmptyState('계정이 바뀌었어요. 다시 열어 주세요.');
    }
    final provider = _rules((
      owner,
      jsonEncode({
        'university_id': summary['university_id'],
        'year': summary['year'],
      }),
    ));
    return ref
        .watch(provider)
        .when(
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => retry(() => ref.invalidate(provider)),
          data: (rules) {
            final detail = rules
                .where(
                  (r) =>
                      r['fields'] is List &&
                      [
                        'id',
                        'university_id',
                        'year',
                        'revision',
                        'campus',
                        'track',
                        'scope',
                      ].every((k) => r[k] == summary[k]),
                )
                .firstOrNull;
            if (detail == null) {
              return const EmptyState('공식 산출 기준이 달라졌어요. 목록에서 다시 선택해 주세요.');
            }
            return _Calculator(owner, detail, null);
          },
        );
  }
}

class _Calculator extends ConsumerStatefulWidget {
  const _Calculator(this.owner, this.rule, this.scope);
  final Json? scope;
  final String owner;
  final Json rule;
  @override
  ConsumerState<_Calculator> createState() => _CalculatorState();
}

class _CalculatorState extends ConsumerState<_Calculator> {
  Json get rule => widget.rule;
  String get owner => widget.owner;
  bool get historical => '${rule['formula']}'.startsWith('d5cmp_');
  bool get school => rule['school'] == true;
  int get scale => rule['scale'] as int? ?? (rule['year'] == 2028 ? 5 : 9);

  final values = <String, dynamic>{'exam_kind': 'manual'};
  final scenario = <String, dynamic>{}, target = <String, dynamic>{};
  int mode = 0, version = 0, generation = 0;
  final invalid = <String>{}, events = <String>{};
  Json get selected => [values, scenario, target][mode];
  _ExamSource? selectedExam;
  Json? shared, sittingAtImport;
  bool loadingExam = false;
  String? examHint;

  Future<void> importExam(_ExamSource source) async {
    exam(source, 'mock');
    if (rule['phase'] != '정시' ||
        rule['mode'] == 'indicator' ||
        rule['mode'] == 'information') {
      return;
    }
    final serial = generation;
    setState(() => loadingExam = true);
    try {
      final data = await ref.read(admissionsRpcProvider)('progress', {
        'p_request': {
          'action': 'reuse',
          'rule_id': rule['id'],
          'revision': rule['revision'],
          'exam_id': source.id,
          'origin': source.origin,
        },
      }) as Json;
      if (!mounted ||
          serial != generation ||
          ref.read(ownerProvider) != owner) {
        return;
      }
      final marks = data['marks'] as Json?;
      if (marks != null && data['sitting'] is Map) {
        setState(() {
          sittingAtImport = data['sitting'] as Json;
          shared = marks;
          values.addAll(marks);
          version++;
          if (marks.isNotEmpty) {
            examHint = '이 시험에서 확인한 공통 성적 ${marks.length}개를 불러왔어요. 바뀐 값만 수정하세요.';
          }
        });
      }
    } catch (_) {
      if (mounted && serial == generation) {
        setState(() => examHint = '공통 성적을 불러오지 못했어요. 시험을 다시 선택하거나 직접 입력하세요.');
      }
    } finally {
      if (mounted && serial == generation) setState(() => loadingExam = false);
    }
  }

  bool busy = false, failed = false, ended = false, stale = false;

  void edit(VoidCallback change) {
    generation++;
    setState(() {
      change();
      loadingExam = busy = failed = false;
    });
  }

  void clearSim() {
    mode = 0;
    version++;
    invalid.clear();
    scenario.clear();
    target.clear();
  }

  void exam(_ExamSource? source, String kind) {
    edit(() {
      clearSim();
      selectedExam = source;
      shared = null;
      sittingAtImport = null;
      examHint = null;
      values.removeWhere(
        (k, _) => RegExp(
          r'^(g_.*|ko|math|ko_pct|math_pct|inq[12]|type[12]|english|history|attended|kind[12]|sitting|max_ko|max_math|stream|required|exam_year|converted[12]|table_ok|math_kind|inq[12]_kind|subjects_ok|sat|science|calculus|(?:ko|math|inq[12])_max|mean|same_basis)$',
        ).hasMatch(k),
      );
      values['exam_kind'] = kind;
      if (kind == 'csat') values['exam_year'] = (rule['year'] as int) - 1;
      if (source != null) {
        if (source.year != null) values['exam_year'] = source.year;
        for (final field in rows(rule['fields'])) {
          final key = field['key'] as String;
          if (key == 'attended' &&
              field['label'] == '한국사에 응시했나요?' &&
              source.grades.containsKey('history')) {
            values[key] = 1;
          }
          if (source.grades.containsKey(key)) values[key] = source.grades[key];
        }
      }
    });
  }

  void logOnce(String event) {
    if (events.add(event)) UsageActions.record(context, event);
  }

  Future<void> submit() async {
    if (busy ||
        ended ||
        invalid.isNotEmpty ||
        ref.read(ownerProvider) != owner) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    final serial = ++generation;
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      final response = await ref.read(admissionsRpcProvider)('score', {
        'p_request': {
          'rule_id': rule['id'],
          'year': rule['year'],
          ..._ruleScope(widget.scope),
          'university_id': rule['university_id'],
          'values': {...values},
          if (scenario.isNotEmpty) 'scenario': {...scenario},
          if (target.isNotEmpty) 'target': {...target},
        },
      }) as Json;
      if (!mounted ||
          serial != generation ||
          ended ||
          ref.read(ownerProvider) != owner) {
        return;
      }
      final used = response['rule'] as Json?;
      if (used == null || response['actual'] is! Json) {
        throw const FormatException();
      }
      if (rule['revision'] == null ||
          [
            'id',
            'revision',
            'university_id',
            'year',
          ].any((key) => used[key] != rule[key])) {
        ref.invalidate(_rules);
        setState(() {
          busy = false;
          stale = true;
        });
        return;
      }
      setState(() {
        busy = false;
      });
      if (rows(response['benchmarks']).isNotEmpty) {
        logOnce(AnalyticsEvents.admissionCompare);
      }
      if (response['actual']['score'] != null) {
        logOnce(AnalyticsEvents.admissionScore);
      }
      if (response['scenario'] != null || response['target'] != null) {
        logOnce(AnalyticsEvents.admissionSimulate);
      }
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (context) => NestedPage(
            title: rule['mode'] == 'information'
                ? '전형과 자격 확인'
                : rule['mode'] == 'indicator'
                ? '공식 입결 비교'
                : rule['mode'].toString().endsWith('minimum')
                ? '수능 최저 확인'
                : '나의 환산점수',
            child: Consumer(
              builder: (context, ref, _) {
                if (ended || ref.watch(ownerProvider) != owner) {
                  return const EmptyState('계정이 바뀌었어요. 다시 열어 주세요.');
                }
                return SafeArea(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(16),
                    child: stack([
                      _heading(rule),
                      if (widget.scope?['unit'] != null)
                        Text(
                          '선택한 모집단위 · ${widget.scope?['unit']}',
                          style: AppTokens.secondary,
                        ),
                      Text(
                        join([
                          if (selectedExam != null)
                            '모의 성적 · ${selectedExam!.name}'
                          else if (values['exam_kind'] == 'csat')
                            '수능 성적표'
                          else
                            '현재 입력 기준',
                          if (values['courses'] != null)
                            '내신 ${rows(values['courses']).length}과목',
                        ]),
                        style: AppTokens.secondary,
                      ),
                      const SizedBox(height: 12),
                      AdmissionScoreResult(response, onView: logOnce),
                      if (widget.scope != null &&
                          !const {
                            'common_split',
                            'choice_matrix',
                            'category_split5',
                          }.contains(rule['formula']))
                        _FollowGoal(
                          widget.scope!,
                          rule,
                          values,
                          owner,
                          selectedExam,
                          response['sitting'] as Json?,
                          mapEquals(
                                sittingAtImport,
                                response['sitting'] as Json?,
                              )
                              ? shared
                              : null,
                        ),
                      OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('성적 시뮬레이션으로 돌아가기'),
                      ),
                      _studyLinks(context),
                    ]),
                  ),
                );
              },
            ),
          ),
        ),
      );
    } catch (_) {
      if (mounted && serial == generation) {
        setState(() {
          busy = false;
          failed = true;
        });
      }
    }
  }

  Future<void> study(
    String event, {
    MockResultRecord? record,
    BuildContext? result,
  }) async {
    UsageActions.record(context, event);
    final checkSchool = school && values.containsKey('courses');
    final checkExam = selectedExam != null;
    Map<String, int>? revisions() => ref
        .read(_courses(owner))
        .asData
        ?.value
        .fold<Map<String, int>>(
          <String, int>{},
          (map, course) => map..[course.id] = course.revision,
        );
    String? history() => ref
        .read(_exams(owner))
        .asData
        ?.value
        .map((e) => jsonEncode([e.id, e.origin, e.name, e.year, e.grades]))
        .join();
    final before = checkSchool ? revisions() : null;
    final previous = checkExam ? history() : null;
    if (record != null) {
      await Navigator.push(
        context,
        MaterialPageRoute<void>(
          builder: (_) => MockResultDetailPage(
            owner: owner,
            record: record,
            history: selectedExam!.records,
          ),
        ),
      );
    } else {
      await context.push(
        event == AnalyticsEvents.admissionGradeLab
            ? '/lab/school-record'
            : '/lab/csat-mock',
      );
    }
    if (!mounted || ended || ref.read(ownerProvider) != owner) return;
    ref.invalidate(_admissionRecent(owner));
    ref.invalidate(_exams(owner));
    if (school) ref.invalidate(_courses(owner));
    if (!checkExam && !checkSchool) return;
    try {
      await Future.wait<Object?>([
        if (checkExam) ref.read(_exams(owner).future),
        if (checkSchool) ref.read(_courses(owner).future),
      ]);
    } catch (_) {
      // A snapshot from before a LAB visit must not be presented as current when reloading fails.
    }
    if (!mounted || ended || ref.read(ownerProvider) != owner) return;
    final schoolChanged =
        checkSchool && (before == null || !mapEquals(before, revisions()));
    final examChanged =
        checkExam && (previous == null || previous != history());
    if (!schoolChanged && !examChanged) return;
    if (result != null &&
        result.mounted &&
        ModalRoute.of(result)?.isCurrent == true) {
      Navigator.of(result).pop();
    }
    if (examChanged) exam(null, 'manual');
    if (schoolChanged) {
      edit(() {
        clearSim();
        values.remove('confirmed');
        values.remove('courses');
        if (historical) values.remove('same_basis');
      });
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('성적 기록을 다시 확인해 주세요. 최신 성적을 선택하면 다시 환산할 수 있어요.'),
      ),
    );
  }

  Widget _schoolInputs() {
    final provider = _courses(owner);
    return stack([
      const Text('내신 LAB', style: AppTokens.cardTitle),
      Text(
        '$scale등급제 · 반영 과목과 이수 학기, 학점을 확인하세요. 불러오면 이전 가정과 목표가 초기화돼요.',
        style: AppTokens.secondary,
      ),
      ref
          .watch(provider)
          .when(
            loading: () => const LinearProgressIndicator(),
            error: (_, _) => retry(() => ref.invalidate(provider), '내신'),
            data: (records) => _CoursePicker(
              records,
              scale,
              rule,
              (courses) => edit(() {
                clearSim();
                values.remove('confirmed');
                if (_importConfirmation(rule) != null) values['confirmed'] = 1;
                if (historical) {
                  values.remove('mean');
                  values.remove('same_basis');
                  invalid.remove('mean');
                  version++;
                }
                values['courses'] = courses;
              }),
            ),
          ),
      TextButton(
        onPressed: () => study(AnalyticsEvents.admissionGradeLab),
        child: const Text('내신 LAB · 성적과 목표 관리'),
      ),
    ]);
  }

  Widget _examInputs() {
    final provider = _exams(owner);
    return stack([
      Text(
        selectedExam?.name ??
            (values['exam_kind'] == 'csat'
                ? '${rule['year']}학년도 수능 성적표'
                : '직접 입력'),
        style: AppTokens.cardTitle,
      ),
      if (loadingExam) const LinearProgressIndicator(),
      if (examHint != null) Text(examHint!, style: AppTokens.secondary),
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('성적 선택'),
        children: [
          const Text('같은 시험에서 확인된 등급만 불러와요. 시험을 바꾸면 이전 시험 입력과 가정이 초기화돼요.'),
          group([
            TextButton(
              onPressed: () => exam(null, 'manual'),
              child: const Text('직접 입력'),
            ),
            TextButton(
              onPressed: () => exam(null, 'csat'),
              child: Text('${rule['year']}학년도 수능 성적표'),
            ),
          ]),
          ref
              .watch(provider)
              .when(
                loading: () => const LinearProgressIndicator(),
                error: (_, _) => retry(() => ref.invalidate(provider), '모의고사'),
                data: (exams) => stack([
                  if (exams.isEmpty) const Text('모의고사 성적을 수능 LAB에서 입력할 수 있어요.'),
                  for (final e in exams)
                    OutlinedButton(
                      onPressed: () => importExam(e),
                      child: Text('${e.name} · 모의 성적 기준'),
                    ),
                ]),
              ),
          TextButton(
            onPressed: () => study(AnalyticsEvents.admissionExamLab),
            child: const Text('수능 LAB · 성적 관리'),
          ),
        ],
      ),
    ]);
  }

  Widget _courseList() {
    final original = rows(values['courses']);
    final courses = rows(selected['courses'] ?? original);
    void adjust(int i, String key, dynamic value) {
      edit(() {
        selected['courses'] = [
          for (final (j, c) in courses.indexed)
            if (j == i) {...c, key: value} else c,
        ];
      });
    }

    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('학생부 ${courses.length}과목 · ${mode == 0 ? '성적 확인' : '성적 조정'}'),
      children: [
        for (final (i, c) in courses.indexed)
          stack([
            Text(
              join([
                '${c['year']}학년 ${c['term']}학기',
                c['name'],
                '${c['credits']}학점',
              ]),
              style: AppTokens.cardTitle,
            ),
            if (c['grade'] != null)
              mode == 0
                  ? Text('${c['grade']}등급')
                  : choices(
                      [for (int j = 1; j <= scale; j++) '$j등급'],
                      (c['grade'] as int) - 1,
                      (index) => adjust(i, 'grade', index + 1),
                    ),
            if (c['achievement'] != null)
              mode == 0
                  ? Text('성취도 ${c['achievement']}')
                  : choices(
                      (scale == 5 ||
                                  rule['formula'] ==
                                      'rank_or_achievement_attendance'
                              ? 'ABCDE'
                              : 'ABC')
                          .split(''),
                      'ABCDE'.indexOf(c['achievement'] as String),
                      (index) => adjust(i, 'achievement', 'ABCDE'[index]),
                    ),
            const Divider(),
          ]),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ended || ref.watch(ownerProvider) != owner) {
      ended = true;
      return const EmptyState('계정이 바뀌었어요. 다시 열어 주세요.');
    }
    final fields = rows(rule['fields']);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: stack([
          _heading(rule),
          if (widget.scope?['unit'] != null)
            Text(
              '선택한 모집단위 · ${widget.scope?['unit']}',
              style: AppTokens.secondary,
            ),
          const SizedBox(height: 12),
          if (rule['note'] != null) Text(rule['note'] as String),
          _basis(rule),
          SectionHeader(
            rule['mode'] == 'information'
                ? '지원 조건'
                : rule['mode'] == 'indicator'
                ? '입결 비교'
                : '성적 시뮬레이션',
          ),
          card([
            if (school) _schoolInputs(),
            if (rule['basis_kind'] == 'csat' ||
                fields.any(
                  (f) => const {
                    'ko',
                    'math',
                    'history',
                    'english',
                    'g_ko',
                    'g_math',
                    'g_en',
                    'g_inq1',
                    'g_inq2',
                  }.contains(f['key']),
                ))
              _examInputs(),
            Text(
              rule['basis_kind'] != null
                  ? '같은 기준의 성적만 비교해요. 입력한 값은 저장되지 않아요.'
                  : '나의 입시에 연결할 때 확인한 조건만 저장해요. 가정과 목표는 저장되지 않아요.',
              style: AppTokens.secondary,
            ),
            if (rule['basis_kind'] == null)
              choices(['현재 성적', '가정 성적', '목표 성적'], mode, (i) {
                if (invalid.isEmpty) setState(() => mode = i);
              }),
            if (historical) ...[
              Text(
                values['courses'] == null
                    ? '지원 당시 9등급제 내신을 불러오거나 공식 산출값을 직접 입력하세요.'
                    : '내신으로 자동 계산해요. 같은 학년도 성적과 반영 학기가 모두 필요해요.',
              ),
              if (values['courses'] != null)
                TextButton(
                  onPressed: () => edit(() {
                    values.remove('courses');
                    values.remove('same_basis');
                    version++;
                  }),
                  child: const Text('공식 산출값 직접 입력으로 변경'),
                ),
            ],
            if (values['courses'] != null && !historical) _courseList(),
            for (final field in fields)
              if ((mode == 0 || field['key'] != 'department') &&
                  !(historical &&
                      field['key'] == 'mean' &&
                      values['courses'] != null))
                _ScoreField(
                  field,
                  selected[field['key']] as num?,
                  key: ValueKey((version, mode, field['key'])),
                  locked:
                      mode == 0 &&
                      (selectedExam?.grades.containsKey(field['key']) ?? false),
                  current: mode == 0 ? null : values[field['key']] as num?,
                  (value, valid) => edit(() {
                    if (mode == 0) {
                      scenario.clear();
                      target.clear();
                    }
                    final key = field['key'] as String;
                    if (key == 'mean' ||
                        key == 'department' ||
                        key == 'series') {
                      selected.remove('same_basis');
                    }
                    if (valid) {
                      invalid.remove(key);
                    } else {
                      invalid.add(key);
                    }
                    if (value == null) {
                      selected.remove(key);
                    } else {
                      selected[key] = value;
                    }
                  }),
                ),
            if (invalid.isNotEmpty) const Text('표시된 항목을 확인한 뒤 계속하세요.'),
            if (stale) const Text('공식 산출 기준이 달라졌어요. 목록으로 돌아가 전형을 다시 선택해 주세요.'),
            if (failed) const Text('계산하지 못했어요. 입력 항목과 연결을 확인해 주세요.'),
            FilledButton(
              onPressed: busy || invalid.isNotEmpty || stale ? null : submit,
              child: Text(
                busy
                    ? '계산 중…'
                    : failed
                    ? '다시 시도'
                    : rule['mode'] == 'information'
                    ? '전형과 자격 확인'
                    : rule['mode'] == 'indicator'
                    ? '공식 입결 비교'
                    : rule['mode'].toString().endsWith('minimum')
                    ? '수능 최저 충족 여부'
                    : '환산점수 확인',
              ),
            ),
            if (mode != 0 || target.isNotEmpty || scenario.isNotEmpty)
              TextButton(
                onPressed: () => edit(clearSim),
                child: const Text('가정·목표 초기화 후 현재 성적으로'),
              ),
          ]),
          _studyLinks(),
        ]),
      ),
    );
  }

  Widget _studyLinks([BuildContext? result]) => card([
    const Text('관련 학습', style: AppTokens.sectionTitle),
    const Text(
      '반영점수 변화와 실제 약점은 달라요. 학습 기록에서 보완할 부분을 확인하세요.',
      style: AppTokens.secondary,
    ),
    TextButton(
      onPressed: () => study(AnalyticsEvents.admissionGradeLab, result: result),
      child: const Text('내신 LAB · 분석과 시뮬레이터'),
    ),
    TextButton(
      onPressed: () => study(AnalyticsEvents.admissionExamLab, result: result),
      child: const Text('수능 LAB · 과목별 분석과 기출'),
    ),
    if (const bool.fromEnvironment('APP96_M9'))
      for (final r in selectedExam?.records ?? <MockResultRecord>[])
        OutlinedButton(
          onPressed: () => study(
            AnalyticsEvents.admissionPractice,
            record: r,
            result: result,
          ),
          child: Text('${r.subject ?? r.title} · 오답과 맞춤 학습'),
        ),
  ]);
}
