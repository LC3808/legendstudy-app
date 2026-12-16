# 수능 LAB — 점수 직접 입력 UI/UX 구현 (APP93)

- **작성:** Claude(UI/UX 리드·서포트 코더) · **일자:** 2026-12-16
- **상태:** UI IMPLEMENTED (branch) · NOT_ANALYZED(이 환경에 Flutter SDK 없음) · NOT_MERGED · NOT_DEPLOYED
- **역할:** Claude = 입력/표시 화면 UI. Codex = 저장·등급 산출 로직·영속화(백엔드 연동).
- **상위 명세:** `legendstudy-docs` → `90_HISTORY/2026-12-16-suneung-lab-manual-score-entry-uiux.md`.

## 구현 범위 (Owner 2026-12-16 승인·수정 반영)

1. **수능 LAB 메인** (`lib/features/lab/suneung_lab_page.dart`, 라우트 `/lab/csat-mock`)
   - 시험 먼저 선택하는 구조 아님. **2×2 메뉴**: [모의고사·수능 시험 보기][점수 입력] / [성적 분석][합격 가능 대학 조회].
   - 성적 분석·합격 가능 대학 조회 = **준비 중** 배지 + 탭 시 "서비스 준비 중이에요." 스낵바.
   - **나의 오답노트**: 2×2 아래 독립 테두리 카드 → 기존 오답노트(답안 확인, `ScoringAnswersPage`) 연결(`WrongNotesPage` → 기존 `ScoringHistory` 재사용).
   - **나의 성적 기록**: 제목 + (우측)새로고침(`study.sync()`) + 연도·학년·과목 필터 + 기록 목록. 기존 자동채점 성적과 함께 조회(입력 방식 배지). 하단 '모의고사로 가기' 제거.
2. **점수 입력** (`lib/features/lab/manual_score/manual_score_entry_page.dart`, 라우트 `/lab/csat-mock/score-input`)
   - 기능 진입 후 시험 선택(연도→학년→월→시험), 이어서 **여러 과목 한 화면 입력**.
   - 과목별 **원점수(소수점 허용, 숫자 키보드) + 등급(1~9, 선택)**. 원점수만/등급만/둘 다/둘 다 미입력(저장 제외) 모두 지원.
   - **국어·수학 선택과목**은 단일 선택, **탐구**는 최대 2개 선택 — 해당 시험 실제 과목 체계에서만 노출(전체 나열 안 함).
3. **등급 표시** (`manual_score_models.dart` `ManualGradeView` + `manual_score_widgets.dart` `ManualGradeBadge`)
   - 학생 입력 등급 최우선. **한 줄만 표시**(학생 입력 / 시스템 추정 / 공식 확정 중 하나). 학생 입력과 시스템 추정을 동시에 보이지 않음.
4. **기존 기능 보존**: 자동채점 플로우·화면·오답노트 불변. 직접 입력에서 오답노트 미생성(문항별 답안 없음). 자동채점 성적 삭제 등 기존 기능 임의 제한 없음.

## 재사용 자산

- 카탈로그·과목 체계·만점: `ScoringPaper`(group 국어/수학/영어/한국사/탐구, `subjectLabel`, `availability.maxScore`, `examSubjectId`, `paperVariant`) + `scoringRepositoryProvider().availablePapers()`.
- 성적 목록: `studyControllerProvider`(attempts/ready/sync/selectMock). 등급 라벨: `ScoreResult`(grade/gradeStatus/hasGradeBasis).
- 디자인: `AppTokens` + `shell_widgets`(ShellPage/LsCard), `NestedPage`.

## Claude↔Codex 경계 / 시임

- 저장 시임: `manual_score/manual_score_controller.dart` `manualScoreControllerProvider`. 기본 `UnwiredManualScoreController`는 "연동 준비 중"을 반환한다. **Codex**가 Supabase 저장 + 등급컷 산출 + `input_method='self_reported'`(현재 enum `automatic`만) + 학생/시스템 등급 내부 구분을 구현해 provider override.
- 저장 payload: `ManualScoreSubmission.toJson()`(exam_content_item_id, input_method, subjects[exam_subject_id, paper_variant, raw_score, student_grade]).

## GAP / 후속 (Codex)

- `manualScorePapersProvider`는 현재 채점 가능(answer-key) 시험만 재사용. 답안키 없이 exam_subjects·만점만으로 더 넓은 카탈로그 제공 시 교체.
- 직접 입력 성적을 `나의 성적 기록`·오답노트 목록에 자동채점과 함께 합류(배지 `직접 입력`) — 저장 연동 후.
- 분석·합격 가능 대학은 준비 중(향후 학생 입력 등급 우선 활용).

## 검증

- 이 작업 환경에 Flutter SDK 부재로 `flutter analyze`/빌드 **미수행(NOT_ANALYZED)**. 코드는 기존 패턴·공개 API에 맞춰 작성. Codex가 analyze/테스트/빌드 검증 및 백엔드 연동 담당.
- 렌더링 화면(디자인 토큰 1:1 HTML 프리뷰, Flutter 에뮬레이터 아님) 6종: 메인(기록 유/무), 점수·등급 입력, 선택과목 입력, 숫자 키보드(소수점), 서비스 준비 중.

## 변경 파일

- 신규: `lib/features/lab/suneung_lab_page.dart`, `lib/features/lab/manual_score/{manual_score_models,manual_score_controller,manual_score_widgets,manual_score_entry_page}.dart`
- 수정: `lib/app/router.dart`(csat-mock→SuneungLabPage, +score-input), `lib/features/lab/lab_page.dart`(수능 LAB 카드 활성·문구), `lib/features/lab/score_summary.dart`(제목 '나의 성적 기록', '모의고사로 가기' 제거)
