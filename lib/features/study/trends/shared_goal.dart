import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/supabase/supabase_providers.dart';
import '../application/study_controller.dart';

typedef SharedGoal = ({int revision, int daily, int weekly});

SharedGoal parseSharedGoal(Object? value, {SharedGoal? write}) {
  if (value is! Map) throw const FormatException();
  if (value['revision'] == 0 && write == null) {
    return (revision: 0, daily: 0, weekly: 0);
  }
  if (value['revision'] is! int ||
      value['daily_minutes'] is! int ||
      value['weekly_minutes'] is! int ||
      value['recorded_at'] is! String) {
    throw const FormatException();
  }
  final goal = (
    revision: value['revision'] as int,
    daily: value['daily_minutes'] as int,
    weekly: value['weekly_minutes'] as int,
  );
  if (goal.revision < 1 ||
      goal.daily < 0 ||
      goal.daily > 1440 ||
      goal.weekly < 0 ||
      goal.weekly > 10080 ||
      DateTime.tryParse(value['recorded_at'] as String) == null ||
      (write != null &&
          (goal.revision != write.revision + 1 ||
              goal.daily != write.daily ||
              goal.weekly != write.weekly))) {
    throw const FormatException();
  }
  return goal;
}

/// APP95 local history is never uploaded or replaced without a tap.
class SharedStudyGoal extends ConsumerStatefulWidget {
  const SharedStudyGoal(this.study, this.owner, {super.key});
  final StudyController study;
  final String owner;
  @override
  ConsumerState<SharedStudyGoal> createState() => _SharedState();
}

class _SharedState extends ConsumerState<SharedStudyGoal> {
  SharedGoal? remote;
  String? message;
  bool busy = false;
  Future<void> sync({SharedGoal? write, bool apply = false}) async {
    if (busy) return;
    final client = ref.read(supabaseClientProvider);
    final epoch = widget.study.viewGeneration;
    bool valid() =>
        mounted &&
        widget.study.viewGeneration == epoch &&
        widget.study.signedInOwner == widget.owner &&
        client?.auth.currentUser?.id == widget.owner &&
        ref.read(authStateProvider).asData?.value.userId == widget.owner;
    if (!valid() || client == null) return;
    setState(() {
      busy = true;
      message = null;
    });
    try {
      final raw = await client.rpc<Object?>(
        'app96_study_goal',
        params: write == null
            ? <String, dynamic>{}
            : {
                'p_expected': write.revision,
                'p_daily': write.daily,
                'p_weekly': write.weekly,
              },
      );
      if (!valid()) return;
      final goal = parseSharedGoal(raw, write: write);
      if (apply) {
        if (goal != remote || goal.revision == 0) {
          message = '공유 목표가 변경됐어요. 다시 확인해 주세요.';
        } else {
          await widget.study.setStudyGoals(goal.daily, goal.weekly);
          message = '기기 목표를 업데이트했어요.';
        }
      }
      if (valid()) remote = goal;
    } catch (e) {
      if (valid()) {
        remote = null;
        message = e is PostgrestException && e.code == '40001'
            ? '다른 기기에서 변경했어요. 최신 목표를 확인하세요.'
            : '공유 목표를 확인하지 못했어요. 다시 불러와 주세요.';
      }
    } finally {
      if (mounted) {
        setState(() {
          busy = false;
          if (!valid()) {
            remote = null;
            message = null;
          }
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authStateProvider).asData?.value.userId != widget.owner ||
        widget.study.signedInOwner != widget.owner) {
      return const SizedBox.shrink();
    }
    final goal = remote, local = widget.study.studyGoal;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextButton(
          onPressed: busy ? null : () => sync(),
          child: const Text('APP·WEB 공유 목표 불러오기'),
        ),
        if (busy) const LinearProgressIndicator(),
        if (message != null) Text(message!),
        if (goal != null) ...[
          Text(
            goal.revision == 0
                ? '공유 목표 미설정'
                : '공유 목표 · 일 ${goal.daily}분 / 주 ${goal.weekly}분 · v${goal.revision}',
          ),
          if (local != null)
            TextButton(
              onPressed: busy
                  ? null
                  : () => sync(
                      write: (
                        revision: goal.revision,
                        daily: local['daily_minutes'] as int,
                        weekly: local['weekly_minutes'] as int,
                      ),
                    ),
              child: const Text('이 기기의 목표를 공유 목표로 저장'),
            ),
          if (goal.revision > 0)
            TextButton(
              onPressed: busy ? null : () => sync(apply: true),
              child: const Text('공유 목표를 이 기기에 적용'),
            ),
        ],
      ],
    );
  }
}
