import 'dart:convert';
import 'dart:typed_data';

/// Deterministic one-page, printable PDF fixture. No genuine school exam,
/// student material, remote calls, or AI-generated educational claims.
Uint8List syntheticSchoolExamPdf({required bool answers}) {
  final lines = answers
      ? [
          'SYNTHETIC QA ONLY - NOT A REAL SCHOOL EXAM',
          'ANSWER AND EXPLANATION',
          'Question 1: 5. Add 2 and 3.',
          'Question 2: x = 4. Subtract 2 from both sides.',
          'Review fixture only. No student data.',
        ]
      : [
          'SYNTHETIC QA ONLY - NOT A REAL SCHOOL EXAM',
          'QUESTION PAPER',
          '1. Calculate 2 + 3.',
          '2. Solve x + 2 = 6.',
          'Review fixture only. No student data.',
        ];
  final content =
      'BT /F1 14 Tf 50 780 Td 24 TL ${lines.map((s) => '(${s.replaceAll('(', r'\(').replaceAll(')', r'\)')}) Tj T*').join(' ')} ET';
  final objects = [
    '<< /Type /Catalog /Pages 2 0 R >>',
    '<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
    '<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
    '<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
    '<< /Length ${ascii.encode(content).length} >>\nstream\n$content\nendstream',
  ];
  final out = StringBuffer('%PDF-1.4\n');
  final offsets = <int>[0];
  for (var i = 0; i < objects.length; i++) {
    offsets.add(ascii.encode(out.toString()).length);
    out.write('${i + 1} 0 obj\n${objects[i]}\nendobj\n');
  }
  final xref = ascii.encode(out.toString()).length;
  out.write('xref\n0 ${objects.length + 1}\n0000000000 65535 f \n');
  for (final offset in offsets.skip(1)) {
    out.write('${offset.toString().padLeft(10, '0')} 00000 n \n');
  }
  out.write(
    'trailer\n<< /Size ${objects.length + 1} /Root 1 0 R >>\nstartxref\n$xref\n%%EOF\n',
  );
  return Uint8List.fromList(ascii.encode(out.toString()));
}
