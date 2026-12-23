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
List<_Row> _rows(Object? value) => (value as List).cast<_Row>();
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
    final result = await client.rpc<_Row>('app96_m9', params: args);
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
    Provider<Future<bool> Function(BuildContext, String, _Row, bool)>((ref) {
      final client = ref.watch(supabaseClientProvider);
      final resolver = ref.watch(trustedResolverProvider);
      return (context, owner, i, solution) async {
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
                r.examSubjectId == i['exam_subject_id'] &&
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
        return verified;
      };
    });

class _PanelState extends ConsumerState<_Panel> {
  String axis = '단원';
  String? label;
  bool _current() =>
      mounted &&
      ref.read(authStateProvider).asData?.value.userId == widget.owner;
  Future<bool> _open(_Row i, bool solution) =>
      ref.read(classifiedPaperProvider)(context, widget.owner, i, solution);
  Future<void> _practice(_Row origin, _Row selected) async {
    await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _Solve(
          owner: widget.owner,
          attempt: widget.attempt,
          revision: widget.data['revision'] as String,
          origin: origin['question_id'] as String,
          item: selected,
          open: (solution) => _open(selected, solution),
        ),
      ),
    );
    if (_current()) {
      ref.invalidate(_analysis((widget.owner, widget.attempt)));
    }
  }

  Widget _question(_Row i) {
    final practice = _rows(i['practice']);
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text('${i["title"]} · ${i["number"]}번'),
      subtitle: Text(
        '${(i["concepts"] as List).join(" · ")} · ${i["item_type"]}${i["current"] == false ? " · 오답 또는 미응답" : ""}',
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
        if (i['current'] == false) ...[
          FilledButton(
            onPressed: () => _practice(i, i),
            child: const Text('틀린 문제 다시 풀기'),
          ),
          for (final q in _rows(i['related']))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('연계 문제 더 풀기 · ${q["title"]} ${q["number"]}번'),
              subtitle: Text(
                '같은 단원·유형 · ${(q["concepts"] as List).where((i["concepts"] as List).contains).join(", ")}${q["fresh"] == true ? " · 풀이 기록 없음" : ""}',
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

  @override
  Widget build(BuildContext context) {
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
    final groups = _rows(d['groups']).where((r) => r['axis'] == axis).toList();
    final active = groups.where((r) => r['label'] == label).firstOrNull;
    final items = _rows(d['items']);
    bool pinned(_Row q, String kind) =>
        q['${kind}_id'] != null &&
        RegExp(r'^[0-9a-f]{64}$').hasMatch('${q["${kind}_sha256"]}');
    if (!items.every(
      (i) => [i, ..._rows(i['related'])].every(
        (q) =>
            q['verified'] == true &&
            q['curriculum'] == d['curriculum'] &&
            q['subject'] == d['subject'] &&
            q['answer_type'] == 'multiple_choice' &&
            q['question_id'] != null &&
            pinned(q, 'paper') &&
            pinned(q, 'solution') &&
            (identical(i, q) ||
                (i['unit'] != null &&
                    i['unit'] == q['unit'] &&
                    i['item_type'] != null &&
                    i['item_type'] == q['item_type'] &&
                    i['answer_key_version_id'] != q['answer_key_version_id'] &&
                    (q['concepts'] as List).any(
                      (i['concepts'] as List).contains,
                    ))),
      ),
    )) {
      return const Text('문항의 분류 근거를 다시 확인하고 있어요.');
    }
    final trend = active == null ? <_Row>[] : _rows(active['trend']);
    final ids = trend.expand((r) => r['ids'] as List).toSet();
    final shown = items
        .where(
          (i) => active == null
              ? i['current'] == false
              : ids.contains(i['question_id']),
        )
        .toList();
    shown.sort(
      (a, b) => (a['current'] == false ? 0 : 1).compareTo(
        b['current'] == false ? 0 : 1,
      ),
    );
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${d["subject"]} · 단원과 유형 분석', style: AppTokens.sectionTitle),
            Text('${d["curriculum"]} 개정 · 시험별 첫 응시 ${d["tests"]}회'),
            Text('분류한 문항 $covered/${d["total"]}개 (${d["coverage"]}%)'),
            const Text(
              '정답률·오답률은 분류된 전체 문항 기준이에요. 미응답은 오답 수에서 제외해요. 같은 시험을 다시 푼 결과와 추가 연습은 따로 봐요.',
              style: AppTokens.secondary,
            ),
            Wrap(
              spacing: 6,
              children: [
                for (final name in ['단원', '영역', '유형'])
                  ChoiceChip(
                    labelStyle: AppTokens.secondary.copyWith(
                      fontFamily: 'Pretendard',
                      fontWeight: FontWeight.w600,
                    ),
                    label: Text(name),
                    selected: axis == name,
                    onSelected: (_) => setState(() {
                      axis = name;
                      label = null;
                    }),
                  ),
              ],
            ),
            if (axis == '유형') const Text('오답률이 높을수록 색이 진해요.'),
            for (final g in groups)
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

class _Solve extends ConsumerStatefulWidget {
  const _Solve({
    required this.owner,
    required this.attempt,
    required this.revision,
    required this.origin,
    required this.item,
    required this.open,
  });
  final String owner, attempt, revision, origin;
  final _Row item;
  final Future<bool> Function(bool) open;
  @override
  ConsumerState<_Solve> createState() => _SolveState();
}

class _SolveState extends ConsumerState<_Solve> {
  int? answer;
  bool busy = false, failed = false;
  bool verified = false;
  final String request = const Uuid().v4();
  _Row? result;
  Future<void> submit() async {
    if (!verified || busy || answer == null || result != null) return;
    setState(() => busy = true);
    try {
      final data = await ref.read(classifiedRpcProvider)({
        'p_owner': widget.owner,
        'p_attempt': widget.attempt,
        'p_origin': widget.origin,
        'p_question': widget.item['question_id'],
        'p_revision': widget.revision,
        'p_request': request,
        'p_answer': answer,
      });
      if (data['state'] != 'graded') throw StateError('classification');
      if (mounted) {
        setState(() {
          result = data;
          failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => failed = true);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (ref.watch(authStateProvider).asData?.value.userId != widget.owner) {
      return const Scaffold(body: SafeArea(child: Text('계정을 확인해 주세요.')));
    }
    final i = widget.item;
    final related = widget.origin != i['question_id'];
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            related ? '연계 문제 더 풀기' : '틀린 문제 다시 풀기',
            style: AppTokens.sectionTitle.copyWith(
              fontFamily: 'Pretendard',
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text(
                '${i["title"]} · ${i["subject"]} ${i["number"]}번',
                style: AppTokens.sectionTitle,
              ),
              Text(
                '${i["unit"]} · ${(i["concepts"] as List).join(" · ")} · ${i["item_type"]}',
              ),
              const Text(
                '지문과 자료를 함께 볼 수 있는 전체 시험지예요. 연습 기록은 모의고사 성적에 포함되지 않아요.',
              ),
              OutlinedButton(
                onPressed: () async {
                  final ok = await widget.open(false);
                  if (mounted) setState(() => verified = ok);
                },
                child: Text(
                  '문제지 열기${i["paper_page"] == null ? "" : " · ${i["paper_page"]}쪽"}',
                ),
              ),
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
                      onSelected: !verified || busy || result != null || failed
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
                    '${r["correct"] == true ? "정답이에요" : "다시 확인해 보세요"} · 내 답 $answer번 · 정답 ${(r["accepted"] as List).join(", ")}번',
                    style: AppTokens.cardTitle,
                  ),
                ),
                OutlinedButton(
                  onPressed: () => widget.open(true),
                  child: Text('해설 보기 · ${i["solution_page"]}쪽'),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: const Text('연습 결과 확인'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
