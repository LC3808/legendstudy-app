import 'dart:typed_data';

import 'package:pdfrx/pdfrx.dart';

import '../internal_grades/device_transcript_ocr.dart';
import '../internal_grades/transcript_table.dart';
import 'school_exams.dart';

typedef ExamCatalog = List<Map<String, dynamic>>;

const _commonSubjects = [
  '국어',
  '영어',
  '수학',
  '공통국어1',
  '공통국어2',
  '공통영어1',
  '공통영어2',
  '공통수학1',
  '공통수학2',
  '한국사',
  '통합과학',
  '통합사회',
  '미적분',
  '미적분Ⅰ',
  '미적분Ⅱ',
  '기하',
  '확률과 통계',
  '문학',
  '독서',
  '언어와 매체',
  '일본어',
  '일본어Ⅰ',
  '일본어Ⅱ',
  '중국어',
  '한문',
  '정보',
  '기술·가정',
  '음악',
  '미술',
  '체육',
];

/// Match only a unique curriculum-compatible entry. A prefix is a suggestion.
ExamCatalog subjectMatches(
  String name,
  String curriculum,
  ExamCatalog catalog, {
  bool suggest = false,
}) {
  final key = examSubjectKey(name);
  if (key.isEmpty) return [];
  final possible = catalog.where((r) {
    final label = examSubjectKey(r['name'] as String);
    return (suggest ? label.contains(key) : label == key) &&
        (curriculum.isEmpty ||
            r['curriculum_version'] == null ||
            r['curriculum_version'].toString() == curriculum);
  }).toList();
  if (suggest) return possible;
  final specific = possible
      .where((r) => r['curriculum_version']?.toString() == curriculum)
      .toList();
  final scoped = specific.isEmpty ? possible : specific;
  final exact = scoped.where((r) => r['name'] == name.trim()).toList();
  return exact.isEmpty ? scoped : exact;
}

String? examGroup(String name, Map<String, dynamic>? entry) {
  final k = examSubjectKey(name);
  if (entry?['category'] == '사회탐구' || k == '통합사회') return '사회';
  if (entry?['category'] == '과학탐구' || k == '통합과학') return '과학';
  for (final label in ['국어', '영어', '수학']) {
    if (supportsExamGeneration(name) && k.contains(label)) return label;
  }
  if (RegExp(r'^(일본어|중국어)[12]?$').hasMatch(k)) return '제2외국어';
  return null;
}

String? _unique(String text, String pattern) {
  final matches = RegExp(
    pattern,
    multiLine: true,
  ).allMatches(text).map((m) => m[1]!.trim()).toSet();
  return matches.length == 1 ? matches.single : null;
}

const examTypeNames = {
  'midterm': '중간고사',
  'final': '기말고사',
  'performance': '수행평가',
  'other': '기타',
};

/// Only retain identified fields. Never keep full OCR lines, names or answers.
Map<String, String> parseExamHeader(
  String text, {
  Iterable<String> subjects = const [],
}) {
  final out = <String, String>{};
  final lines = text
      .split('\n')
      .map((v) => v.trim().replaceAll(RegExp(r'\s+'), ' '))
      .where((l) => l.isNotEmpty)
      .take(15)
      .toList();
  final header = lines.join('\n');
  void read(String key, String pattern) {
    final value = _unique(header, pattern);
    if (value != null && value.isNotEmpty) out[key] = value;
  }

  read('school_name', r'(?:^|\s|[:：])([가-힣]{1,18}(?:고등학교|중학교))(?=\s|$|[()])');
  read('academic_year', r'\b(20\d{2})\s*학\s*년\s*도');
  read('execution_year', r'\b(20\d{2})\s*(?:년(?!도)|[./-]\s*\d{1,2}[./-])');
  read('grade', r'(?:^|[^0-9])([1-3])\s*학\s*년(?!\s*도)');
  read('semester', r'(?:^|[^0-9])([12])\s*학\s*기');
  read('curriculum', r'(2015|2022)\s*(?:개정\s*)?교육과정');
  read('subject_group', r'교과군\s*[:：]?\s*([가-힣·]{1,14})(?=\s|$)');
  read(
    'exam_name',
    r'((?:제?\s*[12]\s*차\s*)?(?:중간|기말|수행|정기|지필)\s*(?:고사|평가|시험)|제?\s*[12]\s*차\s*지필(?:평가|고사))',
  );
  final printedTitle = _unique(
    header,
    r'(?:^|\s)시험명\s*[:：]\s*([가-힣0-9 ·]{2,35})$',
  );
  if (printedTitle != null &&
      !RegExp(r'학교|성명|이름|학번|과목|감독|교사|서명').hasMatch(printedTitle)) {
    out['exam_name'] = printedTitle;
  }
  final title = out['exam_name'];
  if (title != null && !(title.contains('중간') && title.contains('기말'))) {
    if (title.contains('중간')) out['exam_type'] = 'midterm';
    if (title.contains('기말')) out['exam_type'] = 'final';
    if (title.contains('수행')) out['exam_type'] = 'performance';
  }
  final known = {
    for (final n in [..._commonSubjects, ...subjects]) examSubjectKey(n),
  };
  final explicit = <String>{}, standalone = <String>{};
  for (final line in lines) {
    final clean = line
        .split(
          RegExp(
            r'성\s*명|이름|학번|수험번호|반\s*번호|과목\s*코드|문항\s*수|시험시간|출제자|담당교사|감독|학급|배점|서명',
          ),
        )
        .first;
    final m = RegExp(r'(?:^|[\s|])(?:과\s*목(?:\s*명)?|교과명)\s*[:：]?\s*(.+)$')
        .firstMatch(clean);
    if (m != null) {
      final name = m[1]!
          .split(
            RegExp(
              r'교과군|시험명|[|,/]|(?:\d+\s*(?:학년|학기|교시|반|번|분|점|쪽))|(?:중간|기말)고사',
            ),
          )
          .first
          .replaceAll(RegExp(r'^[\s(【\[]+|[\s)】\]]+$'), '')
          .trim();
      if (RegExp(r'^[가-힣A-Za-z][가-힣A-Za-z0-9ⅠⅡⅢ·ㆍ・ +()&-]{0,49}$')
              .hasMatch(name) &&
          !RegExp(r'^(?:명|코드|번호|선택|시험지)$').hasMatch(name)) {
        explicit.add(name);
      }
    }
    final candidate = clean
        .replaceAll(
          RegExp(
            r'20\d\d\s*학년도|[123]\s*(?:학년|학기|교시)|[가-힣]+고등학교|(?:중간|기말|지필|수행)(?:고사|평가)|문제지|시험지|[()\[\]【】]',
          ),
          ' ',
        )
        .trim();
    if (known.contains(examSubjectKey(candidate))) standalone.add(candidate);
  }
  final names = explicit.isEmpty ? standalone : explicit;
  if (names.length == 1) out['subject'] = names.single;
  return out;
}

Map<String, String> headerFromCells(
  List<TranscriptCell> cells, {
  Iterable<String> subjects = const [],
}) {
  final upper =
      cells
          .where(
            (c) =>
                c.centerY <= .32 &&
                (c.confidence == null || c.confidence! >= .55),
          )
          .toList()
        ..sort((a, b) => a.centerY.compareTo(b.centerY));
  final rows = <List<TranscriptCell>>[];
  for (final cell in upper) {
    if (rows.isEmpty || (cell.centerY - rows.last.first.centerY).abs() > .009) {
      rows.add([]);
    }
    rows.last.add(cell);
  }
  final parsed = parseExamHeader(
    rows
        .map((r) {
          r.sort((a, b) => a.centerX.compareTo(b.centerX));
          return r.map((c) => c.text).join(' ');
        })
        .join('\n'),
    subjects: subjects,
  );
  final lower =
      cells.where((c) => c.centerY > .74 && (c.confidence ?? 1) >= .55).toList()
        ..sort((a, b) => a.centerY.compareTo(b.centerY));
  final bottom = lower.map((c) => c.text).join(' ');
  final rights = RegExp(r'저작권은\s*([가-힣]{1,18}(?:중학교|고등학교))에')
      .firstMatch(bottom);
  if (rights != null) parsed.putIfAbsent('school_name', () => rights[1]!);
  final footer = lower.where((c) => c.centerY > .9).toList()
    ..sort((a, b) => a.centerX.compareTo(b.centerX));
  return withPrintedFooter(parsed, footer.map((c) => c.text).join(' '));
}

Map<String, String> withPrintedFooter(
  Map<String, String> header,
  String footer,
) {
  final m = RegExp(
    r'(20\d\d학년도)\s*([1-3]학년)\s*([12]학기)\s*((?:제?\d+차\s*)?(?:정기|지필|중간|기말)(?:시험|평가|고사))\s*([가-힣A-Za-z0-9·ⅠⅡⅢ |]{1,40}?)\s*총\s*(\d{1,2})\s*쪽\s*중\s*(\d{1,2})\s*[면쪽]',
  ).firstMatch(footer);
  if (m == null) return header;
  final name = m[5]!.trim();
  final normalized = name.endsWith('|')
      ? '${name.substring(0, name.length - 1).trim()}Ⅰ'
      : name;
  final out = {
    ...parseExamHeader('${m[1]} ${m[2]} ${m[3]} ${m[4]}'),
    ...header,
  };
  if (!name.endsWith('|') || _commonSubjects.contains(normalized)) {
    out.putIfAbsent('subject', () => normalized);
  }
  return {
    ...out,
    '_total': m[6]!,
    '_page': m[7]!,
    '_series': m[0]!
        .split('총')
        .first
        .replaceAll(RegExp(r'\s+'), '')
        .replaceAll(RegExp('[I|]'), 'Ⅰ'),
  };
}

String? printedPageWarning(List<Map<String, String>> pages) {
  if (pages.isEmpty) return null;
  if (pages.any(
    (p) => p['_page'] == null || p['_total'] == null || p['_series'] == null,
  )) {
    return '쪽 번호를 모두 읽지 못했어요. 사진 순서를 확인해 주세요.';
  }
  if (pages.map((p) => p['_series']).toSet().length != 1) {
    return '시험 정보가 다른 사진이 있어요. 같은 시험지인지 확인해 주세요.';
  }
  final totals = pages.map((p) => int.tryParse(p['_total']!)).toSet();
  final total = totals.first ?? 0;
  if (totals.length != 1 || total < 1 || total > 40) {
    return '전체 쪽수가 일치하지 않아요. 사진을 확인해 주세요.';
  }
  final seen = <int>{};
  final duplicates = <int>{};
  for (final p in pages) {
    final n = int.tryParse(p['_page']!) ?? 0;
    if (n < 1 || n > total) return '쪽 번호가 범위를 벗어났어요. 사진을 확인해 주세요.';
    if (!seen.add(n)) duplicates.add(n);
  }
  final missing = [
    for (var n = 1; n <= total; n++)
      if (!seen.contains(n)) n,
  ];
  final issues = [
    if (duplicates.isNotEmpty) '중복 ${duplicates.join(', ')}쪽',
    if (missing.isNotEmpty) '누락 ${missing.join(', ')}쪽',
  ];
  return issues.isEmpty ? null : '${issues.join(' · ')} — 사진을 확인해 주세요.';
}

List<int>? printedOrder(List<Map<String, String>> pages) {
  if (pages.isEmpty ||
      pages.map((p) => p['_series']).toSet().length != 1 ||
      pages.first['_series'] == null) {
    return null;
  }
  final result = List.filled(pages.length, -1);
  for (final (i, p) in pages.indexed) {
    final n = int.tryParse(p['_page'] ?? '') ?? 0;
    if (p['_total'] != pages.length.toString() ||
        n < 1 ||
        n > pages.length ||
        result[n - 1] != -1) {
      return null;
    }
    result[n - 1] = i;
  }
  return result;
}

Future<Map<String, String>> readExamHeader(
  SchoolExamFile file,
  Iterable<String> subjects,
  Future<Uint8List> Function() render, {
  DeviceTranscriptGeometryReader? reader,
}) async {
  var parsed = <String, String>{};
  if (file.isPdf) {
    final doc = await PdfDocument.openData(file.bytes, sourceName: file.hash);
    try {
      final page = doc.pages.first;
      if (page.rotation.index == 0) {
        final text = await page.loadText();
        if (text != null) {
          parsed = headerFromCells(
            transcriptPdfTextCells(
              text,
              page: 0,
              width: page.width,
              height: page.height,
            ),
            subjects: subjects,
          );
        }
      }
    } catch (_) {
      /* Raster fallback. */
    } finally {
      await doc.dispose();
    }
    if (parsed.containsKey('subject') && parsed.containsKey('exam_name')) {
      return parsed;
    }
  }
  try {
    final image = await render();
    final result = await (reader ?? DeviceTranscriptGeometryReader()).readPage(
      image,
      page: 0,
    );
    return {...headerFromCells(result.cells, subjects: subjects), ...parsed};
  } catch (_) {
    return parsed;
  }
}
