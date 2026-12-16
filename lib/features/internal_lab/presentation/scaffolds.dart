// G/H. 대학 입시 분석·우리 학교 기출 화면 기반(스캐폴드). 이번 마일스톤은 성적 입력·분석
// 흐름이 핵심이며, 두 화면은 정보 구조(영역 구획)만 세운 뼈대다. 공식 환산·입결·예측·기출
// 자료는 Backend/콘텐츠 연결 전까지 가짜값을 만들지 않고 '준비 중'으로 둔다.

import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/shell_widgets.dart';
import '../internal_lab.dart';
import 'widgets.dart';

class _ScaffoldArea {
  const _ScaffoldArea(this.title, this.body);
  final String title;
  final String body;
}

class _ScaffoldBase extends StatelessWidget {
  const _ScaffoldBase({
    required this.lead,
    required this.areas,
    required this.note,
  });
  final String lead;
  final List<_ScaffoldArea> areas;
  final String note;

  @override
  Widget build(BuildContext context) => ShellPage(
    children: [
      if (kInternalLabPreview) const PreviewExampleBanner(),
      Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppTokens.space12,
          vertical: 6,
        ),
        constraints: const BoxConstraints(maxWidth: 110),
        decoration: BoxDecoration(
          color: AppTokens.primarySoft,
          borderRadius: BorderRadius.circular(AppTokens.radiusPill),
        ),
        child: const Text(
          '화면 준비 중',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: AppTokens.primaryInk,
          ),
        ),
      ),
      const SizedBox(height: AppTokens.space16),
      Text(lead, style: AppTokens.body.copyWith(height: 1.6)),
      const SizedBox(height: AppTokens.space16),
      for (final a in areas) ...[
        LsCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(a.title, style: AppTokens.cardTitle),
              const SizedBox(height: 4),
              Text(a.body, style: AppTokens.secondary),
            ],
          ),
        ),
        const SizedBox(height: AppTokens.space12),
      ],
      Text(note, style: AppTokens.caption),
    ],
  );
}

/// G. 대학 입시 분석 — 네 영역(공식 환산/지원 조건/공식 입결/합격 예측) 구획.
class AdmissionsScaffoldPage extends StatelessWidget {
  const AdmissionsScaffoldPage({super.key});
  @override
  Widget build(BuildContext context) => const _ScaffoldBase(
    lead: '대학·캠퍼스·전형·대입연도·자료 단계를 고른 뒤, 공식 근거 기준으로 성적을 살펴보는 화면이에요.',
    areas: [
      _ScaffoldArea('공식 환산', '검증된 공식 전형 규칙 범위의 환산 점수와 산식, 반영·제외 과목을 보여줄 영역이에요.'),
      _ScaffoldArea('지원 조건', '졸업·추천·필수 이수·농어촌 등 조건별 충족/미충족/확인 필요를 구분해요.'),
      _ScaffoldArea('공식 입결', '공개된 공식 입결을 연도·척도·모집단위와 함께 별도로 보여줘요. 2028 실제 입결이 없으면 ‘아직 없음’으로 표시해요.'),
      _ScaffoldArea('합격 예측', '현재 미제공이에요. 실제 결과와 검증된 모델을 확보한 뒤에만 별도로 다뤄요. 유료로 해제되는 기능이 아니에요.'),
    ],
    note: '‘공식’은 근거가 공식 자료라는 뜻이며, 대학의 합격 보장이나 인증을 의미하지 않아요.',
  );
}

/// H. 우리 학교 기출 — 학교 검색·기출 검색·열람 구획(게스트 무료 방향).
class SchoolExamsScaffoldPage extends StatelessWidget {
  const SchoolExamsScaffoldPage({super.key});
  @override
  Widget build(BuildContext context) => const _ScaffoldBase(
    lead: '학교를 고르고 학년도·학기·시험·과목으로 우리 학교 기출을 검색해 열람하는 화면이에요. 로그인 없이도 공개 기출은 무료예요.',
    areas: [
      _ScaffoldArea('학교 검색', 'NEIS 학교 검색을 기준으로 우리 학교를 먼저 보여주되, 다른 학교 검색도 막지 않아요.'),
      _ScaffoldArea('기출 검색', '학년도·학년·학기·시험 유형·과목 필터로 시험 회차를 찾아요.'),
      _ScaffoldArea('열람·다운로드', '문제지·정답·해설을 미리 보고 내려받아요. 공개 기출 열람에 로그인·구독을 강제하지 않아요.'),
    ],
    note: '자료가 없을 때는 업로드 기여 안내와 다른 조건 검색을 제공할 예정이에요. 가짜 자료를 채우지 않아요.',
  );
}
