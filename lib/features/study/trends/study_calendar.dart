import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../domain/study_models.dart';
import 'study_trends.dart';
import 'study_execution.dart';

/// Completed activity only. An empty bucket has no observation.
class StudyCalendar extends StatefulWidget {
  const StudyCalendar(this.records, this.day, {super.key, this.asOf});
  final List<StudyRecord> records;
  final DateTime day;
  final int? asOf;
  @override
  State<StudyCalendar> createState() => _CalendarState();
}

class _CalendarState extends State<StudyCalendar> {
  DateTime? selected;
  bool table = false;
  @override
  Widget build(BuildContext context) {
    final days = [
      for (int i = 27; i >= 0; i--) widget.day.subtract(Duration(days: i)),
    ];
    final bounds = [
      for (final d in days) (dayStartMs(d), dayStartMs(d) + 86400000),
    ];
    final study = StudyExecution.from(
      widget.records,
      widget.asOf ?? dayStartMs(widget.day) + 86400000 - 1,
    );
    final totals = study.days;
    final peak = totals.fold<int>(0, (a, b) => a > b ? a : b);
    final evidence = study.evidence;
    final active =
        evidence.firstWhere((e) => e.metric == 'S2').value ?? study.activeDays;
    final index = days.contains(selected) ? days.indexOf(selected!) : 27;
    final (start, end) = bounds[index];
    final subjects = studySubjectTotals(study.records, start, end);
    final sessions = {
      for (final r in study.records)
        if ((r.mode != 'mock_exam' || r.includeInStudyTotal) &&
            r.segments.any(
              (s) => r.startedMs + s.start < end && r.startedMs + s.end > start,
            ))
          r.id: r,
    }.values;
    String date(int i) => '${days[i].month}/${days[i].day}';
    String value(int i) => totals[i] > 0 ? studyDuration(totals[i]) : '기록 없음';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '최근 28일 중 공부한 날 $active일',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (study.streak case final int count)
          Text(
            '연속 공부일 $count일${count == 30 ? ' 이상' : ''} · ${totals.last > 0 ? '오늘' : '어제'}까지',
          ),
        if (evidence.last.value case final int percent) ...[
          const SizedBox(height: 12),
          Text(
            '학습 계획 달성률 $percent% · ${study.planned.length}회',
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: (percent / 100).clamp(0.0, 1.0),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
            semanticsLabel: '학습 계획 달성률',
            semanticsValue: '$percent%',
          ),
          const SizedBox(height: 6),
          Text(
            '계획 ${studyDuration(study.planMs!)} · 실행 ${studyDuration(study.executedMs!)}',
          ),
        ],
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('과목별 공부시간과 계획'),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in study.subjects.entries)
              Text('${item.key} · ${studyDuration(item.value)}'),
            if (study.planned.isEmpty)
              const Text('계획 시간이 저장된 기록이 없어요.')
            else ...[
              const Text('완료일 기준으로 계획이 있는 회차만 비교해요.'),
              for (final r in study.planned)
                Text(
                  '${r.title ?? r.subject ?? "공부 기록"} · 계획 ${studyDuration(r.plannedSeconds! * 1000)} · 활동 ${studyDuration(r.activeMs)}',
                ),
            ],
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('분석 기준과 대상'),
              children: [
                Text('최근 28일 · 한국 시간 · 완료된 공부 기록 ${study.records.length}건'),
                const Text(
                  '실행 시간은 회차 전체에서 휴식과 겹침을 제외해요. 연속 공부일은 최대 30일까지 확인해요. 기록이 없는 날의 공부 여부는 알 수 없어요.',
                ),
              ],
            ),
          ],
        ),
        const Text('공부한 날은 •로 표시해요. 날짜를 눌러 기록을 확인하세요.'),
        OutlinedButton.icon(
          icon: Icon(table ? Icons.calendar_month : Icons.table_rows_outlined),
          onPressed: () => setState(() => table = !table),
          label: Text(table ? '달력 보기' : '날짜별 표 보기'),
        ),
        if (table)
          for (int i = 0; i < 28; i++)
            ListTile(
              contentPadding: EdgeInsets.zero,
              selected: i == index,
              title: Text('${date(i)} · ${value(i)}'),
              onTap: () => setState(() {
                selected = days[i];
                table = false;
              }),
            )
        else
          Table(
            defaultVerticalAlignment: TableCellVerticalAlignment.middle,
            children: [
              TableRow(
                children: [
                  for (final weekday in const [
                    '월',
                    '화',
                    '수',
                    '목',
                    '금',
                    '토',
                    '일',
                  ])
                    Center(child: Text(weekday, style: AppTokens.secondary)),
                ],
              ),
              for (
                int row = 1 - days.first.weekday;
                row < days.length;
                row += 7
              )
                TableRow(
                  children: [
                    for (int i = row; i < row + 7; i++)
                      if (i < 0 || i >= days.length)
                        const SizedBox.shrink()
                      else
                        Semantics(
                          selected: index == i,
                          label: '${date(i)} ${value(i)}',
                          child: TextButton(
                            style: TextButton.styleFrom(
                              minimumSize: const Size(48, 48),
                              padding: EdgeInsets.zero,
                              foregroundColor: AppTokens.analysisActual,
                              backgroundColor: totals[i] == 0
                                  ? null
                                  : Color.lerp(
                                      AppTokens.primarySoft,
                                      AppTokens.primary.withValues(alpha: .25),
                                      totals[i] / peak,
                                    ),
                              side: index == i
                                  ? const BorderSide(
                                      color: AppTokens.analysisSelected,
                                      width: 2,
                                    )
                                  : null,
                            ),
                            onPressed: () => setState(() => selected = days[i]),
                            child: ExcludeSemantics(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${days[i].day}${totals[i] > 0 ? "•" : ""}',
                                ),
                              ),
                            ),
                          ),
                        ),
                  ],
                ),
            ],
          ),
        const Divider(),
        Semantics(
          liveRegion: true,
          child: Text('${date(index)} · ${value(index)}'),
        ),
        for (final item in subjects.entries)
          Text('${item.key} · ${studyDuration(item.value)}'),
        for (final r in sessions)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(r.title ?? r.subject ?? '공부 기록'),
            children: [
              Text(
                '선택일 활동 ${studyDuration(studyBuckets([r], [bounds[index]]).single)}',
              ),
              if ((r.plannedSeconds ?? 0) > 0)
                Text(
                  '전체 회차 계획 ${studyDuration(r.plannedSeconds! * 1000)} · 실행 ${studyDuration(r.activeMs)}',
                ),
            ],
          ),
        if (sessions.length > 1) const Text('겹치는 시간은 하루 합계에 한 번만 포함해요.'),
      ],
    );
  }
}
