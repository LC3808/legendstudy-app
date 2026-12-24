import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/essay/university_catalog.dart';
import 'package:legendstudy_app/features/universities/presentation/university_mark.dart';

void main() {
  testWidgets(
    'catalogue marks use exact IDs and preserve one accessible name',
    (t) async {
      expect(universitySymbol('unknown'), isNull);
      expect(universitySymbol(null), isNull);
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
        expect(t.getSize(find.byType(FittedBox)), const Size.square(32));
        expect(t.takeException(), isNull);
      }
    },
  );
}
