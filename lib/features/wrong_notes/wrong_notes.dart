import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// Version-scoped identity until a reviewed physical-item lineage exists.
class WrongNote {
  WrongNote.fromJson(Map<String, dynamic> j)
    : keyId = j['key_id'] as String,
      number = (j['number'] as num).toInt(),
      examId = j['exam_id'] as String?,
      examSubjectId = j['exam_subject_id'] as String,
      title = j['exam_title'] as String? ?? '시험 기록',
      subject = j['subject'] as String? ?? '과목 정보 확인 필요',
      submitted = (j['submitted'] as num?)?.toInt(),
      accepted = (j['accepted'] as List)
          .cast<num>()
          .map((n) => n.toInt())
          .toList(),
      points = j['points'].toString(),
      answeredCount = (j['answered_wrong_count'] as num).toInt(),
      unansweredCount = (j['unanswered_count'] as num).toInt(),
      reviewed = j['review_state'] == 'reviewed',
      revision = (j['review_revision'] as num).toInt();
  final String keyId, examSubjectId, title, subject, points;
  final String? examId;
  final int number, answeredCount, unansweredCount, revision;
  final int? submitted;
  final List<int> accepted;
  final bool reviewed;
}

abstract interface class WrongNoteRepository {
  String? get owner;
  Future<List<WrongNote>> list(String kind, {WrongNote? after});
  Future<void> review(WrongNote note, bool reviewed, String eventId);
}

class SupabaseWrongNoteRepository implements WrongNoteRepository {
  SupabaseWrongNoteRepository(this.client)
    : owner = client.auth.currentUser?.id;
  final SupabaseClient client;
  @override
  final String? owner;
  void checkOwner() {
    if (owner == null || client.auth.currentUser?.id != owner) {
      throw StateError('ACCOUNT_CHANGED');
    }
  }

  @override
  Future<List<WrongNote>> list(String kind, {WrongNote? after}) async {
    checkOwner();
    final rows = await client.rpc<dynamic>(
      'list_own_wrong_notes',
      params: {
        'p_kind': kind,
        'p_after_key': after?.keyId,
        'p_after_number': after?.number ?? 0,
        'p_limit': 50,
      },
    );
    checkOwner();
    return (rows as List)
        .map((r) => WrongNote.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  @override
  Future<void> review(WrongNote n, bool reviewed, String eventId) async {
    checkOwner();
    await client.rpc<dynamic>(
      'set_wrong_note_review_state',
      params: {
        'p_key': n.keyId,
        'p_number': n.number,
        'p_event': eventId,
        'p_expected_revision': n.revision,
        'p_state': reviewed ? 'reviewed' : 'to_review',
      },
    );
    checkOwner();
  }
}

/// Isolated native page. Host supplies existing material resolver; no premium dependency.
class WrongNotesPage extends StatefulWidget {
  const WrongNotesPage({
    super.key,
    required this.repository,
    required this.currentOwner,
    required this.openOriginal,
  });
  final WrongNoteRepository repository;
  final String? Function() currentOwner;
  final Future<void> Function(WrongNote) openOriginal;
  @override
  State<WrongNotesPage> createState() => _WrongNotesPageState();
}

class _WrongNotesPageState extends State<WrongNotesPage> {
  List<WrongNote> rows = [];
  String kind = 'answered';
  bool busy = false, failed = false, more = false;
  int generation = 0;
  final pending = <String, String>{};
  bool get valid =>
      widget.repository.owner != null &&
      widget.repository.owner == widget.currentOwner();
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void didUpdateWidget(covariant WrongNotesPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.repository != widget.repository) {
      generation++;
      rows = [];
      pending.clear();
      load();
    }
  }

  Future<void> load({bool append = false}) async {
    final epoch = ++generation;
    if (!valid) {
      setState(() {
        rows = [];
        busy = false;
      });
      return;
    }
    setState(() {
      busy = true;
      failed = false;
      if (!append) rows = [];
    });
    try {
      final next = await widget.repository.list(
        kind,
        after: append && rows.isNotEmpty ? rows.last : null,
      );
      if (!mounted || epoch != generation) return;
      if (!valid) {
        setState(() {
          rows = [];
          busy = false;
        });
        return;
      }
      setState(() {
        rows = [...rows, ...next];
        more = next.length == 50;
        busy = false;
      });
    } catch (_) {
      if (mounted && epoch == generation) {
        setState(() {
          failed = true;
          busy = false;
        });
      }
    }
  }

  Future<void> review(WrongNote n) async {
    if (!valid || busy) return;
    final epoch = generation, owner = widget.repository.owner;
    final key = '${n.keyId}:${n.number}:${n.revision}';
    final event = pending.putIfAbsent(key, () => const Uuid().v4());
    setState(() => busy = true);
    try {
      await widget.repository.review(n, !n.reviewed, event);
      if (!mounted || epoch != generation) {
        return;
      }
      if (owner != widget.currentOwner()) {
        setState(() {
          rows = [];
          busy = false;
        });
        return;
      }
      pending.remove(key);
      await load();
    } catch (_) {
      if (mounted && epoch == generation) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('저장하지 못했어요. 다른 기기에서 변경했다면 목록을 새로 불러와 주세요.'),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) {
      return Scaffold(
        appBar: AppBar(title: const Text('오답노트')),
        body: const Center(child: Text('로그인한 계정의 오답을 확인해 주세요.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: const Text('오답노트'),
        actions: [
          IconButton(
            onPressed: busy ? null : () => load(),
            icon: const Icon(Icons.refresh),
            tooltip: '새로 불러오기',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Wrap(
            spacing: 8,
            children:
                [('answered', '응답 오답'), ('unanswered', '미응답'), ('all', '전체')]
                    .map(
                      (v) => ChoiceChip(
                        label: Text(v.$2),
                        selected: kind == v.$1,
                        onSelected: busy
                            ? null
                            : (_) {
                                setState(() => kind = v.$1);
                                load();
                              },
                      ),
                    )
                    .toList(),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 16),
            child: Text('복습 상태는 직접 표시해요. 원래 시험 점수와 등급은 바뀌지 않아요.'),
          ),
          if (busy) const LinearProgressIndicator(),
          if (failed)
            TextButton(
              onPressed: () => load(),
              child: const Text('오답을 불러오지 못했어요. 다시 시도'),
            ),
          if (!busy && !failed && rows.isEmpty)
            const Text('이 조건에 해당하는 오답이 없어요.'),
          for (final n in rows)
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${n.subject} · ${n.number}번',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    Text(n.title),
                    const SizedBox(height: 12),
                    Text(
                      '최근 내 답 ${n.submitted ?? '미응답'}  ·  정답 ${n.accepted.join(', ')}  ·  ${n.points}점',
                    ),
                    Text(
                      '응답 오답 ${n.answeredCount}회 · 미응답 ${n.unansweredCount}회',
                    ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: busy ? null : () => review(n),
                          child: Text(
                            n.reviewed ? '복습 완료 · 다시 복습' : '복습 완료로 표시',
                          ),
                        ),
                        TextButton(
                          onPressed: () async {
                            if (valid) await widget.openOriginal(n);
                          },
                          child: const Text('원본 시험지'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          if (more && !busy)
            TextButton(
              onPressed: () => load(append: true),
              child: const Text('더 보기'),
            ),
        ],
      ),
    );
  }
}
