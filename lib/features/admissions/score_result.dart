part of 'admissions.dart';

Widget _basis(Json rule) {
  final source = rule['source'] as Json? ?? {};
  final pages = source['pages'] as List? ?? [];
  return ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: const Text('공식 반영 방식과 출처'),
    children: [
      stack([
        if (rule['note'] != null) Text(rule['note'] as String),
        Text(
          join([
            source['title'],
            if (rule['revision'] != null) '산출 기준 버전 ${rule['revision']}',
            if (source['published'] != null) '발표일 ${source['published']}',
            if (source['revised'] != null) '수정일 ${source['revised']}',
            source['section'],
            if (pages.isNotEmpty) '${pages.join(', ')}쪽',
          ]),
          style: AppTokens.secondary,
        ),
        if (source['url'] != null) link(source['url'], '공식 자료 열기'),
      ]),
    ],
  );
}

String _delta(num delta) => '${delta > 0 ? '+' : ''}$delta점';

class AdmissionScoreResult extends StatelessWidget {
  const AdmissionScoreResult(this.result, {required this.onView, super.key});
  final Json result;
  final ValueChanged<String> onView;

  Widget _details(String title, List<Widget> children, {String? event}) {
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      title: Text(title, style: AppTokens.cardTitle),
      onExpansionChanged: (opened) {
        if (opened && event != null) onView(event);
      },
      children: [stack(children)],
    );
  }

  Widget _amount(
    String label,
    num value,
    num? maximum,
    Color color, {
    num? delta,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: stack([
        Text(label, style: AppTokens.cardTitle.copyWith(color: color)),
        Text(
          join([
            '$value점',
            if (maximum != null) '$maximum점 만점',
            if (delta != null) '현재 대비 ${_delta(delta)}',
          ]),
          style: AppTokens.sectionTitle.copyWith(color: color),
        ),
        if (maximum != null)
          AdmissionImprovementBar(
            value: value.toDouble(),
            maximum: maximum.toDouble(),
            color: color,
          ),
      ]),
    );
  }

  Widget _series(Json row, String label, Color color) {
    final score = row['score'] as num?;
    final missing = names(row['missing']);
    final parts = rows(row['parts']);
    final minimum = row['minimum'] as Json? ?? {};
    final eligibility = row['eligibility'] as Json? ?? {};
    final combinations = names(minimum['combinations']);
    final state = switch (row['state']) {
      'full' => '정량 항목 완전 환산',
      'partial' => '부분 환산',
      _ => '성적 입력 부족',
    };
    return stack([
      if (score != null)
        _amount(
          label,
          score,
          row['maximum'] as num?,
          color,
          delta: row['delta'] as num?,
        )
      else
        Text(label, style: AppTokens.cardTitle),
      Text(
        join([
          if (result['rule']['mode'] != 'minimum') state,
          if (score == null &&
              row['state'] == 'partial' &&
              rows(result['rule']['fields'])
                  .any((f) => missing.contains(f['label'])))
            '성적 입력 부족',
          ...missing,
        ]),
        style: AppTokens.secondary,
      ),
      if (parts.isNotEmpty)
        _details('$label · 반영점수', [
          for (final p in parts)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                join([p['label'], if (p['value'] != null) '${p['value']}점']),
              ),
            ),
        ]),
      if (minimum['status'] != null && minimum['status'] != 'none')
        _details(
          '수능 최저 · ${switch (minimum['status']) {
            'met' => '충족',
            'unmet' => '미충족',
            _ => '확인 필요',
          }}',
          [
            Text(minimum['message'] as String? ?? ''),
            for (final c in combinations) Text(c),
          ],
          event: AnalyticsEvents.admissionMinimum,
        ),
      if (eligibility['status'] != null && eligibility['status'] != 'none')
        _details(
          '지원 자격 · ${switch (eligibility['status']) {
            'met' => '충족',
            'unmet' => '미충족',
            'university' => '대학 확인 필요',
            _ => '확인 필요',
          }}',
          [Text(eligibility['message'] as String? ?? '')],
        ),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final comparison = result['comparison'] as Json? ?? {};
    final comparable =
        comparison['available'] == true && comparison['value'] != null;
    final effects = rows(result['effects']);
    return stack([
      card([
        _series(result['actual'] as Json, '현재 성적', AppTokens.analysisActual),
        if (result['scenario'] != null) ...[
          const Divider(),
          _series(
            result['scenario'] as Json,
            '가정 성적',
            AppTokens.analysisForecast,
          ),
        ],
        if (result['target'] != null) ...[
          const Divider(),
          _series(result['target'] as Json, '목표 성적', AppTokens.analysisGoal),
        ],
        const SizedBox(height: 8),
        if (result['rule']['mode'] != 'minimum')
          Text(
            result['actual']['score'] == null
                ? '표시한 항목만 계산했어요. 전형 총점은 제공되지 않아요.'
                : '막대는 만점 대비 반영점수예요. 길수록 점수가 높아요. 표시한 항목만 계산하며 합격을 예측하지 않아요.',
            style: AppTokens.caption,
          ),
      ]),
      card([
        _details('공식 입결 · ${comparable ? '비교 가능' : '비교 불가'}', [
          if (comparable) ...[
            _amount(
              comparison['label'] as String? ?? '공식 입결',
              comparison['value'] as num,
              result['actual']['maximum'] as num?,
              AppTokens.analysisOfficial,
            ),
            if (comparison['delta'] != null)
              Text('현재 성적과 공식 입결의 차이 ${_delta(comparison['delta'] as num)}'),
          ],
          if (comparison['reason'] != null)
            Text(comparison['reason'] as String),
        ], event: AnalyticsEvents.admissionCompare),
        if (effects.isNotEmpty)
          _details('과목별 개선 효과', [
            const Text(
              '한 항목씩 바꾼 경우의 변화예요. 각 효과를 더하거나 약점으로 해석하지 마세요.',
              style: AppTokens.secondary,
            ),
            for (final e in effects)
              if (e['delta'] != null)
                Text(
                  join([e['label'], _delta(e['delta'] as num)]),
                  style: AppTokens.cardTitle,
                ),
          ], event: AnalyticsEvents.admissionEffect),
        _basis(result['rule'] as Json),
      ]),
    ]);
  }
}
