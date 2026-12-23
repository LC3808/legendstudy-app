import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/exams/classified_practice.dart';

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
              matchesGoldenFile('/private/tmp/ls4-m9/app-$name-$scale.png'),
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
