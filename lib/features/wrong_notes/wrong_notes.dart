import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

class WrongNoteFilter {
  const WrongNoteFilter({
    this.examId,
    this.subject,
    this.attemptId,
    this.hidden = false,
  });
  final String? examId, subject, attemptId;
  final bool hidden;
}

class WrongNote {
  WrongNote.fromJson(Map<String, dynamic> j)
    : keyId = j['key_id'] as String,
      number = (j['number'] as num).toInt(),
      examId = j['exam_id'] as String?,
      examSubjectId = j['exam_subject_id'] as String,
      title = j['exam_title'] as String? ?? '시험 기록',
      subject = j['subject'] as String? ?? '과목 정보 확인 필요',
      submitted = (j['submitted'] as num?)?.toInt(),
      accepted = (j['accepted'] as List? ?? const [])
          .cast<num>()
          .map((n) => n.toInt())
          .toList(),
      points = parsePoints(j['points']),
      answeredCount = (j['answered_wrong_count'] as num).toInt(),
      unansweredCount = (j['unanswered_count'] as num).toInt(),
      reviewed = j['review_state'] == 'reviewed',
      revision = (j['review_revision'] as num).toInt(),
      scoreDeleted = j['score_deleted'] == true,
      hidden = j['hidden'] == true;
  static String? parsePoints(Object? value) {
    if (value is! num && value is! String) return null;
    final text = value.toString().trim();
    final parsed = num.tryParse(text);
    return parsed != null && parsed.isFinite && parsed >= 0 ? text : null;
  }

  String get pointsLabel => points == null
      ? '배점 확인 필요'
      : '$points'
            '점';
  final String keyId, examSubjectId, title, subject;
  final String? points;
  final String? examId;
  final int number, answeredCount, unansweredCount, revision;
  final int? submitted;
  final List<int> accepted;
  final bool reviewed, scoreDeleted, hidden;
}

abstract class WrongNoteRepository {
  String? get owner;
  Future<List<WrongNote>> list(
    String kind, {
    WrongNote? after,
    WrongNoteFilter filter = const WrongNoteFilter(),
  });
  Future<void> review(WrongNote note, bool reviewed, String eventId);
  Future<void> remove(WrongNote note, String eventId);
  Future<void> hide(WrongNote note, bool hidden, String eventId);
  Future<Map<String, dynamic>> filters({String? attemptId});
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
  Future<List<WrongNote>> list(
    String kind, {
    WrongNote? after,
    WrongNoteFilter filter = const WrongNoteFilter(),
  }) async {
    checkOwner();
    final rows = await client.rpc<dynamic>(
      'list_own_wrong_notes',
      params: {
        'p_kind': kind,
        'p_after_key': after?.keyId,
        'p_after_number': after?.number ?? 0,
        'p_limit': 50,
        'p_exam': filter.examId,
        'p_subject': filter.subject,
        'p_attempt': filter.attemptId,
        'p_visibility': filter.hidden ? 'hidden' : 'active',
      },
    );
    checkOwner();
    return (rows as List)
        .map((r) => WrongNote.fromJson(Map<String, dynamic>.from(r as Map)))
        .toList();
  }

  Future<void> state(WrongNote n, String value, String event) async {
    checkOwner();
    await client.rpc<dynamic>(
      'set_wrong_note_review_state',
      params: {
        'p_key': n.keyId,
        'p_number': n.number,
        'p_event': event,
        'p_expected_revision': n.revision,
        'p_state': value,
      },
    );
    checkOwner();
  }

  @override
  Future<void> review(WrongNote n, bool reviewed, String id) =>
      state(n, reviewed ? 'reviewed' : 'to_review', id);
  @override
  Future<void> remove(WrongNote n, String id) => state(n, 'deleted', id);
  @override
  Future<void> hide(WrongNote n, bool hidden, String id) =>
      state(n, hidden ? 'hidden' : 'to_review', id);
  @override
  Future<Map<String, dynamic>> filters({String? attemptId}) async {
    checkOwner();
    final r = await client.rpc<dynamic>(
      'wrong_note_filter_options',
      params: {'p_attempt': attemptId},
    );
    checkOwner();
    return Map<String, dynamic>.from(r as Map);
  }
}

class WrongNotesPage extends StatefulWidget {
  const WrongNotesPage({
    super.key,
    required this.repository,
    required this.currentOwner,
    required this.openOriginal,
    this.initialFilter = const WrongNoteFilter(),
    this.synthetic = false,
    this.sessionChanges,
  });
  final WrongNoteRepository repository;
  final String? Function() currentOwner;
  final Future<void> Function(WrongNote) openOriginal;
  final WrongNoteFilter initialFilter;
  final bool synthetic;
  final Listenable? sessionChanges;
  @override
  State<WrongNotesPage> createState() => _WrongNotesPageState();
}

class _WrongNotesPageState extends State<WrongNotesPage> {
  List<WrongNote> rows = [];
  List<Map<String, dynamic>> exams = [];
  List<String> subjects = [];
  String kind = 'all';
  bool showHidden = false;
  String? exam, subject;
  bool busy = false, failed = false, more = false, filterFailed = false;
  int filterGeneration = 0;
  int generation = 0;
  final pending = <String, String>{};
  bool get valid =>
      widget.repository.owner != null &&
      widget.repository.owner == widget.currentOwner();
  WrongNoteFilter get filter => WrongNoteFilter(
    examId: exam,
    subject: subject,
    attemptId: widget.initialFilter.attemptId,
    hidden: showHidden,
  );
  @override
  void initState() {
    super.initState();
    reset();
  }

  void reset() {
    generation++;
    rows = [];
    pending.clear();
    exams = [];
    subjects = [];
    filterFailed = false;
    exam = widget.initialFilter.examId;
    subject = widget.initialFilter.subject;
    load();
    loadFilters();
  }

  @override
  void didUpdateWidget(covariant WrongNotesPage old) {
    super.didUpdateWidget(old);
    if (old.repository != widget.repository ||
        old.initialFilter.examId != widget.initialFilter.examId ||
        old.initialFilter.subject != widget.initialFilter.subject ||
        old.initialFilter.attemptId != widget.initialFilter.attemptId) {
      reset();
    }
  }

  Future<void> loadFilters() async {
    final repo = widget.repository;
    final epoch = ++filterGeneration;
    try {
      final f = await repo.filters(attemptId: widget.initialFilter.attemptId);
      if (!mounted ||
          epoch != filterGeneration ||
          repo != widget.repository ||
          !valid) {
        return;
      }
      setState(() {
        filterFailed = false;
        exams = (f['exams'] as List)
            .map((x) => Map<String, dynamic>.from(x as Map))
            .toList();
        subjects = (f['subjects'] as List).cast<String>();
      });
    } catch (_) {
      if (mounted && epoch == filterGeneration && valid) {
        setState(() => filterFailed = true);
      }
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
      if (!append) {
        rows = [];
      }
    });
    try {
      final next = await widget.repository.list(
        kind,
        after: append && rows.isNotEmpty ? rows.last : null,
        filter: filter,
      );
      if (!mounted || epoch != generation) {
        return;
      }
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

  Future<bool> change(
    WrongNote n, {
    bool remove = false,
    bool toggleHidden = false,
  }) async {
    if (!valid || busy) {
      return false;
    }
    if (remove) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: const Text('오답노트에서 삭제할까요?'),
          content: const Text(
            '이 문항의 오답노트·복습 이력은 삭제되고 복원할 수 없어요. 원래 성적은 유지돼요. 과거 응시로는 다시 등록되지 않으며, 새로운 시험에서 다시 틀린 경우만 새 오답으로 등록돼요.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: const Text('취소'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, true),
              child: const Text('삭제'),
            ),
          ],
        ),
      );
      if (ok != true || !mounted || !valid) {
        return false;
      }
    }
    final epoch = generation;
    final key = '${n.keyId}:${n.number}:${n.revision}:$remove:$toggleHidden';
    final event = pending.putIfAbsent(key, () => const Uuid().v4());
    setState(() => busy = true);
    try {
      if (remove) {
        await widget.repository.remove(n, event);
      } else if (toggleHidden) {
        await widget.repository.hide(n, !n.hidden, event);
      } else {
        await widget.repository.review(n, !n.reviewed, event);
      }
      if (!mounted || epoch != generation) {
        return false;
      }
      if (!valid) {
        setState(() {
          rows = [];
          busy = false;
        });
        return false;
      }
      pending.remove(key);
      await load();
      return true;
    } catch (_) {
      if (mounted && epoch == generation && valid) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('저장하지 못했어요. 다시 시도하거나 목록을 새로 불러와 주세요.')),
        );
      }
    }
    return false;
  }

  Future<void> detail(WrongNote n) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => WrongNoteDetail(
          note: n,
          sessionChanges: widget.sessionChanges,
          currentOwner: widget.currentOwner,
          owner: widget.repository.owner,
          openOriginal: widget.openOriginal,
          onReview: () => change(n),
          onRemove: () => change(n, remove: true),
          onHide: () => change(n, toggleHidden: true),
        ),
      ),
    );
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
            onPressed: busy
                ? null
                : () {
                    load();
                    loadFilters();
                  },
            icon: const Icon(Icons.refresh),
            tooltip: '새로 불러오기',
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (widget.synthetic)
            const Text(
              '합성 데이터 · 검수용',
              style: TextStyle(color: Colors.deepOrange),
            ),
          Text(
            widget.initialFilter.attemptId != null
                ? '이번 응시의 오답'
                : '틀린 문제를 다시, 내 것으로',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          const Text('성적을 삭제해도 오답과 복습 기록은 유지돼요.'),
          const SizedBox(height: 20),
          SwitchListTile.adaptive(
            title: const Text('숨긴 오답 보기'),
            value: showHidden,
            onChanged: busy
                ? null
                : (v) {
                    setState(() => showHidden = v);
                    load();
                  },
          ),
          if (filterFailed)
            TextButton(
              onPressed: loadFilters,
              child: const Text('필터를 불러오지 못했어요. 다시 시도'),
            ),
          DropdownButtonFormField<String>(
            key: ValueKey('exam-$exam'),
            initialValue: exams.any((e) => e['id'] == exam) ? exam : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: '시험'),
            items: [
              const DropdownMenuItem(value: null, child: Text('시험 전체')),
              for (final e in exams)
                DropdownMenuItem(
                  value: e['id'] as String,
                  child: Text(
                    e['title'] as String? ?? '시험 기록',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
            ],
            onChanged: busy
                ? null
                : (v) {
                    setState(() => exam = v);
                    load();
                  },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            key: ValueKey('subject-$subject'),
            initialValue: subjects.contains(subject) ? subject : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: '과목'),
            items: [
              const DropdownMenuItem(value: null, child: Text('과목 전체')),
              for (final s in subjects)
                DropdownMenuItem(value: s, child: Text(s)),
            ],
            onChanged: busy
                ? null
                : (v) {
                    setState(() => subject = v);
                    load();
                  },
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children:
                [('all', '전체'), ('answered', '응답 오답'), ('unanswered', '미응답')]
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
          const SizedBox(height: 16),
          if (busy) const LinearProgressIndicator(),
          if (failed)
            TextButton(
              onPressed: () => load(),
              child: const Text('불러오지 못했어요. 다시 시도'),
            ),
          if (!busy && !failed && rows.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('이 조건에 해당하는 오답이 없어요.'),
            ),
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
                    const SizedBox(height: 4),
                    Text(n.title),
                    const SizedBox(height: 12),
                    Text(
                      '최근 내 답 ${n.submitted ?? '미응답'} · 정답 ${n.accepted.isEmpty ? '정답 근거 미보존' : n.accepted.join(', ')} · ${n.pointsLabel}',
                    ),
                    Text(
                      '응답 오답 ${n.answeredCount}회 · 미응답 ${n.unansweredCount}회',
                    ),
                    if (n.reviewed)
                      const Text(
                        '복습 완료',
                        style: TextStyle(color: Color(0xff24774e)),
                      ),
                    Wrap(
                      spacing: 8,
                      children: [
                        TextButton(
                          onPressed: busy ? null : () => detail(n),
                          child: const Text('오답 상세'),
                        ),
                        TextButton(
                          onPressed: busy ? null : () => change(n),
                          child: Text(n.reviewed ? '다시 복습' : '복습 완료로 표시'),
                        ),
                        TextButton(
                          onPressed: () async {
                            if (valid) {
                              await widget.openOriginal(n);
                            }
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

class WrongNoteDetail extends StatefulWidget {
  const WrongNoteDetail({
    super.key,
    required this.note,
    required this.currentOwner,
    required this.owner,
    required this.openOriginal,
    required this.onReview,
    required this.onRemove,
    required this.onHide,
    this.sessionChanges,
  });
  final Listenable? sessionChanges;
  final WrongNote note;
  final String? Function() currentOwner;
  final String? owner;
  final Future<void> Function(WrongNote) openOriginal;
  final Future<bool> Function() onReview, onRemove, onHide;
  @override
  State<WrongNoteDetail> createState() => _WrongNoteDetailState();
}

class _WrongNoteDetailState extends State<WrongNoteDetail> {
  bool saving = false;

  Future<void> save(Future<bool> Function() action) async {
    if (saving ||
        widget.owner == null ||
        widget.currentOwner() != widget.owner) {
      return;
    }
    final owner = widget.owner;
    setState(() => saving = true);
    try {
      final saved = await action();
      if (mounted &&
          saved &&
          owner == widget.owner &&
          widget.currentOwner() == owner) {
        Navigator.pop(context);
      }
    } catch (_) {
      if (mounted && widget.currentOwner() == owner) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('저장하지 못했어요. 다시 시도해 주세요.')));
      }
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext c) => widget.sessionChanges == null
      ? content(c)
      : ListenableBuilder(
          listenable: widget.sessionChanges!,
          builder: (c, _) => content(c),
        );
  Widget content(BuildContext c) {
    final n = widget.note;
    if (widget.owner == null || widget.currentOwner() != widget.owner) {
      return const Scaffold(body: Center(child: Text('계정이 변경되었어요.')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('오답 상세')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text(n.title, style: Theme.of(c).textTheme.titleMedium),
          const SizedBox(height: 12),
          Text(
            '${n.subject} ${n.number}번',
            style: Theme.of(c).textTheme.headlineSmall,
          ),
          const SizedBox(height: 24),
          Text('내가 선택한 답  ${n.submitted ?? '미응답'}'),
          const Divider(height: 32),
          Text(
            '정답  ${n.accepted.isEmpty ? '정답 근거 미보존' : n.accepted.join(', ')}',
          ),
          const Divider(height: 32),
          Text('배점  ${n.pointsLabel}'),
          Text('응답 오답 ${n.answeredCount}회 · 미응답 ${n.unansweredCount}회'),
          const SizedBox(height: 24),
          if (n.scoreDeleted) const Text('성적 삭제 후 보존된 오답이에요.'),
          Text(n.reviewed ? '복습 완료' : '복습할 문제'),
          const SizedBox(height: 16),
          if (saving) ...[
            const LinearProgressIndicator(semanticsLabel: '오답 상태 저장 중'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('저장 중이에요.'),
            ),
          ],
          FilledButton(
            onPressed: saving
                ? null
                : () async {
                    if (widget.currentOwner() == widget.owner) {
                      await widget.openOriginal(n);
                    }
                  },
            child: const Text('원본 시험지에서 보기'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: saving ? null : () => save(widget.onReview),
            child: Text(n.reviewed ? '다시 복습할 문제로 표시' : '복습 완료'),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: saving ? null : () => save(widget.onHide),
            child: Text(n.hidden ? '숨긴 오답 복원' : '오답 숨김'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: saving ? null : () => save(widget.onRemove),
            child: const Text('오답 삭제'),
          ),
        ],
      ),
    );
  }
}
