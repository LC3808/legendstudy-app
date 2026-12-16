# 내신 LAB — UI 첫 마일스톤 구현 (Claude)

**기준일 2026-12-12 · Claude = UI/UX Implementation Lead.** 리뷰 브랜치
`claude/legendstudy-naeshin-lab-architecture-8c30c6`, base 공식 main `db7a2114`.
상태: **첫 사용자 흐름 Flutter 구현 완료 · 백엔드 미연결(fixture) · NOT_DEPLOYED.**
Owner의 "설계 단계 종료·실제 개발 착수"(2026-12-12) 지시에 따른 실제 구현 기록이며,
설계 문서가 아니라 작동하는 코드의 보고다. 공식 설계([2028](internal-lab-2028-design.md)
· [시스템](internal-lab-system-spec.md) · [API](internal-lab-api-spec.md) ·
[13화면](internal-lab-ui-spec.md))를 계승한다. 교차 검증은 실제 코드 기준의 후속이다.

## 1. 범위 — Owner 첫 마일스톤 흐름

`내신 LAB 진입 → 학년·학기 선택 → 과목별 성적 입력 → 저장 → 전체 내신 평균 → 교과별 평균 →
학기별 변화 추이 → 성적 수정·삭제`를 실제 구현했다. 5등급·9등급을 모두 지원하고, APP/WEB이
같은 서버 데이터 계약(abstract repository)을 쓰도록 경계를 세웠다. 화면 A–F 구현, G(대학 분석)·
H(학교 기출)은 정보구조만 세운 **화면 기반(스캐폴드)**이다.

## 2. 구현 파일 (`lib/features/internal_lab/`)

| 계층 | 파일 | 내용 |
|---|---|---|
| flag | `internal_lab.dart` | `kInternalLabPreview`(compile-time, 기본 OFF) |
| domain | `domain/models.dart` | OpenAPI 계약과 1:1인 `CourseFacts`·`GradeContext`·`RecordingContext`·`Transcript`·`GradeMetric`·`GradeAnalysis`·`CatalogItem` + enum·JSON |
| domain | `domain/scheme.dart` | `GradeScheme`(rank5/rank9/성취도/P), 필드 적용표, 등급·성취도 범위 검증(9↔5 변환 금지) |
| domain | `domain/internal_lab_repository.dart` | 계약 경계 interface + `TranscriptSaveInput`·`RevisionConflict`·`FieldValidationError` |
| data | `data/fixtures.dart` | 예시 scheme·과목 catalog·예시 2학기(검수용, 실제 학생값 없음) |
| data | `data/fixture_repository.dart` | in-memory 백엔드: request_id 멱등·expected_revision CAS·`grade_analysis`(weighted_rank_v1/half_up_2) + 운영용 `UnavailableInternalLabRepository` |
| application | `application/providers.dart` | repository switch, 성적 목록/분석/학기추이 provider |
| presentation | `presentation/internal_lab_home_page.dart` | A 홈(학기 coverage·주행동) |
| presentation | `presentation/grades_page.dart` | B 학기별 관리(수정 진입·삭제 영향설명·CAS) |
| presentation | `presentation/grade_edit_page.dart` | C 간편·D 상세 입력(scheme별 필드, 미적용 필드 이유표시) |
| presentation | `presentation/analysis_page.dart` | E 교과별 + F 학기별 추이(5·9 분리) |
| presentation | `presentation/scaffolds.dart` | G 대학 분석·H 학교 기출 화면 기반 |
| presentation | `presentation/widgets.dart` | 예시배너·Metric 표시·미제공 상태 |
| router | `lib/app/router.dart` | `/lab/school-record` 및 `grades`·`grades/edit`·`analysis`·`admissions`·`exams` child route |

## 3. 백엔드 계약 연결

화면은 `InternalLabRepository`(계약 경계)에만 의존한다. 메서드는 OpenAPI operation과 대응한다:
`schemes/subjects`←catalog_list, `transcriptList`←transcript_list, `transcriptSave`←transcript_save,
`transcriptDelete`←transcript_delete, `gradeAnalysis`←grade_analysis. 모델 JSON 키는 계약의
snake_case 그대로라 Codex의 `il_*_v1` RPC 배포 시 Supabase 구현체만 추가하면 된다. **표시되는
모든 수치는 `grade_analysis` 응답(Metric)만 사용**하며 클라이언트가 평균을 재계산하지 않는다.

## 4. 검증 결과 (toolchain Flutter 3.47.7 / repo pin `>=3.47.3`)

- `flutter analyze lib` — **No issues found.**
- `flutter test test/internal_lab` — **13 passed.** fixture 백엔드(멱등·CAS·범위 거부·5↔9 분리·부분 coverage·삭제 멱등)와 canonical 평균(5등급 전체 2.00·반올림 2.67) + 화면 렌더/빈상태/등급 경계.
- 기존 LAB 회귀 `test/lab_entry_test.dart`·`score_summary_test.dart`·`lab_service_state_test.dart` — **passed** (production 경로 무변경).
- 실기기·WEB·screen reader·200%/360px 실측 검수는 **NOT_TESTED**(검수판 QA 후속).

## 5. 기존 서비스 영향

**production 무변경.** `kInternalLabPreview` 기본 OFF → LAB 홈의 내신 카드는 그대로 `준비 중`,
`/lab/school-record`는 기존 `LabComingSoonPage`를 유지한다. 운영 DB·배포·결제·AI 변경 0.
검수판은 `flutter run --dart-define=INTERNAL_LAB_PREVIEW=true`로만 실제 화면이 열리며, 그때도
`예시 데이터 · 검수용` 배너로 표시해 **실제 제품 화면에 가상 성적/분석을 노출하지 않는다.** 백엔드
미연결 상태의 운영 빌드는 `UnavailableInternalLabRepository`로 미제공 상태만 반환한다.

## 6. 미구현·후속 범위

- 실 백엔드 연결: `SupabaseInternalLabRepository`(= Codex `il_*_v1` 배포 후). 현재는 fixture/Unavailable.
- 화면 3(사진·PDF)·7·8(업로드·검수)·9·11(응용·맞춤)·12·13(포인트·프리미엄)·G·H 본구현.
- admission_convert/predict, scenario(가정) 비교, content/exam 검색, analytics event 연결.
- 상세 입력의 분포(achievement_distribution) 입력 UI, 소인수/공동교육과정 예외 context 편집.

## 7. 발견한 실제 코드/환경 사항

- 저장소 toolchain pin은 `sdk ^3.13.3 / flutter >=3.47.3`. PATH의 `flutter`가 fvm 3.32.0로
  연결돼 있으면 `pub get` 실패 → fvm 3.47.x 사용 필요. (코드 결함 아님, 개발환경 메모.)
- 심각(P0/P1)급 기존 코드 결함은 이 범위에서 발견되지 않았다. Codex Backend 코드 독립 리뷰는 실제
  SQL/RPC 배포 후 수행한다.

## 8. Codex 조율·전달 사항

- 공통 API 계약 기준은 `/v1/internal-lab/{operation}` + `InternalLabRepository`. 동일 파일 중복
  수정을 피하기 위해 Codex 설계 문서(`internal-lab-*.md`, `design/*`)는 수정하지 않았다.
- **APP91 1.0.9(91): Owner가 2026-12-12 스토어 출시 완료를 확인했다고 전달함.** 이 사실은 공식
  출시 기록 담당자가 출시 기록에 반영할 사항이며, 잔여 배포 후 검증 상태와 구분한다. (본 세션은
  출시 기록 문서를 직접 수정하지 않았다 — 확인된 사실 전달만.)

---

## 2차 (2026-12-16, APP93 `add2d9f2` 기준) — 학교별 시험지 DB

Owner "학교별 시험지 DB 서비스 구조·UI/UX" 지시의 실제 구현 기록. Claude는 서비스 구조·IA·
Flutter 화면을 담당하고, DB·RPC·Storage·이미지 엔진·AI·포인트 원장·결제는 Codex가 담당한다.
기존 APP93 운영 기능은 변경하지 않았고, 별도 개발 브랜치에서 작업했다.

### 1. 구조·IA 제안 (기존 내신 LAB 재사용, 메뉴 신설 없음)

핵심 동선 두 개를 기존 내신 LAB 아래에 배치했다. 하단 5탭은 그대로다.

- **내신 LAB 홈(A)**: 기존 성적 관리·분석을 보존하고, 아래에 `학교별 기출 · 시험지` 구역을
  추가 — 학교별 기출문제 / 시험지 등록 / 나의 자료·응용 문제. 학생이 들어오자마자 할 수 있는
  일이 한눈에 보인다.
- **제공 동선**: 학교별 기출(자료 없음) 또는 홈 → 시험지 등록(D) → 다중 페이지 스캔·보정(E)
  → 등록 완료·포인트(F).
- **활용 동선**: 학교별 기출(B) → 시험지 상세·열람(G) → AI 응용 문제 설정(H) → 생성 결과·PDF(I).
- **나의 자료(J)**: 제공 자료 상태 + 나의 응용 문제 + 보유 포인트.
- 라우트는 기존 `/lab/school-record` 아래 `exams`와 그 child(`upload·complete·mine·detail·
  generate·result`)로만 확장했다. 학교 검색은 기존 NEIS `SchoolSearchPicker`, PDF 열람은 기존
  PdfViewer를 재사용 지점으로 둔다(Backend 연동 시 연결).
- 관리자(12)는 기존 관리자 페이지 패턴을 참고하되, 이번 범위에서 신규 대규모 관리자 UI는 만들지
  않았다(검토만). 자동 처리·학생 편의 우선 원칙을 유지한다.

### 2. 구현 화면 (A–J, 실제 Flutter)

| 화면 | 파일 | 요지 |
|---|---|---|
| A 홈 진입 | `presentation/internal_lab_home_page.dart` | 학교별 기출·등록·내 자료 구역 추가 |
| B/C 학교별 기출 | `presentation/exam_bank_pages.dart` · `SchoolExamsPage` | 학교·연도·학년·학기·유형 필터, 카드(시험명/과목/학기/제공여부 + [시험지 보기][응용 문제]); 자료 없음은 등록·포인트 안내(가상 시험지 없음) |
| D/E 등록·스캔 | `ExamUploadFlowPage` | 2단계(정보·페이지 추가 / 자동 보정 확인): 촬영·사진·PDF, 다중 페이지, 순서변경·삭제·원본/보정 토글, 정답지 선택 |
| F 완료·포인트 | `UploadCompletePage` | 간결 완료 + 포인트 상태(미확정) + 보유 포인트 + 내 자료 링크 |
| G 상세·열람 | `ExamDetailPage` | 메타 + 시험지/정답/해설 PDF(무료) + 응용 CTA; 내부 id 비노출 |
| H 응용 설정 | `GenerationSetupPage` | 기준 시험지 요약 + 난이도(기본/실전/심화) + 문항수 + 범위, 무료/프리미엄 안내 |
| I 생성 결과 | `GenerationResultPage` | 진행률(job_status 폴링) → 완료 → [문제지][정답·해설] A4 PDF |
| J 내 자료 | `MyContributionsPage` | 제공 자료 상태 + 나의 응용 문제 + 보유 포인트 |

도메인·데이터: `domain/exam_bank.dart`(Exam·Upload·Job·GenerationSpec·Quote·PointsBalance +
enum), `domain/exam_bank_repository.dart`(계약 경계), `data/exam_bank_fixtures.dart`(검수용 예시),
`data/exam_bank_repository_impl.dart`(Fixture + Unavailable), `application/providers.dart`(확장).
메서드는 OpenAPI의 exam_search / exam_content / upload_begin·finish / generation_request /
job_status / points_balance / usage_quote에 1:1 대응한다.

### 3. 무료·프리미엄 / 포인트 규율

- 검색·열람·다운로드는 **무료**. AI 응용 문제는 향후 **구독 또는 포인트**(기존 통합 프리미엄 유지).
- 가격·포인트량·결제 정책은 **미확정**이라 숫자를 지어내지 않는다: 견적 `point_amount=null`,
  포인트 잔액 `confirmed=false` → 화면은 "정책 확정 후 반영"으로 표시. 신규 결제 화면·상품 체계는
  이번에 만들지 않았다.

### 4. 검증 (toolchain Flutter 3.47.7)

- `flutter analyze lib` — **무이슈**.
- `flutter test test/internal_lab` — **전부 통과** (exam_bank 저장소 9 + 화면 5 테스트 추가:
  검색 필터·빈 학교·업로드 멱등·포인트 미확정·견적·생성 진행→완료·화면 렌더).
- 전체 스위트 `flutter test` — **2659 통과 / 0 실패**(9 skip). 기존 APP93 서비스 회귀 없음.
- 검수판 실행: `flutter run --dart-define=INTERNAL_LAB_PREVIEW=true`. production(flag OFF)은
  학교별 기출이 기존 준비 중 화면을 유지하고, `UnavailableExamBankRepository`로 미제공만 반환한다.
- 실기기·WEB·접근성 실측은 **NOT_TESTED**(검수판 QA 후속).

### 5. 제품 영향·미구현·Codex 조율

- **production 무변경**: `kInternalLabPreview` OFF면 실제 제품에 예시 시험지·포인트가 노출되지
  않는다. 운영 DB·배포·결제·AI 변경 0.
- **미구현/후속**: 실 Backend 연결(`SupabaseExamBankRepository`, Codex `exam_*`/`upload_*`/
  `generation_*`/`points_*` RPC·Storage·이미지 엔진·AI·포인트 원장 배포 후), NEIS 학교 검색·
  PdfViewer 실연결, 실기기 카메라 캡처, 관리자 운영 화면.
- **Codex 조율**: 공통 계약은 `ExamBankRepository`(= OpenAPI operation). Codex 설계/계약 문서는
  중복 수정 방지로 변경하지 않았다.
