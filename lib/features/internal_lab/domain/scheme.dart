// 성적 기재 scheme(평가체계) definitions for the input/analysis UI.
//
// The server's `assessment_scheme_revisions` is the authority; the client reads
// a resolved [GradeScheme] (via catalog) only to decide which fields to show
// and how to bound them. It NEVER converts a value from one scheme to another
// (e.g. no 9→5 remap) and never regenerates 성취도 from 원점수.
//
// Field applicability follows the 2026 기재요령 / 교육부훈령 555 profile table in
// `wiki/internal-lab-2028-design.md` §2.

/// The scheme family recorded on a course (`scheme_key` in the DB contract).
enum SchemeKey { rank5, rank9, achievement, pass, ungraded }

/// A resolved scheme revision the input form renders against.
class GradeScheme {
  const GradeScheme({
    required this.revisionId,
    required this.key,
    required this.label,
    required this.rankMax,
    required this.achievementLevels,
    required this.requiresStdDev,
    required this.allowsRawScore,
    required this.allowsRank,
  });

  /// `scheme_revision_id` (uuid) referenced by each course row.
  final String revisionId;
  final SchemeKey key;
  final String label;

  /// Highest valid 석차등급 for this scheme (5 for 2028, 9 for 2015), or null
  /// when 석차 is 미산출/미적용 for the profile.
  final int? rankMax;

  /// Allowed 성취도 letters, e.g. ['A','B','C','D','E'] or ['A','B','C'] or [].
  final List<String> achievementLevels;

  /// 2022 개정 프로필은 표준편차를 요구하지 않는다. 2015 등 과거 프로필만 true.
  final bool requiresStdDev;
  final bool allowsRawScore;
  final bool allowsRank;

  bool get hasAchievement => achievementLevels.isNotEmpty;

  /// Validate a rank for this scheme. Returns an error string or null.
  /// Never coerces an out-of-range value — the user must correct it.
  String? validateRank(int? rank) {
    if (rank == null) return null;
    if (!allowsRank || rankMax == null) {
      return '이 과목은 석차등급을 기재하지 않아요.';
    }
    if (rank < 1 || rank > rankMax!) {
      return '$label 등급은 1~$rankMax 사이예요.';
    }
    return null;
  }

  /// Validate an achievement letter for this scheme.
  String? validateAchievement(String? a) {
    if (a == null || a.isEmpty) return null;
    if (!hasAchievement) return '이 과목은 성취도를 기재하지 않아요.';
    if (!achievementLevels.contains(a)) {
      return '성취도는 ${achievementLevels.join('·')} 중 하나예요.';
    }
    return null;
  }
}

/// Well-known 성취도 level sets.
const List<String> achievementA2E = ['A', 'B', 'C', 'D', 'E'];
const List<String> achievementA2C = ['A', 'B', 'C'];
