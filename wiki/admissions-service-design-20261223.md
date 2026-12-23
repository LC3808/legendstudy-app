# 입시 LAB 서비스 설계 (TRACK C) — DESIGN FINAL

2026-12-23 · Owner 확정 V2 · 기존 설계 922dec44를 승계한 단일 명세. [Claude 목업 검토](admissions-mockup-review-claude-20261223.md)는 당시 검토 기록으로 보존하며 충돌 시 이 문서가 우선한다. 화면 기준은 Admissions_v2와 출시 계열의 실제 컴포넌트다. [Owner 결정](decisions.md#2026-12-23-입시-lab-v2-목표와-공개-정보)과 [구현·검증·미확보 범위](internal-lab-phase0-20261212.md#track-c-v2-20261223)를 함께 본다. 설계 확정과 운영 적용 승인은 별도다.

§A와 §H의 기존 확보량은 C0 편입 전 조사 시점의 비교표다. 현재 보존과 운영 상태는 §A-4와 구현 기록을 따른다.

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
| `internal_admissions_goals` | **7행 모두 삭제 상태** | 내신 LAB 목표. `catalog_id` → 규칙, **`target_university_id` → `student_target_universities(id)` ON DELETE SET NULL**(연결 구조가 이미 있다) |
| `essay_exams` | 478행 / **26개 대학** / 활성 21 | 논술 LAB |
| `grade_cutoff_references` | 3,486행 | 수능·모의고사 등급컷(입결 아님) |
| **모집단위 master** | **없음** | 테이블 0 |
| **공개 입결 테이블** | **없음** | 테이블 0 |
| **모집인원 테이블** | **없음** | 테이블 0 |

`internal_lab_capabilities()` = `{grades:true, targets:true, admissions_analysis:false, school_exams:false,
ai_generation:false, peer_comparison:false, personal_insights:false, revision:"20261212.1"}`.
**`internal_admissions_analyze` RPC는 운영에 설치되어 있지 않다.** 설치된 입시 RPC는 `internal_admissions_catalog`,
`internal_admissions_goal_*`, `internal_admissions_scenario_*`, `my_admission_day_event*`, `my_application*`,
`admin_admission_schedule*`뿐이다. 환산 OFF를 유지한다(§I).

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


### A-4. 자산 보존 DONE

C0는 e782a722의 네 경로 56파일을 eb62cf6c로 선별 편입했다. [SHA256 및 원문 확인 기록](internal-lab-phase0-20261212.md#입시-c0-20261223)을 승계한다. 당시 archive 2개는 발견되지 않았다. 재확보한 52건 중 27건만 기존 해시와 같다. 원문은 Git 외부에서 출처별 재배포 제한을 유지하며 반복 수집하지 않는다.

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

## B. 기존 기능 재사용

### B-1. 관심·목표·실제 지원

| 의미 | 저장·표시 계약 |
|---|---|
| 관심 | 기존 온보딩·MY의 관심 대학 최대 5곳. 목표라는 문구를 쓰지 않는다. |
| 입시 목표 | 독립 목표 구조 G-1b. 최대 20개 대학, 40개 모집단위, 단위당 관심 전형 5개. 지원 가능 횟수와 별개다. |
| 내신 계산 목표 | internal_admissions_goals에서 삭제되지 않고 연결이 유효한 항목만 조회한다. 조사 당시 7건은 모두 삭제 상태다. |
| 실제 지원 | 고3·N수생이 기존 지원 편집기에서 직접 기록한다. student_applications 및 student_application_events와 기존 합격·불합격·충원·등록 이력을 유지한다. |

목표 등록으로 지원서를 만들지 않는다. 대학·캠퍼스·모집단위·전형은 확인된 범위만 미리 채우고 최종 확인을 받는다. my_applications, my_application_save, my_application_event, my_application_events, my_application_delete 계약을 그대로 쓴다.

## C. 서비스 구조

APP은 홈 / 자료 / 학습 / LAB / MY를 유지한다. LabPage에서 논술·수능·내신 다음 네 번째 입시 LAB 카드만 추가한다. CreditBalanceCard, LabEntryCard, LabStatusBadge와 아이콘·상태 체계를 재사용한다. 진입은 `/lab/admissions`다. **나의 입시(기본) · 대학 검색 · 입시 일정** 세 메뉴를 둔다. 맞춤 정보는 나의 입시에서 제공한다.

WEB은 기존 공통 메뉴와 publicReleaseRoutes, 헤더·본문·모바일 레이아웃을 유지한다. Cloudflare Pages에 Next.js output export 및 trailingSlash true를 사용한다.

| 페이지 | 정적 경로 |
|---|---|
| 입시 LAB | `/admissions/` |
| 검색 | `/admissions/search/` |
| 대학 | `/admissions/university/?id=…&year=…` |
| 모집단위 | `/admissions/unit/?id=…&year=…` |
| 전체 관리 | `/admissions/my/` |
| 일정 | `/admissions/calendar/` |

대학·단위별 페이지를 별도 생성하지 않는다. 서버가 식별자와 학년도 범위를 검증한다. 무효·비활성 대상은 재검색으로 안내한다.

## D. 학생 동선

공개 검색 → 대학 또는 학과 상세 → 관심 등록 또는 목표 편집 → 나의 입시 → 공식 일정·개인 D-Day → 명시적 실제 지원 → 결과 기록. 공개 사실 조회는 로그인 없이 제공한다. 개인 기록은 인증 후 해당 사용자만 조회한다. 프로필 기반 대입학년도를 변경할 수 있으며 전환 시 이전 범위의 상세와 선택값을 섞지 않는다.

## E. V2 화면 계약

1. **나의 입시**. 관심 대학 수, 목표 대학 수·모집단위 수, 실제 지원 수를 나눠 표시한다. 대표 목표는 가장 가까운 공식 일정순으로 한 열에 최대 3개를 보여 준다. 일정이 없으면 뒤에 둔다. 전체 보기, 목표 추가, 다가오는 일정과 최근 변경을 연결한다. 빈 상태에는 다음 행동을 둔다.
2. **검색**. 입력 하나와 대학·학과 탭을 쓴다. 대학명·약칭·캠퍼스·지역·학과·모집단위·계열의 확인된 값만 매칭한다. 대학명 또는 모집단위명 우선, 동률은 고정 식별자순으로 20건씩 조회한다. 목록 응답에서 입결·전형 본문을 제외한다. 상세 미확보 대학도 선택할 수 있다.
3. **대학 상세**. 기존 공식 로고 또는 중립 아이콘, 캠퍼스·지역·공식 홈페이지·입학처, 학년도별 모집단위와 일정, 관심 및 목표 동작을 제공한다. 캠퍼스 미지정과 자료상 캠퍼스 미확인을 구분한다.
4. **모집단위 상세**. 수시·정시·입결을 구분한다. 학과와 실제 선발 단위가 다르면 함께 적는다. 일반전형을 우선하고 지역인재·농어촌·기회균형 등은 세부 전형으로 접는다. 수시는 인원·자격·요소·최저·학생부, 정시는 군·영역별 반영·제한·가산점·영어와 한국사를 검증된 범위만 표시한다. 각 사실에 자료 유형·기준 학년도·출처·확인일을 연결한다.
5. **목표 편집**. 대학만, 공식 단위 선택, 직접 입력을 구분한다. 전형은 해당 공식 단위만 선택한다. 저장 중 중복 입력을 막고 실패 시 입력을 유지한다. 기존 중복은 편집으로 안내하고 revision 충돌 시 최신본을 불러온다. 삭제는 확인 후 처리한다.
6. **입시 일정**. 공개 검증된 일정만 제공한다. 한국 시간 기준 시작일·시각과 종료일·시각을 구분한다. 시간 미발표를 자정으로 추정하지 않는다. 개인 D-Day는 기존 마감 기준과 숨김·복원 설정을 따른다. 대교협 공통 기간을 개별 대학 마감으로 자동 등록하지 않는다.
7. **홈 나의 입시**. 기존 university_news ID와 설정 revision, 기본 숨김을 유지한다. 대표 대학·학과와 추가 목표 수, 공식 일정·D-Day·최근 변경은 실제 자료만 표시하고 LAB으로 연결한다. Home Editor의 표시·숨김·순서·초기화·재조회·저장 오류 처리를 재사용한다. 실제 연결 검증 전 release-hold 유지.
8. **성적·논술 연계**. 성적 입력은 기존 내신·수능 LAB에서 한다. 내신 교과·종합 및 정시 분석은 각 LAB의 후속 기능이다. 입시 LAB에서는 검증된 결과만 참조한다. 활성 논술 대학만 기존 준비 화면으로 연결한다. 첨삭권·결제·평가 엔진은 유지한다.
9. **화면 상태**. 로딩·빈 값·오류·재시도·인증 필요·삭제 확인을 분리한다. 작은 화면·큰 글자에서 긴 학과명과 출처를 줄바꿈한다. 표·그래프에는 지표명·단위·비교 제한을 텍스트로 제공하고 색에만 의존하지 않는다.

## F. 맞춤 입시 정보 — 결정론적 규칙

### F-1. 우선순위 규칙 (자료 확보에 따른 적용 순서)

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

## G. 데이터 구조

### G-1b. 별도 입시 목표 확정

student_target_universities의 **UNIQUE NULLS NOT DISTINCT (user_id, university_id, admission_year)**, 관심 CRUD·RLS, 기존 삭제 트리거와 내신 목표 RPC를 보존한다. 665행을 일괄 변환하지 않는다. admissions_my_overview는 본인의 관심·입시 목표·활성 내신 목표·실제 지원을 구분해 읽는다.

admissions_goals의 활성 키는 사용자·대학·학년도·캠퍼스·모집단위·정규화한 직접 입력명이다. NULLS NOT DISTINCT로 미지정 중복을 막는다. 직접 입력은 공백과 대소문자를 정규화하고 다른 이름은 따로 둔다. 대학만 등록하면 모집단위 수를 차감하지 않는다. 전형 ID는 단위 소속과 중복을 검증한다. 서버와 두 클라이언트가 §B-1 상한을 적용한다.

admissions_goal_save와 admissions_goal_delete는 auth.uid(), 계정 잠금, 요청별 안정된 UUID, 기대 revision과 활성 고유 인덱스로 동시 요청과 재시도를 처리한다. 클라이언트의 직접 쓰기를 차단하고 삭제 표식은 조회에서 제외한다. 기존 회원 탈퇴 PERSONAL 처리와 auth 사용자 삭제를 승계한다.

### G-2. 기존 대학·일정 확장

기존 universities.id에 admission_university_info와 admission_campuses를 연결한다. admission_schedule_events에 APPLICATION_PERIOD, DOCUMENT_SUBMISSION, ADDITIONAL_RESULT 및 STAGE_RESULT 단계, start_date·start_time을 추가한다. event_date·event_time은 마감 계약이다. application_schedule_links, student_schedule_preferences, day_targets, 관리자 revision·중복 검사와 기존 일정 RPC를 유지한다.

### G-3. 공개 데이터

admission_units는 학년도·대학·캠퍼스 범위를 가진다. admission_tracks에 전형·모집값과 출처, admissions_history에 단위별 공개 입결 DTO를 둔다. 과거 입결의 학년도 연결은 검증된 동일 범위에만 허용한다. 출처 미확인 캠퍼스를 대학 대표 캠퍼스로 대체하지 않는다.

### G-4. 학년도별 변경 이력과 품질 관리 (후속 스키마 목표)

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
5. **Learning / Decision / Outcome 분리** — 관심(선호) · 목표·내신 목표(Decision) · 실제 지원과 결과(Decision+Outcome) · 공개 입결(기관 공표 사실)을 섞지 않는다. 공개 입결은 합격자 개인 레코드가 아니다. **§B-1의 구분이 이 항목의 직접 적용이다.**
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

### H-3. 갱신 구조 (운영 연결 전 목표)

- 기존 `ingestion_ops`(config/runs/observations/changes 1,748행) Worker 패턴과 `tool/internal_admissions/acquire.py`를 재사용한다. 신규 운영 인프라를 만들지 않는다.
- 주기: 원문 URL `sha256` 변경 감지 → `admission_sources`에 새 revision append → 영향 받는 `admission_units`/`tracks`를 `needs_review`로 표시 → **관리자는 예외만 확인**.
- 전수 수기 입력 구조를 만들지 않는다. 기존 WEB 관리자 `/admin/admission-schedules/`에 `/admin/admissions/sources`·`/admin/admissions/review`를 같은 AdminSurface로 덧붙인다.
- 자동 확정 금지: 전형 요소·반영 비율·수능최저·환산식은 수집은 자동, **공개는 검수 후**.

---

## I. 입시 정보와 성적 분석 분리

공개 읽기 RPC는 admissions_search, admissions_university_detail, admissions_unit_detail, admissions_public_outcomes(p_unit_id, p_year), admissions_calendar로 나눈다. 전체 입결은 검색에 싣지 않는다. compact DTO v3의 routes, sources, metric_units, metric_rows, comparison_contracts를 기존 APP expandAdmissionHistory 및 표·그래프로 연결한다. WEB도 같은 지표와 제한을 따른다. 학생 성적·개인 식별 없이 이용한다.

internal_admissions_analyze 운영 미설치, admissions_analysis false, 환산 Gateway 비활성을 유지한다. 성적 분석·예측을 공개 입결의 조건으로 만들지 않는다.

## J. 구현 및 출시

C0 보존 완료. 공통 식별·저장 계약 위에서 C1 검색·관리, C2 맞춤·일정, C3 전형, C4 공개 입결을 병행하고 C5는 기존 LAB을 연결한다. Track B **2015년 이후** 자동채점(현재 2015~2026), 최근 3개년 다운로드, Track A·APP95·내신 v5·기존 WEB을 보존한다. 검증한 자료부터 단계적으로 공개한다. 내신 v6·학교 기출·유료 AI·신규 결제는 진행하지 않는다.

운영 SQL은 사전·적용·사후·원복을 격리 검증하고 Owner 승인 후 진행한다. 동일 QA 계정으로 APP 등록→WEB 읽기→WEB 수정→APP 읽기, 관심·지원·결과·일정·D-Day·기존 LAB을 확인한다. QA 생성분만 정리한다. 양 OS 실기기와 WEB 반응형·접근성 검증, APP95 상태 확인 후 버전 결정, 빌드·업로드·제출·승인·출시를 따로 기록한다.

## K. Owner 확정 사항

| 항목 | 결정 |
|---|---|
| 1. 보존 | e782a722 선별 편입 완료. 기존 브랜치 전체 병합 및 원문 재배포 금지 |
| 2. 환산 | OFF. 공개 입결 읽기 독립 |
| 3. 진입 | LAB 네 번째 입시 LAB, 세 메뉴와 나의 입시 기본 진입 |
| 4. 상한 | 관심 5곳 별도, 목표 대학 20곳·모집단위 40개·단위별 전형 5개, 대표 3개 |
| 5. 저장 | G-1b. 관심 UNIQUE 유지, 삭제 내신 목표 미노출, 읽기만 통합 |
| 6. 홈 | university_news 재사용, 나의 입시, 기본 숨김 및 검증 전 출시 보류 |
| 7. 일정 | 수요 순으로 확대. 공통 기간·대학별 확정·개인 일정 구분 |
| 8. 캠퍼스 | 공식 확인분만 구분. 통폐합·미확인 보류 |
| 9. 전국 검색 | 4년제 우선, 전문대는 공식 기본 정보 확보에 따라 검색부터 단계 확대 |
| 10. 별칭 | 기존 20개 공통 DB 이관과 구버전 fallback 유지 |
