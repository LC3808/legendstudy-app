import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/features/internal_admissions/admission_charts.dart';

Map<String, dynamic> sample(
  String? value, {
  String max = '100',
  String binding = 'same',
  String id = 'curricular',
}) => {
  'binding_sha256': binding,
  'primary_component_id': id,
  'components': {
    id: {'value': value, 'max_value': max, 'unit': '점'},
  },
};
void main() {
  testWidgets(
    'comparison uses same rule and scale and preserves zero as known',
    (t) async {
      await t.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AdmissionComparisonChart(
              actual: sample('0'),
              target: sample('80'),
            ),
          ),
        ),
      );
      final bars = t
          .widgetList<LinearProgressIndicator>(
            find.byType(LinearProgressIndicator),
          )
          .toList();
      expect(bars.map((b) => b.value), [0, .8]);
      expect(find.text('0.00점'), findsOneWidget);
    },
  );
  testWidgets(
    'unknown and incompatible rule component or maximum never draw false comparisons',
    (t) async {
      for (final target in [
        sample(null),
        sample('90', max: '1000'),
        sample('90', binding: 'different-rank9'),
        sample('90', id: 'total'),
      ]) {
        await t.pumpWidget(
          MaterialApp(
            home: Scaffold(
              body: AdmissionComparisonChart(
                actual: sample('80'),
                target: target,
              ),
            ),
          ),
        );
        expect(find.byType(LinearProgressIndicator), findsNothing);
      }
    },
  );
  testWidgets(
    'improvement unknown has no zero bar and known relative effect is display only',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                AdmissionImprovementBar(value: null, maximum: 5),
                AdmissionImprovementBar(value: 2, maximum: 5),
              ],
            ),
          ),
        ),
      );
      expect(
        t
            .widget<LinearProgressIndicator>(
              find.byType(LinearProgressIndicator),
            )
            .value,
        .4,
      );
    },
  );
}
