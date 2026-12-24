part of 'admissions.dart';

Json? essay(Json row) => essayUniversityCatalog
    .where((u) => u['universityId'] == row['university_id'])
    .firstOrNull;

class _Heading extends StatelessWidget {
  const _Heading({required this.row, this.unitFirst = false});
  final Json row;
  final bool unitFirst;
  @override
  Widget build(BuildContext context) {
    final asset = essay(row)?['logoAsset'] as String?;
    const icon = Icon(
      Icons.account_balance_outlined,
      color: AppTokens.primaryInk,
      size: 28,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          if (asset == null)
            icon
          else
            Image.asset(
              asset,
              width: 32,
              height: 32,
              excludeFromSemantics: true,
              errorBuilder: (_, _, _) => icon,
            ),
          const SizedBox(width: 12),
          Expanded(
            child: Semantics(
              header: true,
              child: Text(
                (unitFirst ? row['unit'] : row['name']) as String? ?? '대학 미확인',
                style: AppTokens.sectionTitle,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Star extends ConsumerStatefulWidget {
  const _Star({required this.row});
  final Json row;
  @override
  ConsumerState<_Star> createState() => _StarState();
}

class _StarState extends ConsumerState<_Star> {
  bool busy = false;
  @override
  Widget build(BuildContext context) {
    final owner = ref.watch(ownerProvider);
    final state = ref.watch(interestedUniversitiesProvider);
    final id = widget.row['university_id'] as String;
    final star = state.asData?.value
        .where((u) => u.universityId == id)
        .firstOrNull;
    return IconButton(
      constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
      tooltip: '${widget.row['name']} 관심 대학 ${star == null ? '등록' : '해제'}',
      icon: Icon(
        star == null ? Icons.star_border : Icons.star,
        color: AppTokens.primaryInk,
      ),
      onPressed: busy || state.isLoading
          ? null
          : () async {
              if (owner == null) {
                context.push('/auth');
                return;
              }
              if (state.hasError) {
                ref.invalidate(interestedUniversitiesProvider);
                return;
              }
              final manager = ref.read(interestedUniversitiesProvider.notifier);
              final snack = ScaffoldMessenger.of(context);
              if (star == null && !manager.canAdd) {
                snack.showSnackBar(
                  const SnackBar(
                    content: Text('관심 대학은 5곳까지 등록할 수 있어요. MY에서 관리해 주세요.'),
                  ),
                );
                return;
              }
              setState(() => busy = true);
              try {
                if (star != null) {
                  final ok = await confirm(
                    context,
                    '관심 대학을 해제할까요?',
                    '연결된 내신 LAB 목표도 삭제될 수 있어요. 입시 LAB 목표와 실제 지원 기록은 유지돼요.',
                  );
                  if (!ok || !mounted || owner != ref.read(ownerProvider)) {
                    return;
                  }
                  await manager.remove(star.id);
                } else {
                  await manager.add(id, source: 'my');
                }
                if (mounted) ref.invalidate(admissionsOverviewProvider);
              } catch (_) {
                if (mounted) {
                  snack.showSnackBar(
                    const SnackBar(
                      content: Text('관심 대학을 변경하지 못했어요. 다시 시도해 주세요.'),
                    ),
                  );
                }
              } finally {
                if (mounted) setState(() => busy = false);
              }
            },
    );
  }
}

class _Search extends ConsumerStatefulWidget {
  const _Search({required this.year, this.university, this.pick});
  final int year;
  final String? university;
  final ValueChanged<Json>? pick;
  @override
  ConsumerState<_Search> createState() => _SearchState();
}

class _SearchState extends ConsumerState<_Search> {
  bool _searched = false;
  String q = '';
  int offset = 0, kind = 0;
  Timer? timer;
  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  void didUpdateWidget(_Search old) {
    super.didUpdateWidget(old);
    if (widget.year != old.year) offset = 0;
  }

  @override
  Widget build(BuildContext context) {
    final scoped = widget.university != null, year = widget.year;
    final units = scoped || kind == 1;
    return stack([
      TextField(
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.search),
          labelText: scoped ? '모집단위 검색' : '대학명 · 학과 · 지역 검색',
        ),
        onChanged: (v) {
          timer?.cancel();
          timer = Timer(
            const Duration(milliseconds: 300),
            () => setState(() {
              q = v.trim();
              if (admissionsScoreEnabled && q.isNotEmpty && !_searched) {
                _searched = true;
                UsageActions.record(context, AnalyticsEvents.admissionSearch);
              }
              offset = 0;
            }),
          );
        },
      ),
      if (!scoped)
        choices(
          ['대학', '학과·모집단위'],
          kind,
          (i) => setState(() {
            kind = i;
            offset = 0;
          }),
        ),
      const SizedBox(height: 12),
      readPublic(
        ref,
        'search',
        {
          'p_query': q,
          'p_year': year,
          'p_units': units,
          'p_offset': offset,
          'p_university_id': widget.university,
        },
        (result) {
          final found = rows(result);
          return stack([
            if (found.isEmpty)
              const EmptyState('일치하는 자료가 없어요. 검색어나 학년도를 바꿔 보세요.'),
            for (final r in found)
              card([
                _Heading(row: r, unitFirst: units),
                Text(
                  join([
                    if (units) r['name'],
                    r['campus'] ??
                        (r['campus_state'] == 'unknown' ? '캠퍼스 미확인' : null),
                    r['region'],
                    if (units) '$year학년도',
                    r['scope_label'],
                  ]),
                ),
                if (widget.pick != null)
                  TextButton(
                    onPressed: () => widget.pick!(r),
                    child: const Text('이 모집단위 선택'),
                  )
                else
                  group([
                    _Star(row: r),
                    TextButton(
                      onPressed: () => openDetails(context, ref, r, year),
                      child: Text(units ? '전형 · 입결' : '대학 상세'),
                    ),
                    FilledButton.tonal(
                      onPressed: () => editGoal(context, ref, r, year),
                      child: const Text('목표 추가'),
                    ),
                  ]),
              ]),
            group([
              if (offset > 0)
                TextButton(
                  onPressed: () => setState(() => offset -= 20),
                  child: const Text('이전 20개'),
                ),
              if (found.length == 20)
                TextButton(
                  onPressed: () => setState(() => offset += 20),
                  child: const Text('다음 20개'),
                ),
            ]),
          ]);
        },
      ),
    ]);
  }
}

void openDetails(BuildContext context, WidgetRef ref, Json row, int year) {
  final unit = row['unit_id'] != null;
  openPage(
    context,
    ref,
    NestedPage(
      title: unit ? '모집단위 상세' : '대학 상세',
      child: _Detail(row: row, year: year),
    ),
  );
}

class _Detail extends ConsumerStatefulWidget {
  const _Detail({required this.row, required this.year});
  final Json row;
  final int year;
  @override
  ConsumerState<_Detail> createState() => _DetailState();
}

class _DetailState extends ConsumerState<_Detail> {
  late int year = widget.year;
  int tab = 0;
  @override
  Widget build(BuildContext context) {
    final r = widget.row,
        id = r['university_id'] as String,
        unit = r['unit_id'] != null;
    final item = essay(r);
    final ready =
        item != null &&
        ref
                .watch(
                  publicServiceUniversitiesProvider(
                    ref.watch(ownerProvider) ?? 'guest',
                  ),
                )
                .asData
                ?.value
                .contains(id) ==
            true;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _Heading(row: r),
          if (unit) ...[
            Text(
              join([r['campus'] ?? '캠퍼스 미확인', r['unit'], '$year학년도']),
              style: AppTokens.sectionTitle,
            ),
            if (admissionsScoreEnabled)
              AdmissionScoreButton(scope: {...r, 'year': year}),
            choices(['수시', '정시', '입결'], tab, (v) => setState(() => tab = v)),
            if (tab == 2)
              readPublic(ref, 'public_outcomes', {'p_unit_id': r['unit_id']}, (
                v,
              ) {
                final h = v as Json;
                if (rows(h['routes']).isEmpty) {
                  return const EmptyState(
                    '같은 캠퍼스와 모집단위로 확인된 입결이 없어요. 대학 상세에서 과거 학년도를 선택해 보세요.',
                  );
                }
                return card([
                  Text('공개 입결 · ${(h['metric_rows'] as List).length}개 지표'),
                  const Text('산출 기준·등급 체계가 다른 자료는 직접 비교할 수 없어요.'),
                  LsListRow(
                    title: '공개 입결 표와 그래프',
                    icon: Icons.bar_chart,
                    onTap: () => openPage(
                      context,
                      ref,
                      AdmissionHistoryPage(
                        key: ValueKey(r['unit_id']),
                        title: join([r['name'], r['unit']]),
                        history: h,
                      ),
                    ),
                  ),
                ]);
              })
            else
              readPublic(
                ref,
                'unit_detail',
                {'p_unit_id': r['unit_id'], 'p_year': year},
                (v) {
                  final tracks = rows((v as Json?)?['tracks'])
                      .where(
                        (t) =>
                            t['phase'] == (tab == 0 ? '수시' : '정시') ||
                            t['phase'] == '기타',
                      )
                      .toList();
                  return stack([
                    if (tracks.isEmpty)
                      const EmptyState(
                        '해당 모집시기의 전형 자료가 아직 없어요. 입결 탭이나 공식 입학처를 확인해 주세요.',
                      ),
                    for (final special in [false, true])
                      for (final t in tracks.where(
                        (t) => (t['special'] == true) == special,
                      ))
                        card([
                          ExpansionTile(
                            key: ValueKey(t['id']),
                            tilePadding: EdgeInsets.zero,
                            expandedAlignment: Alignment.centerLeft,
                            initiallyExpanded: !special,
                            title: Text(
                              join([
                                if (special) '특별',
                                t['category'],
                                t['name'],
                              ]),
                            ),
                            subtitle: Text(
                              join([
                                t['phase'] == '기타' ? '모집시기 자율' : t['phase'],
                                '모집인원 ${t['quota'] == null ? '미확보' : '${t['quota']}명'}',
                              ]),
                            ),
                            children: [
                              stack([
                                for (final e in (t['details'] as Json).entries)
                                  Text('${e.key}  ${e.value ?? '미확보'}'),
                                const Text(
                                  '표시되지 않은 지원 자격·반영 기준은 공식 자료에서 확인하세요.',
                                ),
                                Text(
                                  join([
                                    t['kind'],
                                    if (t['page'] != null) '${t['page']}쪽',
                                    if (t['checked_on'] != null)
                                      '확인 ${t['checked_on']}',
                                  ]),
                                ),
                                if (t['url'] != null) link(t['url'], '공식 출처'),
                                if (admissionsScoreEnabled)
                                  AdmissionScoreButton(
                                    scope: {
                                      ...r,
                                      'year': year,
                                      'tracks': [t['name']],
                                    },
                                  ),
                              ]),
                            ],
                          ),
                        ]),
                  ]);
                },
              ),
            TextButton(
              onPressed: () => openDetails(context, ref, {
                'university_id': id,
                'name': r['name'],
              }, year),
              child: const Text('대학 상세 · 다른 학년도 확인'),
            ),
          ] else ...[
            yearPicker(year, (v) => setState(() => year = v)),
            if (admissionsScoreEnabled)
              AdmissionScoreButton(scope: {...r, 'year': year}),
            readPublic(
              ref,
              'university_detail',
              {'p_university_id': id, 'p_year': year},
              (v) {
                final detail = v as Json? ?? {};
                return stack([
                  const SectionHeader('캠퍼스 · 공식 자료'),
                  if (rows(detail['campuses']).isEmpty) const Text('캠퍼스 미확인'),
                  for (final c in rows(detail['campuses']))
                    Text(join([c['campus'], c['region']])),
                  if (detail['admission_url'] != null)
                    link(detail['admission_url'], '공식 입학처'),
                  if (detail['website'] != null)
                    link(detail['website'], '대학 홈페이지'),
                  for (final s in rows(detail['sources']))
                    link(s['url'], s['title'] as String),
                  if (rows(detail['sources']).isEmpty)
                    const EmptyState('이 학년도의 공식 자료를 확인 중이에요.'),
                ]);
              },
            ),
            const SectionHeader('모집단위 · 수시 · 정시 · 입결'),
            const Text('전체 캠퍼스 기준입니다. 과거 입결은 해당 학년도를 선택하세요.'),
            const SizedBox(height: 12),
            _Search(year: year, university: id),
            const SectionHeader('공식 일정'),
            _Schedule(
              year: year,
              all: true,
              overview: const {},
              university: id,
            ),
          ],
          const SectionHeader('학습 연결'),
          group([
            TextButton(
              onPressed: () => context.push('/lab/school-record'),
              child: const Text('내신 성적 확인'),
            ),
            TextButton(
              onPressed: () => context.push('/lab/csat-mock'),
              child: const Text('수능·모의고사 성적 확인'),
            ),
            if (ready)
              TextButton(
                onPressed: () => openPage(
                  context,
                  ref,
                  SourceCatalogPage(
                    initialUniversity: item['sourceUniversityId'] as String,
                  ),
                ),
                child: const Text('이 대학 논술 준비'),
              ),
          ]),
          FilledButton(
            onPressed: () => editGoal(context, ref, r, year),
            child: const Text('목표에 추가'),
          ),
        ],
      ),
    );
  }
}
