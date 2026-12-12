import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:legendstudy_app/features/internal_admissions/admission_repository.dart';

Map<String, dynamic> admissionCatalogFixture() => {
  'id': 'synthetic-catalog',
  'university_id': 'synthetic-university',
  'university_name': '합성 검수대학교',
  'campus': '합성 캠퍼스',
  'unit': '검수학과',
  'track': '합성 교과전형',
  'admission_year': 2028,
  'rank_scale': 5,
  'curriculum': '2022',
  'source': {
    'title': '합성 규칙 검수용 · 실제 모집요강 아님',
    'url': 'https://example.invalid/synthetic.pdf',
  },
};

class AdmissionHttpProbe extends http.BaseClient {
  AdmissionHttpProbe(this.respond);
  final FutureOr<http.StreamedResponse> Function(http.BaseRequest) respond;
  final requests = <http.BaseRequest>[];
  int closes = 0;
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    return await respond(request);
  }

  @override
  void close() => closes++;
}

http.StreamedResponse admissionReply(Object? value, {int status = 200}) =>
    http.StreamedResponse(
      Stream.value(utf8.encode(jsonEncode(value))),
      status,
      headers: {'content-type': 'application/json'},
    );
Map<String, dynamic> body(http.BaseRequest request) =>
    jsonDecode((request as http.Request).body) as Map<String, dynamic>;

void main() {
  test('review repository accepts only explicit isolated loopback origins', () {
    for (final url in [
      'http://127.0.0.1:9080',
      'http://localhost:1234/',
      'http://10.0.2.2:9080',
    ]) {
      final repo = ServerAdmissionRepository.review(
        url,
        transport: AdmissionHttpProbe((_) => admissionReply([])),
      );
      expect(repo.preview, isTrue);
      expect(repo.owner, isNotNull);
      repo.dispose();
    }
    for (final url in [
      'https://127.0.0.1:9080',
      'http://example.com',
      'http://127.0.0.1.evil.test',
      'http://user:secret@127.0.0.1',
      'http://127.0.0.1/path',
      'http://127.0.0.1?x=1',
      'http://127.0.0.1#part',
      'file:///tmp/test',
    ]) {
      expect(
        () => ServerAdmissionRepository.review(
          url,
          transport: AdmissionHttpProbe((_) => admissionReply([])),
        ),
        throwsArgumentError,
        reason: url,
      );
    }
  });
  test('catalog and goal CRUD use canonical RPC payload with explicit revision/request', () async {
    final catalog = admissionCatalogFixture();
    final goal = {
      'id': 'goal-1',
      'revision': 4,
      'catalog_id': catalog['id'],
      'catalog': catalog,
    };
    final transport = AdmissionHttpProbe(
      (request) => admissionReply(switch (request.url.path) {
        '/rpc/internal_admissions_catalog' => [catalog],
        '/rpc/internal_admissions_goal_list' => [goal],
        '/rpc/internal_admissions_goal_save' => goal,
        '/rpc/internal_admissions_goal_remove' => null,
        _ => throw StateError('Unexpected RPC'),
      }),
    );
    final repo = ServerAdmissionRepository.review(
      'http://127.0.0.1:9080',
      transport: transport,
    );
    addTearDown(repo.dispose);
    expect((await repo.catalog()).single.rankScale, 5);
    expect((await repo.goals()).single.catalog.unit, '검수학과');
    expect(
      (await repo.saveGoal(
        id: 'goal-1',
        expectedRevision: 3,
        requestId: 'request-save',
        catalogId: 'synthetic-catalog',
      )).revision,
      4,
    );
    await repo.removeGoal(
      id: 'goal-1',
      expectedRevision: 4,
      requestId: 'request-remove',
    );
    expect(body(transport.requests[2]), {
      'p_id': 'goal-1',
      'p_expected': 3,
      'p_request': 'request-save',
      'p_catalog_id': 'synthetic-catalog',
    });
    expect(body(transport.requests[3]), {
      'p_id': 'goal-1',
      'p_expected': 4,
      'p_request': 'request-remove',
    });
    for (final request in transport.requests) {
      expect(request.method, 'POST');
      expect(request.followRedirects, isFalse);
      expect(request.headers['X-Lab-Review'], 'synthetic-review-only');
      expect(request.headers.containsKey('Authorization'), isFalse);
    }
  });
  test('scenario is captured before await and calls analysis only without real grade writes', () async {
    final pending = Completer<http.StreamedResponse>();
    final transport = AdmissionHttpProbe((_) => pending.future);
    final repo = ServerAdmissionRepository.review(
      'http://localhost:9080',
      transport: transport,
    );
    addTearDown(repo.dispose);
    final courses = [
      <String, dynamic>{
        'subject_name': '합성 국어',
        'rank_grade': 2,
        'credits': '3',
      },
    ];
    final scenario = <String, dynamic>{
      'next_semester': {
        'context': {'academic_year': 2026, 'grade': 2, 'semester': 2},
        'courses': courses,
      },
    };
    final csat = <String, dynamic>{
      'source_kind': 'scenario',
      'areas': {'korean': 2},
    };
    final result = repo.analyze(
      'synthetic-catalog',
      scenario: scenario,
      csat: csat,
    );
    courses.first['rank_grade'] = 5;
    (csat['areas'] as Map)['korean'] = 9;
    pending.complete(
      admissionReply({
        'actual': {'score': null},
        'scenario': {'score': 812.5},
        'csat': {'status': 'met'},
      }),
    );
    expect((await result).scenario!['score'], 812.5);
    expect(transport.requests, hasLength(1));
    final payload = body(transport.requests.single);
    expect(
      transport.requests.single.url.path,
      '/rpc/internal_admissions_analyze',
    );
    expect(
      ((payload['p_scenario']['next_semester']['courses']) as List)
          .single['rank_grade'],
      2,
    );
    expect(payload['p_csat']['areas']['korean'], 2);
    expect(payload.keys.toSet(), {'p_catalog_id', 'p_scenario', 'p_csat'});
  });
  test('dispose closes transport and rejects both late results and future requests', () async {
    final pending = Completer<http.StreamedResponse>();
    final transport = AdmissionHttpProbe((_) => pending.future);
    final repo = ServerAdmissionRepository.review(
      'http://127.0.0.1',
      transport: transport,
    );
    final inflight = repo.catalog();
    final failure = expectLater(
      inflight,
      throwsA(
        isA<StateError>().having(
          (e) => e.message,
          'message',
          'ACCOUNT_CHANGED',
        ),
      ),
    );
    repo.dispose();
    pending.complete(admissionReply([admissionCatalogFixture()]));
    await failure;
    expect(transport.closes, 1);
    await expectLater(repo.goals(), throwsStateError);
    expect(transport.requests, hasLength(1));
  });
  test(
    'redirect and server failure never turn into successful empty catalog',
    () async {
      for (final status in [302, 403, 500]) {
        final repo = ServerAdmissionRepository.review(
          'http://localhost',
          transport: AdmissionHttpProbe(
            (_) =>
                admissionReply({'error': 'REVISION_CONFLICT'}, status: status),
          ),
        );
        await expectLater(repo.catalog(), throwsStateError);
        repo.dispose();
      }
    },
  );
  test('malformed transport response remains an error', () async {
    final repo = ServerAdmissionRepository.review(
      'http://localhost',
      transport: AdmissionHttpProbe(
        (_) =>
            http.StreamedResponse(Stream.value(utf8.encode('not-json')), 200),
      ),
    );
    addTearDown(repo.dispose);
    await expectLater(repo.catalog(), throwsFormatException);
  });
  test('DTO nested snapshots cannot be changed by caller mutations', () {
    final source = admissionCatalogFixture();
    final catalog = AdmissionCatalog(source);
    (source['source'] as Map)['title'] = 'changed';
    expect(catalog.source['title'], contains('합성 규칙'));
    expect(() => catalog.data['campus'] = 'other', throwsUnsupportedError);
    expect(
      () => (catalog.data['source'] as Map)['title'] = 'other',
      throwsUnsupportedError,
    );
    final raw = {
      'actual': {
        'components': {
          'subject': {'value': 812.5},
        },
      },
      'improvements': [
        {'delta': 2.5},
      ],
    };
    final analysis = AdmissionAnalysis(raw);
    (raw['improvements'] as List).first['delta'] = 99.0;
    expect(analysis.improvements.single['delta'], 2.5);
    expect(
      () => (analysis.data['improvements'] as List).clear(),
      throwsUnsupportedError,
    );
  });
  test('saved scenario RPC captures immutable payload and restores through a new repository', () async {
    final input = <String, dynamic>{
      'title': '합성 목표',
      'scenario': null,
      'csat': {
        'source_kind': 'scenario',
        'areas': {'math': 2},
      },
    };
    Map<String, dynamic>? stored;
    final transport = AdmissionHttpProbe((request) {
      final p = body(request);
      if (request.url.path.endsWith('_save')) {
        stored = {
          'id': p['p_id'],
          'revision': 1,
          'catalog_id': p['p_catalog_id'],
          'payload': p['p_payload'],
          'baseline_revisions': [
            {'id': 'synthetic-grade', 'revision': 3},
          ],
        };
        return admissionReply(stored);
      }
      if (request.url.path.endsWith('_remove')) {
        stored = null;
        return admissionReply(null);
      }
      return admissionReply([if (stored != null) stored]);
    });
    final first = ServerAdmissionRepository.review(
      'http://127.0.0.1:9080',
      transport: transport,
    );
    final future = first.saveScenario(
      id: 'scenario-1',
      expectedRevision: 0,
      requestId: 'request-1',
      catalogId: 'catalog-1',
      payload: input,
    );
    (input['csat']['areas'] as Map)['math'] = 9;
    final saved = await future;
    expect(saved.payload['csat']['areas']['math'], 2);
    expect(
      body(transport.requests.first)['p_payload']['csat']['areas']['math'],
      2,
    );
    expect(
      () => saved.payload['csat']['areas']['math'] = 8,
      throwsUnsupportedError,
    );
    final second = ServerAdmissionRepository.review(
      'http://127.0.0.1:9080',
      transport: transport,
    );
    expect((await second.scenarios('catalog-1')).single.data, saved.data);
    await second.removeScenario(
      id: saved.id,
      expectedRevision: saved.revision,
      requestId: 'delete-1',
    );
    expect(await second.scenarios('catalog-1'), isEmpty);
    expect(
      transport.requests.every(
        (r) => r.url.path.contains('internal_admissions_scenario_'),
      ),
      isTrue,
    );
    first.dispose();
    second.dispose();
  });
  test(
    'saved scenario late response is rejected after repository disposal',
    () async {
      final pending = Completer<http.StreamedResponse>();
      final repo = ServerAdmissionRepository.review(
        'http://127.0.0.1:9080',
        transport: AdmissionHttpProbe((_) => pending.future),
      );
      final future = repo.scenarios('catalog-1');
      repo.dispose();
      pending.complete(admissionReply([]));
      await expectLater(future, throwsStateError);
    },
  );
}
