import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../../core/supabase/supabase_providers.dart';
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
      qs.map((i) => i['question_id']).toSet().length == qs.length &&
      qs.every(
        (q) =>
            _related(q, origin, tier) &&
            (tier == 'A' || q['purpose'] == batch['purpose']),
      );
}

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

final classifiedPaperProvider =
    Provider.autoDispose<
      Future<bool> Function(BuildContext, String, _Row, bool)
    >((ref) {
      final account = ref.watch(authStateProvider).asData?.value.userId;
      final session = PracticePdfSession();
      ref.onDispose(session.close);
      final client = ref.watch(supabaseClientProvider);
      final resolver = ref.watch(trustedResolverProvider);
      return (context, owner, i, solution) async {
        if (owner != account) return false;
        var verified = false;
        bool current() =>
            context.mounted && client?.auth.currentUser?.id == owner;
        final type = solution ? 'answer_explanation' : 'question';
        final prefix = solution ? 'solution' : 'paper';
        try {
          final files = await SupabaseResourceRepository(client!)
              .fetchForContent(i['exam_id'] as String);
          if (!context.mounted || !current()) return false;
          final file = files.singleWhere(
            (r) =>
                r.id == i['${prefix}_id'] &&
                r.examSubjectId ==
                    (i['${prefix}_subject_id'] ?? i['exam_subject_id']) &&
                !r.title.contains('짝수형') &&
                r.resourceType == type,
          );
          final ephemeral = resolverCapable(file);
          final uri = ephemeral
              ? await resolver.resolve(file.id)
              : file.openUri;
          if (!context.mounted || !current()) return false;
          if (uri == null || (!ephemeral && !file.isPdf)) {
            throw StateError('pdf');
          }
          await Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => PdfViewerPage(
                args: PdfViewerRouteArgs(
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
                  onVerified: () => verified = true,
                  delivery: ResourceDelivery(
                    kind: ResourceDeliveryKind.externalFile,
                    uri: uri,
                    label: solution ? '해설' : '문제지',
                    description: '',
                  ),
                ),
              ),
            ),
          );
        } catch (_) {
          if (context.mounted && current()) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('원본 자료를 열 수 없어요. 연결을 확인해 주세요.')),
            );
          }
        }
        return verified && current();
      };
    });

class _PanelState extends ConsumerState<_Panel> {
  String? selectedAxis, label;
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
    if (done == questions.length) {
      ref.invalidate(_analysis((widget.owner, widget.attempt)));
      return;
    }
    await _practice(origin, questions[done], batch: batch);
  }

  Future<void> _practice(_Row origin, _Row selected, {_Row? batch}) async {
    if (!_current()) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => _Solve(
          params: _params(origin['question_id'] as String),
          origin: origin,
          batch: batch,
          item: selected,
        ),
      ),
    );
    if (_current()) ref.invalidate(_analysis((widget.owner, widget.attempt)));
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
        '${_details(i)}${i["current"] == false ? " · 오답 또는 미응답" : ""}',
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
          const Text('이 문제에 필요한 자료를 확인하고 있어요. 아직 연습을 시작할 수 없어요.'),
        if (i['current'] == false && _playable(i)) ...[
          FilledButton(
            onPressed: () => _practice(i, i),
            child: const Text('틀린 문제 다시 풀기'),
          ),
          if (tier != null) ...[
            const SizedBox(height: 12),
            const Text('연습 목적', style: AppTokens.cardTitle),
            Wrap(
              spacing: 6,
              children: [
                for (final entry in choices.entries)
                  ChoiceChip(
                    labelStyle: AppTokens.secondary.copyWith(
                      fontFamily: 'Pretendard',
                      fontWeight: FontWeight.w600,
                    ),
                    label: Text(
                      '${_purpose(entry.value.first)} · ${entry.value.length}문항',
                    ),
                    selected: tier == entry.key,
                    onSelected: starting
                        ? null
                        : (_) => setState(() => _choice[id] = entry.key),
                  ),
              ],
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
                onPressed: () => _resume(batch, origin),
              )
            else
              Text(
                '${origin["number"]}번 연계 완료 · ${_purpose(batch)} · ${batch["done"]}문항 중 ${batch["hits"]}문항 정답 · 감점 ${batch["loss"]}점',
                style: AppTokens.secondary,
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
    final names = available.map((g) => g['axis'] as String).toSet();
    final axes = <String>{
      for (final name in ['단원', '영역', '유형'])
        if (names.contains(name)) name,
      ...names,
    }.toList();
    final axis = axes.contains(selectedAxis) ? selectedAxis! : axes.first;
    // Keep the server's stable accuracy/label order, including ties.
    final groups = available.where((r) => r['axis'] == axis).toList();
    final ranked = groups
        .where((r) => (r['tests'] as int) >= 3 && (r['n'] as int) >= 10)
        .toList();
    final active = groups.where((g) => g['label'] == label).firstOrNull;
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
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${d["subject"]} · 문항별 학습 분석', style: AppTokens.sectionTitle),
            Text('${d["curriculum"]} 개정 · 시험별 첫 응시 ${d["tests"]}회'),
            Text('분류한 문항 $covered/${d["total"]}개 (${d["coverage"]}%)'),
            _sets(items),
            const ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: Text('분석 기준', style: AppTokens.secondary),
              children: [
                Text(
                  '정답률·오답률은 각 분류의 전체 문항 기준이에요. 미응답은 오답 수에서 제외해요. 여러 분류에 속한 문제도 전체 문항 수에서는 한 번만 세요. 다시 풀기와 추가 연습은 따로 봐요.',
                  style: AppTokens.secondary,
                ),
              ],
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final name in details ? axes : axes.take(3))
                  ChoiceChip(
                    labelStyle: AppTokens.secondary.copyWith(
                      fontFamily: 'Pretendard',
                      fontWeight: FontWeight.w600,
                    ),
                    label: Text(name),
                    selected: axis == name,
                    onSelected: (_) => setState(() {
                      selectedAxis = name;
                      label = null;
                      allGroups = false;
                    }),
                  ),
                if (axes.length > 3)
                  TextButton(
                    onPressed: () => setState(() {
                      details = !details;
                      if (!details && !axes.take(3).contains(axis)) {
                        selectedAxis = null;
                        label = null;
                        allGroups = false;
                      }
                    }),
                    child: Text(details ? '기본 분류' : '세부 분류'),
                  ),
              ],
            ),
            if (axis == '유형') const Text('오답률이 높을수록 색이 진해요.'),
            if (ranked.length > 1 &&
                ranked.first['accuracy'] != ranked.last['accuracy']) ...[
              Text(
                '정답률이 높은 항목 · ${ranked.last["label"]} ${ranked.last["accuracy"]}%',
                style: AppTokens.secondary,
              ),
              Text(
                '더 연습할 항목 · ${ranked.first["label"]} ${ranked.first["accuracy"]}%',
                style: AppTokens.secondary,
              ),
            ],
            const SizedBox(height: 6),
            for (final g in summary)
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: const EdgeInsets.all(12),
                    backgroundColor: axis == '유형'
                        ? AppTokens.analysisLoss.withValues(
                            alpha: (g['wrong_rate'] as num) / 600,
                          )
                        : null,
                  ),
                  onPressed: () => setState(
                    () => label = label == g['label']
                        ? null
                        : g['label'] as String,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '${label == g["label"] ? "✓ " : ""}${g["label"]} · 정답률 ${g["accuracy"]}% · ${g["n"]}문항',
                      ),
                      LinearProgressIndicator(
                        value: (g['accuracy'] as num) / 100,
                        color: AppTokens.analysisCorrect,
                      ),
                      Text(
                        '오답률 ${g["wrong_rate"]}% · 미응답 ${g["blanks"]} · 감점 ${g["loss"]}점',
                        style: AppTokens.secondary,
                      ),
                    ],
                  ),
                ),
              ),
            if (groups.length > 4)
              TextButton(
                onPressed: () => setState(() {
                  allGroups = !allGroups;
                  label = null;
                }),
                child: Text(
                  allGroups ? '요약 보기' : '$axis ${groups.length}개 모두 보기',
                ),
              ),
            if (active != null) ...[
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
                        color: AppTokens.analysisCorrect,
                      ),
                    ],
                  ),
                ),
              if ((active['tests'] as int) < 3 || (active['n'] as int) < 10)
                const Text('기록이 적어 꾸준히 어려운 부분인지 판단하기 어려워요.'),
            ],
            _Growth(
              key: ValueKey((axis, label)),
              entries: _rows((active ?? d)['growth']),
              label: label,
            ),
            Text(
              active == null ? '이번 시험 오답·미응답' : '$label 문항',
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
            Text('${e["n"]}문항 · 정답 ${e["hits"]} · 오답 ${e["n"] - e["hits"]}'),
            Text('정답률 ${e["accuracy"]}% · 감점 ${e["loss"]}점'),
            LinearProgressIndicator(
              value: (e['accuracy'] as num) / 100,
              color: AppTokens.analysisCorrect,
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
    if (related) unawaited(_record(ref, params, 'select'));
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
    if (ok) unawaited(_record(ref, params, solution ? 'solution' : 'open'));
    if (!solution) setState(() => verified = ok);
  }

  Future<void> submit() async {
    if (!verified || busy || answer == null || result != null || !_current()) {
      return;
    }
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

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authStateProvider).asData?.value.userId != owner) {
      return const Scaffold(body: SafeArea(child: Text('계정을 확인해 주세요.')));
    }
    ref.watch(classifiedPaperProvider);
    final numeric = item['answer_type'] == 'numeric';
    final suffix = numeric ? '' : '번';
    final done = batch?['done'] as int? ?? 0;
    final total = _rows(batch?['questions']).length;
    final enabled = verified && !busy && result == null && !failed;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            batch != null
                ? '맞춤 문제 세트'
                : related
                ? '연계 문제 더 풀기'
                : '틀린 문제 다시 풀기',
            style: AppTokens.sectionTitle.copyWith(
              fontFamily: 'Pretendard',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            key: ValueKey(item['question_id']),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (batch != null) ...[
                  Text(
                    '${result == null ? done + 1 : done} / $total 문항 · $done문항 완료',
                    style: AppTokens.cardTitle,
                  ),
                  LinearProgressIndicator(value: done / total),
                  const SizedBox(height: 12),
                ],
                Text(
                  '${item["title"]} · ${item["subject"]} ${item["number"]}번',
                  style: AppTokens.sectionTitle,
                ),
                Text(_details(item)),
                if (related) ...[
                  Text(_purpose(item), style: AppTokens.cardTitle),
                  if (item['reason'] case final String reason)
                    Text(reason, style: AppTokens.secondary),
                ],
                if (item['passage_group'] != null)
                  Text(
                    '공통 지문과 보기를 함께 확인하세요.${item["passage_page"] == null ? "" : " · ${item["passage_page"]}쪽"}',
                    style: AppTokens.secondary,
                  ),
                const SizedBox(height: 8),
                const Text('전체 시험지에서 문제를 확인하세요. 연습은 모의고사 성적에 포함되지 않아요.'),
                OutlinedButton.icon(
                  icon: const Icon(Icons.description_outlined),
                  onPressed: busy ? null : () => open(false),
                  label: Text(
                    '문제지 열기${item["paper_page"] == null ? "" : " · ${item["paper_page"]}쪽"}',
                  ),
                ),
                if (numeric)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: TextField(
                      enabled: enabled,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: '단답형 답안',
                        hintText: '0~999 사이의 정수',
                        border: OutlineInputBorder(),
                      ),
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(3),
                      ],
                      onChanged: (v) =>
                          setState(() => answer = int.tryParse(v)),
                    ),
                  )
                else
                  Wrap(
                    spacing: 6,
                    children: [
                      for (int n = 1; n <= 5; n++)
                        ChoiceChip(
                          labelStyle: AppTokens.secondary.copyWith(
                            fontFamily: 'Pretendard',
                            fontWeight: FontWeight.w600,
                          ),
                          label: Text('$n번'),
                          selected: n == answer,
                          onSelected: !enabled
                              ? null
                              : (_) => setState(() => answer = n),
                        ),
                    ],
                  ),
                if (result == null)
                  FilledButton(
                    onPressed: !verified || busy || answer == null
                        ? null
                        : submit,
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
                    child: Text(
                      '${r["correct"] == true ? "정답이에요" : "다시 확인해 보세요"} · 내 답 $answer$suffix · 정답 ${(r["accepted"] as List).join(", ")}$suffix',
                      style: AppTokens.cardTitle,
                    ),
                  ),
                  if (deferredSolution)
                    const Text(
                      '아직 풀지 않은 문제와 해설을 공유해요. 같은 해설을 쓰는 문제를 모두 푼 뒤 열 수 있어요.',
                    )
                  else
                    OutlinedButton(
                      onPressed: () => open(true),
                      child: Text(
                        '해설 보기${item["solution_page"] == null ? "" : " · ${item["solution_page"]}쪽"}',
                      ),
                    ),
                  if (batch != null && done < total)
                    FilledButton(onPressed: next, child: const Text('다음 문제'))
                  else ...[
                    if (batch != null)
                      Text(
                        '$done문항 완료 · 정답 ${batch!["hits"]}문항 · 감점 ${batch!["loss"]}점',
                        style: AppTokens.cardTitle,
                      ),
                    FilledButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('연습 결과 확인'),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
