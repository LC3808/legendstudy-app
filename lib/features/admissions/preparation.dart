part of 'admissions.dart';

final _recentExam = FutureProvider.autoDispose
    .family<MockResultRecord?, String>((ref, owner) async {
      final repo = ref.watch(mockResultRepositoryProvider)();
      if (repo.owner != owner) throw const SignedOutException();
      final records = await repo.results(const MockResultQuery());
      if (repo.owner != owner) throw const SignedOutException();
      return records.firstOrNull;
    }, retry: (_, _) => null);

class _GoalComparison extends ConsumerStatefulWidget {
  const _GoalComparison(this.goals, {super.key});
  final List<Json> goals;
  @override
  ConsumerState<_GoalComparison> createState() => _CompareState();
}

class _CompareState extends ConsumerState<_GoalComparison> {
  final selected = <String>{};
  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(ownerProvider);
    if (owner == null) return const SizedBox.shrink();
    final goals = widget.goals;
    final visible = goals.where((g) => selected.contains(g['id'])).toList();
    return card([
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: const Text('나의 입시 준비 현황'),
        children: [
          const Text('최대 두 개를 선택하세요. 성적 기록만으로 지원 자격이나 합격 여부를 판단할 수 없어요.'),
          for (final g in goals)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(
                join([
                  g['name'],
                  g['year'],
                  g['campus'],
                  unitLabel(g),
                  ...names(g['tracks']),
                ]),
              ),
              value: selected.contains(g['id']),
              onChanged: visible.length >= 2 && !selected.contains(g['id'])
                  ? null
                  : (v) => setState(() {
                      selected.retainAll(goals.map((r) => r['id'] as String));
                      if (v == true) {
                        selected.add(g['id'] as String);
                      } else {
                        selected.remove(g['id']);
                      }
                    }),
            ),
          for (final g in visible)
            stack([
              const Divider(),
              if (visible.length > 1)
                Text(
                  join([g['name'], g['campus'], unitLabel(g), g['year']]),
                  style: AppTokens.cardTitle,
                ),
              Text(
                g['next_date'] == null
                    ? '확인된 예정 일정이 없어요'
                    : '다음 일정 ${g["next_date"]}',
              ),
              if (g['unit_id'] == null)
                const Text('공식 모집단위를 선택하면 전형 정보를 확인할 수 있어요.')
              else
                readPublic(
                  ref,
                  'unit_detail',
                  {'p_unit_id': g['unit_id'], 'p_year': g['year']},
                  (value) {
                    final plan = value as Json?;
                    final ids = names(g['track_ids']);
                    final tracks = rows(plan?['tracks']).where(
                      (t) =>
                          ids.contains(t['id']) &&
                          t['verification_status'] == 'VERIFIED',
                    );
                    if (plan?['unit_id'] != g['unit_id'] ||
                        plan?['university_id'] != g['university_id'] ||
                        plan?['year'] != g['year'] ||
                        tracks.isEmpty) {
                      return const Text('관심 전형의 공식 조건을 확인해 주세요.');
                    }
                    final verified = observe(
                      'X3',
                      tracks.length,
                      '${g["year"]}학년도',
                      tracks.map(
                        (t) => ('${t["id"]}', t['revision']?.toString()),
                      ),
                    );
                    return stack([
                      Text('공식 조건을 확인한 관심 전형 ${verified.value}개'),
                      for (final t in tracks) ...[
                        Text(join([t['phase'], t['name'], t['kind']])),
                        Text(
                          t['quota'] == null
                              ? '공식 모집인원을 확인할 수 없어요'
                              : '모집인원 ${t["quota"]}명',
                        ),
                        for (final field in ['전형 요소', '수능최저', '학생부 반영'])
                          if ((t['details'] as Json?)?[field] != null)
                            Text('$field · ${t["details"][field]}'),
                        if (t['url'] != null) link(t['url'], '공식 자료 확인'),
                      ],
                    ]);
                  },
                ),
              TextButton(
                onPressed: () => openDetails(context, ref, g, g['year'] as int),
                child: const Text('대학 및 전형 상세'),
              ),
            ]),
          if (visible.isNotEmpty)
            Consumer(
              builder: (context, ref, _) {
                final caps = ref.watch(internalCapabilitiesProvider);
                final mock = ref.watch(_recentExam(owner));
                return stack([
                  const Text('나의 성적', style: AppTokens.cardTitle),
                  if (caps.hasError) const Text('내신 조회 권한을 확인하지 못했어요.'),
                  if (caps.asData?.value['grades'] == true)
                    ref
                        .watch(homeGradesProvider)
                        .when(
                          skipLoadingOnReload: false,
                          skipLoadingOnRefresh: false,
                          data: (m) => GradeSnapshot(m),
                          loading: () => const LinearProgressIndicator(),
                          error: (_, _) => retry(
                            () => ref.invalidate(homeGradesProvider),
                            '내신',
                          ),
                        ),
                  mock.when(
                    skipLoadingOnReload: false,
                    skipLoadingOnRefresh: false,
                    loading: () => const LinearProgressIndicator(),
                    error: (_, _) =>
                        retry(() => ref.invalidate(_recentExam(owner)), '자동채점'),
                    data: (m) => Text(
                      m == null
                          ? '자동채점 기록 없음'
                          : join([
                              '최근 자동채점',
                              m.title,
                              m.subject,
                              '원점수 ${m.rawScore}/${m.maxScore}점',
                            ]),
                    ),
                  ),
                  group([
                    for (final e in {
                      if (caps.asData?.value['grades'] == true)
                        '/lab/school-record': '내신 LAB',
                      '/lab/csat-mock': '수능 LAB',
                    }.entries)
                      TextButton(
                        onPressed: () async {
                          await context.push(e.key);
                          if (context.mounted) {
                            ref.invalidate(homeGradesProvider);
                            ref.invalidate(_recentExam(owner));
                          }
                        },
                        child: Text(e.value),
                      ),
                  ]),
                ]);
              },
            ),
        ],
      ),
    ]);
  }
}
