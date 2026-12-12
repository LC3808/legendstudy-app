import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart';
import 'package:legendstudy_app/features/internal_grades/internal_grades.dart';
import 'package:legendstudy_app/features/school/school_providers.dart';
import 'package:legendstudy_app/internal_lab_preview.dart' show PreviewSchools;

void main() {
  setUpAll(() async {
    if (const bool.fromEnvironment('UI_RENDER')) {
      await (FontLoader(
        'MaterialIcons',
      )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
      await (FontLoader('Roboto')..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
      await (FontLoader('PreviewKorean')..addFont(
            File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
                .readAsBytes()
                .then(ByteData.sublistView),
          ))
          .load();
    }
  });
  Future<MemoryGradeRepository> repo() async {
    final r = MemoryGradeRepository('synthetic');
    await r.save(
      id: 'synthetic-course',
      expectedRevision: 0,
      requestId: 'initial',
      context: {
        'entry_year': 2025,
        'academic_year': 2026,
        'grade': 2,
        'semester': 1,
        'curriculum': '2022',
        'school_office': 'SYNTHETIC',
        'school_code': '01',
      },
      values: {
        'subject_name': '합성 국어',
        'subject_group': '국어',
        'category': 'general',
        'scheme': 'rank5',
        'credits': 3.5,
        'rank_grade': 2,
      },
    );
    return r;
  }

  final boundary = GlobalKey();
  Future<void> mount(WidgetTester t, Widget child, {double scale = 1}) async {
    t.view.physicalSize = const Size(360, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          schoolRepositoryProvider.overrideWithValue(PreviewSchools()),
        ],
        child: MaterialApp(
          theme: AppTheme.light.copyWith(
            chipTheme: AppTheme.light.chipTheme.copyWith(
              labelStyle:
                  (AppTheme.light.chipTheme.labelStyle ?? const TextStyle())
                      .copyWith(fontFamily: 'PreviewKorean'),
              secondaryLabelStyle:
                  (AppTheme.light.chipTheme.secondaryLabelStyle ??
                          const TextStyle())
                      .copyWith(fontFamily: 'PreviewKorean'),
            ),
            appBarTheme: AppTheme.light.appBarTheme.copyWith(
              titleTextStyle: AppTheme.light.appBarTheme.titleTextStyle!
                  .copyWith(fontFamily: 'PreviewKorean'),
            ),
            textTheme: AppTheme.light.textTheme.apply(
              fontFamily: 'PreviewKorean',
            ),
          ),
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: const [Locale('ko')],
          builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(textScaler: TextScaler.linear(scale)),
            child: w!,
          ),
          home: RepaintBoundary(
            key: boundary,
            child: Scaffold(body: child),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> capture(WidgetTester t, String name) async {
    if (!const bool.fromEnvironment('UI_RENDER')) return;
    await t.pumpAndSettle();
    await t.runAsync(() async {
      final image =
          await (boundary.currentContext!.findRenderObject()
                  as RenderRepaintBoundary)
              .toImage(pixelRatio: 2);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      final d = Directory('wiki/assets/internal-lab-phase1');
      d.createSync(recursive: true);
      File('${d.path}/$name.png').writeAsBytesSync(bytes!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets('empty state does not fabricate student scores', (t) async {
    await mount(t, GradeHome(repository: MemoryGradeRepository('empty')));
    expect(find.textContaining('아직 입력한 성적'), findsOneWidget);
    expect(t.takeException(), isNull);
    await capture(t, 'home-empty');
  });
  testWidgets(
    'analysis renders server-style grouped metrics and 200 percent layout',
    (t) async {
      await mount(t, GradeAnalysis(repository: await repo()), scale: 2);
      await t.scrollUntilVisible(
        find.text('전체 · 5등급제'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('평균 2.0등급'), findsWidgets);
      expect(t.takeException(), isNull);
      await capture(t, 'analysis-200');
    },
  );
  testWidgets('editor corrects record without creating another', (t) async {
    final r = await repo();
    await mount(t, GradeEditor(repository: r, course: (await r.list()).single));
    await t.scrollUntilVisible(
      find.byKey(const ValueKey('subject_name')),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.enterText(find.byKey(const ValueKey('subject_name')), '합성 수정 국어');
    FocusManager.instance.primaryFocus?.unfocus();
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.widgetWithText(FilledButton, '저장'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    await t.ensureVisible(find.widgetWithText(FilledButton, '저장'));
    await t.pumpAndSettle();
    await t.tap(find.widgetWithText(FilledButton, '저장'));
    await t.pumpAndSettle();
    expect((await r.list()).single.values['subject_name'], '합성 수정 국어');
    expect((await r.list()).single.revision, 2);
    expect(t.takeException(), isNull);
  });
  testWidgets('editor small-screen large text and detail fields', (t) async {
    final r = await repo();
    await mount(
      t,
      GradeEditor(repository: r, course: (await r.list()).single),
      scale: 2,
    );
    expect(t.takeException(), isNull);
    await capture(t, 'input-200');
  });
  testWidgets('native home opens actual input route', (t) async {
    await mount(t, GradeHome(repository: MemoryGradeRepository('empty')));
    await t.tap(find.widgetWithText(FilledButton, '성적 입력'));
    await t.pumpAndSettle();
    expect(find.byType(GradeEditor), findsOneWidget);
    expect(t.takeException(), isNull);
  });
  testWidgets(
    'review milestone native surfaces use explicit synthetic records',
    (t) async {
      final r = await repo();
      await mount(t, GradeHome(repository: r));
      await capture(t, 'milestone-home');
      await mount(
        t,
        GradeEditor(repository: r, course: (await r.list()).single),
      );
      expect(
        t
            .widget<TextFormField>(find.byKey(const ValueKey('academic_year')))
            .enabled,
        isFalse,
      );
      await capture(t, 'milestone-context');
      await t.scrollUntilVisible(
        find.byKey(const ValueKey('subject_name')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await capture(t, 'milestone-input');
      await mount(t, GradeAnalysis(repository: r));
      await capture(t, 'milestone-analysis');
      await t.tap(find.text('학기 추이'));
      await t.pumpAndSettle();
      await capture(t, 'milestone-trend');
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('empty home accepts a newly entered course and refreshes', (
    t,
  ) async {
    final r = MemoryGradeRepository('synthetic');
    await mount(t, GradeHome(repository: r));
    await t.tap(find.widgetWithText(FilledButton, '성적 입력'));
    await t.pumpAndSettle();
    Future<void> reach(Finder finder) async {
      FocusManager.instance.primaryFocus?.unfocus();
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        finder,
        240,
        scrollable: find.byType(Scrollable).first,
        maxScrolls: 60,
      );
      await t.ensureVisible(finder);
      await t.pumpAndSettle();
    }

    for (final e in {'entry_year': '2025', 'academic_year': '2026'}.entries) {
      await reach(find.byKey(ValueKey(e.key)));
      await t.enterText(find.byKey(ValueKey(e.key)), e.value);
    }
    for (final e in {'grade': '2학년', 'semester': '1학기'}.entries) {
      await reach(find.byKey(ValueKey(e.key)));
      await t.tap(find.byKey(ValueKey(e.key)));
      await t.pumpAndSettle();
      await t.tap(find.text(e.value).last);
      await t.pumpAndSettle();
    }
    await reach(find.byKey(const ValueKey('curriculum')));
    await t.enterText(find.byKey(const ValueKey('curriculum')), '2022');
    final school = find.byWidgetPredicate(
      (w) => w is TextField && w.decoration?.labelText == '학교 검색',
    );
    await reach(school);
    await t.enterText(school, '합성');
    await reach(find.widgetWithText(OutlinedButton, '검색'));
    await t.tap(find.widgetWithText(OutlinedButton, '검색'));
    await t.pumpAndSettle();
    for (final e in {
      'subject_name': '직접 입력한 합성 국어',
      'credits': '3',
      'rank_grade': '2',
    }.entries) {
      await reach(find.byKey(ValueKey(e.key)));
      await t.enterText(find.byKey(ValueKey(e.key)), e.value);
    }
    await reach(find.widgetWithText(FilledButton, '저장'));
    await t.tap(find.widgetWithText(FilledButton, '저장'));
    await t.pumpAndSettle();
    expect((await r.list()).single.values['subject_name'], '직접 입력한 합성 국어');
    expect(find.byType(GradeHome), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
