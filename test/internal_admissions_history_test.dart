import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_page.dart';

void main() {
  const render = bool.fromEnvironment('HISTORY_RENDER');
  setUpAll(() async {
    if (!render) return;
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
  });
  Map<String, dynamic> actualPublicHistory() {
    final data = jsonDecode(
      File('data/internal_admissions/official_outcomes.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    return {
      'records': (data['records'] as List)
          .where((r) => (r['route'] as Map)['campus'] == '미래')
          .toList(),
      'sources': data['sources'],
    };
  }

  test('compact maximum real history restores values sources and locators', () {
    final data = jsonDecode(
      File('data/internal_admissions/official_outcomes.json')
          .readAsStringSync(),
    ) as Map<String, dynamic>;
    final rows = (data['records'] as List)
        .where((r) => (r['route'] as Map)['campus'] == '서울')
        .toList();
    final routes = <Map<String, dynamic>>[];
    final routeIndex = <String, int>{};
    final sources = data['sources'] as List;
    final units = <String, dynamic>{};
    final metrics = <List<dynamic>>[];
    for (final raw in rows) {
      final r = raw as Map;
      final id = r['route_id'] as String;
      if (!routeIndex.containsKey(id)) {
        routeIndex[id] = routes.length;
        routes.add({'id': id, ...Map<String, dynamic>.from(r['route'] as Map)});
      }
      units[r['metric_key'] as String] = r['unit'];
      final loc = r['locator'] as Map;
      metrics.add([
        routeIndex[id],
        r['metric_key'],
        r['value'],
        r['value_status'],
        sources.indexWhere((s) => s['id'] == r['source_id']),
        loc['section'],
        loc['table_index'],
        loc['row_index'],
        loc['column_index'],
      ]);
    }
    final encoded = jsonEncode({
      'schema_version': 2,
      'routes': routes,
      'sources': sources,
      'metric_units': units,
      'metric_rows': metrics,
    });
    expect(utf8.encode(encoded).length, lessThan(900000));
    final restored =
        expandAdmissionHistory(
              jsonDecode(encoded) as Map<String, dynamic>,
            )['records']
            as List;
    expect(restored.length, 3788);
    for (var i = 0; i < rows.length; i++) {
      expect(restored[i]['value'], rows[i]['value']);
      expect(restored[i]['source_sha256'], rows[i]['source_sha256']);
      expect(
        restored[i]['locator']['row_index'],
        rows[i]['locator']['row_index'],
      );
    }
  });
  Future<void> mount(
    WidgetTester t, {
    double width = 390,
    double scale = 1,
  }) async {
    t.view.physicalSize = Size(width, 900);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(
      MaterialApp(
        theme: AppTheme.light.copyWith(
          textTheme: AppTheme.light.textTheme.apply(
            fontFamily: render ? 'PreviewKorean' : null,
          ),
        ),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(scale)),
          child: child!,
        ),
        home: RepaintBoundary(
          child: AdmissionHistoryPage(
            history: actualPublicHistory(),
            title: '연세대학교 · 미래',
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
  }

  Future<void> capture(WidgetTester t, String name) async {
    await t.runAsync(() async {
      RenderObject? b = t.renderObject(find.byType(Scaffold).first);
      while (b is! RenderRepaintBoundary) {
        b = b?.parent;
      }
      final image = await b.toImage(pixelRatio: 2);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      await Directory('wiki/assets/lab-general-admissions-20261212')
          .create(recursive: true);
      await File('wiki/assets/lab-general-admissions-20261212/$name.png')
          .writeAsBytes(data!.buffer.asUint8List());
      image.dispose();
    });
  }

  testWidgets(
    'real public rural data remains separate from other routes and missing values',
    (t) async {
      await mount(t);
      expect(find.text('공식 입결'), findsOneWidget);
      expect(find.textContaining('합격 가능성을 계산하지'), findsNothing);
      expect(find.byType(Switch), findsNothing);
      expect(find.text('전체 전형'), findsOneWidget);
      await t.tap(find.text('전체 전형'));
      await t.pumpAndSettle();
      await t.ensureVisible(
        find.widgetWithText(DropdownButtonFormField<String>, '세부 전형'),
      );
      await t.tap(
        find.widgetWithText(DropdownButtonFormField<String>, '세부 전형'),
      );
      await t.pumpAndSettle();
      await t.tap(find.text('농어촌학생전형').last);
      await t.pumpAndSettle();
      await t.ensureVisible(find.text('모집시기 · 전형 유형 · 세부 전형'));
      await t.pumpAndSettle();
      await t.tap(find.text('모집시기 · 전형 유형 · 세부 전형'));
      await t.pumpAndSettle();
      await t.scrollUntilVisible(
        find.text('농어촌학생전형').last,
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('농어촌학생전형'), findsWidgets);
      expect(find.text('학교생활우수자전형'), findsNothing);
      await t.scrollUntilVisible(
        find.text('모집시기 · 전형 유형 · 세부 전형'),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('모집시기 · 전형 유형 · 세부 전형'));
      await t.pumpAndSettle();
      final detail = find.widgetWithText(
        DropdownButtonFormField<String>,
        '세부 전형',
      );
      await t.ensureVisible(detail);
      await t.tap(detail);
      await t.pumpAndSettle();
      await t.tap(find.text('전체').last);
      await t.pumpAndSettle();
      expect(find.text('전체 전형'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets(
    'actual university PDF shows CSAT labels and its own source page',
    (t) async {
      final data = jsonDecode(
        File('data/internal_admissions/official_outcomes.json')
            .readAsStringSync(),
      ) as Map<String, dynamic>;
      final source = (data['sources'] as List).singleWhere(
        (s) => s['id'] == 'konkuk-glocal-2024-2026-outcomes',
      ) as Map;
      final rows = (data['records'] as List)
          .where((r) => r['source_id'] == source['id'])
          .toList();
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: AdmissionHistoryPage(
            history: {
              'records': rows,
              'sources': [source],
            },
            title: '건국대학교 · GLOCAL',
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.textContaining('과거 9등급제'), findsNothing);
      await t.scrollUntilVisible(
        find.text('원문과 지표 기준'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await t.ensureVisible(find.text('원문과 지표 기준').first);
      await t.pumpAndSettle();
      await t.tap(find.text('원문과 지표 기준').first);
      await t.pumpAndSettle();
      expect(find.text(source['title'] as String), findsOneWidget);
      expect(find.text('건국대학교 GLOCAL 입학처'), findsOneWidget);
      expect(find.textContaining('PDF 1쪽'), findsWidgets);
      expect(find.text('공식 원문 열기'), findsOneWidget);
      expect(find.textContaining('어디가'), findsNothing);
      expect(find.textContaining('csat_percentile'), findsNothing);
      expect(t.takeException(), isNull);
    },
  );
  for (final size in [(360.0, 1.0), (390.0, 1.0), (360.0, 2.0)]) {
    testWidgets('public outcomes layout ${size.$1} ${size.$2}', (t) async {
      await mount(t, width: size.$1, scale: size.$2);
      expect(find.byType(Switch), findsNothing);
      expect(t.takeException(), isNull);
      if (render) {
        await capture(t, 'results-${size.$1.toInt()}-${size.$2.toInt()}x');
        await t.scrollUntilVisible(
          find.text('공개 지표 비교'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await t.pumpAndSettle();
        await capture(
          t,
          'admissions-history-${size.$1.toInt()}-${size.$2.toInt()}x',
        );
        await t.scrollUntilVisible(
          find.text('연도별 입시 결과'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        await capture(
          t,
          'admissions-history-trend-${size.$1.toInt()}-${size.$2.toInt()}x',
        );
      }
    });
  }
}
