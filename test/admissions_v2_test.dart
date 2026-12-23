import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';

import 'package:legendstudy_app/features/applications/application_editor.dart';
import 'package:legendstudy_app/features/applications/application_repository.dart';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:legendstudy_app/features/admissions/admissions.dart';
import 'package:legendstudy_app/features/personal/personal_providers.dart';
import 'package:legendstudy_app/features/personal/domain/personal_models.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_history_page.dart';

void main() {
  const render = bool.fromEnvironment('ADMISSION_CHIPS_RENDER');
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
  final data = jsonDecode(
    File('test/fixtures/trackc-mirae.json').readAsStringSync(),
  ) as Json;
  final plan = data['plan'] as Json;
  for (final width in [360.0, 390.0]) {
    testWidgets('Mirae official plan and public history at $width', (t) async {
      t.view.physicalSize = Size(width, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      final goals = <Json>[];
      final calls = <Json>[];
      await t.pumpWidget(
        ProviderScope(
          overrides: [
            authStateProvider.overrideWith(
              (ref) => Stream.value(const AuthStatus('qa')),
            ),
            currentProfileProvider.overrideWith(
              (ref) async => UserProfile(
                id: 'qa',
                gradeLevel: width == 390 ? 3 : 2,
                academicStatus: 'student',
              ),
            ),
            applicationRepositoryProvider.overrideWithValue(
              ApplicationRepository(
                (name, args) async =>
                    throw StateError('No implicit application writes'),
                () => 'qa',
                'qa',
              ),
            ),
            applicationsProvider.overrideWith((ref) async => []),
            admissionsRpcProvider.overrideWithValue((name, args) async {
              switch (name) {
                case 'my_overview':
                  return {
                    'goals': [...goals],
                  };
                case 'calendar':
                  return [];
                case 'search':
                  return args['p_units'] == true ? [plan] : data['university'];
                case 'unit_detail':
                  return plan;
                case 'university_detail':
                  return data['detail'];
                case 'public_outcomes':
                  return data['outcomes'];
                case 'goal_save':
                  calls.add(args);
                  if (calls.length == 1) throw Exception('offline');
                  goals.add({
                    ...plan,
                    'tracks': ['일반전형'],
                    'track_phases': ['정시'],
                    'track_ids': args['p_track_ids'],
                    'id': args['p_id'],
                    'revision': 1,
                  });
                  return {};
                case 'goal_delete':
                  goals.clear();
                  return {};
                default:
                  throw StateError(name);
              }
            }),
          ],
          child: MaterialApp(
            theme: AppTheme.light,
            debugShowCheckedModeBanner: false,
            home: MediaQuery(
              data: MediaQueryData(
                size: Size(width, 844),
                textScaler: TextScaler.linear(width == 360 ? 2 : 1),
              ),
              child: const Scaffold(body: AdmissionsPage()),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      Future<void> tap(String text) async {
        final f = find.text(text).last;
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      final chip = t.widget<ChoiceChip>(find.byType(ChoiceChip).first);
      expect(chip.labelStyle?.fontFamily, 'Pretendard');
      expect(chip.labelStyle?.fontWeight, FontWeight.w600);
      Future<void> capture(String name) async {
        if (render) {
          await expectLater(
            find.byType(MaterialApp),
            matchesGoldenFile('/private/tmp/ls4-admissions/$name-$width.png'),
          );
        }
      }

      await capture('chips');
      await tap('대학 검색');
      await tap('학과·모집단위');
      await tap('전형 · 입결');
      for (final phase in ['수시', '정시']) {
        final button = find.widgetWithText(ChoiceChip, phase).first;
        await t.ensureVisible(button);
        await t.pumpAndSettle();
        if (!t.widget<ChoiceChip>(button).selected) {
          await t.tap(button);
          await t.pumpAndSettle();
        }
        expect(t.widget<ChoiceChip>(button).selected, isTrue);
        final track = rows(plan['tracks'])
            .firstWhere((r) => r['phase'] == phase);
        expect(find.textContaining(track['name'] as String), findsWidgets);
      }
      await tap('입결');
      await tap('공개 입결 표와 그래프');
      expect(find.byType(AdmissionHistoryPage), findsOneWidget);
      await t.pageBack();
      await t.pumpAndSettle();
      await tap('목표에 추가');
      final check = find.byType(CheckboxListTile).last;
      await t.ensureVisible(check);
      await t.tap(check);
      await t.pumpAndSettle();
      await tap('목표 저장');
      await tap('목표 저장');
      expect(calls.first['p_id'], calls.last['p_id']);
      expect(calls.last['p_track_ids'], hasLength(1));
      await t.pageBack();
      await t.pumpAndSettle();
      await tap('나의 입시');
      await capture('goals');
      if (const bool.fromEnvironment('APP96_QA')) {
        await tap('나의 입시 준비 현황');
        final chosen = find.byType(CheckboxListTile).first;
        await t.ensureVisible(chosen);
        await t.pumpAndSettle();
        await t.tap(chosen);
        await t.pumpAndSettle();
        final track = rows(plan['tracks']).firstWhere(
          (r) => r['id'] == (calls.last['p_track_ids'] as List).single,
        );
        expect(find.text('모집인원 ${track["quota"]}명'), findsOneWidget);
        expect(find.text('나의 성적'), findsOneWidget);
        await capture('prep');
        await tap('나의 입시 준비 현황');
        await t.drag(find.text('나의 입시 준비 현황'), const Offset(0, 450));
        await t.pumpAndSettle();
      }
      await tap('나의 목표');
      if (width == 390) {
        await tap('실제 지원 기록');
        final editor = t.state<ApplicationEditorState>(
          find.byType(ApplicationEditor),
        );
        expect(editor.type, '정시');
        expect(editor.division.text, '미래 · 간호학과');
        expect(editor.university?.name, '연세대학교');
        expect(editor.track.text, '일반전형');
        expect(editor.year.text, '2028');
        await t.pageBack();
        await t.pumpAndSettle();
      } else {
        expect(find.text('실제 지원 기록'), findsNothing);
      }
      await tap('목표 편집');
      await tap('목표 삭제');
      await tap('취소');
      expect(goals, hasLength(1));
      await tap('목표 삭제');
      await tap('확인');
      expect(goals, isEmpty);
    });
  }
}
