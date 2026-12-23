import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
import 'classified_analysis.dart';
import '../analytics/usage_actions.dart';
import '../analytics/domain/analytics_events.dart';
import '../../core/theme/app_theme.dart';
import '../internal_grades/analysis_evidence.dart';
import '../resources/data/supabase_resource_repository.dart';
import '../resources/data/trusted_resolver_client.dart';
import '../resources/domain/content_resource.dart';
import '../resources/presentation/pdf_viewer_page.dart';

typedef _Row = Map<String, dynamic>;
List<_Row> _rows(Object? value) => (value as List?)?.cast<_Row>() ?? const [];
List<String> _words(Object? value) =>
    (value as List?)?.whereType<String>().toList() ?? const [];

Rect? _numberBox(Object? coords) {
  if (coords is! List ||
      coords.length != 4 ||
      !coords.every((v) => v is num && v >= 0 && v <= 1)) {
    return null;
  }
  final b = coords.cast<num>().map((v) => v.toDouble()).toList();
  final r = Rect.fromLTRB(b[0], b[1], b[2], b[3]);
  return r.isEmpty ? null : r;
}

bool _pinned(_Row q, String key) =>
    q['${key}_id'] is String &&
    RegExp(r'^[0-9a-f]{64}$').hasMatch('${q["${key}_sha256"]}') &&
    (q['${key}_page'] == null ||
        (q['${key}_page'] is int && (q['${key}_page'] as int) > 0));

bool _verified(_Row q, _Row context) =>
    q['verified'] == true &&
    !q['variant'].toString().contains('짝수형') &&
    q['curriculum'] == context['curriculum'] &&
    q['subject'] == context['subject'] &&
    const ['numeric', 'multiple_choice'].contains(q['answer_type']) &&
    q['question_id'] is String &&
    q['exam_id'] is String &&
    q['exam_subject_id'] is String &&
    q['answer_key_version_id'] is String &&
    q['number'] is int &&
    (q['number'] as int) > 0 &&
    _pinned(q, 'paper') &&
    _pinned(q, 'solution');

const _actions = {'A': 'start', 'B': 'start_b', 'C': 'start_c'};
String _purpose(_Row q) {
  final label = q['purpose'];
  if (label == '같은 분야 다른 독해 연습') return '같은 분야의 다른 유형 연습';
  return label is String && label.trim().isNotEmpty
      ? label.trim()
      : '같은 유형 더 풀기';
}

bool _playable(_Row q) =>
    q['playable'] != false &&
    q['requires_audio'] != true &&
    !(q['subject'] == '영어' && q['domain'].toString().contains('듣기'));

bool _related(_Row q, _Row origin, String tier) {
  if (!_verified(q, origin) ||
      !_playable(origin) ||
      !_playable(q) ||
      (q['tier'] ?? 'A') != tier ||
      q['answer_key_version_id'] == origin['answer_key_version_id'] ||
      q['question_id'] == origin['question_id'] ||
      q['item_type'] == null) {
    return false;
  }
  final explained =
      q['reason'] is String && (q['reason'] as String).trim().isNotEmpty;
  if (tier != 'A') {
    return _actions.containsKey(tier) &&
        explained &&
        q['exam_id'] != origin['exam_id'] &&
        q['purpose'] is String &&
        (q['purpose'] as String).trim().isNotEmpty;
  }
  return origin['item_type'] == q['item_type'] &&
      (explained ||
          (q['unit'] != null &&
              origin['unit'] == q['unit'] &&
              _words(q['concepts']).any(_words(origin['concepts']).contains)));
}

Map<String, List<_Row>> _options(_Row i) {
  final choices = <String, List<_Row>>{};
  final seen = <String>{};
  for (final tier in _actions.keys) {
    final source = tier == 'A' ? i['related'] : i['alternatives']?[tier];
    final items = _rows(source)
        .where(
          (q) => _related(q, i, tier) && seen.add(q['question_id'] as String),
        )
        .take(5)
        .toList();
    if (items.isNotEmpty) choices[tier] = items;
  }
  return choices;
}

bool _validSet(_Row batch, _Row origin) {
  final qs = _rows(batch['questions']);
  final tier = batch['tier'] ?? 'A';
  return tier is String &&
      _actions.containsKey(tier) &&
      batch['id'] is String &&
      batch['origin'] == origin['question_id'] &&
      (qs.length == 3 || qs.length == 5) &&
      batch['done'] is int &&
      (batch['done'] as int) >= 0 &&
      (batch['done'] as int) <= qs.length &&
      batch['hits'] == qs.where((q) => q['correct'] == true).length &&
      qs.indexed.every((entry) {
        final (index, q) = entry;
        if (index >= (batch['done'] as int)) {
          return q['answer'] == null &&
              q['correct'] == null &&
              q['accepted'] == null;
        }
        final accepted = q['accepted'];
        return q['answer'] is int &&
            q['correct'] is bool &&
            accepted is List &&
            accepted.isNotEmpty &&
            accepted.every((n) => n is int);
      }) &&
      qs.map((i) => i['question_id']).toSet().length == qs.length &&
      qs.every(
        (q) =>
            _related(q, origin, tier) &&
            (tier == 'A' || q['purpose'] == batch['purpose']),
      );
}

String _topic(_Row q) => <String>{
  if (q['unit'] case final String unit when unit.isNotEmpty) unit,
  if (q['item_type'] case final String type when type.isNotEmpty) type,
}.join(' · ');

String _details(_Row q) => <String>{
  if (q['variant'] case final String variant when variant.isNotEmpty) variant,
  ..._words(q['fields']),
  ..._words(q['genres']),
  if (q['unit'] case final String unit) unit,
  ..._words(q['concepts']),
  if (q['item_type'] case final String type) type,
}.join(' · ');

Future<void> _record(WidgetRef ref, _Row args, String action) async {
  try {
    await ref.read(classifiedRpcProvider)({
      ...args,
      'p_action': action,
      'p_request': const Uuid().v4(),
    });
  } catch (_) {
    // An unavailable usage event must never block the authenticated practice flow.
  }
}

String _day(_Row x) =>
    DateTime.parse(x['at'] as String)
        .toUtc()
        .add(const Duration(hours: 9))
        .toIso8601String()
        .substring(0, 10);

final classifiedRpcProvider = Provider<Future<_Row> Function(_Row)>((ref) {
  final client = ref.watch(supabaseClientProvider);
  return (args) async {
    if (client == null || client.auth.currentUser?.id != args['p_owner']) {
      throw StateError('account');
    }
    final result = await client.rpc<_Row>(
      args.containsKey('p_action') ? 'app96_m9_session' : 'app96_m9',
      params: args,
    );
    if (client.auth.currentUser?.id != args['p_owner']) {
      throw StateError('account');
    }
    return result;
  };
});

final _analysis = FutureProvider.autoDispose.family<_Row, (String, String)>(
  (ref, k) =>
      ref.watch(classifiedRpcProvider)({'p_owner': k.$1, 'p_attempt': k.$2}),
  retry: (_, _) => null,
);

class ClassifiedPractice extends ConsumerWidget {
  const ClassifiedPractice({
    super.key,
    required this.attempt,
    required this.onAnswer,
  });
  final String attempt;
  final ValueChanged<int> onAnswer;
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final owner = ref.watch(authStateProvider).asData?.value.userId;
    if (owner == null) return const SizedBox.shrink();
    final p = _analysis((owner, attempt));
    return ref
        .watch(p)
        .when(
          skipLoadingOnReload: false,
          skipLoadingOnRefresh: false,
          loading: () => const LinearProgressIndicator(),
          error: (_, _) => TextButton(
            onPressed: () => ref.invalidate(p),
            child: const Text('단원 분석 다시 불러오기'),
          ),
          data: (d) => d['state'] == 'ready'
              ? _Panel(
                  key: ValueKey((owner, attempt, d['revision'])),
                  data: d,
                  owner: owner,
                  attempt: attempt,
                  onAnswer: onAnswer,
                )
              : const Text('분류 근거가 확인된 문항이 없어 단원 분석을 제공하지 않아요.'),
        );
  }
}

class _Panel extends ConsumerStatefulWidget {
  const _Panel({
    super.key,
    required this.data,
    required this.owner,
    required this.attempt,
    required this.onAnswer,
  });
  final _Row data;
  final String owner, attempt;
  final ValueChanged<int> onAnswer;
  @override
  ConsumerState<_Panel> createState() => _PanelState();
}

final classifiedSourceProvider =
    Provider.autoDispose<
      Future<PdfViewerRouteArgs?> Function(String, _Row, bool, VoidCallback)
    >((ref) {
      final account = ref.watch(authStateProvider).asData?.value.userId;
      final session = PracticePdfSession();
      ref.onDispose(session.close);
      final client = ref.watch(supabaseClientProvider);
      final resolver = ref.watch(trustedResolverProvider);
      return (owner, i, solution, onVerified) async {
        bool current() =>
            ref.mounted &&
            owner == account &&
            client?.auth.currentUser?.id == owner;
        if (!current()) return null;
        final type = solution ? 'answer_explanation' : 'question';
        final prefix = solution ? 'solution' : 'paper';
        final files = await SupabaseResourceRepository(client!)
            .fetchForContent(i['exam_id'] as String);
        if (!current()) return null;
        final matches = files.where(
          (r) =>
              r.id == i['${prefix}_id'] &&
              r.examSubjectId ==
                  (i['${prefix}_subject_id'] ?? i['exam_subject_id']) &&
              !r.title.contains('짝수형') &&
              r.resourceType == type,
        );
        if (matches.length != 1) throw StateError('PAPER_UNAVAILABLE');
        final file = matches.single;
        final ephemeral = resolverCapable(file);
        final uri = ephemeral ? await resolver.resolve(file.id) : file.openUri;
        if (!current()) return null;
        if (uri == null || (!ephemeral && !file.isPdf)) {
          throw StateError('pdf');
        }
        return PdfViewerRouteArgs(
          title: '${i["subject"]} · ${i["number"]}번',
          contentSlug: i['slug'] as String,
          resourceId: file.id,
          resourceType: type,
          ephemeral: ephemeral,
          resolverResourceId: ephemeral ? file.id : null,
          pageHint: (
            i['${prefix}_sha256'] as String,
            (i['${prefix}_page'] as int?) ?? 1,
          ),
          requireVerifiedPaper: true,
          practiceSession: session,
          numberBox: i['${prefix}_page'] == null
              ? null
              : _numberBox(i['${prefix}_box']),
          passagePage: solution ? null : i['passage_page'] as int?,
          onVerified: onVerified,
          delivery: ResourceDelivery(
            kind: ResourceDeliveryKind.externalFile,
            uri: uri,
            label: solution ? '해설' : '문제지',
            description: '',
          ),
        );
      };
    });

final classifiedPaperProvider =
    Provider.autoDispose<
      Future<bool> Function(BuildContext, String, _Row, bool)
    >((ref) {
      final resolve = ref.watch(classifiedSourceProvider);
      return (context, owner, i, solution) async {
        var verified = false;
        try {
          final args = await resolve(owner, i, solution, () => verified = true);
          if (args == null || !context.mounted || !ref.mounted) return false;
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Consumer(
                builder: (context, viewerRef, _) {
                  if (viewerRef.watch(authStateProvider).asData?.value.userId !=
                      owner) {
                    return const Scaffold(
                      body: SafeArea(child: Text('계정을 확인해 주세요.')),
                    );
                  }
                  return PdfViewerPage(args: args);
                },
              ),
            ),
          );
          return verified && ref.mounted;
        } catch (_) {
          if (context.mounted && ref.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('원본 자료를 열 수 없어요. 연결을 확인해 주세요.')),
            );
          }
          return false;
        }
      };
    });

class _PanelState extends ConsumerState<_Panel> {
  String? selectedAxis, label;
  final _axesViewed = <String>{};
  bool details = false, allGroups = false;
  final _requests = <(String, String, int), String>{};
  final _choice = <String, String>{};
  bool starting = false;
  String get revision => widget.data['revision'] as String;
  bool _current() =>
      mounted &&
      ref.read(authStateProvider).asData?.value.userId == widget.owner;

  _Row _params(String origin) => {
    'p_owner': widget.owner,
    'p_attempt': widget.attempt,
    'p_origin': origin,
    'p_revision': revision,
  };

  Future<bool> _open(_Row i, bool solution) =>
      ref.read(classifiedPaperProvider)(context, widget.owner, i, solution);

  Future<void> _start(_Row origin, String tier, int size) async {
    if (starting || !_current()) return;
    setState(() => starting = true);
    final id = origin['question_id'] as String;
    final request = _requests.putIfAbsent((
      id,
      tier,
      size,
    ), () => const Uuid().v4());
    try {
      final batch = await ref.read(classifiedRpcProvider)({
        ..._params(id),
        'p_request': request,
        'p_action': _actions[tier],
        'p_size': size,
      });
      if (!_current()) return;
      if (!_validSet(batch, origin) ||
          (batch['tier'] ?? 'A') != tier ||
          _rows(batch['questions']).length != size) {
        throw StateError('set');
      }
      _requests.remove((id, tier, size));
      setState(() => starting = false);
      await _resume(batch, origin);
    } catch (_) {
      if (mounted && _current()) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('세트를 시작하지 못했어요. 잠시 후 다시 시도해 주세요.')),
        );
      }
    } finally {
      if (mounted) setState(() => starting = false);
    }
  }

  Future<void> _resume(_Row batch, _Row origin) async {
    final questions = _rows(batch['questions']);
    final done = batch['done'] as int;
    await _practice(
      origin,
      done == questions.length ? questions.last : questions[done],
      batch: batch,
    );
  }

  Future<void> _practice(_Row origin, _Row selected, {_Row? batch}) async {
    if (!_current()) return;
    final followUp = await Navigator.of(context).push<String>(
      MaterialPageRoute(
        builder: (_) => _Solve(
          params: _params(origin['question_id'] as String),
          origin: origin,
          batch: batch,
          item: selected,
        ),
      ),
    );
    if (!_current()) return;
    final choices = _options(origin)[followUp];
    if (choices != null && choices.isNotEmpty && followUp != null) {
      final used = _rows(batch?['questions'])
          .map((q) => q['question_id'])
          .toSet();
      final fresh = choices
          .where((q) => !used.contains(q['question_id']))
          .toList();
      if (fresh.isNotEmpty && fresh.length < 3) {
        await _practice(origin, fresh.first);
      } else if (choices.length >= 3) {
        await _start(origin, followUp, choices.length == 5 ? 5 : 3);
      } else {
        await _practice(origin, choices.first);
      }
    } else {
      ref.invalidate(_analysis((widget.owner, widget.attempt)));
    }
  }

  Widget _question(_Row i) {
    final practice = _rows(i['practice']);
    final choices = _options(i);
    final id = i['question_id'] as String;
    final tier = choices.containsKey(_choice[id])
        ? _choice[id]!
        : choices.keys.firstOrNull;
    final related = choices[tier] ?? const <_Row>[];
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('${i["title"]} · ${i["number"]}번'),
      subtitle: Text(
        [
          if (_topic(i).isNotEmpty) _topic(i),
          if (i['current'] == false) '오답 또는 미응답',
        ].join(' · '),
      ),
      children: [
        Wrap(
          children: [
            TextButton(
              onPressed: () => _open(i, false),
              child: const Text('원본 문제지'),
            ),
            if (i['current'] != null)
              TextButton(
                onPressed: () => widget.onAnswer(i['number'] as int),
                child: const Text('내 답 확인'),
              ),
            TextButton(
              onPressed: () => _open(i, true),
              child: const Text('해설 보기'),
            ),
          ],
        ),
        if (i['current'] == false && !_playable(i))
          Text(
            i['requires_audio'] == true
                ? '듣기 문항은 분석에만 사용해요.'
                : '필요한 자료를 확인할 수 없어 연습을 시작할 수 없어요.',
          ),
        if (i['current'] == false && _playable(i)) ...[
          FilledButton(
            onPressed: () => _practice(i, i),
            child: const Text('틀린 문제 다시 풀기'),
          ),
          if (tier != null) ...[
            const SizedBox(height: 12),
            const Text('연습 목적', style: AppTokens.cardTitle),
            for (final entry in choices.entries)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Semantics(
                  selected: tier == entry.key,
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      alignment: Alignment.centerLeft,
                      minimumSize: const Size.fromHeight(48),
                      backgroundColor: tier == entry.key
                          ? AppTokens.primarySoft
                          : null,
                    ),
                    onPressed: starting
                        ? null
                        : () => setState(() => _choice[id] = entry.key),
                    child: Row(
                      children: [
                        Icon(
                          tier == entry.key
                              ? Icons.radio_button_checked
                              : Icons.radio_button_unchecked,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${_purpose(entry.value.first)} · ${entry.value.length}문항',
                            softWrap: true,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
          if (tier != null && related.length >= 3) ...[
            const SizedBox(height: 12),
            const Text('맞춤 문제 세트', style: AppTokens.cardTitle),
            Wrap(
              spacing: 8,
              children: [
                for (final size in [3, 5])
                  if (related.length >= size)
                    OutlinedButton(
                      onPressed: starting ? null : () => _start(i, tier, size),
                      child: Text('$size문항 시작'),
                    ),
              ],
            ),
          ],
          for (final q in related)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('연계 문제 더 풀기 · ${q["title"]} ${q["number"]}번'),
              subtitle: Text(
                '${q["reason"] ?? "같은 단원·유형 · ${_words(q["concepts"]).where(_words(i["concepts"]).contains).join(", ")}"} · ${q["fresh"] == true ? "풀이 기록 없음" : "풀어본 문제"}',
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _practice(i, q),
            ),
        ],
        for (final related in [false, true])
          if (practice.any((p) => p['related'] == related))
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                '${related ? "추가 연습" : "다시 풀기"} · ${practice.where((p) => p["related"] == related).map((p) => "${_day(p)} ${p['correct'] == true ? '정답' : '오답'}").join(" → ")}',
              ),
            ),
      ],
    );
  }

  Widget _sets(List<_Row> items) {
    final origins = {
      for (final i in items)
        if (i['current'] == false) i['question_id']: i,
    };
    final batches = _rows(widget.data['sets']);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final batch in batches)
          if (origins[batch['origin']] case final origin?
              when _validSet(batch, origin))
            if ((batch['done'] as int) < _rows(batch['questions']).length)
              OutlinedButton.icon(
                icon: const Icon(Icons.play_arrow),
                label: Text(
                  '${origin["number"]}번 연계 · ${batch["done"]}/${_rows(batch["questions"]).length}문항 이어 풀기 · ${_purpose(batch)}',
                ),
                onPressed: () {
                  UsageActions.record(context, AnalyticsEvents.m9Resume);
                  _resume(batch, origin);
                },
              )
            else
              TextButton(
                onPressed: () => _resume(batch, origin),
                child: Text(
                  '${origin["number"]}번 연계 완료 · ${_purpose(batch)} · ${batch["done"]}문항 중 ${batch["hits"]}문항 정답 · 연습 결과 확인',
                ),
              ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(classifiedPaperProvider);
    final d = widget.data;
    final covered = d['covered'] as int;
    final evidence = observe(
      'M9',
      covered,
      '시험별 첫 응시',
      [(widget.attempt, d['revision'] as String?)],
      samples: covered,
      partial: covered < (d['total'] as int),
      verifiedClassification: true,
    );
    if (evidence.value == null) return const Text('아직 분류할 수 있는 기록이 없어요.');
    final items = _rows(d['items']);
    final available = _rows(d['groups']);
    final itemIds = items.map((i) => i['question_id']).toSet();
    if (available.isEmpty ||
        items.isEmpty ||
        itemIds.length != items.length ||
        items.any((i) => !_verified(i, d)) ||
        available.any(
          (g) =>
              _rows(g['trend'])
                  .any((t) => !itemIds.containsAll(_words(t['ids']))),
        )) {
      return const Text('문항의 분류 근거를 다시 확인하고 있어요.');
    }
    final analysis = PracticeAnalysis(d['subject'] as String, available);
    final axes = analysis.axes;
    final axis = axes.contains(selectedAxis) ? selectedAxis! : axes.first;
    // Keep the server's stable accuracy/label order, including ties.
    final groups = available.where((r) => r['axis'] == axis).toList();
    final assessment = PracticeAssessment.from(groups);
    final active = groups.where((g) => g['label'] == label).firstOrNull;
    final activeName = active == null
        ? null
        : analysis.text(axis, active['label'] as String);
    final trend = _rows(active?['trend']);
    final ids = trend.expand((r) => _words(r['ids'])).toSet();
    final shown =
        items
            .where(
              (i) => active == null
                  ? i['current'] == false
                  : ids.contains(i['question_id']),
            )
            .toList()
          ..sort(
            (a, b) => (a['current'] == false ? 0 : 1).compareTo(
              b['current'] == false ? 0 : 1,
            ),
          );
    final summary = groups.length > 4 && !allGroups
        ? [groups.first, groups[1], groups[groups.length - 2], groups.last]
        : groups;
    final overall = d['overall'] as _Row?;
    final accuracy = overall?['accuracy'];
    final missed = items.where((i) => i['current'] == false).length;
    void select(_Row row) {
      setState(() {
        if (!summary.contains(row)) allGroups = true;
        label = label == row['label'] ? null : row['label'] as String;
      });
    }

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${d["subject"]} · 문항별 학습 분석', style: AppTokens.sectionTitle),
            const SizedBox(height: 8),
            DecoratedBox(
              decoration: BoxDecoration(
                color: AppTokens.primarySoft,
                borderRadius: BorderRadius.circular(AppTokens.radiusMd),
              ),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (accuracy is num &&
                        overall?['n'] == covered &&
                        covered > 0) ...[
                      Wrap(
                        spacing: 10,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text('전체 정답률', style: AppTokens.cardTitle),
                          Text(
                            '$accuracy%',
                            style: AppTokens.pageTitle.copyWith(
                              color: AppTokens.primaryInk,
                            ),
                          ),
                          Text(
                            '${overall?["hits"]}/$covered문항 정답',
                            style: AppTokens.secondary,
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      LinearProgressIndicator(
                        value: accuracy / 100,
                        minHeight: 8,
                        borderRadius: BorderRadius.circular(8),
                        color: AppTokens.primary,
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      '분석 대상 문항 $covered/${d["total"]}개 (${d["coverage"]}%)',
                      style: AppTokens.body,
                    ),
                    Text(
                      '${d["curriculum"]} 개정 · 시험별 첫 응시 ${d["tests"]}회',
                      style: AppTokens.secondary,
                    ),
                  ],
                ),
              ),
            ),
            _sets(items),
            const ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('분석 기준', style: AppTokens.secondary),
              children: [
                Text(
                  '정답률과 오답률은 분석 대상 문항을 기준으로 해요. 미응답은 오답 수에서 빼고 여러 분류에 속한 문제는 전체에서 한 번만 세요. 다시 풀기와 추가 연습은 따로 봐요.',
                  style: AppTokens.secondary,
                ),
                SizedBox(height: 8),
                Text(
                  '시험 3회, 10문항 이상인 항목이 두 개 이상일 때 비교해요. 정답률 90% 이상인 항목에서 강점을 찾고, 70% 미만이면서 두 시험 이상에서 틀린 항목만 보완할 영역으로 보여 드려요.',
                  style: AppTokens.secondary,
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final name in details ? axes : analysis.primary)
                  ChoiceChip(
                    labelStyle: AppTokens.secondary.copyWith(
                      fontFamily: 'Pretendard',
                      fontWeight: FontWeight.w600,
                    ),
                    label: Text(analysis.name(name)),
                    selected: axis == name,
                    onSelected: (_) => setState(() {
                      if (axis != name && _axesViewed.add(name)) {
                        UsageActions.record(
                          context,
                          AnalyticsEvents.m9AnalysisDetail,
                        );
                      }
                      selectedAxis = name;
                      label = null;
                      allGroups = false;
                    }),
                  ),
                if (axes.length > analysis.primary.length)
                  TextButton(
                    onPressed: () => setState(() {
                      details = !details;
                      if (!details && !analysis.primary.contains(axis)) {
                        selectedAxis = null;
                        label = null;
                        allGroups = false;
                      }
                    }),
                    child: Text(details ? '기본 분류' : '분류 더 보기'),
                  ),
              ],
            ),
            if (assessment.message case final String message)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8),
                child: Text(message, style: AppTokens.secondary),
              ),
            for (final (tag, row) in [
              ('강점', assessment.strong),
              ('보완할 영역', assessment.review),
            ])
              if (row != null)
                TextButton.icon(
                  style: TextButton.styleFrom(alignment: Alignment.centerLeft),
                  onPressed: () => select(row),
                  icon: Icon(
                    tag == '강점' ? Icons.star_outline : Icons.flag_outlined,
                  ),
                  label: Text(
                    '$tag · ${analysis.text(axis, row["label"] as String)} ${row["accuracy"]}% · ${row["n"]}문항',
                  ),
                ),
            const SizedBox(height: 6),
            if (summary.length < groups.length)
              const Text(
                '주요 항목 · 정답률이 낮은 2개와 높은 2개를 보여 드려요.',
                style: AppTokens.secondary,
              ),
            for (final (index, g) in summary.indexed) ...[
              if (index == 2 && summary.length < groups.length) const Divider(),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.all(12),
                    backgroundColor: active == g ? AppTokens.primarySoft : null,
                  ),
                  onPressed: () => select(g),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        '${active == g ? "✓ " : ""}${analysis.text(axis, g["label"] as String)} · ${g["n"]}문항${PracticeAssessment.sufficient(g) ? "" : " · 표본 적음"}',
                        style: AppTokens.cardTitle.copyWith(
                          color: AppTokens.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          Expanded(
                            child: Opacity(
                              opacity: PracticeAssessment.sufficient(g)
                                  ? 1
                                  : .45,
                              child: LinearProgressIndicator(
                                value: (g['accuracy'] as num) / 100,
                                minHeight: 7,
                                borderRadius: BorderRadius.circular(8),
                                color: AppTokens.primary,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            '${g["accuracy"]}%',
                            semanticsLabel: '정답률 ${g["accuracy"]}%',
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
            if (groups.length > 4)
              TextButton(
                onPressed: () => setState(() {
                  allGroups = !allGroups;
                  label = null;
                }),
                child: Text(
                  allGroups
                      ? '요약 보기'
                      : '${analysis.name(axis)} ${groups.length}개 보기',
                ),
              ),
            if (active != null) ...[
              Text(
                '$activeName · 정답률 ${active["accuracy"]}%',
                style: AppTokens.cardTitle,
              ),
              Text(
                '오답 ${active["misses"] ?? 0}문항 (${active["wrong_rate"]}%) · 미응답 ${active["blanks"]}문항 · 감점 ${active["loss"]}점',
              ),
              Text('${active["tests"]}회 중 오답이 나온 시험 ${active["wrong_tests"]}회'),
              for (final r in trend)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${_day(r)} · 정답률 ${r["accuracy"]}% (${r["n"]}문항)'),
                      LinearProgressIndicator(
                        value: (r['accuracy'] as num) / 100,
                        color: AppTokens.primary,
                      ),
                    ],
                  ),
                ),
            ],
            _Growth(
              key: ValueKey((axis, label)),
              entries: _rows((active ?? d)['growth']),
              label: activeName,
            ),
            Text(
              active == null ? '이번 시험 오답·미응답 $missed문항' : '$activeName 문항',
              style: AppTokens.cardTitle,
            ),
            if (shown.isEmpty) const Text('해당하는 문항이 없어요.'),
            for (final item in shown)
              KeyedSubtree(
                key: ValueKey(item['question_id']),
                child: _question(item),
              ),
          ],
        ),
      ),
    );
  }
}

class _Growth extends StatelessWidget {
  const _Growth({super.key, required this.entries, this.label});
  final List<_Row> entries;
  final String? label;
  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('${label ?? "전체"} 연습 결과', style: AppTokens.cardTitle),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final e in entries) ...[
          Text(
            e['related'] == true ? '연계 문제' : '다시 풀기',
            style: AppTokens.cardTitle,
          ),
          if ((e['n'] as int) > 0) ...[
            Text(
              '${e["n"]}문항 · 정답 ${e["hits"]}문항 · 오답 ${e["n"] - e["hits"]}문항',
            ),
            Text('정답률 ${e["accuracy"]}% · 감점 ${e["loss"]}점'),
            LinearProgressIndicator(
              value: (e['accuracy'] as num) / 100,
              color: AppTokens.primary,
            ),
            if (e['recent'] is List && (e['recent'] as List).isNotEmpty)
              Text(
                '최근 풀이 · ${(e["recent"] as List).map((v) => v == true ? "정답" : "오답").join(" → ")}',
              ),
          ] else
            const Text('아직 연습 기록이 없어요.'),
          if (_words(e['repeated']).isNotEmpty)
            Text('반복 오답 · ${_words(e["repeated"]).join(", ")}'),
          if (_words(e['untried']).isNotEmpty)
            Text('아직 연습하지 않은 유형 · ${_words(e["untried"]).join(", ")}'),
          const SizedBox(height: 8),
        ],
        const Text(
          '문제마다 난이도가 달라요. 정답률만으로 실력의 변화를 판단하기 어려워요.',
          style: AppTokens.secondary,
        ),
      ],
    );
  }
}

class _Solve extends ConsumerStatefulWidget {
  const _Solve({
    required this.params,
    required this.origin,
    required this.item,
    this.batch,
  });
  final _Row params, origin, item;
  final _Row? batch;
  @override
  ConsumerState<_Solve> createState() => _SolveState();
}

class _SolveState extends ConsumerState<_Solve> {
  bool summary = false, reviewing = false;
  int? answer;
  bool busy = false, failed = false, verified = false;
  String request = const Uuid().v4();
  _Row? result;
  late _Row? batch = widget.batch;
  late _Row item = widget.item;
  String get owner => widget.params['p_owner'] as String;
  bool _current() =>
      mounted && ref.read(authStateProvider).asData?.value.userId == owner;

  _Row get params => {
    ...widget.params,
    'p_question': item['question_id'],
    if (batch != null) 'p_set': batch!['id'],
  };
  bool get related => item['question_id'] != widget.origin['question_id'];

  @override
  void initState() {
    super.initState();
    summary = batch != null && done == questions.length;
    if (related && !summary) unawaited(_record(ref, params, 'select'));
  }

  void next() {
    final questions = _rows(batch!['questions']);
    final done = batch!['done'] as int;
    if (done >= questions.length || result == null || busy) return;
    setState(() {
      item = questions[done];
      answer = null;
      request = const Uuid().v4();
      result = null;
      verified = false;
      failed = false;
    });
    unawaited(_record(ref, params, 'select'));
  }

  bool get deferredSolution {
    final done = batch?['done'] as int? ?? 0;
    return _rows(batch?['questions'])
        .skip(done)
        .any(
          (q) =>
              q['solution_id'] == item['solution_id'] ||
              q['solution_sha256'] == item['solution_sha256'],
        );
  }

  Future<void> open(bool solution) async {
    if (!_current() ||
        busy ||
        (solution && (result == null || deferredSolution))) {
      return;
    }
    final ok = await ref.read(classifiedPaperProvider)(
      context,
      owner,
      item,
      solution,
    );
    if (!_current()) return;
    if (!ok) return;
    if (solution) {
      unawaited(_record(ref, params, 'solution'));
    } else {
      _verifiedPaper();
    }
  }

  Future<void> submit() async {
    if (!verified || busy || answer == null || result != null || !_current()) {
      return;
    }
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      final data = await ref.read(classifiedRpcProvider)({
        ...params,
        if (batch != null) 'p_action': 'submit',
        'p_request': request,
        'p_answer': answer,
      });
      if (data['state'] != 'graded' ||
          data['correct'] is! bool ||
          data['accepted'] is! List ||
          (data['accepted'] as List).isEmpty) {
        throw StateError('classification');
      }
      if (!_current()) return;
      if (batch case final current?) {
        final updated = data['set'] as _Row;
        if (!_validSet(updated, widget.origin) ||
            updated['id'] != current['id'] ||
            (updated['tier'] ?? 'A') != (current['tier'] ?? 'A') ||
            updated['done'] != current['done'] + 1 ||
            _rows(updated['questions'])[done]['answer'] != answer ||
            _rows(updated['questions'])[done]['correct'] != data['correct'] ||
            _rows(updated['questions']).length !=
                _rows(current['questions']).length ||
            _rows(current['questions']).indexed.any(
              (e) =>
                  e.$2['question_id'] !=
                  _rows(updated['questions'])[e.$1]['question_id'],
            )) {
          throw StateError('set');
        }
        batch = updated;
      }
      setState(() {
        result = data;
        failed = false;
      });
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void _review(_Row q) {
    if (!_current() || busy || q['correct'] is! bool) return;
    setState(() {
      item = q;
      result = q;
      answer = q['answer'] as int;
      verified = false;
      reviewing = true;
      summary = false;
    });
  }

  void _verifiedPaper() {
    if (!_current() || verified) return;
    setState(() => verified = true);
    unawaited(_record(ref, params, 'open'));
  }

  List<_Row> get questions => _rows(batch?['questions']);
  int get done => batch?['done'] as int? ?? 0;

  Widget _summary() {
    final total = questions.length;
    final hits = batch!['hits'] as int;
    final rate = hits / total;
    final wrong = questions.where((q) => q['correct'] == false);
    final choices = _options(widget.origin);
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(_purpose(batch!), style: AppTokens.sectionTitle),
          const Text('모의고사 성적과 따로 기록해요.', style: AppTokens.secondary),
          const SizedBox(height: 16),
          Center(
            child: SizedBox.square(
              dimension: 134,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Positioned.fill(
                    child: CircularProgressIndicator(
                      value: rate,
                      strokeWidth: 9,
                      backgroundColor: AppTokens.primarySoft,
                      color: AppTokens.primary,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Text('정답률', style: AppTokens.secondary),
                          Text(
                            '${(rate * 100).round()}%',
                            style: AppTokens.pageTitle.copyWith(
                              color: AppTokens.primaryInk,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            '$total문항 중 $hits문항 정답',
            textAlign: TextAlign.center,
            style: AppTokens.cardTitle,
          ),
          Text(
            '다시 확인할 문제 · ${wrong.length}문항',
            textAlign: TextAlign.center,
            style: AppTokens.secondary,
          ),
          const SizedBox(height: 8),
          for (final (index, q) in questions.indexed)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: _mark(index, q, false),
              title: Text(_topic(q), style: AppTokens.cardTitle),
              subtitle: Text('${q["title"]} · ${q["number"]}번'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => _review(q),
            ),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: const Text('상세 결과'),
            children: [Text('감점 ${batch!["loss"]}점')],
          ),
          if (wrong.isNotEmpty)
            FilledButton(
              onPressed: () => _review(wrong.first),
              child: const Text('틀린 문제 다시 확인'),
            ),
          if (choices.isNotEmpty)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 8),
              child: Text(
                '다음 연습에는 풀어본 문제가 포함될 수 있어요.',
                style: AppTokens.secondary,
              ),
            ),
          for (final entry in choices.entries)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context, entry.key),
                child: Text(_purpose(entry.value.first)),
              ),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('학습 분석으로 돌아가기'),
          ),
        ],
      ),
    );
  }

  Widget _mark(int index, _Row q, bool current) {
    final status = q['correct'];
    final color = switch (status) {
      true => AppTokens.analysisCorrect,
      false => AppTokens.analysisLoss,
      _ => current ? AppTokens.primaryInk : AppTokens.textSecondary,
    };
    final label = switch (status) {
      true => '정답',
      false => '오답',
      _ => '미제출',
    };
    return Semantics(
      label: '${index + 1}번째 문제 $label',
      selected: current,
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(
          color: color.withValues(alpha: current ? .14 : .07),
          border: Border.all(color: current ? color : Colors.transparent),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${index + 1}',
              style: AppTokens.secondary.copyWith(
                color: color,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (status != null)
              Icon(
                status == true ? Icons.circle_outlined : Icons.close,
                color: color,
                size: 16,
              ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    final total = questions.length;
    final index = questions.indexWhere(
      (q) => q['question_id'] == item['question_id'],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (batch != null) ...[
          Wrap(
            spacing: 12,
            runSpacing: 4,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  '현재 ${index + 1} / $total · 완료 $done문항 · ${(100 * done / total).round()}%',
                  style: AppTokens.secondary,
                ),
              ),
              Wrap(
                spacing: 3,
                children: [
                  for (final (n, q) in questions.indexed)
                    _mark(n, q, n == index),
                ],
              ),
            ],
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: done / total,
            borderRadius: BorderRadius.circular(4),
          ),
          const SizedBox(height: 6),
        ],
        Text(
          '${item["number"]}번 · ${item["item_type"] ?? _topic(item)}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: AppTokens.cardTitle,
        ),
        if (item['passage_group'] != null && item['passage_page'] == null)
          const Text('전체 시험지에서 공통 지문도 함께 확인하세요.', style: AppTokens.secondary),
      ],
    );
  }

  void _source() {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        scrollable: true,
        title: Text('${item["title"]} · ${item["subject"]} ${item["number"]}번'),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_details(item)),
            if (item['reason'] case final String reason) Text(reason),
            const SizedBox(height: 10),
            const Text('연습은 모의고사 성적에 포함되지 않아요.'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('닫기'),
          ),
        ],
      ),
    );
  }

  Widget _choice(int n, bool enabled) {
    final selected = answer == n;
    final correct = (result?['accepted'] as List?)?.contains(n) == true;
    final color = correct
        ? AppTokens.analysisCorrect
        : selected
        ? (result == null ? AppTokens.primaryInk : AppTokens.analysisLoss)
        : AppTokens.textSecondary;
    final marked = selected || correct;
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2),
        child: Semantics(
          selected: selected,
          label: [if (selected) '내 답', if (correct) '정답'].join(' '),
          child: OutlinedButton(
            onPressed: enabled ? () => setState(() => answer = n) : null,
            style: OutlinedButton.styleFrom(
              padding: EdgeInsets.zero,
              foregroundColor: color,
              disabledForegroundColor: color,
              backgroundColor: color.withValues(alpha: marked ? .11 : 0),
              disabledBackgroundColor: color.withValues(
                alpha: marked ? .11 : 0,
              ),
              side: BorderSide(
                color: marked ? color : AppTokens.divider,
                width: marked ? 2 : 1,
              ),
            ),
            child: Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                if (marked && result != null)
                  Icon(
                    correct ? Icons.check : Icons.close,
                    color: color,
                    size: 16,
                  ),
                Text('$n번', style: AppTokens.cardTitle.copyWith(color: color)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _answers() {
    final numeric = item['answer_type'] == 'numeric';
    final suffix = numeric ? '' : '번';
    final enabled = verified && !busy && result == null && !failed;
    final correct = result?['correct'] == true;
    final color = correct ? AppTokens.analysisCorrect : AppTokens.analysisLoss;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (numeric && result == null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: TextField(
              key: ValueKey(item['question_id']),
              enabled: enabled,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: '단답형 답안',
                hintText: '0~999 사이의 정수',
                border: OutlineInputBorder(),
                isDense: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(3),
              ],
              onChanged: (v) => setState(() => answer = int.tryParse(v)),
            ),
          )
        else if (!numeric)
          Row(children: [for (int n = 1; n <= 5; n++) _choice(n, enabled)]),
        if (result == null)
          FilledButton(
            onPressed: !verified || busy || answer == null ? null : submit,
            child: Text(
              busy
                  ? '채점 중'
                  : failed
                  ? '같은 답으로 다시 요청'
                  : '채점하기',
            ),
          ),
        if (failed) const Text('저장 여부를 확인하지 못했어요. 같은 요청으로 다시 시도해 주세요.'),
        if (result case final r?) ...[
          Semantics(
            liveRegion: true,
            child: Wrap(
              spacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Icon(
                  correct ? Icons.check_circle : Icons.cancel,
                  color: color,
                  size: 18,
                ),
                Text(
                  correct ? '정답입니다.' : '다시 확인해 보세요.',
                  style: AppTokens.cardTitle.copyWith(color: color),
                ),
                Text(
                  '내 답 $answer$suffix',
                  style: AppTokens.secondary.copyWith(color: color),
                ),
                Text(
                  '정답 ${(r["accepted"] as List).join(", ")}$suffix',
                  style: AppTokens.cardTitle.copyWith(
                    color: AppTokens.analysisCorrect,
                  ),
                ),
              ],
            ),
          ),
          if (deferredSolution)
            const Text(
              '같은 해설을 쓰는 문제를 모두 푼 뒤 해설을 열 수 있어요.',
              style: AppTokens.secondary,
            ),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            children: [
              if (!deferredSolution)
                OutlinedButton(
                  onPressed: () => open(true),
                  child: const Text('해설 보기'),
                ),
              if (batch != null && done < questions.length)
                FilledButton(onPressed: next, child: const Text('다음 문제'))
              else if (batch != null)
                FilledButton(
                  onPressed: () => setState(() => summary = true),
                  child: const Text('연습 결과 확인'),
                )
              else
                FilledButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('연습 결과 확인'),
                ),
            ],
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authStateProvider).asData?.value.userId != owner) {
      return const Scaffold(body: SafeArea(child: Text('계정을 확인해 주세요.')));
    }
    ref.watch(classifiedPaperProvider);
    return PopScope(
      canPop: !busy && (!reviewing || summary),
      onPopInvokedWithResult: (popped, _) {
        if (!popped && reviewing && !busy) setState(() => summary = true);
      },
      child: Scaffold(
        appBar: AppBar(
          titleSpacing: 0,
          title: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              summary
                  ? '연습 결과'
                  : related
                  ? _purpose(item)
                  : '틀린 문제 다시 풀기',
              style: AppTokens.cardTitle.copyWith(
                fontFamily: 'Pretendard',
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          actions: [
            if (!summary) ...[
              IconButton(
                tooltip: '시험 출처',
                onPressed: _source,
                icon: const Icon(Icons.info_outline),
              ),
              IconButton(
                tooltip: '전체 시험지',
                onPressed: busy ? null : () => open(false),
                icon: const Icon(Icons.open_in_full),
              ),
            ],
          ],
        ),
        body: SafeArea(
          child: summary
              ? _summary()
              : LayoutBuilder(
                  builder: (context, box) {
                    final compact = box.maxHeight < 420;
                    Widget section(Widget child, double portion) =>
                        ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: box.maxHeight * portion,
                          ),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 5,
                            ),
                            child: child,
                          ),
                        );
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (!compact) section(_header(), .23),
                        if (item['paper_page'] == null)
                          Text(
                            '첫 쪽에서 열려요. ${item["number"]}번을 직접 찾아 주세요.',
                            style: AppTokens.secondary,
                          ),
                        Expanded(
                          child: _InlineQuestion(
                            key: ValueKey(item['question_id']),
                            owner: owner,
                            item: item,
                            onVerified: _verifiedPaper,
                            onFallback: () => open(false),
                          ),
                        ),
                        section(_answers(), compact ? .48 : .39),
                      ],
                    );
                  },
                ),
        ),
      ),
    );
  }
}

class _InlineQuestion extends ConsumerStatefulWidget {
  const _InlineQuestion({
    super.key,
    required this.owner,
    required this.item,
    required this.onVerified,
    required this.onFallback,
  });
  final String owner;
  final _Row item;
  final VoidCallback onVerified, onFallback;

  @override
  ConsumerState<_InlineQuestion> createState() => _InlineQuestionState();
}

class _InlineQuestionState extends ConsumerState<_InlineQuestion> {
  int attempt = 0;
  late Future<PdfViewerRouteArgs?> source = resolve();
  void retry() => setState(() {
    attempt++;
    source = resolve();
  });
  Future<PdfViewerRouteArgs?> resolve() {
    final generation = attempt;
    return ref.read(classifiedSourceProvider)(
      widget.owner,
      widget.item,
      false,
      () {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && generation == attempt) widget.onVerified();
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<PdfViewerRouteArgs?>(
    key: ValueKey(attempt),
    future: source,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.data case final args?) {
        return PdfViewerPage(
          args: args,
          embedded: true,
          onPracticeRetry: retry,
        );
      }
      return PracticePaperError(
        unavailable:
            snapshot.error is StateError &&
            (snapshot.error as StateError).message == 'PAPER_UNAVAILABLE',
        onRetry: retry,
        fallback: OutlinedButton.icon(
          onPressed: widget.onFallback,
          icon: const Icon(Icons.description_outlined),
          label: const Text('문제지 열기'),
        ),
      );
    },
  );
}
