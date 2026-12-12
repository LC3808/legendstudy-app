// B. 학년·학기별 성적 관리. 저장한 학기 목록을 보여주고 수정/삭제로 이어진다.
// 삭제는 영향(해당 학기 성적과 파생 분석)을 설명하고 명시 확인을 받는다.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:uuid/uuid.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../application/providers.dart';
import '../domain/internal_lab_repository.dart';
import '../domain/models.dart';
import 'widgets.dart';

class InternalLabGradesPage extends ConsumerWidget {
  const InternalLabGradesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final transcripts = ref.watch(transcriptsProvider);
    return ShellPage(
      children: [
        transcripts.when(
          loading: () => const LinearProgressIndicator(),
          error: (e, _) => InternalLabUnavailable(error: e),
          data: (items) => items.isEmpty
              ? const EmptyState('아직 입력한 학기가 없어요. ‘성적 입력’에서 추가해 주세요.')
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final t in items) ...[
                      _TranscriptCard(transcript: t),
                      const SizedBox(height: AppTokens.space12),
                    ],
                  ],
                ),
        ),
        const SizedBox(height: AppTokens.space8),
        SizedBox(
          height: 52,
          child: FilledButton.icon(
            onPressed: () => context.push('/lab/school-record/grades/edit'),
            icon: const Icon(Icons.add),
            label: const Text('학기 추가'),
          ),
        ),
      ],
    );
  }
}

class _TranscriptCard extends ConsumerWidget {
  const _TranscriptCard({required this.transcript});
  final Transcript transcript;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final c = transcript.context;
    return LsCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(c.termLabel, style: AppTokens.cardTitle),
                    const SizedBox(height: 2),
                    Text(
                      '${c.schoolNameSnapshot} · ${transcript.courses.length}과목 · ${transcript.coverage.label}',
                      style: AppTokens.caption,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppTokens.space8),
          const Divider(),
          for (final course in transcript.courses)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(course.subjectLabel, style: AppTokens.body)),
                  Text(_courseTrailing(course), style: AppTokens.secondary),
                ],
              ),
            ),
          const SizedBox(height: AppTokens.space8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: () => context.push(
                  '/lab/school-record/grades/edit',
                  extra: transcript,
                ),
                icon: const Icon(Icons.edit_outlined, size: AppTokens.iconDense),
                label: const Text('수정'),
              ),
              const SizedBox(width: AppTokens.space8),
              TextButton.icon(
                onPressed: () => _confirmDelete(context, ref),
                icon: const Icon(
                  Icons.delete_outline,
                  size: AppTokens.iconDense,
                  color: AppTokens.dangerInk,
                ),
                label: const Text(
                  '삭제',
                  style: TextStyle(color: AppTokens.dangerInk),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _courseTrailing(CourseFacts c) {
    final bits = <String>[];
    if (c.completion == Completion.completed) {
      if (c.rankGrade != null) bits.add('${c.rankGrade}등급');
      if (c.achievement != null) bits.add(c.achievement!);
    } else {
      bits.add(c.completion.label);
    }
    if (c.weight != null) {
      bits.add('${_num(c.weight!)}${c.weightKind?.label ?? ''}');
    }
    return bits.join(' · ');
  }

  String _num(double v) => v % 1 == 0 ? v.toInt().toString() : v.toString();

  Future<void> _confirmDelete(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    final c = transcript.context;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('이 학기 성적을 삭제할까요?'),
        content: Text(
          '${c.termLabel} · ${transcript.courses.length}과목을 삭제해요. '
          '이 학기를 포함한 전체·교과별 평균과 변화 추이가 함께 다시 계산돼요. '
          '되돌릴 수 없어요.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('취소'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: AppTokens.dangerInk,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('삭제'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await ref
          .read(internalLabRepositoryProvider)
          .transcriptDelete(
            requestId: const Uuid().v4(),
            transcriptId: transcript.id,
            expectedRevision: transcript.revision,
          );
      ref.invalidate(transcriptsProvider);
      ref.invalidate(gradeAnalysisProvider);
      ref.invalidate(semesterTrendProvider);
      messenger.showSnackBar(const SnackBar(content: Text('학기 성적을 삭제했어요.')));
    } on RevisionConflict {
      ref.invalidate(transcriptsProvider);
      messenger.showSnackBar(
        const SnackBar(content: Text('최신 성적으로 갱신했어요. 다시 확인해 주세요.')),
      );
    } catch (_) {
      messenger.showSnackBar(const SnackBar(content: Text('삭제하지 못했어요.')));
    }
  }
}
