import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';
import '../internal_grades/lab_presentation.dart';

/// Display ratios only. Conversion and deltas remain server-authoritative.
/// Unknown, mismatched components or scales are never drawn as zero/equal scores.
class AdmissionComparisonChart extends StatelessWidget {
  const AdmissionComparisonChart({
    super.key,
    required this.actual,
    required this.target,
  });
  final Map<String, dynamic> actual, target;
  @override
  Widget build(BuildContext context) {
    final id = actual['primary_component_id'];
    final a = (actual['components'] as Map?)?[id] as Map?;
    final b = (target['components'] as Map?)?[id] as Map?;
    double? number(dynamic v) {
      final n = double.tryParse('$v');
      return n != null && n.isFinite ? n : null;
    }

    final current = number(a?['value']), future = number(b?['value']);
    final max = number(a?['max_value']), targetMax = number(b?['max_value']);
    final sameRule =
        actual['binding_sha256'] != null &&
        actual['binding_sha256'] == target['binding_sha256'];
    if (!sameRule ||
        id == null ||
        id != target['primary_component_id'] ||
        current == null ||
        future == null ||
        max == null ||
        max <= 0 ||
        max != targetMax ||
        a?['unit'] != b?['unit'] ||
        current < 0 ||
        future < 0 ||
        current > max ||
        future > max) {
      return const Text(
        '같은 반영 항목의 점수가 확인되면 비교 그래프를 보여 드려요.',
        style: AppTokens.secondary,
      );
    }
    Widget bar(String label, double value, Color color) => Padding(
      padding: const EdgeInsets.only(top: LabSpace.gap),
      child: Semantics(
        label:
            '$label 교과 환산점수 ${value.toStringAsFixed(2)}점, ${max.toStringAsFixed(0)}점 척도',
        child: ExcludeSemantics(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                alignment: WrapAlignment.spaceBetween,
                spacing: LabSpace.gap,
                children: [
                  Text(label, style: AppTokens.cardTitle),
                  Text(
                    '${value.toStringAsFixed(2)}점',
                    style: AppTokens.secondary,
                  ),
                ],
              ),
              const SizedBox(height: LabSpace.caption),
              LinearProgressIndicator(
                value: value / max,
                minHeight: AppTokens.space12,
                color: color,
                backgroundColor: AppTokens.divider.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(AppTokens.space8),
              ),
            ],
          ),
        ),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('현재와 목표 비교', style: LabText.card),
        bar('현재', current, AppTokens.textSecondary),
        bar('목표', future, AppTokens.primaryInk),
        const SizedBox(height: LabSpace.caption),
        Text(
          '같은 교과 항목 · ${max.toStringAsFixed(0)}점 척도 · 전형 총점 아님',
          style: AppTokens.caption,
        ),
      ],
    );
  }
}

class AdmissionImprovementBar extends StatelessWidget {
  const AdmissionImprovementBar({
    super.key,
    required this.value,
    required this.maximum,
    this.color = AppTokens.primaryInk,
  });
  final Color color;
  final double? value;
  final double maximum;
  @override
  Widget build(BuildContext context) {
    if (value == null ||
        !value!.isFinite ||
        value! < 0 ||
        maximum <= 0 ||
        value! > maximum) {
      return const SizedBox.shrink();
    }
    return ExcludeSemantics(
      child: Padding(
        padding: const EdgeInsets.only(top: LabSpace.caption),
        child: LinearProgressIndicator(
          value: value! / maximum,
          minHeight: AppTokens.space8,
          borderRadius: BorderRadius.circular(AppTokens.space8),
          color: color,
          backgroundColor: AppTokens.divider.withValues(alpha: 0.5),
        ),
      ),
    );
  }
}
