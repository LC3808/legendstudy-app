import 'dart:async';

import 'package:legendstudy_app/core/supabase/supabase_providers.dart';

import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/school_exams/school_exams.dart';
import 'package:legendstudy_app/features/school_exams/school_exams_page.dart';

class PrivateTestRepository extends SyntheticSchoolExamRepository {
  @override
  bool get synthetic => false;
}

void main() {
  for (final preview in [false, true]) {
    testWidgets(
      'private ${preview ? 'preview' : 'reader'} hides bytes on signout or account switch',
      (tester) async {
        final auth = StreamController<AuthStatus>();
        addTearDown(() {
          unawaited(auth.close());
        });
        final repo = PrivateTestRepository();
        final asset = SchoolExamFile(
          'private-owner-file.png',
          Uint8List.fromList(
            base64Decode(
              'iVBORw0KGgoAAAANSUhEUgAAAEAAAABACAIAAAAlC+aJAAAAeklEQVR4nO3PUQkAIBTAwFfGZMa3hCH8OITBAtxm7fN1wwUNaEEDWtCAFjSgBQ1oQQNa0IAWNKAFDWhBA1rQgBY0oAUNaEEDWtCAFjSgBQ1oQQNa0IAWNKAFDWhBA1rQgBY0oAUNaEEDWtCAFjSgBQ1oQQNa0IAWPHYBmGYxWlLxJbIAAAAASUVORK5CYII=',
            ),
          ),
          'image/png',
          1,
        );
        final record = SchoolExamRecord({
          'id': 'private',
          'exam_name': 'private-owner-title',
          'status': 'quarantined',
        });
        await tester.pumpWidget(
          ProviderScope(
            overrides: [authStateProvider.overrideWith((ref) => auth.stream)],
            child: MaterialApp(
              home: preview
                  ? SchoolExamFilePreview(file: asset, repository: repo)
                  : SchoolExamReadPage(
                      record: record,
                      files: [asset],
                      repository: repo,
                    ),
            ),
          ),
        );
        auth.add(AuthStatus(repo.owner));
        // Deliver the auth event and rebuild. A reader thumbnail may still
        // be decoding on an isolate when the user signs out.
        await tester.pump();
        await tester.pump();
        if (preview) {
          expect(find.byType(Image), findsOneWidget);
        } else {
          expect(find.text('private-owner-title'), findsOneWidget);
        }
        auth.add(AuthStatus(preview ? 'other-owner' : null));
        await tester.pumpAndSettle();
        expect(find.byType(Image), findsNothing);
        expect(find.text('private-owner-title'), findsNothing);
        expect(find.text('private-owner-file.png'), findsNothing);
        expect(find.text('계정이 변경되어 자료를 닫았어요.'), findsOneWidget);
        auth.add(AuthStatus(repo.owner));
        await tester.pumpAndSettle();
        expect(find.text('계정이 변경되어 자료를 닫았어요.'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
  final metadata = <String, dynamic>{
    'office_code': 'SYNTH',
    'school_code': '001',
    'school_name': '합성학교',
    'exam_name': '중간고사',
    'subject': '국어',
    'curriculum': '2022',
    'academic_year': 2026,
    'grade': 1,
    'semester': 1,
    'exam_type': 'midterm',
  };
  SchoolExamFile file(int n) =>
      SchoolExamFile('합성 $n.png', Uint8List.fromList([n]), 'image/png', 1);
  test(
    'private submission is idempotent and excluded from public search',
    () async {
      final repo = SyntheticSchoolExamRepository();
      final d = SchoolExamDraft(metadata: metadata, files: [file(1), file(2)]);
      await repo.submit(d);
      await repo.submit(d);
      expect((await repo.search({}, own: true)).length, 1);
      expect((await repo.search({})).every((r) => r.id != d.requestId), true);
      final row = (await repo.search({}, own: true)).single;
      expect((await repo.read(row)).map((f) => f.name), [
        '합성 1.png',
        '합성 2.png',
      ]);
      await repo.withdraw(row);
      await expectLater(repo.read(row), throwsStateError);
    },
  );
  test('duplicate file hash cannot be submitted twice', () {
    expect(
      () => SchoolExamDraft(
        metadata: metadata,
        files: [file(1), file(1)],
      ).validate(),
      throwsFormatException,
    );
  });
  test('40 pages and field validation', () {
    expect(
      () => SchoolExamDraft(
        metadata: metadata,
        files: List.generate(41, file),
      ).validate(),
      throwsFormatException,
    );
    expect(
      () => SchoolExamDraft(
        metadata: {...metadata, 'grade': 4},
        files: [file(1)],
      ).validate(),
      throwsFormatException,
    );
  });
  test('unsupported or disguised file rejected', () async {
    await expectLater(
      SchoolExamFile.inspect(
        'exam.pdf',
        Uint8List.fromList(utf8.encode('not a PDF')),
      ),
      throwsFormatException,
    );
  });
  testWidgets(
    'empty search, synthetic badge, upload and 200 percent small width',
    (tester) async {
      tester.view.physicalSize = const Size(320, 900);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            builder: (c, w) => MediaQuery(
              data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(2)),
              child: w!,
            ),
            home: SchoolExamsPage(repository: SyntheticSchoolExamRepository()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('합성 검수자료 · 실제 기출 아님'), findsOneWidget);
      await tester.enterText(find.byType(TextField).first, '존재하지 않는 학교');
      await tester.scrollUntilVisible(
        find.text('검색'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('검색'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.textContaining('자료가 아직 없어요'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining('자료가 아직 없어요'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('시험지 업로드'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('시험지 업로드'));
      await tester.pumpAndSettle();
      await tester.scrollUntilVisible(
        find.text('합성 학교 선택'),
        240,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('합성 학교 선택'), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}
