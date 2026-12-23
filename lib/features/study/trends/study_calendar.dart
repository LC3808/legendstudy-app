import 'package:flutter/material.dart';

import '../domain/study_models.dart';
import 'study_trends.dart';

/// Completed activity only. An empty bucket has no observation.
class StudyCalendar extends StatefulWidget {
  const StudyCalendar(this.records, this.day, {super.key});
  final List<StudyRecord> records;
  final DateTime day;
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
    final totals = studyBuckets(widget.records, bounds);
    final peak = totals.fold<int>(0, (a, b) => a > b ? a : b);
    final active = totals.where((t) => t > 0).length;
    final index = days.contains(selected) ? days.indexOf(selected!) : 27;
    final (start, end) = bounds[index];
    final subjects = studySubjectTotals(widget.records, start, end);
    final sessions = {
      for (final r in widget.records)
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
        Text('완료된 기록 기준 · 한국 시간 · 색이 진할수록 긴 시간'),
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
