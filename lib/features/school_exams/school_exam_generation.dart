import 'school_exams.dart';

/// Separate school-exam namespace. This is a validated result contract, not an
/// AI invocation or a claim that an unreviewed result is publishable.
enum SchoolExamPdfRole { question, answerExplanation }

class SchoolExamSourceReference {
  const SchoolExamSourceReference({
    required this.occurrenceId,
    required this.revision,
    required this.sha256,
    required this.page,
  });
  final String occurrenceId, sha256;
  final int revision, page;
  void validate() {
    if (occurrenceId.trim().isEmpty ||
        occurrenceId.length > 200 ||
        revision < 1 ||
        page < 1 ||
        page > 40 ||
        !RegExp(r'^[a-f0-9]{64}$').hasMatch(sha256)) {
      throw const FormatException('INVALID_SCHOOL_SOURCE_REFERENCE');
    }
  }
}

class SchoolExamGeneratedItem {
  const SchoolExamGeneratedItem({
    required this.id,
    required this.number,
    required this.questionPage,
    required this.answerPage,
    required this.sources,
  });
  final String id;
  final int number, questionPage, answerPage;
  final List<SchoolExamSourceReference> sources;
}

class SchoolExamGeneratedPdf {
  const SchoolExamGeneratedPdf({
    required this.role,
    required this.file,
    required this.sha256,
  });
  final SchoolExamPdfRole role;
  final SchoolExamFile file;
  final String sha256;
  void validate() {
    if (!file.isPdf ||
        file.bytes.length < 5 ||
        file.bytes.length > 20 * 1024 * 1024 ||
        String.fromCharCodes(file.bytes.take(5)) != '%PDF-' ||
        file.pageCount < 1 ||
        file.pageCount > 40 ||
        file.hash != sha256) {
      throw const FormatException('INVALID_GENERATED_PDF');
    }
    if (file.role !=
        (role == SchoolExamPdfRole.question
            ? 'question'
            : 'answer_explanation')) {
      throw const FormatException('PDF_ROLE_MISMATCH');
    }
  }
}

class SchoolExamGenerationResult {
  const SchoolExamGenerationResult({
    required this.generationId,
    required this.engineVersion,
    required this.question,
    required this.answerExplanation,
    required this.items,
    this.synthetic = false,
  });
  static const domain = 'school_exam';
  static const schemaVersion = 1;
  final String generationId, engineVersion;
  final SchoolExamGeneratedPdf question, answerExplanation;
  final List<SchoolExamGeneratedItem> items;
  final bool synthetic;

  void validate() {
    if (generationId.trim().isEmpty ||
        engineVersion.trim().isEmpty ||
        items.isEmpty ||
        items.length > 200) {
      throw const FormatException('INVALID_GENERATION_RESULT');
    }
    question.validate();
    answerExplanation.validate();
    if (question.role != SchoolExamPdfRole.question ||
        answerExplanation.role != SchoolExamPdfRole.answerExplanation ||
        question.sha256 == answerExplanation.sha256 ||
        question.file.pageCount + answerExplanation.file.pageCount > 40) {
      throw const FormatException('SEPARATE_PDFS_REQUIRED');
    }
    final ids = <String>{}, numbers = <int>{};
    for (final item in items) {
      if (item.id.trim().isEmpty ||
          !ids.add(item.id) ||
          item.number < 1 ||
          !numbers.add(item.number) ||
          item.questionPage < 1 ||
          item.questionPage > question.file.pageCount ||
          item.answerPage < 1 ||
          item.answerPage > answerExplanation.file.pageCount ||
          item.sources.isEmpty ||
          item.sources.length > 40) {
        throw const FormatException('INVALID_GENERATED_ITEM');
      }
      for (final source in item.sources) {
        source.validate();
      }
    }
  }

  /// Metadata only. Original files, OCR strings, signed URLs and private student
  /// identifiers are never serialized into the result manifest.
  Map<String, dynamic> toManifest() {
    validate();
    Map<String, dynamic> pdf(SchoolExamGeneratedPdf artifact) => {
      'role': artifact.role == SchoolExamPdfRole.question
          ? 'question'
          : 'answer_explanation',
      'sha256': artifact.sha256,
      'mime': 'application/pdf',
      'page_count': artifact.file.pageCount,
      'byte_size': artifact.file.bytes.length,
    };
    return {
      'domain': domain,
      'schema_version': schemaVersion,
      'generation_id': generationId,
      'engine_version': engineVersion,
      'synthetic': synthetic,
      'review_status': 'pending',
      'documents': [pdf(question), pdf(answerExplanation)],
      'items': [
        for (final item in items)
          {
            'id': item.id,
            'number': item.number,
            'question_page': item.questionPage,
            'answer_page': item.answerPage,
            'sources': [
              for (final source in item.sources)
                {
                  'occurrence_id': source.occurrenceId,
                  'revision': source.revision,
                  'sha256': source.sha256,
                  'page': source.page,
                },
            ],
          },
      ],
    };
  }
}
