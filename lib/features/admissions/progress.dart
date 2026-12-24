part of 'admissions.dart';

final _admissionRecent = FutureProvider.autoDispose.family<List<Json>, String>((
  ref,
  owner,
) async {
  if (!admissionsScoreEnabled || ref.watch(ownerProvider) != owner) {
    throw const SignedOutException();
  }
  ref.watch(admissionsOverviewProvider.select((v) => v.asData?.value));
  final result = await ref.watch(admissionsRpcProvider)('progress', {
    'p_request': {'action': 'recent'},
  }) as Json;
  return rows(result['items']);
}, retry: (_, _) => null);

String _signed(num value) => '${value > 0 ? "+" : ""}$value';
String _minimumText(Object? status) => switch (status) {
  'met' => '최저 충족',
  'unmet' => '최저 미충족',
  'unknown' => '최저 확인 필요',
  _ => '',
};

String _pendingMessage(Object? code) => switch (code) {
  'input' => '부족한 성적이나 반영 조건을 추가해 주세요.',
  'official' => '공식 산출 기준을 확인하고 있어요.',
  'grades_changed' => '성적이 변경됐어요. 최신 성적으로 다시 계산해 주세요.',
  'rule_changed' => '대학의 반영 기준이 변경됐어요. 전형을 다시 선택해 주세요.',
  'temporary' => '일시적으로 계산하지 못했어요. 다시 시도해 주세요.',
  'internal' => '계산을 마치지 못했어요. 잠시 후 다시 시도해 주세요.',
  _ => '재계산 대기 · LAB 성적과 반영 조건을 확인하세요.',
};

class AdmissionRecent extends ConsumerWidget {
  const AdmissionRecent({this.home = false, super.key});
  final bool home;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(ownerProvider);
    if (owner == null ||
        !admissionsScoreEnabled ||
        !TickerMode.valuesOf(context).enabled) {
      return const SizedBox.shrink();
    }
    final provider = _admissionRecent(owner);
    ref.listen(provider, (_, next) {
      if (next.asData?.value.any((x) => x['latest']?['refreshed'] == true) ==
          true) {
        UsageActions.record(context, AnalyticsEvents.admissionRefresh);
      }
    });
    return ref
        .watch(provider)
        .maybeWhen(
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(provider),
            child: const Text('최근 환산 결과 다시 불러오기'),
          ),
          data: (items) {
            if (items.isEmpty) return const SizedBox.shrink();
            final ordered = [...items]
              ..sort(
                (a, b) => ('${b['latest']?['time'] ?? ''}').compareTo(
                  '${a['latest']?['time'] ?? ''}',
                ),
              );
            return stack([
              for (final item in ordered.take(home ? 1 : ordered.length))
                _RecentPoint(item, home, owner),
            ]);
          },
          orElse: () => const SizedBox.shrink(),
        );
  }
}

class _RecentPoint extends ConsumerWidget {
  const _RecentPoint(this.item, this.home, this.owner);
  final Json item;
  final bool home;
  final String owner;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = item['latest'] as Json?;
    final points = rows(a?['series']);
    return card([
      Text(item['title'] as String, style: AppTokens.cardTitle),
      if (a == null) ...[
        Text(_pendingMessage(item['pending_reason'])),
        if (const {
          'temporary',
          'internal',
          'grades_changed',
        }.contains(item['pending_reason']))
          TextButton(
            onPressed: () => ref.invalidate(_admissionRecent(owner)),
            child: const Text('다시 계산'),
          ),
      ] else ...[
        Text(
          join([
            if (a['score'] != null)
              a['maximum'] == null
                  ? '${a['score']}점'
                  : '${a['score']} / ${a['maximum']}점',
            if (a['state'] == 'partial') '부분 환산',
            if (a['delta'] is num) '이전 대비 ${_signed(a['delta'] as num)}점',
            _minimumText(a['minimum']),
          ]),
          style: AppTokens.cardTitle,
        ),
        if (a['score'] == null)
          for (final p in rows(a['parts']).take(2))
            Text('${p['label']} ${_partValue(p)}'),
        if (a['score'] == null && rows(a['parts']).take(2).any(_gradePart))
          Text(_lowerGrade, style: AppTokens.secondary),
        Text(
          join([a['period'], (a['time'] as String).split('T').first]),
          style: AppTokens.secondary,
        ),
        if (!home && points.length > 1)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('같은 산식으로 본 변화'),
            children: [
              for (final point in points) ...[
                Text(
                  '${(point['time'] as String).split('T').first} · ${point['period']} · ${point['score']}점',
                ),
                if (_showBar(point))
                  LinearProgressIndicator(
                    value: ((point['score'] as num) / (point['maximum'] as num))
                        .clamp(0.0, 1.0)
                        .toDouble(),
                    semanticsLabel: '${point['score']}점',
                    color: AppTokens.analysisActual,
                  ),
                const SizedBox(height: 12),
              ],
            ],
          ),
      ],
      if (!home)
        TextButton(
          onPressed: () async {
            final ok = await showDialog<bool>(
              context: context,
              builder: (c) => AlertDialog(
                title: const Text('이 목표의 환산 이력을 지울까요?'),
                content: const Text('원래 성적과 목표는 유지돼요.'),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: const Text('취소'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: const Text('이력 삭제'),
                  ),
                ],
              ),
            );
            if (ok != true ||
                !context.mounted ||
                ref.read(ownerProvider) != owner) {
              return;
            }
            try {
              await ref.read(admissionsRpcProvider)('progress', {
                'p_request': {
                  'action': 'forget',
                  'goal_id': item['goal_id'],
                  'rule_id': item['rule_id'],
                },
              });
              if (context.mounted) ref.invalidate(_admissionRecent(owner));
            } catch (_) {
              if (context.mounted) {
                ScaffoldMessenger.of(context)
                    .showSnackBar(const SnackBar(content: Text('다시 시도해 주세요.')));
              }
            }
          },
          child: const Text('홈 연결 해제 및 이력 삭제'),
        ),
    ]);
  }
}

class _FollowGoal extends ConsumerStatefulWidget {
  const _FollowGoal(
    this.goal,
    this.rule,
    this.values,
    this.owner,
    this.exam,
    this.sitting,
    this.shared,
  );
  final _ExamSource? exam;
  final Json? sitting, shared;
  final Json goal, rule, values;
  final String owner;
  @override
  ConsumerState<_FollowGoal> createState() => _FollowState();
}

class _FollowState extends ConsumerState<_FollowGoal> {
  bool verified = false, share = false;
  String? status;
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final g = widget.goal, r = widget.rule;
    if (g['id'] == null ||
        g['revision'] == null ||
        g['track_ids'] == null ||
        r['mode'] == 'indicator' ||
        r['mode'] == 'information') {
      return const SizedBox.shrink();
    }
    final inputs = {
      for (final k in [
        'confirmed',
        'semester',
        'absences',
        'late',
        'service',
        'standard_units',
        'early',
        'missed',
        if (const {
          'd5region-school',
          'd6school',
          'd6focus',
        }.contains(r['mode']))
          'department',
      ])
        if (r['school'] == true && widget.values[k] != null)
          k: widget.values[k],
    };
    final marks = {
      for (final k
          in 'ko math inq1 inq2 ko_max math_max inq1_max inq2_max math_kind inq1_kind inq2_kind type1 type2'
              .split(' '))
        if (widget.values[k] != null) k: widget.values[k],
    };
    final canShare =
        widget.shared != null &&
        rows(r['fields']).any(
          (f) =>
              marks.containsKey(f['key']) &&
              RegExp(r'^(국어|수학|탐구 [12]|통합사회|통합과학) (표준점수|백분위)$')
                  .hasMatch(f['label'] as String),
        );
    final canAdd =
        widget.exam != null &&
        marks.isNotEmpty &&
        widget.sitting?['id'] == widget.exam!.id &&
        widget.sitting?['origin'] == widget.exam!.origin;
    return card([
      const Text('이 목표의 변화 기록', style: AppTokens.cardTitle),
      const Text(
        '전형과 적용 조건을 확인하세요. 저장된 LAB 성적과 출결·봉사 등 확인한 조건으로 다시 계산해요. 가정값과 임시 성적은 제외돼요.',
      ),
      if (canAdd)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: verified,
          onChanged: busy ? null : (v) => setState(() => verified = v == true),
          title: Text(
            '${widget.exam!.name} 성적표와 일치해요. 직접 보충한 점수와 과목 조건을 이 목표에 저장해요.',
          ),
        )
      else if (r['phase'] == '정시' && marks.isNotEmpty)
        const Text('보충 점수를 저장하려면 수능 LAB의 가장 최근 시험을 선택하세요.'),
      if (canAdd && verified && canShare)
        CheckboxListTile(
          contentPadding: EdgeInsets.zero,
          value: share,
          onChanged: busy ? null : (v) => setState(() => share = v == true),
          title: const Text('같은 시험의 공통 성적을 다른 대학에도 사용'),
          subtitle: const Text(
            '같은 학년도와 점수 기준만 함께 갱신해요. 이 대학의 가산점과 선택 조건은 제외해요.',
          ),
        ),
      if (status != null) Text(status!),
      OutlinedButton(
        onPressed: busy
            ? null
            : () async {
                if (ref.read(ownerProvider) != widget.owner) return;
                setState(() => busy = true);
                try {
                  final result = await ref.read(admissionsRpcProvider)(
                    'progress',
                    {
                      'p_request': {
                        'action': 'follow',
                        'goal_id': g['id'],
                        'goal_revision': g['revision'],
                        'rule_id': r['id'],
                        'revision': r['revision'],
                        'confirmed': true,
                        'inputs': inputs,
                        if (canAdd && verified)
                          'supplement': {
                            'verified': true,
                            'sitting': widget.sitting,
                            'marks': marks,
                            if (share && canShare) ...{
                              'share': true,
                              'prior': widget.shared,
                            },
                          },
                      },
                    },
                  ) as Json;
                  if (!mounted || ref.read(ownerProvider) != widget.owner) {
                    return;
                  }
                  ref.invalidate(_admissionRecent(widget.owner));
                  final item = rows(result['items']).first;
                  status = item['pending'] == true
                      ? '연결했어요. ${_pendingMessage(item['pending_reason'])}'
                      : '나의 입시에 연결했어요.';
                } catch (_) {
                  status = '시험이나 목표가 변경됐을 수 있어요. 성적을 다시 선택하고 적용 조건을 확인하세요.';
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(verified ? '보충 성적 저장 후 연결' : '조건 확인 후 나의 입시에 연결'),
      ),
    ]);
  }
}

class _OfficialBrowser extends ConsumerStatefulWidget {
  const _OfficialBrowser(this.owner, {this.historyId});
  final String? historyId;
  final String owner;
  @override
  ConsumerState<_OfficialBrowser> createState() => _OfficialState();
}

class _OfficialState extends ConsumerState<_OfficialBrowser> {
  List<Json> schools = [], items = [];
  String query = '', filter = '';
  Json? university;
  int tab = 0, skip = 0, ticket = 0;
  bool busy = false, error = false;
  @override
  void initState() {
    super.initState();
    if (widget.historyId != null) {
      university = {'id': widget.historyId};
      tab = 2;
      load();
    }
  }

  Future<void> load() async {
    final serial = ++ticket;
    setState(() {
      busy = true;
      error = false;
      items = [];
    });
    try {
      final data = await ref.read(admissionsRpcProvider)('progress', {
        'p_request': {
          'action': 'catalog',
          if (university != null) 'university_id': university!['id'],
          'part': ['plan', 'ratios', 'history'][tab],
          'query': query,
          'skip': skip,
        },
      }) as Json;
      if (!mounted ||
          serial != ticket ||
          ref.read(ownerProvider) != widget.owner) {
        return;
      }
      if (university == null) {
        schools = rows(data['schools']);
      } else {
        items = rows(data['items']);
      }
    } catch (_) {
      if (serial == ticket) error = true;
    } finally {
      if (mounted && serial == ticket) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => widget.historyId != null
      ? stack(_body())
      : ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('공식 모집인원 · 반영비율 · 입결'),
          onExpansionChanged: (open) {
            if (open && schools.isEmpty) load();
          },
          children: _body(),
        );

  List<Widget> _body() => [
    if (university == null) ...[
      TextField(
        decoration: const InputDecoration(hintText: '대학명 검색'),
        onChanged: (v) => setState(() => filter = v.trim()),
      ),
      for (final u
          in schools
              .where((e) => e['name'].toString().contains(filter))
              .take(12))
        ListTile(
          title: Text(u['name'] as String),
          onTap: () {
            university = u;
            skip = 0;
            query = '';
            load();
          },
        ),
    ] else ...[
      if (widget.historyId == null) ...[
        TextButton(
          onPressed: () {
            ticket++;
            setState(() {
              university = null;
              busy = false;
              error = false;
            });
          },
          child: Text('${university!['name']} · 대학 바꾸기'),
        ),
        choices(['모집인원', '반영비율', '공식 입결'], tab, (i) {
          tab = i;
          skip = 0;
          load();
        }),
      ] else if (items.isNotEmpty)
        const Text('공식 입결 조회만 가능'),
      Text(
        tab == 2
            ? '공식 발표 당시의 모집단위와 전형별 수치예요.'
            : '2028학년도 시행계획 · 바뀔 수 있어요. 비율만으로 점수를 계산하지 않아요.',
        style: AppTokens.secondary,
      ),
      TextField(
        decoration: InputDecoration(
          hintText: '학과 또는 전형',
          suffixIcon: IconButton(
            onPressed: () {
              skip = 0;
              load();
            },
            icon: const Icon(Icons.search),
            tooltip: '조회',
          ),
        ),
        onChanged: (v) => query = v,
        onSubmitted: (_) {
          skip = 0;
          load();
        },
      ),
      if (!busy && !error && items.isEmpty)
        Text(
          widget.historyId != null && query.isEmpty && skip == 0
              ? '이 대학의 공식 입결 자료가 없어요.'
              : '확인된 자료가 없어요.',
        ),
      for (final row in items.take(20))
        card([
          Text(
            join([row['year'], row['campus'], row['unit']]),
            style: AppTokens.cardTitle,
          ),
          Text(join([row['phase'], row['track']])),
          Text(
            join([
              if (row['places'] != null) '${row['places']}명',
              row['basis'],
              row['summary'],
            ]),
          ),
          if (row['url'] != null) link(row['url'], '공식 자료 확인'),
        ]),
      Wrap(
        children: [
          if (skip > 0)
            TextButton(
              onPressed: () {
                skip -= 20;
                load();
              },
              child: const Text('이전'),
            ),
          if (items.length > 20)
            TextButton(
              onPressed: () {
                skip += 20;
                load();
              },
              child: const Text('다음'),
            ),
        ],
      ),
    ],
    if (busy) const LinearProgressIndicator(),
    if (error) TextButton(onPressed: load, child: const Text('다시 시도')),
  ];
}
