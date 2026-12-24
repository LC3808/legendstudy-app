import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart' show mapEquals;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../core/links/external_link.dart';
import '../../core/supabase/supabase_providers.dart';
import '../../core/theme/app_theme.dart';
import '../../shared/widgets/nested_page.dart';
import '../../shared/widgets/shell_widgets.dart';
import '../applications/application_editor.dart';
import '../applications/application_repository.dart';
import '../applications/applications_page.dart';
import '../essay/math_gateway.dart';
import '../essay/source_catalog_page.dart';
import '../essay/university_catalog.dart';
import '../home/day_event_providers.dart';
import '../home/domain/day_target.dart';
import '../home/presentation/day_target_card.dart';
import '../internal_admissions/admission_history_page.dart';
import '../personal/personal_providers.dart';
import '../universities/application/university_providers.dart';
import '../universities/domain/university_models.dart';
import '../universities/presentation/university_mark.dart';
import '../home/customization/home_grades.dart';
import '../internal_grades/analysis_evidence.dart';
import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';
import '../internal_admissions/admission_charts.dart'
    show AdmissionImprovementBar;
import '../internal_grades/grade_pages.dart'
    show internalCapabilitiesProvider, internalGradeRepositoryProvider;
import '../internal_grades/internal_grades.dart' show GradeCourse;
import '../lab/manual_score/manual_score_models.dart';
import '../lab/manual_score/manual_score_controller.dart'
    show manualScoreControllerProvider;
import '../lab/mock_results_panel.dart'
    show mockResultRepositoryProvider, MockResultDetailPage;
import '../study/scoring/mock_result_history.dart';
part 'preparation.dart';
part 'catalog.dart';
part 'goal.dart';
part 'score.dart';
part 'progress.dart';
part 'score_result.dart';
part 'score_inputs.dart';

typedef Json = Map<String, dynamic>;
typedef AdmissionsRpc = Future<Object?> Function(String name, Json args);
List<Json> rows(Object? value) => (value as List? ?? const []).cast<Json>();
List<String> names(Object? value) =>
    (value as List? ?? const []).cast<String>();
String join(Iterable<Object?> values) =>
    values.where((v) => v != null && '$v'.trim().isNotEmpty).join(' · ');
final ownerProvider = Provider<String?>(
  (ref) => ref.watch(authStateProvider).asData?.value.userId,
);
final admissionsRpcProvider = Provider<AdmissionsRpc>((ref) {
  final client = ref.watch(supabaseClientProvider);
  final owner = ref.watch(ownerProvider);
  return (name, args) async {
    if (client == null) throw const BackendUnavailable('admissions');
    final personal =
        name == 'progress' ||
        name == 'score' ||
        name == 'my_overview' ||
        name.startsWith('goal_');
    void check() {
      if (personal && (owner == null || owner != client.auth.currentUser?.id)) {
        throw const SignedOutException();
      }
    }

    check();
    final result = await client.rpc<Object?>('admissions_$name', params: args);
    check();
    return result;
  };
});

final admissionsOverviewProvider = FutureProvider.autoDispose<Json>((
  ref,
) async {
  if (ref.watch(ownerProvider) == null) return {};
  return await ref.watch(admissionsRpcProvider)('my_overview', {}) as Json;
}, retry: (_, _) => null);

final _public = FutureProvider.autoDispose.family<Object?, (String, String)>(
  (ref, key) =>
      ref.watch(admissionsRpcProvider)(key.$1, jsonDecode(key.$2) as Json),
  retry: (_, _) => null,
);
Widget readPublic(
  WidgetRef ref,
  String name,
  Json args,
  Widget Function(Object?) build,
) {
  final p = _public((name, jsonEncode(args)));
  return ref
      .watch(p)
      .when(
        data: build,
        loading: () => const LinearProgressIndicator(),
        error: (_, _) => retry(() => ref.invalidate(p)),
      );
}

Widget retry(VoidCallback action, [String? source]) => TextButton.icon(
  onPressed: action,
  icon: const Icon(Icons.refresh),
  label: Text(
    source == null ? '불러오지 못했어요. 다시 시도' : '$source 기록을 불러오지 못했어요. 다시 시도',
  ),
);
Widget stack(List<Widget> children) =>
    Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children);
Widget card(List<Widget> children) => Padding(
  padding: const EdgeInsets.only(bottom: 12),
  child: LsCard(child: stack(children)),
);
Widget group(List<Widget> actions) => Wrap(
  spacing: 8,
  runSpacing: 4,
  crossAxisAlignment: WrapCrossAlignment.center,
  children: actions,
);
Widget choices(List<String> labels, int index, ValueChanged<int> change) =>
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: group([
        for (final (i, label) in labels.indexed)
          ChoiceChip(
            label: Text(label),
            selected: i == index,
            showCheckmark: true,
            selectedColor: AppTokens.primarySoft,
            labelStyle: AppTokens.secondary.copyWith(
              fontFamily: 'Pretendard',
              color: i == index ? AppTokens.primaryInk : AppTokens.textPrimary,
              fontWeight: FontWeight.w600,
            ),
            onSelected: (_) => change(i),
          ),
      ]),
    );
Widget yearPicker(int value, ValueChanged<int> change) =>
    DropdownButtonFormField<int>(
      key: ValueKey(value),
      initialValue: value,
      isExpanded: true,
      decoration: const InputDecoration(labelText: '대입학년도'),
      items: [
        for (int i = 2023; i <= koreanCalendarDay(DateTime.now()).year + 5; i++)
          DropdownMenuItem(value: i, child: Text('$i학년도')),
      ],
      onChanged: (v) {
        if (v != null && v != value) change(v);
      },
    );
Widget link(Object? url, String text) =>
    ExternalLinkButton(uri: Uri.tryParse('$url'), label: text);
Widget login(BuildContext context) => TextButton(
  onPressed: () => context.push('/auth'),
  child: const Text('로그인하고 나의 입시 관리하기'),
);
void refresh(WidgetRef ref) {
  ref.invalidate(admissionsOverviewProvider);
  ref.invalidate(interestedUniversitiesProvider);
  ref.invalidate(applicationsProvider);
  ref.invalidate(dayEventsProvider);
}

Future<void> openPage(BuildContext context, WidgetRef ref, Widget page) async {
  await Navigator.of(context)
      .push<void>(MaterialPageRoute(builder: (_) => page));
  if (context.mounted) refresh(ref);
}

String deadline(Object? date) {
  final day = DateTime.tryParse('$date');
  return day == null
      ? ''
      : DayTarget(date: day, label: '입시').description(DateTime.now());
}

String unitLabel(Json row) =>
    row['unit'] as String? ??
    (row['manual_unit'] != null
        ? '${row['manual_unit']} · 이름으로 등록'
        : row['intended_division'] as String? ?? '학과 미정');

class AdmissionsPage extends ConsumerWidget {
  const AdmissionsPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) =>
      _Dashboard(key: ValueKey(ref.watch(ownerProvider)));
}

class _Dashboard extends ConsumerStatefulWidget {
  const _Dashboard({super.key});
  @override
  ConsumerState<_Dashboard> createState() => _DashboardState();
}

class _DashboardState extends ConsumerState<_Dashboard> {
  int tab = 0, filter = 0;
  int? selectedYear;
  bool all = false, manage = false;
  late final AppLifecycleListener lifecycle;
  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        if (mounted) {
          refresh(ref);
          ref.invalidate(_public);
        }
      },
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  void pick(int i) => setState(() {
    tab = i;
    manage = false;
    filter = 0;
  });
  void showList(int i) => setState(() {
    manage = true;
    filter = i;
  });
  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final now = koreanCalendarDay(DateTime.now());
    final grade = profile?.academicStatus == 'student'
        ? profile?.gradeLevel
        : null;
    final year =
        selectedYear ??
        (now.year - (now.month < 3 ? 1 : 0) + 4 - (grade ?? 3).clamp(1, 3));
    final overview = ref.watch(admissionsOverviewProvider);
    final data = overview.asData?.value ?? <String, dynamic>{};
    final logged = ref.watch(ownerProvider) != null;
    final chips = ChipTheme.of(context);
    final label = (chips.labelStyle ?? AppTokens.secondary).copyWith(
      fontFamily: 'Pretendard',
      fontWeight: FontWeight.w600,
    );
    return ChipTheme(
      data: chips.copyWith(labelStyle: label, secondaryLabelStyle: label),
      child: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async {
            refresh(ref);
            ref.invalidate(_public);
            try {
              await ref.read(admissionsOverviewProvider.future);
            } catch (_) {
              /* Rendered by provider. */
            }
          },
          child: ListView(
            key: ValueKey((tab, manage)),
            padding: const EdgeInsets.all(16),
            physics: const AlwaysScrollableScrollPhysics(),
            children: [
              yearPicker(year, (y) => setState(() => selectedYear = y)),
              choices(['나의 입시', '대학 검색', '입시 일정'], tab, pick),
              if (overview.isLoading) const LinearProgressIndicator(),
              if (overview.hasError)
                retry(() => ref.invalidate(admissionsOverviewProvider)),
              if (tab == 1)
                _Search(year: year)
              else if (tab == 2) ...[
                choices(
                  ['내 대학 일정', '전체 대학 일정'],
                  all ? 1 : 0,
                  (v) => setState(() => all = v == 1),
                ),
                if (!logged && !all) login(context),
                const SectionHeader('공식 일정'),
                _Schedule(year: year, all: all, overview: data),
                const SectionHeader('개인 일정 · D-Day'),
                const DayTargetCard(),
              ] else if (!logged) ...[
                const SectionHeader('대학과 학과를 탐색해 보세요'),
                FilledButton(
                  onPressed: () => pick(1),
                  child: const Text('대학 검색'),
                ),
                login(context),
                const SectionHeader('다가오는 입시 일정'),
                _Schedule(year: year, all: true, overview: data, brief: true),
              ] else if (overview.hasValue)
                ...dashboard(data, year),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> dashboard(Json data, int year) {
    final goals = rows(data['goals']),
        interests = rows(data['interests']),
        apps = rows(data['applications']),
        internal = rows(data['internal']);
    final units = goals
        .where((g) => g['unit_id'] != null || g['manual_unit'] != null)
        .length;
    final colleges = goals.map((g) => g['university_id']).toSet().length;
    if (manage) {
      final visible = [
        if (filter == 0 || filter == 1)
          for (final r in interests) _Entry(row: r, label: '관심', year: year),
        if (filter == 0 || filter == 2) ...[
          for (final r in goals) _Entry(row: r, label: '목표', year: year),
          for (final r in internal) _Entry(row: r, label: '내신 목표', year: year),
        ],
        if (filter == 0 || filter == 3)
          for (final r in apps) _Entry(row: r, label: '지원', year: year),
      ];
      return [
        LsListRow(
          title: '나의 입시 요약으로',
          onTap: () => pick(0),
          icon: Icons.arrow_back,
        ),
        choices(['전체', '관심', '목표', '지원'], filter, showList),
        if (visible.isEmpty) const EmptyState('아직 이 목록에 등록된 대학이 없어요.'),
        ...visible,
        if (filter == 3 || filter == 0) const ApplicationsEntry(),
        FilledButton(
          onPressed: () => pick(1),
          child: const Text('대학 찾고 목표 추가'),
        ),
      ];
    }
    return [
      const SectionHeader('나의 입시 · 전체 학년도', topPadding: 8),
      group([
        QuickFilterChip('관심 ${interests.length}개교', onTap: () => showList(1)),
        QuickFilterChip(
          '목표 $colleges개교 · $units개 모집단위',
          onTap: () => showList(2),
        ),
        QuickFilterChip('지원 ${apps.length}건', onTap: () => showList(3)),
      ]),
      LsListRow(
        title: '나의 목표',
        subtitle: '가까운 일정순 · 전체 보기',
        onTap: () => showList(0),
      ),
      if (admissionsScoreEnabled) const AdmissionScoreButton(),
      if (goals.isEmpty) const EmptyState('대학만 먼저 등록하고 학과는 나중에 정해도 돼요.'),
      if (const bool.fromEnvironment('APP96_QA') && goals.isNotEmpty)
        _GoalComparison(goals, key: ValueKey(ref.watch(ownerProvider))),
      if (admissionsScoreEnabled && goals.isNotEmpty) const AdmissionRecent(),
      for (final g in goals.take(3))
        _Entry(row: g, label: '목표', year: year, brief: true),
      FilledButton.icon(
        onPressed: () => pick(1),
        icon: const Icon(Icons.add),
        label: const Text('목표 대학 추가'),
      ),
      const SectionHeader('다가오는 입시 일정'),
      _Schedule(year: year, all: false, overview: data, brief: true),
      TextButton(onPressed: () => pick(2), child: const Text('입시 일정 전체 보기')),
      const SectionHeader('최근 입시 정보 변경'),
      if (rows(data['changes']).isEmpty) const EmptyState('확인된 변경 소식이 없어요.'),
      for (final c in rows(data['changes']))
        link(c['url'], join([c['name'], c['title'], c['checked_on']])),
    ];
  }
}

class _Entry extends ConsumerWidget {
  const _Entry({
    required this.row,
    required this.label,
    required this.year,
    this.brief = false,
  });
  final Json row;
  final String label;
  final int year;
  final bool brief;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final r = row, goal = label == '목표', application = label == '지원';
    final y = (r['year'] ?? r['admission_year'] ?? year) as int;
    final owner = ref.watch(ownerProvider);
    final profile = ref.watch(currentProfileProvider).asData?.value;
    final tracks = goal ? names(r['tracks']) : <String>[];
    final phases = names(r['track_phases']);
    final status = application
        ? ref
              .watch(applicationsProvider)
              .asData
              ?.value
              .where((a) => a.id == r['id'])
              .firstOrNull
              ?.status
        : null;
    final internal = r['catalog'] as Json?;
    return card([
      Text(
        join([
          label,
          status,
          if (goal || application) '$y학년도',
          r['campus'],
          deadline(r['next_date']),
        ]),
        style: const TextStyle(color: AppTokens.primaryInk),
      ),
      _Heading(row: r),
      Text(
        join([
          internal?['unit'] ?? unitLabel(r),
          internal?['campus'],
          ...tracks,
          r['admission_name'],
        ]),
      ),
      group([
        if (r['university_id'] != null)
          TextButton(
            onPressed: () => openDetails(context, ref, r, y),
            child: const Text('입시 정보'),
          ),
        if (goal && admissionsScoreEnabled && r['university_id'] != null)
          AdmissionScoreButton(scope: r),
        if (goal)
          TextButton(
            onPressed: () => editGoal(context, ref, r, y, editing: true),
            child: const Text('목표 편집'),
          ),
        if (label == '관심') ...[
          _Star(row: r),
          TextButton(
            onPressed: () => editGoal(context, ref, r, y),
            child: const Text('목표 추가'),
          ),
        ],
        if (application)
          TextButton(
            onPressed: () => openPage(context, ref, const ApplicationsPage()),
            child: const Text('지원 결과 관리'),
          ),
        if (!brief &&
            goal &&
            owner != null &&
            profile?.id == owner &&
            canManageApplications(profile))
          TextButton(
            onPressed: () => openPage(
              context,
              ref,
              ApplicationEditor(
                prefill: (
                  owner: owner,
                  university: University(
                    id: r['university_id'] as String,
                    name: r['name'] as String,
                  ),
                  year: y,
                  division: join([r['campus'], r['unit'] ?? r['manual_unit']]),
                  track: tracks.length == 1 ? tracks.first : '',
                  phase: phases.length == 1 && phases.first == '정시'
                      ? '정시'
                      : '수시',
                ),
              ),
            ),
            child: const Text('실제 지원 기록'),
          ),
      ]),
    ]);
  }
}

class _Schedule extends ConsumerWidget {
  const _Schedule({
    required this.year,
    required this.all,
    required this.overview,
    this.brief = false,
    this.university,
  });
  final int year;
  final bool all, brief;
  final Json overview;
  final String? university;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mine = {
      for (final key in ['interests', 'goals', 'applications', 'internal'])
        for (final item in rows(overview[key]))
          if ((item['year'] ?? item['admission_year'] ?? year) == year)
            item['university_id'],
    };
    final personal = ref.watch(dayEventsProvider);
    final hidden = personal.hasValue
        ? ref
              .read(dayEventsProvider.notifier)
              .admissionEvents
              .where((e) => e.isDismissed)
              .map((e) => e.officialEventId)
              .toSet()
        : <String>{};
    return readPublic(ref, 'calendar', {'p_year': year}, (value) {
      final events = rows(value).where(
        (r) =>
            (university == null || r['university_id'] == university) &&
            (all ||
                r['university_id'] != null &&
                    mine.contains(r['university_id']) &&
                    !hidden.contains(r['id'])) &&
            (!brief ||
                !DateTime.parse('${r['event_date']}T00:00:00Z')
                    .isBefore(koreanCalendarDay(DateTime.now()))),
      );
      return stack([
        if (events.any((e) => e['scope'] == 'common'))
          const Text('대교협 공통 기준은 개별 대학 일정과 다를 수 있어요. 지원 대학의 공식 일정을 확인하세요.'),
        if (events.isEmpty) const EmptyState('공개된 일정이 없어요. 다른 학년도도 확인해 보세요.'),
        for (final e in events.take(brief ? 3 : events.length))
          card([
            Text(
              join([
                e['name'],
                e['campus'],
                e['title'],
                if (e['stage'] != null) '${e['stage']}단계',
              ]),
              style: AppTokens.sectionTitle,
            ),
            Text(
              join([
                ...names(e['admission_names']),
                ...names(e['division_names']),
              ]),
            ),
            if (e['start_date'] != null)
              Text('시작 ${join([e['start_date'], e['start_time']])}'),
            Text(
              join([
                if (e['scope'] == 'common')
                  e['event_date']
                else
                  deadline(e['event_date']),
                e['event_time'] ?? '시간 미공개',
              ]),
            ),
            if (e['source_url'] != null) link(e['source_url'], '공식 출처'),
          ]),
        if (!brief)
          TextButton(
            onPressed: () =>
                openDayManagementSheet(context, ref, DateTime.now()),
            child: const Text('D-Day 추가 · 숨김 및 복원'),
          ),
      ]);
    });
  }
}
