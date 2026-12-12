import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:legendstudy_app/core/theme/app_theme.dart';
import 'package:legendstudy_app/shared/widgets/compact_filter.dart';

void main() {
  testWidgets(
    'long Korean filter remains visible and selectable at 320px 200%',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      t.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      String? chosen;
      const label = '생활과 윤리 및 동아시아사 선택과목';
      await t.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Padding(
              padding: const EdgeInsets.all(20),
              child: Wrap(
                children: [
                  CompactFilter<String>(
                    value: 'long',
                    hint: const Text('과목 전체'),
                    items: const [
                      DropdownMenuItem(value: 'long', child: Text(label)),
                      DropdownMenuItem(value: 'other', child: Text('통합사회')),
                    ],
                    onChanged: (v) => chosen = v,
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await t.pumpAndSettle();
      expect(t.takeException(), isNull);
      final button = find.byType(DropdownButton<String>);
      expect(t.getRect(button).right, lessThanOrEqualTo(300));
      await t.tap(button);
      await t.pumpAndSettle();
      await t.tap(find.text('통합사회').last);
      await t.pumpAndSettle();
      expect(chosen, 'other');
      expect(t.takeException(), isNull);
    },
  );
}
