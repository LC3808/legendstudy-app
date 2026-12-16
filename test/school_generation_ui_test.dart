import 'dart:convert';
import 'dart:ffi' show Abi;
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdfrx/pdfrx.dart';
import 'package:share_plus/share_plus.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/school_exams/school_generation_page.dart';
import 'package:legendstudy_app/features/school_exams/school_generation_repository.dart';
import 'package:legendstudy_app/features/school_exams/school_exam_generation.dart';
import 'package:legendstudy_app/features/school_exams/school_exam_download.dart';

class FakeGeneration extends SchoolGenerationRepository {
  FakeGeneration()
    : f = jsonDecode(
        File('test/fixtures/school_generation_review.json').readAsStringSync(),
      ) as Map<String, dynamic>;
  final Map<String, dynamic> f;
  bool reject = false, submitLost = false, disposed = false;
  int reads = 0, submits = 0;
  final requests = <Map<String, dynamic>>[];
  @override
  bool get preview => true;
  @override
  bool get enabled => !disposed;
  @override
  Future<List<SchoolGenerationSource>> sources() async => [
    for (final s in (f['catalog'] as Map)['sources'] as List)
      SchoolGenerationSource(Map<String, dynamic>.from(s as Map)),
  ];
  @override
  Future<SchoolGenerationJob> submit(Map<String, dynamic> request) async {
    requests.add(jsonDecode(jsonEncode(request)) as Map<String, dynamic>);
    submits++;
    if (submitLost && submits == 1) throw StateError('NETWORK');
    return SchoolGenerationJob(Map<String, dynamic>.from(f['queued'] as Map));
  }

  @override
  Future<SchoolGenerationJob> status(String id) async =>
      SchoolGenerationJob(Map<String, dynamic>.from(f['completed'] as Map));
  @override
  Future<SchoolGenerationJob> run(String id) async => reject
      ? SchoolGenerationJob({
          'id': id,
          'state': 'failed',
          'retry_allowed': true,
        })
      : status(id);
  @override
  Future<SchoolGenerationJob> retry(String id) async =>
      SchoolGenerationJob(Map<String, dynamic>.from(f['queued'] as Map));
  @override
  Future<SchoolExamGenerationResult> result(String id) async {
    reads++;
    if (reject) throw StateError('SOURCE_CHANGED');
    return decodeSchoolGenerationResult(
      Map<String, dynamic>.from(f['result'] as Map),
    );
  }

  @override
  void dispose() {
    disposed = true;
  }
}

void main() {
  const render = bool.fromEnvironment('UI_RENDER');
  setUpAll(() async {
    Pdfrx.cacheDirectoryPath = Directory.systemTemp.path;
    final host =
        '${Platform.isMacOS ? 'mac' : 'linux'}-${Abi.current().toString().contains('arm64') ? 'arm64' : 'x64'}';
    final suffix = Platform.isMacOS ? 'libpdfium.dylib' : 'libpdfium.so';
    Pdfrx.pdfiumModulePath =
        Directory('.dart_tool/hooks_runner/shared/pdfium_dart/build')
            .listSync(recursive: true)
            .whereType<File>()
            .lastWhere((f) => f.path.endsWith('/$host/$suffix'))
            .absolute
            .path;
    await pdfrxFlutterInitialize();
    if (render) {
      for (final family in ['Roboto', 'PreviewKorean']) {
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
    }
  });
  Future<void> mount(WidgetTester t, Widget page, {double scale = 1}) async {
    t.view.physicalSize = const Size(360, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme.apply(
            fontFamily: render ? 'PreviewKorean' : null,
          ),
          appBarTheme: AppTheme.light.appBarTheme.copyWith(
            titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle?.copyWith(
              fontFamily: render ? 'PreviewKorean' : null,
            ),
          ),
        ),
        builder: (c, w) => MediaQuery(
          data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(scale)),
          child: w!,
        ),
        home: page,
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> reach(WidgetTester t, Finder finder) async {
    await t.scrollUntilVisible(
      finder,
      250,
      scrollable: find.byType(Scrollable).first,
      maxScrolls: 60,
    );
    await t.ensureVisible(finder);
    await t.pumpAndSettle();
  }

  Future<void> shot(WidgetTester t, String name) async {
    expect(t.takeException(), isNull);
    if (!render) return;
    await t.runAsync(() async {
      RenderObject? boundary = t.renderObject(find.byType(Scaffold).last);
      while (boundary is! RenderRepaintBoundary) {
        boundary = boundary?.parent;
      }
      final image = await boundary.toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      await File('wiki/assets/internal-lab-followup/generation-$name.png')
          .writeAsBytes(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  Future<void> generate(WidgetTester t) async {
    t.state<ScrollableState>(find.byType(Scrollable).first).position.jumpTo(0);
    await t.pumpAndSettle();
    await t.tap(find.byType(CheckboxListTile).first);
    await t.tap(find.byType(CheckboxListTile).last);
    final button = find.widgetWithText(FilledButton, '합성 응용 문제 생성');
    await reach(t, button);
    await t.tap(button);
    await t.pumpAndSettle();
  }

  testWidgets('production page stays unavailable', (t) async {
    await mount(
      t,
      SchoolGenerationPage(repository: UnavailableSchoolGenerationRepository()),
    );
    expect(find.textContaining('준비 중'), findsOneWidget);
    expect(find.byType(FilledButton), findsNothing);
  });
  for (final scale in [1.0, 2.0]) {
    testWidgets('generation actual PDF pair share and layout at $scale', (
      t,
    ) async {
      final repo = FakeGeneration();
      var shares = 0, saves = 0;
      await mount(
        t,
        SchoolGenerationPage(
          repository: repo,
          save: (bytes, name) async {
            expect(bytes.take(5), [37, 80, 68, 70, 45]);
            saves++;
            return SchoolExamSaveResult.saved;
          },
          share: (files, origin) async {
            expect(files.length, 2);
            expect(files[0].hash, isNot(files[1].hash));
            expect(origin.width, greaterThan(0));
            shares++;
            return ShareResultStatus.success;
          },
        ),
        scale: scale,
      );
      await shot(t, 'select-${scale == 1 ? '360' : '200'}');
      await reach(t, find.widgetWithText(FilledButton, '합성 응용 문제 생성'));
      expect(
        t
            .widget<FilledButton>(
              find.widgetWithText(FilledButton, '합성 응용 문제 생성'),
            )
            .onPressed,
        isNull,
      );
      await generate(t);
      expect(find.text('정답·해설 확인 완료'), findsOneWidget);
      t
          .state<ScrollableState>(find.byType(Scrollable).first)
          .position
          .jumpTo(0);
      await t.pumpAndSettle();
      await shot(t, 'result-${scale == 1 ? '360' : '200'}');
      final download = find.widgetWithText(FilledButton, 'PDF 다운로드').first;
      await reach(t, download);
      await t.tap(download);
      await t.pumpAndSettle();
      expect(saves, 1);
      final share = find.widgetWithText(OutlinedButton, '문제지·해설 함께 공유');
      await reach(t, share);
      await t.tap(share);
      await t.pumpAndSettle();
      expect(shares, 1);
      expect(repo.reads, 3);
      if (scale == 1) {
        ScaffoldMessenger.of(t.element(find.byType(SchoolGenerationPage)))
            .clearSnackBars();
        await t.pumpAndSettle();
        final preview = find.widgetWithText(OutlinedButton, '미리보기').first;
        await reach(t, preview);
        await t.tap(preview);
        await t.pumpAndSettle();
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
          await t.pumpAndSettle();
        }
        expect(find.byType(PdfViewer), findsOneWidget);
        await shot(t, 'question-preview');
        await t.pageBack();
        await t.pumpAndSettle();
        final answers = find.widgetWithText(OutlinedButton, '미리보기').last;
        await reach(t, answers);
        await t.tap(answers);
        await t.pumpAndSettle();
        for (var i = 0; i < 8; i++) {
          await t.runAsync(
            () => Future<void>.delayed(const Duration(milliseconds: 150)),
          );
          await t.pumpAndSettle();
        }
        await shot(t, 'answer-preview');
      }
      expect(t.takeException(), isNull);
    });
  }
  testWidgets(
    'failed validation cannot download or share and selection survives retry',
    (t) async {
      final repo = FakeGeneration()..reject = true;
      await mount(t, SchoolGenerationPage(repository: repo));
      await generate(t);
      expect(find.text('문항 검증에 실패했어요'), findsOneWidget);
      expect(find.text('PDF 다운로드'), findsNothing);
      expect(find.text('문제지·해설 함께 공유'), findsNothing);
      repo.reject = false;
      final retry = find.text('한 번 더 생성·검증');
      await reach(t, retry);
      await t.tap(retry);
      await t.pumpAndSettle();
      expect(find.text('정답·해설 확인 완료'), findsOneWidget);
      expect(repo.submits, 1);
    },
  );
  testWidgets('lost submit response retries identical command', (t) async {
    final repo = FakeGeneration()..submitLost = true;
    await mount(t, SchoolGenerationPage(repository: repo));
    await generate(t);
    final retry = find.text('다시 확인');
    await reach(t, retry);
    await t.tap(retry);
    await t.pumpAndSettle();
    expect(repo.requests.length, 2);
    expect(repo.requests[0], repo.requests[1]);
    expect(find.text('정답·해설 확인 완료'), findsOneWidget);
  });
  testWidgets('rights revoked before share prevents native export', (t) async {
    final repo = FakeGeneration();
    var shares = 0;
    await mount(
      t,
      SchoolGenerationPage(
        repository: repo,
        share: (_, _) async {
          shares++;
          return ShareResultStatus.success;
        },
      ),
    );
    await generate(t);
    repo.reject = true;
    final share = find.text('문제지·해설 함께 공유');
    await reach(t, share);
    await t.tap(share);
    await t.pumpAndSettle();
    expect(shares, 0);
    expect(find.text('PDF 다운로드'), findsNothing);
    expect(find.textContaining('원본의 권한'), findsOneWidget);
  });
}
