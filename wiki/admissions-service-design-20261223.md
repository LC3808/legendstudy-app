# 입시 정보 서비스 기본 설계 (TRACK C) — DRAFT

**상태: DRAFT / 기본 설계만. 구현·운영 DB 변경·RPC 배포·데이터 수집 실행 0.**
작성 2026-12-23, Claude(UI/UX·서비스 설계). 기준 Wiki `origin/main` 69eb8bd2, 운영 DB `stlhijzpjfgwwdgunlsd`,
출시 APP93 `74326bb05827236dccef02a7870cc5c83e068608`, 미출시 후보 1.0.12(94) `d20d06ea`.

이 문서는 기존 [내신 LAB](internal-lab-phase0-20261212.md)·[2028 설계](internal-lab-2028-design.md)·[UI 명세](internal-lab-ui-spec.md)·
[데이터 사전](internal-lab-data-dictionary.md)·[API](internal-lab-api-spec.md)·[장기 데이터 전략](longitudinal-learning-admissions-data-strategy.md)·
[대학 Catalog 마감](university-catalog-closure-20261112.md)·[D-Day 구현](admissions-dday-implementation-20261120.md)·
[홈·대학 소식](task04-home-university-news-20261111.md)·[WEB 대학 관리](my-college-management-20261026.md)를 계승한다.
경쟁 상태 문서를 만들지 않으며, 기존 결정과 충돌하는 내용은 아래 §10에 GAP으로 분리했다.

---

## A. 기존 입시 데이터 및 개발 자산 현황 (실측)

### A-1. 운영 DB 실측 — 2026-12-23 조회

| 자산 | 실제 값 | 비고 |
|---|---|---|
| `universities` | **138행 / 활성 135** | 컬럼은 `id, slug, name, is_active, created_at, updated_at` **뿐**. 캠퍼스·지역·약칭·별칭·로고·입학처 URL **없음** |
| `student_target_universities` | **665행 / 398 사용자** | 관심 대학. `university_id, admission_year, admission_type, intended_division(text), priority, status, source` |
| `student_applications` | **19행 / 9 사용자** | 실제 지원. 전형·모집단위는 자유문자열 |
| `admission_schedule_events` | **15행 / 공개 10 / 9개 대학** | 2027학년도 논술·최초발표만. `verification_status` VERIFIED 10(공개)·PENDING 5(비공개) |
| `application_schedule_links` | 17행 | 지원↔공식 일정 연결 |
| `student_schedule_preferences` | 17행 | 개인 숨김/복원 |
| `day_targets` | 171행 | 개인 D-Day |
| `internal_admissions_rule_catalog` | **7행 / 5개 대학** | 가천×2·건국GLOCAL·단국죽전·연세서울·연세미래·중앙서울. 캠퍼스는 `metadata.campus` |
| `internal_admissions_goals` | 7행 | 내신 LAB 목표(= catalog_id 참조) |
| `essay_exams` | 478행 / **26개 대학** / 활성 21 | 논술 LAB |
| `grade_cutoff_references` | 3,486행 | 수능·모의고사 등급컷(입결 아님) |
| **모집단위 master** | **없음** | 테이블 0 |
| **공개 입결 테이블** | **없음** | 테이블 0 |
| **모집인원 테이블** | **없음** | 테이블 0 |

`internal_lab_capabilities()` = `{grades:true, targets:true, admissions_analysis:false, school_exams:false,
ai_generation:false, peer_comparison:false, personal_insights:false, revision:"20261212.1"}`.
**`internal_admissions_analyze` RPC는 운영에 설치되어 있지 않다.** 설치된 입시 RPC는 `internal_admissions_catalog`,
`internal_admissions_goal_*`, `internal_admissions_scenario_*`, `my_admission_day_event*`, `my_application*`,
`admin_admission_schedule*`뿐이다. 즉 **공개 입결 조회는 현재 운영 경로에서 도달 불가**다.

### A-2. 실제 구축된 입시 데이터 — repo JSON artifact (운영 반입 전)

과거 보고 수치를 파일에서 직접 재계수해 검증했다. 숫자는 보고서와 일치한다.

| 자산 | 실측 | 위치 |
|---|---|---|
| 공개 입결 `official_outcomes.json` (28.4 MB) | **13,551 지표 / 2,668 routes**. `reported` 12,138 · `not_disclosed` 1,317 · `unparsed` 96. 입학연도 2023–2026 | `origin/codex/app94-school-exams-20261216`, `origin/codex/release-1.0.12`, `origin/codex/app94-exam-backend` |
| 입결 대학·캠퍼스 | 가천(캠퍼스 **null**) 4,401 · 연세 서울 3,788 · 단국 죽전 3,522 · 연세 미래 1,246 · 건국 GLOCAL 594 | 위와 동일 |
| 입결 지표 종류 | `recruitment_places` 2,668 · `competition_ratio` 2,668 · `supplementary_last_rank` 2,427 · `school_grade_cut_70` 2,412 · `school_grade_cut_50` 1,600 · `school_grade_cut_90` 682 · `converted_score_cut_50/70` 283/283 · `conversion_maximum` 231 · `applicant_count` 99 · `csat_percentile_cut_50` 93 · `csat_percentile_minimum` 93 · `csat_standard_score_cut_50/minimum` 6/6 | — |
| 2028 모집인원 `institutional_quotas_2028.json` (5.1 MB) | **4,204값 / 10개 대학 / 875개 (대학,모집단위) 쌍**. 단국754·부산590·경희469·전남457·충남452·경북412·건국296·가천264·중앙264·연세246. `phase` 수시 2,926 / 정시(가)674 · (나)442 · (다)36 / `전형기간\n자율` 126 | **`origin/codex/app94-exam-backend`, `origin/codex/internal-lab-phase1-20261212` 에만 존재** |
| 2028 모집 캠퍼스 표기 | `본교` 3,752 · `제2\n캠퍼스` 452, `campus_mapping_status = NOT_INFERRED_FROM_MAIN_BRANCH_LABEL` | 실제 캠퍼스명으로 확정되지 않음 |
| 환산 규칙 `track_a_catalog.json` | 4대학 6 scope(+중앙 수능최저 1) = 5대학 7 scope. 전형 총점 0 · 확률 0 | release 계열 branch |
| 대학 로고 | **42개 PNG + `provenance.json` 42항목** (sourcePage/sourceAsset/sha256/verifiedAt). `assets/university-logos/` | `origin/main` 포함 |
| 대학 메타 Catalog | `lib/features/essay/university_catalog.dart` — **42개 대학**의 `universityId`(DB UUID 일치)·`name`·`logoAsset`·`officialSourceUrl` | `origin/main` 포함 |
| 2028 공식 원본 | 어디가 PDF 4개(4,075쪽)·대교협 기본사항·부산 2종·학교알리미 가이드 등 PDF 9 + HWP 1 + 입결 HTML 12. `official-source-expansion-20261212.tar.gz` | Downloads 보존, 공개 재배포 허가 아님 |

**핵심 리스크 R1.** 가장 큰 입시 자산(`official_outcomes.json`, `institutional_quotas_2028.json`)이
`origin/main`에 없다. 특히 4,204값 모집 자료는 **출시 후보 branch에도 없고** 두 개의 과거 작업 branch에만 있다.
Track C 착수 전에 어느 branch를 데이터 기준으로 삼을지 확정해야 하며, branch 삭제 시 유실된다.

### A-3. 셀티(CELTY) 자산

[2026-12-12 Owner 결정](internal-lab-phase0-20261212.md)에 따라 과거 AWS EC2/저장소 삭제로 소스·데이터 대부분 유실 추정,
**셀티 조사·복구 HOLD, AWS 재가동 금지**다. 이번 설계도 셀티 확보를 전제하지 않는다.
Muselry Supabase(`cwvylnmbsofsnqthlmwb`)를 읽기 조회했으나 대학/입시 관련 테이블 **0개**로, 재사용 대상이 아니다.

### A-4. 코드 자산 (출시본 기준)

출시 계열 `origin/codex/release-1.0.12`에는 재사용 가능한 입시 모듈이 이미 있다.

- `lib/features/internal_admissions/` — `admission_repository.dart`, `admission_pages.dart`,
  `admission_history_page.dart`, `admission_history_graphs.dart`, `admission_charts.dart`, `admission_scenario_page.dart`
- `lib/features/universities/` — `university_repository.dart`(검색·관심 CRUD), `university_mark.dart`(로고 렌더), `interested_universities_field.dart`
- `lib/features/applications/` — `application_repository.dart`, `application_editor.dart`(실제 지원)
- `lib/features/home/university_news/` — `UniversityNewsCard` + 공식성 검증 DTO(`status='verified'`, `source_url` https 강제, `timezone='Asia/Seoul'`, `scope` university/track/division, `precision` unknown/date/exact/after)
- `lib/features/home/domain/admission_day_event.dart`, `admin/admission-schedules`(WEB 관리자)

**R2.** `origin/main`의 `lib/`는 출시본보다 뒤쳐져 있다. main 테마는 `primary #FFA300`·`cardBorder #E6E9EE`,
출시본은 `primary #2563EB`·`background #F8FAFC`·`cardBorder #A6B4C7`다. 설계·구현은 **출시본 토큰 기준**으로 한다.

---

## B. 기존 기능 재사용과 부족한 기능

### B-1. 목표/관심/지원이 3중으로 분리되어 있다

| 저장소 | 의미 | 정체성 수준 | 사용처 |
|---|---|---|---|
| `student_target_universities` (status=`interested`) | 관심 대학 | 대학 UUID만. 캠퍼스·모집단위 정규 ID 없음(`intended_division`은 text) | 온보딩, MY 관심 대학·학과, 홈 대학 소식 |
| `student_applications` | 실제 지원(Decision/Outcome) | 대학 UUID + 자유문자열 전형/모집단위 | MY 실제 지원 대학(고3·N수만) |
| `internal_admissions_goals` | 내신 LAB 목표 | `catalog_id` → 환산 규칙(대학·캠퍼스·모집단위·전형 확정) | 내신 LAB 대학 분석 |

같은 "고려대 경영"을 최대 3곳에 따로 넣어야 하고, 정체성 수준이 서로 달라 자동 연결이 불가능하다.
**이것이 §4가 금지한 중복 등록 구조이며 Track C의 1순위 해결 과제다.**

### B-2. 재사용 / 확장 / 신규 판정

| 영역 | 판정 | 근거 |
|---|---|---|
| 대학 로고·공식 URL | **재사용** | 42개 Catalog + 43개 자산 + provenance |
| 대학 검색 | **확장 필요** | 현재 `ilike name`만. 학과·캠퍼스·지역·약칭 검색 불가. 별칭 20개가 **클라이언트 하드코딩** |
| 관심 대학 CRUD·RLS | **재사용** | owner-scoped RLS 검증 완료, 신규 RPC 불필요 |
| 관심 대학 상한 0–5 | **확장 필요** | 여러 학과·여러 전형 등록에는 부족(§11) |
| 실제 지원 관리 | **재사용·유지** | 고3/N수 게이트(`canManageApplications`)와 8단계 결과 상태 보존 |
| 입시 일정·D-Day 연계 | **재사용** | 매칭 규칙·revision·개인 숨김/복원 계약 완성됨. 데이터량만 부족 |
| 홈 `나의 대학 소식` 위젯 | **재사용(해제 필요)** | 출시본에도 `availability: 'release-hold'`, 기본 비표시 |
| 홈 커스터마이징 | **재사용** | `my_home_configuration`/`save_my_home_configuration`, 표시·순서 저장 |
| 공개 입결 화면 | **재사용(연결 필요)** | 화면·그래프 구현됨. 운영 RPC 미설치 |
| 대학 환산 | **기존 OFF 유지** | `admissions_analysis:false` 그대로 둔다 |
| 모집단위 master | **신규** | 테이블·RPC 0 |
| 전형 master | **신규** | 테이블·RPC 0 |
| 수능최저 구조화 | **신규** | 중앙 1건 외 없음 |
| 정시 반영 비율·환산 | **신규** | 0 |
| 수능 LAB 합격 가능 대학 조회 | **존재하지 않음** | 코드·RPC 모두 없음. §16은 신규 설계다 |

---

## C. 입시 정보 서비스 전체 구조

### C-1. 진입 위치 — 기존 탭을 바꾸지 않는다

**정정:** APP 하단 탭은 4개가 아니라 **5개(홈 / 자료 / 학습 / LAB / MY)**다(`lib/app/navigation_shell.dart`).
탭을 추가하지 않고 **LAB 탭 안의 네 번째 LAB**으로 넣는다.

```
LAB 탭
├─ 내신 LAB      /lab/school-record
├─ 수능 LAB      /lab/csat-mock
├─ 논술 LAB      /lab/essay
└─ 입시 정보     /lab/admissions          ← 신규 (내신 LAB에 종속되지 않음)
```

보조 진입 3개: 홈 `나의 입시` 위젯 → `/lab/admissions`, MY `관심 대학·학과`(`/my/aspirations`) → 같은 곳,
자료 탭의 `입시 자료`(`content_type = admissions_info`) 결과 상단 배너.
`/lab/school-record/admissions`(내신 대학 분석)는 **성적 환산 전용으로 남기고**, 입시 정보에서 "내 성적으로 보기"로 들어간다.

### C-2. 메뉴 — 4개로 고정

`나의 목표 대학` · `대학 검색` · `입시 일정` · `맞춤 입시 정보`
→ 실제로는 **입시 정보 메인 한 화면**에 `나의 목표 대학`(상단) · `다가오는 일정`(중단) · `대학 검색`(상시 노출) 세 섹션으로 통합하고,
`맞춤 입시 정보`는 독립 메뉴가 아니라 **목표 카드의 상세**로 제공한다. 메뉴 네 개를 나열하지 않는다.

### C-3. WEB 동형 구조

WEB(`legendstudy-lab`, Next.js/Cloudflare Pages)는 동일 Backend·동일 RPC를 쓴다. 기존 `src/components/my/`의
`goals.tsx`·`applications.tsx`·`dashboard.tsx`가 관심·지원을 이미 다루므로 경로만 맞춘다:
`/admissions`(메인) · `/admissions/search` · `/admissions/u/[universityId]` · `/admissions/calendar`.
플랫폼별 입시 DB를 만들지 않는다.
**R3.** 로컬 WEB 체크아웃은 `claude/admin-ux-overhaul-20261109`로, 현재 개발 branch `codex/web-lab-integration-20261221`과
다르다. WEB 현황은 이번에 코드로 확인하지 못했고 Wiki 기준이며 **NOT_VERIFIED**다.

---

## D. APP·WEB 사용자 동선

```
[홈] 나의 입시 위젯 ──┐
[MY] 관심 대학·학과 ──┼─→ (01) 입시 정보 메인
[LAB] 입시 정보 ──────┘        │
                               ├─ 목표 없음 → (06) 목표 등록 시트 ─→ (02) 검색
                               ├─ 목표 카드 탭 ─→ (04) 대학 상세 ─→ (05) 모집단위 상세
                               │                                      ├─ 수시 탭 / 정시 탭
                               │                                      ├─ 공개 입결 (기존 화면)
                               │                                      ├─ 내 성적으로 보기 → 내신/수능 LAB
                               │                                      └─ 논술 LAB (해당 대학만)
                               ├─ 일정 더보기 ─→ (07) 나의 입시 일정 ─→ D-Day 등록
                               └─ 검색 ─→ (02) 대학·학과 검색 ─→ (04)/(05)
```

핵심 원칙: **목표 등록은 어느 화면에서든 같은 시트 하나**를 쓰고, 등록 결과는 세 진입점 모두에 즉시 반영된다.
학생이 대학 홈페이지를 찾아가지 않아도 되도록, 모든 상세 화면 하단에 **공식 출처 1줄 + 입학처 바로가기**를 둔다.

---

## E. 화면별 기본 설계

요구된 15개 화면 중 자연스럽게 합칠 수 있는 것을 합쳐 **신규 8 + 기존 재사용 3**으로 줄였다.
기존 카드·목록 컴포넌트(`LsCard`, `LsListRow`, `SectionHeader`, `HomeSection`, `QuickFilterChip`)와
출시본 토큰(`primary #2563EB`, `cardBorder #A6B4C7` 1.25dp, `radiusMd 14`, `space*`)을 그대로 쓴다.
공통: 48dp 터치, 360/390dp·글자 200% 2열→1열 전환, 숫자 먼저·설명은 ⓘ 상세보기([결과 중심 UI](design-system.md#결과-중심-ui--2026-12-12-owner-결정)).

### (01) 입시 정보 메인 — `/lab/admissions`

- **목적** 내 목표 대학의 지금 확인할 것을 즉시 보여주고, 없으면 등록으로 보낸다.
- **진입** LAB 탭, 홈 위젯, MY 관심 대학.
- **표시** ① 상단 `나의 목표 대학` 가로 스크롤 카드(로고·대학명·캠퍼스·학과·관심 전형 칩 1개·다음 일정 D-n·변경 배지)
  ② `다가오는 입시 일정` 3건(공식 확정만) ③ `대학·학과 검색` 입력 + 최근 검색 칩 ④ 하단 `대입학년도` 선택 칩.
- **행동** 카드 탭→(04)/(05), `+ 목표 추가`→(06), `일정 전체`→(07), 검색→(02).
- **데이터** `student_target_universities`(확장), `universities`(확장), `admission_schedule_events`, 신규 `admission_units`.
- **상태** 목표 미등록 → 로고 3개 예시(`UniversityExamples` 재사용) + "목표 대학을 등록하면 필요한 입시 정보를 모아서 보여드려요" + 등록 버튼.
  비로그인 → 검색만 열고 등록 시 로그인 안내. 데이터 미확보 → 카드에 "입시 정보 준비 중" 라벨, 일정 섹션은 숨김이 아니라 "공식 일정 없음".
- **금지** 홈/메인에 합격선·환산점수·확률 노출.

### (02) 대학·학과 검색 — `/lab/admissions/search` (02+03 통합)

- **목적** 대학명/약칭/캠퍼스/지역/학과명/모집단위/계열 중 **무엇으로 쳐도** 찾게 한다.
- **표시** 단일 입력창 + 결과 1종 리스트. 행 = 로고 32dp · 대학명 · `캠퍼스 · 지역` · (학과로 매칭 시) `일치한 모집단위 n개`
  · 우측 관심/목표 상태 아이콘.
- **필터** 상시 노출 필터 **없음**. 결과 상단에 `대학` / `학과·모집단위` 2개 세그먼트만. 지역·계열은 결과 0건일 때만 보조 제안.
- **행동** 대학 행 → (04). 모집단위 행 → (05). 길게 눌러 즉시 목표 추가.
- **데이터** 신규 `university_search_index`(대학 + 캠퍼스 + 모집단위 + 별칭 통합 뷰). 별칭은 **DB로 이관**(현재 클라이언트 하드코딩).
- **상태** 0건 → "학과명으로도 찾을 수 있어요" + 예시 칩(경영학과·컴퓨터공학과·간호학과·영어교육과). 미확보 대학도 **검색은 되게** 하고 상세에서 범위를 밝힌다.
- **유사 모집단위** 1단계는 `aliases text[]` 수기 검수 매핑만(자유전공↔자율전공 등). 자동 유사도 매칭은 하지 않는다.

### (03) 대학 상세 — `/lab/admissions/u/:universityId` (04)

- **표시** 히어로(로고·대학명·캠퍼스 선택 칩) → `대입학년도` 선택(기본값 = 학생 예상 학년도) → 섹션:
  `모집단위`(검색 가능 목록) · `수시`(전형 유형별 모집인원 합계) · `정시`(가/나/다군 합계) ·
  `입시 일정`(공식 확정만) · `공개 입결 보기` · `모집요강·전형계획`(원문 링크 + 발표일/확인일/단계 배지) · `공식 입학처`.
- **자료 단계 배지** `시행계획` / `확정 모집요강` / `변경 공지` / `과거 입시 결과` 4종을 **색이 아니라 라벨로** 구분.
  2028 시행계획을 확정 모집요강처럼 보이게 하지 않는다.
- **상태** 해당 학년도 미공개 → "2029학년도 자료는 아직 공개되지 않았어요" + 가장 최근 공개 학년도로 전환 버튼.
  캠퍼스 미확인(가천·건국 등) → 칩 대신 `캠퍼스 미확인` 라벨, 캠퍼스별 자동 연결 금지(기존 `CAMPUS_NOT_VERIFIED` 계약 승계).
- **기존 RPC** 없음 → 신규 `admissions_university_detail(p_university_id, p_year)` 1개.

### (04) 모집단위 상세 — `/lab/admissions/u/:universityId/unit/:unitId` (05+06+07 통합)

- **탭** `수시` / `정시` / `입결`. 전형 상세를 별도 화면으로 쪼개지 않는다.
- **수시 탭** 전형 목록(학생부교과·학생부종합·논술·실기/실적·기타) → 전형 선택 시 인라인 확장:
  모집인원 · 지원 자격 · 전형 요소·반영 비율 · 학생부 반영 방법 · 면접 여부 · 논술 여부 · **수능최저** · 전형 일정 · 과거 입결 링크.
  일반전형이 기본. 지역인재·농어촌·기회균형은 접힌 `세부 전형` 안의 선택 항목
  ([2026-12-12 결정](decisions.md) 승계 — 독립 필터로 만들지 않는다).
- **정시 탭** 군(가/나/다/기타) → 모집인원 · 수능 영역별 반영 비율 · 선택과목 제한 · 가산점 · 영어/한국사 반영 방식 · 대학별 환산 기준 · 과거 입결.
- **입결 탭** 기존 `admission_history_page`를 그대로 띄운다. 학년도→모집시기→전형 유형→세부 전형→모집단위 흐름 유지,
  5/9등급 배지는 comparison contract가 있을 때만.
- **모집 구조** `unit_kind`로 `학과` / `학부` / `자유전공` / `통합모집` / `전공선택형`을 구분해 표시하고,
  학과명과 모집단위가 다르면 `학과명(모집단위: …)`로 함께 보여준다.
- **상태** 미확보 항목은 공란이 아니라 `자료 미확보` 라벨 + 원문 링크. **0과 미확보를 구분**한다.
- **하단 고정** `목표에 추가` / `관심 전형 설정` / (해당 시) `논술 LAB에서 준비하기`.

### (05) 목표 대학 등록·편집 시트 — 공통 컴포넌트 (09+10+11 통합)

- 1단계 대학 → 2단계 캠퍼스(복수 시) → 3단계 모집단위(**건너뛰기 가능**) → 4단계 목표 대입학년도(기본값 자동) → 5단계 관심 전형(복수 선택, 생략 가능).
- 동일 대학에서 **여러 학과** 등록 허용, 한 학과에서 **여러 전형** 허용. 상한은 §10 Owner 결정 대상.
- 목록 편집은 (01) 상단 섹션에서 길게 눌러 순서 변경 / 스와이프 삭제. 별도 "목록 화면"을 만들지 않는다.
- **기존 데이터 승계**: 기존 관심 대학 665행은 `캠퍼스 미지정 · 모집단위 미지정` 목표로 그대로 보인다. 재입력을 요구하지 않는다.

### (06) 나의 입시 일정 — `/lab/admissions/calendar` (12)

- 목표 대학·관심 전형에 해당하는 공식 일정만 모아 시간순. 유형: 원서접수·서류제출·면접·논술·실기·최초합격·충원합격·등록.
- 행 우측 토글로 **개인 D-Day에 추가/해제**(기존 `my_admission_day_event_action` 재사용). 중복 등록하지 않아도 되게 한다.
- 기존 개인 D-Day 171행은 그대로 보존하고 섞지 않는다(`출처: 공식` / `출처: 내가 추가` 라벨 분리).
- 알림은 기존 사용자 설정을 그대로 따르고 새 채널을 만들지 않는다.
- **상태** 공식 일정 0건 → "아직 공식 일정이 공개되지 않았어요" + 입학처 링크. PENDING 검수 건은 표시하지 않는다.

### (07) 홈 `나의 입시` 위젯 (14)

- 기존 `university_news` 카드(`availability:'release-hold'`, 기본 비표시)를 **명칭 `나의 입시`로 바꿔 해제**한다. 신규 카드를 추가하지 않는다. 출시본 Registry는 `dday·study_summary·school_meals·materials_search·recent_documents·recent_updates` 6종 기본 표시 + `school_ranking·essay_lab·university_news·csat_lab` 기본 비표시이며, 12/23 후보에 `school_grades`가 기본 숨김으로 더해졌다.
- 2행 고정: ① 대표 목표 1개(로고·대학명·학과명) ② 가장 가까운 공식 일정 `D-n` + 변경 있으면 점 배지 1개.
- 목표 없음 → "목표 대학을 등록해 보세요" 1줄 + 버튼. 기본 비표시 유지, 사용자가 켜고 순서를 정한다.
- Track A가 2026-12-23 후보 `90d59c9c`에 추가한 홈 카드 `school_grades`([나의 내신](task04-home-university-news-20261111.md#나의-내신-20261223), 기본 숨김)와 **아이콘·제목·데이터 의존성이 겹치지 않게** 한다. `school_grades`는 내신 누적·학기 변화(성적), `university_news`는 공식 일정·변경(일정)만 다룬다. 두 카드가 같은 Registry에 공존하므로 기본 표시·순서 기본값도 서로 충돌시키지 않는다.

### (08) 성적 연계 — 화면을 만들지 않는다 (13)

내신: (04) 하단 `내 성적으로 보기` → 기존 `/lab/school-record/admissions`. 환산 capability가 OFF이면 버튼 자체를 숨긴다.
수능: `수능최저 확인` → 기존 수능 LAB 성적으로 이동. 충족 여부는 §F-2 조건을 모두 만족할 때만 표시.
논술: 해당 대학이 `essay_exams`에 활성으로 있을 때만 `논술 LAB` 버튼. 논술 LAB의 구조·결제 정책은 건드리지 않는다.

### (09) 기존 재사용 화면

`admission_history_page`(공개 입결) · `/my/aspirations`(관심 대학·학과) · 홈 커스터마이징 설정 — 신규 제작 없음.

---

## F. 맞춤 정보 생성 규칙 (생성형 AI 불필요)

### F-1. 우선순위 규칙 — 결정론적

목표 대학별 카드에 띄울 항목을 아래 순서로 **규칙만으로** 고른다.

1. 14일 이내 공식 일정(원서접수 > 고사 > 발표 > 등록)
2. 최근 30일 내 `admission_schedule_revisions` 변경 또는 모집요강 revision 변경
3. 관심 전형의 수능최저 조건(충족 판정 아님, 조건 표시)
4. 직전 학년도 공개 입결 중 `recruitment_places`·`competition_ratio`
5. 아직 미확보인 핵심 항목 안내 + 입학처 링크

LLM은 쓰지 않는다. 규칙 revision을 카드에 숨겨 기록해 재현 가능하게 한다.

### F-2. 금지 계약 (기존 gate 승계)

- 수능최저 충족 여부는 **공식 전형 규칙 + 학생 성적이 모두 확보**된 경우에만. 모의고사 기반이면 `모의고사 기준` 라벨 필수.
- 표준점수·백분위가 없으면 수능 환산점수를 만들지 않는다.
- 과거 입결을 미래 합격 기준·안정/적정/소신·확률로 변환하지 않는다. **신규 합격 확률 엔진을 만들지 않는다.**
- 5등급제와 9등급제를 단순 수치로 비교하지 않는다. `comparison_contract`가 있을 때만 비교 UI를 연다.
- 대학별 환산 기준이 검증되지 않았으면 환산 결과를 표시하지 않는다. 운영 환산 capability는 **OFF 유지**.
- 평균등급·50%컷·70%컷·90%컷·최저등급·환산점수·표준점수·백분위를 같은 입결로 합치지 않는다.
- 미확보와 0을 구분한다. AI가 생성한 입시 수치를 실제 데이터로 저장하지 않는다.

---

## G. 데이터 구조 — 기존 구조 확장 제안 (DDL 실행 아님)

기존 구조로 지원되는 것은 그대로 쓴다. **부족한 것만** 아래에 적는다. 운영 적용은 Owner가 exact SQL로 별도 실행한다.

### G-1. 기존 테이블 확장

```
universities                 + short_name text, region text, aliases text[],
                               homepage_url text, admissions_url text, logo_key text
                               -- 클라이언트 하드코딩 별칭 20개를 aliases로 이관
student_target_universities  + campus text NULL, unit_id uuid NULL REFERENCES admission_units(id)
                               -- 기존 665행은 두 컬럼 NULL로 그대로 유효
```

`intended_division`(text)은 **삭제하지 않고 보존**한다. `unit_id`가 채워지면 표시 우선순위만 바뀐다.

### G-2. 신규 테이블 (현재 0개이므로 신설 불가피)

| 테이블 | 키 | 비고 |
|---|---|---|
| `university_campuses` | university_id, campus_code, name, region, is_verified | 가천·건국 등 미확인 캠퍼스는 `is_verified=false`로 남기고 추정하지 않는다 |
| `admission_units` | university_id, campus_code, admission_year, unit_code, name, unit_kind, field, aliases[], source_id, revision | 2028 자료의 875개 (대학,모집단위) 쌍이 1차 seed |
| `admission_tracks` | unit_id, phase(수시/정시), group_code(가/나/다), selection_type, track_name, applicant_scope(일반/농어촌/기회균형/지역인재), revision | 일반/특별전형 분리는 기존 계약 승계 |
| `admission_track_requirements` | track_id, quota, eligibility, components jsonb, csat_minimum jsonb, interview, essay, revision | 반영 비율·수능최저 |
| `admission_outcomes` | route_id, admission_year, metric_key, value, value_status, unit, population, comparison_contract, locator, source_id | `official_outcomes.json` 13,551 지표의 반입 대상. **스키마를 JSON과 1:1로 맞춘다** |
| `admission_sources` | url, title, sha256, stage(plan/final/correction), published_on, checked_on, pages, archived_relative | 이미 `rule_catalog.metadata.source`에 있는 모양 승격 |
| `student_target_tracks` | target_id, track_id | 한 학과의 복수 관심 전형 |

`admission_schedule_events`·`admission_schedule_revisions`·`application_schedule_links`는 **그대로 쓴다**.
일정용 신규 테이블을 만들지 않는다.

### G-3. 학년도별 변경 이력

학과 개편·명칭 변경·통합/분리·전형명 변경·모집인원 변경은 **덮어쓰지 않는다.**
`admission_units`에 `previous_unit_id`, `succession_kind(rename/merge/split/new/closed)`를 두고
학년도별 행을 따로 유지한다. 과거 학년도 행을 UPDATE 하지 않는다(append + revision).

### G-4. 품질 관리 필드

`admission_sources`에 공식 출처·문서명·대입학년도·자료 발표일·최종 확인일·자료 유형·검증 상태·변경 이력을 모두 둔다.
`verification_status`는 기존 `DRAFT / PENDING / VERIFIED / WITHDRAWN` 어휘를 그대로 쓴다.
추출 상태는 기존 `EXTRACTED_SOURCE_CELL_MATCHED` / `INSTITUTION_SUBMITTED_AGGREGATE_SOURCE_CELL_MATCHED`를 승계한다.

### G-5. 보존 검토 7항 (AGENTS 선행 요건)

1. **시점 분리** — 원 발표일(`published_on`), 자료 기준일(`data_as_of`), 수집일(`collected_on`), 최종 확인일(`checked_on`), 입학연도(`admission_year`)를 각각 보존한다. 하나로 합치지 않는다.
2. **원본 재현** — `sha256` + `locator`(page/table/row/column) + `archived_relative`로 원문 셀까지 되짚는다. 기존 외부 SHA archive를 재사용하고 원문을 서비스 DB에 복제하지 않는다.
3. **UPDATE로 history 소실 금지** — 모든 공식 자료 정정은 append + `revision` + `supersedes`. 전형명이 같아도 캠퍼스·학년도·모집단위 적용범위가 다르면 별도 규칙으로 본다.
4. **동일 identity** — `auth.users` / 기존 `universities.id` / 기존 `student_target_universities.id`를 그대로 쓴다. 신규 사용자 식별체계를 만들지 않는다.
5. **Learning / Decision / Outcome 분리** — 관심 대학(개인 선호)·실제 지원(Decision)·공개 입결(기관 공표 사실)을 섞지 않는다. 공개 입결은 합격자 개인 레코드가 아니다.
6. **목적·권한·retention** — 공개 사실(원문 권리·재배포 제한)과 개인 삭제 범위를 분리한다. 공개 입결은 탈퇴로 삭제되지 않고, 개인 목표·D-Day·지원 기록은 기존 lifecycle lock과 탈퇴 cascade를 따른다. 원문 PDF의 공개 재배포 허가는 없다.
7. **파생값 구분** — 맞춤 카드 우선순위, D-n, 경쟁률 그래프, 환산 점수, 입결 비교는 모두 derived다. 입력 revision·source·rule revision을 함께 보존하고 raw fact로 저장하지 않는다.

**실제 학생 자료의 신규 수집을 승인하거나 추가하지 않는다.**

---

## H. 데이터 확보·갱신·검증 전략

### H-1. 공식 출처별 실제 가능성 (2026-12-12 조사 승계)

| 출처 | 실제 상태 | 이용 판정 |
|---|---|---|
| 대학 공식 입학처 | PDF/HTML. 42개 대학 URL 확보 | **1순위**. 확정 모집요강·정정공고의 유일한 원천 |
| 대입정보포털 어디가 | PDF 4개 4,075쪽 확보. 대학 작성 시행계획 배포 | **2순위**. 2028 시행계획·모집인원의 실제 소스 |
| 한국대학교육협의회 | 기본사항 PDF/HWP 확보 | 공통 규칙·일정 프레임 |
| 대학알리미 | `PAGE_VERIFIED_DATA_NOT_ACQUIRED` | 경쟁률 보조. 실제 데이터 미확보 |
| 시도교육청 진학지원센터 | 부산 2종 확보, 일부 미확인 | 보조 대조용 |
| 경기도 194대학 검색기 | **상업적 이용·변형 불허 확인** | 발견 경로로만. 수집 금지 |
| 서울 원기관 / EBSi | WAF, 우회하지 않음 | 사용하지 않음 |
| 인증 API (XLS/CSV) | 호출 **0**. 가이드 확인과 데이터 확보는 별개 | 전제하지 않는다 |

**권한이 없거나 수집이 불가능한 경로를 전제로 계획을 세우지 않는다.** 이번 단계에서 대규모 수집은 실행하지 않는다.

### H-2. 구축 우선순위

| 단계 | 내용 | 기존 확보 |
|---|---|---|
| 1 | 전국 대학·캠퍼스 기본 정보 + 검색 | 대학 138행 있음. **캠퍼스·지역·약칭 0** |
| 2 | 모집단위 | 10개 대학 875쌍(2028) |
| 3 | 대입학년도별 모집계획·모집인원 | 4,204값 / 10개 대학 |
| 4 | 수시·정시 전형 정보 | 거의 0 |
| 5 | 지원 조건 | 0 |
| 6 | 수능최저·반영 방법 | 중앙 1건 |
| 7 | 과거 입시 결과 | **13,551지표 / 4개 대학** (최대 자산) |
| 8 | 입시 일정 | 15건 / 9개 대학 |
| 9 | 대학별 환산 기준 | 7 scope / 5개 대학, **OFF 유지** |

검색(1단계)은 특정 대학에 편중되지 않게 **전국 전수**로 먼저 채우고, 상세(3–8단계)만 수요 기반으로 보강한다.
수요 신호는 기존 `analytics_university_usage` RPC와 `student_target_universities` 집계를 쓰고 새 telemetry를 만들지 않는다.

### H-3. 갱신 구조

- 기존 `ingestion_ops`(config/runs/observations/changes 1,748행) Worker 패턴을 재사용한다. 신규 운영 인프라를 만들지 않는다.
- 주기: 원문 URL의 `sha256` 변경 감지 → `admission_sources`에 새 revision append → 영향 받는 `admission_units`/`tracks`를 `needs_review`로 표시 → **관리자는 예외만 확인**.
- 전수 수기 입력 구조를 만들지 않는다. 기존 WEB 관리자 `/admin/admission-schedules/`에 `/admin/admissions/sources`·`/admin/admissions/review`를 같은 AdminSurface로 덧붙인다.
- 자동 확정 금지 영역: 전형 요소·반영 비율·수능최저·환산식은 수집은 자동, **공개는 검수 후**.

---

## I. 기존 Backend 활용과 확장 범위

| 구분 | 내용 |
|---|---|
| 그대로 사용 | `universities` 검색 RLS, `student_target_universities` owner RLS, `my_application*`, `my_admission_day_event*`, `my_home_configuration`/`save_my_home_configuration`, `admin_admission_schedule*`, `internal_admissions_catalog`, lifecycle lock / 탈퇴 cascade |
| 신규 RPC (제안 4개) | `admissions_search(p_query, p_kind, p_limit)` · `admissions_university_detail(p_university_id, p_year)` · `admissions_unit_detail(p_unit_id)` · `admissions_my_overview()` — 모두 read-only, 공개 사실만 반환, 개인 성적 비전달 |
| 기존 RPC 설치 필요 | `internal_admissions_analyze`(공개 입결 `public_history` v2). 운영 미설치. **설치해야 입결 화면이 동작한다** |
| 응답 크기 | 기존 compact DTO v2 계약 승계(서울 응답 3,143,134 → 545,122 bytes). 전 대학 무제한 응답을 허용하지 않는다 |
| 변경 금지 | 논술 LAB RPC·결제·환산 Gateway(503 FEATURE_DISABLED 유지)·기존 bucket/권한 |

---

## J. 초기 출시 범위와 우선순위

전 대학 환산·합격 예측 완성을 기다리지 않는다. **데이터가 적어도 쓸모 있는 순서**로 쪼갠다.

| 릴리스 | 범위 | 선행 조건 |
|---|---|---|
| **C1 — 찾기** | 전국 대학·캠퍼스·학과 검색 (02), 대학 상세 기본 정보 + 공식 입학처 링크 (03), 목표 등록 시트 (05), 입시 정보 메인 (01) | `universities` 확장 + `university_campuses` + `admission_units` 1단계, 신규 RPC 2개 |
| **C2 — 내 일정** | 나의 입시 일정 (06), 홈 `나의 입시` 위젯 해제 (07), D-Day 연계 | 일정 데이터 확대(현재 9개 대학 → 목표 대학 상위 N), 기존 매칭 규칙 그대로 |
| **C3 — 전형 상세** | 모집단위 상세 수시/정시 탭 (04), 모집인원·전형 요소 | `admission_tracks`·`requirements` + 4,204값 반입 |
| **C4 — 입결** | 공개 입결 연결 (기존 화면) | `internal_admissions_analyze` 운영 설치 + 13,551지표 반입 |
| **C5 — 성적 연계** | 내신/수능/논술 LAB 왕복 (08) | 각 LAB capability가 ON일 때만 버튼 노출 |

C1만으로도 "전국 대학을 학과명으로 찾고 목표를 등록한다"가 성립한다. C4 이전에도 서비스는 출시 가능하다.

**수익화:** 이번 단계에서 신규 결제·구독·유료화를 확정하지 않는다. 기존 무료 학습·성적 관리 정책을 유지하고,
[12/12 사용자 확보 우선·통합 프리미엄](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)의
신규 구독 HOLD를 그대로 둔다. 기본 대학 검색·공식 입시 정보는 무료 영역으로 설계하고,
향후 고급 분석(환산·비교·시뮬레이션)과의 경계만 구조로 분리해 둔다.

**Track A/B 보존:** 이번 작업에서 Track A(홈 내신 커스터마이징, 3개년 다운로드) / Track B(2000년 이후 자동채점) 브랜치와 코드를 변경하지 않았다.
내신 LAB v6를 재개하지 않았고, 학교별 기출·AI 응용 문제의 비공개 정책을 유지한다.

---

## K. Owner 결정이 필요한 사항

1. **데이터 기준 branch 확정 (R1, 최우선).** `institutional_quotas_2028.json`(4,204값)이 `origin/codex/app94-exam-backend`와 `origin/codex/internal-lab-phase1-20261212`에만 있다. 어느 branch를 입시 데이터의 기준으로 삼고 보존할지. branch 정리 시 유실 위험.
2. **`internal_admissions_analyze` 운영 설치 여부.** 설치 없이는 13,551지표가 서비스에서 보이지 않는다. 설치 범위(읽기 전용·공개 사실만)와 시점.
3. **진입 위치 승인.** LAB 탭 4번째 LAB(`/lab/admissions`)로 확정할지, 아니면 MY 하위로 둘지.
4. **목표 대학 상한.** 현재 관심 대학 0–5. 복수 학과·복수 전형을 허용하면 상한을 대학 기준 N개 / 목표 행 기준 M개 중 무엇으로 셀지.
5. **관심 대학과 목표 대학의 통합 여부.** `student_target_universities` 하나로 합칠지(권장), 관심/목표를 status로 계속 나눌지. 기존 665행 표시 방식에 영향.
6. **홈 `나의 대학 소식` → `나의 입시` 명칭 변경과 release-hold 해제.** 기본 표시는 OFF 유지 전제.
7. **일정 데이터 확대 범위.** 현재 9개 대학 15건. 목표 대학 상위 몇 개까지 공식 일정을 확보할지.
8. **캠퍼스 정체성 7건 확정** ([보류7](university-catalog-closure-20261112.md)): 국립강릉원주·국립경국·건국(글로컬) 등. 캠퍼스 분리 없이는 가천·건국 입결이 계속 `캠퍼스 미확인`으로 남는다.
9. **전문대학 포함 여부.** §21의 "전국 대학"에 전문대학을 넣을지. 포함 시 출처·모집 구조가 달라진다.
10. **별칭 DB 이관 승인.** 클라이언트 하드코딩 20개 별칭을 `universities.aliases`로 옮기는 변경.

---

## 기존 기능과 신규 기능의 경계

| 보존 (변경 0) | 신규 (Track C) |
|---|---|
| 하단 5탭 구조, 홈 기본 카드 6종, 홈 커스터마이징 계약 | LAB 탭 4번째 항목 `입시 정보` |
| 관심 대학 665행, 실제 지원 19행, 개인 D-Day 171행 | 캠퍼스·모집단위 정규 식별, 복수 관심 전형 |
| 논술 LAB 서비스 구조·결제 정책·26개 대학 478 시험 | 입시 정보 → 논술 LAB 단방향 링크 |
| 내신 LAB 성적·목표(`grades/targets` ON), 환산 OFF | 공개 입시 정보 영역(성적과 독립) |
| 수능 LAB 성적 기록·직접 입력 | 수능최저 조건 표시(충족 판정은 조건부) |
| D-Day 매칭 규칙·revision·숨김/복원 | 목표 기반 일정 자동 수집 범위 확대 |
| 공개 입결 화면·그래프·비교 gate | 운영 RPC 연결과 데이터 반입 |
| 기존 로고 42개·provenance·42개 Catalog | 전국 대학으로의 로고·메타 확장 |

기존 기능을 삭제하거나 신규 서비스로 대체하지 않는다. 사용자 설정과 기존 데이터를 보존한다.
동일한 대학 정보가 여러 화면에 필요하면 같은 데이터 소스를 쓴다.

---

## 다음 단계

ChatGPT 설계 검토·디자인 목업 → Claude/Codex 교차 검토 1회 → Owner 최종 확정 → Codex 구현·데이터 구축.
불필요한 반복 리뷰는 하지 않는다. 이 문서는 확정 전까지 DRAFT다.

## 이번 작업에서 하지 않은 것

실제 APP/WEB 기능 구현 0 · 운영 DB 변경 0 (조회만) · 신규 RPC 배포 0 · 대규모 데이터 수집 0 ·
유료 AI 호출 0 · 신규 결제/구독 개발 0 · 운영 배포 0 · Track A/B 브랜치 변경 0.
WEB 코드 현황은 로컬 체크아웃이 구버전이어서 **NOT_VERIFIED**다.
