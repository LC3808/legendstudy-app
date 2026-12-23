import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/internal_grades/grade_pages.dart';
import 'package:legendstudy_app/features/home/customization/home_grades.dart';
import 'package:legendstudy_app/features/home/customization/home_configuration.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const render = bool.fromEnvironment('HOME_RENDER');
  setUpAll(() async {
    if (!render) return;
    await (FontLoader('CorePreview')..addFont(
          File('/System/Library/Fonts/AppleSDGothicNeo.ttc')
              .readAsBytes()
              .then((b) => ByteData.sublistView(b)),
        ))
        .load();
    await (FontLoader(
      'MaterialIcons',
    )..addFont(rootBundle.load('fonts/MaterialIcons-Regular.otf'))).load();
  });
  testWidgets('home grades open LAB and refresh on return', (t) async {
    t.view.physicalSize = const Size(360, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final key = GlobalKey();
    var reads = 0;
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (_, _) => Scaffold(
            body: RepaintBoundary(
              key: key,
              child: Material(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: const HomeGrades(),
                ),
              ),
            ),
          ),
        ),
        GoRoute(
          path: '/lab/school-record',
          builder: (context, _) => Scaffold(
            body: TextButton(
              onPressed: () => context.pop(),
              child: const Text('내신 LAB'),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          authStateProvider.overrideWith(
            (ref) => Stream.value(const AuthStatus('student')),
          ),
          internalCapabilitiesProvider.overrideWith(
            (ref) async => {'grades': true},
          ),
          homeGradesProvider.overrideWith((ref) async {
            reads++;
            return [
              {
                'group': 'overall',
                'scheme': 'rank5',
                'average': 2.15,
                'latest_term': {
                  'academic_year': 2026,
                  'semester': 2,
                  'average': 2.0,
                },
                'change': -0.3,
              },
            ];
          }),
        ],
        child: MaterialApp.router(
          theme: ThemeData(fontFamily: render ? 'CorePreview' : null),
          routerConfig: router,
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('누적 평균 2.15등급'), findsOneWidget);
    if (render) {
      await t.runAsync(() async {
        final image =
            await (key.currentContext!.findRenderObject()
                    as RenderRepaintBoundary)
                .toImage(pixelRatio: 2);
        final data = await image.toByteData(format: ui.ImageByteFormat.png);
        File('/tmp/ls-home-grades.png')
            .writeAsBytesSync(data!.buffer.asUint8List());
        image.dispose();
      });
    }
    await t.tap(find.text('5등급제'));
    await t.pumpAndSettle();
    await t.tap(find.text('내신 LAB'));
    await t.pumpAndSettle();
    expect(reads, 2);
  });

  test('old layouts keep order and can opt in', () {
    final config = HomeConfiguration.fromJson({
      'config_version': 1,
      'cards': [
        {'card_id': 'dday', 'visible': true, 'display_order': 0},
      ],
    });
    expect(config.cards.first.id, 'dday');
    expect(config.cards.last.id, 'school_grades');
    expect(config.cards.last.visible, false);
  });
  testWidgets(
    'no fictitious grades, both schemes and change on narrow screen',
    (t) async {
      t.view.physicalSize = const Size(320, 700);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      Future<void> show(List<Map<String, dynamic>> rows) =>
          t.pumpWidget(MaterialApp(home: Scaffold(body: GradeSnapshot(rows))));
      await show([]);
      expect(find.textContaining('등록'), findsOneWidget);
      await show([
        for (final s in ['rank5', 'rank9'])
          {
            'group': 'overall',
            'scheme': s,
            'average': 2.15,
            'latest_term': {'academic_year': 2026, 'semester': 2, 'average': 2},
            'change': s == 'rank5' ? -0.3 : null,
          },
      ]);
      expect(find.text('5등급제'), findsOneWidget);
      expect(find.text('9등급제'), findsOneWidget);
      expect(find.text('누적 평균 2.15등급'), findsNWidgets(2));
      expect(find.text('2026학년도 2학기 평균 2.00등급'), findsNWidgets(2));
      expect(find.textContaining('0.30등급 상승'), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
}
