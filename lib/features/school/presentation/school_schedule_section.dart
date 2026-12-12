import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/supabase/supabase_providers.dart';
import '../../personal/personal_providers.dart';
import '../../meal_community/meal_profile_sheet.dart';
import '../../home/calendar_preferences.dart';
import '../../home/official_calendar_events.dart';
import '../../home/day_event_providers.dart';
import '../../home/domain/day_event.dart';
import '../../home/domain/day_target.dart' show koreanCalendarDay;
import '../domain/school_schedule.dart';
import '../school_providers.dart';
import '../school_schedule_providers.dart';

/// Monday-first calendar projection; no parallel date/event backend.
List<DateTime?> calendarMonthCells(DateTime month) {
  final first = DateTime.utc(month.year, month.month);
  final count = DateTime.utc(month.year, month.month + 1, 0).day;
  final leading = first.weekday - 1;
  final cells = <DateTime?>[
    ...List<DateTime?>.filled(leading, null),
    for (var d = 1; d <= count; d++) DateTime.utc(month.year, month.month, d),
  ];
  while (cells.length % 7 != 0) {
    cells.add(null);
  }
  return cells;
}

class SchoolScheduleSection extends ConsumerStatefulWidget {
  const SchoolScheduleSection({
    required this.expanded,
    required this.now,
    required this.onSelect,
    required this.onPin,
    super.key,
  });
  final bool expanded;
  final DateTime now;
  final ValueChanged<SchoolScheduleEvent> onSelect;
  final Future<void> Function(SchoolScheduleEvent) onPin;
  @override
  ConsumerState<SchoolScheduleSection> createState() =>
      _SchoolScheduleSectionState();
}

class _SchoolScheduleSectionState extends ConsumerState<SchoolScheduleSection> {
  late DateTime month = DateTime.utc(
    koreanCalendarDay(widget.now).year,
    koreanCalendarDay(widget.now).month,
  );
  DateTime? selected;
  bool busy = false;

  Future<void> action(Future<void> Function() op) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await op();
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('저장하지 못했어요. 다시 시도해 주세요.')));
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> setup() async {
    final owner = ref.read(authStateProvider).value?.userId;
    if (owner == null) {
      await context.push('/auth');
      return;
    }
    await action(() async {
      final profile = await ref.read(currentProfileProvider.future);
      if (!mounted || ref.read(authStateProvider).value?.userId != owner) {
        return;
      }
      await showMealProfileSetup(context, profile, requireNickname: false);
    });
  }

  String dLabel(DateTime date) {
    final days = date.difference(koreanCalendarDay(widget.now)).inDays;
    return days < 0
        ? ''
        : days == 0
        ? 'D-DAY'
        : 'D-$days';
  }

  bool matches(Map<String, dynamic> source, SchoolScheduleEvent event) =>
      source['AA_YMD'] == event.raw['AA_YMD'] &&
      source['EVENT_NM'] == event.raw['EVENT_NM'] &&
      source['ATPT_OFCDC_SC_CODE'] == event.raw['ATPT_OFCDC_SC_CODE'] &&
      source['SD_SCHUL_CODE'] == event.raw['SD_SCHUL_CODE'];
  @override
  Widget build(BuildContext context) {
    final school = ref.watch(schoolSelectionProvider);
    final profile = ref.watch(currentProfileProvider);
    final days = ref.watch(dayEventsProvider).value ?? <DayEvent>[];
    final prefs = ref.watch(calendarPreferencesProvider);
    final preferences = prefs.value ?? const CalendarPreferences();
    final visible =
        days.where((e) => !preferences.hidden.contains(e.id)).toList()
          ..sort(compareEvents);
    if (!widget.expanded) return const SizedBox.shrink();
    final years = ref.watch(calendarExplicitYearsProvider);
    final exams = selectOfficialExams(
      profile.value,
      years.value ?? {},
      widget.now,
    ).where((e) => !preferences.hidden.contains(e.id)).toList();
    final majorExams = exams
        .where((e) => e.automatic || preferences.examPins.contains(e.id))
        .toList();
    final hiddenAdmissions = ref
        .read(dayEventsProvider.notifier)
        .admissionEvents
        .where((e) => e.canRestore)
        .toList();
    final key = (
      school.value?.officeCode ?? '',
      school.value?.schoolCode ?? '',
      '${month.year}${month.month.toString().padLeft(2, '0')}',
    );
    final schedule =
        school.value != null && !school.isLoading && !school.hasError
        ? ref.watch(schoolScheduleProvider(key))
        : const AsyncData<List<SchoolScheduleEvent>>([]);
    final rows = (schedule.value ?? <SchoolScheduleEvent>[])
        .where((e) => e.appliesTo(profile.value?.gradeLevel))
        .toList();
    final today = koreanCalendarDay(widget.now);
    final cells = calendarMonthCells(month);
    final dotted = {
      ...rows.map((e) => e.date),
      ...visible.map((e) => e.date),
      ...exams.map((e) => e.date),
    };
    final selectedRows = selected == null
        ? <SchoolScheduleEvent>[]
        : rows.where((e) => e.date == selected).toList();
    final selectedPersonal = selected == null
        ? <DayEvent>[]
        : visible
              .where(
                (e) =>
                    e.date == selected &&
                    !preferences.schoolPins.containsKey(e.id),
              )
              .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            IconButton(
              tooltip: '이전 월',
              onPressed: month.year <= 2000 && month.month == 1
                  ? null
                  : () => setState(() {
                      month = DateTime.utc(month.year, month.month - 1);
                      selected = null;
                    }),
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                '${month.year}년 ${month.month}월',
                textAlign: TextAlign.center,
                style: AppTokens.cardTitle,
              ),
            ),
            IconButton(
              tooltip: '다음 월',
              onPressed: month.year >= 2099 && month.month == 12
                  ? null
                  : () => setState(() {
                      month = DateTime.utc(month.year, month.month + 1);
                      selected = null;
                    }),
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        if (school.value != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              school.value!.name,
              textAlign: TextAlign.center,
              style: AppTokens.caption,
            ),
          ),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: Center(
                  child: Text(
                    ['월', '화', '수', '목', '금', '토', '일'][i],
                    style: AppTokens.caption.copyWith(
                      color: i == 5
                          ? AppTokens.primary
                          : i == 6
                          ? Colors.red.shade700
                          : AppTokens.textSecondary,
                    ),
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        LayoutBuilder(
          builder: (context, box) {
            final height = MediaQuery.textScalerOf(context).scale(16) + 38;
            return GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 7,
                mainAxisExtent: height,
              ),
              itemCount: cells.length,
              itemBuilder: (context, index) {
                final date = cells[index];
                if (date == null) return const SizedBox.shrink();
                final isToday = date == today, isSelected = date == selected;
                return Semantics(
                  label:
                      '${date.month}월 ${date.day}일${dotted.contains(date) ? ', 일정 있음' : ''}${isToday ? ', 오늘' : ''}',
                  selected: isSelected,
                  child: InkWell(
                    key: ValueKey(
                      'calendar-day-${date.toIso8601String().substring(0, 10)}',
                    ),
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => setState(() => selected = date),
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      decoration: BoxDecoration(
                        color: isSelected ? AppTokens.primarySoft : null,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          SizedBox(
                            height: 10,
                            child: Center(
                              child: dotted.contains(date)
                                  ? Container(
                                      key: ValueKey(
                                        'calendar-dot-${date.toIso8601String().substring(0, 10)}',
                                      ),
                                      width: 4,
                                      height: 4,
                                      decoration: const BoxDecoration(
                                        color: AppTokens.primary,
                                        shape: BoxShape.circle,
                                      ),
                                    )
                                  : null,
                            ),
                          ),
                          Container(
                            key: isToday ? const Key('calendar-today') : null,
                            width:
                                MediaQuery.textScalerOf(context).scale(16) + 18,
                            height:
                                MediaQuery.textScalerOf(context).scale(16) + 18,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: isToday ? AppTokens.primary : null,
                              shape: BoxShape.circle,
                            ),
                            child: Text(
                              '${date.day}',
                              style: AppTokens.body.copyWith(
                                color: isToday
                                    ? Colors.white
                                    : date.weekday == 6
                                    ? AppTokens.primary
                                    : date.weekday == 7
                                    ? Colors.red.shade700
                                    : AppTokens.textPrimary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
        if (school.isLoading || schedule.isLoading)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(),
          )
        else if (school.hasError || schedule.hasError)
          TextButton(
            onPressed: () => school.hasError
                ? ref.invalidate(schoolSelectionProvider)
                : ref.invalidate(schoolScheduleProvider(key)),
            child: const Text('학교 일정을 불러오지 못했어요. 다시 시도'),
          )
        else if (school.value == null)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('우리 학교 학사일정을 확인해 보세요.', style: AppTokens.secondary),
                TextButton(
                  onPressed: busy ? null : setup,
                  child: const Text('학교 설정하기'),
                ),
              ],
            ),
          ),
        if (selected != null) ...[
          const SizedBox(height: 16),
          Text(
            '${selected!.month}월 ${selected!.day}일 ${['월', '화', '수', '목', '금', '토', '일'][selected!.weekday - 1]}요일',
            style: AppTokens.cardTitle,
          ),
          const SizedBox(height: 8),
          if (!schedule.isLoading &&
              !schedule.hasError &&
              selectedRows.isEmpty &&
              selectedPersonal.isEmpty &&
              !exams.any((e) => e.date == selected))
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text('등록된 일정이 없어요.', style: AppTokens.secondary),
            ),
          for (final event in selectedRows)
            Builder(
              builder: (context) {
                final pinned = days.any(
                  (d) =>
                      preferences.schoolPins[d.id] != null &&
                      matches(preferences.schoolPins[d.id]!, event),
                );
                return Row(
                  children: [
                    Expanded(
                      child: TextButton(
                        style: TextButton.styleFrom(
                          alignment: Alignment.centerLeft,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: () => widget.onSelect(event),
                        child: Text(event.name, style: AppTokens.body),
                      ),
                    ),
                    const SizedBox(width: 12),
                    TextButton(
                      onPressed:
                          busy || pinned || prefs.isLoading || prefs.hasError
                          ? null
                          : () => action(() => widget.onPin(event)),
                      child: Text(pinned ? '고정됨' : '고정'),
                    ),
                  ],
                );
              },
            ),
          for (final event in exams.where((e) => e.date == selected))
            Row(
              children: [
                Expanded(child: Text(event.title, style: AppTokens.body)),
                if (!event.automatic)
                  TextButton(
                    onPressed: busy || prefs.isLoading || prefs.hasError
                        ? null
                        : () => action(
                            () => ref
                                .read(calendarPreferencesProvider.notifier)
                                .pinExam(
                                  event.id,
                                  !preferences.examPins.contains(event.id),
                                ),
                          ),
                    child: Text(
                      preferences.examPins.contains(event.id) ? '고정 해제' : '고정',
                    ),
                  ),
              ],
            ),
          for (final event in selectedPersonal)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                event.admission?.displayTitle ?? event.label,
                style: AppTokens.body,
              ),
            ),
        ],
        const SizedBox(height: 20),
        const Divider(height: 1),
        const SizedBox(height: 16),
        Row(
          children: [
            const Expanded(child: Text('나의 주요 일정', style: AppTokens.cardTitle)),
            if (preferences.hidden.isNotEmpty || hiddenAdmissions.isNotEmpty)
              TextButton(
                onPressed: busy
                    ? null
                    : () => action(() async {
                        final owner = ref.read(authStateProvider).value?.userId;
                        for (final id in preferences.hidden) {
                          if (ref.read(authStateProvider).value?.userId !=
                              owner) {
                            return;
                          }
                          await ref
                              .read(calendarPreferencesProvider.notifier)
                              .hide(id, false);
                        }
                        for (final event in hiddenAdmissions) {
                          if (ref.read(authStateProvider).value?.userId !=
                              owner) {
                            return;
                          }
                          await ref
                              .read(dayEventsProvider.notifier)
                              .restoreAdmissionEvent(event);
                        }
                      }),
                child: const Text('숨긴 일정 표시'),
              ),
          ],
        ),
        if (prefs.hasError)
          TextButton(
            onPressed: () => ref.invalidate(calendarPreferencesProvider),
            child: const Text('표시 설정 다시 불러오기'),
          ),
        if (visible.isEmpty && majorExams.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Text('고정한 일정이 없어요.', style: AppTokens.secondary),
          ),
        for (final event in visible)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        preferences.schoolPins[event.id]?['EVENT_NM']
                                as String? ??
                            event.admission?.displayTitle ??
                            event.label,
                        style: AppTokens.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${event.date.month}.${event.date.day} · ${event.admission != null
                            ? event.admission!.associationLabel
                            : preferences.schoolPins.containsKey(event.id)
                            ? '학교 일정'
                            : '개인 D-Day'}',
                        style: AppTokens.caption,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  dLabel(event.date),
                  style: AppTokens.caption.copyWith(color: AppTokens.primary),
                ),
                PopupMenuButton<String>(
                  tooltip: '일정 표시',
                  onSelected: (value) => action(() async {
                    if (value == 'unpin') {
                      final owner = ref.read(authStateProvider).value?.userId;
                      final deleted = await ref
                          .read(dayEventsProvider.notifier)
                          .deleteEvent(event.id!);
                      if (!deleted ||
                          !mounted ||
                          ref.read(authStateProvider).value?.userId != owner) {
                        return;
                      }
                      await ref
                          .read(calendarPreferencesProvider.notifier)
                          .pin(event.id!, null);
                    } else if (event.admission != null) {
                      await ref
                          .read(dayEventsProvider.notifier)
                          .deleteEvent(event.id!);
                    } else {
                      await ref
                          .read(calendarPreferencesProvider.notifier)
                          .hide(event.id!, true);
                    }
                  }),
                  itemBuilder: (_) => [
                    if (preferences.schoolPins.containsKey(event.id))
                      const PopupMenuItem(value: 'unpin', child: Text('고정 해제')),
                    const PopupMenuItem(value: 'hide', child: Text('숨김')),
                  ],
                ),
              ],
            ),
          ),
        for (final event in majorExams)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        event.title,
                        style: AppTokens.body.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${event.date.month}.${event.date.day} · ${event.confirmed ? '확정' : '예정'}',
                        style: AppTokens.caption,
                      ),
                    ],
                  ),
                ),
                Text(
                  dLabel(event.date),
                  style: AppTokens.caption.copyWith(color: AppTokens.primary),
                ),
                PopupMenuButton<String>(
                  tooltip: '일정 표시',
                  onSelected: (value) => action(
                    () => value == 'unpin'
                        ? ref
                              .read(calendarPreferencesProvider.notifier)
                              .pinExam(event.id, false)
                        : ref
                              .read(calendarPreferencesProvider.notifier)
                              .hide(event.id, true),
                  ),
                  itemBuilder: (_) => [
                    if (!event.automatic)
                      const PopupMenuItem(value: 'unpin', child: Text('고정 해제')),
                    const PopupMenuItem(value: 'hide', child: Text('숨김')),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
