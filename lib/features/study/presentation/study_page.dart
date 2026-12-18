import '../trends/study_goals.dart';
import '../../wrong_notes/wrong_note_host.dart';
import '../../learning/learning_widgets.dart';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../trends/study_bar_chart.dart';
import '../trends/study_trends.dart';

import 'mock_exam_panel.dart';
import 'pause_resume_button.dart';
import '../scoring/scoring_pages.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../study_providers.dart';
import '../focus/focus_ui.dart';
import '../application/study_controller.dart';
import '../domain/study_models.dart';

class StudyPage extends ConsumerWidget {
  const StudyPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final study = ref.watch(studyControllerProvider);
    final focus = ref.watch(studyFocusProvider);
    final generation = study.viewGeneration;
    return ListenableBuilder(
      listenable: focus,
      builder: (context, _) => ShellPage(
        children: [
          const AppHeader(title: '학습'),

          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Row(
              children: [
                for (final entry in [(false, '공부 타이머'), (true, '모의고사')]) ...[
                  if (entry.$1) const SizedBox(width: 8),
                  Expanded(
                    child: Semantics(
                      selected: study.mockSelected == entry.$1,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 12,
                          ),
                          side: BorderSide(
                            color: study.mockSelected == entry.$1
                                ? AppTokens.primary
                                : AppTokens.cardBorder,
                            width: 1,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          backgroundColor: study.mockSelected == entry.$1
                              ? AppTokens.primarySoft
                              : null,
                        ),
                        onPressed: () => study.selectMock(entry.$1),
                        child: Text(
                          entry.$2,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontWeight: study.mockSelected == entry.$1
                                ? FontWeight.w700
                                : FontWeight.w400,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: AppTokens.space12),
          if (!study.mockSelected) ...[
            const ConfirmedStudySummary(),
            if (study.ready) _TimerGoals(study),
            const SizedBox(height: 12),
          ],
          if (study.mockSelected) const WrongNoteEntry(label: '누적 오답 및 복습'),
          if (study.mockSelected)
            MockExamPanel(
              key: ValueKey(study.viewGeneration),
              study: study,
              notifications: ref.watch(mockNotificationProvider),
              startBusy: focus.busy,
              start: () => focus.start(
                startTimer: () async {
                  if (context.mounted && study.viewGeneration == generation) {
                    await study.startMock();
                  }
                },
                currentSession: () => study.focusSession,
                choose: (capability) => chooseStudyFocus(context, capability),
              ),
            )
          else
            LsCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  StudyTimerDisplay(study: study),
                  if (study.draft == null)
                    DropdownButton<String>(
                      isExpanded: true,
                      value: study.selectedStudySubject ?? '미분류',
                      items: [
                        for (final subject in ['미분류', ...studySubjects])
                          DropdownMenuItem(
                            value: subject,
                            child: Text('과목: $subject'),
                          ),
                      ],
                      onChanged: study.ready && !study.busy && !focus.busy
                          ? (value) => study.selectStudySubject(
                              value == '미분류' ? null : value,
                            )
                          : null,
                    )
                  else
                    Text(
                      '과목: ${study.draft!.mock?.subject ?? study.draft!.studySubject ?? '미분류'}',
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      study.summary,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppTokens.textSecondary),
                    ),
                  ),
                  StudyTimerControls(
                    study: study,
                    startBusy: focus.busy,
                    startAction: () => focus.start(
                      startTimer: study.start,
                      currentSession: () => study.draft?.id,
                      choose: (capability) =>
                          chooseStudyFocus(context, capability),
                    ),
                  ),
                ],
              ),
            ),
          Align(
            alignment: Alignment.centerRight,
            child: TextButton(
              onPressed: focus.busy
                  ? null
                  : () => showStudyFocusSettings(context, focus),
              child: const Text('집중 설정'),
            ),
          ),
          if (focus.message != null)
            Semantics(liveRegion: true, child: Text(focus.message!)),
          if (study.message != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Semantics(liveRegion: true, child: Text(study.message!)),
            ),
          if (!study.mockSelected && study.lastCompletedMs > 0)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text('${studyDuration(study.lastCompletedMs)} 공부했어요'),
            ),
          if (study.storageLabel.isNotEmpty &&
              study.savePhase != SavePhase.saved &&
              study.savePhase != SavePhase.local)
            Semantics(
              liveRegion: true,
              child: Text(
                study.storageLabel,
                style: const TextStyle(color: AppTokens.textSecondary),
              ),
            ),
          if (study.savePhase == SavePhase.pendingSync ||
              study.historyError ||
              study.historyLimit)
            TextButton(
              onPressed: () => study.sync(),
              child: const Text('기록 다시 확인'),
            ),
          if (study.mockSelected) ScoringHistory(study: study),
          if (!study.mockSelected) ...[
            const SectionHeader('최근 7일'),
            LsCard(child: StudyWeekSummary(study: study)),
            const LearningHomeExtras(),
          ],
        ],
      ),
    );
  }
}

class StudyTimerDisplay extends StatelessWidget {
  const StudyTimerDisplay({super.key, required this.study});
  final StudyController study;
  @override
  Widget build(BuildContext context) {
    final phase = study.phase;
    final label = switch (phase) {
      TimerPhase.running => '공부 중',
      TimerPhase.paused => '일시정지',
      TimerPhase.ending => '기록 종료 중',
      TimerPhase.recoveryRequired => '복원 확인 필요',
      TimerPhase.idle => '대기 상태',
    };
    final minutes = study.elapsedMs ~/ 60000;
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 16),
        padding: const EdgeInsets.all(16),
        constraints: const BoxConstraints(maxWidth: 256),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppTokens.primarySoft,
          border: Border.all(
            color: phase == TimerPhase.running
                ? AppTokens.primary
                : AppTokens.cardBorder,
            width: 3,
          ),
        ),
        child: AspectRatio(
          aspectRatio: 1,
          child: Center(
            child: Semantics(
              label: phase == TimerPhase.idle
                  ? '공부 타이머, 대기 상태, 0시간 0분 0초'
                  : '공부 타이머, $label, ${minutes ~/ 60}시간 ${minutes % 60}분',
              child: ExcludeSemantics(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.timer_outlined,
                      color: AppTokens.primary,
                      size: 24,
                    ),
                    LayoutBuilder(
                      builder: (context, box) {
                        final scale = MediaQuery.textScalerOf(context).scale(1);
                        final size = (box.maxWidth / (4.9 * scale)).clamp(
                          24.0,
                          48.0,
                        );
                        return Padding(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          child: Text(
                            timerDigits(study.elapsedMs),
                            key: const Key('study-clock'),
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: size,
                              fontWeight: FontWeight.w700,
                              color: AppTokens.textPrimary,
                              fontFeatures: const [
                                FontFeature.tabularFigures(),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
                    Text(
                      label,
                      style: const TextStyle(color: AppTokens.textSecondary),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class StudyTimerControls extends StatelessWidget {
  const StudyTimerControls({
    super.key,
    required this.study,
    this.startAction,
    this.startBusy = false,
  });
  final VoidCallback? startAction;
  final bool startBusy;
  final StudyController study;
  @override
  Widget build(BuildContext context) {
    if (study.recovery) {
      return Column(
        children: [
          const Text('중단된 동안의 시간을 확인할 수 없어요. 마지막 확인 기록만 보존할까요?'),
          TextButton(
            onPressed: study.busy ? null : () => study.recover(keep: true),
            child: const Text('확인된 기록 보존'),
          ),
          TextButton(
            onPressed: study.busy ? null : () => study.recover(keep: false),
            child: const Text('기록 취소'),
          ),
        ],
      );
    }
    if (!study.ready) {
      return TextButton(
        onPressed: study.message == null ? null : study.retryLocal,
        child: Text(
          study.message == null ? '기기 기록을 확인하는 중이에요.' : '기기 기록 다시 확인',
        ),
      );
    }
    final allowed = (study.authReady || study.draft != null) && !study.busy;
    final buttons = study.draft == null
        ? <Widget>[
            FilledButton(
              onPressed: allowed && !startBusy
                  ? startAction ?? () => study.start()
                  : null,
              child: const Text('공부 시작'),
            ),
          ]
        : <Widget>[
            PauseResumeButton(
              running: study.draft!.phase == TimerPhase.running,
              onPressed: !allowed
                  ? null
                  : study.draft!.phase == TimerPhase.running
                  ? () => study.pause()
                  : study.canResume
                  ? () => study.resume()
                  : null,
            ),
            OutlinedButton(
              onPressed: allowed ? () => study.end() : null,
              child: const Text('종료'),
            ),
          ];
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, box) {
            if (box.maxWidth < 340 ||
                MediaQuery.textScalerOf(context).scale(14) >= 21) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < buttons.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    buttons[i],
                  ],
                ],
              );
            }
            return Row(
              children: [
                for (var i = 0; i < buttons.length; i++) ...[
                  if (i > 0) const SizedBox(width: 12),
                  Expanded(child: buttons[i]),
                ],
              ],
            );
          },
        ),
        if (study.draft?.phase == TimerPhase.paused && !study.canResume)
          const Text('이번 기록을 종료한 뒤 새 공부를 시작해 주세요.'),
      ],
    );
  }
}

class StudyWeekSummary extends StatelessWidget {
  const StudyWeekSummary({super.key, required this.study});
  final StudyController study;
  @override
  Widget build(BuildContext context) {
    if (!study.summaryComplete) return const Text('전체 기록 확인 후 일주일 합계를 표시해요.');
    final dates = trendDates(TrendPeriod.daily, koreanDay(study.nowMs));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StudyBarChart(
          dailyDetails: true,
          labels: trendLabels(TrendPeriod.daily, dates),
          descriptions: dates
              .map((d) => '${d.year}.${d.month}.${d.day}')
              .toList(),
          totals: study.week,
        ),
        if (study.week.every((n) => n == 0)) const Text('아직 공부 기록이 없어요.'),
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => context.push('/my/trends'),
            child: const Text('학습 추이 자세히 보기'),
          ),
        ),
      ],
    );
  }
}

class _TimerGoals extends StatelessWidget {
  const _TimerGoals(this.study);
  final StudyController study;
  @override
  Widget build(BuildContext context) {
    final day = koreanDay(study.nowMs);
    final end = dayStartMs(day.add(const Duration(days: 1)));
    final totals = studyBuckets(
      study.records,
      [(dayStartMs(day), end), (dayStartMs(monday(day)), end)],
      draft: study.recovery ? null : study.draft,
      offset: study.offset,
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: StudyGoals(
        study: study,
        today: totals.first,
        week: totals.last,
        complete: study.summaryComplete,
      ),
    );
  }
}
