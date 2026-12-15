import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';
import '../study/scoring/scoring_display_title.dart';
import '../../core/theme/app_theme.dart';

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
    : attemptId = j['attempt_id'] as String?,
      keyId = j['key_id'] as String,
      number = (j['number'] as num).toInt(),
      examId = j['exam_id'] as String?,
      examSubjectId = j['exam_subject_id'] as String,
      variant = (j['variant'] as String? ?? '').trim(),
      title = scoringDisplayTitle(j['exam_title'] as String? ?? '시험 기록'),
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
  final String variant, keyId, examSubjectId, title, subject;
  final String? points;
  final String? attemptId, examId;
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
    final items = (rows as List)
        .map((r) => Map<String, dynamic>.from(r as Map))
        .toList();
    await _titles(items, 'exam_id', 'exam_title');
    return items.map(WrongNote.fromJson).toList();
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
    final data = Map<String, dynamic>.from(r as Map);
    if (data['exams'] is List) {
      final exams = (data['exams'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      await _titles(exams, 'id', 'title');
      data['exams'] = exams;
    }
    return data;
  }

  final _names = <String, String>{};
  Future<void> _titles(
    List<Map<String, dynamic>> rows,
    String id,
    String title,
  ) async {
    final ids = rows
        .map((e) => e[id])
        .whereType<String>()
        .where((v) => !_names.containsKey(v))
        .toSet()
        .toList();
    try {
      for (var i = 0; i < ids.length; i += 50) {
        final data = await client
            .from('exams')
            .select(
              'content_item_id,year,academic_year,grade_level,exam_month,exam_type',
            )
            .inFilter('content_item_id', ids.skip(i).take(50).toList());
        for (final e in data) {
          final name = examName(e);
          if (name != null) _names[e['content_item_id'] as String] = name;
        }
      }
    } catch (_) {
      /* Keep the normalized snapshot when the catalog is offline. */
    }
    checkOwner();
    for (final row in rows) {
      row[title] = _names[row[id]] ?? row[title];
    }
  }
}

// The existing RPC identifies a question by immutable key version and number.
typedef NoteTarget = ({
  String owner,
  String attemptId,
  String? examId,
  String keyId,
  String subjectId,
  String variant,
  int number,
  int? submitted,
});
bool matchesAttempt(WrongNote n, NoteTarget target) =>
    !n.hidden &&
    !n.scoreDeleted &&
    n.attemptId == target.attemptId &&
    n.examId != null &&
    (target.examId == null || n.examId == target.examId) &&
    n.keyId == target.keyId &&
    n.examSubjectId == target.subjectId &&
    n.variant == target.variant &&
    n.number == target.number &&
    n.submitted == target.submitted;

class WrongNotesPage extends StatefulWidget {
  const WrongNotesPage({
    super.key,
    required this.repository,
    required this.currentOwner,
    required this.openOriginal,
    this.target,
    this.initialFilter = const WrongNoteFilter(),
    this.synthetic = false,
    this.sessionChanges,
  });
  final WrongNoteRepository repository;
  final String? Function() currentOwner;
  final Future<void> Function(WrongNote) openOriginal;
  final NoteTarget? target;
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
  WrongNote? opening;
  String kind = 'all';
  bool showHidden = false;
  String? exam, subject;
  bool busy = false, failed = false, more = false, filterFailed = false;
  int filterGeneration = 0;
  int generation = 0;
  final pending = <String, String>{};
  bool get valid =>
      (widget.target == null ||
          (widget.target!.owner == widget.repository.owner &&
              widget.target!.attemptId == widget.initialFilter.attemptId)) &&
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
    if (widget.target == null) loadFilters();
  }

  @override
  void didUpdateWidget(covariant WrongNotesPage old) {
    super.didUpdateWidget(old);
    if (old.target != widget.target ||
        old.repository != widget.repository ||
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
      var next = await widget.repository.list(
        kind,
        after: append && rows.isNotEmpty ? rows.last : null,
        filter: filter,
      );
      final target = widget.target;
      if (target != null) {
        final matches = next.where((n) => matchesAttempt(n, target)).toList();
        if (matches.isEmpty &&
            next.length == 50 &&
            target.number > next.last.number &&
            mounted &&
            valid &&
            generation == epoch) {
          final rest = await widget.repository.list(
            kind,
            after: next.last,
            filter: filter,
          );
          matches.addAll(rest.where((n) => matchesAttempt(n, target)));
        }
        next = matches.length == 1 ? matches : <WrongNote>[];
      }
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
        if (!recordedList && (target == null || next.isNotEmpty)) {
          recordedList = true;
          UsageActions.record(
            context,
            target == null
                ? AnalyticsEvents.wrongNoteView
                : AnalyticsEvents.wrongNoteDetail,
          );
        }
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
      if (widget.target == null) await load();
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

  WrongNoteDetail detailPage(WrongNote n) => WrongNoteDetail(
    attemptOnly: widget.target != null,
    note: n,
    sessionChanges: widget.sessionChanges,
    currentOwner: widget.currentOwner,
    owner: widget.repository.owner,
    openOriginal: widget.openOriginal,
    onReview: () => change(n),
    onRemove: () => change(n, remove: true),
    onHide: () => change(n, toggleHidden: true),
  );
  bool recordedList = false;
  Future<void> detail(WrongNote n) async {
    UsageActions.record(context, AnalyticsEvents.wrongNoteDetail);
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => detailPage(n)));
  }

  @override
  Widget build(BuildContext context) {
    if (!valid) {
      return Scaffold(
        appBar: AppBar(title: const Text('오답노트')),
        body: const Center(child: Text('로그인한 계정의 오답을 확인해 주세요.')),
      );
    }
    if (widget.target != null) {
      if (rows.length == 1) return detailPage(rows.single);
      return Scaffold(
        appBar: AppBar(title: const Text('오답 상세')),
        body: Center(
          child: busy
              ? const CircularProgressIndicator()
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(failed ? '오답을 불러오지 못했어요.' : '이 응시에서 볼 수 있는 오답이 없어요.'),
                    TextButton(
                      onPressed: () => load(),
                      child: const Text('다시 시도'),
                    ),
                  ],
                ),
        ),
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
                    scoringDisplayTitle(e['title'] as String? ?? '시험 기록'),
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
            children: [('all', '전체'), ('answered', '오답'), ('unanswered', '미응답')]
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
              margin: const EdgeInsets.only(bottom: 14),
              shape: RoundedRectangleBorder(
                side: const BorderSide(color: AppTokens.cardBorder),
                borderRadius: BorderRadius.circular(16),
              ),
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
                    Text(n.title, style: AppTokens.caption),
                    if (n.reviewed)
                      const Text(
                        '복습 완료',
                        style: TextStyle(
                          color: AppTokens.info,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    const SizedBox(height: 12),
                    _Comparison(n),
                    const SizedBox(height: 8),
                    TextButtonTheme(
                      data: TextButtonThemeData(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 6),
                          minimumSize: const Size(48, 48),
                          textStyle: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                      child: Wrap(
                        spacing: 6,
                        children: [
                          TextButton(
                            onPressed: busy || opening != null
                                ? null
                                : () => detail(n),
                            child: const Text('오답 상세'),
                          ),
                          TextButton(
                            onPressed: busy || opening != null
                                ? null
                                : () => change(n),
                            child: Text(n.reviewed ? '다시 복습' : '복습 완료'),
                          ),
                          TextButton(
                            onPressed: opening != null || busy
                                ? null
                                : () async {
                                    if (!valid) {
                                      return;
                                    }
                                    setState(() => opening = n);
                                    try {
                                      await widget.openOriginal(n);
                                    } finally {
                                      if (mounted) {
                                        setState(() => opening = null);
                                      }
                                    }
                                  },
                            child: opening == n
                                ? const SizedBox.square(
                                    dimension: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      semanticsLabel: '시험지 여는 중',
                                    ),
                                  )
                                : const Text('원본 시험지'),
                          ),
                        ],
                      ),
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
    this.attemptOnly = false,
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
  final bool attemptOnly;
  final WrongNote note;
  final String? Function() currentOwner;
  final String? owner;
  final Future<void> Function(WrongNote) openOriginal;
  final Future<bool> Function() onReview, onRemove, onHide;
  @override
  State<WrongNoteDetail> createState() => _WrongNoteDetailState();
}

class _WrongNoteDetailState extends State<WrongNoteDetail> {
  bool saving = false, opening = false;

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
            '${n.subject} · ${n.number}번',
            style: Theme.of(c).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          Text(
            n.reviewed
                ? '복습 완료'
                : n.submitted == null
                ? '미응답'
                : '오답',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              color: n.reviewed
                  ? AppTokens.info
                  : n.submitted == null
                  ? AppTokens.textSecondary
                  : AppTokens.dangerInk,
            ),
          ),
          const SizedBox(height: 16),
          _Comparison(n, attemptOnly: widget.attemptOnly),
          const SizedBox(height: 24),
          if (n.scoreDeleted) const Text('성적 삭제 후 보존된 오답이에요.'),

          if (saving) ...[
            const LinearProgressIndicator(semanticsLabel: '오답 상태 저장 중'),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text('저장 중이에요.'),
            ),
          ],
          FilledButton(
            onPressed: saving || opening
                ? null
                : () async {
                    if (widget.currentOwner() == widget.owner) {
                      setState(() => opening = true);
                      try {
                        await widget.openOriginal(n);
                      } finally {
                        if (mounted) {
                          setState(() => opening = false);
                        }
                      }
                    }
                  },
            child: Text(opening ? '시험지 여는 중…' : '원본 시험지에서 보기'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: saving || opening ? null : () => save(widget.onReview),
            child: Text(n.reviewed ? '다시 복습할 문제로 표시' : '복습 완료'),
          ),
          const SizedBox(height: 20),
          TextButton(
            onPressed: saving || opening ? null : () => save(widget.onHide),
            child: Text(n.hidden ? '숨긴 오답 복원' : '오답 숨김'),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: saving || opening ? null : () => save(widget.onRemove),
            child: const Text('오답 삭제'),
          ),
        ],
      ),
    );
  }
}

String? examName(Map<String, dynamic> e) {
  final month = e['exam_month'],
      year = e['year'],
      academic = e['academic_year'],
      grade = e['grade_level'];
  if (month is! int || month < 1 || month > 12) return null;
  if (e['exam_type'] == 'evaluation_mock' && academic is int) {
    return '$academic학년도 $month월 모의평가';
  }
  if (e['exam_type'] == 'national_mock' && year is int && grade is int) {
    return '$year년 $month월 고$grade 모의고사';
  }
  return null;
}

class _Comparison extends StatelessWidget {
  const _Comparison(this.n, {this.attemptOnly = false});
  final bool attemptOnly;
  final WrongNote n;
  @override
  Widget build(BuildContext context) {
    Widget stat(String name, String value, Color color) => Expanded(
      child: Column(
        children: [
          Text(name, style: AppTokens.caption),
          const SizedBox(height: 4),
          Text(
            value,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: AppTokens.primary.withValues(alpha: 0.045),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              stat(
                attemptOnly ? '이번 응시 답' : '내 답',
                n.submitted?.toString() ?? '미응답',
                n.submitted == null
                    ? AppTokens.textSecondary
                    : AppTokens.dangerInk,
              ),
              stat(
                '정답',
                n.accepted.isEmpty ? '확인 중' : n.accepted.join(', '),
                AppTokens.info,
              ),
              stat('배점', n.pointsLabel, AppTokens.textSecondary),
            ],
          ),
        ),
        if (!attemptOnly) const SizedBox(height: 10),
        if (!attemptOnly)
          Text(
            '오답 ${n.answeredCount}회 · 미응답 ${n.unansweredCount}회',
            style: AppTokens.caption,
          ),
      ],
    );
  }
}
