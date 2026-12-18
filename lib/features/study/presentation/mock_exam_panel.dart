import '../../analytics/usage_actions.dart';
import '../../analytics/domain/analytics_events.dart';
import '../../exams/cutoffs/grade_cutoff_panel.dart';

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../application/study_controller.dart';
import '../domain/study_models.dart';
import '../notifications/mock_notification.dart';
import 'study_page.dart';
import 'pause_resume_button.dart';
import 'official_mock_selector.dart';
import 'free_practice_results.dart';
import '../scoring/scoring_pages.dart';
import '../scoring/scoring_display_title.dart';
import '../scoring/scoring_repository.dart';

class MockExamPanel extends StatefulWidget {
  const MockExamPanel({
    super.key,
    required this.study,
    required this.start,
    required this.notifications,
    required this.startBusy,
  });
  final StudyController study;
  final Future<void> Function() start;
  final MockNotificationService notifications;
  final bool startBusy;
  @override
  State<MockExamPanel> createState() => _MockExamPanelState();
}

class _MockExamPanelState extends State<MockExamPanel> {
  final title = TextEditingController();
  final subject = TextEditingController();
  final minutes = TextEditingController(text: '80');
  String preset = '국어';
  bool official = true;
  bool includeInStudyTotal = true;
  bool alert = false, notificationBusy = false, starting = false;
  String? error, alertMessage;
  List<ScoringPaper> papers = [];
  int? selectedPaper;
  String? selectedExam;
  bool papersLoading = true, papersFailed = false;
  bool preparing = false;
  int selectionEpoch = 0;
  @override
  void initState() {
    super.initState();
    loadPapers();
    final setup = widget.study.mockSetup;
    title.text = setup?.title ?? '국어 실전 모의고사';
    subject.text = setup == null ? '국어' : setup.subject ?? '';
    minutes.text = '${(setup?.plannedSeconds ?? 4800) ~/ 60}';
    if (setup != null) {
      preset = MockSetup.presets.keys.firstWhere(
        (key) =>
            presetSubject(key) == setup.subject &&
            MockSetup.presets[key]! * 60 == setup.plannedSeconds,
        orElse: () => '사용자 지정',
      );
    }
    alert = setup?.notify ?? false;
    includeInStudyTotal =
        setup?.includeInStudyTotal ?? widget.study.includeMockDefault;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) refreshSetup();
    });
  }

  String presetSubject(String key) => key == '영어 듣기 제외' ? '영어' : key;

  Future<void> loadPapers() async {
    if (mounted) {
      setState(() {
        papersLoading = true;
        papersFailed = false;
      });
    }
    try {
      final list = await widget.study.scoringRepository
          ?.call()
          .availablePapers();
      if (mounted) {
        setState(() {
          papers =
              list?.where((paper) => paper.forAutomaticScoring).toList() ?? [];
          papersLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          papersFailed = true;
          papersLoading = false;
        });
      }
    }
  }

  Future<void> chooseExam(String value) async {
    if (preparing || starting) return;
    setState(() => preparing = true);
    await widget.study.configureScoring(null);
    if (!mounted) return;
    setState(() {
      if (value != 'timer-only' && value != selectedExam) {
        UsageActions.record(context, AnalyticsEvents.mockExamSelect);
      }
      selectedExam = value == 'timer-only' ? null : value;
      selectedPaper = null;
      preparing = false;
      error = null;
      if (selectedExam == null) {
        subject.text = presetSubject(preset) == '사용자 지정'
            ? ''
            : presetSubject(preset);
        title.text = '개인 모의고사 연습';
      }
    });
    refreshSetup();
  }

  Future<void> choosePaper(int? value) async {
    if (preparing || starting || value == null) return;
    final request = ++selectionEpoch;
    setState(() {
      preparing = true;
      selectedPaper = null;
      error = null;
    });
    try {
      await widget.study.configureScoring(null);
      await widget.study.configureScoring(papers[value].availability);
      if (mounted && request == selectionEpoch) {
        setState(() {
          selectedPaper = value;
          title.text = papers[value].title;
          subject.text = papers[value].subjectLabel ?? '과목 정보 없음';
          preset = MockSetup.presets.containsKey(papers[value].group)
              ? papers[value].group
              : '사용자 지정';
          if (MockSetup.presets.containsKey(preset)) {
            minutes.text = '${MockSetup.presets[preset]}';
          }
        });
        refreshSetup();
      }
    } catch (_) {
      if (mounted) setState(() => error = '정답 데이터를 확인하지 못했어요. 과목을 다시 선택해 주세요.');
    } finally {
      if (mounted && request == selectionEpoch) {
        setState(() => preparing = false);
      }
    }
  }

  @override
  void dispose() {
    title.dispose();
    subject.dispose();
    minutes.dispose();
    super.dispose();
  }

  MockSetup? readSetup() {
    final n = int.tryParse(minutes.text.trim());
    if (title.text.trim().isEmpty || title.text.trim().runes.length > 80) {
      error = '시험명은 1~80자로 입력해 주세요.';
      return null;
    }
    if (subject.text.trim().runes.length > 40) {
      error = '과목은 40자 이내로 입력해 주세요.';
      return null;
    }
    if (n == null || n < 1 || n > 720) {
      error = '시험 시간은 1~720분으로 입력해 주세요.';
      return null;
    }
    error = null;
    return MockSetup(
      title.text.trim(),
      subject.text.trim().isEmpty ? null : subject.text.trim(),
      n * 60,
      notify: alert,
      includeInStudyTotal: includeInStudyTotal,
    );
  }

  void refreshSetup() {
    if (widget.study.draft != null || widget.study.lastMock != null) return;
    final previousError = error;
    final setup = readSetup();
    error = previousError;
    widget.study.configureMock(setup);
  }

  Future<void> start() async {
    if (starting || preparing || official && selectedPaper == null) {
      return;
    }
    final setup = readSetup();
    setState(() {});
    if (setup == null) return;
    widget.study.configureMock(setup);
    setState(() => starting = true);
    try {
      if (selectedExam != null && selectedPaper != null) {
        await widget.study.configureScoring(
          papers[selectedPaper!].availability,
        );
      } else {
        await widget.study.configureScoring(null);
      }
      if (mounted) await widget.start();
    } catch (_) {
      if (mounted) setState(() => error = '채점 기준을 확인하지 못했어요. 시험을 다시 선택해 주세요.');
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  Future<void> confirm({bool discard = false}) async {
    if (!discard && widget.study.draft?.answers != null) {
      await confirmScoringSubmit(context, widget.study);
      return;
    }
    final id = widget.study.draft?.id;
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(discard ? '시험 기록을 취소할까요?' : '시험을 종료할까요?'),
        content: Text(discard ? '이번 시험은 공부시간에 포함되지 않아요.' : '실제 응시한 시간을 기록해요.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('돌아가기'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(discard ? '기록 취소' : '종료 확인'),
          ),
        ],
      ),
    );
    if (yes == true && mounted && id != null && widget.study.draft?.id == id) {
      if (discard) {
        await widget.study.discardMock();
      } else {
        await widget.study.end();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final study = widget.study;
    final d = study.draft;
    if (!study.ready || study.recovery) return StudyTimerControls(study: study);
    if (d == null && study.lastMock != null) {
      final result = study.lastMock!;
      final seconds = result.activeMs ~/ 1000;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            study.attempts.any((a) => a.id == result.id)
                ? scoringDisplayTitle(result.title!)
                : result.title!,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          Text('${seconds ~/ 60}분 ${seconds % 60}초 응시했어요.'),
          if (study.freePractices.any((p) => p['id'] == result.id)) ...[
            const Text('자유 연습 · 직접 점수 입력'),
            OutlinedButton(
              onPressed: () => FreePracticeResults(study: study).edit(
                context,
                study.freePractices.firstWhere((p) => p['id'] == result.id),
              ),
              child: const Text('점수 입력'),
            ),
          ],
          FreePracticeResults(study: study),
          TextButton(
            onPressed: () {
              setState(() => includeInStudyTotal = study.includeMockDefault);
              study.configureMock(null);
            },
            child: const Text('새 모의고사'),
          ),
        ],
      );
    }
    if (d == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final mode in [(true, '공식 기출'), (false, '자유 연습')])
                ChoiceChip(
                  label: Text(mode.$2),
                  selected: official == mode.$1,
                  onSelected: preparing || starting
                      ? null
                      : (_) async {
                          setState(() => official = mode.$1);
                          await chooseExam('timer-only');
                        },
                ),
            ],
          ),
          if (official && papersLoading)
            const LinearProgressIndicator(semanticsLabel: '시험 불러오는 중'),
          if (official && papersFailed) ...[
            const Text('시험을 불러오지 못했어요. 타이머는 사용할 수 있어요.'),
            TextButton(
              onPressed: papersLoading ? null : loadPapers,
              child: const Text('다시 시도'),
            ),
          ] else if (official && !papersLoading && papers.isEmpty)
            const Text('정답 데이터 없음 · 타이머만 사용할 수 있어요.'),
          if (official && papers.isNotEmpty) ...[
            const SizedBox(height: 12),
            OfficialMockSelector(
              papers: papers,
              busy: preparing || starting,
              selectedPaper: selectedPaper,
              onExam: chooseExam,
              onPaper: choosePaper,
            ),
          ],
          const SizedBox(height: 12),
          if (!official) ...[
            TextField(
              key: const Key('mock-title'),
              controller: title,
              decoration: const InputDecoration(labelText: '연습 제목'),
              onChanged: (_) => refreshSetup(),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              key: ValueKey('mock-subject-${subject.text}'),
              initialValue: subject.text.isEmpty ? '' : subject.text,
              isExpanded: true,
              isDense: true,
              itemHeight: null,
              decoration: const InputDecoration(
                labelText: '과목 (선택)',
                contentPadding: EdgeInsets.all(12),
              ),
              items: [
                const DropdownMenuItem(value: '', child: Text('설정 안 함')),
                for (final name in {
                  '국어',
                  '수학',
                  '영어',
                  '한국사',
                  '탐구',
                  '기타',
                  if (subject.text.isNotEmpty) subject.text,
                })
                  DropdownMenuItem(value: name, child: Text(name)),
              ],
              onChanged: starting
                  ? null
                  : (v) {
                      setState(() => subject.text = v ?? '');
                      refreshSetup();
                    },
            ),
          ],
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('mock-duration-$preset'),
            initialValue: preset,
            isExpanded: true,
            isDense: true,
            itemHeight: null,
            decoration: const InputDecoration(
              labelText: '시험 시간',
              contentPadding: EdgeInsets.all(12),
            ),
            items: [
              for (final entry in MockSetup.presets.entries)
                DropdownMenuItem(
                  value: entry.key,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Text(
                      entry.key == '영어 듣기 제외'
                          ? '영어 45분 · 듣기 제외'
                          : '${entry.key} ${entry.value}분',
                    ),
                  ),
                ),
              const DropdownMenuItem(value: '사용자 지정', child: Text('사용자 지정')),
            ],
            onChanged: (value) => setState(() {
              final previous = preset;
              preset = value!;
              if (MockSetup.presets.containsKey(value)) {
                minutes.text = '${MockSetup.presets[value]}';
                if (selectedExam == null && title.text == '$previous 실전 모의고사') {
                  title.text = '$value 실전 모의고사';
                }
                if (selectedExam == null &&
                    subject.text == presetSubject(previous)) {
                  subject.text = presetSubject(value);
                }
              }
            }),
          ),
          if (preset == '사용자 지정')
            TextField(
              key: const Key('mock-minutes'),
              controller: minutes,
              onChanged: (_) => refreshSetup(),
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: '시험 시간 (1~720분)'),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('공부시간에 포함'),
            subtitle: const Text('이번 시험에만 적용해요'),
            value: includeInStudyTotal,
            onChanged: starting
                ? null
                : (value) {
                    setState(() => includeInStudyTotal = value);
                    refreshSetup();
                  },
          ),
          if (official)
            Card(
              child: ExpansionTile(
                title: const Text('등급컷 확인'),
                leading: const Icon(Icons.table_chart_outlined),
                childrenPadding: const EdgeInsets.all(12),
                children: const [GradeCutoffPicker()],
              ),
            ),
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('시험 종료 알림'),
            value: alert,
            onChanged: notificationBusy
                ? null
                : (value) async {
                    if (value != true) {
                      setState(() => alert = false);
                      return;
                    }
                    setState(() => notificationBusy = true);
                    var allowed = false;
                    try {
                      allowed = await widget.notifications.request();
                    } catch (_) {
                      /* Optional capability. */
                    }
                    if (!mounted) return;
                    setState(() {
                      notificationBusy = false;
                      alert = allowed;
                      alertMessage = allowed
                          ? '기기 설정에 따라 알림이 늦거나 소리가 나지 않을 수 있어요.'
                          : '알림 없이도 시험을 시작할 수 있어요.';
                    });
                  },
          ),
          if (alertMessage != null)
            Text(
              alertMessage!,
              style: const TextStyle(color: AppTokens.textSecondary),
            ),
          if (error != null) Semantics(liveRegion: true, child: Text(error!)),
          FilledButton(
            onPressed:
                study.authReady &&
                    (!official || selectedPaper != null) &&
                    !preparing &&
                    !starting &&
                    !widget.startBusy &&
                    !study.busy
                ? start
                : null,
            child: Text(official ? '시험 시작' : '연습 시작'),
          ),
          if (!official) FreePracticeResults(study: study),
        ],
      );
    }
    final remaining = study.remainingMs.clamp(0, 43200000);
    final label = d.frozen
        ? d.frozenReason == 'planElapsed'
              ? '시험 시간이 끝났어요.'
              : '종료 확인 대기'
        : d.phase == TimerPhase.paused
        ? '일시정지'
        : '응시 중';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          d.answers == null
              ? d.mock!.title
              : scoringDisplayTitle(d.mock!.title),
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (d.mock!.subject != null)
          Text(
            d.mock!.subject!,
            style: const TextStyle(color: AppTokens.textSecondary),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Center(
            child: Semantics(
              label: '남은 시험 시간',
              value: '${(remaining / 60000).ceil()}분',
              liveRegion: false,
              child: ExcludeSemantics(
                child: SizedBox.square(
                  dimension: 240,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox.expand(
                        child: CircularProgressIndicator(
                          value: (remaining / (d.mock!.plannedSeconds * 1000))
                              .clamp(0.0, 1.0),
                          strokeWidth: 7,
                          strokeCap: StrokeCap.round,
                          backgroundColor: AppTokens.primarySoft,
                          semanticsLabel: '남은 시험 시간',
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text('남은 시간', style: AppTokens.secondary),
                            const SizedBox(height: 8),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                timerDigits(((remaining + 999) ~/ 1000) * 1000),
                                key: const Key('mock-clock'),
                                style: const TextStyle(
                                  fontSize: 44,
                                  fontWeight: FontWeight.w700,
                                  fontFeatures: [FontFeature.tabularFigures()],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        Semantics(
          liveRegion: true,
          child: Text(label, textAlign: TextAlign.center),
        ),
        Text(
          '응시 ${studyDuration(study.elapsedMs)} / 시험 시간 ${d.mock!.plannedSeconds ~/ 60}분',
          textAlign: TextAlign.center,
          style: const TextStyle(color: AppTokens.textSecondary),
        ),
        if (d.answers != null)
          FilledButton(
            onPressed: () => Navigator.of(context, rootNavigator: true).push(
              MaterialPageRoute<void>(
                builder: (_) => AnswerEntryPage(study: study),
              ),
            ),
            child: Text(
              '답안 입력 · ${d.answers!.answered} / ${d.answers!.answers.length}',
            ),
          ),
        const SizedBox(height: 12),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!d.frozen) ...[
              Expanded(
                child: PauseResumeButton(
                  running: d.phase == TimerPhase.running,
                  onPressed: study.busy
                      ? null
                      : d.phase == TimerPhase.running
                      ? study.pause
                      : study.canResume
                      ? study.resume
                      : null,
                ),
              ),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: OutlinedButton(
                onPressed: study.busy ? null : () => confirm(),
                child: Text(
                  study.busy
                      ? '기록 종료 중'
                      : d.frozen
                      ? '시험 종료'
                      : '제출',
                ),
              ),
            ),
          ],
        ),
        if (!d.frozen && !study.canResume && d.phase == TimerPhase.paused)
          const Text('구간 한도에 도달했어요. 이번 시험을 종료해 주세요.'),
        TextButton(
          onPressed: study.busy ? null : () => confirm(discard: true),
          child: const Text('기록 취소'),
        ),
      ],
    );
  }
}
