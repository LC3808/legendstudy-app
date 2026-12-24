part of 'admissions.dart';

Future<bool> confirm(BuildContext context, String title, String body) async =>
    await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('취소'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('확인'),
          ),
        ],
      ),
    ) ??
    false;

Future<void> editGoal(
  BuildContext context,
  WidgetRef ref,
  Json row,
  int year, {
  bool editing = false,
}) async {
  final owner = ref.read(ownerProvider);
  if (owner == null) {
    context.push('/auth');
    return;
  }
  final duplicate = await showModalBottomSheet<Json>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (_) => _Goal(row: row, editing: editing, year: year, owner: owner),
  );
  if (!context.mounted || owner != ref.read(ownerProvider)) return;
  if (duplicate != null) {
    await editGoal(
      context,
      ref,
      duplicate,
      duplicate['year'] as int,
      editing: true,
    );
  }
}

class _Goal extends ConsumerStatefulWidget {
  const _Goal({
    required this.row,
    required this.editing,
    required this.owner,
    required this.year,
  });
  final Json row;
  final bool editing;
  final String owner;
  final int year;
  @override
  ConsumerState<_Goal> createState() => _GoalState();
}

class _GoalState extends ConsumerState<_Goal> {
  late final id = widget.editing
      ? widget.row['id'] as String
      : const Uuid().v4();
  late int year = widget.year;
  late String? campus = widget.row['campus_id'] as String?;
  late Json? unit = widget.row['unit_id'] == null ? null : widget.row;
  late final manual = TextEditingController(
    text:
        (widget.row['manual_unit'] ?? widget.row['intended_division'])
            as String?,
  );
  late final selected = names(widget.row['track_ids']).toSet();
  // Keep each academic year's draft separate. Never carry a track ID into a new cohort.
  final drafts =
      <
        int,
        ({String? campus, Json? unit, Set<String> tracks, String manual})
      >{};
  bool busy = false, picking = false;
  String? message;
  Json? duplicate;
  @override
  void dispose() {
    manual.dispose();
    super.dispose();
  }

  String normalized(String? s) =>
      (s ?? '').toLowerCase().trim().replaceAll(RegExp(r'\s+'), ' ');
  void choose(Json? r) {
    setState(() {
      if (unit?['unit_id'] != r?['unit_id']) selected.clear();
      unit = r;
      if (r != null) campus = r['campus_id'] as String?;
      picking = false;
      message = null;
      duplicate = null;
    });
  }

  Future<void> submit({bool delete = false}) async {
    if (busy || widget.owner != ref.read(ownerProvider)) return;
    if (delete &&
        !await confirm(
          context,
          '목표를 삭제할까요?',
          '이 목표만 삭제합니다. 관심 대학과 실제 지원 기록은 유지돼요.',
        )) {
      return;
    }
    if (!mounted || widget.owner != ref.read(ownerProvider)) return;
    final university = widget.row['university_id'];
    final text = unit == null ? manual.text.trim() : '';
    setState(() {
      busy = true;
      message = null;
      duplicate = null;
    });
    try {
      final goals = rows(
        ref.read(admissionsOverviewProvider).asData?.value['goals'],
      ).where((g) => g['id'] != id);
      final schools = goals.map((g) => g['university_id']).toSet();
      if (!delete) {
        duplicate = goals
            .where(
              (g) =>
                  g['university_id'] == university &&
                  g['year'] == year &&
                  g['campus_id'] == campus &&
                  g['unit_id'] == unit?['unit_id'] &&
                  normalized(g['manual_unit'] as String?) == normalized(text),
            )
            .firstOrNull;
        if (duplicate != null) {
          message = '이미 등록한 목표예요.';
          return;
        }
        final unitCount = goals
            .where((g) => g['unit_id'] != null || g['manual_unit'] != null)
            .length;
        if (unitCount >= 40 && (unit != null || text.isNotEmpty) ||
            schools.length >= 20 && !schools.contains(university)) {
          message = '최대 20개 대학, 모집단위 40개까지 등록할 수 있어요. 기존 목표를 관리해 주세요.';
          return;
        }
      }
      await ref.read(admissionsRpcProvider)(
        delete ? 'goal_delete' : 'goal_save',
        {
          'p_id': id,
          'p_expected': widget.editing ? widget.row['revision'] : 0,
          if (!delete) ...{
            'p_year': year,
            'p_campus_id': campus,
            'p_university_id': university,
            'p_unit_id': unit?['unit_id'],
            'p_manual_unit': text.isEmpty ? null : text,
            'p_track_ids': selected.toList(),
          },
        },
      );
      if (!mounted || widget.owner != ref.read(ownerProvider)) return;
      if (admissionsScoreEnabled && !delete && !widget.editing) {
        UsageActions.record(context, AnalyticsEvents.admissionGoalSave);
      }
      ref.invalidate(admissionsOverviewProvider);
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      final msg = '$e';
      message = msg.contains('REVISION_CONFLICT')
          ? '다른 화면에서 변경됐어요. 닫고 최신 목표를 열어 주세요.'
          : msg.contains('GOAL_LIMIT')
          ? '목표 한도에 도달했어요. 최대 20개 대학, 모집단위 40개입니다.'
          : msg.contains('GOAL_DUPLICATE')
          ? '이미 등록한 목표예요. 나의 입시에서 편집해 주세요.'
          : msg.contains('INVALID_SCOPE')
          ? '학년도와 캠퍼스, 모집단위 및 전형을 다시 선택해 주세요.'
          : '변경하지 못했어요. 입력을 유지했으니 다시 시도해 주세요.';
      ref.invalidate(admissionsOverviewProvider);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.owner != ref.watch(ownerProvider)) {
      return const EmptyState('계정이 변경됐어요. 다시 열어 주세요.');
    }
    ref.watch(admissionsOverviewProvider);
    final university = widget.row['university_id'] as String;
    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: AbsorbPointer(
            absorbing: busy,
            child: stack([
              SectionHeader(
                widget.editing ? '목표 편집' : '목표 대학 추가',
                topPadding: 0,
              ),
              _Heading(row: widget.row),
              yearPicker(
                year,
                (y) => setState(() {
                  drafts[year] = (
                    campus: campus,
                    unit: unit,
                    tracks: Set.of(selected),
                    manual: manual.text,
                  );
                  year = y;
                  final prior = drafts[y];
                  message = prior == null && unit != null
                      ? '학년도가 달라졌어요. 모집단위와 전형을 다시 선택하거나 학과 미정으로 저장하세요.'
                      : null;
                  campus = prior?.campus;
                  manual.text = prior?.manual ?? '';
                  unit = prior?.unit;
                  selected
                    ..clear()
                    ..addAll(prior?.tracks ?? const <String>{});
                  duplicate = null;
                }),
              ),
              if (unit == null)
                readPublic(
                  ref,
                  'university_detail',
                  {'p_university_id': university, 'p_year': year},
                  (v) {
                    final available = rows((v as Json?)?['campuses']);
                    return choices(
                      [
                        '캠퍼스 미지정',
                        for (final c in available) c['campus'] as String,
                      ],
                      available.indexWhere((c) => c['campus_id'] == campus) + 1,
                      (i) => setState(
                        () => campus = i == 0
                            ? null
                            : available[i - 1]['campus_id'] as String,
                      ),
                    );
                  },
                )
              else ...[
                Text(
                  join([unit!['campus'] ?? '캠퍼스 미확인', unit!['unit']]),
                  style: AppTokens.sectionTitle,
                ),
                TextButton(
                  onPressed: () => choose(null),
                  child: const Text('학과 미정 · 직접 입력으로 변경'),
                ),
              ],
              TextButton(
                onPressed: () => setState(() => picking = !picking),
                child: Text(picking ? '목록 닫기' : '공식 모집단위 찾기'),
              ),
              if (picking)
                _Search(year: year, university: university, pick: choose),
              if (unit == null)
                TextField(
                  controller: manual,
                  maxLength: 120,
                  decoration: const InputDecoration(
                    labelText: '모집단위 이름 입력 (선택)',
                    hintText: '비워 두면 학과 미정',
                  ),
                ),
              if (unit == null && admissionsScoreEnabled)
                _PlanUnits(
                  owner: widget.owner,
                  year: year,
                  university: university,
                  campus: campus,
                  manual: manual,
                ),
              if (unit != null)
                readPublic(
                  ref,
                  'unit_detail',
                  {'p_year': year, 'p_unit_id': unit!['unit_id']},
                  (v) {
                    final tracks = rows((v as Json?)?['tracks']);
                    return stack([
                      const SectionHeader('관심 전형 · 최대 5개'),
                      if (tracks.isEmpty)
                        const Text('공개된 전형이 없어요. 전형 없이 등록할 수 있어요.'),
                      for (final t in tracks)
                        CheckboxListTile(
                          contentPadding: EdgeInsets.zero,
                          title: Text(join([t['phase'], t['name']])),
                          value: selected.contains(t['id']),
                          onChanged:
                              selected.length >= 5 &&
                                  !selected.contains(t['id'])
                              ? null
                              : (flag) => setState(() {
                                  if (flag == true) {
                                    selected.add(t['id'] as String);
                                  } else {
                                    selected.remove(t['id']);
                                  }
                                }),
                        ),
                    ]);
                  },
                ),
              if (message != null)
                Semantics(
                  liveRegion: true,
                  child: Text(
                    message!,
                    style: const TextStyle(color: AppTokens.dangerInk),
                  ),
                ),
              if (duplicate != null)
                TextButton(
                  onPressed: () => Navigator.pop(context, duplicate),
                  child: const Text('기존 목표 편집'),
                ),
              if (busy) const LinearProgressIndicator(),
              FilledButton(
                onPressed: busy ? null : () => submit(),
                child: const Text('목표 저장'),
              ),
              group([
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('취소'),
                ),
                if (widget.editing)
                  TextButton(
                    onPressed: () => submit(delete: true),
                    child: const Text('목표 삭제'),
                  ),
              ]),
            ]),
          ),
        ),
      ),
    );
  }
}

final _planNames = FutureProvider.autoDispose
    .family<List<String>, (String, String, int, String?)>((ref, key) async {
      final (owner, university, year, campus) = key;
      if (!admissionsScoreEnabled || ref.watch(ownerProvider) != owner) {
        return [];
      }
      final response = await ref.watch(admissionsRpcProvider)('score', {
        'p_request': {
          'action': 'units',
          'university_id': university,
          'year': year,
          if (campus != null) 'campus_id': campus,
        },
      });
      return names((response as Json)['units']);
    }, retry: (_, _) => null);

class _PlanUnits extends ConsumerWidget {
  const _PlanUnits({
    required this.owner,
    required this.year,
    required this.university,
    required this.campus,
    required this.manual,
  });
  final String owner, university;
  final int year;
  final String? campus;
  final TextEditingController manual;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final titles = ref
        .watch(_planNames((owner, university, year, campus)))
        .asData
        ?.value;
    if (titles == null || titles.isEmpty) return const SizedBox.shrink();
    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: manual,
      builder: (context, value, child) {
        final text = value.text.trim();
        final options = titles.where((n) => n.contains(text)).toList();
        return stack([
          Text(year == 2028 ? '시행계획 기준 · 변경될 수 있어요.' : '학과명을 선택한 뒤 전형을 확인하세요.'),
          if (titles.contains(text))
            const Text('분석 자료와 이름이 일치해요. 캠퍼스와 전형은 대학 공지에서 확인하세요.')
          else if (options.isEmpty)
            const Text('일치하는 분석 자료가 없어요. 입력한 이름은 그대로 저장할 수 있어요.')
          else ...[
            if (options.length > 6)
              Text('분석 가능한 모집단위 ${options.length}개 · 이름을 입력하면 좁혀져요.'),
            Wrap(
              children: [
                for (final name in options.take(6))
                  TextButton(
                    onPressed: () => manual.value = TextEditingValue(
                      text: name,
                      selection: TextSelection.collapsed(offset: name.length),
                    ),
                    child: Text(name),
                  ),
              ],
            ),
          ],
        ]);
      },
    );
  }
}
