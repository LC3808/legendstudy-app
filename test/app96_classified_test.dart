import 'dart:convert';
import 'dart:io';
import 'dart:ffi' show Abi;

import 'package:crypto/crypto.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:legendstudy_app/features/resources/data/ephemeral_pdf_loader.dart';
import 'package:legendstudy_app/features/resources/domain/content_resource.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/exams/classified_practice.dart';
import 'package:legendstudy_app/features/resources/presentation/pdf_viewer_page.dart';

void main() {
  const payload = String.fromEnvironment('M9_RESPONSE');
  const render = bool.fromEnvironment('M9_RENDER');
  setUpAll(() async {
    if (!render) return;
    await (FontLoader(
      'Pretendard',
    )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
    for (final family in ['Roboto', 'Ahem']) {
      await (FontLoader(family)..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
    }
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets('missing classification does not offer practice', (t) async {
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (_) => Stream.value(const AuthStatus('A')),
          ),
          classifiedRpcProvider.overrideWithValue(
            (_) async => {'state': 'unclassified'},
          ),
        ],
        child: MaterialApp(
          home: Scaffold(
            body: ClassifiedPractice(attempt: 'id', onAnswer: (_) {}),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.textContaining('분류 근거'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
  test('verified practice bytes expire with the viewer session', () {
    final cache = PracticePdfSession();
    final bytes = Uint8List(1);
    cache.remember('question', 'paper', 'revision', bytes);
    expect(cache.read('question', 'paper', 'revision'), same(bytes));
    expect(cache.read('answer_explanation', 'paper', 'revision'), isNull);
    expect(cache.read('question', 'paper', 'stale'), isNull);
    cache.close();
    cache.remember('question', 'paper', 'revision', bytes);
    expect(cache.read('question', 'paper', 'revision'), isNull);
  });

  testWidgets(
    'M9 cross analysis, save, resume, shared sheet and numeric answers',
    (t) => _exercise(t, render: render, live: false),
  );
  for (final tier in ['B', 'C']) {
    testWidgets(
      'M9 selects and resumes only purpose $tier',
      (t) => _exercise(t, render: false, live: false, tier: tier),
    );
  }
  if (const bool.fromEnvironment('M9_LOCAL_SQL')) {
    testWidgets(
      'M9 isolated PG grading and persisted set',
      (t) => _exercise(
        t,
        render: render,
        live: true,
        tier: const String.fromEnvironment('M9_TIER', defaultValue: 'A'),
      ),
    );
  }
  if (const bool.fromEnvironment('M9_LOCAL_PDF')) {
    testWidgets(
      'M9 native PDF viewer checks related paper and solution',
      _viewer,
    );
  }
  if (payload.isEmpty) return;
  for (final scale in [1.0, 2.0]) {
    testWidgets(
      'M9 isolated SQL projection, graph selection and related answer $scale',
      (t) async {
        final data = jsonDecode(
          File(payload).readAsStringSync(),
        ) as Map<String, dynamic>;
        t.view.physicalSize = Size(scale == 1 ? 390 : 360, 844);
        t.view.devicePixelRatio = 1;
        addTearDown(t.view.reset);
        final requests = <Map<String, dynamic>>[];
        var loads = 0;
        await t.pumpWidget(
          ProviderScope(
            overrides: [
              authStateProvider.overrideWith(
                (_) => Stream.value(const AuthStatus('A')),
              ),
              classifiedPaperProvider.overrideWithValue((
                _,
                owner,
                i,
                solution,
              ) async {
                expect(owner, 'A');
                const path = String.fromEnvironment('M9_FILES');
                if (path.isEmpty) return true;
                final paths = jsonDecode(File(path).readAsStringSync()) as Map;
                final prefix = solution ? 'solution' : 'paper';
                final bytes = File(paths[i['${prefix}_id']] as String)
                    .readAsBytesSync();
                expect(sha256.convert(bytes).toString(), i['${prefix}_sha256']);
                return true;
              }),
              classifiedRpcProvider.overrideWithValue((args) async {
                expect(args['p_owner'], 'A');
                if (args.containsKey('p_action')) return {};
                if (!args.containsKey('p_answer')) {
                  loads++;
                  return data;
                }
                requests.add(args);
                if (requests.length == 1) throw StateError('offline');
                return {
                  'state': 'graded',
                  'correct': true,
                  'accepted': [3],
                };
              }),
            ],
            child: MaterialApp(
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              builder: (_, child) => MediaQuery(
                data: MediaQueryData(textScaler: TextScaler.linear(scale)),
                child: child!,
              ),
              home: Scaffold(
                body: SafeArea(
                  child: SingleChildScrollView(
                    child: ClassifiedPractice(attempt: 'id', onAnswer: (_) {}),
                  ),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        Future<void> shot(String name) async {
          expect(t.takeException(), isNull);
          if (render) {
            await expectLater(
              find.byType(MaterialApp),
              matchesGoldenFile('/private/tmp/m9plus/app-$name-$scale.png'),
            );
          }
        }

        Future<void> tap(Finder f) async {
          await Scrollable.ensureVisible(t.element(f.first), alignment: .45);
          await t.pumpAndSettle();
          await t.tap(f.first);
          await t.pumpAndSettle();
        }

        await shot('analysis');
        await tap(find.text('유형'));
        await shot('types');
        await tap(find.text('단원'));
        await tap(find.textContaining('방정식과 부등식 · 정답률'));
        await tap(find.textContaining('6월 고1 학력평가 · 1번'));
        final more = find.textContaining('연계 문제 더 풀기 ·');
        await t.ensureVisible(more.first);
        await t.pumpAndSettle();
        await shot('questions');
        await tap(more);
        expect(find.textContaining('문제지 열기'), findsOneWidget);
        expect(
          t.widget<FilledButton>(find.byType(FilledButton).first).onPressed,
          isNull,
        );
        await tap(find.textContaining('문제지 열기'));
        await tap(find.text('3번'));
        await shot('input');
        await tap(find.text('채점하기'));
        await tap(find.text('같은 답으로 다시 요청'));
        expect(requests.last, requests.first);
        expect(requests.last['p_origin'], isNot(requests.last['p_question']));
        expect(requests.last['p_answer'], 3);
        await shot('result');
        await tap(find.textContaining('해설 보기'));
        await tap(find.text('연습 결과 확인'));
        expect(loads, 2);
        expect(t.takeException(), isNull);
      },
    );
  }
}

typedef _Row = Map<String, dynamic>;
const _dir = '/private/tmp/m9plus';

_Row _localSql(_Row args) {
  // The opt-in socket adapter targets a disposable test database with synthetic accounts.
  final r = Process.runSync('python3', [
    '-B',
    'supabase/candidates/app96_m9/local_rpc.py',
    'm9app',
    jsonEncode(args),
  ]);
  if (r.exitCode != 0) {
    throw StateError('Local SQL adapter failed: ${r.stderr}');
  }
  return jsonDecode(r.stdout as String) as _Row;
}

class _SyntheticSet {
  int done = 0;
  bool started = false;
  String selected = 'A';
  String purpose(String tier) => tier == 'B' ? '같은 개념 더 연습하기' : '관련 단원 연습하기';
  List<_Row> pool(String tier) => [
    for (int i = 1; i <= (tier == 'B' ? 3 : 5); i++)
      if (tier == 'A')
        question(i)
      else
        {
          ...question(i),
          'question_id': '$tier-$i',
          'exam_id': 'other',
          'item_type': '추론',
          'tier': tier,
          'purpose': purpose(tier),
          'reason': tier == 'B'
              ? '직선의 방정식을 다른 유형으로 풀어요.'
              : '도형의 방정식에서 원의 방정식을 연습해요.',
        },
  ];
  _Row question(int n) => {
    'question_id': 'q$n',
    'exam_subject_id': 's',
    'answer_key_version_id': n == 0 ? 'source' : 'other',
    'title': '연습 시험',
    'number': n + 1,
    'exam_id': 'e',
    'paper_id': 'paper',
    'solution_id': 'sheet',
    'paper_sha256': '1' * 64,
    'solution_sha256': '2' * 64,
    'passage_group': 'g',
    'passage_page': 1,
    'paper_page': 2,
    'solution_page': 3,
    'verified': true,
    'curriculum': '2015',
    'subject': '수학',
    'unit': '도형의 방정식',
    'concepts': ['직선의 방정식'],
    'item_type': '계산',
    'answer_type': 'numeric',
    if (n != 0) 'reason': '같은 개념을 연습해요.',
  };
  _Row get batch => {
    'id': 'set',
    'origin': 'q0',
    if (selected != 'A') ...{'tier': selected, 'purpose': purpose(selected)},
    'questions': pool(selected),
    'done': done,
    'hits': done,
    'loss': 0,
  };

  _Row response(_Row args) {
    switch (args['p_action']) {
      case 'start':
      case 'start_b':
      case 'start_c':
        selected = {
          'start': 'A',
          'start_b': 'B',
          'start_c': 'C',
        }[args['p_action']]!;
        expect(args['p_size'], pool(selected).length);
        started = true;
        return batch;
      case 'submit':
        expect(args['p_set'], 'set');
        expect(args['p_answer'], 0);
        expect(args['p_question'], pool(selected)[done]['question_id']);
        done++;
        return {
          'state': 'graded',
          'accepted': [0],
          'correct': true,
          'set': batch,
        };
      case null:
        return {
          'state': 'ready',
          'revision': 'm9-test',
          'subject': '수학',
          'curriculum': '2015',
          'tests': 1,
          'covered': 1,
          'total': 30,
          'coverage': 3.3,
          'items': [
            {
              ...question(0),
              'current': false,
              'alternatives': {
                'B': [
                  ...pool('B'),
                  ...pool('C'),
                  ...pool('B'),
                  {...pool('B').first, 'question_id': 'blocked', 'reason': ''},
                  {
                    ...pool('B').first,
                    'question_id': 'variant',
                    'variant': '짝수형',
                  },
                ],
                'C': pool('C'),
              },
              'related': [
                for (int n = 1; n <= 5; n++) question(n),
                {...question(6), 'curriculum': '2022'},
                {...question(7), 'paper_sha256': 'invalid'},
              ],
            },
          ],
          'sets': [if (started) batch],
          'growth': [
            {
              'related': true,
              'hits': done,
              'n': done,
              'accuracy': done == 0 ? null : 100,
              'loss': 0,
              'recent': List.filled(done, true),
              'untried': ['추론'],
            },
          ],
          'groups': [
            for (final axis in ['영역', '단원', '유형', '개념', '교차'])
              {
                'axis': axis,
                'label': axis == '교차' ? '직선의 방정식 × 계산' : '단원 이름',
                'n': 1,
                'tests': 1,
                'wrong_tests': 1,
                'accuracy': 0,
                'wrong_rate': 100,
                'blanks': 0,
                'loss': 2,
                'trend': [
                  {
                    'at': '2024-10-21',
                    'n': 1,
                    'accuracy': 0,
                    'ids': ['q0'],
                  },
                ],
              },
          ],
        };
      default:
        return {};
    }
  }
}

Future<void> _exercise(
  WidgetTester t, {
  required bool render,
  required bool live,
  String tier = 'A',
}) async {
  _Row file(String name) =>
      jsonDecode(File('$_dir/$name.json').readAsStringSync()) as _Row;
  final config = live
      ? file('owner')
      : {'owner': 'A', 'attempt': 'id', 'origin': 'q0'};
  final paths = live ? file('local-paths') : <String, dynamic>{};
  final owner = config['owner'] as String;
  final mock = _SyntheticSet();
  final requests = <_Row>[];
  _Row? loaded;
  final scale = live ? 1.0 : 2.0;
  t.view.physicalSize = Size(live ? 390 : 360, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        authStateProvider.overrideWith((_) => Stream.value(AuthStatus(owner))),
        classifiedPaperProvider.overrideWithValue((
          context,
          current,
          i,
          solution,
        ) async {
          expect(current, owner);
          if (live) {
            final kind = solution ? 'solution' : 'paper';
            final bytes = File(paths[i['${kind}_id']] as String)
                .readAsBytesSync();
            expect(sha256.convert(bytes).toString(), i['${kind}_sha256']);
            expect(ascii.decode(bytes.take(5).toList()), '%PDF-');
          }
          return true;
        }),
        classifiedRpcProvider.overrideWithValue((args) async {
          expect(args['p_owner'], owner);
          requests.add(args);
          final value = live ? _localSql(args) : mock.response(args);
          if (value['state'] == 'ready') loaded = value;
          return value;
        }),
      ],
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        builder: (_, child) => MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ClassifiedPractice(
              attempt: config['attempt'] as String,
              onAnswer: (_) {},
            ),
          ),
        ),
      ),
    ),
  );
  await t.pumpAndSettle();
  Future<void> shot(String name) async {
    expect(t.takeException(), isNull);
    if (render) {
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('$_dir/app-${live ? "sql" : "fixture"}-$name.png'),
      );
    }
  }

  Future<void> tap(Finder f) async {
    expect(f, findsWidgets);
    await Scrollable.ensureVisible(t.element(f.first), alignment: .45);
    await t.pumpAndSettle();
    await t.tap(f.first);
    await t.pumpAndSettle();
  }

  expect(loaded, isNotNull);
  final data = loaded!;
  final item = (data['items'] as List).cast<_Row>().firstWhere(
    (q) => q['question_id'] == config['origin'],
  );
  final pool =
      (tier == 'A' ? item['related'] : item['alternatives'][tier]) as List;
  final size = (live ? pool.length : mock.pool(tier).length) >= 5 ? 5 : 3;
  if (live) await shot('overview');
  if (find.text('세부 분류').evaluate().isNotEmpty) await tap(find.text('세부 분류'));
  if (find.text('교차').evaluate().isNotEmpty) {
    await tap(find.text('교차'));
    await shot('cross');
    if (!live) expect(find.textContaining('직선의 방정식 × 계산'), findsOneWidget);
  }
  await tap(find.text('${item["title"]} · ${item["number"]}번'));
  if (!live) expect(find.textContaining('연계 문제 더 풀기 ·'), findsNWidgets(5));
  if (tier != 'A') {
    final purpose = pool.first['purpose'] as String;
    await tap(find.textContaining('$purpose · '));
    await shot('choice-$tier');
    if (!live) {
      expect(find.textContaining('연계 문제 더 풀기 ·'), findsNWidgets(size));
      if (tier == 'B') expect(find.text('5문항 시작'), findsNothing);
    }
  }
  await tap(find.text('$size문항 시작'));
  expect(
    requests.any(
      (r) =>
          r['p_action'] ==
          (tier == 'A' ? 'start' : 'start_${tier.toLowerCase()}'),
    ),
    isTrue,
  );
  if (tier != 'A') {
    expect(find.text(pool.first['purpose'] as String), findsOneWidget);
  }
  for (int n = 0; n < size; n++) {
    expect(find.textContaining('해설 보기'), findsNothing);
    await tap(find.textContaining('문제지 열기'));
    if (find.byType(TextField).evaluate().isNotEmpty) {
      await t.enterText(find.byType(TextField), '0');
      await t.pumpAndSettle();
    } else {
      await tap(find.text('1번'));
    }
    if (n == 0) await shot('set');
    await tap(find.text('채점하기'));
    expect(find.textContaining('내 답 '), findsOneWidget);
    if (!live && n < size - 1) {
      expect(find.textContaining('해설 보기'), findsNothing);
    }
    if (n == 0) {
      await t.pageBack();
      await t.pumpAndSettle();
      await tap(find.textContaining('1/$size문항 이어 풀기'));
    } else if (n < size - 1) {
      await tap(find.text('다음 문제'));
    }
  }
  await shot('graded');
  await tap(find.textContaining('해설 보기'));
  await tap(find.text('연습 결과 확인'));
  await tap(find.text('전체 연습 결과'));
  await shot('growth');
  expect(find.textContaining('$size문항 중'), findsWidgets);
  expect(
    requests
        .where((r) => r['p_action'] == 'submit')
        .map((r) => r['p_request'])
        .toSet(),
    hasLength(size),
  );
  expect(requests.where((r) => r['p_action'] == 'solution'), hasLength(1));
  expect(t.takeException(), isNull);
}

Future<void> _viewer(WidgetTester t) async {
  _Row read(String name) =>
      jsonDecode(File('$_dir/$name.json').readAsStringSync()) as _Row;
  final paths = read('local-paths');
  final owner = read('owner');
  final origin = (read('ready')['items'] as List).cast<_Row>().firstWhere(
    (i) => i['question_id'] == owner['origin'],
  );
  final item = (origin['related'] as List).cast<_Row>().last;
  final host =
      '${Platform.isMacOS ? "mac" : "linux"}-${Abi.current().toString().contains("arm64") ? "arm64" : "x64"}';
  final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
  Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
  Pdfrx.pdfiumModulePath =
      Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
          .listSync(recursive: true)
          .whereType<File>()
          .lastWhere((f) => f.path.endsWith('/$host/$suffix'))
          .absolute
          .path;
  await t.runAsync(pdfrxFlutterInitialize);
  final session = PracticePdfSession();
  var loads = 0;
  for (final kind in ['paper', 'solution', 'paper']) {
    var verified = false;
    final id = item['${kind}_id'] as String;
    final page = item['${kind}_page'] as int;
    final box = (item['${kind}_box'] as List)
        .cast<num>()
        .map((n) => n.toDouble())
        .toList();
    final args = PdfViewerRouteArgs(
      title: '${item["number"]}번',
      ephemeral: true,
      requireVerifiedPaper: true,
      practiceSession: session,
      onVerified: () => verified = true,
      numberBox: Rect.fromLTRB(box[0], box[1], box[2], box[3]),
      resourceId: id,
      passagePage: kind == 'paper' ? 1 : null,
      resourceType: kind == 'paper' ? 'question' : 'answer_explanation',
      pageHint: (item['${kind}_sha256'] as String, page),
      delivery: ResourceDelivery(
        kind: ResourceDeliveryKind.externalFile,
        uri: Uri.parse('https://files.example.test/fixture.pdf'),
        label: '로컬 검증',
        description: '',
      ),
    );
    final frame = GlobalKey();
    await t.pumpWidget(
      ProviderScope(
        key: UniqueKey(),
        overrides: [
          ephemeralPdfLoaderProvider.overrideWithValue((_) async {
            loads++;
            return File(paths[id] as String).readAsBytesSync();
          }),
        ],
        child: MaterialApp(
          home: RepaintBoundary(
            key: frame,
            child: PdfViewerPage(args: args),
          ),
        ),
      ),
    );
    for (int i = 0; i < 200 && !verified; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await t.pump(const Duration(milliseconds: 50));
    }
    expect(verified, isTrue);
    final viewer = t.widget<PdfViewer>(find.byType(PdfViewer));
    expect(viewer.initialPageNumber, page);
    expect(viewer.params.pagePaintCallbacks, hasLength(1));
    var painted = false;
    for (int i = 0; i < 150 && !painted; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 100));
      if (i % 5 != 4) continue;
      await t.runAsync(() async {
        final image =
            await (frame.currentContext!.findRenderObject()!
                    as RenderRepaintBoundary)
                .toImage();
        final rgba = await image.toByteData();
        var ink = 0;
        for (var y = 130; y < image.height - 130; y++) {
          for (var x = 100; x < image.width - 100; x++) {
            if (rgba!.getUint8((y * image.width + x) * 4) < 100) ink++;
          }
        }
        image.dispose();
        painted = ink > 1200;
      });
    }
    expect(painted, isTrue);
    await t.tap(find.text(kind == 'paper' ? '공통 지문 1쪽' : '전체 쪽 보기'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.text(kind == 'paper' ? '문항으로' : '해설로'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 300));
    expect(t.takeException(), isNull);
  }
  await t.pumpWidget(const SizedBox.shrink());
  session.close();
  expect(loads, 2);
}
