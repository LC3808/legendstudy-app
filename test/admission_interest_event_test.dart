import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/supabase/supabase_providers.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/features/home/day_event_providers.dart';
import 'package:legendstudy_app/features/home/day_target_providers.dart'
    show dayTargetClockProvider;
import 'package:legendstudy_app/features/home/domain/admission_day_event.dart';
import 'package:legendstudy_app/features/home/presentation/day_target_card.dart';

import 'admission_day_event_test.dart' show AdmissionFixture, officialRow;

void main() {
  test(
    'missing additive contract remains application; scoped names are immutable',
    () {
      expect(
        AdmissionDayEvent.fromJson(officialRow()).associationKind,
        'application',
      );
      final row = {
        ...officialRow(),
        'association_kind': 'interest',
        'admission_names': ['추천형', '추천형'],
        'division_names': ['국어국문학과'],
      };
      final event = AdmissionDayEvent.fromJson(row);
      expect(event.associationLabel, '관심 대학 일정');
      expect(event.admissionNames, ['추천형']);
      expect(() => event.divisionNames.add('변경'), throwsUnsupportedError);
      expect(event.displayTitle, '아주대학교 논술고사');
    },
  );
  test('explicit unlinked cancellation never implies an application', () {
    final event = AdmissionDayEvent.fromJson({
      ...officialRow(status: 'CANCELLED'),
      'association_kind': 'unlinked',
    });
    expect(event.associationKind, 'unlinked');
    expect(event.associationLabel, '공식 일정');
  });
  test('invalid association or non-string source scope is rejected', () {
    for (final extra in [
      {'association_kind': 'applied_inferred'},
      {
        'admission_names': [true],
      },
      {'division_names': '학과'},
    ]) {
      expect(
        () => AdmissionDayEvent.fromJson({...officialRow(), ...extra}),
        throwsFormatException,
      );
    }
  });
  for (final kind in ['interest', 'both']) {
    for (final scale in [1.0, 2.0]) {
      testWidgets(
        '$kind badge and hide restore preserve association at ${scale}x',
        (t) async {
          t.view.physicalSize = const Size(360, 900);
          t.view.devicePixelRatio = 1;
          addTearDown(t.view.resetPhysicalSize);
          addTearDown(t.view.resetDevicePixelRatio);
          final repo = AdmissionFixture()
            ..official = {
              ...officialRow(),
              'association_kind': kind,
              'admission_names': ['학생부교과전형[추천형]', '추천형'],
              'division_names': ['국어국문학과'],
            };
          final container = ProviderContainer(
            overrides: [
              authStateProvider.overrideWith(
                (ref) => Stream.value(const AuthStatus('owner-a')),
              ),
              dayEventRepositoryProvider.overrideWithValue(repo),
              dayTargetClockProvider.overrideWith(
                (ref) => Stream.value(DateTime.utc(2026, 11, 20, 3)),
              ),
            ],
          );
          addTearDown(container.dispose);
          await t.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp(
                theme: AppTheme.light,
                builder: (c, w) => MediaQuery(
                  data: MediaQuery.of(c)
                      .copyWith(textScaler: TextScaler.linear(scale)),
                  child: w!,
                ),
                home: const Scaffold(
                  body: SingleChildScrollView(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: DayTargetCard(),
                    ),
                  ),
                ),
              ),
            ),
          );
          await t.pumpAndSettle();
          final label = kind == 'interest' ? '관심 대학 일정' : '관심·지원 대학 일정';
          expect(find.text(label), findsOneWidget);
          await t.tap(find.text('설정'));
          await t.pumpAndSettle();
          expect(find.text(label), findsWidgets);
          expect(find.text('모집단위: 국어국문학과'), findsOneWidget);
          if (kind == 'interest') {
            expect(find.textContaining('실제 지원 내역은 아니에요'), findsOneWidget);
          }
          // Visibility operations use the unchanged provider/repository contract.
          final controller = container.read(dayEventsProvider.notifier);
          await controller.deleteEvent('auto-1');
          await t.pumpAndSettle();
          expect(controller.admissionEvents.single.associationKind, kind);
          expect(controller.admissionEvents.single.isDismissed, isTrue);
          await controller.restoreAdmissionEvent(
            controller.admissionEvents.single,
          );
          await t.pumpAndSettle();
          expect(controller.admissionEvents.single.associationKind, kind);
          expect(repo.actions, 2);
          expect(t.takeException(), isNull);
        },
      );
    }
  }
}
