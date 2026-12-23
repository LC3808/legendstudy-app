import 'package:flutter/material.dart';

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
          '최근 28일 · 공부 기록 $active일',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        if (study.streak case final int count)
          Text(
            '연속 $count일${count == 30 ? ' 이상' : ''} · ${totals.last > 0 ? '오늘' : '어제'}까지',
          ),
        if (evidence.last.value case final int percent)
          Text('계획 대비 실행 $percent% · ${study.planned.length}회'),
        ExpansionTile(
          tilePadding: EdgeInsets.zero,
          title: const Text('공부시간과 계획 근거'),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final item in study.subjects.entries)
              Text('${item.key} · ${studyDuration(item.value)}'),
            if (study.planned.isEmpty)
              const Text('계획 시간이 저장된 기록이 없어요.')
            else ...[
              Text(
                '계획 ${studyDuration(study.planMs!)} · 실행 ${studyDuration(study.executedMs!)}',
              ),
              const Text(
                '완료일 기준으로 계획이 있는 회차만 비교해요. 실행 시간은 회차 전체에서 휴식과 겹침을 제외해요.',
              ),
              for (final r in study.planned)
                Text(
                  '${r.title ?? r.subject ?? "공부 기록"} · 계획 ${studyDuration(r.plannedSeconds! * 1000)} · 활동 ${studyDuration(r.activeMs)}',
                ),
            ],
            Text(
              '최근 28일 · 한국 시간 · 합산 대상 완료 기록 ${study.records.length}건 · ${StudyExecution.rule}',
            ),
            const Text(
              '연속일은 최대 30일까지 확인해요. 기록 없는 날에는 학습 여부를 알 수 없어요. 아래 날짜를 선택해 회차를 확인하세요.',
            ),
          ],
        ),
        const Text('완료된 기록 기준 · 한국 시간 · 색이 진할수록 긴 시간'),
        TextButton(
          onPressed: () => setState(() => table = !table),
          child: Text(table ? '달력 보기' : '날짜별 표 보기'),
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
          LayoutBuilder(
            builder: (context, c) {
              final small =
                  c.maxWidth < 336 ||
                  MediaQuery.textScalerOf(context).scale(14) > 18;
              return Wrap(
                children: [
                  for (int i = 0; i < 28; i++)
                    SizedBox(
                      width: small ? c.maxWidth / 4 : c.maxWidth / 7,
                      child: Semantics(
                        selected: index == i,
                        label: '${date(i)} ${value(i)}',
                        child: TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            padding: EdgeInsets.zero,
                            foregroundColor: const Color(0xff17233b),
                            backgroundColor: totals[i] == 0
                                ? null
                                : Color.lerp(
                                    const Color(0xffeff6ff),
                                    const Color(0xff93c5fd),
                                    totals[i] / peak,
                                  ),
                            side: index == i
                                ? const BorderSide(
                                    color: Color(0xff2563eb),
                                    width: 2,
                                  )
                                : null,
                          ),
                          onPressed: () => setState(() => selected = days[i]),
                          child: Text(
                            '${days[i].day}${totals[i] > 0 ? "•" : ""}',
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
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
