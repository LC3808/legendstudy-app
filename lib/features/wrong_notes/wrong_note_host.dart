import '../resources/data/supabase_resource_repository.dart';
import '../resources/data/trusted_resolver_client.dart';
import '../resources/domain/content_resource.dart';
import '../resources/presentation/pdf_viewer_page.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../core/supabase/supabase_providers.dart';
import '../study/study_providers.dart';
import 'wrong_notes.dart';
import 'verified_papers.dart';

final wrongNoteEnabledProvider = Provider<bool>(
  (_) => const bool.fromEnvironment('WRONG_NOTE_ENABLED'),
);
final wrongNoteRepositoryProvider = Provider<WrongNoteRepository?>((ref) {
  final owner = ref.watch(authStateProvider).value?.userId;
  final client = ref.watch(supabaseClientProvider);
  return owner == null || client == null
      ? null
      : SupabaseWrongNoteRepository(client);
});

class WrongNoteEntry extends ConsumerWidget {
  const WrongNoteEntry({super.key, this.attemptId, this.label = '나의 오답노트'});
  final String? attemptId;
  final String label;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(wrongNoteEnabledProvider)) {
      return const SizedBox.shrink();
    }
    if (attemptId != null) {
      return Padding(
        padding: const EdgeInsets.only(top: 10),
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            minimumSize: const Size(48, 52),
            foregroundColor: Theme.of(context).colorScheme.primary,
            side: BorderSide(color: Theme.of(context).colorScheme.primary),
          ),
          onPressed: () => context.push(
            Uri(
              path: '/wrong-notes',
              queryParameters: {'attempt': attemptId!},
            ).toString(),
          ),
          icon: const Icon(Icons.menu_book_outlined),
          label: Text(label),
        ),
      );
    }
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.menu_book_outlined),
      title: Text(label),
      subtitle: attemptId == null ? const Text('누적 오답과 복습 기록을 확인해요') : null,
      trailing: const Icon(Icons.chevron_right),
      onTap: () => context.push(
        Uri(
          path: '/wrong-notes',
          queryParameters: attemptId == null ? null : {'attempt': attemptId!},
        ).toString(),
      ),
    );
  }
}

final wrongNoteSessionProvider = Provider<String? Function()>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return () => client?.auth.currentSession?.isExpired == false
      ? client?.auth.currentUser?.id
      : null;
});

class WrongNoteHost extends ConsumerWidget {
  const WrongNoteHost({super.key, this.attemptId, this.target});
  final NoteTarget? target;
  final String? attemptId;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final enabled = ref.watch(wrongNoteEnabledProvider);
    final auth = ref.watch(authStateProvider);
    final repo = ref.watch(wrongNoteRepositoryProvider);
    if (!enabled || repo == null) {
      return Scaffold(
        appBar: AppBar(title: const Text('오답노트')),
        body: Center(
          child: Text(
            !enabled
                ? '오답노트를 준비하고 있어요.'
                : auth.isLoading
                ? '계정을 확인하고 있어요.'
                : '로그인 후 나의 오답노트를 확인할 수 있어요.',
          ),
        ),
      );
    }
    final client = ref.watch(supabaseClientProvider);
    final currentOwner = ref.watch(wrongNoteSessionProvider);
    return WrongNotesPage(
      key: ValueKey('${repo.owner}:$attemptId'),
      target: target,
      repository: repo,
      currentOwner: currentOwner,
      sessionChanges: ref.watch(studyControllerProvider),
      initialFilter: WrongNoteFilter(
        attemptId: attemptId,
        examId: target?.examId,
      ),
      openOriginal: (n) async {
        final owner = repo.owner;
        if (client == null || owner != currentOwner()) {
          return;
        }
        try {
          String? exam = n.examId;
          if (exam == null) {
            final r = await client
                .from('exam_subjects')
                .select('content_item_id')
                .eq('id', n.examSubjectId)
                .maybeSingle();
            exam = r?['content_item_id'] as String?;
          }
          if (exam == null) {
            throw const _MissingPaper();
          }
          final key = await client
              .from('mock_exam_scoring_availability_v3')
              .select(
                'answer_key_version_id,exam_subject_id,paper_variant,question_count',
              )
              .eq('answer_key_version_id', n.keyId)
              .eq('exam_subject_id', n.examSubjectId)
              .eq('paper_variant', n.variant)
              .maybeSingle();
          if (!context.mounted || owner != currentOwner()) {
            return;
          }
          if (key == null || !validPaperKey(n, key)) {
            throw const _MissingPaper();
          }
          final row = await client
              .from('content_items')
              .select('slug')
              .eq('id', exam)
              .eq('is_active', true)
              .maybeSingle();
          if (!context.mounted || owner != currentOwner()) {
            return;
          }
          if (row == null) {
            throw const _MissingPaper();
          }
          final resources = await SupabaseResourceRepository(client)
              .fetchForContent(exam);
          if (!context.mounted || owner != currentOwner()) return;
          final paper = questionPaper(n, exam, resources);
          if (paper == null) throw const _MissingPaper();
          final temporary = resolverCapable(paper);
          final uri = temporary
              ? await ref.read(trustedResolverProvider).resolve(paper.id)
              : paper.openUri;
          if (!context.mounted || owner != currentOwner()) return;
          if (uri == null) throw StateError('DELIVERY');
          final slug = row['slug'] as String;
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PdfViewerPage(
                args: PdfViewerRouteArgs(
                  fromWrongNote: true,
                  title: '${n.subject} · ${n.number}번',
                  resourceId: paper.id,
                  contentSlug: slug,
                  resourceType: 'question',
                  ephemeral: temporary,
                  resolverResourceId: temporary ? paper.id : null,
                  pageHint: paperPage(n, paper.id),
                  requireVerifiedPaper: verifiedPapers.containsKey(n.keyId),
                  delivery: ResourceDelivery(
                    kind: ResourceDeliveryKind.externalFile,
                    uri: uri,
                    label: '문제 보기',
                    description: '',
                  ),
                ),
              ),
            ),
          );
        } on _MissingPaper {
          if (context.mounted && owner == currentOwner()) {
            ScaffoldMessenger.of(context)
                .showSnackBar(const SnackBar(content: Text('시험지 준비 중')));
          }
        } catch (_) {
          if (context.mounted && owner == currentOwner()) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('시험지를 불러오지 못했어요. 다시 시도해 주세요.')),
            );
          }
        }
      },
    );
  }
}

bool validPaperKey(WrongNote note, Map<String, dynamic> key) =>
    key['answer_key_version_id'] == note.keyId &&
    key['exam_subject_id'] == note.examSubjectId &&
    key['paper_variant'] == note.variant &&
    key['question_count'] is int &&
    note.number > 0 &&
    note.number <= (key['question_count'] as int);

class _MissingPaper implements Exception {
  const _MissingPaper();
}

// The occurrence, not the taxonomy subject, distinguishes elective papers.
ContentResource? questionPaper(
  WrongNote note,
  String exam,
  List<ContentResource> resources,
) {
  if (note.keyId.isEmpty ||
      note.number < 1 ||
      note.examSubjectId.isEmpty ||
      note.variant.isEmpty ||
      (note.examId != null && note.examId != exam)) {
    return null;
  }
  final index = verifiedPapers[note.keyId];
  if (index != null &&
      (index.exam != exam ||
          index.subject != note.examSubjectId ||
          index.variant != note.variant ||
          note.number > index.pages.length)) {
    return null;
  }
  final matches = resources.where(
    (r) =>
        r.resourceType == 'question' &&
        r.examSubjectId == (index?.sourceSubject ?? note.examSubjectId) &&
        (index == null || r.id == index.resource) &&
        r.contentItemId == exam,
  );
  if (matches.length != 1) return null;
  final paper = matches.single;
  final title = '${paper.title} ${paper.sourceLabel ?? ''}';
  if (RegExp('정답|해설|답안').hasMatch(title)) return null;
  for (final v in ['홀수형', '짝수형']) {
    if (title.contains(v) && !note.variant.contains(v)) return null;
    if (index == null && note.variant.contains(v) && !title.contains(v)) {
      return null;
    }
  }
  for (final options in [
    const ['미적분', '기하', '확률과통계'],
    const ['언어와매체', '화법과작문'],
  ]) {
    final variant = note.variant.replaceAll(' ', '');
    final label = title
        .replaceAll(' ', '')
        .replaceAll('언매', '언어와매체')
        .replaceAll('화작', '화법과작문')
        .replaceAll('확통', '확률과통계');
    if (options.any(variant.contains) &&
        options.any((s) => label.contains(s) && !variant.contains(s))) {
      return null;
    }
  }
  if (!resolverCapable(paper) &&
      !(paper.isPdf &&
          paper.openUri?.scheme == 'https' &&
          resolveResourceDelivery(paper, '').kind ==
              ResourceDeliveryKind.externalFile)) {
    return null;
  }
  return paper;
}

// Public PDF pages only (one-based). Never ship review assets or signed links.
(String, int)? paperPage(WrongNote note, String resourceId) {
  final entry = verifiedPapers[note.keyId];
  if (entry == null ||
      entry.resource != resourceId ||
      entry.variant != note.variant ||
      note.number < 1 ||
      note.number > entry.pages.length) {
    return null;
  }
  return (entry.digest, entry.pages[note.number - 1]);
}
