import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/essay/university_catalog.dart';
import 'package:legendstudy_app/features/universities/presentation/university_mark.dart';

void main() {
  testWidgets('all 42 university symbols decode at list size', (t) async {
    expect(essayUniversityCatalog, hasLength(42));
    t.view.physicalSize = const Size(780, 784);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    const shots = String.fromEnvironment('SCORE_SHOTS');
    if (shots.isNotEmpty) {
      await (FontLoader(
        'Pretendard',
      )..addFont(rootBundle.load('fonts/Pretendard-SemiBold.otf'))).load();
    }
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => Wrap(
              children: [
                for (final row in essayUniversityCatalog)
                  SizedBox(
                    width: 260,
                    height: 56,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 10),
                      child: universityLabel(
                        context,
                        row['universityId'] as String,
                        Text(
                          row['name'] as String,
                          style: const TextStyle(
                            fontFamily: 'Pretendard',
                            fontSize: 14,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    final images = t.widgetList<Image>(find.byType(Image)).toList();
    expect(images, hasLength(42));
    final context = t.element(find.byType(Scaffold));
    await t.runAsync(
      () => Future.wait([
        for (final image in images) precacheImage(image.image, context),
      ]),
    );
    await t.pumpAndSettle();
    expect(find.byIcon(Icons.account_balance_outlined), findsNothing);
    expect(find.byType(RawImage), findsNWidgets(42));
    for (final raw in t.widgetList<RawImage>(find.byType(RawImage))) {
      expect(raw.image, isNotNull);
    }
    expect(t.takeException(), isNull);
    if (shots.isNotEmpty) {
      await expectLater(
        find.byType(Scaffold),
        matchesGoldenFile('$shots/app-r3-symbols.png'),
      );
    }
  });

  testWidgets('unknown and broken marks keep the 32dp slot at 200%', (t) async {
    const name = '캠퍼스명이 아주 긴 대학교 (제2캠퍼스)';
    for (final id in [
      'unknown',
      essayUniversityCatalog.first['universityId'] as String,
    ]) {
      final symbol = universitySymbol(id);
      final fallback = id == 'unknown'
          ? symbol
          : ((symbol as SizedBox).child as Image).errorBuilder!(
              t.element(find.byType(MaterialApp)),
              Exception('missing'),
              null,
            );
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(2)),
              child: Builder(
                builder: (context) => SizedBox(
                  width: 260,
                  child: Column(
                    children: [
                      fallback,
                      universityLabel(context, 'unknown', const Text(name)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(find.byIcon(Icons.account_balance_outlined), findsNWidgets(2));
      expect(find.text(name), findsOneWidget);
      expect(
        t.getSize(find.byIcon(Icons.account_balance_outlined).first),
        const Size.square(32),
      );
      expect(t.takeException(), isNull);
    }
  });

  testWidgets(
    'catalogue marks use exact IDs and preserve one accessible name',
    (t) async {
      const examples = {
        'korea': 'korea-symbol.png',
        'yonsei': 'yonsei-official-v2.png',
        'dongguk': 'dongguk-symbol.png',
        'konkuk': 'konkuk-official-v2.png',
      };
      for (final row in essayUniversityCatalog) {
        final id = row['universityId'] as String;
        final name = row['name'] as String;
        final file = examples[row['sourceUniversityId']];
        final mark = universitySymbol(id);
        expect(mark, isNotNull, reason: name);
        if (file == null) continue;
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (context) => SizedBox(
                  width: 180,
                  child: universityLabel(context, id, Text(name)),
                ),
              ),
            ),
          ),
        );
        await t.pumpAndSettle();
        final image = t.widget<Image>(find.byType(Image));
        final provider = image.image;
        final asset =
            (provider is ResizeImage ? provider.imageProvider : provider)
                as AssetImage;
        expect(asset.assetName, 'assets/university-logos/$file');
        expect(image.excludeFromSemantics, isTrue);
        expect(find.text(name), findsOneWidget);
        expect(t.getSize(find.byType(Image)), const Size.square(32));
        expect(t.takeException(), isNull);
      }
    },
  );
}
