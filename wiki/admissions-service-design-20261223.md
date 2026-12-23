# 입시 LAB 서비스 기본 설계 (TRACK C) — DRAFT

**상태: DRAFT / 기본 설계 확정 준비. 구현·운영 DB 변경·RPC 배포·데이터 수집 실행 0.**
작성 2026-12-23, **개정 2026-12-23 (Owner 검토 지시 반영)**. Claude — UI/UX·서비스 설계.
기준 Wiki `origin/main` a7f9678e, 운영 DB `stlhijzpjfgwwdgunlsd`,
출시 APP93 `74326bb05827236dccef02a7870cc5c83e068608`, 미출시 후보 1.0.12(94) `d20d06ea`, 차기 후보 `90d59c9c`.

개정 내용: 서비스 명칭 **입시 LAB** 확정, 핵심 메뉴 3개, 관심/목표/실제 지원 **3구분 유지**(물리 통합 보류),
기존 자산 보존 단계 **C0** 신설, 공개 입결을 **환산 엔진과 분리**, §K 10건에 Claude 권장안 추가, 와이어프레임·화면별 정보 구조 추가.
기존 조사·설계 결과는 유지하며 전면 재설계하지 않는다. 신규 8화면 + 기존 3화면 재사용 방향 유지.

**목업 검토 결과(2026-12-23):** ChatGPT 목업 A01~A15·W01~W09와 HTML 프로토타입을 실제 렌더링해 확인한
Claude UI/UX 검토는 [입시 LAB 목업 검토](admissions-mockup-review-claude-20261223.md)에 있다.
APP 조건부 확정 가능·WEB 재설계 필요. 설계 변경은 이 문서에서만 하고, 검토 결과는 그 문서에 둔다.

기존 [내신 LAB](internal-lab-phase0-20261212.md)·[2028 설계](internal-lab-2028-design.md)·[UI 명세](internal-lab-ui-spec.md)·
[데이터 사전](internal-lab-data-dictionary.md)·[API](internal-lab-api-spec.md)·[장기 데이터 전략](longitudinal-learning-admissions-data-strategy.md)·
[대학 Catalog 마감](university-catalog-closure-20261112.md)·[D-Day 구현](admissions-dday-implementation-20261120.md)·
[홈·대학 소식](task04-home-university-news-20261111.md)·[WEB 대학 관리](my-college-management-20261026.md)를 계승한다.
경쟁 상태 문서를 만들지 않으며, 기존 결정과 충돌하는 내용은 §K GAP으로 분리했다.

---

## A. 기존 입시 데이터 및 개발 자산 현황 (실측)

### A-1. 운영 DB 실측 — 2026-12-23 조회

| 자산 | 실제 값 | 비고 |
|---|---|---|
| `universities` | **138행 / 활성 135** | 컬럼은 `id, slug, name, is_active, created_at, updated_at` **뿐**. 캠퍼스·지역·약칭·별칭·로고·입학처 URL **없음** |
| `student_target_universities` | **665행 / 398 사용자** | 관심 대학. 전 행 `status='interested'`이나 CHECK는 **`interested / considering / planned` 3값을 이미 허용**. `source` CHECK는 `onboarding / my / essay_lab`. **`UNIQUE NULLS NOT DISTINCT (user_id, university_id, admission_year)`** |
| `student_applications` | **19행 / 9 사용자** | 실제 지원. 전형·모집단위는 자유문자열. 8단계 결과 상태 보유 |
| `admission_schedule_events` | **15행 / 공개 10 / 9개 대학** | 2027학년도 논술·최초발표만. VERIFIED 10(공개)·PENDING 5(비공개). `event_type` CHECK = `ESSAY/INTERVIEW/PRACTICAL/STAGE_RESULT/INITIAL_RESULT/REGISTRATION_DEADLINE/OTHER`, `title` ≤ **15자** |
| `application_schedule_links` | 17행 | 지원↔공식 일정 연결 |
| `student_schedule_preferences` | 17행 | 개인 숨김/복원 |
| `day_targets` | 171행 | 개인 D-Day |
| `internal_admissions_rule_catalog` | **7행 / 5개 대학** | 가천×2·건국GLOCAL·단국죽전·연세서울·연세미래·중앙서울. 캠퍼스는 `metadata.campus` |
| `internal_admissions_goals` | **7행** | 내신 LAB 목표. `catalog_id` → 규칙, **`target_university_id` → `student_target_universities(id)` ON DELETE SET NULL**(연결 구조가 이미 있다) |
| `essay_exams` | 478행 / **26개 대학** / 활성 21 | 논술 LAB |
| `grade_cutoff_references` | 3,486행 | 수능·모의고사 등급컷(입결 아님) |
| **모집단위 master** | **없음** | 테이블 0 |
| **공개 입결 테이블** | **없음** | 테이블 0 |
| **모집인원 테이블** | **없음** | 테이블 0 |

`internal_lab_capabilities()` = `{grades:true, targets:true, admissions_analysis:false, school_exams:false,
ai_generation:false, peer_comparison:false, personal_insights:false, revision:"20261212.1"}`.
**`internal_admissions_analyze` RPC는 운영에 설치되어 있지 않다.** 설치된 입시 RPC는 `internal_admissions_catalog`,
`internal_admissions_goal_*`, `internal_admissions_scenario_*`, `my_admission_day_event*`, `my_application*`,
`admin_admission_schedule*`뿐이다. 이 상태를 **그대로 유지**한다(§7, §I).

### A-2. 보존 대상 데이터 자산 — Git commit 확정

**기준 commit `e782a722` (`feat(internal-lab): expand verified rules outcomes and admission calendar`, 2026-12-12).**
확인 결과 e782a722는 `d1887f22`의 후손이며, **입시 자산 12파일 전부를 담은 유일한 완전 superset**이다.
출시 계열로 이어진 `01d0c0dd`는 같은 `data/internal_admissions/`에서 **3파일만 남기고 9파일을 떨어뜨렸다.**

| 파일 | e782a722 크기 | 실측 내용 | 01d0c0dd | origin/main |
|---|---|---|---|---|
| `data/internal_admissions/official_outcomes.json` | 28,460,887 B | **13,551 지표 / 2,668 routes**. reported 12,138 · not_disclosed 1,317 · unparsed 96. 2023–2026 | 동일 | **없음** |
| `data/internal_admissions/institutional_quotas_2028.json` | 5,076,972 B | **4,204값 / 10개 대학 / 875 (대학,모집단위) 쌍 / route_keys 4,144 / 농어촌 695**. metric은 `planned_recruitment_places` 단일 | **없음** | **없음** |
| `data/internal_admissions/public_data_counts.json` | 4,198 B | **정량 검증 기록(canonical)**. 대학·캠퍼스별 route/metric/unit 수, 2028 집계, service binding 집계 | **없음** | **없음** |
| `data/internal_admissions/track_a_catalog.json` | 10,935 B | **환산 기준 catalog 7 scope / 5개 대학**. 운영 `internal_admissions_rule_catalog` 7행의 원천 | 동일 | **없음** |
| `data/internal_admissions/sources.json` | 56,960 B | 공식 출처 16 + 첨부 10. 8개 대학 × 2027/2028, 요청 필드 **160칸 중 34칸 typed / 126 NULL**. 첨부 `publication_allowed` 전부 false | **없음** | **없음** |
| `data/internal_admissions/verified_expansion_evidence.json` | 14,681 B | 확장분 원본 URL·SHA256·bytes·archive 경로·취득 상태 | **없음** | **없음** |
| `data/internal_admissions/public_institution_survey.json` | 26,519 B | 기관별 메타데이터·첨부 URL·SHA·이용 제한 | **없음** | **없음** |
| `data/internal_admissions/institutional_adiga_sources.json` | 4,844 B | 어디가 종합 원본 manifest | **없음** | **없음** |
| `data/internal_admissions/public_data_mapping.json` | 1,942 B | **스키마 매핑** — 대학ID·캠퍼스·전형/공식통계 논리 계약 ↔ 구조화 artifact | **없음** | **없음** |
| `data/internal_admissions/validation.json` | 698 B | 검증 결과 | **없음** | **없음** |
| `data/internal_admissions/korea_2027_example.json` | 548 B | 고려 2027 p13 공식 산술 예제 | **없음** | **없음** |
| `data/internal_admissions/konkuk_glocal_2028_evidence.json` | 1,932 B | 건국 GLOCAL 원문 URL/hash/페이지 | 동일 | **있음(유일)** |

`official_outcomes.json`의 입결 identity 실측(= `public_data_counts.json`과 일치):

| 대학·캠퍼스 | 입학연도 | 모집단위 수 | 전형명 수 | routes | 지표 | 숫자 |
|---|---|---|---|---|---|---|
| 가천대학교 · **캠퍼스 null** | 2023–2025 | 73 | 16 | 969 | 4,401 | 4,298 |
| 연세대학교 · 서울 | 2023–2025 | 141 | 13 | 725 | 3,788 | 2,980 |
| 단국대학교 · 죽전 | 2023–2025 | 52 | 23 | 648 | 3,522 | 3,128 |
| 연세대학교 · 미래 | 2023–2025 | 16 | 21 | 227 | 1,246 | 1,170 |
| 건국대학교 · GLOCAL | 2024–2026 | 33 | 2 | 99 | 594 | 562 |
| **합계** | | **315** | | **2,668** | **13,551** | **12,138** |

농어촌 1,741지표 / 369 routes. `selection_phase_verified: false`, `comparison_enabled: false`, 2028 실제 입결 **0건**.

### A-3. 보존 대상 도구·스키마·검증 기록 — 같은 commit

| 경로 | e782a722 | origin/main | 내용 |
|---|---|---|---|
| `tool/internal_admissions/` | **28 파일** | **0** | 수집·추출·환산·검증 도구 일체 |
| └ `README.md` (24,977 B) | | | **오프라인 재현 절차·보존 검토 7항·출처 결과·남은 작업**. 34/160 필드 근거 기록 |
| └ `calculator.py`·`rule_v2.py`(33,350 B)·`rules_2028.py`·`adapter.py`·`service.py` | | | Decimal allowlist DSL 환산 엔진. 확률 출력 없음, 실행 가능 문자열 없음 |
| └ `acquire.py`·`official_data.py`·`build_public_data.py` | | | 검수된 공식 URL만 읽는 제한적 수집기. 재귀 크롤링 없음 |
| └ `import_institutional_quotas.py`·`import_kku_outcomes.py`·`candidate_gachon.py` | | | 모집인원·입결 구조화 추출기 |
| └ `calendar_import.py`·`calendar_build_interest.py`·`calendar_test.py` | | | **입시 일정 구조화·관심 연결 도구** |
| └ `http_gateway.py` | | | 환산 HTTP listener (503 FEATURE_DISABLED 기본) |
| └ `test_*.py` 9종 | | | 합성 엔진·수집 안전·공식 예제·확장·gateway·service 검증 |
| └ `track_a_validation.json`·`validation_v2.json`·`response_sample.json` | | | 검증 fixture·응답 표본 |
| `supabase/candidates/internal_admissions_phase1/` | **7 파일** | **0** | `candidate.sql`·`catalog_seed.sql`·`scenario.sql`·`fixture.sql`·`test_isolated.py`·`test-result.json` |
| `supabase/candidates/internal_admissions_calendar_20261212/` | **9 파일** | **0** | 일정 설치 패키지: `interest-install / enable / off / preflight / connect-lab.sql` + `interest-manifest.json`(파일별 SHA256, `status: CANDIDATE_OFF_NOT_DEPLOYED`) + `reviewed-events.json` + `test-result.json` |

원문 PDF/HTML 아카이브는 Downloads 경로 `official-source-expansion-20261212.tar.gz`에 보존돼 있고 repo에 없다.
**공개 재배포 허가가 아니다**(`publication_allowed: false` 10건).

### A-4. 자산 보존 방안 — C0 (Codex 실행 대상)

**전체 branch 병합 금지.** 아래 **경로만 선별**해 공식 관리 대상으로 편입한다.

```
# 편입 대상 경로 (e782a722 기준, 전부 데이터·도구·후보 SQL이며 제품 코드 아님)
data/internal_admissions/          12 파일  (33.6 MB, official_outcomes.json 28.4 MB 포함)
tool/internal_admissions/          28 파일
supabase/candidates/internal_admissions_phase1/              7 파일
supabase/candidates/internal_admissions_calendar_20261212/   9 파일
```

제안 방식 — Codex가 집행한다.

1. `git checkout e782a722 -- <위 4개 경로>` 로 **경로 한정 편입**. branch 병합·cherry-pick 전체 적용을 하지 않는다. 제품 `lib/`·`android/`·`ios/`·운영 SQL은 **건드리지 않는다**.
2. 편입 전후로 각 파일의 `sha256`을 기록하고 `public_data_counts.json`의 집계(13,551 / 2,668 / 4,204 / 875 / 7 scope)를 **재계수해 일치 확인**한다. 수치가 다르면 중단한다.
3. 28.4 MB 단일 파일의 저장 방식(Git LFS 여부, 또는 Storage 이관 후 repo에는 manifest만)은 Codex가 저장소 영향 확인 후 제안한다. 이번 설계에서 확정하지 않는다.
4. 편입 후 `origin/codex/app94-exam-backend`·`origin/codex/internal-lab-phase1-20261212` 를 **정리 대상에서 제외**하거나, 편입 검증 PASS를 확인한 뒤에만 정리한다.
5. 운영 DB 반입은 C0에 포함하지 않는다. C0는 **repo 보존까지**다.

**R1(해소 조건).** 위 1–2가 끝나기 전에는 입시 데이터가 작업 branch 2개에만 존재한다. C0는 다른 모든 단계의 선행 조건이다.

### A-5. 셀티(CELTY)

[2026-12-12 Owner 결정](internal-lab-phase0-20261212.md)에 따라 **셀티 조사·복구 HOLD, AWS 재가동 금지**다.
Muselry Supabase(`cwvylnmbsofsnqthlmwb`)를 조회했으나 대학/입시 테이블 **0개**로 재사용 대상이 아니다.

### A-6. 코드 자산 (출시본 기준)

출시 계열 `origin/codex/release-1.0.12`에 재사용 가능한 모듈이 이미 있다.

- `lib/features/internal_admissions/` — `admission_repository.dart`, `admission_pages.dart`, `admission_history_page.dart`, `admission_history_graphs.dart`, `admission_charts.dart`, `admission_scenario_page.dart`
- `lib/features/universities/` — `university_repository.dart`(검색·관심 CRUD), `university_mark.dart`(로고), `interested_universities_field.dart`
- `lib/features/applications/` — `application_repository.dart`, `application_editor.dart`
- `lib/features/home/university_news/` — `UniversityNewsCard` + 공식성 검증 DTO
- `lib/features/home/domain/admission_day_event.dart`, WEB `admin/admission-schedules`

**중요:** 공개 입결 화면은 **compact DTO v2/v3**(`routes`/`sources`/`metric_units`/`metric_rows`/`comparison_contracts`)를
`expandAdmissionHistory()`가 펼쳐 렌더한다. 즉 **UI는 데이터 공급 경로와 이미 분리돼 있다.** §I의 분리 설계가 가능한 근거다.

**R2.** `origin/main`의 `lib/`는 출시본보다 뒤쳐져 있다. main 테마는 `primary #FFA300`, 출시본은
`primary #2563EB` · `background #F8FAFC` · `cardBorder #A6B4C7`다. 설계·구현은 **출시본 토큰 기준**이다.

---

## B. 기존 기능 재사용과 부족한 기능

### B-1. 관심 / 목표 / 실제 지원 — 세 의미를 구분해 유지한다

**Owner 지시 반영: 기존 관심 665행을 확정 목표로 일괄 전환하지 않는다. 내신 목표 7행·실제 지원 19행을 보존한다.**

| 구분 | 의미 | 저장소 | 현재 | 성격 |
|---|---|---|---|---|
| **관심 대학** | 아직 정하지 않았고 둘러보는 중 | `student_target_universities` (`status='interested'`) | 665행 / 398명 | Learning(개인 선호). 가볍게 추가·삭제 |
| **목표 대학** | 준비 대상으로 정한 대학·학과·전형 | 같은 테이블의 **새 status** 또는 별도 행 (§G-1) | **0행 (개념 신설)** | Decision. 모집단위·관심 전형까지 특정 |
| **내신 LAB 목표** | 환산 계산 대상 | `internal_admissions_goals` | 7행 | Decision. `catalog_id`로 규칙까지 확정 |
| **실제 지원** | 원서를 낸 사실과 결과 | `student_applications` | 19행 / 9명 | Decision + Outcome. 8단계 결과 상태 |

- 전환은 **사용자가 직접 올릴 때만** 일어난다: 관심 → (모집단위·전형 선택) → 목표. 자동 승격 0.
- 내신 LAB 목표 7행은 그대로 두고, **같은 대학·모집단위면 입시 LAB 목표와 동일 카드로 묶어 보여준다**(표시 통합, 저장 통합 아님).
- 실제 지원 19행은 결과 이력이므로 절대 덮어쓰지 않는다. 목표에서 "지원함"으로 넘기면 `student_applications`에 **새 행이 생기고 목표 행은 남는다.**
- **사용자 경험은 `나의 입시` 한 화면에서 통합**한다. 같은 대학·학과가 관심/목표/지원에 동시에 있으면 **카드 1장 + 단계 배지**로 합쳐 중복 등록을 최소화한다.
- **연결 구조는 이미 일부 있다.** `internal_admissions_goals.target_university_id`가 `student_target_universities(id)`를 FK로 참조한다(ON DELETE SET NULL). 내신 목표 7행은 이 키로 관심 행과 묶어 표시하면 되고, 새 연결 테이블이 필요 없다.

### B-2. 재사용 / 확장 / 신규 판정

| 영역 | 판정 | 근거 |
|---|---|---|
| 대학 로고·공식 URL | **재사용** | 42개 Catalog(`universityId` DB UUID 일치) + 42 PNG + `provenance.json` 42항목 |
| 대학 검색 | **확장 필요** | 현재 `ilike name`만. 학과·캠퍼스·지역·약칭 불가. 별칭 20개가 **클라이언트 하드코딩** |
| 관심 대학 CRUD·RLS | **재사용** | owner-scoped RLS 검증 완료, 신규 RPC 불필요 |
| 관심 대학 상한 0–5 | **확장 필요** | 복수 학과·복수 전형에는 부족 |
| 실제 지원 관리 | **재사용·유지** | 고3/N수 게이트(`canManageApplications`)와 8단계 결과 보존 |
| 입시 일정·D-Day 연계 | **재사용** | 매칭 규칙·revision·숨김/복원 완성. 설치 패키지도 후보로 존재 |
| 홈 `나의 대학 소식` | **재사용(해제)** | 출시본·차기 후보 모두 `availability:'release-hold'`, 기본 비표시 |
| 홈 커스터마이징 | **재사용** | `my_home_configuration`/`save_my_home_configuration` |
| 공개 입결 화면·그래프 | **재사용(공급 경로만 신규)** | DTO v2/v3 펼침 함수가 UI와 데이터를 분리 |
| 대학 환산 | **기존 OFF 유지** | `admissions_analysis:false` 그대로 |
| 모집단위·전형·수능최저·정시 반영 master | **신규** | 테이블·RPC 0 |
| 수능 LAB 합격 가능 대학 조회 | **존재하지 않음** | 코드·RPC 모두 0. 신규 설계다 |

---

## C. 서비스 구조

### C-1. 명칭과 위치 — 입시 LAB

하단 탭은 **5개(홈 / 자료 / 학습 / LAB / MY)**다(`lib/app/navigation_shell.dart`). **탭을 추가하지 않는다.**
LAB 내부 **네 번째 LAB**으로 넣는다.

```
LAB 탭
├─ 내신 LAB   /lab/school-record
├─ 수능 LAB   /lab/csat-mock
├─ 논술 LAB   /lab/essay
└─ 입시 LAB   /lab/admissions      ← 신규. 성적·환산과 독립
```

### C-2. 핵심 메뉴 3개

| 메뉴 | 경로 | 역할 |
|---|---|---|
| **대학 검색** | `/lab/admissions/search` | 전국 대학·학과·모집단위 찾기 |
| **나의 입시** | `/lab/admissions` (메인) | 관심·목표·지원 통합 + **맞춤형 입시 정보** |
| **입시 일정** | `/lab/admissions/calendar` | 목표 기반 공식 일정 + D-Day |

맞춤형 입시 정보는 **독립 메뉴가 아니라 `나의 입시` 안에서** 제공한다. 메뉴 4개 이상으로 늘리지 않는다.
보조 진입: 홈 `나의 입시` 위젯 · MY `관심 대학·학과`(`/my/aspirations`) · 자료 탭 `입시 자료`(`admissions_info`) 결과 상단 배너.
`/lab/school-record/admissions`(내신 대학 분석)는 **성적 환산 전용으로 남기고**, 입시 LAB에서 "내 성적으로 보기"로 들어간다.

### C-3. WEB 동형 구조

WEB(`legendstudy-lab`, Next.js/Cloudflare Pages)은 동일 Backend·동일 RPC를 쓴다. 기존 `src/components/my/`의
`goals.tsx`·`applications.tsx`·`dashboard.tsx`를 재사용하고 경로만 맞춘다:
`/admissions` · `/admissions/search` · `/admissions/u/[universityId]` · `/admissions/calendar`.
플랫폼별 입시 DB를 만들지 않는다.
**R3.** 로컬 WEB 체크아웃은 `claude/admin-ux-overhaul-20261109`로 현재 개발 branch `codex/web-lab-integration-20261221`과 달라 WEB 현황은 **NOT_VERIFIED**다.

---

## D. 사용자 동선

```
[홈] 나의 입시 위젯 ──┐
[MY] 관심 대학·학과 ──┼─→ 나의 입시 (01)
[LAB] 입시 LAB ───────┘        │
                               ├─ 비어 있음 → 목표 등록 시트 (05) ─→ 대학 검색 (02)
                               ├─ 카드 탭 ─→ 대학 상세 (03) ─→ 모집단위 상세 (04)
                               │                                   ├─ 수시 / 정시 / 입결 탭
                               │                                   ├─ 내 성적으로 보기 → 내신·수능 LAB
                               │                                   └─ 논술 LAB (해당 대학만)
                               ├─ 일정 더보기 ─→ 입시 일정 (06) ─→ D-Day 토글
                               └─ 검색 ─→ (02) ─→ (03)/(04)
```

목표 등록은 **어느 화면에서든 같은 시트 하나**를 쓰고, 결과는 세 진입점에 즉시 반영된다.
모든 상세 화면 하단에 **공식 출처 1줄 + 입학처 바로가기**를 둔다.

---

## E. 화면별 기본 설계와 와이어프레임

요구 15화면을 **신규 8 + 기존 재사용 3**으로 유지한다.
기존 컴포넌트(`LsCard`, `LsListRow`, `SectionHeader`, `HomeSection`, `QuickFilterChip`)와 출시본 토큰
(`primary #2563EB`, `cardBorder #A6B4C7` 1.25dp, `radiusMd 14`, `space*`)을 그대로 쓴다.
공통: 48dp 터치, 360/390dp·글자 200%에서 2열→1열, 숫자 먼저·설명은 ⓘ 상세보기
([결과 중심 UI](design-system.md#결과-중심-ui--2026-12-12-owner-결정)). 와이어프레임 폭은 390dp 기준이다.

### (01) 나의 입시 — `/lab/admissions` · 메인

```
┌──────────────────────────────── 390 ──┐
│  입시 LAB                         ⚙︎  │  AppBar (기존 NestedPage)
├───────────────────────────────────────┤
│ ┌───────────────────────────────────┐ │
│ │ 🔍 대학·학과 검색                 │ │  상시 노출 1줄 (탭 → 02)
│ └───────────────────────────────────┘ │
│  2028학년도 ▾                         │  대입학년도 칩 (기본값 자동)
│                                       │
│  나의 입시                      편집  │  SectionHeader
│ ┌─────────────┐ ┌─────────────┐      │
│ │ ◎ 연세대학교 │ │ ◎ 고려대학교 │ ···  │  가로 스크롤 카드
│ │   서울       │ │   서울       │      │  로고 32dp + 대학명
│ │ 국어국문학과 │ │ 경영대학     │      │  모집단위 (없으면 '학과 미정')
│ │ ┌─────────┐ │ │ ┌─────────┐ │      │
│ │ │ 목표 ·수시│ │ │ │ 관심    │ │      │  단계 배지 + 관심 전형 1개
│ │ └─────────┘ │ │ └─────────┘ │      │
│ │ D-12 원서접수│ │ 일정 미공개  │      │  가장 가까운 공식 일정
│ │           ● │ │             │      │  ● = 입시 정보 변경
│ └─────────────┘ └─────────────┘      │
│                                       │
│  다가오는 입시 일정            전체 → │
│ ├ 11/22 토 · 고려대 논술고사          │  공식 확정만 3건
│ ├ 12/18 목 · 서강대 최초발표          │
│ └ 12/18 목 · 아주대 최초발표          │
│                                       │
│ ┌───────────────────────────────────┐ │
│ │        + 목표 대학 추가            │ │  → (05)
│ └───────────────────────────────────┘ │
└───────────────────────────────────────┘
```

| 항목 | 내용 |
|---|---|
| 목적 | 지금 확인할 것을 즉시 보여주고, 없으면 등록으로 보낸다 |
| 진입 | LAB 탭, 홈 위젯, MY 관심 대학 |
| 핵심 표시 | 목표/관심 카드(로고·대학명·캠퍼스·모집단위·단계 배지·관심 전형 1개·D-n·변경 점), 공식 일정 3건, 검색 입력, 대입학년도 |
| 사용자 행동 | 카드 탭 → (03)/(04) · 편집(순서·삭제) · `+ 목표 대학 추가` → (05) · `전체` → (06) · 검색 → (02) |
| 주요 버튼 | `+ 목표 대학 추가`(primary), `편집`(text), `전체 →`(text) |
| 기존 컴포넌트 | `LsCard`, `SectionHeader`, `LsListRow`, `universityLabel()`, `UniversityExamples` |
| 필요 데이터 | `student_target_universities`(+확장), `internal_admissions_goals`, `student_applications`, `universities`(+확장), `admission_schedule_events`, 신규 `admission_units` |
| 기존 RPC | 없음 → 신규 `admissions_my_overview()` 1개로 통합 조회 |
| 비어 있음 | 로고 예시 3개 + "목표 대학을 등록하면 필요한 입시 정보를 모아서 보여드려요" + 등록 버튼 |
| 로그인 필요 | 검색만 열고 등록 시도 시 로그인 안내 |
| 데이터 미확보 | 카드에 `입시 정보 준비 중`, 일정 섹션은 숨기지 않고 `공식 일정 없음` |
| 갱신 중 | 카드 상단 얇은 progress, 기존 값은 그대로 유지 |
| 금지 | 메인에 합격선·환산점수·확률 노출 |

### (02) 대학·학과 검색 — `/lab/admissions/search` (02+03 통합)

```
┌───────────────────────────────────────┐
│ ←  대학·학과 검색                     │
├───────────────────────────────────────┤
│ ┌───────────────────────────────────┐ │
│ │ 🔍 경영                        ✕ │ │
│ └───────────────────────────────────┘ │
│  [ 대학 ]  [ 학과·모집단위 ]          │  세그먼트 2개 (상시 필터 없음)
├───────────────────────────────────────┤
│ ◎ 연세대학교                      ☆  │
│   서울 · 서울특별시                   │
│   일치한 모집단위 4개                 │
├───────────────────────────────────────┤
│ ◎ 단국대학교                      ★  │
│   죽전 · 경기도 · 2028 모집 있음      │
│   경영학부                            │
├───────────────────────────────────────┤
│ ◎ 가천대학교                      ☆  │
│   캠퍼스 미확인 · 경기도              │
│   경영학부                            │
└───────────────────────────────────────┘
```

| 항목 | 내용 |
|---|---|
| 목적 | 대학명/약칭/캠퍼스/지역/학과명/모집단위/계열 **무엇으로 쳐도** 찾게 한다 |
| 핵심 표시 | 로고 32dp · 대학명 · `캠퍼스 · 지역` · 일치한 모집단위 수 또는 모집단위명 · 관심/목표 상태(☆/★) |
| 사용자 행동 | 대학 행 → (03) · 모집단위 행 → (04) · ☆ 탭으로 관심 즉시 추가 · 길게 눌러 목표 시트 |
| 주요 버튼 | 세그먼트 `대학`/`학과·모집단위`, 행 우측 ☆ |
| 필터 | 상시 노출 필터 **없음**. 지역·계열은 0건일 때만 보조 제안 |
| 필요 데이터 | 신규 `university_search_index`(대학+캠퍼스+모집단위+별칭 통합). 별칭 20개를 **DB로 이관** |
| 기존 RPC | `universities` 직접 조회를 신규 `admissions_search(p_query, p_kind, p_limit)`로 대체 |
| 결과 없음 | "학과명으로도 찾을 수 있어요" + 예시 칩(경영학과·컴퓨터공학과·간호학과·영어교육과) |
| 데이터 미확보 대학 | **검색은 되게** 하고 상세에서 범위를 밝힌다. 검색이 특정 대학에 편중되지 않게 한다 |
| 유사 모집단위 | 1단계는 `aliases text[]` 수기 검수 매핑만(자유전공↔자율전공 등). 자동 유사도 매칭 없음 |

### (03) 대학 상세 — `/lab/admissions/u/:universityId` (04)

```
┌───────────────────────────────────────┐
│ ←  연세대학교                     ★  │
├───────────────────────────────────────┤
│   ◎  연세대학교                       │  히어로 (로고 48dp)
│      [ 서울 ] [ 미래 ]                │  캠퍼스 칩
│      2028학년도 ▾                     │
├───────────────────────────────────────┤
│  모집단위                        141 →│
│  ├ 국어국문학과                       │
│  ├ 경영학과                           │
│  └ 전체 보기                          │
├───────────────────────────────────────┤
│  수시                                 │
│  학생부교과 328명 · 학생부종합 712명  │
│  논술 자료 미확보                     │
├───────────────────────────────────────┤
│  정시                                 │
│  가군 402명 · 나군 311명              │
├───────────────────────────────────────┤
│  입시 일정                       전체→│
│  11/20 목 · 최초발표 (기회균형)       │
├───────────────────────────────────────┤
│  공개 입결 보기                     → │  2023–2025 · 3,788지표
├───────────────────────────────────────┤
│  모집요강·전형계획                    │
│  [시행계획] 2028 입학전형 시행계획    │
│   발표 2026-04 · 확인 2026-12-12    → │
├───────────────────────────────────────┤
│  공식 입학처                        ↗ │
└───────────────────────────────────────┘
```

| 항목 | 내용 |
|---|---|
| 자료 단계 배지 | `시행계획` / `확정 모집요강` / `변경 공지` / `과거 입시 결과` 4종을 **색이 아니라 라벨로** 구분. 2028 시행계획을 확정 모집요강처럼 보이게 하지 않는다 |
| 사용자 행동 | 캠퍼스 전환 · 학년도 전환 · 모집단위 → (04) · 입결 → 기존 화면 · 원문 → 외부 브라우저 · ★ 목표/관심 |
| 필요 데이터 | `universities`(+확장), 신규 `university_campuses`·`admission_units`·`admission_tracks`·`admission_sources`, `admission_schedule_events` |
| 기존 RPC | 없음 → 신규 `admissions_university_detail(p_university_id, p_year)` |
| 해당 학년도 미공개 | "2029학년도 자료는 아직 공개되지 않았어요" + 최근 공개 학년도 전환 버튼 |
| 캠퍼스 미확인 | 칩 대신 `캠퍼스 미확인` 라벨. 캠퍼스별 자동 연결 금지(기존 `CAMPUS_NOT_VERIFIED` 승계) |
| 데이터 미확보 | 공란이 아니라 `자료 미확보` 라벨 + 원문 링크. **0과 미확보를 구분** |

### (04) 모집단위 상세 — `/lab/admissions/u/:universityId/unit/:unitId` (05+06+07 통합)

```
┌───────────────────────────────────────┐
│ ←  국어국문학과                   ★  │
│    연세대학교 서울 · 2028학년도       │
├───────────────────────────────────────┤
│  [ 수시 ]   정시    입결              │  탭 3개
├───────────────────────────────────────┤
│  학생부교과 추천형              18명  │
│  ▸ 펼치기                             │
│ ┌───────────────────────────────────┐ │
│ │ 지원 자격   국내 고교 졸업(예정)  │ │  인라인 확장
│ │ 전형 요소   교과 100%             │ │
│ │ 학생부 반영 국수영사과 전 과목    │ │
│ │ 면접        없음                  │ │
│ │ 논술        없음                  │ │
│ │ 수능최저    국수영탐 중 2개 합 4  │ │
│ │ 전형 일정   원서 9/8~9/11         │ │
│ │ 과거 입결   2025 경쟁률 5.1:1  →  │ │
│ │ ───────────────────────────────── │ │
│ │ [시행계획] 출처 보기            ↗ │ │
│ └───────────────────────────────────┘ │
│  학생부종합 활동우수형          24명  │
│  논술전형                   자료 미확보│
│  ▾ 세부 전형 (지역균형·기회균형·농어촌)│  접힘
├───────────────────────────────────────┤
│ ┌─────────────┐ ┌───────────────────┐ │
│ │ 목표에 추가 │ │ 내 성적으로 보기  │ │  하단 고정
│ └─────────────┘ └───────────────────┘ │
└───────────────────────────────────────┘
```

| 항목 | 내용 |
|---|---|
| 수시 탭 | 전형 목록(학생부교과·학생부종합·논술·실기/실적·기타) → 선택 시 인라인 확장. **일반전형이 기본**, 지역인재·농어촌·기회균형은 접힌 `세부 전형`의 선택 항목([2026-12-12 결정](decisions.md) 승계 — 독립 필터 금지) |
| 정시 탭 | 군(가/나/다/기타) → 모집인원 · 수능 영역별 반영 비율 · 선택과목 제한 · 가산점 · 영어/한국사 반영 · 대학별 환산 기준 · 과거 입결 |
| 입결 탭 | 기존 `admission_history_page`를 그대로 띄운다. 학년도→모집시기→전형 유형→세부 전형→모집단위 흐름 유지. 5/9등급 배지는 `comparison_contract`가 있을 때만 |
| 모집 구조 | `unit_kind` = `학과`/`학부`/`자유전공`/`통합모집`/`전공선택형`. 학과명과 모집단위가 다르면 `학과명(모집단위: …)` 병기 |
| 주요 버튼 | `목표에 추가`(primary), `내 성적으로 보기`(환산 capability ON일 때만), `논술 LAB에서 준비하기`(해당 대학만) |
| 필요 데이터 | 신규 `admission_units`·`admission_tracks`·`admission_track_requirements`·`admission_sources`, 입결은 §I의 공개 입결 경로 |
| 기존 RPC | 없음 → 신규 `admissions_unit_detail(p_unit_id)` |

### (05) 목표 대학 등록·편집 시트 — 공통 컴포넌트 (09+10+11 통합)

```
┌───────────────────────────────────────┐
│              목표 대학 추가        ✕  │  bottom sheet
├───────────────────────────────────────┤
│  1 대학          연세대학교        ✓  │
│  2 캠퍼스        [서울] [미래]        │  캠퍼스 1개면 생략
│  3 모집단위      국어국문학과      ✓  │  [ 학과는 나중에 정할게요 ]
│  4 목표 대입학년도  2028학년도     ✓  │  프로필 기반 기본값
│  5 관심 전형     ☑ 학생부교과 추천형  │  복수 선택·생략 가능
│                  ☑ 학생부종합 활동우수 │
│                  ☐ 논술전형            │
├───────────────────────────────────────┤
│  이 대학은 관심 목록에 이미 있어요.    │  중복 안내
│  목표로 올릴까요?                     │
├───────────────────────────────────────┤
│ ┌───────────────────────────────────┐ │
│ │           목표로 저장              │ │
│ └───────────────────────────────────┘ │
│        관심 목록에만 담기             │
└───────────────────────────────────────┘
```

| 항목 | 내용 |
|---|---|
| 목적 | 등록 1곳으로 통일해 중복 등록을 없앤다 |
| 단계 | 대학 → 캠퍼스(복수 시) → 모집단위(**건너뛰기 가능**) → 목표 대입학년도 → 관심 전형(복수·생략 가능) |
| 허용 | 동일 대학에서 여러 학과, 한 학과에서 여러 전형 |
| 중복 처리 | 이미 관심/목표/지원에 있으면 **새로 만들지 않고 해당 행의 단계를 올린다**. 중복 생성 금지 |
| 기존 데이터 승계 | 기존 관심 665행은 `캠퍼스 미지정 · 모집단위 미지정` 관심으로 그대로 보인다. **재입력 요구 0, 자동 목표 승격 0** |
| 편집 | (01) 상단 섹션에서 길게 눌러 순서 변경, 스와이프 삭제. 별도 목록 화면 없음 |
| 기존 RPC | 관심은 기존 `student_target_universities` owner RLS 그대로. 목표 저장은 §G-1 결정에 따름 |

### (06) 입시 일정 — `/lab/admissions/calendar` (12)

```
┌───────────────────────────────────────┐
│ ←  입시 일정                          │
│  [ 나의 일정 ]   전체                 │
├───────────────────────────────────────┤
│  11월                                 │
│ ├ 11/20 목  연세대 최초발표      ⊕   │  ⊕ = D-Day 추가
│ │           기회균형 · 언론홍보영상    │
│ │           공식                       │
│ ├ 11/22 토  고려대 논술고사      ⊖   │  ⊖ = 이미 D-Day에 있음
│ │           논술 · 국제학부            │
│ │           공식                       │
│  12월                                 │
│ ├ 12/18 목  서강대 최초발표      ⊕   │
│ └ 12/25 수  수능 성적 발표       ⊖   │
│              내가 추가                │  개인 일정은 라벨 분리
└───────────────────────────────────────┘
```

| 항목 | 내용 |
|---|---|
| 목적 | 목표 대학·관심 전형의 공식 일정만 모아 시간순으로 보여준다 |
| 유형 | 원서접수 · 서류제출 · 면접 · 논술 · 실기 · 최초합격 · 충원합격 · 등록 |
| **유형 GAP** | 기존 `event_type` CHECK에는 `ESSAY/INTERVIEW/PRACTICAL/STAGE_RESULT/INITIAL_RESULT/REGISTRATION_DEADLINE/OTHER` 7값뿐이라 **원서접수·서류제출·충원합격이 없다**. 셋을 `OTHER`로 뭉개지 말고 CHECK 확장을 제안한다. `title`은 15자 제한이라 화면 문구는 제목이 아니라 유형 라벨로 조립한다 |
| 사용자 행동 | ⊕/⊖ 토글로 개인 D-Day 추가·해제(기존 `my_admission_day_event_action` 재사용) |
| 중복 방지 | 대학별 일정과 개인 일정을 **중복 등록하지 않아도 되게** 한다. `출처: 공식` / `출처: 내가 추가` 라벨로 분리 |
| 보존 | 기존 개인 D-Day 171행 그대로. 섞지 않는다 |
| 알림 | 기존 사용자 설정을 따르고 **새 채널을 만들지 않는다** |
| 필요 데이터 | `admission_schedule_events`(공개·VERIFIED만), `student_schedule_preferences`, `day_targets` |
| 기존 RPC | `my_admission_day_events`, `my_admission_day_event_action` 재사용 |
| 일정 0건 | "아직 공식 일정이 공개되지 않았어요" + 입학처 링크. PENDING 검수 건은 표시하지 않는다 |

### (07) 홈 `나의 입시` 위젯 (14)

```
┌───────────────────────────────────────┐
│  나의 입시                          → │
│  ◎ 연세대학교 서울 · 국어국문학과     │
│  D-12  원서접수 9/8                ● │
└───────────────────────────────────────┘
```

| 항목 | 내용 |
|---|---|
| 재사용 | 기존 `university_news` 카드(`availability:'release-hold'`, 기본 비표시)를 **명칭 `나의 입시`로 바꿔 해제**. 신규 카드 추가 0, 동일 위젯 중복 구현 0 |
| 표시 | ① 대표 목표 1개(공식 로고·대학명·캠퍼스·학과명) ② 가장 가까운 공식 일정 `D-n` + 변경 시 점 배지 1개 ③ 탭 → 입시 LAB |
| 데이터 연결 | 기존 의존성 `interestedUniversities` · `applications` · `verifiedUniversityNews` 유지. 공식성 검증 DTO(`status='verified'`, `source_url` https, `timezone='Asia/Seoul'`, `scope` university/track/division, `precision` unknown/date/exact/after) 그대로 |
| 커스터마이징 | 기존 구조 유지. 기본 비표시, 사용자가 켜고 순서를 정한다 |
| Registry 현황 | 출시본 기본 표시 6종(`dday`·`study_summary`·`school_meals`·`materials_search`·`recent_documents`·`recent_updates`), 기본 비표시 4종(`school_ranking`·`essay_lab`·`university_news`·`csat_lab`). 12/23 후보에 `school_grades` 기본 숨김 추가 |
| Track A 구분 | `school_grades`([나의 내신](task04-home-university-news-20261111.md#나의-내신-20261223))는 내신 누적·학기 변화(**성적**), `university_news`는 공식 일정·변경(**일정**). 아이콘·제목·데이터 의존성·기본값을 충돌시키지 않는다 |
| 목표 없음 | "목표 대학을 등록해 보세요" 1줄 + 버튼 |
| 금지 | 홈에 합격선·환산점수·복잡한 입시 지표 노출 |

### (08) 성적 연계 — 화면을 만들지 않는다 (13)

| 연계 | 방식 | 조건 |
|---|---|---|
| 내신 | (04) 하단 `내 성적으로 보기` → 기존 `/lab/school-record/admissions` | 환산 capability OFF면 **버튼 자체를 숨긴다** |
| 수능 | `수능최저 확인` → 기존 수능 LAB 성적 | 충족 여부는 §F-2 조건을 모두 만족할 때만. 모의고사 기반이면 `모의고사 기준` 라벨 필수 |
| 논술 | `논술 LAB에서 준비하기` | 해당 대학이 `essay_exams`에 **활성**으로 있을 때만. 논술 LAB 구조·결제 정책 변경 0 |

### (09) 기존 재사용 화면 3개

`admission_history_page`(공개 입결) · `/my/aspirations`(관심 대학·학과) · 홈 커스터마이징 설정. 신규 제작 0.

---

## F. 맞춤 입시 정보 — 결정론적 규칙

### F-1. 우선순위 규칙

학생의 **목표 대학 · 모집단위 · 관심 전형 · 대입학년도**를 입력으로, 카드에 띄울 항목을 아래 순서로 **규칙만으로** 고른다.

1. 14일 이내 공식 일정 (원서접수 > 고사 > 발표 > 등록)
2. 최근 30일 내 `admission_schedule_revisions` 변경 또는 모집요강 revision 변경
3. 관심 전형의 수능최저 조건 (충족 판정이 아니라 **조건 표시**)
4. 직전 학년도 공개 입결 중 `recruitment_places` · `competition_ratio`
5. 아직 미확보인 핵심 항목 안내 + 입학처 링크

**생성형 AI를 쓰지 않는다.** 규칙 revision을 카드에 숨겨 기록해 재현 가능하게 한다.

### F-2. 자료 유형 구분과 금지 계약

자료 유형 4종을 라벨로 구분한다: **전형계획 · 확정 모집요강 · 변경 공지 · 과거 입결**.
실제 미확보 정보는 **미확보 상태 그대로 표시**한다. 추정으로 채우지 않는다.

- 수능최저 충족 여부는 **공식 전형 규칙 + 학생 성적이 모두 확보**된 경우에만.
- 표준점수·백분위가 없으면 수능 환산점수를 만들지 않는다.
- 과거 입결을 미래 합격 기준·안정/적정/소신·확률로 변환하지 않는다. **신규 합격 확률 엔진 개발 금지.**
- 5등급제와 9등급제를 단순 수치로 비교하지 않는다. `comparison_contract`가 있을 때만 비교 UI를 연다.
- 대학별 환산 기준이 검증되지 않았으면 환산 결과를 표시하지 않는다. 운영 환산 capability는 **OFF 유지**.
- 평균등급·50%컷·70%컷·90%컷·최저등급·환산점수·표준점수·백분위를 같은 입결로 취급하지 않는다.
- 미확보와 0을 구분한다. AI가 생성한 입시 수치를 실제 데이터로 저장하지 않는다.

---

## G. 데이터 구조 — 기존 구조 확장 제안 (DDL 실행 아님)

기존 구조로 지원되는 것은 그대로 쓴다. **부족한 것만** 적는다. 운영 적용은 Owner가 exact SQL로 별도 실행한다.

### G-1. 목표 저장 — 물리 통합은 보류, 읽기 모델로 먼저 통합

**Owner 지시: 물리적 테이블 통합 여부는 기존 계약과 마이그레이션 영향을 확인한 후 결정한다.**
따라서 이번 설계는 **표시(읽기) 통합만 확정**하고 저장 구조는 두 안을 병기한다.

```
확정: 읽기 통합
  admissions_my_overview()  ← student_target_universities
                            + internal_admissions_goals
                            + student_applications
  대학·캠퍼스·모집단위 공통 식별자로 묶어 카드 1장 + 단계 배지(관심/목표/지원)를 반환한다.
  세 저장소의 행은 그대로 둔다. 어떤 행도 이동·변환·삭제하지 않는다.
```

| 안 | 내용 | 장점 | 확인 필요 |
|---|---|---|---|
| **G-1a (권장)** | 기존 CHECK가 이미 허용하는 **`status='planned'`를 목표로 사용** + `campus text NULL` · `unit_id uuid NULL` 컬럼 확장. 관심은 `interested` 그대로 | 테이블 추가 0, **CHECK 변경 0**, 기존 665행·RLS·온보딩 계약 무변경, 롤백 쉬움 | **아래 G-1c의 UNIQUE 제약**, `'interested'`로 고정된 `university_repository.dart` 5곳·`university_models.dart` 주석 2곳, 홈 위젯 의존성, `source` CHECK에 `admissions` 값 추가 여부 |
| **G-1b** | 별도 `student_admission_targets` 신설, 관심과 목표를 물리 분리 | 의미 분리가 명확 | 테이블·RLS·탈퇴 cascade·WEB 동시 수정. 마이그레이션 영향 큼 |

어느 안이든 **공통 식별자는 `(university_id, campus_code, unit_id)`** 로 통일하고, `internal_admissions_goals`와
`student_applications`도 같은 키로 조인할 수 있게 한다. `intended_division`(text)은 **삭제하지 않고 보존**하며,
`unit_id`가 채워지면 표시 우선순위만 바뀐다.

#### G-1c. 반드시 먼저 풀어야 할 제약 — 복수 학과 등록의 실제 차단점

```
UNIQUE NULLS NOT DISTINCT (user_id, university_id, admission_year)   -- student_target_universities
```

현재 한 사용자는 **(대학, 입학연도)당 1행만** 가질 수 있다. 즉 `연세대 2028 국어국문` + `연세대 2028 경영`을
동시에 등록하는 것은 **지금 구조에서 불가능하다**. §11의 "동일 대학 여러 학과" 요구는 이 제약을
`UNIQUE (user_id, university_id, admission_year, unit_id, status)` 류로 교체해야 충족된다.

- 교체는 기존 665행에 중복을 만들지 않으므로 **데이터 변환 없이 제약만 바꾸면 된다**(검증 필요).
- 반면 `student_applications`에는 이런 UNIQUE가 없어 **실제 지원은 이미 복수 등록이 가능하다**.
- 이 제약 교체 여부가 §K-4(상한)·§K-5(통합 범위)의 실제 선행 조건이다. Codex가 마이그레이션 영향을 확인한 뒤 Owner가 결정한다.

### G-2. 기존 테이블 확장 (Registry 중복 구축 금지)

```
universities                 + short_name text, region text, aliases text[],
                               homepage_url text, admissions_url text, logo_key text
                               -- 클라이언트 하드코딩 별칭 20개를 aliases로 이관
                               -- logo_key는 기존 42개 Catalog의 sourceUniversityId를 재사용
student_target_universities  + campus text NULL, unit_id uuid NULL   (G-1a 채택 시 status 확장 포함)
```

기존 138행은 두 확장 모두에서 **그대로 유효**하다. 신규 대학 Registry를 만들지 않는다.

### G-3. 신규 테이블 (현재 0개이므로 불가피)

| 테이블 | 키 | 1차 seed |
|---|---|---|
| `university_campuses` | university_id, campus_code, name, region, is_verified | 입결 4캠퍼스 + 가천 미확인 1 bucket. 미확인은 `is_verified=false`로 남기고 추정하지 않는다 |
| `admission_units` | university_id, campus_code, admission_year, unit_code, name, unit_kind, field, aliases[], previous_unit_id, succession_kind, source_id, revision | 2028 자료 **875쌍** + 입결 **315 모집단위 명칭** |
| `admission_tracks` | unit_id, phase(수시/정시), group_code(가/나/다), selection_type, track_name, applicant_scope(일반/농어촌/기회균형/지역인재), revision | 입결 전형명 75종 + 2028 `selection_type` |
| `admission_track_requirements` | track_id, quota, eligibility, components jsonb, csat_minimum jsonb, interview, essay, revision | 2028 모집인원 4,204값 · `sources.json`의 typed 34칸 |
| `admission_outcomes` | route_id, admission_year, metric_key, value, value_status, unit, population, comparison_contract, locator, source_id | **`official_outcomes.json` 13,551지표**. 스키마를 JSON과 1:1로 맞춘다 |
| `admission_sources` | url, title, sha256, stage(plan/final/correction), published_on, data_as_of, collected_on, checked_on, pages, archived_relative | `sources.json` 16 + 첨부 10 + `verified_expansion_evidence.json` |
| `student_target_tracks` | target_id, track_id | 한 학과의 복수 관심 전형 |

`admission_schedule_events` · `admission_schedule_revisions` · `application_schedule_links` ·
`student_schedule_preferences` · `day_targets`는 **그대로 쓴다**. 일정용 신규 테이블을 만들지 않는다.

### G-4. 학년도별 변경 이력과 품질 관리

학과 개편·명칭 변경·통합/분리·전형명 변경·모집인원 변경은 **덮어쓰지 않는다.**
`admission_units.previous_unit_id` + `succession_kind(rename/merge/split/new/closed)`로 학년도별 행을 따로 유지한다(append + revision).
`admission_sources`에 공식 출처·문서명·대입학년도·발표일·최종 확인일·자료 유형·검증 상태·변경 이력을 둔다.
`verification_status`는 기존 `DRAFT / PENDING / VERIFIED / WITHDRAWN`, 추출 상태는 기존
`EXTRACTED_SOURCE_CELL_MATCHED` / `INSTITUTION_SUBMITTED_AGGREGATE_SOURCE_CELL_MATCHED`를 승계한다.

### G-5. 보존 검토 7항 (AGENTS 선행 요건)

1. **시점 분리** — 원 발표일(`published_on`), 자료 기준일(`data_as_of`), 수집일(`collected_on`), 최종 확인일(`checked_on`), 입학연도(`admission_year`)를 각각 보존한다. 하나로 합치지 않는다.
2. **원본 재현** — `sha256` + `locator`(page/table/row/column) + `archived_relative`로 원문 셀까지 되짚는다. 기존 외부 SHA archive를 재사용하고 원문을 서비스 DB에 복제하지 않는다.
3. **UPDATE로 history 소실 금지** — 공식 자료 정정은 append + `revision` + `supersedes`. 전형명이 같아도 캠퍼스·학년도·모집단위 적용범위가 다르면 별도 규칙이다.
4. **동일 identity** — `auth.users` / 기존 `universities.id` / 기존 `student_target_universities.id`를 그대로 쓴다. 신규 사용자 식별체계를 만들지 않는다.
5. **Learning / Decision / Outcome 분리** — 관심(선호) · 목표·내신 목표(Decision) · 실제 지원과 결과(Decision+Outcome) · 공개 입결(기관 공표 사실)을 섞지 않는다. 공개 입결은 합격자 개인 레코드가 아니다. **§B-1의 3구분이 이 항목의 직접 적용이다.**
6. **목적·권한·retention** — 공개 사실(원문 권리·재배포 제한 `publication_allowed:false`)과 개인 삭제 범위를 분리한다. 공개 입결은 탈퇴로 삭제되지 않고, 개인 관심·목표·D-Day·지원 기록은 기존 lifecycle lock과 탈퇴 cascade를 따른다.
7. **파생값 구분** — 맞춤 카드 우선순위, D-n, 경쟁률 그래프, 환산 점수, 입결 비교는 모두 derived다. 입력 revision·source·rule revision을 함께 보존하고 raw fact로 저장하지 않는다.

**실제 학생 자료의 신규 수집을 승인하거나 추가하지 않는다.**

---

## H. 데이터 확보·갱신·검증 전략

### H-1. 공식 출처별 실제 가능성 (2026-12-12 조사 승계)

| 출처 | 실제 상태 | 판정 |
|---|---|---|
| 대학 공식 입학처 | PDF/HTML. 42개 대학 URL 확보, `sources.json` 8개 대학 상세 | **1순위**. 확정 모집요강·정정공고의 유일한 원천 |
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
| 2 | 학과·모집단위 | 2028 875쌍 + 입결 315명칭 (10개 대학) |
| 3 | 대입학년도별 모집계획·모집인원 | 4,204값 / 10개 대학 |
| 4 | 수시·정시 전형 정보 | 입결 전형명은 있으나 전형 규칙은 거의 0 |
| 5 | 지원 조건 | `sources.json` 34/160 필드 |
| 6 | 수능최저·반영 방법 | 중앙 1 scope |
| 7 | 과거 입시 결과 | **13,551지표 / 4개 대학** (최대 자산) |
| 8 | 입시 일정 | 15건 / 9개 대학 + 설치 후보 패키지 |
| 9 | 대학별 환산 기준 | 7 scope / 5개 대학, **OFF 유지** |

검색(1단계)은 특정 대학에 편중되지 않게 **전국 전수**로 먼저 채우고, 상세(3–8단계)만 수요 기반으로 보강한다.
수요 신호는 기존 `analytics_university_usage` RPC와 `student_target_universities` 집계를 쓰고 새 telemetry를 만들지 않는다.

### H-3. 갱신 구조

- 기존 `ingestion_ops`(config/runs/observations/changes 1,748행) Worker 패턴과 `tool/internal_admissions/acquire.py`를 재사용한다. 신규 운영 인프라를 만들지 않는다.
- 주기: 원문 URL `sha256` 변경 감지 → `admission_sources`에 새 revision append → 영향 받는 `admission_units`/`tracks`를 `needs_review`로 표시 → **관리자는 예외만 확인**.
- 전수 수기 입력 구조를 만들지 않는다. 기존 WEB 관리자 `/admin/admission-schedules/`에 `/admin/admissions/sources`·`/admin/admissions/review`를 같은 AdminSurface로 덧붙인다.
- 자동 확정 금지: 전형 요소·반영 비율·수능최저·환산식은 수집은 자동, **공개는 검수 후**.

---

## I. 입시 정보와 성적 분석의 분리 (Owner 지시 §7)

**대학 검색과 입시 정보는 환산 엔진과 독립적으로 이용할 수 있어야 한다.**

| 항목 | 설계 |
|---|---|
| `internal_admissions_analyze` | **운영 미설치 상태 유지.** 설치하지 않는다 |
| `internal_lab_capabilities().admissions_analysis` | **false 유지** |
| 환산 HTTP Gateway | 503 FEATURE_DISABLED 유지 |
| 공개 입결 공급 | **신규 read-only RPC `admissions_public_outcomes(p_university_id, p_campus, p_year, p_phase)`** — 기관 공표 사실만 반환. 학생 성적 입력 없음, 환산 계산 없음, 개인 식별 없음 |
| 화면 재사용 근거 | 기존 `expandAdmissionHistory()`가 **compact DTO v2/v3**(`routes`/`sources`/`metric_units`/`metric_rows`/`comparison_contracts`)를 펼친다. 신규 RPC가 **같은 DTO를 반환**하면 `admission_history_page`·`admission_history_graphs`·`admission_charts`를 **수정 없이** 재사용한다 |
| 필요한 클라이언트 변경 | `ServerAdmissionRepository`의 RPC 이름 allowlist에 신규 이름 1개 추가. 그 외 UI 변경 0 |
| 응답 크기 | 기존 compact DTO 계약 승계(서울 응답 3,143,134 → 545,122 bytes). 전 대학 무제한 응답을 허용하지 않는다 |

**공개 입결을 보기 위해 환산 엔진 전체를 활성화하지 않는다.** 모집인원·전형 정보·지원 자격·수능최저·공개 입결·입시 일정·모집요강은
검증된 자료가 확보되면 성적 분석과 **별도로** 제공한다.

### I-1. RPC 범위 정리

| 구분 | 내용 |
|---|---|
| 그대로 사용 | `universities` 검색 RLS, `student_target_universities` owner RLS, `my_application*`, `my_admission_day_event*`, `my_home_configuration`/`save_my_home_configuration`, `admin_admission_schedule*`, `internal_admissions_catalog`, lifecycle lock / 탈퇴 cascade |
| 신규 RPC 5개 (전부 read-only) | `admissions_search` · `admissions_university_detail` · `admissions_unit_detail` · `admissions_my_overview` · `admissions_public_outcomes` |
| 설치하지 않음 | `internal_admissions_analyze` |
| 변경 금지 | 논술 LAB RPC · 결제 · 환산 Gateway · 기존 bucket/권한 |

---

## J. 출시 단계 (Owner 지시 §9)

| 단계 | 범위 | 선행 조건 |
|---|---|---|
| **C0 — 자산 보존** | §A-4의 4개 경로 선별 편입, sha256·집계 재검증, 공통 데이터 기준 확정 | **다른 모든 단계의 선행 조건.** Codex 실행 |
| **C1 — 찾기·관리** | 대학·학과 검색 (02), 대학 상세 기본 (03), 목표 등록 시트 (05), 나의 입시 (01) | `universities` 확장 + `university_campuses` + `admission_units` 1단계, RPC `admissions_search`·`admissions_my_overview`·`admissions_university_detail` |
| **C2 — 맞춤·일정·위젯** | 맞춤 입시 정보 (F), 입시 일정 (06), 홈 `나의 입시` 위젯 해제 (07) | 일정 데이터 확대, 기존 매칭 규칙·설치 후보 패키지 활용 |
| **C3 — 전형 상세** | 모집단위 상세 수시/정시 탭 (04) | `admission_tracks`·`requirements` + 4,204값 반입 |
| **C4 — 확보 입결** | 공개 입결 제공 (기존 화면 재사용) | `admissions_public_outcomes` + 13,551지표 반입. **환산 엔진 활성화 없이** |
| **C5 — 성적 연계** | 내신·수능·논술 LAB 왕복 (08) | 각 LAB capability가 ON일 때만 버튼 노출 |

**기존 확보 데이터가 있는 범위에서 C1~C4를 병행 구축해도 된다.** 입결 4개 대학·모집 10개 대학은 이미 있으므로
C1 검색이 전국으로 열리기 전에도 해당 대학의 C3·C4를 먼저 붙일 수 있다.
**대학별 환산 및 합격 예측 때문에 입시 정보 서비스 출시를 지연시키지 않는다.**

**수익화:** 이번 단계에서 신규 결제·구독·유료화를 확정하지 않는다. 기존 무료 학습·성적 관리 정책을 유지하고,
[12/12 사용자 확보 우선·통합 프리미엄](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)의
신규 구독 HOLD를 그대로 둔다. 기본 대학 검색·공식 입시 정보는 무료 영역으로 설계하고, 향후 고급 분석과의 경계만 구조로 분리해 둔다.

**Track A/B 보존:** Track A(홈 내신 커스터마이징, 3개년 다운로드) / Track B(2000년 이후 자동채점) 브랜치와 코드를 변경하지 않았다.
내신 LAB v6를 재개하지 않았고, 학교별 기출·AI 응용 문제의 비공개 정책을 유지한다.

---

## K. Owner 결정이 필요한 사항 10건 — Claude 권장안 포함

| # | 결정 항목 | Claude 권장안 | 근거 |
|---|---|---|---|
| 1 | **데이터 기준 commit 확정과 보존 방식** | **`e782a722`를 유일 기준으로 삼고, §A-4의 4개 경로만 선별 편입(C0).** branch 전체 병합·cherry-pick 금지. 28.4 MB 단일 파일의 LFS/Storage 이관은 Codex가 저장소 영향 확인 후 별도 제안 | e782a722만 12파일 완전 superset. 출시 계열 `01d0c0dd`는 9파일을 떨어뜨렸고 모집 4,204값은 어느 출시 계열에도 없다 |
| 2 | **`internal_admissions_analyze` 운영 설치 여부** | **설치하지 않는다.** 대신 read-only `admissions_public_outcomes`를 같은 compact DTO v2/v3로 신설해 기존 입결 화면을 수정 없이 재사용 | Owner 지시 §7. 공개 입결을 위해 환산 엔진을 켜지 않아도 된다. UI가 이미 DTO와 분리돼 있다 |
| 3 | **진입 위치와 명칭** | **LAB 탭 네 번째 `입시 LAB`(`/lab/admissions`), 핵심 메뉴 3개(대학 검색·나의 입시·입시 일정).** 하단 탭 추가 0 | Owner 지시 §4 확정. MY 하위는 성적·설정 맥락이라 입시 정보가 묻힌다 |
| 4 | **목표 대학 상한과 UNIQUE 제약 교체** | **대학 기준 10개 / 목표 행(대학×모집단위) 기준 20개 / 한 모집단위당 관심 전형 5개.** 관심 대학의 기존 0–5 상한은 **관심에만 유지**. 단 그 전에 §G-1c의 `UNIQUE (user_id, university_id, admission_year)` 교체가 **필수** | 실제 수시 6회·정시 3회 구조를 고려. 현재 제약으로는 한 대학에 학과를 하나만 등록할 수 있어 상한 논의 자체가 무의미하다 |
| 5 | **관심/목표/지원 통합 범위** | **표시(읽기)만 통합, 물리 저장은 3구분 유지.** 저장은 **G-1a**(이미 허용된 `status='planned'` 사용 + `campus`·`unit_id` 확장) 권장. G-1b(신규 테이블)는 마이그레이션 영향이 커서 비권장 | Owner 지시 §3. 665행 일괄 전환 금지·7행·19행 보존을 충족하면서 테이블 추가 0·CHECK 변경 0. `internal_admissions_goals`가 이미 `student_target_universities`를 FK로 참조해 연결 다리가 있다 |
| 6 | **홈 위젯 명칭 변경과 release-hold 해제** | **`나의 대학 소식` → `나의 입시`로 개명하고 해제. 기본 비표시 유지.** 카드 id `university_news`는 **바꾸지 않는다** | 기존 사용자 홈 설정(`home_configuration_revisions` **647행**)이 card_id로 저장돼 있어 id 변경은 설정 유실 위험 |
| 7 | **일정 데이터 확대 범위** | **목표 등록 상위 20개 대학의 2028 수시·정시 공통 일정부터.** 전형별 세부 일정은 확정 모집요강 공개 후 | 현재 15건/9개 대학. 목표 집계(`student_target_universities` 665행)로 수요를 바로 알 수 있다 |
| 8 | **캠퍼스 정체성 7건 확정** | **건국(글로컬)·연세(미래)·단국(죽전/천안)을 먼저 확정하고, 국립 통합 대학 4건은 보류 유지.** 가천은 `캠퍼스 미확인` 라벨을 그대로 노출 | 앞 3건은 이미 입결·환산 데이터가 캠퍼스 단위로 존재해 확정 효과가 즉시 크다. 통합 대학은 법적 지위 확인이 선행 |
| 9 | **전문대학 포함 여부** | **1차 범위에서 제외.** 4년제 전국 전수를 먼저 채우고, 전문대학은 별도 출처·모집 구조 조사 후 결정 | 전문대학은 출처·학기제·모집 구조가 달라 같은 스키마로 덮으면 품질이 떨어진다 |
| 10 | **별칭 DB 이관** | **승인 권장.** 클라이언트 하드코딩 20개를 `universities.aliases`로 옮기고, 이관 후에도 클라이언트 fallback을 **한 릴리스 동안 유지** | 학과명 검색 확장과 같은 인덱스를 써야 하고, 앱 업데이트 없이 별칭을 늘릴 수 있다 |

---

## 기존 기능과 신규 기능의 경계

| 보존 (변경 0) | 신규 (Track C) |
|---|---|
| 하단 5탭, 홈 기본 표시 6종, 홈 커스터마이징 계약, card_id | LAB 탭 네 번째 `입시 LAB` |
| 관심 665행, 내신 목표 7행, 실제 지원 19행, 개인 D-Day 171행 | 목표 단계 신설, 캠퍼스·모집단위 공통 식별자, 복수 관심 전형 |
| 논술 LAB 구조·결제·26개 대학 478 시험 | 입시 LAB → 논술 LAB 단방향 링크 |
| 내신 LAB 성적·목표(`grades/targets` ON), 환산 OFF | 공개 입시 정보 영역(성적·환산과 독립) |
| 수능 LAB 성적 기록·직접 입력 | 수능최저 조건 표시(충족 판정은 조건부) |
| D-Day 매칭 규칙·revision·숨김/복원 | 목표 기반 일정 자동 수집 범위 확대 |
| 공개 입결 화면·그래프·비교 gate | 환산과 분리된 read-only 공급 경로 |
| 기존 로고 42개·provenance·42개 Catalog·universities 138행 | 전국 대학으로의 캠퍼스·지역·약칭·모집단위 확장 |

기존 기능을 삭제하거나 신규 서비스로 대체하지 않는다. 사용자 설정과 기존 데이터를 보존한다.
동일한 대학 정보가 여러 화면에 필요하면 같은 데이터 소스를 쓴다.

---

## 다음 단계

ChatGPT가 이 문서를 확인하고 디자인 목업 제작 → Claude/Codex 교차 검토 1회 → Owner 최종 확정 →
Codex가 C0(자산 보존)부터 실제 구현·데이터 구축. 불필요한 반복 리뷰는 하지 않는다. 확정 전까지 DRAFT다.

## 이번 작업에서 하지 않은 것

실제 APP/WEB 구현 0 · 운영 DB 변경 0(조회만) · RPC 배포 0 · 대규모 데이터 수집 0 · 유료 AI 호출 0 ·
신규 결제/구독 개발 0 · 운영 배포 0 · Track A/B 브랜치 변경 0 · 별도 인수인계 문서 0 · 자산 편입 실행 0(C0는 Codex 작업).
WEB 코드 현황은 로컬 체크아웃이 구버전이어서 **NOT_VERIFIED**다.
