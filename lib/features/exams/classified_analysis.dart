/// Student labels are presentation only. RPC axis names and lookup keys stay intact.
typedef PracticeGroup = Map<String, dynamic>;

class PracticeAnalysis {
  PracticeAnalysis(this.subject, List<PracticeGroup> groups) {
    final names = groups.map((g) => g['axis'] as String).toSet();
    final preferred = switch (subject) {
      '국어' => ['영역', '분야', '갈래', '유형'],
      '영어' => ['유형', '영역', '분야'],
      '한국사' => ['시대', '주제', '유형'],
      _ => ['단원', '개념', '유형'],
    };
    primary = preferred.where(names.contains).toList();
    if (primary.isEmpty && names.isNotEmpty) primary.add(names.first);
    axes = {...primary, if (names.contains('교차')) '교차', ...names}.toList();
    fields = groups
        .where((g) => g['axis'] == '분야')
        .map((g) => g['label'] as String)
        .toSet();
  }
  final String subject;
  late final Set<String> fields;
  late final List<String> primary, axes;

  String name(String axis) => switch (axis) {
    '교차' => '세부 분석',
    '분야' when subject == '영어' => '지문 분야별',
    _ => '$axis별',
  };

  String text(String axis, String raw) {
    if (axis != '교차') return raw;
    final parts = raw.split(' × ');
    if (parts.length == 2 &&
        fields.contains(parts.first) &&
        (subject == '영어' || subject == '국어')) {
      parts[0] = '${parts.first} 지문';
    }
    return parts.toSet().join(' · ');
  }
}

/// Compare only sufficiently populated groups in one axis. A low relative rank
/// alone is never evidence of recurring difficulty.
class PracticeAssessment {
  const PracticeAssessment(this.message, {this.strong, this.review});
  final String? message;
  final PracticeGroup? strong, review;
  factory PracticeAssessment.from(List<PracticeGroup> groups) {
    final eligible =
        groups
            .where((g) => (g['tests'] as int) >= 3 && (g['n'] as int) >= 10)
            .toList()
          ..sort(
            (a, b) => (a['accuracy'] as num).compareTo(b['accuracy'] as num),
          );
    if (eligible.length < 2) {
      return const PracticeAssessment('기록이 더 쌓이면 강점과 보완할 영역을 알려 드려요.');
    }
    final strong = (eligible.last['accuracy'] as num) >= 90
        ? eligible.last
        : null;
    final review = eligible
        .where(
          (g) => (g['accuracy'] as num) < 70 && (g['wrong_tests'] as int) >= 2,
        )
        .firstOrNull;
    return PracticeAssessment(
      review != null
          ? null
          : (eligible.first['accuracy'] as num) >= 90
          ? groups.length == eligible.length
                ? '안정적인 학습 상태예요.'
                : '비교 가능한 항목은 안정적이에요. 기록이 적은 항목은 판단을 보류해요.'
          : '현재 뚜렷한 취약점이 없어요.',
      strong: strong,
      review: review,
    );
  }
}
