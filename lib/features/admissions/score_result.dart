part of 'admissions.dart';

// Old responses may have no unit. An unlabelled number is safer than a guessed score.
String _partValue(Json part) {
  final value = part['value'];
  if (value == null) return '';
  final unit = part['unit'] as String? ?? '';
  final shown = unit == '등급' && value is num && value == value.truncate()
      ? value.toStringAsFixed(1)
      : '$value';
  return '$shown$unit';
}

bool _gradePart(Json part) =>
    part['unit'] == '등급' && part['direction'] == 'lower';
const _lowerGrade = '등급은 숫자가 작을수록 좋아요.';

bool _withinMaximum(Object? score, Object? maximum) =>
    score is num && maximum is num && maximum > 0 && score >= 0;

bool _showBar(Json row) => _withinMaximum(row['score'], row['maximum']);

bool _benchmarkBar(Json row) =>
    row['lower'] != true &&
    row['unit'] != '등급' &&
    _withinMaximum(row['mine'], row['maximum']) &&
    _withinMaximum(row['value'], row['maximum']) &&
    (row['mine'] as num) <= (row['maximum'] as num) &&
    (row['value'] as num) <= (row['maximum'] as num);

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
        if (rule['minimum_source']?['url'] != null &&
            rule['minimum_source']['url'] != source['url'])
          link(rule['minimum_source']['url'], '수능 최저 공식 자료'),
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
            if (maximum != null && maximum > 0) '$maximum점 기준',
            if (delta != null) '현재 대비 ${_delta(delta)}',
          ]),
          style: AppTokens.sectionTitle.copyWith(color: color),
        ),
        if (_withinMaximum(value, maximum))
          AdmissionImprovementBar(
            value: value.clamp(0, maximum!).toDouble(),
            maximum: maximum.toDouble(),
            color: color,
          ),
        if (maximum != null && maximum > 0 && value > maximum)
          Text('기준점을 넘는 가산점은 숫자에만 반영했어요.', style: AppTokens.caption),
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
          if (!const {
            'minimum',
            'x28minimum',
            'indicator',
            'information',
          }.contains(result['rule']['mode']))
            state,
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
          if (parts.any(_gradePart))
            Text(_lowerGrade, style: AppTokens.secondary),
          for (final p in parts)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Text(
                join([p['label'], if (p['value'] != null) _partValue(p)]),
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
      if (result['rule']['mode'] != 'indicator' &&
          eligibility['status'] != null &&
          eligibility['status'] != 'none')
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
    final refs = rows(result['benchmarks']);
    final effects = rows(result['effects']);
    return stack([
      if (result['rule']['mode'] != 'indicator')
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
          if (!const {
            'minimum',
            'x28minimum',
            'indicator',
            'information',
          }.contains(result['rule']['mode']))
            Text(
              result['actual']['score'] == null
                  ? '표시한 항목만 계산했어요. 전형 총점은 제공되지 않아요.'
                  : _showBar(result['actual'] as Json)
                  ? '막대는 공식 기준점 대비 반영점수예요. 표시한 항목만 계산하며 합격을 예측하지 않아요.'
                  : '표시된 정량 항목의 점수예요. 반영 범위는 공식 반영 방식에서 확인하세요.',
              style: AppTokens.caption,
            ),
        ]),
      card([
        if (refs.isNotEmpty) ...[
          const Text('공식 입결과 내 성적', style: AppTokens.cardTitle),
          const Text('공식 입결 비교 가능'),
          Text(refs.first['basis'] as String),
          for (final r in refs) ...[
            const Divider(),
            Text(r['label'] as String, style: AppTokens.cardTitle),
            for (final k in ['mine', 'value']) ...[
              Text('${k == "mine" ? "내 성적" : "공식 입결"} ${r[k]}${r["unit"]}'),
              if (_benchmarkBar(r))
                LinearProgressIndicator(
                  value: (r[k] as num) / (r['maximum'] as num),
                  color: k == 'mine'
                      ? AppTokens.analysisActual
                      : AppTokens.analysisOfficial,
                ),
            ],
            Text(
              '차이 ${_signed(r["delta"] as num)}${r["unit"]}${r["lower"] == true ? " · 등급은 숫자가 작을수록 좋아요" : ""}',
            ),
          ],
          link(
            refs.first['source'],
            refs.first['page'] == null
                ? '공식 통계 확인'
                : '공식 통계 ${refs.first["page"]}쪽',
          ),
        ] else if (result['rule']['mode'] == 'indicator')
          Text(
            result['rule']['basis_kind'] != null
                ? '성적이나 기준 확인이 더 필요해요. 과거 모집단위와 공식 산출 기준을 확인하세요.'
                : '${result['rule']['year']}학년도 수능 성적표와 같은 모집단위를 선택해 주세요.',
          )
        else if (!const {
          'information',
          'minimum',
          'x28minimum',
        }.contains(result['rule']['mode']))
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
