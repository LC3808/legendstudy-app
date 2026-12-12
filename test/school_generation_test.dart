import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:legendstudy_app/features/school_exams/school_generation_repository.dart';

Map<String, dynamic> fixture() => jsonDecode(
  File('test/fixtures/school_generation_review.json').readAsStringSync(),
) as Map<String, dynamic>;
void main() {
  test('review adapter rejects remote credentials paths and queries', () {
    for (final url in [
      'https://example.com',
      'http://127.0.0.1.evil',
      'http://user@127.0.0.1',
      'http://localhost/a',
      'http://localhost/?x=y',
    ]) {
      expect(() => ReviewSchoolGenerationRepository(url), throwsArgumentError);
    }
  });
  test('Android emulator loopback review origin is explicit', () {
    final repo = ReviewSchoolGenerationRepository('http://10.0.2.2:8765');
    expect(repo.preview, isTrue);
    repo.dispose();
  });
  test('production default unavailable and invokes no provider', () async {
    final repo = UnavailableSchoolGenerationRepository();
    expect(repo.enabled, isFalse);
    expect(repo.preview, isFalse);
    await expectLater(repo.sources(), throwsStateError);
  });
  test(
    'shared JSON contract source to job to distinct verified PDFs',
    () async {
      final f = fixture(), calls = <String>[];
      final repo = ReviewSchoolGenerationRepository(
        'http://127.0.0.1:8765',
        transport: MockClient((request) async {
          expect(request.headers['X-Lab-Review'], 'synthetic-review-only');
          expect(request.method, 'POST');
          calls.add(request.url.path);
          final path = request.url.path;
          final value = path.endsWith('/catalog')
              ? f['catalog']
              : path.endsWith('/jobs')
              ? f['queued']
              : path.endsWith('/result')
              ? f['result']
              : f['completed'];
          if (path.endsWith('/jobs')) {
            expect(jsonDecode(request.body), f['request']);
          }
          return http.Response(
            jsonEncode(value),
            200,
            headers: {'content-type': 'application/json'},
          );
        }),
      );
      expect((await repo.sources()).length, 2);
      final job = await repo.submit(
        Map<String, dynamic>.from(f['request'] as Map),
      );
      expect((await repo.run(job.id)).state, 'completed');
      final result = await repo.result(job.id);
      result.validate();
      expect(result.items.length, 3);
      expect(result.question.sha256, isNot(result.answerExplanation.sha256));
      expect(calls.length, 4);
      repo.dispose();
      await expectLater(repo.sources(), throwsStateError);
    },
  );
  test('inflight response discarded after disposal', () async {
    final response = Completer<http.Response>();
    final repo = ReviewSchoolGenerationRepository(
      'http://localhost:8765',
      transport: MockClient((_) => response.future),
    );
    final pending = repo.sources();
    repo.dispose();
    response.complete(
      http.Response.bytes(utf8.encode(jsonEncode(fixture()['catalog'])), 200),
    );
    await expectLater(pending, throwsStateError);
  });
  test('hash tampering or failed validation blocks generated PDF access', () {
    for (final change in [
      (Map<String, dynamic> v) =>
          (v['documents'] as List).first['sha256'] = '0' * 64,
      (Map<String, dynamic> v) => v['review_status'] = 'pending',
      (Map<String, dynamic> v) => (v['validation'] as Map)['status'] = 'failed',
      (Map<String, dynamic> v) => v['publication'] = 'public',
    ]) {
      final data = Map<String, dynamic>.from(fixture()['result'] as Map);
      change(data);
      expect(() => decodeSchoolGenerationResult(data), throwsFormatException);
    }
  });
  test('server failure and job path injection are rejected', () async {
    var calls = 0;
    final repo = ReviewSchoolGenerationRepository(
      'http://localhost:8765',
      transport: MockClient((_) async {
        calls++;
        return http.Response('{"error":"SOURCE_CHANGED"}', 409);
      }),
    );
    await expectLater(repo.status('../other'), throwsFormatException);
    expect(calls, 0);
    await expectLater(repo.sources(), throwsStateError);
    expect(calls, 1);
  });
}
