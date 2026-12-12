import 'transcript_draft.dart';

/// OCR coordinates always refer to the upright source page, normalized top-left.
class TranscriptCell {
  const TranscriptCell({
    required this.text,
    required this.region,
    this.confidence,
  });
  final String text;
  final TranscriptRegion region;
  final double? confidence;
  double get centerX => (region.left + region.right) / 2;
  double get centerY => (region.top + region.bottom) / 2;
}

enum TranscriptValueState { value, blank, notTaken, ambiguous }

class TranscriptValue {
  const TranscriptValue(
    this.raw,
    this.value,
    this.state, {
    this.source = const [],
  });
  final List<TranscriptCell> source;
  final String raw;
  final Object? value;
  final TranscriptValueState state;
}

const _numberColumns = {
  'credits',
  'units',
  'raw_score',
  'mean',
  'stddev',
  'enrollment_count',
  'rank_grade',
};
const _integerColumns = {'enrollment_count', 'rank_grade'};
TranscriptValue _value(String key, String raw, String scheme) {
  final t = raw.trim();
  if (t.isEmpty) return TranscriptValue(raw, null, TranscriptValueState.blank);
  if ({'미응시', '미이수', '해당없음', '해당 없음', '미수강'}.contains(t)) {
    return TranscriptValue(raw, null, TranscriptValueState.notTaken);
  }
  if (key == 'achievement_distribution') {
    final compact = t.replaceAll(RegExp(r'\s+|%'), '');
    final matches = RegExp(
      r'([A-E])(?:[:：](\d+(?:\.\d{1,2})?)|\((\d+(?:\.\d{1,2})?)\))',
      caseSensitive: false,
    ).allMatches(compact).toList();
    final distribution = <String, num>{};
    var consumed = 0;
    for (final match in matches) {
      if (match.start != consumed) {
        return TranscriptValue(raw, null, TranscriptValueState.ambiguous);
      }
      consumed = match.end;
      final label = match.group(1)!.toUpperCase();
      final number = num.parse(match.group(2) ?? match.group(3)!);
      if (distribution.containsKey(label) ||
          number > 100 ||
          (scheme == 'rank5' &&
              (number * 10 - (number * 10).round()).abs() > .0000001)) {
        return TranscriptValue(raw, null, TranscriptValueState.ambiguous);
      }
      distribution[label] = number;
    }
    if (distribution.isEmpty || consumed != compact.length) {
      return TranscriptValue(raw, null, TranscriptValueState.ambiguous);
    }
    final total = distribution.values.fold<num>(0, (sum, n) => sum + n);
    if ((scheme == 'rank9' && (total - 100).abs() > .0000001) ||
        total > 100.2500001 ||
        (distribution.length == 5 && (total - 100).abs() > .2500001)) {
      return TranscriptValue(raw, null, TranscriptValueState.ambiguous);
    }
    return TranscriptValue(
      raw,
      Map<String, num>.unmodifiable(distribution),
      TranscriptValueState.value,
    );
  }
  if (_numberColumns.contains(key)) {
    // A dash, OCR letter O, comma or compound score is not guessed as a number.
    if (!RegExp(r'^\d+(?:\.\d{1,2})?$').hasMatch(t)) {
      return TranscriptValue(raw, null, TranscriptValueState.ambiguous);
    }
    final n = num.parse(t);
    if (!n.isFinite ||
        n > 100000 ||
        (_integerColumns.contains(key) && n != n.truncate()) ||
        ({'credits', 'units', 'enrollment_count'}.contains(key) && n <= 0) ||
        (key == 'rank_grade' &&
            (scheme == 'achievement' ||
                n < 1 ||
                n > (scheme == 'rank5' ? 5 : 9)))) {
      return TranscriptValue(raw, null, TranscriptValueState.ambiguous);
    }
    return TranscriptValue(raw, n, TranscriptValueState.value);
  }
  if (key == 'achievement' &&
      !{'A', 'B', 'C', 'D', 'E', 'P'}.contains(t.toUpperCase())) {
    return TranscriptValue(raw, null, TranscriptValueState.ambiguous);
  }
  return TranscriptValue(
    raw,
    key == 'achievement' ? t.toUpperCase() : t,
    TranscriptValueState.value,
  );
}

TranscriptValue _bind(TranscriptValue value, List<TranscriptCell> source) =>
    TranscriptValue(
      value.raw,
      value.value,
      value.state,
      source: List.unmodifiable(source),
    );
const _compositeFields = {
  'score_mean': ['raw_score', 'mean'],
  'score_mean_stddev': ['raw_score', 'mean', 'stddev'],
  'achievement_count': ['achievement', 'enrollment_count'],
};
Map<String, TranscriptValue> _decode(
  String key,
  String raw,
  String scheme,
  List<TranscriptCell> source,
) {
  final keys = _compositeFields[key];
  if (keys == null) return {key: _bind(_value(key, raw, scheme), source)};
  if (raw.trim().isEmpty) {
    return {for (final k in keys) k: _value(k, '', scheme)};
  }
  final compact = _compact(raw);
  final pattern = key == 'score_mean_stddev'
      ? RegExp(
          r'^(\d+(?:\.\d{1,2})?)/(\d+(?:\.\d{1,2})?)\((\d+(?:\.\d{1,2})?)\)$',
        )
      : key == 'score_mean'
      ? RegExp(r'^(\d+(?:\.\d{1,2})?)/(\d+(?:\.\d{1,2})?)$')
      : RegExp(r'^([A-Ea-ePp])\((\d+)\)$');
  final match = pattern.firstMatch(compact);
  if (match == null) {
    return {
      for (final k in keys)
        k: TranscriptValue(
          raw,
          null,
          TranscriptValueState.ambiguous,
          source: List.unmodifiable(source),
        ),
    };
  }
  return {
    for (var i = 0; i < keys.length; i++)
      keys[i]: _bind(_value(keys[i], match.group(i + 1)!, scheme), source),
  };
}

class TranscriptTableRow {
  TranscriptTableRow({
    required this.scheme,
    required Map<String, TranscriptValue> fields,
    required List<TranscriptCell> source,
    List<String> issues = const [],
    this.notTaken = false,
  }) : fields = Map.unmodifiable(fields),
       source = List.unmodifiable(source),
       issues = List.unmodifiable(issues);
  final String scheme;
  final Map<String, TranscriptValue> fields;
  final List<TranscriptCell> source;
  final List<String> issues;
  final bool notTaken;
  List<String> get unresolved => [
    ...issues,
    if (!notTaken &&
        (fields['subject_name']?.value?.toString().trim().isEmpty ?? true))
      'SUBJECT_REQUIRED',
    for (final e in fields.entries)
      if (e.key.startsWith('unmapped:')) 'UNMAPPED_COLUMN:${e.key}',
    for (final e in fields.entries)
      if (e.value.state == TranscriptValueState.ambiguous) 'AMBIGUOUS:${e.key}',
    if (fields['credits']?.value != null && fields['units']?.value != null)
      'WEIGHT_AMBIGUOUS',
    if (!{'rank5', 'rank9', 'achievement'}.contains(scheme)) 'SCHEME_REQUIRED',
  ];

  /// Explicit review of the original can acknowledge layout/low-confidence
  /// warnings. Invalid cell text still requires an actual corrected value.
  TranscriptTableRow withEdits(
    Map<String, String> edits, {
    bool? notTaken,
    bool sourceConfirmed = false,
    Set<String> excludedColumns = const {},
    Map<String, String> columnMappings = const {},
  }) {
    final next = Map<String, TranscriptValue>.from(fields);
    for (final key in excludedColumns) {
      if (!key.startsWith('unmapped:')) {
        throw const FormatException('EXCLUDE_UNMAPPED_ONLY');
      }
      next.remove(key);
    }
    for (final mapping in columnMappings.entries) {
      if (!mapping.key.startsWith('unmapped:') ||
          !_knownColumns.contains(mapping.value) ||
          next[mapping.key] == null) {
        throw const FormatException('INVALID_MAPPING');
      }
      if (next[mapping.value]?.value != null &&
          !edits.containsKey(mapping.value)) {
        throw const FormatException('MAPPING_CONFLICT');
      }
      final original = next.remove(mapping.key)!;
      next[mapping.value] = _bind(
        _value(mapping.value, original.raw, scheme),
        original.source,
      );
    }
    for (final e in edits.entries) {
      if (!_knownColumns.contains(e.key)) {
        throw const FormatException('UNKNOWN_COLUMN');
      }
      next[e.key] = _bind(
        _value(e.key, e.value, scheme),
        fields[e.key]?.source ?? const [],
      );
    }
    return TranscriptTableRow(
      scheme: scheme,
      fields: next,
      source: source,
      notTaken: notTaken ?? this.notTaken,
      issues: sourceConfirmed
          ? issues.where((e) => !e.startsWith('REVIEW:')).toList()
          : issues,
    );
  }

  TranscriptTableRow withScheme(String nextScheme) {
    if (!{'rank5', 'rank9', 'achievement'}.contains(nextScheme)) {
      throw const FormatException('SCHEME_REQUIRED');
    }
    return TranscriptTableRow(
      scheme: nextScheme,
      fields: {
        for (final e in fields.entries)
          e.key: _bind(_value(e.key, e.value.raw, nextScheme), e.value.source),
      },
      source: source,
      issues: issues,
      notTaken: notTaken,
    );
  }

  Map<String, dynamic> toGradeValues({required bool confirmed}) {
    if (!confirmed || unresolved.isNotEmpty || notTaken) {
      throw StateError('TRANSCRIPT_CONFIRMATION_REQUIRED');
    }
    return {
      'scheme': scheme,
      for (final key in _knownColumns) key: fields[key]?.value,
    };
  }
}

const _knownColumns = {
  'subject_name',
  'subject_group',
  'credits',
  'units',
  'raw_score',
  'mean',
  'stddev',
  'enrollment_count',
  'rank_grade',
  'achievement',
  'achievement_distribution',
};
const _aliases = <String, String>{
  '과목': 'subject_name',
  '과목명': 'subject_name',
  '교과': 'subject_group',
  '교과군': 'subject_group',
  '학점': 'credits',
  '이수학점': 'credits',
  '단위수': 'units',
  '이수단위': 'units',
  '단위': 'units',
  '원점수': 'raw_score',
  '과목평균': 'mean',
  '평균점수': 'mean',
  '평균': 'mean',
  '표준편차': 'stddev',
  '수강자수': 'enrollment_count',
  '수강인원': 'enrollment_count',
  '석차등급': 'rank_grade',
  '등급': 'rank_grade',
  '성취도': 'achievement',
  '원점수/과목평균': 'score_mean',
  '원점수/과목평균(표준편차)': 'score_mean_stddev',
  '성취도(수강자수)': 'achievement_count',
  '성취도별분포': 'achievement_distribution',
  '성취도별분포비율': 'achievement_distribution',
};
String _compact(String s) => s.replaceAll(RegExp(r'\s+'), '');

class ReportedTranscriptMean {
  ReportedTranscriptMean({
    required this.label,
    required this.scheme,
    required Set<String> subjectGroups,
    required this.average,
    required this.source,
    this.method = 'unknown',
    this.scope = 'unresolved',
  }) : subjectGroups = Set.unmodifiable(subjectGroups);
  final String label, scheme, method, scope;
  final Set<String> subjectGroups;
  final num average;
  final List<TranscriptCell> source;
}

class ParsedTranscriptTable {
  ParsedTranscriptTable({
    required List<TranscriptTableRow> rows,
    required List<String> issues,
    required List<ReportedTranscriptMean> reportedMeans,
  }) : rows = List.unmodifiable(rows),
       issues = List.unmodifiable(issues),
       reportedMeans = List.unmodifiable(reportedMeans);
  final List<TranscriptTableRow> rows;
  final List<String> issues;
  final List<ReportedTranscriptMean> reportedMeans;
  bool get canConfirm =>
      issues.isEmpty &&
      rows.isNotEmpty &&
      rows.every((r) => r.unresolved.isEmpty);
}

class _Header {
  _Header(this.columns);
  final List<(String, TranscriptCell)> columns;
}

TranscriptCell _joinCells(List<TranscriptCell> cells) {
  double minimum(Iterable<double> xs) => xs.reduce((a, b) => a < b ? a : b);
  double maximum(Iterable<double> xs) => xs.reduce((a, b) => a > b ? a : b);
  final confidence = cells
      .map((c) => c.confidence)
      .whereType<double>()
      .toList();
  return TranscriptCell(
    text: cells.map((c) => c.text).join(''),
    confidence: confidence.isEmpty ? null : minimum(confidence),
    region: TranscriptRegion(
      page: cells.first.region.page,
      left: minimum(cells.map((c) => c.region.left)),
      top: minimum(cells.map((c) => c.region.top)),
      right: maximum(cells.map((c) => c.region.right)),
      bottom: maximum(cells.map((c) => c.region.bottom)),
    ),
  );
}

List<TranscriptCell> _joinHeaderTokens(List<TranscriptCell> band) {
  final sorted = [...band]..sort((a, b) => a.centerX.compareTo(b.centerX));
  final result = <TranscriptCell>[];
  for (var i = 0; i < sorted.length;) {
    var end = i + 1;
    for (var j = i + 2; j <= sorted.length && j <= i + 5; j++) {
      final text = _compact(sorted.sublist(i, j).map((c) => c.text).join());
      if (_compositeFields.containsKey(_aliases[text])) end = j;
    }
    result.add(end > i + 1 ? _joinCells(sorted.sublist(i, end)) : sorted[i]);
    i = end;
  }
  return result;
}

List<List<TranscriptCell>> _joinHeaderLines(List<List<TranscriptCell>> bands) {
  final result = <List<TranscriptCell>>[];
  for (var i = 0; i < bands.length; i++) {
    var band = _joinHeaderTokens(bands[i]);
    if (band.any((c) => _aliases[_compact(c.text)] == 'subject_name') &&
        i + 1 < bands.length) {
      final next = _joinHeaderTokens(bands[i + 1]);
      final height = band
          .map((c) => c.region.bottom - c.region.top)
          .reduce((a, b) => a > b ? a : b);
      final gap = next.first.region.top - band.first.region.bottom;
      final extensions = <int, TranscriptCell>{};
      if (gap >= -.001 && gap <= height * 1.5) {
        for (final c in next) {
          final candidates = <int>[];
          for (var j = 0; j < band.length; j++) {
            if ((c.centerX - band[j].centerX).abs() <= .06 &&
                _compositeFields.containsKey(
                  _aliases[_compact(band[j].text + c.text)],
                )) {
              candidates.add(j);
            }
          }
          if (candidates.length != 1 ||
              extensions.containsKey(candidates.single)) {
            extensions.clear();
            break;
          }
          extensions[candidates.single] = c;
        }
        if (extensions.length == next.length && extensions.isNotEmpty) {
          band = [
            for (var j = 0; j < band.length; j++)
              if (extensions[j] != null)
                _joinCells([band[j], extensions[j]!])
              else
                band[j],
          ];
          i++;
        }
      }
    }
    result.add(band);
  }
  return result;
}

class TranscriptTableParser {
  const TranscriptTableParser();
  ParsedTranscriptTable parse(
    List<TranscriptCell> cells, {
    required String scheme,
  }) {
    final rows = <TranscriptTableRow>[],
        reported = <ReportedTranscriptMean>[],
        issues = <String>[];
    final valid = cells.where((c) => c.region.valid).toList();
    if (valid.length != cells.length) issues.add('INVALID_GEOMETRY');
    final pages = valid.map((c) => c.region.page).toSet().toList()..sort();
    _Header? previous;
    for (final page in pages) {
      final pageCells = valid.where((c) => c.region.page == page).toList()
        ..sort((a, b) => a.centerY.compareTo(b.centerY));
      final bands = <List<TranscriptCell>>[];
      for (final c in pageCells) {
        if (bands.isEmpty) {
          bands.add([c]);
          continue;
        }
        final last = bands.last;
        final y =
            last.map((e) => e.centerY).reduce((a, b) => a + b) / last.length;
        final minH = last
            .map((e) => e.region.bottom - e.region.top)
            .reduce((a, b) => a < b ? a : b);
        if ((c.centerY - y).abs() <= minH * .55) {
          last.add(c);
        } else {
          bands.add([c]);
        }
      }
      _Header? active;
      bool inherited = false;
      for (final band in _joinHeaderLines(bands)) {
        band.sort((a, b) => a.centerX.compareTo(b.centerX));
        final headers = <(String, TranscriptCell)>[];
        for (final c in band) {
          final k = _aliases[_compact(c.text)];
          headers.add((k ?? 'unmapped:${headers.length}', c));
        }
        if (headers.any((e) => e.$1 == 'subject_name') && headers.length >= 2) {
          if (headers
                  .expand((e) => _compositeFields[e.$1] ?? [e.$1])
                  .toSet()
                  .length !=
              headers.expand((e) => _compositeFields[e.$1] ?? [e.$1]).length) {
            issues.add('DUPLICATE_HEADER:$page');
            active = null;
            continue;
          }
          active = _Header(headers);
          previous = active;
          inherited = false;
          continue;
        }
        if (active == null) {
          if (previous == null) {
            if (band.any((e) => RegExp(r'\d').hasMatch(e.text))) {
              issues.add('UNMAPPED_ROW:$page');
            }
            continue;
          }
          active = previous;
          inherited = true;
        }
        final fields = <String, TranscriptValue>{
          for (final h in active.columns) ..._decode(h.$1, '', scheme, []),
        };
        final rowIssues = <String>[
          if (inherited) 'REVIEW:CONTINUATION_HEADER',
          if (active.columns.any(
            (h) =>
                h.$2.confidence != null &&
                (!h.$2.confidence!.isFinite || h.$2.confidence! < .5),
          ))
            'REVIEW:HEADER_CONFIDENCE',
          if (band.any(
            (e) =>
                e.confidence != null &&
                (!e.confidence!.isFinite || e.confidence! < .5),
          ))
            'REVIEW:LOW_CONFIDENCE',
        ];
        final mapped = <String, List<TranscriptCell>>{};
        for (final c in band) {
          var nearest = 0;
          var distance = double.infinity;
          for (var i = 0; i < active.columns.length; i++) {
            final d = (c.centerX - active.columns[i].$2.centerX).abs();
            if (d < distance) {
              distance = d;
              nearest = i;
            }
          }
          final h = active.columns[nearest];
          // A bounding box crossing two header centers is a merged/uncertain cell.
          final crossed = active.columns
              .where(
                (e) =>
                    e.$2.centerX > c.region.left &&
                    e.$2.centerX < c.region.right,
              )
              .length;
          if (crossed > 1) rowIssues.add('REVIEW:MERGED_CELL');
          mapped.putIfAbsent(h.$1, () => []).add(c);
        }
        for (final e in mapped.entries) {
          final raw = e.value.map((c) => c.text).join(' ');
          fields.addAll(_decode(e.key, raw, scheme, e.value));
          if (e.value.length > 1) {
            rowIssues.add('REVIEW:MULTIPLE_CELLS:${e.key}');
          }
        }
        if (!fields.entries.any(
          (e) =>
              e.key != 'subject_name' &&
              e.key != 'subject_group' &&
              e.value.state != TranscriptValueState.blank,
        )) {
          rowIssues.add('REVIEW:EMPTY_RESULT_OR_WRAPPED_SUBJECT');
        }
        // An absent recognized-column cell may be genuinely blank or an OCR
        // omission. Never infer zero/completion; require source review once.
        for (final field in fields.entries) {
          if (field.value.state == TranscriptValueState.blank &&
              field.key != 'subject_group' &&
              !(field.key == 'rank_grade' && scheme == 'achievement') &&
              !(field.key == 'stddev' && scheme != 'rank9')) {
            rowIssues.add('REVIEW:BLANK_CELL:${field.key}');
          }
        }
        final name = fields['subject_name']?.raw ?? '';
        if (name.contains('평균')) {
          final rank = fields['rank_grade']?.raw ?? '';
          final n = num.tryParse(rank);
          if (n != null &&
              n.isFinite &&
              n >= 1 &&
              n <= (scheme == 'rank5' ? 5 : 9)) {
            reported.add(
              ReportedTranscriptMean(
                label: name,
                scheme: scheme,
                subjectGroups: _groups(name),
                average: n,
                source: List.unmodifiable(band),
              ),
            );
          } else {
            issues.add('UNRESOLVED_REPORTED_MEAN:$page');
          }
          continue;
        }
        // Unmapped page titles/footnotes are visible review rows, never silently
        // interpreted as a confirmed course.
        if (fields['subject_name']?.state == TranscriptValueState.blank) {
          rowIssues.add('REVIEW:SUBJECT_OR_CONTINUATION');
        }
        final notTaken =
            fields['subject_name']?.state == TranscriptValueState.notTaken ||
            {'미이수', '미수강'}.contains(fields['achievement']?.raw.trim());
        rows.add(
          TranscriptTableRow(
            scheme: scheme,
            fields: fields,
            source: band,
            issues: rowIssues.toSet().toList(),
            notTaken: notTaken,
          ),
        );
      }
    }
    final seen = <String>{};
    for (var i = 0; i < rows.length; i++) {
      final r = rows[i];
      final fingerprint = r.fields.entries
          .map((e) => '${e.key}=${e.value.raw}')
          .join('|');
      final extra = <String>[];
      if (!seen.add(fingerprint)) extra.add('REVIEW:DUPLICATE_ROW');
      if (i + 1 < rows.length &&
          rows[i + 1].issues.contains(
            'REVIEW:EMPTY_RESULT_OR_WRAPPED_SUBJECT',
          ) &&
          r.source.first.region.page == rows[i + 1].source.first.region.page) {
        extra.add('REVIEW:POSSIBLE_WRAPPED_SUBJECT');
      }
      if (extra.isNotEmpty) {
        rows[i] = TranscriptTableRow(
          scheme: r.scheme,
          fields: r.fields,
          source: r.source,
          issues: [...r.issues, ...extra],
          notTaken: r.notTaken,
        );
      }
    }
    if (rows.isEmpty) issues.add('NO_COURSE_ROWS');
    return ParsedTranscriptTable(
      rows: rows,
      issues: issues.toSet().toList(),
      reportedMeans: reported,
    );
  }
}

Set<String> _groups(String label) {
  final t = _compact(label);
  final groups = <String>{};
  for (final pair in [
    ('국어', '국'),
    ('영어', '영'),
    ('수학', '수'),
    ('사회', '사'),
    ('과학', '과'),
  ]) {
    if (t.contains(pair.$1)) groups.add(pair.$1);
  }
  if (groups.isEmpty && RegExp(r'^[국영수사과]+평균$').hasMatch(t)) {
    for (final pair in [
      ('국어', '국'),
      ('영어', '영'),
      ('수학', '수'),
      ('사회', '사'),
      ('과학', '과'),
    ]) {
      if (t.contains(pair.$2)) groups.add(pair.$1);
    }
  }
  return groups;
}

class TranscriptMeanComparison {
  const TranscriptMeanComparison({
    required this.reported,
    required this.recalculated,
    required this.eligibleCount,
    required this.missingCount,
    required this.status,
  });
  final ReportedTranscriptMean reported;
  final num? recalculated;
  final int eligibleCount, missingCount;

  /// match/different are possible only when the reported method and scope were
  /// explicitly confirmed. A numerical coincidence is not a verified match.
  final String status;
}

class TranscriptCalculatedMean {
  const TranscriptCalculatedMean({
    required this.average,
    required this.eligibleCount,
    required this.missingCount,
  });
  final num? average;
  final int eligibleCount, missingCount;
}

TranscriptCalculatedMean calculateTranscriptMean(
  List<TranscriptTableRow> rows, {
  required String scheme,
  Set<String>? subjectGroups,
}) {
  var numerator = 0, denominator = 0, eligible = 0, missing = 0;
  for (final r in rows.where((r) => r.scheme == scheme && !r.notTaken)) {
    final group = r.fields['subject_group']?.value;
    if (subjectGroups != null && subjectGroups.isNotEmpty) {
      if (group == null) {
        missing++;
        continue;
      }
      if (!subjectGroups.contains(group)) continue;
    }
    if (r.unresolved.isNotEmpty || scheme == 'achievement') {
      missing++;
      continue;
    }
    final rank = r.fields['rank_grade']?.value;
    final weight = r.fields['credits']?.value ?? r.fields['units']?.value;
    if (rank is! num || weight is! num) {
      missing++;
      continue;
    }
    final w = (weight * 100).round();
    numerator += rank.toInt() * w;
    denominator += w;
    eligible++;
  }
  final num? avg = denominator == 0
      ? null
      : ((numerator * 100 * 2 + denominator) ~/ (denominator * 2)) / 100;
  return TranscriptCalculatedMean(
    average: avg,
    eligibleCount: eligible,
    missingCount: missing,
  );
}

List<TranscriptMeanComparison> compareTranscriptMeans(
  List<TranscriptTableRow> rows,
  List<ReportedTranscriptMean> means, {
  required String scheme,
  Set<String>? subjectGroups,
}) {
  return means.where((m) => m.scheme == scheme).map((m) {
    final selected = subjectGroups ?? m.subjectGroups;
    final calculated = calculateTranscriptMean(
      rows,
      scheme: scheme,
      subjectGroups: selected,
    );
    final avg = calculated.average;
    final ready =
        m.method == 'weighted_rank_v1' &&
        ((m.scope == 'selected_rows' && selected.isNotEmpty) ||
            (m.scope == 'all_selected_rows' && selected.isEmpty)) &&
        calculated.missingCount == 0 &&
        scheme != 'achievement' &&
        avg != null;
    return TranscriptMeanComparison(
      reported: m,
      recalculated: avg,
      eligibleCount: calculated.eligibleCount,
      missingCount: calculated.missingCount,
      status: ready
          ? ((avg - m.average).abs() < .000001 ? 'match' : 'different')
          : 'unresolved_basis',
    );
  }).toList();
}
