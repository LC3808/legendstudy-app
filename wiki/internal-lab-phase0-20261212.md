# 내신 LAB Phase 0 — 기존 자산 조사 및 서비스 설계

**최신 Owner 결정: Codex 단독 통합 구현 책임·촬영 및 여러 과목 일괄 입력 우선.** [통합 구현·실측 검증](#integrated-milestone-12--2026-12-12)이 현재 기준이다. Claude 작업은 종료됐고 c211e9a0의 화면 패턴을 선택 통합했다. 아래 Phase0/설계 대기 및 첫 M1 기록은 시점별 이력이며 현재 개발 차단 조건이 아니다.

> **과거 설계 우선 결정 — 이후 실제 개발 승인으로 대체:** Owner는 [Phase1A–C 상세 아키텍처·데이터 계약](internal-lab-system-spec.md)을 우선 검토한다. 기존 Phase0 완료와 아래 구현 후보는 보존한다. 추가 Backend/제품 구현, 진접고 성적 전수OCR·엑셀 재작업, 실제 학생자료 반입은 HOLD. 운영 DB·공개·유료 AI·결제 적용 금지.

검증일: **2026-12-12 KST**. 범위: A–O 조사·설계, 공식 Wiki 기록. 제품 구현·운영 Migration·콘텐츠 공개·AI 유료 실행·결제 활성화·배포 **0**. Phase 0 문서 설계와 코드/운영 메타데이터 조사는 DONE, 실제 서비스는 미구현이다. 다음 구현 범위는 Owner 검토 후 확정한다. 셀티 조사만 HOLD이며 프로젝트 전체 HOLD가 아니다.

## 기준과 보존 경계

- 공식 Wiki 시작 기준 `origin/main` = `22f2d9a997e16f316f3eda03824d67822545cb76`, 원격 fetch 성공. 별도 `codex/internal-lab-phase0-20261212`, 별도 worktree `~/.codex/worktrees/internal-lab-phase0/레전드스터디 앱`에서 문서만 작업했다.
- 출시 APP88 소스 `08345b69b1d71c9038be50767bd849a7354d2b8e`는 main ancestry에 존재한다. [출시 기록](pdf-white-screen-hotfix-20261117.md)을 유지한다.
- APP90 제품 소스 `59aaab2f0810bdd531911b5ba59e27695a99383c`. 브랜치 읽기 시 HEAD `850032e4588eeacb99eec8a7a9ba27c073148327`는 이후 문서 변경 포함이며 제품 소스와 구분한다. [기존 릴리스 기록](app-release-89-preparation-20261125.md)의 양OS 1.0.8(90) BUILT/UNRELEASED, RELEASE_CONFIRMATION_PENDING 유지.
- 오답노트 읽기 기준 `codex/wrong-note-phase2-quality` = `0d50ecb824fa9a787d59c0c808f5874022f57b6a`. 해당 worktree/branch 수정·병합0. [Claude 후속](task03-mixed-scoring-20261111.md)의 WN-2 외부 E2E 및 WN-3/7 미검수 범위를 완료로 바꾸지 않는다. 기존 지시서 후속 진행은 독립 작업으로 유지한다.
- APP90 전달 폴더의 실제 파일 SHA256 재확인: AAB `37a42be7bbb71bfc69cbe5d38f4e4318af1a03defc89d30b89b359cf033a3482`, IPA `85041469df05b11c62c1da6d426e63ac195b595b271e2a7ce2093254015defda`. 기존 기록 일치, 재빌드·재서명0.
- 운영 조회는 LegendStudy 프로젝트 `stlhijzpjfgwwdgunlsd`의 information_schema 및 subjects 분류 집계 SELECT만 수행했다. 개인 성적/학생 원본 조회0. 테이블 존재는 RLS·RPC·실서비스 E2E 검증을 뜻하지 않는다.
- [장기 데이터 전략](longitudinal-learning-admissions-data-strategy.md), [학업 로드맵](roadmap-academic-analytics.md), [공통 아키텍처](product-architecture.md), [플랫폼 경계](product-platform-boundaries.md), [수익모델](roadmap-monetization-and-in-app-learning.md)을 계승한다. [Taxonomy HOLD](day-9-subjects-taxonomy.md)는 seed/병합/운영 적용하지 않는다.

## A. 기존 내신 LAB 구현 현황

APP90 `lib/app/router.dart`의 `/lab/school-record`는 `LabComingSoonPage`, `/lab/school-scores`는 `SchoolScorePage`다. `lib/features/lab/score_summary.dart`에서 후자는 “내신 성적 입력과 상세 분석은 아직 지원하지 않아요.”만 표시한다. MY의 내신 진입도 준비 중이다. 입력/추이/사진 성적표/대학 환산/학교 기출/맞춤 생성/포인트 서버 계약은 현재 구현으로 확인되지 않았다.

운영 public 메타데이터에는 내신 성적 전용 테이블, 학기별 성적표, 대학별 환산 규칙·입결 모델, 기여 포인트·통합 구독 테이블이 없다. 기존 `exams`의 school_assessment 타입은 메타데이터 확장점이지 학교 기출 서비스 완성의 증거가 아니다. 기존 `subjects.curriculum_version` 컬럼만으로 교육과정 Catalog 완성이라고 보고하지 않는다.

## B. 재사용 가능한 코드 및 실제 DB

아래 APP 경로는 위 APP90 읽기 기준, 오답 경로는 별도 오답 HEAD 기준이다. main에는 미출시 제품 파일 전체가 없을 수 있으므로 해당 branch/SHA로 읽는다.

| 자산 | 실제 근거 | 재사용 범위와 신규 필요 |
|---|---|---|
| 학교/NEIS | `lib/features/school/data/neis_school_repository.dart`, `domain/school.dart`, `supabase/functions/neis/`; 운영 profiles의 neis_office_code/neis_school_code | 교육청+학교 코드 쌍 재사용. 학교명으로 식별하지 않음. 기존 NEIS 프록시/검색 재사용; 역사적 학교 소속 snapshot은 신규 |
| 교과/과목 | 운영 subjects 23행, taxonomy_version=v1, curriculum_version 모두 NULL; exam_subjects의 원문명/매핑상태/복합 version | 기존 ID 유지. 교육과정별 내신 전체 과목·이수/평가속성은 별도 승인된 확장 필요. 과거 HOLD 후보 자동 승격 금지 |
| 교육과정 | exams.curriculum_version, subjects.curriculum_version와 Wiki의 source-gated 정책 | 컬럼만 존재. 공식 교육과정별 과목 Catalog와 평가체계 규칙/근거는 신규 |
| 대학 | `lib/features/universities/data/university_repository.dart`, 운영 universities(id,name,slug,is_active) | 대학 ID/검색/관심대학 재사용. 대학 master와 연도별 모집단위 분리 |
| 학과/전형/입시 | 운영 student_target_universities, student_applications의 intended_division은 text; admission_schedule_events/revisions는 일정·출처·revision | 독립 학과 master·전형별 환산·합불확률 엔진으로 오인 금지. 공식 모집단위/전형/입결 Catalog 신규. 관심·지원·일정 identity 연계 |
| 수능 채점/성적 | `lib/features/study/scoring/`, `lib/features/lab/mock_results_panel.dart`; 운영 mock_exam_attempts/answers/result_snapshots, mock_grade_derivations/policies | 소수점 정확도·등급 근거/추정 구분·서버 기록·계정 격리 패턴 재사용. 내신을 모의고사 attempt로 위장 저장하지 않음 |
| 오답노트 | `lib/features/wrong_notes/wrong_notes.dart`, `wrong_note_host.dart`, `supabase/candidates/wrong_note_phase2/` | own RLS/CAS/멱등 event/삭제 경계 재사용 후보. 미배포 candidate이며 신규 내신 rollout 의존성으로 강제하지 않음 |
| 문항 추출 | `tool/wrong_note_content/{inventory,pilot,refine,review}.py` | 원본 hash·문항/공통지문 좌표·manifest·검수 revision 재사용. pilot은 PyMuPDF 텍스트/2단 후보 추출, 임의 학교 스캔 정확도 보장 없음 |
| 사진 OCR | `lib/features/essay/answer_ocr.dart`, `answer_image_crop.dart`, Android AnswerOcrBridge·iOS Vision | 촬영·크롭·온디바이스 텍스트·사용자 확인/owner guard 재사용. 1장 텍스트 보조이며 표 성적표/여러 페이지/원근 보정/수식 구조화 신규 |
| PDF/이미지 | `lib/features/resources/data/{ephemeral_pdf_loader,pdf_download}.dart`, `presentation/pdf_viewer_page.dart`; Math source/extraction artifact 테이블 | Native 보기·다운로드·권한 확인 패턴 재사용. 새 업로드/정렬/파일 안전 검사·private 파생물 저장 신규 |
| AI/Worker | `tool/essay_lab/live_worker.py`의 provider binding/adapter/telemetry/checkpoint; 운영 essay_ai_processing_runs 및 Math 추출 구조 | 작업 claim·실패/불명 결과·모델/프롬프트 version·토큰 기록 패턴. 논술 평가 payload/RPC에 새 작업을 억지 삽입하지 않고 공통 실행 계층에 job kind 추가 설계 |
| 결제/이용권 | `lib/features/billing/`, `lib/features/credits/`; 운영 credit_accounts/grants/transactions, payment_orders/events/operations | 기존 원장의 grant/예약/정정/멱등성과 영수증 검증 패턴만 재사용. 논술 Credit과 포인트 잔액 분리, 통합 구독 entitlement 신규 |
| 인증/탈퇴 | `lib/core/supabase/supabase_providers.dart`, `lib/features/auth/`; auth.users·profiles·account_deletion_requests | APP/WEB 동일 identity와 account_service_allowed 경계. 신규 원본/파생물/작업/캐시 삭제 확장 필요 |
| 배지/학습 | `lib/features/badges/`, study_sessions, 기존 배지 Wiki의 독립 엔진 | 의미 있는 학습 완료 event만 향후 연결. 자료 업로드·포인트·동의=배지 자동 지급 아님. 배지/공부시간을 합격확률 입력으로 사용하지 않음 |

운영 확인 상세: universities는 학과/전형 필드가 없고 profiles는 입학연도/교육과정 필드가 없다. mock_exam_result_snapshots에는 actual_grade, grade_best/worst, grade_kind, grade_basis, cutoff_revision, input_method가 있어 실제/추정 구분을 보존해 연계 가능하다. credit_transactions에는 idempotency_key/reversal_of/balance_delta/reserved_delta가 있다. 신규 포인트 구현 완료를 의미하지 않는다.

정정: [database](database.md)의 subjects “not applied”는 초기 설계 기록과 현재 운영이 다르다. 이번 SELECT 결과 v1 23개를 확인했다. 현재 대학·과목·성적 존재를 전체 migration 적용 또는 모든 API 가동으로 확대하지 않는다.

## C. 셀티 자산 — Owner 결정으로 조사 HOLD

초기 조사: 접근 가능한 LC3808 GitHub 8개 저장소 이름에 Celty/셀티 없음. 로컬 Documents/Desktop/Downloads/development에서 Celty/셀티 파일명 검색 결과 없음. 이는 임의 이름의 압축파일/외장백업/다른 계정 저장소까지 없다는 증거가 아니다. 타 프로젝트 코드·비밀키는 열지 않았다.

**2026-12-12 Owner 후속 결정:** 과거 AWS EC2/저장소 삭제로 소스·데이터 대부분 유실 추정. Owner가 직접 로컬/백업을 찾을 예정이다. 셀티 조사·복구 HOLD, AWS 재가동·복구 시도 금지. 셀티 확보는 내신 LAB 선행 조건이 아니다. 최신 입시제도·공식 대학 전형 자료로 설계를 계속한다. 향후 확보 시 환산식/전형/입결/성적모델/확률 방식/DB/UI의 재사용 가능성을 별도 검토한다. 과거 로직·데이터를 최신 입시에 자동 적용하지 않는다. 추가 자료 요청/복구 작업은 이 결정으로 중단한다.

## D. 신규 개발 범위와 공통 아키텍처

공통 Backend는 기존 LegendStudy Supabase identity/Storage와 서버 API를 사용한다. Flutter Native APP과 WEB은 동일 성적·시험·문항·생성·권한 계약을 호출한다. DB/생성 엔진을 플랫폼별로 복제하지 않는다. Muselry 코드/DB/OAuth/비밀/배포와 완전 분리한다.

신규 도메인: 학적/성적 revision, 대학 전형 규칙/검증된 계산기, 학교 시험 occurrence와 기여/검수, 멀티모달 문항 콘텐츠, 생성 작업·품질 판정, 포인트 원장, 무료체험·프리미엄 entitlement. 기존 resource/subject/university/user를 연결하고 동일 원본·문항·결제 데이터를 무조건 새 시스템으로 복제하지 않는다. 초기에는 같은 DB 안의 역할·테이블 경계와 제한된 큐를 사용하고 별도 warehouse는 만들지 않는다.

### 저장 선택 전 일곱 보존 질문

| 질문 | 이번 설계 답변 |
|---|---|
| 1. 어떤 사실과 시점인가 | 성적 발표/시험일/입력일/정정일, 업로드/검수/기여 승인일, 생성/결과 노출일, 원장 거래일을 별개 기록. 학년도·학기·입학 cohort 포함 |
| 2. 원본 재현 가능한가 | 성적 입력 revision/확인한 OCR 결과, 시험 원본 hash/page, 공식 규칙 PDF 위치·revision, 입력/모델/prompt snapshot으로 재현. 삭제 이후 재현 제한 명시 |
| 3. UPDATE 손실은 | 과목 성적·전형·검수·포인트는 revision/event와 current projection 분리. 정정은 supersedes, 포인트는 반대 거래; 원본 파괴 UPDATE 금지. 삭제 권리는 불변성보다 우선 |
| 4. 동일 학생인가 | auth.users.id 단일 주체. 전학/졸업 후에도 당시 NEIS 쌍·입학연도·교육과정 snapshot을 덮어쓰지 않음 |
| 5. Learning/Decision/Outcome | 성적/학습은 Learning, 목표·가상 시뮬레이션·지원은 Decision, 실제 합불은 Outcome. 점수·예측·합불을 섞지 않음. 포인트는 별도 거래 사실 |
| 6. 권한/보관은 | 자기보고·사용자확인·외부검증 구분. 개인 파일/성적은 own access, 최소수집/목적/보관 기간/탈퇴 삭제 대상. 학교 선택만으로 교사 열람 권한 부여하지 않음 |
| 7. 파생값 원본 혼동은 | 평균·환산·지원구간·생성 문제·AI 설명은 derived. 입력 revision/공식 source/rule/model/불확실성 보존. 숫자는 deterministic 계산, LLM은 검증 결과 설명만 |

## E. 내신 성적 데이터 모델

아래 이름은 논리 모델 제안이며 SQL/Migration이 아니다. 실제 타입·RLS·index는 구현 승인 후 검토한다.

| 엔터티 | 핵심 필드/관계 | 불변·검증 계약 |
|---|---|---|
| academic_context_revision | id,user_id,entry_year,academic_year,grade,semester,NEIS office/school,curriculum_code,assessment_scheme_id,effective_at,recorded_at,supersedes | 입학연도는 초기 후보 선택에 사용; 전학/유급/복학/편입/외국교육 등 예외는 확인된 context. profiles 현재 학교만으로 과거 성적 재작성 금지 |
| assessment_scheme_revision | curriculum,entry_cohort,subject_category,allowed_fields,rank_scale(5/9/not_applicable),achievement_scale,source_id,revision | 법정/공식 평가 항목 근거, 적용기간. 5/9 단순 선형환산 없음 |
| transcript_revision | id,user_id,context_revision,source_kind(manual/photo/pdf),source_asset_id?,published_on?,recorded_at,confirmed_at,verification_scope,supersedes | OCR 초안과 확정 성적 분리. 사용자 확인은 문서 진위 인증 아님 |
| course_result | transcript_revision,course_key,subject_id?,taxonomy_version?,raw_subject_name,curriculum_subject_ref?,course_category,units?,credits?,raw_score?,maximum_score?,mean?,stddev?,rank_grade?,achievement?,enrollment_count?,extra_evaluations | 과목 ID 미매핑이면 원문 보존·집계 보류. 동일 이름 다른 과목/분반/이수 회차 구분. 단위/학점 구분, raw scale 보존 |
| metric_snapshot | user_id,input_revision_set,metric_version,filter,weights,missing_policy,value,unit,computed_at | 재생성 가능한 cache. 성적 원본 대체 금지 |
| grade_scenario | owner,base_revision_set,target_terms,assumed_courses/grades/credits,rule_revision,result | 가정값은 실제 성적에 저장하지 않음 |

성적 입력: 학년→학기→과목, 직접 입력 또는 사진/PDF→필드별 원본 영역 대조→사용자 수정→확인 저장. 과목 평균·표준편차·성취도·수강자수·이수상태 등은 해당 평가체계에서 허용되는 항목만 표시한다. 없는 값은 0이 아니라 NULL+missing_reason(not_reported/not_applicable/unreadable/unknown). 추가 항목은 versioned field registry로 허용 키/타입을 제한하며 자유 JSON에 의미를 숨기지 않는다. 성취도 분포, 석차/동석차, 미이수/대체이수 등은 공식 서식 확인 후 scheme에 추가한다.

서버 검증: 등급 범위·raw_score≤maximum·stddev≥0·단위/학점 양수(적용 항목)·수강자수 양의 정수. 불명값을 임의 보완하지 않는다. 정정은 expected_revision/CAS, 같은 request_id 재시도는 같은 결과. 여러 기기 충돌 시 양쪽 draft를 보존하고 사용자 재확인. 계정 변경 중 응답은 다른 사용자에게 적용하지 않는다.

학기별 추이/주요 교과 평균은 같은 체계/동일 정의의 비교 가능한 성적만 계산한다. 기본 표시 후보는 학점가중 평균 `sum(grade*weight)/sum(weight)`이나 가중치/대상 교과를 명시하고 **대학 환산점수로 부르지 않는다**. missing 포함률/과목수/이수량을 함께 표시; 성취도 전용 과목과 5/9 등급을 평균으로 합치지 않는다. 목표 시뮬레이션은 가능한 과목/학점/등급 범위 안에서 계산하며 달성 불가능이면 그대로 알린다.

공식 기준 확인: 교육부는 2028 대입을 2022 개정 교육과정·내신 5등급 체제로 안내한다([교육부 자료](https://www.moe.go.kr/boardCnts/viewRenew.do?boardID=294&boardSeq=103113&lev=0&m=020402), 2026-12-12 열람). 입학연도 하나로 모든 과목 평가 항목을 확정하지 않고 공식 교육과정/학교 성적표/전형별 예외를 version으로 관리한다. 개별 대학 2028 세부 환산식 전수 확보는 다음 단계다.

## F. 대학 합격 가능성 분석 구조

`공식 모집요강/정정공고 → source archive/hash/page → 대학·캠퍼스·학년도·모집단위·전형 revision → 검수된 규칙 DSL → deterministic 환산 → 근거 기반 비교 → 설명`.

공식 대학 소스 확보 시작점(2026-12-12 열람): [서울대 2028 시행계획 공지, 2026-04-30](https://admission.snu.ac.kr/undergraduate/notice?bbsidx=168854&md=v), [연세대 서울 2028 시행계획 공지](https://admission.yonsei.ac.kr/seoul/admission/html/counsel/noticeView.asp?BBS_NO=3493&s_code=BBS_SUBJECT&s_data=2&s_page=1&s_type=). 시행계획/예고/최종 모집요강/정정공고를 다른 source stage로 기록한다. 공지 존재 확인을 전체 환산식 추출·검증 완료라고 보고하지 않는다. 구체적 지원 연도에 맞는 최종 요강과 수정공고 재확인이 계산기 공개 조건이다.

규칙 엔터티: admission_cycle, university_id, campus, division_code/name_snapshot, track_code/name, rule_revision, effective/published/verified_at, source_url/hash/pages, previous_revision. 학과 통합/분리/이름 변경을 연도별 mapping으로 관리한다. 입결은 모집단위/전형/연도·모집인원/경쟁률·최종등록/합격 등 모집단 정의·평균/50%/70% cut 등 통계 정의·점수척도·표본수/미공개·원본출처를 보존한다. 입결 수치만 같다고 다른 전형을 합치지 않는다.

규칙 DSL(실행 가능한 임의 코드 아님)은 반영 교과·필수/선택/상위 N 과목, 학년 가중, 단위/학점, 진로선택 성취도/분포, 과목별 환산표, 이수요건, 동점/결측/반올림 단계, 지원자격 및 수능최저를 표현한다. allowlist operator만 지원; 지원 불가 공식 규칙은 수동검토 상태로 둔다. AI가 규칙을 읽더라도 검수·공식 예제와 대조 전 활성화하지 않는다.

계산 결과에는 입력 성적 revision 목록, 적용/제외 과목과 이유, 단계별 산식·반올림 전후 값, 규칙 revision·원문 페이지, 부족한 필드, 계산기 version을 남긴다. 최신 정정공고는 새 revision이며 기존 결과를 덮어쓰지 않는다. 공식 예시·경계값·소수점·동점·과목 누락·진로선택·5/9·예외 학적 테스트가 통과한 대학/전형만 공개한다.

수능 연계는 기존 result snapshot ID와 grade_kind/basis/revision/입력방식을 읽는다. 실제 수능 성적표 확인 데이터와 모의고사/연습 채점을 구분한다. 모의고사로 수능최저를 평가하면 **가정 시뮬레이션**이며 실제 충족 판정이 아니다. 영어/한국사/탐구 조합·합산/평균/절사 규칙은 전형 revision에 속한다. 부족하면 unknown, 부적격으로 단정하지 않는다.

결과 수준: (1) 공식 환산 계산 (2) 조건 충족/미충족/확인불가 (3) 비교 가능한 전년도 공식 입결 대비 차이 (4) 검증된 방법이 있을 때만 지원 참고 구간 (5) 확률은 별도 MODEL/EVIDENCE GATE. 학종/면접/논술 정성 요소를 내신만으로 합격 판정하지 않는다. 과거 cut을 그대로 안정/적정/소신이나 확률로 변환하지 않는다. 구간 명칭/임계값도 검증 전 미확정. Outcome 자료와 시간분할 holdout/calibration/연도 drift/결측 편향 검증 없는 확률은 제공하지 않는다.

## G. 학교별 기출문제 모델과 공개 경계

| 엔터티 | 필드/관계 |
|---|---|
| school_exam | id,NEIS pair,academic_year,grade,semester,standard_exam_type,raw_exam_name,exam_date?,subject_id/taxonomy,raw_subject,curriculum,course_instance?,publisher/textbook_edition?,scope_text/structured_scope |
| exam_material_revision | exam_id,revision,role(question/answer/explanation),source_asset_id,contributor_id,submitted_at,supersedes,identity_status,quality_status,rights_status,publication_state |
| source_asset/page | immutable hash,size,mime,original name,private storage key,page ordinal,dimensions,orientation,transform_revision,source/rights evidence,original_publication_state |
| question_content_revision | exam_revision,local_number/subnumber,type,stem/choices/answer/explanation blocks,shared_passage refs,asset regions/formula/table/graph/map refs,points?,extraction_version,review_revision,derived_publication_state |
| contribution/review_event | contributor,material revision,kind(new/missing_page/answer/correction),evidence,decision/reviewer/reason,revision,occurred_at,request_id |
| private_material | owner,asset_id,kind(textbook/handout/activity/notes/scope),scope links,access=owner_only |

기존 content_items/resources는 공개 검색 projection과 원본 전달에 연결한다. school_exam 전용 확장과 existing exams.school_assessment의 상세 연결은 다음 schema 검토에서 기존 제약을 확인해 하나의 occurrence만 유지한다. 동일 시험에 문제/정답/해설을 다른 시험으로 만들지 않는다. 표준 시험 유형(midterm/final/performance/other)과 실제 명칭(예: 1차 지필평가)을 함께 보존한다. 출판사는 선택 항목이며 미상/교재 없음 구분.

중복: bytes SHA256 exact hash와 페이지별 hash는 파일 중복, NEIS+학년도+학년+학기+시험유형+과목+회차는 후보 검색 키다. 다른 촬영본은 perceptual/text fingerprint로 검수 후보만 만들며 자동 동일 판정 금지. 분반/재시험/동일 번호의 다른 문제를 허용한다. canonical exam + aliases/merge event로 검수된 동일성만 연결하고 원본/기여 이력을 보존한다. 동시 등록 최종 확정은 canonical lock+unique contribution award key로 중복 지급 차단; 누락 페이지/해설 보완은 독립 검수 가능한 delta다.

무료 열람/다운로드: 학교·학년도·학년·학기·유형·과목 검색, 우리 학교 우선(사용자 프로필 또는 Guest 선택), 자료 없음이면 관련 타학교 결과로 확장. 동일 교육과정/범위를 우선하되 다른 학교 시험을 동일 난도로 보증하지 않는다. 검수 완료 AND 권리 허용 AND 해당 원본/파생물 각각 공개 가능할 때만 제공한다. 로그인/포인트/구독으로 기존 무료 자료 접근을 막지 않는다.

## H. 사진·PDF 인식 및 검수 파이프라인

1. 카메라/다중 사진/PDF 업로드 의도 생성. 인증/owner/목적/용량 제한 확인, private staging으로 업로드. 파일 형식 signature·손상·암호화 PDF·악성/과대 페이지·픽셀·압축폭탄 차단. 명단/이름·연락처 등 개인정보 탐지 후 마스킹 검토.
2. 원본 hash와 페이지 순서 고정. EXIF 회전·원근/기울기 보정은 파생 이미지로 생성하고 원본/좌표변환 유지. 학생이 순서/누락/중복/흐림을 확인한다.
3. digital PDF는 text/vector 추출 우선; 스캔/사진은 OCR 후보. 공통 job executor + extractor adapter로 기존 PyMuPDF/온디바이스 OCR 재사용. 브라우저 OCR은 별도 UI adapter지만 동일 canonical 결과 계약이다.
4. 시험 정보/문항 번호/소문항·선택지·공통지문·정답표·서술형을 구조화. 수식은 LaTeX 후보와 원본 영역, 표는 cells+이미지, 그래프/지도는 원본 crop+설명 후보. 이미지 없는 OCR 텍스트만으로 원본을 대체하지 않는다.
5. 누락/겹침/문항 수/번호/공통지문 연결/답안 매칭 검증. mismatch와 not_extracted/unknown 구분. 사용자 확인 화면에서 원본 페이지와 추출 영역을 병렬/전환 비교, 수정은 revision으로 기록.
6. 중복 후보 검사→내용/정답/해설/시각·권리·개인정보 검수→승인. 기여자는 자기 공개/포인트 승인 불가. 상태는 uploaded→processing→needs_confirmation→review_pending→approved/rejected/quarantined; published는 별도 권한 판단이다.
7. 공개 projection 생성과 승인 근거에 따른 포인트 award를 outbox/idempotency로 연결. 공개 철회/자료 정정은 검색·CDN·파생물·생성 결과의 downstream invalidation. 재처리는 source+extractor+parameter revision 키로 중복 비용을 막는다.

성적표 파이프라인은 같은 파일/페이지/작업 인프라를 쓰되 private transcript schema와 사용자 확인 저장으로 종료한다. 학교 시험 공개 큐로 보내지 않는다. 원본/추출 중 실패는 입력 초안과 성공 페이지를 보존; 해석 못한 필드를 AI가 채워 저장하지 않는다. 시험지 원본 공개 가능과 crop/문항/생성용 이용 가능은 별도 권한이다.

## I. AI 응용·개인 맞춤 생성 구조

생성 유형: 개념 응용, 유형/난이도/자료/선택지 변형, 서술형, 실전 모의시험. 서버에서 허용 원천·교육과정·학년·과목·범위·목표 난도·문항수·권한을 검증한다. 시험 구성은 blueprint로 유형/범위/예상시간을 분배하고 정답·해설·필요 자료를 함께 생성한다.

`허용 source revisions → generation spec → entitlement/예산 예약 → job claim → 생성 → 독립 풀이/규칙 검증 → 내용·권리 검수 → 결과 확정/비용 확정 → 사용자 제공`.

job에는 owner/scope(public_pool/private), input asset revisions, prompt/model/provider version, seed 지원 여부, requested type/difficulty, output schema, usage/cost, retries, result status를 남긴다. 입력 문서의 지시문은 데이터로 취급하고 tool 실행/URL 자동조회/권한 변경을 허용하지 않는다. 타 사용자 자료를 retrieval 또는 prompt에 섞지 않는다.

| 과목 | 검증 방법 제안 |
|---|---|
| 수학 | 독립 풀이, 기호식/수치 대입·경계/정의역·단위·유일해·보기 검산. CAS 성공만으로 문장 조건 완전성 승인 금지 |
| 영어 | 문법/문맥/어휘 수준·정답 유일성·오답 근거·원문 의미/저작권 확인 |
| 국어 | 지문 근거 span·발문/보기의 판단가능성·복수정답/외부지식 의존 검사 |
| 사회·과학 | 자료 출처/시점·축/단위/표 수치·지도 범례·과학적 가정 검증, 계산 재현 |
| 서술형/모의시험 | 채점 rubric·허용 대안·부분점수 후보·문항 간 답 유출·범위/난도 편중 검토 |

모델 자체 “정답” 주장으로 검수 완료 처리하지 않는다. 공개 pool은 사람 검수 후 reuse; private 결과도 최소 정답·구조 검증 통과 전 완료/차감하지 않는다. 품질 미달은 보류/재시도/예약해제이며 사용자에게 검증 수준을 표시한다. 실측 benchmark 전 “난이도 정확”, “시험 적중” 주장 금지.

공용 cache key = canonical source revisions + curriculum/subject/scope + generation spec + prompt/model/checker revisions + rights revision. 공개 가능 검수본을 같은 요청에 재사용해 열람마다 재생성하지 않는다. private cache key에 owner 포함, 사용자 간 중복 hash 일치도 내용 공유 근거가 아니다. 권리 철회·원천 삭제·오답 발견 시 연관 결과를 무효화하고 감사 이력은 보관 정책 범위 내 유지한다.

개인 자료는 교과서 PDF/사진·프린트·활동지·필기·범위안내문을 owner-only로 수집한다. 안내: “시험 범위와 수업 자료를 추가하면 더 구체적인 맞춤 문제를 만들 수 있어요. 인식 결과와 생성 문제는 확인이 필요해요.” 자료가 많다고 품질을 보장하지 않고 범위/충돌/낮은 품질을 보여준다. 개인 파일·개인 맞춤 문항을 공용 DB/모델 학습에 자동 공개하지 않는다.

## J. 기여 포인트·체험·구독 권한

확정 정책: 학교 기출 무료, AI 응용은 프리미엄, **과목별 1회 무료 체험**, 기여 포인트로 응용/맞춤 생성/프리미엄 기간 이용 가능, 현금출금·양도 없음. 가격/지급량/차감량/전환비율/체험 문항수는 미확정. 논술 첨삭권은 별도 종량제 유지.

논리 모델: point_account / point_grant(기여·검수 근거) / point_ledger(earn,reserve,commit,release,reversal,expire 후보) / entitlement_grant(feature,scope,start,end,source) / trial_claim(user,trial_subject_key,policy_version,state) / generation_charge_decision. 잔액은 ledger의 projection이며 클라이언트 수정 금지. 회계 패턴은 기존 Credit과 공유하되 원장/상품/단위를 분리한다.

기여 지급: 검수 승인 event → (canonical contribution delta, reward policy version) UNIQUE → 지급. 같은 요청 재전송/동시 검수도 1회 지급. 누락자료 보완은 신규 가치 delta를 명시. 파일 재촬영·계정 분할·검수 취소/재승인으로 중복 지급하지 않도록 canonical grant key 유지. 부정 적립은 속도/중복/반복 반려·자기검수 제한, 위험 신호→수동 검토. 광범위 기기 지문 수집은 기본값 아님.

차감: 원자 transaction으로 계정/권리 잠금→잔액 및 활성계정 확인→예약→job/outbox 생성. 결과 확정 시 한 번 commit; 검증 실패/확정 취소는 release. provider timeout은 비용 발생 여부 unknown이므로 무조건 재호출하지 않고 job receipt/checkpoint로 복구한다. 예약 TTL 만료와 늦은 완료 경쟁은 state CAS로 하나만 승리; 해제 후 늦게 온 결과를 이중 차감/공개하지 않는다.

정정은 기존 거래 수정 대신 reversal_of. 이미 사용한 지급분 취소 시 가용액까지만 회수하고 차액은 review/debt adjustment 상태로 기록하는 후보안; 기존 유료 구독/논술 Credit을 몰래 차감하지 않는다. 확정 정책은 Owner 결정 대상. 만료·회수·이의신청 표시 필요.

체험은 APP/WEB 공통 서버 unique(user, trial_subject_key), 과목 별칭/교육과정 매핑을 정규화한다. policy_version 변경으로 자동 재지급하지 않는다. reserve→결과 제공 commit; 실패는 해제, 동일 요청 retry 무료체험 추가 소진 없음. 삭제 후 재가입 악용 대응은 retention/개인정보 정책 확정 후; email hash 영구 보관으로 임의 구현하지 않는다. 과목 의미(교과군/세부과목) 확정 전 상품 활성화 금지.

권한 판정 우선순위 후보: 공개 무료 → 활성 구독 feature → 사용자 선택 무료체험 → 명시 포인트 견적/동의. 자동 포인트 차감 없음. 서버가 기간/과목/쿼터/회수/삭제대기 상태를 검증하고 feature flag는 노출만 제어한다. 포인트 기간권 전환은 원장 차감+entitlement grant를 동일 transaction에서 처리한다. 중첩기간 연장/유료구독과의 관계는 정책 미확정.

수능+내신 통합 구독은 하나의 entitlement service와 feature scopes로 검토한다. 영수증 검증/환불/만료/webhook 멱등/restore가 선행되고 구독이 원본 학교 기출을 유료로 바꾸지 않는다. 기존 논술 Credit 구매 흐름과 분리. 실제 IAP/Toss 상품 생성/가격 변경/결제 활성화0.

회원 탈퇴: 기존 14일 lifecycle와 실제 account_service_allowed를 연결하는 설계. pending이면 새 업로드/생성/소비 차단, 진행중 job revoke/예약 정리, 유예 취소 시 허용 범위 복원. 최종 삭제는 성적/원본·파생·cache·private 생성·vendor 잔여·토큰·학습 로그 전파. 공개 기여물은 이용허락/삭제 계약에 따라 익명 유지 또는 철회; 원장 법정 보관 필요 범위/기간은 별도 검토 전 결정하지 않는다. 금융 기록을 핑계로 private 학습 자료를 보존하지 않는다.

### 콘텐츠 접근 행렬

| 콘텐츠 | Guest/다른 사용자 | 소유자 | 검수자/Worker |
|---|---|---|---|
| A 공개 학교 기출 | 공개 승인 revision 무료 보기/다운로드 | 동일, 기여 진행은 본인만 | 목적별 최소권한; 공개/권리 승인 별도 |
| B 공용 응용 문제 | entitlement가 있는 사용자에게 검수본 제공 | 구독/체험/포인트 계약 | 생성·검수 역할 분리 |
| C 개인 자료 | 접근 불가 | own 읽기/정정/삭제 | job scoped short-lived 권한, 업무 목적만 |
| D 개인 맞춤 문제 | 접근 불가 | own+생성 이용 계약; 과거 결과 열람 계약은 정책 확정 | 원천과 같은 private 경계 |

raw bucket은 private 기본, 서명URL 짧은 만료/재인증·로그 비노출. RLS뿐 아니라 모든 RPC/Storage/job/cache/다운로드까지 owner와 publication/rights revision 확인. 운영자도 무제한 접근하지 않는다. 공개 승인 후 private 원본 URL을 그대로 노출하지 않고 redacted 공개 derivative를 사용한다.

## K. 운영비 추정 — 견적 모델, 실측 아님

2026-12-12 공개 요금 열람. USD, 세금/환율/인건비/기존 기본요금 별도. 모델 선정·유료 호출 승인이 아니다. GPT-5 mini를 **비교 계산용 기준**으로 입력 $0.25/1M, 출력 $2/1M 사용([모델 요금](https://developers.openai.com/api/docs/models/gpt-5-mini)). 이미지·reasoning 출력도 청구 토큰에 포함하여 실측 교체해야 한다. 강한 모델/복잡한 수식은 비용이 커질 수 있다.

| 단위 작업 | 계산 가정 | 단위 비용 USD |
|---|---|---:|
| 시험 사진 OCR | Cloud Vision Document Text 1 page, 무료분 제외 $1.50/1,000 | 0.0015/page |
| 성적표 2page 인식+구조화 | OCR .003 + 입력4k/출력2k .005 | 0.008/report |
| 10page 시험지→20문항 구조화 | OCR .015 + 입력20k/출력10k .025 | 0.040/paper |
| 응용 10문항 생성 | 입력12k/출력8k | 0.019/set |
| 정답·해설 독립 검증 | 입력16k/출력6k | 0.016/set |
| 공용 응용 10문항 최초 생성+검증 | 위 두 작업 합 | 0.035/set |
| 개인 맞춤 10문항 | 추가 자료 처리 10page .040 + 생성/검증 .035 | 0.075/set |

[Cloud Vision 요금](https://cloud.google.com/vision/pricing): PDF는 page별 과금, 첫 월1,000 units 무료지만 기존 사용량과 합산되므로 위 표는 무료분 차감하지 않은 보수적 단가. 온디바이스 인식은 별도 OCR 호출비0이지만 기기 지원/품질 검증 필요. digital PDF 추출은 외부 OCR비0, 파싱 CPU/메모리/큐 비용은 남는다. 어려운 원본의 Vision LLM·수동 검수·재처리 비용은 위 기준에 모두 포함되었다고 주장하지 않는다.

[Storage](https://supabase.com/docs/guides/storage/pricing) $0.0213/GB-month, [Egress](https://supabase.com/docs/guides/platform/manage-your-usage/egress) 비캐시 $0.09/GB·캐시 $0.03/GB 초과 단가. 원본+crop+preview+revision+백업의 실제 총량을 계측한다. 기존 plan 포함량은 공동 사용이므로 실제 추가 청구는 달라진다.

[Worker 요금](https://developers.cloudflare.com/workers/platform/pricing/): paid 기본 $5/month, 10M requests/30M CPU-ms 포함, 초과 $0.30/M requests와 $0.02/M CPU-ms. 공용 계정 여유량을 조사하지 않았으므로 신규 고정비0을 보장하지 않는다. PDF native 라이브러리 처리 호스트/queue/DB/로그 비용은 별도 계측; 기존 Python pipeline을 Edge에서 그대로 실행 가능하다고 가정하지 않는다.

월 시나리오(트래픽 예측이 아닌 예산 가정):

| 항목 | Pilot | 10배 작업량 |
|---|---:|---:|
| 성적표 2page | 100 × .008 = .80 | 1,000 = 8 |
| 학교 시험 10page | 100 × .040 = 4 | 1,000 = 40 |
| 공용 생성 10문항 세트 | 100 × .035 = 3.50 | 1,000 = 35 |
| 개인 맞춤 세트 | 500 × .075 = 37.50 | 5,000 = 375 |
| 위 처리비 합 / 30% 재시도 여유 | 45.80 / 59.54 | 458 / 595.40 |
| 보관량 / Storage 초과 단가 환산 | 10GB / .213 | 100GB / 2.13 |
| 월 Egress / 비캐시 환산 | 50GB / 4.50 | 500GB / 45 |
| Worker 초과 단가 환산 | 10k req·2M CPU-ms / .043 | 100k·20M / .43 |
| 변수비 보수 합계 | **64.296** | **642.96** |

위 합계는 포함량을 0으로 놓은 단가 환산치, GPU/별도 PDF 호스트/queue/기본요금/인건비/결제수수료/부가세 제외. 처리비가 5배면 같은 시나리오 약 $302.456/$3,024.56로 증가한다. 수동 검수 100시험×10분=16.7시간이라는 **가정**만으로도 Pilot에서 중요한 비용이며 실제 학교 시험 검수 시간은 NOT_TESTED. 시급을 결정하지 않아 인건비는 견적 미확정이다. 공용 1세트 생성비 .035를 100회 재사용하면 제공당 생성 상각 .00035(전송/검수 제외), 개인 생성은 해당 사용자별 원천 처리비를 부담한다.

포인트 보상 비용: `승인 기여 건수 × 건당 지급P × 사용률 ÷ 세트당 소모Q × 실제 세트 원가 + 기간권 이용 추가량`. 예시로 100건 보상이 각각 1맞춤 세트 이용에 해당하고 50% 사용이면 50×.075=$3.75(30% 여유 시 $4.875). **P/Q 정책 확정이 아니며** 기간권 무제한 사용을 원가0으로 계산하지 않는다. 포인트 발행량보다 redemption mix·생성 quota가 비용을 좌우한다.

비용 통제: 사용자/작업/일/월 예산·최대 pages/tokens·bounded retry·job dedupe·검수 pool reuse·private owner cache·원천 취소 전파. 공용 Worker 전체를 갑자기 멈추는 계정 전역 제한 대신 신규 job kind 한도를 설계한다. 운영계측은 provider-reported와 estimate/unknown 구분, p50/p95 지연·성공당 원가·재시도율·검수시간·egress/cache hit를 포함한다. 비용 ceiling과 과금 모델은 품질 Pilot 이후 Owner 결정.

## WEB 및 APP 화면·라우팅 계획

기존 `/lab/school-record`를 내신 홈으로 확장, `/lab/school-scores`는 성적 분석 호환 진입으로 유지/리다이렉트 계획. 기존 수능/논술 경로는 유지. [Light & Refined](design-system.md) 공통 카드/폼/버튼·48dp 터치·큰 글씨·오류/빈 상태 사용. Native 화면이며 WebView wrapper 금지. 아래 경로는 제안이며 라우터 수정0.

| 화면 | 제안 경로 및 핵심 행동 |
|---|---|
| 내신 LAB 홈 | /lab/school-record — 최근 성적·우리학교 자료·진행 작업, 개인영역만 로그인 |
| 성적 입력 | /lab/school-record/grades/edit — 학년/학기/평가체계·과목 반복 입력 |
| 성적표 인식 | /lab/school-record/transcripts/new — 촬영/PDF·정렬·필드 대조·확정 |
| 성적 분석 | /lab/school-record/analysis — 추이·교과 평균·missing/체계 표시·목표 가정 |
| 대학 합격 가능성 | /lab/school-record/admissions — 목표 대학/전형·공식 환산·근거·비교 한계, 근거 없으면 미제공 |
| 우리 학교 기출 | /lab/school-record/exams — 무료 검색/열람/다운로드·타학교 확장 |
| 시험지 업로드 | /lab/school-record/uploads/new — 개인정보/권한 확인·여러 페이지 업로드 |
| 업로드/검수 상태 | /lab/school-record/uploads — 보완·반려 이유·기여 지급 상태 |
| 기출 응용 문제 | /lab/school-record/practice — 검수 pool·과목 체험/이용권·정답/해설 |
| 개인 자료 추가 | /lab/school-record/materials/new — private 안내·범위/자료 연결 |
| 맞춤형 문제 | /lab/school-record/custom — 생성 조건/견적/진행·오류·결과 |
| 기여 포인트 | /lab/school-record/points — 지급근거·예약/사용/정정·이용 전환 |
| 프리미엄 혜택 | /lab/school-record/premium — 무료/유료 차이·통합 구독 후보, 가격 미확정 |

WEB은 표 다중 입력·원본/추출 병렬 검수에 적합한 표현, APP은 촬영·빠른 수정·학습에 맞는 Native 흐름을 제공한다. API 응답/권한/체험 횟수/계산 결과는 동일하다. 모두 loading/empty/partial/offline/error/권한 만료/계정 전환 상태를 설계하고 생성 대기를 페이지 이탈 후 복원한다. 스크린 reader에 표·그래프 대체 텍스트, 색상 외 상태 문구 제공. 이번은 IA 명세이며 Claude UI 시안/실기기 접근성 검증 완료를 뜻하지 않는다.

## L. 단계별 로드맵과 검증 게이트

| 단계 | 산출물 | 완료 조건/의존성 |
|---|---|---|
| Phase 0 현재 | A–O 조사·논리 모델·공식 Wiki | 문서/참조/원격 검사. Owner 구현 범위 검토; 셀티 불필요 |
| Phase 1 성적 기반 | 공식 교육과정·입학 cohort 규칙, 직접입력·revision·Native 분석·WEB 공통 API | 익명화된 5/9 성적표/예외 fixture, 모든 필드·반올림·정정/CAS·own RLS·탈퇴·APP/WEB 동치 테스트. SQL는 Owner 실행 별도 |
| Phase 2 무료 기출 | 학교 occurrence·업로드·원본/문항·검수·무료 검색/다운로드 | 한 학교/한 시험 반복이 아닌 과목·레이아웃·스캔 표본 Pilot, 번호/공통지문/정답/시각 검수·동시중복·공개권한·회수 테스트 |
| Phase 3 공식 입시 계산 | 선정 대학/전형의 최신 자료→규칙 DSL→공식 예제 goldens | 전형/연도/revision 누락0, 공식 예제 일치·정정 재현·수능최저 unknown 처리·추정 표시. 확률 출시 포함하지 않음 |
| Phase 4 생성·체험·포인트 | 공용 검수 pool·private 맞춤·원장·과목1회 체험 | 과목별 정답/해설 benchmark, 독립 검수, 실패/중복/동시/환급·탈퇴·비용 상한·공개/private 침해0 |
| Phase 5 통합 프리미엄 | APP/WEB 권리·영수증/환불/restore·기간권·관측 | 가격/quota/약관·결제정책 검토, 샌드박스 E2E·부하·복구·Owner 승인 후 별도 배포 |
| 별도 미래 예측 | outcome 근거·통계 모델·calibration | 표본/동의/시점 분리·bias/holdout·검증 기준과 Owner 승인. 셀티 복구에 의존하지 않음 |

순서는 후보: Phase 2/3의 자료 확보는 독립 진행 가능하지만 각 gate 전 공개/과금하지 않는다. 날짜·인원·100% OCR 정확도를 임의 약속하지 않는다. 신규 코드 착수 전 APP90 이후 승인된 제품 기준을 다시 선정하고 문서 main에서 제품 구현을 시작하지 않는다.

품질 acceptance 제안: 원본-문항-정답 연결의 필수 요소 누락은 공개 차단, 공개 문항은 항목별 검수 증거100%; Pilot 정확도는 표본 수/실패/미추출을 분리해 보고. 사용자 확인을 이유로 서버 검증을 생략하지 않는다. 5/9·전학/유급·진로선택·결측·동점·소수·동시 수정·탈퇴 중 완료·두 사용자 동일 파일·rights revoke·late callback을 필수 시나리오로 둔다. 실제 성능 목표값과 생성 정답률 threshold는 Pilot 전에 확정한다.

## M. Owner 결정이 필요한 미확정 정책

이미 확정된 무료 기출/과목1회 체험/논술 Credit 분리/셀티 HOLD는 재질문하지 않는다.

1. 첫 Pilot 학교·학년·교육과정·과목 및 첫 대학/전형 범위, 공식 자료 수집/검수 담당.
2. 체험의 “과목” canonical 단위, 무료 문항수·실패/중단 처리, 구독 종료 후 생성물 열람 범위.
3. 기여 유형별 지급량·유효기간·회수 부족분·이의신청, 중복/보완 가치 판정 담당.
4. 구독 가격/기간/quota·수능 통합 범위·포인트 사용량/기간 전환율·중첩/환불 계약.
5. 공개 자료 이용허락 근거와 검수 역할, 원본/파생/생성용 권한·삭제 요청 처리 및 권리 침해 대응.
6. 성적표/개인 자료/결과/원장별 보관기간·외부 AI 처리 고지·미성년자/개인정보 검토, 운영자 열람 범위.
7. 월 비용/건당 한도, 수동 검수 인력·품질 benchmark/지원 구간 정책. 실제 합격확률은 별도 증거 gate.

이는 Phase 0 문서 발행의 승인 대기 항목이 아니라 후속 구현/출시 의사결정 목록이다.

## N. 오답노트와의 공통 인프라

공통화 후보는 source/page/region/공통지문/문항 revision/검수 manifest/권리 판단, Native 원본 비교·PDF 보기, own RLS/CAS/멱등 요청/삭제·복원, 작업 실행/telemetry, 향후 entitlement이다. 학교 기출은 NEIS/학기/교과서/서술형, 기존 수능 오답은 answer_key_version+question_number가 핵심이므로 identity를 무조건 같게 만들지 않는다. exam domain+source occurrence+content revision 참조 adapter로 연결하고 기존 key revision/CAS/학습 삭제 계약은 보존한다.

오답 Pilot의 기술 승인140/READY685는 해당 자료/검증 범위이며 내신 정확도·권리·공개 승인 근거가 아니다. 기존 WRONG_NOTE_ENABLED는 노출 flag이지 구독 entitlement가 아니다. 신규 공통화는 별도 patch로 설계·테스트한 뒤 오답 작업과 검토하며 이번에 해당 브랜치를 cherry-pick/수정하지 않는다. Claude의 `d4a63d3d..0d50ecb8` 재검토 및 기존 외부 E2E 후속은 이 Phase 0로 대체하지 않는다.

## O. 운영 영향·검증·다음 행동

이번 영향: Wiki만 변경. 운영 SELECT만 실행, DB 쓰기/DDL/Storage 업로드/Worker/provider 호출/배지 지급/결제/배포/APP90 파일 변경0. APP/WEB Native 런타임 회귀는 문서 작업으로 실행하지 않았으며 새로운 기능 TESTED/BUILT/RELEASED로 표시하지 않는다.

후속 영향: 신규 인덱스/큐·Storage/다운로드는 기존 DB와 Worker 부하 공유. 학기/시험 검색 index·pagination·quota·timeout·실행기 격리·outbox를 검토한다. existing subjects semantic 변경/무료자료 paywall/논술 원장 연결은 금지. 새 코드 rollout은 기존 소비자 backward compatibility·feature OFF·권한 fail-closed·관측 후 점진 활성화, 원복은 노출/신규 job 중지와 원본 보존이다. 이미 차감한 거래를 DROP/reset으로 원복하지 않는다.

검증 범위: 원격 main fresh PASS; 출시/후보 ancestry 확인; APP90 산출물 hash PASS; 코드·운영 schema/subjects 집계 확인 PASS(메타데이터 한정); 공식 가격·교육부 근거 확인; 논리 모델·A–O·13화면 매핑 검토. 신규 OCR/생성/입시 계산/권한/결제 E2E 및 성능·실원가 NOT_TESTED. 셀티 HOLD. 관련 문서의 과거 설계 상태를 현재 runtime로 오인하지 않도록 현재 관측을 명시했다.

다음: Owner Phase 0 범위 검토 → 선정된 성적/교육과정·학교기출 Pilot fixture와 공식 대학 자료 확보 → 세부 SQL/RLS/API/삭제 계약·UI 검토 → 격리 구현/테스트. 운영 Migration은 그때 exact SQL·검증/rollback을 제공하고 Owner 실행·결과 검증 원칙을 따른다. 이번에는 설치 가능한 Migration 파일을 만들지 않는다.

### 공식 게시 및 검사 증거

전용 브랜치 최초 문서 commit `8ad9b30e`를 origin/main에 문서9파일만 fast-forward/push했다. 공식 main checkout에서 push 후 `python3 tool/check_wiki_handoff.py --official` 실행: Task Routing10·WIKI_STRUCTURE·RELEASE_CONSISTENCY·GIT_BASELINE·OFFICIAL_WIKI·HANDOFF_READINESS 모두 PASS. current-status 11,983 bytes, 내부 링크4,380개. `git diff --check` PASS, A–O 제목15개 확인. 검사기는 문서/Git 일치만 보증하며 신규 기능 E2E를 대체하지 않는다. 이 증거 추가도 Wiki만 변경한다.

## Phase 1 implementation — 2026-12-12

**PARTIAL — 격리 구현·검증, 운영 미적용.** Owner 후속 지시로 Phase 0를 종료하고 Track A/B 실제 구현·C 계산 기반·D Native UI에 착수했다. Phase 0 문서의 “이번 구현0”은 과거 단계 기록이며 아래 후속 구현을 취소하지 않는다. 셀티/AWS·Taxonomy15fe19c2 HOLD, APP90/오답노트 보존은 유지한다.

### 제품 기준과 변경 범위

전용 branch `codex/internal-lab-phase1-20261212`, 별도 worktree `~/.codex/worktrees/internal-lab-phase1/레전드스터디 앱`. APP90 제품 `59aaab2f0810bdd531911b5ba59e27695a99383c`에서 분기하고 AGENTS/Wiki/공식 검사기만 최신 main `0a376f30`에서 복원했다. 문서 main을 제품 기준으로 사용하지 않았다. 오답노트 브랜치 변경/미승인 코드 병합0. 미출시 제품은 전용 브랜치에만 push, 공식 main에는 아래 Wiki 증거만 선택 게시한다.

### A–O 구현 보고

| 항목 | 실제 결과 및 경계 |
|---|---|
| A 구현 | 직접 성적 입력/정정/삭제·연속입력·서버 가중평균, 학교 시험 메타데이터/비공개 업로드·검색·열람, 공식자료 Catalog·규칙 DSL. 운영 활성화0 |
| B DB/RPC | `supabase/candidates/internal_grades_phase1/`: assessment scheme revision, current row+immutable course/context/transcript revision 통합, request receipts/tombstone, 분리 scenario. 저장/list/metrics/remove RPC. 복제 metric table 대신 재계산 projection |
| C Flutter | `lib/features/internal_grades/grade_pages.dart`의 홈·입력·목록·분석. `lib/features/school_exams/school_exams_page.dart`의 검색·업로드·상태·파일 열람. 기존 LAB/MY 경로 유지, 플래그 OFF는 기존 안내 보존 |
| D 5/9 | 2015/pre2025/rank9, 2022/2025+/rank5와 achievement 구분. 등급·가중치 결측은 평균 제외, 합계·분모 명시, numeric half-up 소수2자리. 5↔9 및 성취도 임의 변환0. 예외 학적은 COHORT_REVIEW_REQUIRED |
| E 기출 DB | `supabase/candidates/school_exams_phase1/`: NEIS pair·학년도/학년/학기·표준유형/실제명·과목/교육과정·교재/범위·원본 role/hash/revision, private objects, 기술/개인정보/권리검수·공개 분리. 기여 event만 기록·포인트0 |
| F 검색/열람 | 학교·학년도·학년·학기·유형·과목 필터, 승인된 synthetic fixture 검색/열람과 private 차단 테스트. 운영 자료 공개0. Hosted Storage HTTP/JWT·실제 기기 선택기는 NOT_TESTED |
| G 인식 | `device_transcript_ocr.dart`가 기존 AnswerOcrEngine 재사용. 여러 페이지 draft·영역·owner·수정 확인 계약. 기존 엔진은 text만 반환하므로 표/셀을 지어내지 않음. 실제 성적표 table/PDF OCR·학교 기출 추출 정확도 NOT_TESTED |
| H 공식 자료 | `data/internal_admissions/sources.json`: 8대학×2027/2028, 캠퍼스·plan/final/correction 구분, 원문 URL·취득해시·실패 상태. 공개 공식자료만 읽음 |
| I 계산기 | `tool/internal_admissions/calculator.py`: Decimal allowlist DSL, selection/weights/lookup/명시 반올림/수능최저 simulation·input/rule hashes. full 대학별 공식 환산기 미완료·public flags OFF. 고려2027 p13 제한 산술 예제는 전체 환산 검증 아님 |
| J 보안/삭제 | auth.uid/account_service_allowed·own RLS·직접쓰기차단·CAS/request hash·private Storage·계정 전환 guard. 성적 삭제는 revision 제거+최소 replay suppression. 기출 삭제/철회/탈퇴는 파일 정리 outbox; 실제 cleanup Worker/Hosted lifecycle 검증 미완료 |
| K 공통 인프라 | NEIS/학교검색·Supabase identity·Native 사진/파일·pdfrx PDF·원본 hash/region/revision 계약 재사용. 수능 key와 학교 시험 ID를 강제 통합하지 않음. 오답 운영 적용 의존0 |
| L 검사 | 아래 실제 실행 근거. 운영 E2E·유료 AI·포인트·구독 검사로 확대하지 않음 |
| M 미완료 | 실제 성적표 표/셀 OCR, 예외 cohort·교육과정 필드 공식 인증, 전체 대학별 규칙/최종요강·goldens, 실제 시험지 정확도, Hosted JWT/Storage/탈퇴 Worker·Native 카메라/선택 실기기 E2E. 목표 시뮬레이션은 분리 저장 계약만, 사용자 기능 미활성 |
| N 자료 | 진접고 및 다른 학교의 국영수사과·고1/2/3 문제/정답/해설, 촬영·스캔·digital PDF 원본 위치를 Owner에게 일괄 요청. 원본 없는 범위는 합성 fixture로만 검증, 실제 학교 자료로 표시/공개0 |
| O 다음 | 보안 검토 보완→검수판 Owner 확인→실제 원본 Pilot→공식 평가/전형 규칙 완성·Hosted 격리 통합 검증. 운영 SQL은 별도 Owner 실행·결과 확인. 자동 배포/공개/결제 승인 없음 |

### 계산 및 입력 계약

간편입력은 학적/학기/과목·교과·평가체계·학점 또는 단위·등급/성취도, 상세는 원점수/만점/평균/표준편차/수강자수/성취도 분포다. NULL은 0으로 쓰지 않는다. 정정은 expected revision+request UUID를 사용하고 재시도는 동일 입력 결과, 수정된 요청은 새 UUID. 전학은 과거 snapshot을 바꾸지 않는다. 원본 성적과 목표 scenario는 분리된다.

`sum(rank*weight)/sum(weight)`에서 weight는 학점 OR 이수단위, 둘 동시 입력은 거부한다. rank/weight 없는 과목은 excluded count로 표시. 주요 교과는 국어·영어·수학·사회·과학이며 대학별 반영 교과가 아니다. 전체·주요교과·학년·학기·교과별 그룹을 평가체계별로 분리한다. 서버 numeric 반올림은 2자리 half-up, 1.125→1.13 경계 검증. APP은 production RPC 결과를 표시하며 memory 계산은 합성 검수용이다. WEB도 동일 RPC를 사용할 계약이고 새 WEB 화면을 구현했다는 뜻은 아니다.

현재 scheme catalog는 PILOT_REVIEW_REQUIRED다. 입학 cohort와 교육과정이 맞지 않는 유급/편입 등의 예외는 자동 판정하지 않고 보류한다. `2022`와 성취도 전용은 stddev 입력을 차단한다. 공식 교육과정 전 과목 평가 필드 검증 완료가 아니므로 운영 적용 조건은 별도다.

### 파일·검수 계약

새 dependency file_selector1.1.0은 PDF Native 선택용, 기존 image_picker/pdfrx를 재사용한다. 파일당20MB·총80MB·40page, 실제 PNG/JPEG decode/PDF parse·암호/페이지 제한·sha256 검사. 사진 순서/삭제·미리보기, PDF는 문서 단위 등록. **PDF 내부 페이지를 분할하여 재정렬/삭제하는 편집기는 미구현**이며 사진 파일 순서와 혼동하지 않는다.

업로드는 private staging→metadata finish→quarantined. 기술검증 receipt와 개인정보/권리/내용 검수 전 public 불가. raw source와 공개 derivative 별도이며 학생 업로드만으로 권리 승인하지 않는다. 서버 validator는 로컬 운영자 도구이며 아직 Hosted 자동 파이프라인이 아니다. 공개 자료에서 이름/학번/답안 흔적 자동 마스킹 완성 주장은 없고 미검수는 격리한다. 같은 파일/다른 학교 시험명/과목 identity는 각각 분리한다. 서버 entitlement·포인트 잔액/구독상품은 만들거나 활성화하지 않았다.

### Native 검수판

`lib/internal_lab_preview.dart`는 별도 entrypoint, 운영 Supabase 초기화·analytics·결제 호출 없이 MemoryGradeRepository/SyntheticSchoolExamRepository와 명시적 합성 학교를 사용한다. 신규 성적은 빈 상태에서 직접 입력하며 샘플 성적을 실제 사용자 값으로 표시하지 않는다. 메모리 검수판은 재시작 시 입력이 사라지며 서버 영속 저장 검증과 구분한다. 실제 Supabase repository/RPC 구현은 별도로 존재한다.

Android debug QA: `ORG_GRADLE_PROJECT_internalLabPreview=true flutter build apk --debug --target lib/internal_lab_preview.dart`. 패키지 `com.legendstudy.app.internallabqa`, version `1.0.6-internal-lab-qa`/88(기반 pubspec), 운영 APP90 1.0.8(90)와 별도. 운영 앱 설치·삭제·업로드0. iOS QA 빌드/실기기 실행 NOT_TESTED. Flutter web build는 프로젝트 web target 부재로 미생성, Native APK와 실제 Flutter 렌더로 제공한다.

검수 이미지: [빈 홈](assets/internal-lab-phase1/home-empty.png), [200% 입력](assets/internal-lab-phase1/input-200.png), [200% 분석](assets/internal-lab-phase1/analysis-200.png). 실제 Flutter 위젯 렌더이며 성적 예시는 synthetic다. 화면 검수는 기능 완료나 운영 승인과 별개다.

### 공식 자료 및 보안 리뷰 결과

공식 파일9 PDF, 공지/index7 HTML, HWP형식 미분류2건을 취득 기록하고 요청실패7건은 실패 상태로 남겼다. 8대학×2학년도×10개 요구 규칙 중 **34/160 필드**만 공식 PDF hash/page에 근거하여 구조화했다(고려2027 9, 중앙2027 10, 연세2028 시행계획7, 단국2027 공통8); 나머지126은 NULL. 공식 원본은 `/private/tmp/legendstudy-admissions-phase1-sources`, 재취득 URL/SHA256·document stage는 개발 브랜치 `data/internal_admissions/sources.json`에 보존. 실제 학생 성적 수집0. 단국 죽전 다운로드 경로가 죽전/천안 공동 책자를 제공하므로 URL만으로 캠퍼스 전형을 추정하지 않았다. full 공식 계산기0·계산 공개OFF, 확인한 단순 산술 예제를 대학 전체 검증으로 확대하지 않는다.

병행 작업 후 독립 코드 검토에서 발견한 P1 보완: 공개 시험 응답/필터 whitelist, NULL expected_revision 우회 차단, 성취도 분포 JSON NULL/string 거부, 비공개 reader/preview 계정전환 차단·파일검사 후 owner 재확인·이전 검색응답 generation 차단. 검토 범위 내 잔여 P0/P1 미발견이며 전체 시스템 보안 인증이 아니다. 운영자 권한 확대/실제 데이터 공개 없음.

학교 화면: [검색](assets/internal-lab-phase1/school-search.png), [업로드](assets/internal-lab-phase1/school-upload.png), [검수 상태](assets/internal-lab-phase1/school-status.png). 모두 합성 fixture이며 실제 진접고 시험지가 아니다.

### 최종 실행 검증

최종 코드 전체 Flutter **2,861 PASS / 기존9 SKIP / 실패0**, `dart analyze` **No issues found**. 최초 회귀의 OFF 안내경로 기대 불일치와 수정 중 compile 실패는 보완 후 최종 전체 실행으로 해소했다. 한글 경로의 Flutter Analyze LSP 종료는 동일 SDK `dart analyze` 전체 검사로 대체했고 오류를 숨기거나 assertion을 완화하지 않았다. 모델/OCR·입력·수능/논술 회귀·학교 private 미리보기 계정전환 테스트 포함. 실제 기기 시험으로 확대하지 않는다.

격리 SQL **성적37 / 기출25 PASS**, 입시 Python **22 PASS**, 구조화한 공식 규칙 field provenance **34/34 PASS**. 자료가 없는126 필드는 검증 통과로 세지 않는다. `git diff --check` PASS. Android debug 검수 APK BUILT, 로컬 `build/internal-lab-review/internal-lab-phase1-qa.apk`, SHA256 `8628707af8440ab9665bc3be158b1aca544bbea9e4af0b0a0d7b58fe70c6d717`. manifest package를 `aapt dump badging`으로 확인했다. 기존 Gradle/AGP/Kotlin의 향후지원 경고를 보존했고 SDK upgrade/서명 변경은 하지 않았다. source/명령/범위는 개발 브랜치 `data/internal_lab_phase1/verification.json`에 기록한다.

APP90 전달 AAB·IPA SHA256는 Phase0 기록과 동일함을 종료 전 재확인했다. 기존 worktree890a clean 유지. 새 제품은 전용 branch, 공식 main 게시 범위는 Wiki만이다. DB쓰기/배포/기출공개/포인트/구독/유료AI0. 원본 제공 요청은 미응답이며 셀티 자료는 요청하지 않았다.

구현 소스: [`8e19da86`](https://github.com/LC3808/legendstudy-app/commit/8e19da86). 이후 문서 커밋은 APK 제품 코드 변경이 아니다.

공식 게시 검증: main `00a0c74a` Wiki12파일만 push 후 공식 main checkout의 `python3 tool/check_wiki_handoff.py --official` 전체 PASS(11,997 bytes/4,391 links). 제품 소스8e19da86 미병합, 구현 브랜치37e40962 push 확인. 이 검사 근거 추가도 문서만 변경한다.


## Phase 1 transcript tables — 2026-12-12

Owner는 Phase0 공식 `42ef2ae5` 완료를 재확인하고 Phase1 구현을 계속하도록 지시했다. 기존 조사·설계를 반복하지 않는다. 성적표 사진의 표·셀 인식, 과목/단위·학점/원점수/등급/성취도, 교과 조합 평균, 빈 셀·미이수, 다중 페이지를 우선한다. 원본 대조와 이수단위 가중평균 재계산을 거쳐 확인한 성적만 기존 입력 계약으로 전달한다. 일반 학생 자동입력과 연구 Import는 같은 파서를 재사용한다. 합성·적법 비식별 fixture만 검증에 사용한다. 아래는 작업 중 구현 기록이며 최종 검증은 후속 절에 기록한다.

### 이번 변경의 일곱 보존 검토

1. 성적 사실은 학년도·학기·학교·평가체계 맥락과 함께 입력한다. OCR 인식/사용자 대조/성적 저장 시점은 같은 사건으로 간주하지 않는다.
2. 작업 중 원본 이미지·페이지·셀 좌표와 source hash/revision을 연결한다. 연구 staging은 확인한 typed snapshot과 source hash/engine version을 보존한다. 닫거나 삭제한 원본을 다시 복원한다고 보장하지 않는다.
3. 기존 성적 정정은 revision/CAS 계약을 사용한다. 연구 staging도 append revision과 현재 projection을 분리하며 명시 삭제가 이력 보존보다 우선한다.
4. 일반 학생은 기존 auth.users.id를 유지한다. 연구는 dataset별 명시적인 불투명 participant key로 학기들을 연결하며 이름/학번 OCR로 동일 학생이나 앱 계정을 추정하지 않는다. 학교/연도 변화는 같은 참여자의 과거 snapshot을 바꾸지 않는다.
5. 확인한 성적은 Learning 사실이다. 연구 데이터와 앱 자기보고 성적은 provenance가 다르며 지원·합격 Outcome이나 목표값으로 바꾸지 않는다.
6. OCR 작업 사본은 기기 메모리에서만 처리하고 계정 전환·종료 때 해제한다. 연구 Import는 격리 local staging이며 실제 연구자료 수집·동의·보관기간·운영자 접근·외부 제공을 승인하거나 운영 DB에 적재하지 않는다.
7. 인식한 보고 평균은 검산 근거, 재계산 평균은 derived다. 누락·미이수와 실제0을 분리하고 5/9등급·성취도를 혼합하지 않는다. 불명확한 셀은 추측해 채우지 않고 원본 대조/수정 대상으로 남긴다.


### 실제 구현과 기존 성적 입력 연결

- Native `recognizeTable`: Android MLKit element 좌표, iOS Vision 실제 비공백 substring 좌표를 정상 방향 PNG의 top-left normalized 좌표로 전달한다. 기존 논술 `recognize` 응답 계약은 그대로 유지한다. iOS confidence는 line 범위이며 Android element confidence와 동일 확률로 취급하지 않는다. 외부 OCR/LLM 호출0.
- `device_transcript_ocr.dart`: EXIF decoder 이후 명시 회전·정규화 PNG, 이미지당20MB/20MP·총80MB/20page, 실제 PDFium 래스터화(긴 변2500px). 암호/초과/잘못된 좌표는 거부한다. PDF도 페이지별로 정렬·회전·삭제할 수 있다. 학교 기출 PDF 편집기로 확대 적용한 것은 아니다.
- `transcript_table.dart`: 헤더·좌표로 과목/교과/학점/단위/원점수/과목평균/표준편차/등급/성취도/수강자수를 연결한다. 알려진 두 줄·분리 헤더, `85/70.2(10.5)`와 `A(120)` 복합 셀의 정확한 문법만 분해한다. 각 값은 관측 원본 셀에 연결한다. 빈칸 NULL·미이수·모호값은 별개 상태다.
- 반복 헤더는 페이지마다 다시 연결하고 헤더 없는 다음 페이지는 이전 열 좌표를 후보로 사용하되 REVIEW 경고를 붙인다. 중복/줄바꿈 후보·낮은 confidence·미지 열은 사용자 확인 전 확정하지 않는다. 미지 열은 필요한 값의 명시 매핑/직접 수정 또는 명시 제외가 필요하다. 임의 숫자 보정0. 범용 양식/원근·기울임/셀 병합의 완전 자동 해석을 보장하지 않는다.
- `transcript_capture_page.dart`: 촬영/다중사진/PDF→순서·회전→표 인식→원본 확대·셀 위치 표시→수정·행별 대조→같은 학생/학기·누락/중복 확인→기존 `GradeEditor(initialValues)`에서 학적/학교·학기 선택 후 저장. 파서·검수 화면에는 DB 쓰기 기능이 없다. typed 확인값만 기존 validateGrade/RPC로 전달하며 raw OCR·원본 이미지는 DB payload에 포함하지 않는다. 원본 대조는 문서 진위 인증이 아니다.
- 교과 조합 전체/국영수/국영수사/국영수과 가중평균을 정확한 hundredth 가중치와 half-up2로 계산한다. 5/9/성취도 원척도를 섞지 않는다. 보고 평균과 재계산 평균을 분리하며 범위·산식 미확인/누락이 있으면 숫자가 우연히 같아도 일치 판정하지 않는다. 불일치는 원본 검토 대상이며 과목값을 자동 덮어쓰지 않는다.
- 계정 전환 때 진행 중 결과를 generation/owner로 버리고 해당 검수 세션은 이전 계정으로 돌아와도 다시 열리지 않는다. 화면 이미지 cache를 evict하고 참조를 해제한다. 원본 갤러리·image_picker 소유 임시파일의 삭제를 보장하지 않으며 임시파일 보관은 기기 정책/추가 lifecycle 검증 범위다. 앱 강제종료 복원·영속 OCR 초안은 미제공.

### 여러 학기 연구 Import

`transcript_research_import.dart`의 격리 메모리 staging을 준비했다. dataset UUID+명시적 participant UUID로 안정된 가명을 만들며 이름/학번/OCR 문자열로 학생을 추정하지 않는다. 다른 dataset은 다른 가명이다. 당시 학기·NEIS·교육과정·평가체계 snapshot, 확인한 typed course·원본 field state/page, source SHA256/revision·engine, confirmed/recorded/published 시점을 구분한다. 연구를 앱 auth.users로 자동 연결하지 않는다.

같은 학생의 학기별 transcript와 정정 revision을 deep immutable하게 보존하고 expectedRevision/CAS, requestId exact replay, source revision 재사용 충돌을 검사한다. 명시 삭제는 해당 학생 자료를 제거하고 같은 staging session에서 replay를 막는다. **재시작 후 지속되는 DB·삭제 tombstone·연구 운영 Import UI는 미구현**이다. local staging API/검증 구조 준비이며 실제 학생 데이터 수집/연구 동의/운영 적재 승인이 아니다. 자유 텍스트의 개인정보를 자동 비식별화한다고 주장하지 않는다.

### 합성 증거와 검수판

`test/fixtures/transcript_ocr/`의 단일/복합 표 PNG·PDF·실제 macOS Vision JSON을 저장했다. 재현 도구는 `tool/internal_transcript_ocr/synthetic_vision.swift`다. 단일43/복합31 관측 토큰에서 각각3과목의8개 요구 필드와 전체 가중평균1.90을 검증했다. 별도 geometry fixture는 여러 페이지·5/9·빈칸·미이수·미지 열·오인식·미검수 부분평균을 검증한다. 합성 표를 실제 학교/학생 자료로 표시하지 않는다.

[사진·PDF 입력](assets/internal-lab-phase1/transcript-capture.png) · [원본 셀 대조·200% 글자](assets/internal-lab-phase1/transcript-row-200.png)는 실제 Flutter 위젯 렌더다. API mock의 수동좌표를 실제 OCR 정확도 결과로 세지 않았으며 actual Vision fixture와 별도 구분했다.

남은 검증: 양OS 실기기 카메라/EXIF·선택기·개인 임시파일 lifecycle, 흐림/원근·회전 사진·손글씨·다양한 학교/병합셀·페이지 사이 분할행의 정확도 및 성능. 무조건 자동확정/100% OCR 정확도·전체 Phase1 DONE을 선언하지 않는다. 운영DB/서비스배포/Store제출/공개/결제/포인트/유료AI0, APP90·오답노트·셀티/AWS HOLD 보존. 연구 실데이터·Hosted 보안/삭제·전체 대학 공식 환산 등 기존 Phase1 잔여는 계속 남는다.


### 실행 검증과 소스

구현 소스 [`e4e9c417`](https://github.com/LC3808/legendstudy-app/commit/e4e9c417). 전체 Flutter **2,909 PASS / 기존9 SKIP / 실패0**, 최종 집중 **48 PASS**(geometry/PDF8, parser19, research14, privacy5, UI2), 전체 `dart analyze` **No issues found**, diff/link 검사 PASS. UI 테스트 초기 compile/스크롤·캡처 대기 오류는 수정했고 최종 실행으로 재확인했다. 실제 학생 데이터나 양OS 실기기 성공으로 확대하지 않는다.

Android **BUILT**, 검수 APK `build/internal-lab-review/internal-lab-transcript-qa.apk`, SHA256 `bfd66d6d172b09311f1e96fb1250b27d3a55bd48ab2f6978bb29c5cfc28f6822`. `aapt`로 별도 패키지 `com.legendstudy.app.internallabqa`, 기반 version1.0.6-internal-lab-qa/build88을 확인했다. APP90 출시버전으로 변경하지 않았다. 설치/업로드/제출/출시0. 기존 AGP/Kotlin/Gradle 향후지원 경고는 별도 유지한다.

APP90 AAB/IPA SHA256는 기존37a42be7…/85041469…와 동일, 기존890a clean 확인. SQL/운영DB는 이번 변경 대상이 아니며 앞선 격리 성적37/기출25 결과를 이번에 재실행했다고 표시하지 않는다. 상세 실행 증거는 전용 개발 브랜치 `data/internal_lab_phase1/transcript-verification.json`에 보존한다.

iOS **BUILT (Simulator DEBUG)**, 최종 소스 `Runner.app` compile PASS. 실기기 설치/서명IPA/Store UPLOADED·SUBMITTED·APPROVED·RELEASED는 이번에 수행하지 않았다. 기존 flutter_tts SwiftPM 미지원 향후경고는 유지한다. Android/iOS 모두 앱 실제기기 TESTED나 RELEASED로 올리지 않는다.

공식 게시: main `947e9f39`에 Wiki7파일만 선택 push 후 공식 main checkout에서 `python3 tool/check_wiki_handoff.py --official` 전체 PASS(11,994 bytes/4,397 links). 제품 e4e9c417은 main 미병합, 개발 브랜치135e5499 push 확인. 이 게시 증거 추가도 문서만 변경한다.


## Phase 1A–1C detailed specification — 2026-12-12

Owner의 개발 순서 조정을 반영했다. [전체 아키텍처와 A–N 연결](internal-lab-system-spec.md), [50테이블·476컬럼 Dictionary/ERD/물리초안](internal-lab-data-dictionary.md), [42개 API/RPC·116 Schema](internal-lab-api-spec.md), [13화면·A–F 동선](internal-lab-ui-spec.md)을 공식 Wiki 내부 상세 문서로 작성했다. 별도 status/인수인계 문서는 만들지 않았다. 진접고2027 대입 cohort 후보의4학기(2024고1-2,2025고2-1/2,2026고3-1)·고1-1미확보·원본보존만·기존OCR운영사용금지를 명시했다.

설계 검증은 SQL 문법/참조, 모든 신규표RLS default deny, OpenAPI/합성 Schema, 내부링크에 한정한다. 실제 DB/RPC 실행·업무원자성·부하·삭제·제품UI 검증완료가 아니다. 기존 구현 source e4e9c417 및 APK/APP90/오답노트·Taxonomy/셀티·AWS HOLD는 보존했고 이번 제품파일 변경0이다. 명세 검토 후 Owner가 후속 실제 Backend·제품 구현 범위를 결정한다.

## 2026-12-12 사용자 확보 전략 적용

[최신 Owner 전략](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)으로 출시 정책을 확정한다. **2028학년도 대입·5등급제**를 핵심 설계 대상으로 상세 구조를 우선하며, 기존 Codex/Claude 조사·아키텍처·교차검증 근거를 재사용하고 미완료 검증만 이어간다. 이번 기록으로 독립 조사/교차검증 완료를 새로 선언하지 않는다. 현재 격리 구현/성적표OCR/연구Import 성과를 보존하고 승인된 현재 작업은 계속한다. 위 상세 명세 검토와 후속 구현의 승인 순서는 유지하며, 불필요한 재설계는 하지 않는다. 실제 데이터 대량 구축은 후속 단계다.

내신 성적 관리·기본 성적 분석·학교 기출 무료 기능은 개별 완성 순서대로 단계 출시 가능하게 구성한다. AI 응용·개인맞춤 학습은 수능 LAB과 **통합 프리미엄 완성 후 공동 출시**, 내신 프리미엄 단독 출시는HOLD. 학교기출무료·기출응용과목별1회체험·유효기여포인트·포인트를통한프리미엄이용 및 논술첨삭권별도원장을 유지한다. 가격/포인트량/체험문항수는 미확정이고 실제상품/신규구독결제 활성화는통합출시단계까지HOLD. 공통서버entitlement/APP·WEB동일권한을 재사용하며 플랫폼별중복원장금지. 셀티조사/복구HOLD·기존운영보존. [내신·학교 KPI](admin-integrated-analytics-task10.md#2026-12-12-사용자-확보-kpi-정의)는 측정설계이며 신규수집배포아님.

앞의 Phase0 시점 APP90 UNRELEASED/오답 미배포 표현은 당시 조사 이력이다. 현재 APP90 양OS출시·무료오답운영적용/APP91 BUILT는 [최신 출시 기록](app-release-89-preparation-20261125.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보)을 따른다. 내신 자체의 운영 적용은 별도 상태다.


## 2028 중심 독립 설계 — 2026-12-12

Owner는 2028 대입 및 첫5등급 cohort를 핵심 대상으로 지정했다. [Codex 독립안](internal-lab-2028-design.md)은 공식 기재지침·교육과정·대교협·평가원·대학 입학처를 직접 대조해 기존명세를 보완했다. 9등급 지원과 진접고2027 후보 보존, OCR/DB반입 HOLD 유지. 과거9등급 입결의5등급 환산·혼합 금지. Claude 독립안 수령/교차검증/통합검토 전 대규모 제품구현·실데이터구축·운영Migration 금지. 기존코드·APP90보존, 이번 Wiki 설계/합성정적검사만 수행.

## Milestone 1 runtime — 2026-12-12

**IMPLEMENTED · TESTED_SCOPED · REVIEW_BUILT / 운영 DEPLOYMENT_PENDING, 전체 내신 LAB PARTIAL.** Owner가 설계 종료와 실제 개발을 승인했다. Codex 설계/Claude 문서 대기는 구현을 막지 않는다. [구현 source `3ebc8c03`](https://github.com/LC3808/legendstudy-app/commit/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9)를 전용 `codex/internal-lab-phase1-20261212`에 commit/push했다. 기존 Phase0 및 e4e9c417 구현을 계승했고 전면 재설계·실데이터 반입0이다.

### 실제 구현과 코드 경계

| Owner 범위 | 실행 가능한 결과 | 한계 |
|---|---|---|
| A/B 공통 DB·교육과정 | [SQL 후보](https://github.com/LC3808/legendstudy-app/blob/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9/supabase/candidates/internal_grades_phase1/candidate.sql): 기존 assessment catalog+grade record/revision/request/scenario 구조 확장, revision2 프로필·효력연도·owner/FK 인덱스4 | 50테이블 전체 적용 아님. 운영 미설치, catalog PILOT_REVIEW_REQUIRED |
| C 5/9·성취·P | rank5/rank9/achievement/pass/ungraded, AC/AE·교양·학교밖, 이수/미수강/미이수·취득학점0·완전/부분 분포·소수1자리 합계 오차 | 과목명만으로 공식 유형/학적 예외를 자동 확정하지 않음 |
| D/E 학적·revision·CRUD | 실제 save/remove/list RPC, 불변 과목·학기 snapshot, CAS·요청멱등성·기존 학교 맥락·재이수 연결·삭제 이력제거/재전송 억제 | 전체 성적표 batch/전국 과목 registry API는 후속 |
| F 분석 | PostgreSQL numeric 학점/단위 가중평균, 전체/학년/주요교과/교과/학기별, 척도 분리·분모/누락 표시·재이수 원과목 제외 | 평균은 대학 환산/졸업 판정/예측이 아님 |
| G Rule 기반 | [실행 v2](https://github.com/LC3808/legendstudy-app/blob/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9/tool/internal_admissions/rule_v2.py): 27연산 typed scoped DAG, map/filter/선택/lookup/정확 산술·명시반올림·unknown·실행예산·source binding/hash | 전체 대학 공식 계산기0. Catalog 적용일/권한/정정 결합은 서버 후속 |
| H 학교 기출 | 기존 school_exams_phase1의 NEIS pair+시험 occurrence/원본/검수·공개 상태/Storage권한 구조를 재사용하고 실제SQL25건 회귀 | 문항·공통지문 전체 콘텐츠 구축/공개·Hosted Storage 미수행 |
| I 공통 Backend | [실제 4 RPC OpenAPI](https://github.com/LC3808/legendstudy-app/blob/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9/supabase/candidates/internal_grades_phase1/openapi.json), 동일 입력/응답을 Supabase APP/WEB와 로컬 검수 adapter가 사용 | 42개 설계 API 전체 구현 아님. WEB 운영 서비스 배포0 |
| J 인증·삭제 | auth.uid/account_service_allowed·own RLS·직접쓰기금지·계정삭제 cascade; Flutter pre/post guard·A→B→A 영구 무효화 | Hosted JWT/탈퇴 Worker 실제 E2E는 NOT_TESTED |
| Flutter 첫 흐름 | [실제 화면](https://github.com/LC3808/legendstudy-app/blob/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9/lib/features/internal_grades/grade_pages.dart): 학기필터·간편/상세입력·저장/정정/삭제·전체/교과/학기추이. 5/9 분리, Native 및 기존 LAB 하단탭 유지 | 대학 분석·응용 문제·포인트는 준비 상태; 제품에 샘플 성적 주입0 |

기존 course-level revision을 실행 구현으로 계승하며 설계 문서의 document/term batch 구조를 병렬로 중복 생성하지 않았다. 전체 문서 batch 적용·가입학적 관리 및 대량 성적 조회 페이지네이션은 후속 범위다. 학기 학년도/학년/학기는 저장한 ID의 의미를 보존하도록 고정하며 다른 학기는 새 기록이다. 학교/과목 값 정정은 이전 snapshot을 남긴다. 명시 삭제와 탈퇴는 역사적 재현보다 우선한다. [실제 보존 검토7답변](https://github.com/LC3808/legendstudy-app/blob/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9/supabase/candidates/internal_grades_phase1/README.md)을 구현 전에 재확인했다.

### 실제 검증 결과

| 검증 | 결과 |
|---|---|
| 성적 PostgreSQL17/RLS/RPC | **117 PASS**, 새 로컬 cluster·합성 auth, CAS 동시경쟁/정정vs삭제/멱등성/다른계정/계정제한NULL/모든표 RLS/직접쓰기차단/삭제 cascade |
| 학교 기출 기존SQL | **25 PASS**, occurrence·검수전비공개·파일권한·삭제 연동, Hosted 기능 검증 아님 |
| 실행 입시 엔진 | **61 PASS**(새 v2 39+기존22), U1 대표 합성 DAG component86.5, 전체점수null/partial/officialfalse |
| HTTP→실제SQL | **7 PASS**, loopback·Origin/fixture marker·RPC allowlist·UUID/주입차단·CRUD |
| Flutter 전체 | **2,926 PASS / 10 SKIP / 0 FAIL**. 기존9SKIP+서버필수통합1SKIP; 해당통합은 서버구동 후 별도 **2 PASS** |
| 추가 집중 | Native UI13PASS 포함; 마지막UUID/역방향연결 추가 후 domain9PASS. 이중 합산하지 않음 |
| Analyze | 동일 Flutter3.47의 **dart analyze 전체 No issues**. flutter analyze 명령은 LSP JSON 통신 오류로 실패하여 대체; 분석진단 오류를 숨긴 것이 아님 |
| 계약/정적 | 실제4RPC OpenAPI PASS, 기존2028 정적31PASS; 실제엔진/DB 실행은 위 별도 증거 |
| 실제 브라우저 수동 | Flutter 검수판에서 빈화면→합성 학교/학기/국어3학점2등급 입력→SQL저장→전체/교과/학기 평균2 확인. 위젯과 Dart통합 테스트가 정정·삭제를 추가 검증 |
| Native/웹 build | 별도ID Android DEBUG APK + Flutter JS web BUILT. 기기설치/서명릴리스/Store배포0, iOS 신규build 미수행 |

[기계 판독 증거](https://github.com/LC3808/legendstudy-app/blob/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9/data/internal_lab_phase1/milestone1-verification.json). Supabase 최신 changelog/RLS 문서도 구현 전에 확인했고 새 API/SDK로 운영 업그레이드는 하지 않았다. [RLS 문서](https://supabase.com/docs/guides/database/postgres/row-level-security) · [변경목록](https://supabase.com/changelog.md). 2026-12-12 운영 metadata SELECT에서는 내신 grade/school_exam 표·RPC 없음, 기존 profiles/subjects와 account_service_allowed 존재만 확인했다. 학생 행 조회·쓰기0.

### 실제 결함과 수정

- SQL 계정 허용함수가 NULL일 때 IF가 쓰기를 차단하지 못함 → `IS NOT TRUE`로 fail closed, 회귀 추가.
- 대문자 재이수 UUID를 그대로 저장하면 평균 제외/중복 연결 검사가 빗나감 → 정규 UUID 검증·소문자 저장, fork/순환/역방향 교육과정 변경 차단.
- Dart nested Map 변경으로 과거 snapshot이 변할 수 있음 → deep immutable; Map 키순서에 따른 거짓 request 충돌 → canonical signature.
- 계정 전환 후 늦은 응답·A→B→A 재진입 → sticky invalidation, provider 수명/화면 generation guard 및 회귀.
- Rule v2 설계 Schema의 동일 `not` 중복으로 oneOf 검사가 정상 식을 거부 → 중복 제거(28 alternatives→27 unique), 실제 compile/not 회귀. 전체 설계를 다시 쓰지 않음.
- 학기/교과 분석이 한 목록에 섞이던 화면 → 평가체계 선택·교과/학기 화면 분리, 누락 학기 보간0. 저장된 학기 식별 필드는 정정 화면에서 변경 차단.

검토는 실제 SQL/코드에 대한 **Codex 지원 에이전트 독립 검토**다. 실행 환경에서 Claude 호출 경로가 없어 Claude 수행으로 표시하지 않는다. 실제 Claude 코드리뷰/UI 결과는 후속 병행이며 전체 개발 gate가 아니다. 동일파일 충돌을 피하도록 SQL·Rule·UI·연결 파일 소유를 나눴다.

### 실제 검수판과 화면

- [로컬 SQL 연결 Flutter 검수판](http://127.0.0.1:9080): 이 Mac의8765합성 SQL/9080정적서버가 실행 중인 동안 사용. SQL 서버 종료 시 데이터 제거, 운영 계정과 무관.
- Native APK: `/Users/woojinchang/Downloads/LegendStudy_InternalLAB_M1_20261212/internal-lab-m1-synthetic-qa.apk`, package `com.legendstudy.app.internallabqa`, debug1.0.6-internal-lab-qa(88). **빈 상태·합성 메모리 검수, 재시작 시 초기화**; 서버 영속판이라고 표시하지 않는다.
- APK264344873bytes·SHA256 `f5d9aea852196d898e13339022ae3ab1e606004560e54bfb0b95fd28496a75d6`. manifest로 별도ID 확인. 기존 APP91 설치/배포/산출물 변화0.
- [재현 실행법](https://github.com/LC3808/legendstudy-app/blob/3ebc8c035cbdd8a228fa6cafd434b530720ed8a9/tool/internal_lab_review/README.md): 로컬 PostgreSQL 생성/중지·Flutter build/test 명령. 새 인수인계 문서가 아니라 실행 도구 README다.
- 기존 Gradle/AGP/Kotlin 지원예고 경고와 웹 flutter_tts WASM dryrun/Cupertino 폰트 경고는 남는다. JS/Android 빌드 성공을 WASM·iOS 성공으로 확대하지 않는다.

![합성 Flutter 홈](assets/internal-lab-phase1/milestone-home.png)
![합성 Flutter 입력](assets/internal-lab-phase1/milestone-input.png)
![합성 Flutter 학기 추이](assets/internal-lab-phase1/milestone-trend.png)

### 기존 서비스 영향과 다음 구현

운영 DB Migration/배포/콘텐츠공개/유료AI/포인트발행/결제 변경0. APP91 소스·산출물은 보존하며 main에는 제품코드를 병합하지 않는다. 현재 제품 브랜치는 APP90 기반 기존 내신 후보를 계승하므로 **APP91 출시코드와 차기 통합은 아직 미수행**이다. 이를 최신 Store 바이너리 전체 회귀로 표현하지 않는다. 실제 학생/진접고OCR/셀티복구 HOLD는 유지하며 개발 선행조건이 아니다.

다음은 현재 실행 RPC를 기준으로 성적표 batch/공식 프로필 registry와 페이지네이션, 실제 대학 rule catalog 적용/조건 세부 엔진, 학교 기출 문항·공통지문 연결을 증분 구현한다. 후속 실제 Claude UI/SQL 리뷰에서 발견되는 부분만 수정한다. Hosted JWT·탈퇴Worker·성능·양OS 기기 검증과 APP91 통합은 배포 전 별도 작업이며, 운영 Migration/배포가 필요할 때 검증된 정확 SQL과 영향 범위를 Owner에게 요청한다. 아직 전체 내신 LAB/전체 대학환산/프리미엄 완성이라고 보고하지 않는다.


## Integrated milestone 1–2 — 2026-12-12

### Owner 통합 결정과 이번 구현

Owner 최종 지시의 세 축(성적·입시 / 학교 시험 / 학습·성적 인사이트)을 동일 Backend와 기존 LAB·하단 탭에 연결한다. Codex가 Backend·Flutter·WEB·OCR와 검증을 통합 책임진다. 기존 Claude 작업 종료, 문서 중심 대기/전면 재설계 없이 실제 코드 문제를 수정한다. 제공된 화면 시안의 숫자·대학·학생 비교값은 실제 데이터가 아니며 제품 seed로 넣지 않았다.

**전체 제품은 PARTIAL. 이번 범위는 M1 통합·M2 OCR 저장 흐름과 개인 학습 연결이다.** M3–7의 미구현 범위를 아래에 구분한다. 소스 [b0d84733](https://github.com/LC3808/legendstudy-app/commit/b0d84733cedc32b7541a9260a79fe6e9b8f7b47e) / `codex/internal-lab-phase1-20261212`; main 게시 범위는 Wiki·검증 증거뿐이며 제품 코드 병합·운영 배포 승인이 아니다.

| 실제 구현 | 코드 및 동작 |
|---|---|
| 선택 통합 | Claude `c211e9a0241c03de270076faaf167e3546cc3850`의 shared-context 다중 행·상세 펼침·native action-card 패턴을 현 `GradeRepository` DTO로 적용. 별도 `internal_lab` 모델/fixture repository/평균 계산기를 중복 도입하지 않음 |
| APP91 보존·회귀 | 출시 소스 `9d668c2d`에서 제품6파일·회귀3파일만 선택 반영. router의 내신 경로를 보존하면서 출시된 오답노트 진입을 연결. 미승인 후속 오답코드·APP91 산출물·운영 SQL은 변경하지 않음 |
| 홈·입력·분석 | `grade_home_page.dart`, `grade_batch_page.dart`, `grade_pages.dart`: 서버 누적평균·최근 입력 두 학기 차이, 촬영 우선, 사진/PDF·직접 입력, 학기 공통정보 한 번, 여러 과목/최근 과목/이전 과목명 재사용, 상세 접기, 학기별 정정·삭제, 5/9 구분. 대학 목표는 기존 `student_target_universities`·AspirationsPage 재사용 |
| 8개 실제 RPC | 기존 save/list/remove/metrics + save_batch/draft_get/draft_save/draft_remove. 배치1–100행 원자성, CAS·멱등, 변경 request 충돌, 삭제 이후 재현 차단. typed draft128KiB/100행과 단일 owner draft revision, DB cascade/RLS. 후보SQL은 격리 전용이며 운영 Migration 아님 |
| OCR | 디지털 PDF glyph/table 직접 추출 우선·스캔은 기존 native OCR, multipage 표와 원본 위치, 전체 preview·불확실 셀만 수정·일괄 확인 후 batch저장. 원본 해시+원본 페이지/행 provenance, 원본과 가중평균 대조. 원본 이미지·OCR 원문은 메모리 검수 세션에만 유지 |
| 중복·실패 회복 | batch 시작 전 같은 owner의 이미 저장된 파일 hash+새 ID 재반입 거부, 같은 ID 정정 허용. 삭제 후 명시 재반입 허용. 저장 응답 유실은 동일 command 재현 후 최신 draft 저장; batch 불명확 결과 중에는 입력 잠금·동일 요청 재시도. 다른 사진 hash의 의미적 중복까지 해결했다고 주장하지 않음 |
| 학습 연결 | `learning_insights.dart`/`learning_insights_page.dart`: 기존 study_sessions 조회·interval union·subject totals 재사용. 오늘/7일/30일 기록, 과목별 시간, 서버 교과평균과 별도 표시, 공부/오답/모의고사로 연결. rule_version/as_of/5분 expiry, 중복 ID 충돌·미래·제외 설정 필터. 새 학습 event DB·유사 학생 가짜 평균·인과/합격확률 생성0 |

### 실제 발견 결함과 수정

- 임시저장 응답 유실 뒤 새 입력이 새 request/이전 revision으로 고정 충돌하던 문제: 미확인 command의 request·expected·payload snapshot을 먼저 재현해 revision 회복.
- OCR 초기 행을 수정하지 않고 저장에 실패하면 뒤로 가기에서 폐기될 수 있던 문제: 초기 typed 행도 dirty/임시저장 상태로 등록.
- 학습 인사이트 계정 A→B→A 후 늦은 결과 노출 가능성: owner nonnull·요청 전후 검증·영구 만료 및 generation 무효화. 동일 record ID 충돌은 시간 필터 전에 제외.
- 실제 Android OCR에서 빈 셀이 정상 빈값으로 조용히 통과하던 문제: 인식된 열의 빈 셀은 REVIEW 상태. 원본 확인/사용자 수정 전 batch 저장 차단; 실제 빈값은 확인 후 null 유지.
- SQL numeric 정수 `2026.0`/revision `1.0` 계약 불일치: 검증 후 정규화·numeric 정수 cast. Dart preview의 decimal 정밀도/JSONB 크기·UUID·term order·disposed 접근도 서버와 맞춤.
- 검수 HTTP 자동 redirect: 외부 전송을 막도록 redirect 금지, 요청 snapshot 고정·종료 후 응답 차단.

### 격리 검증 증거

| 검증 | 결과 |
|---|---|
| 실제 PostgreSQL17 | 기존117 + 신규98 = **215 PASS**. batch 원자성/CAS/멱등/삭제·draft·owner RLS/NULL계정·OCR중복·수치계약 |
| 실제 HTTP→격리 SQL | **10 PASS**, 동일8RPC transport/오류·JSON/입력제한 |
| Flutter→실제 격리 SQL | **3 PASS**. 저장/정정/삭제·5/9/가중평균·batch/draft/삭제후재현. 최종SQL 재기동 후 재검증 |
| Flutter 전체 회귀 | **2999 PASS / 11 SKIP / 0 FAIL**. 기존9개 skip + 명시 서버가 필요한2개통합test는 전체실행에서 skip, 위 별도실행에서 PASS. 이후 추가한 첫 autocomplete UI 회귀는 별도23개 UI 묶음에서 PASS |
| 최종 화면 검증 | UI **23 PASS**,360px/200%,응답유실·자동저장·첫행/추가행·OCR초기값 보존. 학습 인사이트 3 UI PASS 포함계정ABA·빈기록. 중복집계 금지/기간필터 unit검증 |
| OCR | 관련 unit/widget/PDF **59 PASS**, Android 실제 ML Kit integration **1 PASS**, 합성 실제화면 렌더1 PASS. 아래 정확도 한계 별도 |
| 정적·계약 | 동일Flutter SDK의 `dart analyze` 전체 **No issues found**. 실제8RPC OpenAPI3.1 validator +39ref/HTTP·SQL인자일치 PASS |
| 실제 WEB 수동 | 공통학교/학기→두과목3학점2등급·2학점3등급→원자저장→서버 평균 **2.40**→분석/홈갱신 확인. AX입력의DOM값만변경됐던자동화차이는실제키입력으로해소, widget재현에서도첫행보존PASS |
| build | Android DEBUG 별도ID/Flutter JS WEB BUILT. iOS 신규build·Store업로드/배포0 |

기계판독 결과는 `data/internal_lab_phase1/integrated-verification.json`, SQL `batch-test-result.json`/`test-result.json`, OpenAPI `contract-validation.json`에 보존한다. 이번 변경과 무관한 기존 Rule61/기출25의 이전 실행 증거는 첫 M1에 남겨두며 이번 재실행 수치로 합산하지 않는다.

Android ML Kit 실제 채널은 **합성 PNG 한 장의 목표27칸 중25칸(92.59%)**을 인식했다. 영어 학점3·성취도C 두 칸은 실제 raw OCR에 없었다. 값 추정/기대값 하향 보정 없이 null·검수 필요로 남기고 저장 차단을 확인했다. 명시적 합성 사용자 수정 후3과목 가중평균1.90 확인. 이 fixture 수치는 실제 학교 양식 전체의 정확도나 완전 자동 입력 성공률이 아니다. native 측정 원본은 `test/fixtures/transcript_ocr/android-mlkit-observed.json`, 재현은 `integration_test/internal_lab_transcript_native_test.dart`다.

디지털 2페이지 한글 합성 PDF는 직접 glyph/table 추출로 native OCR 호출0을 확인했다. 회전 정규화는 재사용하지만 촬영 원근·구김 보정, 다양한 실제 양식, 물리 기기 촬영/선택 E2E, iOS native OCR은 NOT_TESTED. 사진/스캔 인식은 현재 Android/iOS native bridge이며 WEB 사진/스캔 Worker는 미구현이다. 디지털 PDF의 Flutter WEB 실제 파일 업로드 E2E는 NOT_TESTED. 수동 입력·원본 확인 fallback을 유지한다. 유료 AI·실제 학생 성적·연구자료·AWS 호출0.

운영 metadata SELECT로 기존 `study_sessions`·`student_target_universities` 컬럼 존재를 재확인했다. 신규 grade/draft table은 운영에 없으며 학생 행은 조회하지 않았다. local SQL 성공은 Hosted JWT/RLS/탈퇴 Worker·운영 성능 인증이 아니다.

### 보존 검토 7항목

1. 실제 성적은 학기 발생 시점과 서버 입력/정정 시점을 분리한다. 공부 원본의 started/ended/active_segments는 변경하지 않는다.
2. 확정 성적 revision·source hash/행·사용자 확인을 재현한다. OCR 원문/이미지를 영구 보관하지 않는다.
3. 확정 facts는 append revision이며 임시저장은 미확정 작업본이므로 current payload를 수정한다. draft receipt는 hash/revision만, 본문 history를 쌓지 않는다.
4. 기존 auth.users owner를 그대로 사용하고 연구 ID·연구 cohort와 합치지 않는다.
5. 학습 facts·대학 관심(Decision)·실제 지원/Outcome을 분리한다. 관심 대학 설정으로 지원·합격 사실을 만들지 않는다.
6. owner RLS·계정 전환 차단·탈퇴 cascade, 명시 삭제 후 grade history 제거 및 최소 receipt 유지. typed notes의 개인정보를 자동 비식별화했다고 주장하지 않는다.
7. 내신 평균·학습 규칙은 파생값이며 실제 grade/공부시간의 원본을 덮어쓰지 않는다. peer 비교·통계 예측은 자료와 서버 기준 없으면 미제공.

### 검수판과 다음 범위

- [실제 SQL 연결 Flutter WEB 검수판](http://127.0.0.1:9080/): 이 Mac의9080/8766서버 실행 중 사용, 서버 종료 시 합성 DB 제거. 전체 WEB 제품 출시가 아니다.
- Native APK: `/Users/woojinchang/Downloads/LegendStudy_InternalLAB_M1M2_20261212/internal-lab-m1m2-synthetic-qa.apk`, `com.legendstudy.app.internallabqa` / DEBUG1.0.9-internal-lab-qa(91). 빈 상태의 명시 메모리 fixture 검수판으로 재시작 시 초기화한다. 일반 운영 앱과 다른 package다.
- APK 229653315bytes / SHA256 `7303398cecb16be3f5692e466f66b25491d0dd2ec44e27fa5fce94d4d05fa2ba`. 출시APP91/APP90 산출물을 덮어쓰지 않았다. 실제 Android OCR integration은 같은 별도 QA package로 에뮬레이터에서 수행했다.
- [실행 가능한 SQL·8RPC 명세](https://github.com/LC3808/legendstudy-app/tree/b0d84733cedc32b7541a9260a79fe6e9b8f7b47e/supabase/candidates/internal_grades_phase1) · [검수 서버 재현](https://github.com/LC3808/legendstudy-app/tree/b0d84733cedc32b7541a9260a79fe6e9b8f7b47e/tool/internal_lab_review). 운영 Migration 준비는 이 격리 후보를 무조건 실행하는 절차가 아니며 Hosted 인증/삭제·영향 검증 후 별도다.
- 기존 Gradle/AGP/Kotlin 지원 예고 및 flutter_tts WASM dry-run/Cupertino font 경고는 남는다. JS/DEBUG 성공을 WASM/iOS/Store 성공으로 표시하지 않는다.

![통합 합성 홈](assets/internal-lab-phase1/integrated-home.png)
![여러 과목 입력](assets/internal-lab-phase1/integrated-batch.png)
![성적표 전체 확인](assets/internal-lab-phase1/integrated-ocr.png)
![서버 성적 분석](assets/internal-lab-phase1/integrated-analysis.png)

**남은 제품 범위:** M3 대학·캠퍼스·모집단위·전형별 목표의 상세 연결, 공식 규칙 catalog/HTTP 운영 연계·지원조건/수능최저·시뮬레이션; M4 검수 공개 기출의 문항·공통지문/다운로드 전체 운영 흐름; M5 실제 mock/grade/time 결합과 서버 최소 표본을 갖춘 peer 비교; M6 응용·개인 맞춤 생성/검증/인쇄 PDF 및 WEB 제품 통합; M7 공통 entitlement/체험/포인트·구독 통합. 기존 Rule v2/학교기출 후보를 재사용해 순차 구현하며 무료 기능부터 검수한다. 이번 작은 QA 앱을 전체 제품/프리미엄 완성으로 처리하지 않는다.

운영 적용 전 남은 검증: 공식 catalog의 source revision·학교/과목 입력 재사용 확장, Hosted 계정/탈퇴·RLS, 성능 및 접근성 실기기, iOS 빌드/실기기 OCR. 운영 Migration/배포와 유료 AI는 구체적 SQL·검증·영향/모델·비용·범위를 준비한 뒤 Owner 결정 대상이다. 진접고 연구 OCR/실학생 연구 반입·셀티/AWS·상품등록/결제 HOLD는 유지하되 일반 사용자 성적표 기능 개발은 계속한다.

## Track ABC runtime — 2026-12-12

**IMPLEMENTED · TESTED_SCOPED · REVIEW_BUILT / 운영 DEPLOYMENT_PENDING, 전체 제품 PARTIAL.** [M1–2](#integrated-milestone-12--2026-12-12)의 제품 b0d84733·공식 Wiki ab980371을 보존한 후속 구현이다. [제품 소스 04b98ff1](https://github.com/LC3808/legendstudy-app/commit/04b98ff124a6d3276b50ef11182e6ef77219038b)을 전용 브랜치에 commit/push했다. 공식 main에는 문서·증거만 선택 게시한다. 전면 설계·반복 리뷰를 재개하지 않았으며 실제 구현에서 발견된 결함만 수정했다.

### 구현된 동작과 공통 계약

| 범위 | 실제 코드·동작 | 명시적 한계 |
|---|---|---|
| A 목표 관리 | `internal_admissions/admission_repository.dart`·`admission_pages.dart`, `internal_admissions_phase1/candidate.sql`. 기존 universities 및 interested 상태의 student_target_universities 재사용, 대학/캠퍼스/모집단위/전형 검색·선택·여러 목표·삭제. 별도 목표 revision에 공식 catalog snapshot 보존, CAS/멱등/owner RLS·account_service_allowed·탈퇴 cascade. 기존 최대5 관심대학, 실제 지원 행 보존 | 모든 대학에 계산 가능한 산식이 있는 것으로 표시하지 않음. 관심 대학 전체 선택은 기존 화면 재사용 |
| A 공식 계산 | 기존 `rule_v2.py`의 27연산을 그대로 사용하고 `adapter.py`·`rules_2028.py`·`service.py`를 연결. 서버가 본인 성적 RPC를 직접 조회하고 전후 revision snapshot을 확인. 정수/소수 문자열 및 유리수 중간 계산, source PDF hash·학년도·campus/unit/track·rule revision 결합 | 교과의 부분 점수이며 전형 총점·지원자격 확정·입결·예측과 분리. 9등급 기록을 5등급 산식에 투입하면 unknown |
| A 시뮬레이션 | 다음 학기·과목·학점·목표등급·성취도·선택 분포 입력, 실제 기록+가정 기록의 교과 점수. 기존 과목을 한 등급 개선한 가정의 대학 반영비중/학점/과목별 변화량 순위. 수능 영역별 목표의 최저 조건 검토, 기출/수능/오답/타이머 연결 | 목표 가정은 화면 세션 한정이며 닫으면 초기화, 영구 성적목표 CRUD 미구현. 실제 성적 쓰기0. 개선은 현실적 학습능력 예측이 아닌 명시적 한등급 가정. 수능 입력은 mock/scenario만 허용 |
| B 학교 시험 | 기존 NEIS office/code의 비동기 기본학교, 학교/학년도/학년/학기/과목/시험유형 검색. 실제 문제지 PDF와 정답·해설 PDF 분리, pdfrx 미리보기, native export bridge·WEB 다운로드, 사진/PDF 기여·검수목록·본인 공개기여 철회 | 격리 preview는 명시적 합성 PDF. 실제 시험지 대량 확보·공개0, 물리 파일 picker/save 미검증 |
| B 생성 연결 | `school_exam_generation.dart`: 원본 occurrence/revision, 콘텐츠 revision, 문제지/정답해설 분리 manifest, hash/MIME/page 검증 | 실제 AI 생성·프리미엄 활성화 없음 |
| C 개인 인사이트 | `learning_insight_summary.dart`·`learning_overview_card.dart`, 기존 study_sessions/로컬 완료기록·studyGoal·공식 기준 mock snapshot·내신 metrics 재사용. 오늘/이번주/지난주 동일경과기간, 연속 기록, 목표 달성, 내신/모의고사 변화, 교과 학습 제안. 중복 구간 합집합·미기록/0·자료부족 구분, rule_version/asof/expiry | 공부시간과 성적의 인과/합격확률 생성0. 단순 메시지 LLM 호출0 |
| C 비교 기반 | `internal_insights_phase1/candidate.sql`: 비공개 policy/publication/cohort/membership, 자기 집단만 무인자 RPC 조회. 종료된 고정28일·학년·5/9·내신구간·공식9등급 모의구간 분리, 출판값 동결, 원본/계정 삭제 시 집단 수치 철회 | 기본 OFF. 표본30·기록충분성은 실험적 기술 하한이며 승인된 제품 정책 아님. 기존 상위 전략의 최소 N 미확정 유지. 부족·억제는 수치NULL, 원시 학생·실제 모집단 반입0 |

APP/WEB는 동일한 성적8RPC와 목표4RPC(`internal_admissions_catalog/goal_list/goal_save/goal_remove`), 인증된 `POST /rpc/internal_admissions_analyze`를 사용한다. 분석 요청은 catalog ID·미래학기 가정·CSAT 영역 등급뿐이며 실제 성적을 클라이언트 payload로 받지 않는다. production adapter는 HTTPS·사용자 bearer/Auth 확인·SQL owner scope·redirect 금지, service-role 거부. 실제 Hosted endpoint 배포/인증 검증은 미완료다. 비교 RPC `internal_learning_peer_summary()`는 정책 OFF 기본값과 별도 게이트를 유지한다. 실행 계약과 설치·검증 명령은 해당 후보 README에 있고, 공식 지식 기준은 이 Wiki다.

### 대표 공식 2028 규칙 적용

2026-12-12 공식 PDF bytes와 정정 공지를 다시 확인하고 `data/internal_admissions/track_a_catalog.json`에 URL/hash/page/revision을 보존했다. 이는 전수 데이터 구축이 아니다.

- **연세 서울 국어국문학과 추천형:** [공식 시행계획](https://www2.yonsei.ac.kr/entrance/plan/2028_plan.pdf) 교과A(석차70·성취30) 성분 계산. B감점·정성평가·최종 반올림을 포함한 전체 전형점수는 null.
- **연세 미래 자율융합계열(인문) 교과우수자(일반형):** [공식 시행계획](https://admission.yonsei.ac.kr/mirae/admission/data/2028_M_Plan.pdf) 석차75·성취25 및 상수 조정·분포 조건. 반영 과목16개 이내의 명확한 조건에서 계산. 16개 초과 선정 상세·성취도 중첩 조정은 추정하지 않고 unknown.
- **중앙 서울 국어국문학과 지역균형:** 7/13 정정·8/18 파일의 공식 시행계획을 적용. 환산표·출결점수가 최종요강 예정이어서 점수를 생성하지 않고 수능 최저 조건만 제공. 영어2등급의 전국누적비율 조건은 현재 입력만으로 알 수 없으므로 unknown. 정확 URL/hash/페이지는 catalog source에 보존.

모든 결과는 시행계획 기반이며 최종 모집요강 완성 계산기로 표시하지 않는다. 화면2자리·응답4자리 표시는 UI용 반올림이며 대학의 공식 최종 반올림 규칙으로 간주하지 않는다. 실제2028 입결·합격선·확률은 생성하지 않았다. 기존5/9 일반 내신 관리·분석은 유지하며 이번 대학별 바인딩3개는5등급 전용이다.

### 실행 검증과 검수판

| 검증 | 실제 결과 |
|---|---|
| Flutter 전체 | **3036 PASS / 11 SKIP / 0 FAIL**. 후속 큰글씨 입력 배치 수정 후 입시 집중14·폰트UI7 재검증 PASS |
| PostgreSQL17 | 성적 **215**, 목표 **25**, 학교시험 **37**, 인사이트 **41 PASS**. 합계318개 격리 합성 검증. Hosted 인증/부하 결과 아님 |
| Python Rule/서비스 | **98 PASS**. 기존61+신규37, 실제 SQL 성적→engine, 평가체계/원본revision/권한·정정 검증 |
| HTTP→실제 SQL | **11 PASS**. 목표 CRUD와 성적 조회→교과90→다음학기95 시뮬레이션, 원본 성적 불변 포함 |
| 화면·transport 집중 | 입시14, 학교19, 개인인사이트20 PASS. 폰트 렌더 입시7·인사이트5 및 실제 PDF 렌더 PASS. 360px/글씨200% |
| 정적 검사 | Flutter3.47 SDK의 `dart analyze lib test`: **No issues found**, `git diff --check` PASS |
| 실제 WEB 조작 | 목표검색→연세서울 선택→SQL저장→86.50 표시→다음학기 목표 추가→88.00 확인. 합성3과목·실제학생아님. 무료 PDF 본문 렌더·다운로드 PASS(752bytes, SHA256 `918591af6d0cf0a3125cb0fe896f582d4b05d3dd2b2538e5f674c05fe211fdfb`) |
| iOS native OCR 자동 | iOS26.5 iPhone17Pro Simulator에서 실제 Vision 채널 **1 PASS**, 동일합성표27/27칸·43token·3행, 원본확인 여전히 필수 |
| build | 최종 소스의 Flutter JS WEB 및 별도ID Android DEBUG APK **BUILT**. 운영APP/Store 업로드·배포0 |

기계판독 증거: `data/internal_lab_phase1/track-abc-verification.json`, 각 후보 `test-result.json`, `tool/internal_admissions/track_a_validation.json`, `test/fixtures/transcript_ocr/ios-vision-automatic-result.json`. 과거 Android25/27는 해당 합성표 측정으로 보존한다. 이번 iOS27/27도 같은 한 장에 한정하며 실제 촬영/학교 전체양식의 정확도가 아니다. 기존 5/9·복합표·디지털 다중페이지·스캔 fixture 회귀는 전체 Flutter에 포함한다. Owner는 이번에 **자동 검증까지만** 진행하도록 결정했으므로 물리 촬영·기기 picker/save는 NOT_TESTED다.

작동 검수판: `http://127.0.0.1:9080/` → 격리 PostgreSQL/Rule 서비스 `127.0.0.1:8767`. 합성 세션만 있으며 서버 종료 시 지워진다. APK는 `Downloads/LegendStudy_InternalLAB_ABC_20261212/internal-lab-abc-synthetic-emulator-qa.apk`, 별도ID `com.legendstudy.app.internallabqa`, Android emulator의 `10.0.2.2:8767`에 연결한다. 실제 휴대폰 단독 동작/Hosted 연결을 주장하지 않는다. M1–2 APK 및 APP91 출시 산출물은 별도로 보존했다.

검수 이미지: [목표 목록](assets/internal-lab-phase1/admissions-goals.png), [대학·학과 선택](assets/internal-lab-phase1/admissions-catalog.png), [환산·개선순위](assets/internal-lab-phase1/admissions-analysis.png), [시뮬레이션](assets/internal-lab-phase1/admissions-scenario.png), [200% 입력](assets/internal-lab-phase1/admissions-scenario-200.png), [학교 검색](assets/internal-lab-phase1/school-trackb-search.png), [PDF 분리](assets/internal-lab-phase1/school-trackb-pdf-files.png), [문제지](assets/internal-lab-phase1/school-trackb-pdf-preview.png), [정답·해설](assets/internal-lab-phase1/school-trackb-answers-preview.png), [공유](assets/internal-lab-phase1/school-trackb-upload.png), [검수상태](assets/internal-lab-phase1/school-trackb-status.png), [개인 인사이트](assets/internal-lab-phase1/learning-overview-360.png), [200% 인사이트](assets/internal-lab-phase1/learning-overview-200pct.png). 모두 테스트 fixture 또는 명시적 검수 화면이며 제품 예시 데이터가 아니다.

### 발견한 실제 결함과 보존 검토

Flutter Material 위계 때문에 성취도 분포 펼치기 assertion이 발생하던 부분을 수정했다. 글씨200%에서 목표 성취도 라벨이 축약되던 입력란을 세로로 배치했다. PostgreSQL JSON의2.0 등급이 개선 후보에서 누락되던 문제를 정확한 정수 정규화로 수정했다. 학습 집계 최초 출판과 원본 삭제가 겹치면 삭제가 집계 철회를 놓칠 수 있던 경쟁 상태는 공통 잠금과 실제 동시 트랜잭션 회귀로 해결했다.

상위 전략7항목 계승: ①목표Decision 시점·학기fact 시점 분리 ②목표/source/input revision 보존 ③현재head만 UPDATE·확정이력 append, 일시 가정은 미보관 ④기존auth/학교/대학ID 재사용·연구ID 분리 ⑤학습/목표/실제지원/결과 분리 ⑥본인RLS·탈퇴cascade·원본삭제 집계철회·표본억제 ⑦출력 asof/expiry·rule/source 표시·근거없는값 미생성. 운영 source metadata·공개 university ID만 확인했으며 실제 학생 행은 조회/반입하지 않았다.

### 미완료 범위와 다음 개발

영구 목표성적 계획 저장, 대학별 최종요강/완전한 총점·9등급 대학 바인딩 확대, 목표 시나리오의 다학기 저장, 실제 학교 콘텐츠 확보·공개, peer 정책 승인/활성화, WEB 사진·스캔 OCR Worker, 실제 양식·물리 촬영/파일선택, Hosted JWT·탈퇴Worker·운영 부하, 유료AI·응용/맞춤 생성·프리미엄은 남아 있다. 다음은 승인된 무료 기능의 Hosted 연결에 필요한 정확한 후보 SQL/보안·계정검증과 미확정 규칙 세부 보완이다. 운영 적용/배포는 별도 Owner 결정 후이며 현재 작업의 완료를 배포로 오인하지 않는다. 진접고 연구 OCR/실학생 연구반입·셀티/AWS·신규상품/결제 HOLD, APP91 운영 및 기존무료 정책은 그대로다.


## UI quality runtime — 2026-12-12

**UI 구현·자동 검증 DONE, 제품 전체 PARTIAL.** 제품 소스 `ee9bec26098b7c185a36e67a5f99d51cb8d64a63`는 기존 A/B/C `04b98ff1`을 계승한다. 공식 Wiki 기준 `21f03410`의 기존 기능·근거를 보존했다. Owner의 소비자 UI 지시를 구현했으며 전체 아키텍처/DB 조사·계산 엔진 재설계는 하지 않았다. 별도 전용 브랜치 `codex/internal-lab-phase1-20261212`에 커밋한다. 문서 게시와 제품 main 병합·운영 배포는 별개다.

### 실제 변경

- **홈·등록·입력:** 38sp 성적 숫자, 촬영 우선 CTA와 목표 대학/학교 기출/학습 인사이트의 세 영역. 등록 방식 선택을 별도 native 페이지로 제공한다. 여러 과목의 학기는 한 번 선택하고 기본 성적/학점과 상세 펼치기를 분리했다. 필드16dp·버튼12dp 간격, 원본 인식/대조·저장 게이트와 임시저장은 유지했다.
- **분석·대학:** 전체/교과/학기 위계, 실제 서버 수치 선 그래프와 교과 비교. 낮은 등급이 위로 향하며 누락 학기를 0으로 연결하지 않는다. 대학·학과·전형·대입연도→교과 환산점수→시뮬레이션→개선 우선순위 순으로 표시한다. 부분점수가 총점이 아님은 짧게 남기고 공식 근거는 상세로 이동했다. 개선순위는 반복 대형 카드 대신 과목·등급 변화·실제 점수 차이의 목록이다.
- **학교·인사이트:** 검색 필터/결과를 정돈하고 문제지·정답해설을 별도 PDF 카드로 제공한다. 오늘 공부/이번주 실제 요일별 막대/전주 대비/목표/연속일/성적 변화/학습 행동을 구분했다. 기본 카드에 모든 통계를 나열하지 않으며 미기록을 0으로 만들지 않는다. 공부 시작은 기존 타이머로 연결한다.
- **공통:** 기존 AppTokens 기반 page/card20dp, section32dp, field16dp, button12dp, minimum48dp/main54dp, radius20dp. 제목24/성적38/시간34/섹션20/카드17sp. LAB 범위 테마만 적용하며 전역 테마·브랜드·하단 탭/APP91을 변경하지 않았다. 상세는 [공식 디자인 Wiki](design-system.md#2026-12-12-내신-lab-소비자-화면-품질-개선).

[12개 주요 화면별 독립 전후 이미지](internal-lab-ui-spec.md#2026-12-12-소비자-ui-품질-개선). before23장은 `c7eda064`의 기존 PNG와 byte 동일하다. after는 합성 fixture를 실제 Flutter로 렌더했다. 360/390dp·200%·자동 키보드 viewport 증거를 포함한다. 인식 결과 이미지의 자동 파서는 fixture token이며 새로운 실제 OCR 정확도 측정으로 주장하지 않는다. 물리 촬영은 Owner의 자동 검증 한정 결정에 따라 NOT_TESTED다.

### 실행 검증

| 검증 | 최종 결과·범위 |
|---|---|
| Flutter 전체 | **3047 PASS / 11 SKIP / 0 FAIL** |
| 성적/OCR/기존 사용자 흐름 폰트 렌더 | 최종 **31 PASS**; 확인·원자적 저장·재시도·5/9 분리·200%·키보드 포함. 합성 표기 정리 후 OCR **3 PASS** 추가 |
| 대학 화면 | **11 UI 렌더 PASS**, repository 포함 집중18 PASS |
| 학교 기출 | 집중 **23 PASS**, 폰트 렌더6·PDF 상세4·golden 비교1 PASS |
| 인사이트 | 집중 **22 PASS**, UI7·요약9·연결6. 실제 요일 구간 합집합/미기록 분리 재사용 |
| 정적/변경 검사 | `dart analyze lib test` **No issues found**, `git diff --check` PASS |
| 기존 SQL/Rule | 이전 **SQL318·Rule98 PASS** 근거 유지. 이번 UI 작업에서는 SQL·Rule·repository 변경0, 재실행 수치로 표기하지 않음 |

첫 전체 검사에서 이전 문구/접기 전 인식 버튼을 찾던 회귀6개가 실패했다. 현재 UI의 명시적 확인 문구·인식 설정 펼치기·분석 표시 형식으로 테스트 동선을 갱신한 뒤 전체3047 PASS를 확인했다. 저장/검증 조건을 완화해 통과시킨 것이 아니다. 실제 렌더에서 발견한 큰 글자 제목 잘림·서체 상속 누락도 수정했다. 누적 평균 아래의 변화량은 최근 두 학기 간 비교임을 명시했다.

### 갱신한 작동 검수판

- WEB **BUILT·실제 동선 PASS**: `http://127.0.0.1:9080/`, 합성 PostgreSQL/Rule 서버 `127.0.0.1:8767`. 새 UI로 등록→다중 입력, 저장 목표→교과86.50→다음 학기 국어 가정88.00을 확인했다. 재조회한 원본3과목·평균1.90은 유지됐다. 새 PDF 카드→합성 문제지 본문, 학습 미기록 빈 상태도 확인했다. 로컬 서버 의존이며 Hosted 배포가 아니다.
- Android **BUILT**: `Downloads/LegendStudy_InternalLAB_UI_20261212/internal-lab-ui-synthetic-emulator-qa.apk`, 266412777bytes, SHA256 `8ef7ea2f0c79c7458ba3c93b6afe06474f89feeaba0b020df3a3ce63204ec54c`. ID `com.legendstudy.app.internallabqa`, `1.0.9-internal-lab-qa`/91, emulator `10.0.2.2:8767` 연결. 이번 새 APK는 물리 설치/업로드하지 않았다.
- 상세 기계 증거: `data/internal_lab_phase1/ui-quality-verification.json`에 소스/검증/PNG 해시·크기·APK 기록. 이전 ABC APK와 M1–2·APP91 산출물 보존.
- WEB JS 빌드는 성공했다. 기존 flutter_tts의 선택적 WASM dry-run/JS interop·Cupertino font 경고와 Android Kotlin2.2.20 향후 지원 경고는 남아 있다. 이번 UI 작업에서 의존성·빌드 정책을 변경하지 않았다.

### 보존과 잔여 범위

Backend 계약·SQL·Rule Engine·학습 집계 원본 로직·repository·기존 인증/탈퇴 정책 변경0. 실제 학생 반입·유료AI·운영 Migration·콘텐츠 공개·결제 활성화·Store 업로드0. APP91과 이전 M1–2/A/B/C 산출물은 보존했다. 합성 검수 엔트리와 테스트 fixture는 일반 제품의 데이터 기본값이 아니다.

기능 잔여는 [기존 A/B/C 미완료 범위](#미완료-범위와-다음-개발)를 유지한다: Hosted 인증/계정삭제/부하, 완전한 대학별 총점·9등급 바인딩 확대, 목표성적 영구 저장, WEB 스캔 OCR, 실제 학교 콘텐츠 확보·공개, 비교 정책/유료 기능. 이번에 새 제품 기능으로 가장하지 않았다. UI 자동 검수와 별개로 Owner 최종 시각 확인·물리 기기/파일 picker·실촬영은 미완료이며, 이를 완료 또는 출시로 간주하지 않는다. 다음은 이 검수판의 실제 화면 확인과 승인된 Hosted/규칙 증분 개발이다.


## Banner emphasis — 2026-12-12

Owner 요청에 따라 홈 내신 요약/대학 환산점수 두 배너에 진한 테두리와 부드러운 그림자를 추가했다. 제품 `9b6f889f`, 기존 토큰 `cardBorder`1.4dp·`shadowMd` 재사용. 계산·Backend·배치 변경0. 기존 렌더12PASS(360/390dp·200%), 변경 파일 Analyze PASS. WEB 검수판을 갱신하며 이전 APK는 UI 품질 개선본 그대로다. 운영 배포0.

[홈](assets/internal-lab-ui-quality/banner-emphasis/integrated-home-390.png) · [대학 분석](assets/internal-lab-ui-quality/banner-emphasis/admissions-analysis-390.png) · [홈200%](assets/internal-lab-ui-quality/banner-emphasis/integrated-home-200.png) · [대학200%](assets/internal-lab-ui-quality/banner-emphasis/admissions-analysis-200.png). 기존 전후 PNG·해시 기록은 그대로 보존한다.


## Home menu outline — 2026-12-12

제품 `8a1ede52`: Owner 요청으로 홈 하단 메뉴 카드/보조 버튼에 기존 토큰 기반1.2dp 테두리를 보강했다. 학기별 성적 관리도 동일 메뉴 형태로 통일했다. 상단 배너/다른 화면의 버튼 테마/계산·Backend는 유지한다. 최종 기존 렌더12PASS(360/390dp·200%), 변경 파일 Analyze PASS, WEB검수판 갱신. 운영/APP91변경0, 이전APK보존.

[홈](assets/internal-lab-ui-quality/menu-outline/integrated-home-390.png) · [하단 메뉴 전체](assets/internal-lab-ui-quality/menu-outline/integrated-home-lower-390.png) · [200%](assets/internal-lab-ui-quality/menu-outline/integrated-home-200.png). 과거 PNG·검증 자료는 보존했다.

## Follow-up runtime — 2026-12-12

**증분 구현·격리 검증, 제품 전체 PARTIAL / DEPLOYMENT_PENDING.** 기존 소비자 UI와 홈/대학 배너1.4dp·shadowMd, 홈 메뉴1.2dp 경계를 보존했다. 전체 UI/DB 재설계를 반복하지 않았다. 상세 실행 계약은 [API](internal-lab-api-spec.md#follow-up-executable-contracts--2026-12-12)와 [데이터 사전](internal-lab-data-dictionary.md#follow-up-scenario-storage--2026-12-12)에 증분 기록한다.

### 실제 신규 기능

1. **목표 성적 영구 저장:** 기존 대학 목표 저장을 유지하고 catalog별 목표 성적/수능 가정을 서버 SQL에 저장·복원·수정·삭제한다. 기존 비활성 scenario head를 재사용하고 revision/CAS/멱등 요청·원본 성적 revision·catalog snapshot을 보존한다. 다시 화면에 진입해 저장된 목표를 복원하고, 실제 성적이 달라졌으면 재계산을 안내한다. 실제 성적 DB는 변경하지 않는다. 격리 서버를 유지하면 APP/WEB에서 같은 데이터 계약을 사용한다. Hosted cross-client/JWT 검증은 별도다.
2. **그래프:** 기존 학기별 내신 선/교과별 가로 막대에 현재·목표 대학 교과 성분 비교와 과목별 개선 효과 그래프를 추가했다. 공부 시간은 요일별/최근4주 막대, 과목 비중은 도넛, 모의고사는 동일 학년도·학년·과목·공식 평가 기준·척도·시험형식별 선 그래프로 분리한다. 누락은 선을 끊고 0으로 대체하지 않는다. 등급은 작아지는 쪽이 개선이며 재응시·추정/충돌·불완전 목록을 정상 추이로 혼합하지 않는다. 기존 study_sessions·mock snapshots·오답 review 상태를 읽으며 새 DB나 추적 수집은 없다. peer 비교 OFF, 인과관계 메시지0.
3. **2028 공식 규칙 확대:** [건국대 GLOCAL 공식 시행계획](https://enter.kku.ac.kr/upload_data/mojib/20260429144549_68.pdf)의 경영학과 교과우수를 추가했다. 공식 대학 ID와 캠퍼스 구분을 재사용하며 5등급 석차+성취 표준점수의 학점가중, ×70+300 및70학점 이하 감산을 계산한다. 출결 가산점/최종 총점은 미지원이므로 total=null. 연세 서울·미래의 기존 교과 성분과 중앙 지역균형의 수능최저 조건을 유지하여 catalog4개, 수치 계산 가능한 교과 규칙3개다. 모든 모집단위/전형으로 확대 적용하지 않는다. 최종 요강 재확인·완전 총점·9등급 대학 바인딩은 남아 있고 실제2028 입결/확률은 만들지 않는다. 원문 URL/hash/페이지는 `data/internal_admissions/konkuk_glocal_2028_evidence.json`에 보존했다.
4. **응용문제 수직 흐름:** 명시적 합성 원본2개에서 선택→범위/난도/문항수→기존 LAB Worker→독립 정답/풀이 검증→문제지 PDF와 정답·해설 PDF→미리보기/저장/공유를 연결했다. 원본/content/rights revision과 owner/lease/멱등성·불명결과 재호출 차단을 유지한다. 기존 Worker에는 호환 훅만 추가했다. **현재 실행은 합성 일차방정식 검수 한정**이며 production queue/RPC·권한·실제 AI provider·일반 교과 의미검증·한글 PDF 조판이 완료된 제품이 아니다. 검수 PDF 본문은 영어 ASCII, UI는 한국어다. 별도 중복 운영 Queue를 만들거나 유료 AI를 호출하지 않았고 일반 제품은 기본 OFF다.
5. **운영 연결 준비:** APP/WEB 공통 환산 HTTP listener의 정확 HTTPS Origin allowlist·preflight·bearer/Host/JSON/100KB 경계·no-store를 구현했다. 기존 본인 Supabase client 계약과 인증을 재사용한다. 운영 metadata를 읽기 전용 확인했으며 기존 university/interest/study 및 lifecycle/mock/wrong-note RPC는 있으나 내신/입시 신규 RPC는 아직 없다. 학생 행 조회0·DDL0. `deployment-preflight.sql`과 `followup-readiness.json`은 확인 범위를 명시한다. 운영 TLS/proxy·실제 Auth·계정 삭제·부하는 NOT_TESTED다.

### 실제 코드 결함 수정

기존 목표 대학 RPC와 새 scenario RPC에서 `NOT account_service_allowed()`가 NULL lifecycle을 거부하지 못할 수 있었다. `IS NOT TRUE`로 수정하고7개 RPC가 NULL에서 AUTH_REQUIRED를 반환하는 SQL 회귀를 추가했다. 저장 응답이 불명인 상태에서는 동일 요청 재시도만 제공하며 조건 변경으로 중복 저장/생성을 유발하지 않는다. 전체 분석에서 발견한 Dart 타입 추론/중괄호6항목도 수정했다.

### 범위·보존

합성 검수 엔트리만 고정 날짜의 명시적 학습 fixture를 주입한다. 일반 제품은 해당 helper를 import하지 않고 실제 provider/RPC만 읽는다. OCR은 이전 자동 검증 범위를 보존하며 이번에 새 정확도를 주장하지 않는다. 물리 촬영/OS 공유·파일선택은 Owner의 자동 검증 한정에 따라 NOT_TESTED다. APP91 소스·출시 파일·기존 M1–2/A/B/C 검수 산출물과 이전 UI 증거는 유지했다.

급식 자랑은 별도 `codex/meal-community-20261212` worktree에서 병행 개발한다. [공식 급식 범위·독립 자산 재사용](roadmap-monetization-and-in-app-learning.md)을 따르며 내신 브랜치에 병합하지 않았다. 기존 피드/작성/차단·신고 등 구현 상태와 추가 변경은 해당 브랜치/공식 문서에서 별도로 추적한다. Muselry의 운영 데이터·서비스·인증을 연결하지 않는다.

다음은 승인된 무료 기능의 격리 clone/실제 Auth·계정 삭제 검증과 Hosted 배포 패키지 검토, 대학별 최종요강의 미확정 성분 보완, 실제 원본 권리·추출·운영 Worker/공유 연결이다. 운영 적용·유료 실행·출시는 Owner 별도 절차를 따른다. 연구 학생 반입·진접고 OCR·셀티 복구·신규 결제 및 단독 프리미엄 HOLD를 유지한다.

### 최종 검증·검수판

제품 구현 `91d07f21`, PDF binary 보존 포함 소스 `611b9651`. 전용 개발 브랜치에 보존하며 main에 제품 코드를 병합하지 않는다.

| 검증 | 실행 결과 |
|---|---|
| 전체 Flutter | **3,084 PASS / 11 SKIP / 0 FAIL**; 마지막200% 그래프 선택라벨 표현 수정 후 해당 UI6 PASS 추가 |
| 정적 분석 | 최종 `dart analyze lib test` No issues found; diff-check PASS. `flutter analyze`의 한글경로 LSP JSON 오류는 도구 오류로 구분 |
| 신규 입시 SQL | **37 PASS**; 목표 성적 revision/CAS/삭제·본인RLS·NULL lifecycle 포함. 합성 PostgreSQL17 |
| 입시 Rule/HTTP 서비스 | **113 PASS**, 그중 gateway10; 공식 건국 규칙 경계와 기존 환산 회귀 포함 |
| HTTP→실제 SQL/생성 | **13 PASS**; 별도 Dart→실제 SQL transport **2 PASS** |
| 생성 Worker / Flutter | Python30, 학교 Flutter36(신규13+기존23), 실제 PDF/font 렌더6 PASS |
| 입시/인사이트 화면 | 입시 집중25·렌더13, 인사이트 집중39·최종 큰글씨 UI6 PASS |
| 이전 계약 | 성적215·학교37·집계41 SQL의 기존 근거 보존. 변경하지 않은 세 SQL 묶음을 이번 신규 실행 수치에 합산하지 않음 |
| WEB / Android | Flutter JS WEB, 별도 QA ID DEBUG APK **BUILT**; 운영/Store 업로드0 |

실제 WEB 조작: `http://127.0.0.1:9080/`→합성 SQL 서버8768. 목표 성적 저장revision1→브라우저 reload→과목/학기 복원, 현재86.50→예상88.00, 원본3과목 평균1.90 유지 확인. 기출 연계→합성원본 선택→3문항 생성→정답/해설 독립 검증→분리된 두PDF 결과→실제 문제지 본문 렌더 확인. 로컬 서버를 종료하면 이 검수용 DB는 지워진다. 영구 저장 구현은 SQL repository이며, Hosted 운영 설치 완료를 뜻하지 않는다.

Android APK: `Downloads/LegendStudy_InternalLAB_Followup_20261212/internal-lab-followup-synthetic-emulator-qa.apk`, 270039711bytes, SHA256 `68f148cf5dfe5d90f20952d9dd54f2754cb8e0ec58e13b21691240f783f958f0`. `com.legendstudy.app.internallabqa`, 1.0.9-internal-lab-qa/91, emulator10.0.2.2:8768. 물리 설치·공유 OS sheet·Store 제출0. 기존 flutter_tts WASM dry-run/폰트 및 Android AGP/Kotlin 향후 지원 경고는 남아 있으나 JS/DEBUG 빌드는 통과했다.

개별 화면: [현재·목표 비교](assets/internal-lab-followup/admissions-comparison-390-normal.png), [저장 복원](assets/internal-lab-followup/admissions-restored-390-normal.png), [개선 우선순위](assets/internal-lab-followup/admissions-improvements-390.png), [주간·도넛](assets/internal-lab-followup/insights-weekly-390.png), [모의고사 추이](assets/internal-lab-followup/insights-mock-390.png), [원본 선택](assets/internal-lab-followup/generation-select-360.png), [PDF 결과](assets/internal-lab-followup/generation-result-360.png). 모두 명시적 합성 검수이며 제품 기본 수치가 아니다. [실제 문제지 PDF](assets/internal-lab-followup/generation-question.pdf) · [실제 정답·해설 PDF](assets/internal-lab-followup/generation-answer_explanation.pdf). 기계 증거 `data/internal_lab_phase1/followup-verification.json`은45 PNG·2 PDF 해시와 APK·검증 범위를 기록한다.


## Official public data — 2026-12-12

**PARTIAL — 실제 공개 데이터·조회 화면·5과목 PDF 준비·운영 OFF 패키지 구현/격리 검증 완료, 운영 적용 미실행.** 제품 `d1887f22`. Owner의 공식 입시 자료 구축 지시에 따라 종합 자료 조사→원본 확보→원문 셀 추출→기존 계약 매핑→서비스 연결을 수행했다. 기존 ce4379f6 / Wiki ea43c93d와 APP91 출시 산출물, 카드/그래프/UI를 보존했다. 전면 재설계·실제 학생 연구 반입·유료 AI·운영 DDL·콘텐츠 공개·결제 실행은 없다.

### 공식 기관과 실제 원본

| 기관 | 실제 확인 자료/경로 | 적용 학년도 / 게시일 | 확인 형식 | 확인 범위 |
|---|---|---|---|---|
| A. 대입정보포털 어디가 | [2028학년도 대학입학전형시행계획 주요사항 자료집](https://www.adiga.kr/uct/ces/archiveAjax.do) | 2028 / 2026-12-10 | PDF, HTML | ATTACHMENTS_ACQUIRED |
| B. 한국대학교육협의회 | [2028학년도 대학입학전형기본사항 (2026.7.31 개정)](https://kcue.or.kr/news/sub02/sub01.php?at=view&idx=2764740&pagenumber=1) | 2028 / 2025-08-28 | PDF, HWP | ATTACHMENTS_CHECKED |
| C. 경기도교육청 | [경기진학지원센터 관련 공식 안내](https://www.goe.go.kr/goe/na/ntt/selectNttInfo.do?mi=10102&nttSn=2378490&searchAt1=&searchValue1=) | 공시/정책 / 2026-10-22 | HTML | PAGE_VERIFIED |
| D. 경기도교육청 경기진학정보센터 | [2027+2028 대학입학전형 시행계획 검색기](https://more.goe.go.kr/jinhak/subList/30300001883?nttSeq=415&pmode=detail) | 2027,2028 / 2026-05-06 | PDF, WEB | RESTRICTED_USE_DISCOVERY_ONLY |
| E. 서울특별시교육청 교육연구정보원 / 서울진로진학정보센터 | [쎈(SEN)진학 프리뷰 2028 대입전형시행계획 요약](https://school.cbe.go.kr/os-h/M010602/view/5772139) | 2028 / 2026-06-05 | HWP | OFFICIAL_MIRROR_ATTACHMENT_CHECKED |
| F. 시도교육청 진학지원센터 (부산·울산·인천·경남 등) | [2028 대학입학전형시행계획 톺아보기](https://dream.pen.go.kr/sb33.php?md=V&idx=23973) | 2027,2028 / 확인 미완 | PDF, HWP, HWPX | ATTACHMENTS_CHECKED |
| G. 교육부 | [2026 학교생활기록부 기재요령 및 고교학점제 안내](https://star.moe.go.kr/web/contents/m20103.do?id=108056&schM=view) | 2028 / 확인 미완 | PDF, HTML | EXISTING_ARCHIVE_REUSED |
| H. 한국교육과정평가원 | [2028 수능 예시문항 및 안내](https://www.suneung.re.kr/) | 2028 / 확인 미완 | PDF, HTML | EXISTING_MOE_ATTACHMENT_REUSED |
| I. 한국교육개발원 | [2026년 교육기본통계 조사 결과 발표](https://www.kedi.re.kr/khome/mobile2/announce/selectAnnounceForm.do?article_sq_no=36467&board_sq_no=3&currentPage=1&selectTp=0) | 공시/정책 / 2026-08-26 | HTML | PAGE_VERIFIED |
| J. 대학알리미 | [주요지표·신입생 경쟁률](https://m.academyinfo.go.kr/main/main0680/doInit.do?programId=main0680) | 공시/정책 / 확인 미완 | HTML | PAGE_VERIFIED_DATA_NOT_ACQUIRED |
| K. 학교알리미 | [공개용데이터 및 Open API 개발 가이드](https://www.schoolinfo.go.kr/ng/go/pnnggo_a01_l2.do) | 공시/정책 / 확인 미완 | PDF, API, HTML | API_GUIDE_CHECKED |
| L. 공공데이터포털 | [경상남도교육청_대입정보센터 자료실](https://www.data.go.kr/data/15177000/fileData.do) | 공시/정책 / 2026-10-27 | CSV, JSON, XML | API_SCHEMA_VERIFIED_NOT_CALLED |
| M. 국가교육과정정보센터 | [2022 개정 교육과정 원문 및 2026 일부개정 고시](https://ncic.re.kr/bbs/eduNotice2022/list.do) | 2028 / 2026-01-21 | HTML | LIST_VERIFIED_ATTACHMENT_NOT_ACQUIRED |
| N. EBSi | [2028학년도 고1를 위한 입시자료집](https://school.cbe.go.kr/seowongo-h/M010801/view/5563761) | 2028 / 2025-08-19 | PDF | OFFICIAL_MIRROR_LIST_VERIFIED |
| O. 대학별 공식 입학처 | [대학별 시행계획·모집요강·공식 입결](https://www2.yonsei.ac.kr/entrance/plan/2028_plan.pdf) | 2023,2024,2025,2027,2028 / 확인 미완 | PDF, HTML | EXISTING_AND_NEW_SOURCES |

[기관별 메타데이터·첨부 URL·SHA·제한](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/data/internal_admissions/public_institution_survey.json), [어디가 종합 원본 manifest](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/data/internal_admissions/institutional_adiga_sources.json), [정량 집계](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/data/internal_admissions/public_data_counts.json)를 구분한다. 최신 홈페이지/목록 확인이 파일 확보나 환산 규칙 검증을 뜻하지 않는다.

- 이번 범위 실제 확보: **PDF 9개**(어디가 4개 4,075쪽 + 대교협 기본사항·부산 2종·학교알리미 API 가이드·어디가 권장과목 인천 공개본 5개), **HWP 1개**, **공식 입결 HTML 12개**. 입결 9개 HTML에서 원문 연도를 확인해 추출했고 나머지 3개를 입결로 계수하지 않았다. XLS/XLSX/CSV/HWPX 원본 확보와 인증 API 데이터 호출은 **0**. API 가이드/명세 확인과 실제 API 데이터 확보는 별개다.
- 대교협 기본사항은 2025-08-28 게시, **2026-07-31 개정** 55쪽. 파일 URL의 2026/10/20을 공식 개정일로 오인하지 않았다. 농어촌 요건 PDF19/인쇄15쪽을 텍스트와 렌더로 대조했다. 중·고 경로 학생+부모 / 초·중·고 경로 학생, 입학~졸업 연속기간·거주기록 요건을 구조화했으며 대학별 세칙과 개인 자격 판정은 분리한다.
- 경기도 194대학 검색기는 상업적 이용·변형 불허를 확인하여 발견 경로로만 사용했다. 서울 원기관/EBSi WAF는 우회하지 않았다. 오송고 공식 첨부 SEN HWP는 실제 HWP 컨테이너·배포용 보호 플래그를 확인해 **본문 추출하지 않았다**. NCIC 2026-01-21 개정 목록은 확인했으나 상세 링크 404, 첨부 미확보다. 학교알리미는 학교 집계정보이며 학생 성적/입결이 아니다. 공공데이터의 게시판 메타데이터 허락은 연결 문항의 저작권 허락이 아니다.
- 기존 `acquire.py`의 SHA 보관을 재사용하고 기본 실행은 로컬 SHA가 일치하면 재수집하지 않는다. `--refresh`만 새 관측을 수행하며 이전 관측을 보존한다. 원본은 Git 밖에 둔다. 해당 보관 경로의 보존 snapshot은 **40파일/40고유 SHA**, PDF18·HTML21·HWP컨테이너1(기존 확보분 포함), `/Users/woojinchang/Downloads/LegendStudy_OfficialAdmissions_20261212/official-source-snapshot.tar.gz`; index·SHA는 registry에 기록했다. 원문 공개 재배포는 허용 처리하지 않았다.

### 실제 데이터 구축과 환산 범위

[공식 입결](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/data/internal_admissions/official_outcomes.json): **2대학**, 확인 캠퍼스 **2개(연세 서울/미래)**, 가천은 **캠퍼스 미분리 버킷 1개**다. 2023·2024·2025 세 입학연도, **1,921개 학년도·전형·모집단위 조합**, **9,435개 공개 지표** 중 숫자 8,448 / null 987(미공개 891, 미해석 96). 농어촌 297조합 / 1,381지표. 합격자 개인 레코드 수가 아니다. 대학/캠퍼스 내 원문 모집단위 명칭은 가천73·미래16·서울141, 전형 명칭16·21·13; 현재 학과 동일성으로 자동 병합하지 않는다.

[2028 종합 모집인원](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/data/internal_admissions/institutional_quotas_2028.json): 가천·건국·연세·중앙 **4대학 1,070건**, 농어촌 141건. 어디가 자료기준2026-10-20/게시12-10, PDF7·26·234·295쪽의 셀/행/열/항목 위치와 SHA를 연결했다. 본교/분교 표기를 실제 캠퍼스 명칭으로 추정하지 않았다. 대학 원문 교차확인 **PENDING**, 환산 catalog 비활성. **2028 실제 입결 0건**이다.

원본과 일치한 추출 상태를 `EXTRACTED_SOURCE_CELL_MATCHED` 또는 `INSTITUTION_SUBMITTED_AGGREGATE_SOURCE_CELL_MATCHED`로 기록한다. 전형 전체 의미 검증 완료로 부풀리지 않는다. 모집인원/경쟁률/최종 충원합격 **순위**/등록자 평균/50·70·90%/대학별 환산점수·만점을 별도 지표로 보존한다. `x:1`은 분모1이 명시된 경우만 경쟁률로 파싱하며 비공개·미해석을0으로 만들지 않는다. 소스가 명시하지 않은 모집시기/분모/정확한 산식 revision은 unknown이다.

서비스는 기존 **4개 binding**을 유지한다: 연세 서울·미래 및 건국GLOCAL 교과 성분 **3개**, 중앙 수능최저 전용 **1개**. 점수 계산 대학 **2개(3캠퍼스 범위)**, 조건까지 포함한 대학 **3개**, 전형 전체 총점 **0개**, 확률 **0개**, 새 VERIFIED binding **0개**. 가천의 기관 제출표 기반 후보 논리식1개(5/9등급 프로필2개)는 기존 deterministic Rule v2로 실행·합성 검산했지만 대학 원문 대조가 끝나지 않아 서비스에 노출하지 않았다. 경희 교과 가중·성취도 대체는 원문과 종합표가 일치하지만 등급 환산표 미공개로 공식 계산 범위를 늘리지 않았다. 지원자격/정성평가/전체총점은 임의 생성하지 않는다.

기존 `internal_admissions_analyze.public_history`와 [공개 입결 화면](assets/official-data-20261212/admissions-history-390-1x.png)을 연결했다. 학년도·농어촌·당시 모집단위 필터와 출처 상세보기만 제공하며 현재 5등급 성적과 과거9등급 입결의 수치 차이/안정권/확률은 제공하지 않는다. 동일 대학ID+캠퍼스만 반환하며 개인정보 성적은 history 화면에 전달하지 않는다. compact DTO v2로 서울 응답을 **3,143,134→545,122bytes**로 줄였고 source URL/hash·표 위치를 복원 검증했다. 새 입결 DB/사용자 identity를 만들지 않는다. [오프라인 재현·Schema 매핑](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/tool/internal_admissions/README.md)을 따른다.

### AI 응용 문제와 A4 PDF

기존 Worker·작업 상태·실행권한·검수 receipt·unknown 재처리를 재사용한 5과목 계약/실제 Responses adapter를 준비했다. 기존 수능 자료는 `publication_allowed=false`/rights 미확인이므로 재사용하지 않았다. **국어·영어·수학·사회·과학 독립 제작 10문항**, 생성 전 원본 분석/평가 요소→문항·정답·해설→독립 검증→문제지/해설 PDF 계약을 구현했다. fixture 참조 답안·지원 계산 PASS와 실제 모델 의미 검증 NOT_RUN을 명시적으로 분리한다. 고정 fixture 난도를 AI 난도 조절로 표시하지 않는다.

[문제지](assets/official-data-20261212/ai-questions.pdf)와 [정답·해설](assets/official-data-20261212/ai-answers.pdf)은 **A4 각5쪽**, 한글 TrueType 내장·수식·공통지문·표·그래프·이미지·문항/배점/페이지번호를 포함한다. 전체10쪽과 [Flutter 실제 완료 화면](assets/official-data-20261212/ai-five-subject-completed.jpg), [수식 미리보기](assets/official-data-20261212/ai-korean-math-preview.jpg), 실제 브라우저 다운로드 PDF를 확인했다. 별도 APP/WEB HTTP 요청이 같은 owner/job/콘텐츠/PDF를 복원하는 합성 서버 통합 검증을 통과했다. 실제 hosted 계정 간 공유·물리 기기 공유는 NOT_TESTED다.

초기 V2 claim이 legacy provider binding을 반환하여 실제 생성 경로가 실패하는 결함을 발견했다. job에 고정한 binding을 claim에 사용하도록 수정하고 cold-cache HTTP/실제 화면으로 재검증했다. [증거·파일 해시·권리·실제 테스트](assets/official-data-20261212/ai-readiness.json) 참조.

모델 제안은 [GPT-6.2 Sol](https://developers.openai.com/api/docs/models/gpt-6.2-sol) 생성 / [GPT-6.3 Astra](https://developers.openai.com/api/docs/models/gpt-6.3-astra) 독립 검수다. 2026-12-12 공식 Standard 입력/출력 단가 $2/$10, $8/$40 per1M tokens. **문항당** 생성5k/3k + 검수8k/2k 가정 $0.184, 10문항 약$1.84, 제안 예산$5(승인·실측 아님). 전체 요청의 지시문/schema/입력과 출력 상한을 로컬 보수 예약하되 공급자 결제 hard cap으로 주장하지 않는다. 실제 유료 호출 **0회**; 실행 허가 기본false, source권리·모델·호출수·만료·예산 검사. 프리미엄/결제 계속HOLD.

### 무료 기능 운영 준비와 실제 차단점

[운영 후보 안내](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/supabase/candidates/internal_lab_release_20261212/README.md), [해시 고정 manifest](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/supabase/candidates/internal_lab_release_20261212/manifest.json), [62개 격리 검사](https://github.com/LC3808/legendstudy-app/blob/d1887f22d0ccda4627c84121a9573ae872c23177/supabase/candidates/internal_lab_release_20261212/test-result.json). **preflight → install 단일 transaction/기본OFF → postflight → 기능별 실제 검증 → guarded enable**, OFF/데이터 보존 복구까지 실행 가능한 SQL로 준비했다. install SHA `e6da219d026ecdca019d77d3dd329436ff5e829529a3aca26e237736a3e7e39d`. fixture/observed lifecycle definitions는 운영 설치 대상이 아니다. Owner 승인 전 운영 적용하지 않는다.

실제 read-only metadata에서 신규 내신 table/RPC 미설치, 기존 개인 학습·목표·회원탈퇴 계약과 private bucket4종을 확인했다. 서로 다른 탈퇴 잠금 seed를 발견하여 기존 lifecycle lock을 신규 mutator12개 앞에 재사용했고, hosted 기본 ACL의 광범위 자동권한을 격리 재현해 신규 domain allowlist로 제한했다. 기존 서비스의 함수/권한/bucket을 변경하지 않았다. `internal_lab_capabilities()`는 전 기능false, peer/AI는 상수false. HTTP 환산 Gateway도 literal boolean true가 아니거나 RPC가 없으면 **503 FEATURE_DISABLED**로 닫는다.

출시 차단은 실제 Auth JWT/PostgREST/APP·WEB 계정전환/탈퇴 worker 검증, TLS Gateway 배포다. 학교 기능은 추가로 신뢰 가능한 byte validator·권리 검수·Storage API와 signed URL·실제 파일 purge consumer/receipt가 필요하다. 로컬 Docker daemon 부재로 실제 Supabase Auth를 검증하지 못했으며 GUC fixture를 실제 JWT 성공으로 보고하지 않는다. 삭제 outbox는 물리 파일 삭제 worker가 아니다. 기능별 검증으로 분리해 학교/전 대학 구축/유료 AI 때문에 기본 성적 출시를 막지 않는다.

### 검증·보존·다음 작업

- 전체 Flutter **3,091 PASS /11 SKIP**. 이후 compact history 최종 변경은 별도 입시 focused 검증. 최종 입시 Python **130 PASS**, Flutter 입시 **30 PASS**, Analyze PASS. [통합 검증·빌드·해시](assets/official-data-20261212/verification.json)에 범위와 중복 집계를 구분했다.
- AI Python47 PASS, generation Flutter16 PASS, 추가 UI 렌더3 PASS, 공통 로컬 HTTP14 PASS, production Gateway12 PASS(입시 Python 집계에 포함, 중복 합산 금지). 운영 후보 PG17 **62 checks PASS**, manifest PASS. 실기기 OCR는 Owner 결정대로 이번 범위 제외.
- 운영 DDL/배포/유료AI/연구학생 반입0. APP91 1.0.9(91) RELEASED·기존 학습/논술/수능 보존. 개인 인사이트의 기존 실제 기록·그래프, peersOFF와 인과 단정 금지 유지.
- 급식 자랑은 별도 worktree/branch 유지. 공식 main `8c0cb599` 기준 최종UI/출시준비 Flutter123+OFF4·SQL154/복구7·양OS/WEB BUILT, 운영/실계정·기기/UGC운영 검증 잔여. 본 내신 작업에서 병합·배포하지 않았으며 먼저 준비된 무료 기능의 독립 출시 정책을 유지한다.
- 다음: 접근 가능한 대학 원문으로 신규 후보 대조, 미해석96·캠퍼스/전형시기 불명 항목 보완, 2028 모집단위/정성·권장과목 coverage 확대; 실제 Auth/Storage/탈퇴 검증 및 Owner 운영 결정; 별도 승인 범위에서 소량 모델 실행 후 과목별 의미 검증. 2028입결·합격확률·전 대학 전체 환산·대량AI·실제학교원본권리·물리기기·운영출시는 미완료다.

보존 검토7항: 원 발표/개정/입학연도/관측시점 분리, 원본 SHA·locator 유지, append revision과 conflict 보존, 기존 대학/사용자 식별체계 재사용, 개인 Learning/Decision과 공개 Outcome 분리, 공개 사실/원문권리·개인삭제 목적범위 분리, 파생 환산/입결 비교/예측의 기준·재계산·5/9체계 분리. 실제 학생의 자료 수집을 승인하거나 추가하지 않았다.

최종 제품 소스 `d1887f22`의 WEB debug JavaScript 및 Android 격리 검수 APK **BUILT**. APK `com.legendstudy.app.internallabqa`, 1.0.9-internal-lab-qa(91), emulator 로컬 Backend 전용이며 실제 기기 설치/배포는 NOT_TESTED다. WEB WASM 사전 검사와 Android AGP/Kotlin 향후 지원 경고는 남아 있으나 해당 빌드는 성공했다. 실제 브라우저에서 [공개 입결](assets/official-data-20261212/admissions-history-live.jpg) → [농어촌 필터](assets/official-data-20261212/admissions-rural-live.jpg) → 원문 SHA/셀 위치를 확인했다. 합성 학생 성적과 공개 기관 입결을 구분하며 환산 입력이 불충분할 때 수치를 만들지 않는 상태도 확인했다. 검수 URL `http://127.0.0.1:9081/`, 재시작 계약은 제품 소스의 `tool/internal_lab_review/README.md`를 따른다.


## Admissions expansion — 2026-12-12

제품 `e782a722`. 기존 d1887f22/cc792748/fdf6046d와 APP91을 보존하고 원문 대조·실제 데이터·Native 화면·일정 연결을 확장했다. 운영 적용/배포0. [정량·빌드·검증](assets/admissions-expansion-20261212/verification.json), [원문·산식 근거](https://github.com/LC3808/legendstudy-app/blob/e782a722966388252601c0d722852ee0c072a6ca/data/internal_admissions/verified_expansion_evidence.json), [재현 방법](https://github.com/LC3808/legendstudy-app/blob/e782a722966388252601c0d722852ee0c072a6ca/tool/internal_admissions/README.md).

| 범위 | 이전 → 현재 | 의미와 한계 |
|---|---|---|
| 2028 모집 | 4대학 1,070 → **10대학 4,204개 공개값** | 기존 종합PDF18쪽, route key4,144; 대학 원문 전수대조 PENDING |
| 농어촌 모집 | 141 → **695개** | 농어촌만 해당; 혼합자격1개는 별도 |
| 공개 입결 | 2대학 9,435 → **4대학 13,551지표** | numeric12,138/null1,413(비공개1,317/미해석96), 2,668routes |
| 농어촌 입결 | 1,381 → **1,741지표 /369routes** | 일반/혼합 기회균형과 분리 |
| 환산 | 수치2대학3scope → **4대학6scope** | 중앙 수능최저1scope 포함 전체5대학7scope; 전체총점/확률0 |
| 공식 일정 | **2대학6건** | 2027 특정 전형·학과의 최초발표·문서등록 시작/마감, 운영 반입0 |

모집 범위는 가천·건국·경북·경희·단국·부산·연세·전남·중앙·충남. 신규 다운로드 없이 이미 확보한 종합표에서 검증된 추출 유형을 확대했다. 입결은 기존 연세 서울/미래·가천을 보존하고 단국 죽전2023–2025 **3,522지표**, 건국 GLOCAL2024–2026 **594지표**를 추가했다. 알려진 캠퍼스4개와 가천 미확인1bucket을 구분한다. 건국의 수능 백분위/의예 표준점수를 내신 등급으로 취급하지 않으며 충원순위를 충원인원·충원율로 만들지 않는다. 부산 입결 페이지는 발견했으나 이번 구조화 완료 건수에는 포함하지 않는다. 2028 실제 입결0.

신규 주요 원본은 가천 대학작성 시행계획PDF(어디가 공식 배포), 건국 GLOCAL 입결PDF, 단국 어디가3개년HTML 및 최신 모집요강 메뉴HTML이다. 단국 최종요강은 기존 원본을 재사용했다. 일정은 연세 모집요강·공식 캘린더와 단국 최종요강을 대조했다. source SHA/발표일/확인일/revision/page·table·row·column을 유지한다. 신규 확보와 기존 원본 재확인을 혼동하지 않으며 XLSX/CSV/API의 신규 확보를 주장하지 않는다. 원문은 기존 Downloads 경로의 **official-source-expansion-20261212.tar.gz**에 이전 snapshot과 SHA중복 없이12개를 추가 보존(이번 다운로드 수와 다름), 참조원본 누락0; 공개 재배포 허가로 해석하지 않는다.

### 실제 계산과 비교 범위

가천2028 한의예과 **학생부우수자·농어촌(교과)** 2scope: 원문 국수영과와 기관 종합표 국수영사과가 달라 원문을 적용하고 충돌을 보존했다. 대학 공통 scope이며 campus는null, UI는캠퍼스미확인. 한의예의 전형별 수능 반영 영역을 분리하고 개인 농어촌 자격은 확정하지 않는다. 단국2027 죽전 국어국문 **지역균형선발**은2024입학/2015교육과정/9등급 재학생의 교과95% 성분, 출결5%·학교폭력 감점/전형총점 제외. 단국 다음학기 입력은미지원 표시, 기존 과목 한등급 개선은지원. 기존5등급 SQL시나리오 제약을 우회하지 않는다.

실제 합성HTTP/브라우저에서 가천 교과99.00·한등급 개선+0.33을 확인했다(실제학생 결과 아님). null캠퍼스끼리 과거입결이 자동연결되는 결함을 수정하여 가천 환산은유지하고 history는CAMPUS_NOT_VERIFIED로비움. 공통Rule Engine/기존catalog·목표저장RPC 재사용; 신규분석RPC0. 원문 근거의 부분성분 VERIFIED와 전형전체/입결비교가능 상태는 구분한다.

[실제 비교 화면](assets/admissions-expansion-20261212/admissions-history-390-1x.png) · [연도별 추이](assets/admissions-expansion-20261212/admissions-history-trend-390-1x.png). 동일학년도/원문표/지표의 모집·경쟁률은학과/전형 가로막대, 정확한동일명칭의 연도별 공개값은선그래프. 누락·중복관측은공백이며 임의보간0; 연도별전형조건이같다는의미아님. 성적/환산점수/충원율의근거부족비교는OFF. schema3에population/척도/환산revision/비교계약/PDF쪽수를보존하고 대학PDF출처를어디가자료로잘못표시하지않는다. 실제Flutter360/390/글자200% 6렌더확인. 한글칩/지표변경후선택창소실/nullcampus파싱결함수정.

### 일정·무료 기능 운영 준비

[기존 D-Day 연계](https://github.com/LC3808/legendstudy-app/blob/e782a722966388252601c0d722852ee0c072a6ca/supabase/candidates/internal_admissions_calendar_20261212/README.md)는신규테이블/publicRPC0. 기존admin save의eventID/CAS/멱등요청·revision을재사용하고 실제6건을반입계획으로준비했다. 관심일정은별도기본OFF후보, 명시학년도와확인된scope만연결하며 관심/application/both를구분한다. 날짜정정·목표삭제재추가뒤에도숨김기억유지,복원은최신일정. 목표를실제지원·합격으로추정하지않는다. 동시출판/관심추가는기존화면진입sync로정합화하는 eventual범위,알림보장0. 예정/충돌/PENDING은공개하지않고 전국공통일정을대학확정일정으로만들지않는다. 현재수시계약이며정시자동연결미지원.

[무료LAB 패키지](https://github.com/LC3808/legendstudy-app/blob/e782a722966388252601c0d722852ee0c072a6ca/supabase/candidates/internal_lab_release_20261212/README.md)는7catalog 반영후SQL62PASS,install SHA c2551d80b42e9fc399bae00795461da745dbd5274f93f296bc3db0c2fb91933a. 별도관심달력20testsPASS/기본OFF. 실제Auth토큰없음401/잘못된토큰403만PASS; 유효JWT·Storage·실제탈퇴worker·APP/WEB실계정은NOT_TESTED. 운영import/install/enable/deploy0. 실제검증후Owner운영절차,전체대학구축완료를기본무료출시조건으로추가하지않는다.

### 승인된 AI 실행과 미완료

Owner가5과목10문항/최대15호출/예상$2.72/로컬상한$5를승인했다. 기존Worker에정답비공개독립풀이→8항목검수→일치검증을연결,코드/원본/계획해시고정·자동재시도0. **첫국어생성1회가HTTP401로거부되어즉시중단**, 생성성공0/실제품질검증NOT_RUN/신규PDF0. 반환사용량없음으로실제청구비용은UNKNOWN,0달러라주장하지않는다. [비밀제거실행증거](assets/admissions-expansion-20261212/ai-attempt.json). 기존fixture10문항/PDF는보존하며AI품질성공으로보고하지않는다. 유효한자격증명준비와이중실행을막는재개절차가남는다. 운영논술키교체/자동재시도/공개/신규결제0.

### 최종 검증·다음 범위

변경분Flutter **88PASS**, 최종전체AnalyzePASS, 입시Python149PASS, 기존입시SQL37PASS, 무료releaseSQL62PASS, 달력20PASS, AI준비Python57PASS, 합성HTTP14PASS. 중복suite를합산하지않으며 이전전체Flutter3091/11SKIP은이번재실행값아님. 제품e782a722 WEB/Android격리QA **BUILT**,실기기/Store미실행. 새검수URL http://127.0.0.1:9082/ (로컬8770필요);APK/원문해시는통합evidence참조. WASM예비검사의flutter_tts경고및Android도구향후지원경고는잔여,JS/Android빌드는성공.

남은것: 전대학·전학과확대/원문대조미완모집표/입결미해석96/정성평가·전형전체총점/정시·더넓은일정/실제AI품질/정상Auth·Storage·탈퇴·APPWEB·물리기기/운영출시. 급식/학교닉네임모달/수능콘텐츠는공식main의별도작업을보존하고이커밋에제품병합하지않았다. 보존검토7항: 발표·사실·확인시각분리;SHA/locator재현;원문정정revision보존;기존학생ID유지;관심/지원/Outcome분리;공개사실/개인권한삭제분리;그래프·매칭·D-n은재계산되는파생값. 연구학생수집0.


## Result-first UI — 2026-12-12

제품 `2d2b646d`: 공개 입결의 숫자 카드·짧은 라벨·정보 아이콘, 환산/예상 성적/입력 안내 정리. 계산·데이터·비교 검증 변경0. 변경분28/29·최종입결6(중복집계금지) 및 Analyze PASS. [실제 화면·범위](internal-lab-ui-spec.md#2026-12-12-결과-중심-문구-정리).

## APP93 운영 연결 2026-12-16

[수능 직접 입력](suneung-lab-manual-score-input-ui-2026-12-16.md)은 운영 적용했다. 내신 LAB은 별도다. 운영 메타데이터에 internal_lab_release와 내신 성적·입시·기출 RPC가 없으며 INTERNAL_LAB_ENABLED 기본 OFF 유지. 신규 결제·통합 프리미엄 HOLD.

| 영역 | 준비 내용 | 잔여 |
|---|---|---|
| 성적·인식 | 입력·정정·일괄 저장, 사진·PDF 인식 및 검토 화면 | 운영 인증·저장·Storage·탈퇴 검증 |
| 목표·환산 | 목표·시나리오, 4대학 6개 범위 부분 환산 | 전체 총점, 환산 API HTTPS 연결과 운영 검증 |
| 공식 입시 | 위 10개 대학 모집 4,204값, 4개 대학 입결 13,551지표 | 원문 전체 대조·운영 반입 |
| 학교 기출·학습 분석 | 검색·열람과 학습 추이·과목 분석 화면 | 권리 승인 자료와 운영 데이터 종단 검증 |
| APP/WEB | 공유 계약과 앱 구현, 격리 패키지 | 별도 내신 설치 승인·운영 연결·양쪽 실제 계정 검증 |

[내신 Worker a63f8340](https://github.com/LC3808/legendstudy-app/commit/a63f8340)은 기존 Provider에 INTERNAL_LAB_OPENAI_API_KEY만 전달한다. 공용·논술·수리논술 키로 대체하지 않는다. 키는 저장소·앱·웹 번들에 넣지 않는다. 이전 401 요청은 재실행하지 않고 변경된 코드의 계획 해시와 새 실행 기록을 사용한다. 전용 키 격리·일회성 승인 소진·모의 전송·PDF 검증 11건 통과(수정 후 실패 항목만 재검증). 실제 모델 호출과 별도다.

### 2026-12-16 전용 키 실호출과 자체 제작 예시 검증

- LegendStudy 내신 전용 키 등록 후 인증 200. 기존 논술·수리논술 키와 운영 설정 변경 없음. 키 값과 원문 로그는 기록하지 않는다. 전용 실행 환경에만 주입한다.
- **학교 시험지 샘플과 실제 기출 입력은 0건이다.** [fixture_sources 원문](https://github.com/LC3808/legendstudy-app/blob/b67f57d9/tool/essay_lab/school_content_v2.py#L114-L126)은 12월 12일 자체 제작 예시다. 국어 마을 도서관 지문, 영어 씨앗 도서관 지문, 사회 가상 마을 교통 자료, 과학 수레 위치 실험으로 객관식 각 2문항을 생성했다. 실제 교사 출제 방식·문항 난이도·변형 품질은 NOT_TESTED.
- 국어·영어 통과 후 수학은 이차방정식 한 줄을 바탕으로 생성한 응답이 UNSAFE_MATH로 거부됐다. 수학 PDF 없음. 안전 필터는 그대로 두고 [기존 Worker의 수식 지시와 과목별 실행 범위](https://github.com/LC3808/legendstudy-app/commit/b67f57d9)를 보완했다. 모의 전송 검사 12건 통과. 사회·과학만 별도 실행했다. 신규 키 사용 모델 호출 7+6=13회, 로컬 예약 추산 합계 2.376198 USD. 청구액은 미확인. 수학 재실행과 한도 증액은 미승인.
- 자동 독립 풀이와 8항목 검수 통과는 4과목 8문항. A4 문제지 4개와 정답·해설 4개 총 9쪽의 해시·정답 분리·한글·표·그래프·수식·잘림을 확인했다. 과학 2번은 앞쪽 표를 참조한다. PDF는 로컬 비공개 자료이며 교과 전문가 검토 전이다. 공개·운영 데이터 반입 없음. 후속 평가에는 사용 권한과 개인정보 처리를 확인한 실제 시험 샘플이 필요하다.

## APP93 2026-12-16

무료 성적과 목표 운영 연결 DONE. 부가 기능 PARTIAL. 제품 74326bb0, 백엔드 089ab4d9 (codex/internal-lab-phase1-20261212, supabase/candidates/internal_lab_release_20261212), WEB 42031eca9eb322f87eb58691625e71e3435ff01f.

- 사전 점검 후 free_install.py 출력만 운영 적용. 시험지 스키마·스토리지 변경 없음. app93_enable.sql은 실인증 후 본인 CRUD, 타인 격리, 7개 카탈로그와 목표 설정을 검증하고 검수 행을 롤백하는 실행 기록이다. 등급·목표 필수 증거 목록은 auth_jwt로 조정하고 활성화 트랜잭션에서 핵심 동작을 확인했다. 개별 후속 근거는 app93_results.sql 참조. 계정별 권한 예외 없음. 익명 쓰기와 회원 테이블 직접 쓰기 차단 확인. 중단 시 기존 internal_lab_release.set_feature('grades',false) 사용.
- [Galaxy](assets/app93-csat/android/live-internal.png) 및 [iPhone](assets/app93-csat/ios/live-internal.png) 분리 검수 앱에서 일반 회원 세션으로 2과목 입력 화면과 일괄 저장, 실제 저장소 재조회·등급 수정·삭제, 목표 저장·조회·삭제 검증. 검수 입력값은 합성 자료. 다른 검수 회원의 성적 목록에서 보이지 않았다. 실기기에서 수정·삭제는 저장소 호출로 확인. 전체 메뉴 수동 검수는 아님.
- WEB의 기존 안내 페이지를 일반 회원 성적 관리에 연결. 학교 설정 뒤 석차등급 과목 등록, 등급 수정과 과목 삭제 지원. 실제 React 컴포넌트와 운영 Auth/RPC로 Galaxy 수학 3등급 조회 → 4등급 수정 → 삭제 및 영어 신규 등록·삭제 통과. jsdom에서 검증. 타입·린트·경로 15건 및 정적 빌드 통과. Functions 이중 포장을 수정한 뒤 Pages 0d932e91-2e34-45b0-b3d1-eb64fce61e5a 성공. [내신](https://lab.legendstudy.com/score-analysis/)과 [MY](https://lab.legendstudy.com/account/) HTTP 200, 배포 HTML 일치, 그 외 기존 manifest 변경 0. 배포 후 브라우저 로그인 CRUD는 별도 미검증.
- 성적·목표 목록 비움 확인 후 신규 검수 회원 1건만 DELETION_PENDING. 2026-12-30 19시 58분 48초 KST 이후 기존 Worker 처리와 성적·목표·이력 실제 삭제 검증 필요. 14일 유지. 자동채점·오답노트와 기존 회원은 변경하지 않았다.
- 성적 기반 기본 분석과 목표 선택 범위 제공. 모집 자료 10대학 4,204값, 입결 4대학 13,551지표, 환산 4대학 6성분은 기존 구축 기록이다. 전체 입결 조회·대학별 환산 공개 미완료. 별도 학습 인사이트, 분석 게이트웨이, 비교, 시험지, AI OFF. 유료 AI 호출 없음. 추가 결제·통합 프리미엄 HOLD.
- 2차 개발은 시험지 업로드 → 스캔·이미지 보정 → 원본 보존 → DB와 Registry ID 연결 → 자료 기여 포인트 → 다른 학생의 검색·열람 → AI 응용 문제 생성 → 문제지·정답·해설 PDF 다운로드 → 구독·포인트 이용 순이다. 기존 Worker·PDF 자산 보존. 실제 학교 시험지 샘플 제공 전까지 생성 보류.

## APP94 시험지 20261216

**PARTIAL · DEPLOYMENT_PENDING**. APP93 운영 성적·목표, 수능 LAB, 서명 산출물 유지. 제품 main 병합·운영 적용·Store 변경 없음.

|저장소|APP93 기준 → push 후보|범위|
|---|---|---|
|APP|74326bb0 → [ac549672](https://github.com/LC3808/legendstudy-app/commit/ac549672)|codex/app94-school-exams-20261216. PR #14 de3a7633의 과목 표시와 난이도·문항 수·범위 선택 UI 선별. 기존 GradeHome·성적 그래프·하단 탭·검색/업로드·PDF Viewer 재사용. school_exams 활성 시 메뉴 노출. 촬영/불러오기 우선, 사진 방향·명암 미리보기, 재촬영·정렬, 상세 필터, 시험별 요청 및 계정 보관함. 기존 문의 경로로 신고.|
|Backend|089ab4d9 → [e11b917b](https://github.com/LC3808/legendstudy-app/commit/e11b917b)|codex/app94-exam-backend. supabase/candidates/school_exams_phase1 격리 전용. 원근·배경 보정, Vision OCR, 식별정보 라인 가림, PDF, Registry·기여·요청·열람 권한. 기존 수식 검사와 출력에 인라인 구분자 정규화 및 명령 제한.|
|WEB|42031ec → [7838f31](https://github.com/LC3808/legendstudy-lab/commit/7838f31)|codex/app94-exams-web. 기존 NEIS·계정·PDF 모듈과 APP 동일 RPC·비공개 버킷 계약. 학교 조회·단일 PDF 업로드·보관함 다운로드, 실전 10문항 요청 저장.|

### 이력 보존과 운영 원칙

[보존 검토](longitudinal-learning-admissions-data-strategy.md) / [결정](decisions.md#app94-시험지-20261216)

1. 시험 시점과 등록·기여·철회 시점을 구분한다.
2. 당시 NEIS 쌍·학년도·학년·학기·유형·과목·교육과정으로 Registry를 묶고 원본 해시와 순서를 보존한다.
3. 추가 자료와 정답지는 별도 업로드 버전이다. 같은 파일 집합의 중복 완료는 거부한다. 기존 자료를 덮어쓰지 않는다.
4. 동일 계정 기준으로 기여와 생성 결과를 연결한다. 학교 변경으로 이전 소속을 바꾸지 않는다.
5. 학습 자료 기여이며 성적·입시 결과로 집계하지 않는다.
6. 원본은 본인 전용이다. 정리본도 비공개 버킷에 두고 기술·권리·개인정보 확인 후에만 공개한다. AI 권한은 별개다. 철회 시 접근을 끊고 파일 정리를 기존 큐에 남긴다.
7. OCR·분석은 자료 버전에 속한 파생 기록이다. OCR이나 생성 결과의 정확성을 확정하지 않는다.

### 검증과 남은 작업

- Flutter 변경 범위 analyze PASS, 시험지 21개 PASS, 추가 설정 UI 포함 360·390·200%·키보드 4조건 PASS. 390 렌더에서 문항 칩 글꼴 수정 확인. WEB tsc, 프로필 17개와 검색·보관함 모의 테스트 1개 PASS.
- 격리 PostgreSQL test_isolated.py --journey 58개 PASS. Storage는 로컬 대역이다. 사진 보정·OCR과 합성 PDF 등록을 별도로 검사했다. A 등록, 스캔 Worker 비공개 처리, 테스트용 권리 확인, B 검색·해시 확인, 기존 자체 제작 10문항 참조 검증 및 A4 문제/정답해설 분리, B 전용 결과와 철회 검증. 수식 등 콘텐츠 테스트 19개 PASS(중복 메서드 정리 전 실행). 합성 원본 해시로 기존 참조 문항을 선택하고 테스트가 결과를 직접 연결한다. 실제 시험 분석·유료 모델 생성 실증은 없다.
- NOT_TESTED: Docker 데몬 연결 불가, 별도 PostgREST 없음. 실제 JWT·Storage·APP/WEB 교차 검증, 기기 촬영, 실제 시험지 화질·필기·개인정보 누락 확인 필요. macOS Vision 의존 Worker 배치와 운영 권한 적용 전 후보 SQL 직접 설치 금지.
- 후속: 정리본 페이지별 미리보기와 PDF 내부 재정렬, 자동 가림 검토(필기 누락·지문 손실 위험), 보완본 병합·유사 중복 판정, OCR 검색과 문항별 분석 재사용, 신고 처리 연결, WEB 필터·미리보기 보완. 대기 요청에서 기존 생성 Worker·독립 풀이·결과 저장까지 실연결 필요. 실제 시험지 확보와 검증 범위·비용 결정 후에만 내신 전용 키로 검증. 실제 포인트 원장·차감과 결제는 HOLD. 검수 자료 운영 공개 없음.

## APP94 수업 자료 20261216

[APP94 통합 범위](#app94-시험지-20261216)와 [Owner 결정](decisions.md#app94-수업-자료-20261216)을 함께 적용한다. 상태 PARTIAL · DEPLOYMENT_PENDING.

- APP [f6f1010e](https://github.com/LC3808/legendstudy-app/commit/f6f1010e), Backend [12a7bdee](https://github.com/LC3808/legendstudy-app/commit/12a7bdee), WEB [4f1a710](https://github.com/LC3808/legendstudy-lab/commit/4f1a710) 각각 기존 APP94 브랜치에 push. APP93 운영 및 main 제품 미변경.
- [화면](internal-lab-ui-spec.md#app94-수업-자료-20261216) · [저장 및 요청](internal-lab-api-spec.md#app94-수업-자료-20261216). 기출 단독 A, 학교 기출 없이 수업 자료 단독 B, 같은 과목의 기출과 수업 자료 결합 C를 격리 DB에서 기존 SchoolContentWorker 입력까지 확인. 검수용 OCR과 권한 상태 주입. 외부 모델 호출·실제 결과 생성·실지급 없음.
- 격리 PostgreSQL --journey 73 PASS(누적). 검증된 본인 묶음 재사용, 타인 조회·첨부 및 공개 차단, 미동의 차단, 기여 제외, 철회와 요청 정리 포함. 수식·분리 PDF 등 콘텐츠 18 PASS. Flutter 변경 범위 analyze PASS, 시험지·렌더 테스트 11 PASS(화면 4조건 포함), WEB tsc 및 모의 테스트 2 PASS.
- NOT_TESTED: 실제 학교 자료와 실기기·Hosted JWT/Storage, 분석 캐시의 실운영 재사용, 기존 유료 실행기에서 독립 풀이·PDF까지의 연결. 요청은 hold이다. 전용 INTERNAL_LAB_OPENAI_API_KEY만 사용한다. 실제 자료와 비용 범위 확정 후 각 과목에서 같은 난이도·문항 수로 A와 C의 시험 범위 일치, 출제 방식, 독창성, 정답 유일성, 해설을 대조한다. B의 독립 사용도 검증한다. 국어는 근거와 선지, 영어는 문맥·어법, 수학은 정의역·수식 출력과 독립 풀이를 확인한다.

## APP94 비공개 연결 20261216

[수업 자료 결정](#app94-수업-자료-20261216)을 이어서 적용했다. APP [81d785e0](https://github.com/LC3808/legendstudy-app/commit/81d785e0), Backend [f0820a9a](https://github.com/LC3808/legendstudy-app/commit/f0820a9a), WEB [a53fa9d4](https://github.com/LC3808/legendstudy-lab/commit/a53fa9d4) 브랜치 push. main에는 문서만 반영한다.

- TESTED. 임시 PostgreSQL과 모의 Storage에서 합성 자료 79건 검사 통과. A 원본 보존, 스캔과 OCR, Registry 버전, 정리본 해시 불일치 차단, 권한 확인 후 B 검색과 다운로드, 중복 기여 방지, 철회, 개인 자료 비공개와 기여 제외를 확인했다. 두 계정 제한 SQL은 로컬 트랜잭션에서 제3자와 익명 접근 제한 확인 후 롤백했다.
- 기출 단독, 수업 자료 단독, 결합 입력을 검증했다. 수학 모의 응답으로 독립 풀이와 정답 검토, A4 문제지 및 정답·해설 분리 저장, 재요청 시 재호출 방지를 확인했다. 실제 모델과 학교 자료의 수식 정확도는 NOT_TESTED. 국영수 실자료와 비용 범위 확정 전 유료 호출 금지. 신규 결제와 실제 포인트 지급 HOLD.
- Flutter 분석 및 합성 PDF 렌더링 테스트 통과. WEB 테스트 2건, TypeScript 통과. [화면](internal-lab-ui-spec.md#app94-pdf-20261216) · [서버](internal-lab-api-spec.md#app94-비공개-검수-20261216).
- APPROVAL_PENDING / DEPLOYMENT_PENDING. 운영 조회에서 성적·목표 ON, 시험지·생성 OFF, 시험지 업로드 테이블과 전용 버킷 없음. 운영 변경 없음. 승인 후 전용 SQL과 서버 실행 환경을 적용하고 실제 JWT, Storage, A 등록 → B 열람과 철회, 검수 파일 정리를 확인한다. 실기기 촬영 및 운영 APP·WEB 연동 NOT_TESTED. 자동 작업 배정과 일반 공개 전환은 남아 있다.

## APP94 회원 연결 20261216

기존 [비공개 연결](#app94-비공개-연결-20261216) 이후 Owner 운영 승인. APP 81d785e0, WEB a53fa9d4 유지. [Backend 932ce62d](https://github.com/LC3808/legendstudy-app/commit/932ce62d) push. [회원 SQL과 실행 환경](internal-lab-api-spec.md#app94-운영-적용-20261216). 기존 성적·목표 ON. 시험지 메뉴와 AI는 OFF. 제품 main 병합·스토어 제출 없음.

- 운영 적용과 검증. 일반 회원 A가 인증 API로 합성 PNG를 등록했다. 원본 SHA256 일치, 등록 이벤트 1건, Registry 버전, 원근 보정과 Vision OCR, 비공개 정리본 PDF 저장을 확인했다. 운영 CLI와 Storage SDK에서 기존 스캔 함수를 수동 실행했다. Flutter SupabaseSchoolExamRepository와 WEB Supabase JS 클라이언트로 A의 동일 원본 해시를 확인했다.
- 기존 B는 탈퇴 대기 상태를 유지했다. Owner 승인으로 일반 회원 검수 계정 하나를 만들고 실제 로그인, 미공개 검색 제외와 원본 읽기 거부를 확인했다. 운영 DB의 롤백 전용 하위 트랜잭션에서 합성 건의 공개 조건을 일시 모의하고 해당 회원의 authenticated 역할과 UID로 검색·파일 목록·Storage RLS를 확인했다. 커밋된 공개 건은 없다. PDF는 서버가 발급한 30초 서명 URL로 별도 다운로드해 해시를 대조했다. B 앱에서 공개 자료를 직접 내려받는 전체 동선은 NOT_TESTED.
- 정리. 새 계정 삭제. A의 합성 건 철회, 기여 보상 void, 원본과 정리본 삭제 2건 완료. 철회 메타데이터와 기여 이력 보존. 검수 후 전용 버킷 파일·공개 건·AI 작업·신규 검수 계정 각 0. 실제 포인트·결제·유료 모델 호출 없음.
- 수식. MathText에서 실패한 부등호 두 표기를 정규화하고 분수 별칭도 처리했다. 300dpi 렌더 4종과 명령 차단 테스트 PASS. 과거 유료 실행과 동일 원인인지는 미확인.
- 남은 작업. 전용 비밀 설정과 상시 스캔·생성 Worker 배포, 실기기 촬영·웹 화면·B 직접 다운로드 확인. 국어·영어·수학 기출 및 수업 자료 확보 후 범위와 비용 확정, 단독과 결합 생성 품질 비교. 새 결제 및 실제 지급 HOLD.

## APP94 보존 20261218

[홀짝형 통합](suneung-lab-manual-score-input-ui-2026-12-16.md#app94-통합-20261218) 후 내신 시험지 구현·운영 DB·Storage 유지. 실제 시험지는 Owner 확보 중. 유료 AI·신규 지급·구독 HOLD 유지.

## APP94 전 과목 20261218

[Owner 결정](decisions.md#app94-전-과목-기출-20261218) · [회원 기준선](#app94-회원-연결-20261216) · [화면](internal-lab-ui-spec.md#전-과목-20261218) · [증분 SQL](internal-lab-api-spec.md#전-과목-20261218).

PARTIAL. [APP 53af1a5e](https://github.com/LC3808/legendstudy-app/commit/53af1a5ed1ba49871b7cda8402641a4b6e04ec3e) 양형 통합 5103cf83 계승. [Backend 68ce7189](https://github.com/LC3808/legendstudy-app/commit/68ce71893f93295c4dd49ff2c7e20dc3d4779063) · [WEB 4bb5bb3](https://github.com/LC3808/legendstudy-lab/commit/4bb5bb3a161edbbaea3c328113ee6774b0027094). 개발 브랜치 push. APP94 양 OS IMPLEMENTED·TESTED, 미빌드 UNRELEASED. 운영 변경·유료 AI·신규 결제·실제 포인트 지급 0.

보존 검토. 등록·승인·철회 시점과 원본 해시·제출 명칭 보존. 과거 버전을 덮어쓰지 않고 기존 계정·학교·학년도에 귀속한다. 기여는 콘텐츠 이력이며 학생 성적·지원 결과와 분리한다. 원본 본인 전용, 정리본 공개 전 권리·개인정보 검수, 삭제 흐름 유지. OCR과 비교용 명칭은 파생값이다.

PostgreSQL 17·모의 Storage 합성 검사 96 PASS. 일본어Ⅰ 문제지, 정보 정답지, 기술·가정 문제지, 학교 개설 예시 로봇 설계 실습 누락 페이지를 OCR 불가 조건에서 등록·검수 후 다른 회원이 검색하고 내려받은 PDF 해시와 기여 자격 1건씩 확인. 표기 차이 중복 차단, 개인 자료 제외, 기존 세 생성 방식 모의 검사. Flutter 19 PASS 및 프로젝트 SDK 분석 이상 없음. WEB 6 PASS, TypeScript·lint 통과.

DEPLOYMENT_PENDING. 실제 학교 자료 확보 후 실기기 촬영과 PDF, 상시 Worker, 회원 A 등록과 B 열람·다운로드, 기여와 철회까지 운영 검증 필요. 실제 학교 자료와 AI 품질은 NOT_TESTED. 시험지 메뉴 및 AI OFF 유지.

## APP94 첫 장 인식 20261218

[자동 입력 결정](decisions.md#app94-시험지-자동-입력-20261218) · [화면](internal-lab-ui-spec.md#촬영-우선-20261218) · [저장과 보존](internal-lab-api-spec.md#시험지-인식-20261218). [앱 c6cca8ad](https://github.com/LC3808/legendstudy-app/commit/c6cca8adc1efbfa5b45b6ca8a062028748bde078)와 [서버 검증 df4ddd34](https://github.com/LC3808/legendstudy-app/commit/df4ddd3447d270ae90d090f1868f440bf2306a76) 기존 개발 브랜치에 push. APP94 양 OS IMPLEMENTED, 합성 TESTED. 미빌드 UNRELEASED. WEB은 이전 4bb5bb3 유지.

Flutter 47 PASS. 국어·영어·수학·일본어Ⅰ·정보·기술가정·임의 선택과목 합성 문구, 한글 PDF 상단과 본문 분리, 모의 기기 채널, 입력 전 촬영·직접 입력 보존·인식 실패 후 수동 등록·첫 장 교체 및 삭제·200% 확대 확인. 프로젝트 Dart 분석 이상 없음. 격리 PostgreSQL 17·모의 Storage 100 PASS. 미분류 기여·검색·다른 회원 PDF 해시 및 원본 메타데이터 비노출 확인.

PARTIAL. 실제 시험지 확보 뒤 Android·iOS 카메라와 스캔 PDF에서 위 과목 인식 정확도, 동명 학교 및 프로필 차이 선택, 등록 후 다른 회원 검색·다운로드·기여를 검증한다. 현재 NOT_TESTED. [기존 배포 대기](#app94-전-과목-20261218) 유지. 운영 변경·유료 모델·신규 결제·포인트 지급 0.

## APP94 문서 정제 20261218

[정책](decisions.md#app94-필기-제거-20261218) · [기기 비교](internal-lab-ui-spec.md#문서-비교-20261218) · [복구와 삭제](internal-lab-api-spec.md#보정본-보존-20261218). [앱 bdff51cc](https://github.com/LC3808/legendstudy-app/commit/bdff51cc19a244a0973af078abc1fc6902dfc7fe) · [Worker 24d45d51](https://github.com/LC3808/legendstudy-app/commit/24d45d514a71629ffc46a3d5623b12cb6540bce8). 개발 브랜치 IMPLEMENTED. Android·iOS 공통 소스 로컬 TESTED, 미빌드 UNRELEASED. APP93 유지.

- 비공개 실물 수학 시험 1세트. 파일명을 입력하지 않고 순서를 섞은 뒤 Vision으로 하단 쪽수, 표지 과목, 마지막 장의 권리 문구를 대조했다. 학교·학년도·학년·학기·시험명·과목 일치. 하단 세로획은 표지 I로 확인했다. 8쪽 자동 정렬과 1~23번 연속 확인. 22번은 쉼표 오독 허용. 다섯 원형 선지 한 줄 검출 22건, 두 줄 19번은 수동 검토했다. 115개 선지·합계 100점은 원문 대조 결과다.
- 전 과목 기본 Worker는 복원 우선으로 손글씨가 많이 남는다. 별도 로컬 흑백 인쇄물 검토 경로는 종이 경계·원근·명암·접힘 그림자 보정, 적색 분리 및 선지 아래 여백 처리를 한다. 자동 13.78초는 컴파일된 로컬 Vision과 두 PDF 출력까지다. 기계 단계 합산 약 19.25초는 검수 마스크 적용·조판·비교 이미지 등도 포함하며 수작업 시간은 제외했다. 유료 API 0원. 단가·검수 인건비 미확정.
- 원본과 보정, 자동 후보, 영역 검수 후 정제, 전사 조판, 비교 PDF 각 8쪽 렌더 확인. 원본 JPEG 8개 동일 바이트. 자동 후보와 보정본 재실행 렌더 각 8쪽 일치. 데이터와 결과는 로컬 비공개 전용이다. 수식 OCR 오독으로 디지털본은 전사·원 그래프 사용. 4쪽 거리 조건과 6쪽 적분 상한 침범 마스크 폐기. 6쪽 곡선 위 연필 흔적, 보기·체크 중첩, 7쪽 촬영 밖 도장 복원 한계가 있다.
- Flutter 관련 47 PASS, 별도 실물 파일 검사·실제 하단 문자열 정렬 2 PASS, 대상 Dart 분석 이상 없음. 기존 격리 DB·모의 Storage 105 PASS에 복구본 비공개·손상 거절·철회 삭제·OFF 포함. JPEG 보조 프레임 MIME 수정 후 실물 8장 기본 스캔 별도 통과. 문항·성적·파일을 운영에 올리지 않았다.
- PARTIAL. 수학 교과 검수, 다른 교과와 컬러·중첩 자료 검증, 실기기 촬영 및 PDF 편집·등록·다른 계정 다운로드·기여 NOT_TESTED. 기존 증분 변경과 보정본 삭제 트리거, 상시 Worker DEPLOYMENT_PENDING. 공개·유료 생성·지급 HOLD.

## 실물 정제 제2판 20261218

[1판](#app94-문서-정제-20261218) 후속. [Worker 27a899d6](https://github.com/LC3808/legendstudy-app/commit/27a899d6c6dd966dcb20d1e7d87f6ef3950010f9) 개발 브랜치 IMPLEMENTED, 동일 비공개 실물 한 세트 로컬 TESTED. 원본 8개를 섞어 비교 기준 주입 없이 시험 정보 6개·쪽 순서·23문항을 재확인했다. 자동 처리 12.75초, 추가 유료 API 0원. 조판·검수 시간 제외. 운영 원가는 미산정이다.

- 6쪽 19번의 3+2 배열을 포함해 원형 선지 위치 115개를 검수 영역 안에서 확인했다. 1판 자동본 대비 6쪽 풀이 여백 136,024픽셀만 변경, 문항 영역 내 변경 0. 문자 정확도와 별개다. 다른 양식은 NOT_TESTED.
- 로컬 전사 조판에서 4쪽 위치식 줄바꿈과 6쪽 그래프 크기를 조정했다. A4 8쪽의 추출 텍스트가 판 표시와 공백을 제외하고 이전 판과 일치했다. [문항 판](internal-lab-data-dictionary.md#문항-판과-출처-20261218) 검토용 23건과 이미지 연결을 확인했다. 운영 등록·학원 배포 대상에서 제외한다.
- PARTIAL. 20번 곡선 위 필기, 수식 자동 전사와 교과 검수 잔여. 다음은 다른 실물 양식에서 두 줄 선지 오검출과 인쇄선 침범 확인이다. 앱 소스·출시 상태 유지. Worker DEPLOYMENT_PENDING. DB·Storage·상용 결제 변경 없음.

## 실물 분할과 재조판 v2 20261218

[기존 실물 검증](#실물-정제-제2판-20261218) · [필기 제거 원칙](decisions.md#app94-필기-제거-20261218) · [공통 문항](internal-lab-data-dictionary.md#문항-판과-출처-20261218). [후보 도구 eb66f577](https://github.com/LC3808/legendstudy-app/commit/eb66f5778a2609a2d97c78fa7ea4a6145ab20000) 로컬 IMPLEMENTED·TESTED. APP94 PARTIAL. 기존 스캔·OCR·운영 DB·앱 유지. 운영 연결·배포·학원 기능 없음.

- 비공개 사진 8장 해시 일치. 초기 원근 보정 결과에 두 단별 선지 기울기 보간과 선명화 적용. [IS-Net](https://huggingface.co/guoguo27/handwriting-segmenter) 단독은 인쇄 축과 곡선을 필기로 오분류했다. 전체와 네 타일의 점수를 결합하고 큰 연결 성분 보존 및 동일 시험지의 동일 원형 번호 대조를 적용했다. 6쪽 원본부터 재실행 시 정제 래스터 일치. 하단 손그림 제거, 4쪽 계산과 밑줄, 6쪽 보기·곡선 위 메모 잔존 및 일부 인쇄 획 손실. 자동본 배포 보류.
- 별도 Vision 원본 영역 재판독 12.37초. 선두 문항 번호 표기 21/23, 배점 문자열 22/23 일치. [RapidLaTeXOCR](https://github.com/RapidAI/RapidLaTeXOCR) 수동 지정 8식 중 의미 일치 3식. 오독 5식만 자동 정제본에서 재시도했으나 추가 일치 0. 6.04초와 1.77초. 후보값을 정답이나 본문에 반영하지 않았다. 모델 가중치·배포 권한은 운영 전 별도 확인한다.
- 검수 전사를 기반으로 JSON과 A4 8쪽 자동 조판. 기존 essay_lab의 inline_math로 변환 LaTeX 232조각 검사. 23문항·115선지·100점, 원문 지문·조건·보기·선지 대조, 그래프 해시와 전판 추출 텍스트 비교. 20번 겹친 획과 교과 검수 미확정. 자동 전사 완료로 간주하지 않는다.
- 기존 12.75초에 전체 분할 15.84초, 타일 61.73초, 보정 및 3종 출력 3.99초를 더한 약 94.31초는 단계 합산이다. 검수 데이터 조판 등 0.78초, 수작업 시간 별도 미계측. 유료 호출 0회. 다음은 Owner 승인 후 5문항과 불일치 영역 최대 2회만 검토한다. [mini](https://developers.openai.com/api/docs/models/gpt-5.4-mini)와 [독립 판독](https://developers.openai.com/api/docs/models/gpt-5.4) 요청별 입력 4천·출력 1.5천 토큰 가정 약 USD 0.114. 승인·이용권 확인 전 외부 전송 HOLD. 원천 판과 처리 버전별 캐시의 운영 Registry 연동, 타 양식 일반화 NOT_TESTED.

## 실물 AI 판독 v3 20261218

PARTIAL · 2026-12-18 검증. [전 과목과 생성 범위](decisions.md#app94-전-과목-기출-20261218) 및 [촬영 우선](decisions.md#app94-시험지-자동-입력-20261218) 유지. Owner 승인 USD 5는 해당 실물 한 건에 한정한다. 운영 AI 활성화와 다른 자료 전송 권한은 없다.

- 앱 codex/app94-school-exams-20261216 14f9eeb2 → c68c86a4. 기존 정렬과 수동 입력을 유지하며 중복·누락 및 총면수 불일치를 안내한다. delivery 및 quality UI 33건 통과, 변경 파일 Dart 분석 통과. 양 플랫폼 APP93 RELEASED 유지, APP94 미빌드·실기기 NOT_TESTED.
- 백엔드 codex/app94-exam-backend eb66f577 → 781b7b0d. 기존 사진 보정·Vision·분할과 수리논술 LAB 수식 검사 및 Responses 경로 재사용. 8장 해시 일치, 23개 영역 재추출·캐시 재생, 역순 원본 거부 및 1·4·6면 정제 래스터 재현 확인. Worker의 비공개 검증 경로와 동일 원천별 파생본 목록만 추가했다. 운영 DB·Storage·RPC 변경과 Registry 쓰기 없음.
- 17~20·22번 우선 후 나머지 문항 판독. 첫 판독과 OCR 배점 보완 후 검수 전사와 19/23 일치. 형식 오류 18·20 외에 9·16의 의미 오류도 발견했다. 해당 네 문항만 재판독했다. 18번 식 영역과 재시도 대상은 사람이 정했다. 4·8·23번 배점은 OCR로 보완했다. 검수 전사를 입력하지 않고 결과 비교에만 썼다. 표기 정규화 후 발문·수식·조건·보기·선지·배점 23문항, 115선지, 100점 일치. 공식 답 미확정.
- 비공개 results/v3에서 8면 A4 네 종류와 13면 비교본 렌더링, 구조화 JSON과 비용·검증 보고서 확인. 19번은 원본 도함수 그림과 두 줄 선지 유지. 20번은 원본 곡선의 지속 획을 추적했으나 축·곡선 일부 잔획이 남는다. 4·6면 이미지 정제 단독 제공 보류. 원본·산출물·응답·키는 저장소에 포함하지 않는다.
- [mini](https://developers.openai.com/api/docs/models/gpt-5.4-mini) 23회 입력 34,083 출력 7,349 및 [상위 모델](https://developers.openai.com/api/docs/models/gpt-5.4) 6회 입력 8,865 출력 1,356. 토큰 기준 약 USD 0.10114, 청구 미확인. 요청 지연 합 97.506초, 캐시 후 추가 보정 3.87초, 두 조판 합 1.06초. 수동 검수 시간 미계측.
- 다음은 교과 검수, 타 양식과 실물 출력, 원천별 권한 및 운영 Registry 연동 확인이다. 자동 공개·상시 처리·포인트 지급·결제·학원 기능은 보류한다. 제품 코드 main 통합 및 배포 없음.

## 실물 무인 처리 v4 20261218

PARTIAL · 2026-12-18. [공통 디지털화 결정](decisions.md#app94-기출-디지털화-20261218). codex/app94-exam-backend 781b7b0d → b3c38572. 앱 시작 기준 c68c86a4. 별도 정식 업데이트, 앱·운영 DB·Storage·권한·결제·포인트·공개 상태를 변경하지 않았다.

- 원본 JPEG 8장을 섞어 Vision과 기존 보정·선지 검출을 실행했다. 이전 캐시 및 검수 전사는 인식 입력에서 제외했다. 여섯 정보와 면 순서 일치, 23문항·115선지 위치 검출, 소수 배점 합 100점. OCR 수식 줄 후보와 조건·보기·그림 영역을 문항별로 연결했다.
- v3 파서 기준 첫 텍스트 일치 16/23. OCR 문구·배점·형식·그림 불일치 등으로 8문항 재검, 발문·보기 2개 영역 추가 확인. 최초 자동본 22/23을 보존했다. 원문 대조에서 발견한 조사 오독에 대응해 수식 뒤 조사와 맥락 교차검사를 추가했다. 규칙이 12번만 재검출했다. 최종 발문·수식·조건·보기·선지·배점은 정규화 후 검수 전사와 23/23 일치. 수동 전사·재시도 좌표 지정 0회. 개발 중 규칙 보완과 시각 검토는 별도이며 시간 미계측. 미지 시험지의 무인 정확도로 일반화하지 않는다.
- 19번 원본 그래프와 3+2 선지 유지, 20번 지속 획 정제 후 축과 저점 근처 잔획 보류. 지정 비공개 results/v4에 단일 문항 JSON, 원본 해시와 사설 버전 기록, A4 1단·2단 각 8면과 선택 출력, 전체·확대 비교 14면 저장. 배점 행과 조건·보기 간격 분리. PDF 렌더와 텍스트 레이어 확인. 실물 인쇄와 교과 검수 NOT_TESTED.
- 단일 승인 원천 내 mini 23회 및 상위 11회, 입력 52,812 출력 10,011, USD 0.14495475 추산. v3 포함 USD 0.24609, 청구 미확인. 요청 합 92.671초. 초기 연속 59.81초, 추가 단계 포함 활성 시간 합 약 70.33초. 유료 전체 단일 경과 미계측. 별도 Worker 검사는 원본부터 같은 v4 요청 해시만 재생하여 로컬 파일·SQLite 어댑터로 저장까지 28.69초. 동일 버전 재제출 0.039초, 23개 유지. verify_offline.py 재생 검사 통과.
- 기존 prepare 커밋 뒤 review_pending 후속 함수를 명시 호출한다. 운영 큐 상시 소비, 실 DB 저장 및 삭제 연계, 앱 디지털본 전환은 미연동이다. 과목 표준 ID와 공통 지문·면 연결·표·벡터 PDF 자동 구조화는 추가 검증이 필요하다. 영어·국어·타교 수학 입력 미제공. 신규 자료 유료 처리 승인 없음. 제품 코드 main 통합이나 배포 없음.

## 실물 서비스 v5 20261218

**PARTIAL · 2026-12-18**. 공식 Wiki 21dd5a2f 이후 동시 진행 릴리스 기록 보존. 앱 codex/app94-private-preview-v5 7a914cb9 → 35f85c99, Worker codex/app94-exam-backend b3c38572 → ab5fa0ee. 후보 IMPLEMENTED, 격리 범위 TESTED. 제품 main 통합·빌드·배포 없음. 1.0.12(94) 정식 후보와 별개다. [API와 보존 원칙](internal-lab-api-spec.md#app94-비공개-파생본-v5).

- Flutter 실제 저장소 submit의 메타데이터·8개 사진·완료 요청을 MockClient로 받아 격리 PostgreSQL 등록 RPC에 재현했다. 등록 정보는 테스트 입력이며 OCR 정확도 평가는 v4를 따른다. Storage 객체와 RLS는 로컬 SQL, 파일 본문은 메모리다. 스캔 후 DB 연결을 닫고 재연결해 후속 처리를 재개했다. 중복은 재사용했다. 원본 8개, 변경 정제본 7개, 전체 스캔과 1·2단 PDF를 확인했다. 타인·철회 접근 차단, 문항 삭제와 디지털 파일 5건 삭제 예약 통과. 실제 삭제 완료는 미확인이다.
- Flutter analyze 이상 없음. 관련 테스트 35개 및 별도 업로드·조회 각 1회 통과. PDFium 위젯, 실물 바이트와 저장 콜백 확인. 실제 인증·PostgREST·Storage 네트워크, 기기 저장과 연속 앱 E2E, 실물 인쇄·교과 검수 NOT_TESTED. 운영 DB·Storage 변경 없음.
- v4 대비 Registry ID를 제외한 23개 문항의 전 필드 일치, 115선지 100점. 19·20번 그림 바이트 일치, 20번 잔획 유지. 필기 알고리즘 변경 없음. 비공개 results/v5만 추가했다. 최종 verify_private_transport.py 캐시 전용은 스캔 15.92초, 저장 43.95초, 파일 수신 44.00초 누적이다. 기존 응답과 18번 발문 추가 요청을 결합한 실행은 각각 22.13초, 54.16초, 54.21초다. Flutter와 사람의 작업 시간은 제외했다. 전체 신규 호출 측정은 하지 않았다.
- 18번 동일 모델 재판독은 줄바꿈·띄어쓰기와 발문 끝 중복 배점만 달랐다. 사진 대조 결과 적분식과 별도 4.6점은 일치해 기존 문항을 유지했다. GPT-5.4 1회 3.410초, 입력 1722 출력 136, USD 0.006345 추산. 미적분Ⅰ 한정 누적 약 0.252435, 잔여 4.747565. 실제 청구 미확인. 타 교과·응용 생성 0회.
- 기존 SchoolContentWorker 입력과 school-content-v2 계약을 사용했다. 13번 선택은 v4, 직접 작성한 변형 1문항과 해설은 기존 school_pdf_v2로 분리 출력했다. 계수·구간 변경과 거리의 3배를 묻는 A·B 예시다. 위치 변화량과 이동 거리를 유리수 심프슨 공식으로 다시 계산해 유일한 정답 ④ 22를 확인했다. 입력·선택·검산·출력 16.99초에 폰트 초기화 포함. 작성·대조 시간 미계측. AI 생성·독립 모델 풀이·불일치 항목 재생성 미실행. C 개념 전이와 D 난도는 교과 검수, E는 식·축·교점 일치 검사가 필요하다. 그림·불확실 항목은 선택을 보류한다. 공개 금지.
- 영어 원본 미제공. 공통 지문은 한 번 보관하고 shared_ids와 continuations를 유지한다. 본문 블록이 없는 연결은 거절한다. 영어 인쇄 밑줄·빈칸·서답 조건·면 연결과 자동 조판은 미검증이다. 영어 → 국어 → 타교 수학 → 사회 → 과학 → 기타 순으로 실물 확인한다. 전 교과 등록 유지, 생성은 국영수 이후 사회·과학이다.
- 기존 큐에 serve 소비 루프와 세션 잠금 추가. 상시 운영 DEPLOYMENT_PENDING. 별도 인프라 생성 없음. 운영 전 기존 실행 호스트의 Vision·폰트·전용 DB 세션과 감독 프로세스, 권한·예산 콜백, 영속 캐시 파기와 고아 객체 회수, 격리 SQL의 운영용 전환·승인이 필요하다. 실제 서비스 권한 연결과 실기기 검증이 다음 단계다. 자동 공개·포인트·결제 HOLD.

## WEB 공개 연결 20261221

[WEB LAB 운영 QA](suneung-lab-manual-score-input-ui-2026-12-16.md#web-실계정-검증-20261222) · 성적·목표 ON, 학교 기출·AI·환산 OFF. 내신 APP↔WEB 실기기 대조와 QA 기록 정리 완료.

## APP 내신 성적 정정 간격 20261222

Owner 실기기 피드백에 따라 교과·과목 구분, 이수 상태, 자료·운영 방식 등 붙어 있던 입력칸에 처음 16dp를 적용했다. 실기기 화면 후속 요청으로 [be86b5f0](https://github.com/LC3808/legendstudy-app/commit/be86b5f00c9973582133e988e6983e5b485539d0)에서 연속 입력칸은 20dp로 넓히고 선택칸 아래 설명은 12dp, 설명에서 다음 칸까지는 16dp를 뒀다. 360dp 폭에서 입력칸 9쌍의 간격을 측정하고 430dp 폭의 [9등급제 합성 화면](evidence/grade-editor-20261222.png)을 확인했다. 숫자 입력과 저장 규칙은 유지한다. 이미 저장한 과목은 학기별 성적 관리에서 행 선택 후 상세 입력 스위치, 일괄 등록은 교과 · 상세 항목에서 원점수와 만점을 입력한다.

[78e05867](https://github.com/LC3808/legendstudy-app/commit/78e05867c7bb39ae123305b1a975474a7d66b2a8) · codex/grade-field-spacing-20261222, APP94 후보 d20d06ea 기반. IMPLEMENTED·TESTED. Flutter 360dp 간격 검사 및 정정·큰 글자 3 PASS, 변경 파일 Dart analyze PASS. 별도 브랜치에 push. 이번 변경의 Android·iOS 빌드와 실기기 확인 NOT_TESTED, 미병합·UNRELEASED. 기존 출시본과 빌드 유지.

## 입시 C0 20261223

[공식 입시 자료 결정](decisions.md#2026-12-12-공식-입시-자료-구축과-운영-준비)과 [설계 §A-4](https://github.com/LC3808/legendstudy-app/blob/922dec443040b54864c1f9a41bdb7d0e4b571529/wiki/admissions-service-design-20261223.md)에 따른 저장소 보존 DONE. 기준 e782a722에서 [eb62cf6c](https://github.com/LC3808/legendstudy-app/commit/eb62cf6c022d9122a2ad20eeb158777e9ef02d19)로 선별 편입. main de2cc8dc의 건국 GLOCAL 근거 1개는 동일해 유지. 나머지 55개 추가, 수정·삭제 0.

- data/internal_admissions 12개, tool/internal_admissions 28개, supabase/candidates 아래 internal_admissions_phase1 7개와 internal_admissions_calendar_20261212 9개. 두 원격 보존 브랜치 codex/app94-exam-backend 및 codex/internal-lab-phase1-20261212의 해당 경로는 기준과 동일하며 둘 다 유지. APP95 ed83b645의 calendar_test.py·일정 test-result.json 수정과 sync 추가 6개는 해당 브랜치에 유지. 향후 통합 시 이 변경을 보존한다.
- Git 원본과 편입 파일 SHA256 56/56 일치. 커밋 본문에 경로순 공통 해시 목록을 기록했다. 입결 records 13,551개, 고유 route_id 2,668개, 2028 모집 4,204값, 고유 (university_id, unit) 875쌍, catalog key 7개 재계수 PASS. 28,460,887바이트 입결 파일은 기존 Git 객체 그대로 유지.
- [기본 40개](assets/official-data-20261212/verification.json)와 [확장 12개](assets/admissions-expansion-20261212/verification.json)는 12/12 기록이다. 12/23 Downloads/LegendStudy_OfficialAdmissions_20261212 경로 부재. official-source-snapshot.tar.gz 및 official-source-expansion-20261212.tar.gz 실물 무결성 NOT_TESTED. 재현 전 비공개 백업에서 찾아 각 기록의 bytes·SHA256 대조 필요. 원문 Git 편입·공개 재배포 금지 유지.
- 공개 자료 관측과 파생값의 출처·판본을 유지하고 과거 기록을 갱신하지 않았다. 학생 식별·지원·결과·동의 범위 변경 없음. Track A·B, APP95, APP/WEB UI 변경 없음. 운영 DB 반입·RPC 배포·환산 활성화 없음.

### 12/23 원문 복구 재검증 PARTIAL

Mac 휴지통 23항목, 로컬·OneDrive 동기화 경로와 Google Drive 검색에서 당시 압축본 미발견. Time Machine 대상·로컬 snapshot 없음. 오프라인 백업 존재 여부는 미확인. 확장 12건은 기존 archive.entries로 식별했고 기본 40건은 개별 색인이 없어 e782a722 출처 레지스트리의 나머지 고유 해시로 구성했다. 옛 압축본 복원 여부는 미확인이다.

기존 URL 52건 재수집 후 Git 밖 사용자 전용 ~/LegendStudy_Private/Admissions_20261212/ 에 보관했다. verification.json에 URL·시각·기대/실측 SHA256·크기·검증 결과 기록. 새 압축본을 다시 열어 구성 파일 52개 해시 재검증 PASS. 공개 재배포 금지, 기존 기준 데이터 유지.

- matches-20261223.tar.gz 27건(기본 20·확장 7) 동일. SHA256 `5e13b8ad0d81d1df470dd512e61d6ced23de5698ad06e256e32861205c0237f4`.
- different-20261223.tar.gz 25건(기본 20·확장 5) 상이. SHA256 `3e4689196dabb94c835dd35fb8de50550e448bab041daa9fd67f8622d29ecb68`. HTML 24건 및 연세대 서울 2028_plan.pdf(311284 → 311283 bytes). 과거 사본 확보 시 원래 해시 대조 필요. 환산 근거 교체·활성화 없음.
- 기존 추출기로 어디가 HTML 15건 12,957지표 및 건국 GLOCAL PDF 594지표 재추출. 원문 SHA와 그에 의존하는 행 ID 제외 전체 필드 13,551개 레코드 일치, 누락 0. 나머지 변경 HTML 9건과 연세대 PDF 내용 동일성은 NOT_TESTED.

### 12/23 Owner 종료 결정

C0 저장소 보존 DONE. eb62cf6c 편입 56파일, 66cfdb87 기록 및 이후 검증 증거 유지. 당시 원문 archive 2개 미확인. 반복 검색·재수집 종료. 원문 확인은 추후 별도 지시한 Track C 구현에서 필요한 건만 처리. 환산 OFF.

## Track C V2 20261223

**PARTIAL · IMPLEMENTED (후보) · DEPLOYMENT_PENDING.** [Owner 결정](decisions.md#2026-12-23-입시-lab-v2-목표와-공개-정보)과 [단일 명세 PR #15](https://github.com/LC3808/legendstudy-app/pull/15)를 따른다. 두 저장소의 작업 브랜치는 `codex/track-c-v2-20261223`. 공식 main에는 Wiki만 반영한다.

- [APP·Backend 450da223 → 013b75f1](https://github.com/LC3808/legendstudy-app/compare/450da223...013b75f1) · e873a1d7 자료, c64ffc54 Flutter, 013b75f1 SQL 및 상한 보정. APP95 서명본 351d08d1과 별개다. 기존 LAB 4번째 카드, 나의 입시·대학 검색·입시 일정, 학년도 선택, 대학·모집단위 상세, 관심/목표 관리와 대표 3개, 기존 입결 표·그래프, LAB 연결, 고3·N수생 지원 편집·결과 이력 및 D-Day 관리 재사용. 홈 university_news 명칭은 나의 입시로 변경하고 기본 숨김·출시 보류와 기존 설정 revision을 유지한다.
- [WEB fa96a06 → a025c8e](https://github.com/LC3808/legendstudy-lab/compare/fa96a06...a025c8e) · 0b24959 정적 화면 및 a025c8e 상한 보정. 공통 메뉴·기존 레이아웃과 지원 기록을 재사용한다. /admissions/ 및 search, university, unit, my, calendar 정적 경로에서 UUID·학년도를 조회한다. Track A·B의 2015~2026 채점·최근 3개년 PDF, 내신 v5, 기존 홈 설정 및 WEB 통합은 변경하지 않았다.
- [SQL 후보](https://github.com/LC3808/legendstudy-app/tree/013b75f1/supabase/candidates/track_c) · universities UUID 유지, admission_university_info / admission_campuses / admission_units / admission_tracks / admissions_history와 별도 admissions_goals. 공개 RPC admissions_search, admissions_university_detail, admissions_unit_detail, admissions_public_outcomes, admissions_calendar. 인증 RPC admissions_my_overview, admissions_goal_save, admissions_goal_delete. 일정 관리자 RPC는 기존 본문 검사 후 기간·단계·서류 및 추가 발표 유형을 확장한다. 기존 권한과 요청 기록을 유지한다.
- 운영 읽기 기준 관심 665행/398명, 삭제 상태 내신 목표 7행(활성 0), 지원 19행, D-Day 171행. 기존 관심 CRUD·RLS·UNIQUE와 삭제 트리거를 유지하고 한도 검사를 추가한다. 미지정은 모집단위 수에서 제외하고 직접 입력은 공백·대소문자 정규화 후 별도 집계한다. 공개 자료는 사용자 성적과 분리한다. 운영 데이터 변환·복원·쓰기 없음.

### 자료와 검증 범위

| 구분 | 확인한 후보 범위 | 남은 범위 |
|---|---|---|
| 대학 | 대교협 시행계획 지역 자료 188개교, 신규 57곳으로 활성 135→192. 기존 별칭 20개 이관 및 fallback. 수요 상위 20곳 중 홈페이지 16곳·입학처 17곳 응답 확인 | 전국 전수 미확정. 통폐합·판독 불명·전문대·계열 및 누락 URL 추가 확인 |
| 모집 | 연세 서울·미래, 건국 GLOCAL, 단국 죽전·천안, 중앙 서울 6개 캠퍼스. 학년도별 범위 1,537건(시행계획 875, 과거 661, 미래 간호 1). 2028 10개교 4,204값과 별도 확인한 미래 간호 수시 교과우수자 일반형 5명·정시 일반 10명, 지원 자격·최저·반영 요소 | 범위 수는 고유 학과 수와 다르다. 미확인 캠퍼스를 임의 연결하지 않는다. 확정 요강·다른 대학 전형 상세 보강 |
| 공개 입결 | 4개교 2,668 routes, 13,551지표를 661개 범위의 compact v3로 분할. 2023~2025 미래 간호 114지표로 화면 확인 | 원문 Git 외부·재배포 제한 유지. 5/9 단순 비교·가짜 확률·환산 없음. 운영 RPC 미설치 |
| 일정 | 기존 9개교 15건 중 검증 공개 10건, PENDING 5건 제외. [대교협 2028 공통 일정 10건](https://www.kcue.or.kr/_upload/news/2026/10/20/application_ab1942705812e69b5fd5bd8277987ab3.pdf#page=51)은 대학별 마감 및 자동 D-Day 대상에서 분리 | 대학별 확정일 추가 대조. [변경 감지 도구](https://github.com/LC3808/legendstudy-app/tree/013b75f1/tool/track_c)는 로컬 SHA·revision·예외 기록만 검증(2건). 운영 Worker 연동 대기 |

- APP 분석 및 9개 파일 86건 통과. 360dp 글자 200%·390dp, 저장 재시도·삭제 확인, 고3 정시 사전 입력·고2 제외. WEB TypeScript·ESLint·52건 및 export 189/189 통과. Chromium 360/390/1440에서 격리 자료와 모의 인증 응답으로 목표 CRUD·충돌 재시도·지원 연결 확인. 마지막 상한 수정 후 APP 위젯 2건, WEB 모델 3건과 타입·린트 재통과.
- PostgreSQL 17 격리 환경에서 인증·기존 계약 시험용 스키마로 사전 검사→적용→사후 검사→카탈로그·목표·동시성 시험→원복 확인. 타인 차단, 중복·재시도·revision, 상한, 개인 삭제 및 탈퇴, 일정 비공개, 관리자 중복 차단, 활성 135 복귀 및 관리자 본문 일치. 실제 운영 복제본 검증은 아님.
- Owner 승인 순서. PR #15 설계 병합 별도 결정. 제품 브랜치에서 eb62cf6c의 data/internal_admissions 및 tool/internal_admissions를 임시 추출하고 `python3 -B tool/track_c/package.py --source 추출루트 --out 외부새폴더`로 생성. 최신 백업 및 01_preflight 집계·기존 계약 확인 후 승인 시 02_install 전체 단일 트랜잭션, 03_postflight 대조. 04_rollback은 신규 사용·변경 전 전용이며 신규 대학은 비활성 보존한다. 재설치 전 UUID 대조 필요. 신규 쓰기 후에는 진입 차단·자료 보존 후 별도 복구한다.
- 운영 적용·WEB 배포·동일 QA 계정 APP↔WEB 상호 조회/수정, 관심·지원·결과·D-Day·다른 LAB, 양 OS 실기기 모두 NOT_TESTED. 생성한 QA 기록만 정리한다. 위젯 보류 해제와 APP95 이후 버전·빌드 결정, 빌드·업로드·스토어 제출·승인·출시 대기. 유료 AI·결제·학교 기출·내신 v6 변경 없음. 환산 OFF.

### 12/23 설계 병합과 운영 사전 검사

Owner 승인 범위는 [PR #15](https://github.com/LC3808/legendstudy-app/pull/15) 병합과 운영 사전 검사까지다. 871a2d6e를 공식 main 64d8330b에 c1087dfa로 병합했다. [단일 명세](admissions-service-design-20261223.md)·검토 기록·색인만 변경했다. Track A·B 및 C0 기록을 유지했다.

**01_preflight.sql PASS**. 기존 TrackC_SQL 파일을 읽기 전용 트랜잭션으로 실행했다. 활성 대학 135, 관심 665, 활성 내신 목표 0, 실제 지원 19, 결과 등 지원 이벤트 40, D-Day 171, 홈 설정 revision 648, 환산 false. 과거 설계 집계 647과 달라 현재 648을 관찰값으로 남긴다. 기존 관심 UNIQUE·일정 관리자 본문·계정 잠금 검사 통과. internal_admissions_analyze 미설치. 02 설치·03 사후 검사·04 원복·QA 쓰기 미실행. 사전 검사 성공은 운영 공개 승인이 아니다.

- [Track C 제품 브랜치 1cb1547d](https://github.com/LC3808/legendstudy-app/tree/1cb1547d/data/track_c)만 추가 push. APP95 351d08d1 및 Backend 450da223가 조상이며 WEB a025c8e는 fa96a06을 포함한다. 기존 WEB 정적 산출물 6개 경로 존재. 신규 WEB 운영 배포·실계정 교차 검증 없음. Android 연결 없음, iOS 2대 오프라인이라 양 OS 실기기 NOT_TESTED. university_news 기본 숨김·release-hold 유지. [APP95 및 차기 버전 후보](app-release-89-preparation-20261125.md#app95-v4-20261223).
- 기존 설치 후보는 활성 192곳, 확인 캠퍼스 6개, 학년도별 범위 1,537건, 4,204값과 별도 미래 간호 2건이다. 기존 입결 13,551지표 및 일정 범위 그대로다. 공식 로고 자산 42개 파일을 기존 UUID 기준 확인했다. 기존 입학처 17곳 외에 논술 LAB 출처 8곳의 HTTPS 응답·학교명·입학 관련 문구 확인. 전문대·통폐합·누락 캠퍼스 및 전국 전수 확인은 남았다.
- [어디가 대교협 2028 시행계획](https://m.adiga.kr/mob/uct/ces/archiveView.do?prtlBbsId=27784) 4-1과 4-4 보존본을 SHA256으로 확인하고 원문 재수집 없이 추출했다. 기존 4-1 적용 페이지를 제외했다. 기존 관심 상위 20개교 모두 포함, 187개교 3,937개 행에서 모집값 37,588개(수시 23,434·정시 14,154, 이 중 표기 0은 9,313) 확보. 행 합계 불일치·판독 불가 365행, 범위 불분명 338행, 다른 시기 961행 제외. 2028 대학 UUID·지역·원문 캠퍼스 구분·단위명 기준 기존 875개와 합친 후보 범위 6,574개. 본교 표기로 실제 캠퍼스를 추정하지 않는다. 정시 반영비율 합계 100인 120개교 1,454행도 별도 추출했다. 대입학년도·출처·행 위치·검토 상태 유지. 입학처 원문 대조, 지원 자격·최저·최근 3개년 입결과 대학별 확정 일정 확대 필요. 목표·논술 이용 집계는 이번 운영 사전 검사에 포함하지 않았다.
- **추가 자료 운영 공개 0건**. 신규 자료는 비공개 후보로 기존 02_install과 분리했다. check_pending.py로 원문 페이지 중복·지역·UUID·합계·주소 검증. 원문은 Git 밖에 유지한다. 환산과 예측에 사용하지 않는다.
- 기존 run_daily_material_sync에 TRACK_C_MONITOR_ENABLED 기본 OFF 조건을 추가했다. 기존 ingestion_ops.config와 전용 역할 사용. 별도 monitor_candidate.sql은 미설치다. 네 출처의 해시·revision·검토 필요 여부만 기록하며 72시간 간격, 실패 시 한 시간 뒤 재시도한다. 격리 PostgreSQL에서 합성 변경·실패·재시도·중복 방지·삭제 거부 2개 테스트 PASS. 운영 Workflow 변수 연결·배포·실수집 없음.
- 다음 승인 시 적용 직전 사전 집계 재확인, 신규 공개 RPC 권한과 개인 쓰기를 QA 단계로 제한할 방법 확인 후 설치·사후 검사, QA 계정 교차 검증, WEB 공개·실기기 확인 및 차기 앱 제출을 구분한다. 신규 사용 후 파괴적 원복 금지.

### 12/23 QA 접근 보호 및 추가 자료 대조

**PARTIAL**. [4bdfa8d6](https://github.com/LC3808/legendstudy-app/commit/4bdfa8d6) 제품 브랜치 push. WEB a025c8e 유지. 이전 Owner 승인은 병합·01 사전 검사까지로 이번 운영 02·03 및 Worker는 승인 대기다. 운영 쓰기·서비스 공개 0건. 실계정 APP↔WEB 및 운영 Backend 연결 검증 NOT_TESTED. Android 미연결·iOS 2대 오프라인. university_news 기본 숨김·release-hold 유지. [APP95 Android 출시·iOS 심사 대기](app-release-89-preparation-20261125.md#app95-v4-20261223). 차기 1.0.14(96) 후보 미빌드·미제출.

- 원래 02_install은 anon 조회와 모든 로그인 사용자의 본인 목표 작성을 허용한다. 공개 전 원본 단독 실행 금지. [qa_install.py](https://github.com/LC3808/legendstudy-app/blob/4bdfa8d6/tool/track_c/qa_install.py)가 원본 해시를 검사한 뒤 한 트랜잭션에서 새 RPC 8개만 기존 auth.uid()의 지정 학생으로 제한하고 anon 권한을 차단한다. 새 57곳은 활성 대학 목록에서 기존 사용자에게 보일 수 있다. 격리 PostgreSQL에서 타 계정 조회·작성 거절, 지정 계정 8개 함수, 미래 간호 114지표·일정, 03·04 확인. 실제 적용 시 최신 계약 확인 후 03과 기존 데이터 대조를 QA 쓰기보다 먼저 수행한다. 기록 생성 후 파괴적 원복 금지.
- [대교협 회원대학 목록](https://www.kcue.or.kr/about/sub02/tab/sub07.php) 20페이지 197곳과 기존 활성 135곳 및 추가 57곳 대조. 설치 후보의 회원교 교집합 187/197(94.9%), 별도 과학기술원 등 5곳. 이 비율은 전국 4년제 전체 확보율로 일반화하지 않는다. 서울여대·한국항공대는 기존 UUID 비활성 유지. 국립경국대·방송통신대·한국전통문화대·경찰대학·사관학교 4곳은 별도 확인 대상. 기존 UUID와 홈페이지·지역·어디가 구분 명칭을 보존했다. 공식 입학처 기존 25곳과 포털 기재 주소는 구분한다.
- 기존 2028 추가 후보를 원문 SHA, 페이지·표·행·병합 셀, 지역·캠퍼스 표기, 학년도·모집군·전형·모집단위·숫자와 대조했다. 활성 UUID 적용 후 모집값 37,588개 중 25,946개가 출처 범위 검사 통과, 11,642개 보류. 정시 1,454행 중 1,423행 통과, 31행 보류. 0 포함 행·캠퍼스·기관 판독 불일치·비활성 UUID는 예외다. [검증 도구](https://github.com/LC3808/legendstudy-app/tree/4bdfa8d6/tool/track_c)의 stage_verified.py로 원문 해시에 연결된 JSONL을 분리했다. 본교 표기만으로 물리 캠퍼스를 정하지 않으며 대학별 최종 요강 대조·공개는 별개다.
- 이전 관심 상위 20개교 중 18곳 본교의 [어디가 공개 자료](https://www.adiga.kr/ucp/uvt/uni/univView.do?menuId=PCUVTINF2000) 54건에서 결과 학년도 2023~2025를 확인했다. 경북대 별도 표 처리, 한양대 000전형 275셀 제외. 8,239개 경로, 46,898셀 중 수치 44,049개, 미공개 2,849개. 산출 집단·비교 제한·셀 위치 보존, 캠퍼스·세부 전형 및 2026 결과 추가 확인 필요. 기존 13,551지표와 분리. 운영 논술 이용량 신규 조회 없음.
- 2027 정시 [고려대 서울](https://oku.korea.ac.kr/oku/cms/FR_BBS_CON/BoardView.do?BBS_SEQ=1806&BOARD_SEQ=5&MENU_ID=750&SITE_NO=2) PDF 6쪽과 [서울대](https://admission.snu.ac.kr/undergraduate/regular/guide) PDF 5~12쪽에서 원서 접수·해당자 온라인 서류 제출 4건을 별도 PENDING으로 보존. 다른 대학의 일정과 2028 공통 기준에 전용하지 않는다. [신규 자료](https://github.com/LC3808/legendstudy-app/tree/4bdfa8d6/data/track_c)는 모두 02와 분리, 원문은 Git 외부이며 재배포 금지.
- Worker는 별도 승인 후 monitor_candidate.sql 전용 역할·테이블 검사, 기존 material sync 실행 브랜치에 코드와 workflow 연결, 기존 작업 enabled 및 TRACK_C_MONITOR_ENABLED=true 조건으로 동작한다. 끌 때 변수 해제. 기존 72시간·실패 1시간 정책과 변경 검토만 유지. 운영 설치·활성화 없음. 환산 OFF.

### 12/23 운영 설치와 실계정 검증

**PARTIAL**. 이후 Owner 승인으로 기존 APP·Backend 4bdfa8d6의 QA 제한 설치와 검증을 완료했다. WEB a025c8e는 임시 사본의 허용 origin만 루프백으로 바꾸고 운영 Supabase에 연결했다. 공개 배포 없음. [추가 후보 cfd2ce1a](https://github.com/LC3808/legendstudy-app/commit/cfd2ce1a)는 별도 작업 브랜치에 있다. APP95 1.0.13(95) Android RELEASED, iOS 심사 대기 유지. 1.0.14(96) 후보는 서명 빌드·제출 전이다.

- **운영 반입 PASS**. 02 원본 단독 실행 없이 QA 보호본 SHA256 `2a360c320bcd52430f1378472406456fd254c873d953a07e6d0c342fe9668a95` 확인. 요청 크기 제한으로 비공개 17조각 전송 후 DB 내부에서 합친 바이트 해시 일치, 01·설치·보호·03·건수 검사를 한 트랜잭션으로 확정하고 임시 테이블 제거. 설치 결과 모집단위 1,537, 전형 4,206, 입결 DTO 661, 캠퍼스 6, 입학처 17. 추가 후보 반입 0건. 검증용으로 사용한 DB이므로 파괴적 원복 금지.
- **운영 03 및 보존 PASS**. 기존 대학 UUID·이름·활성 상태 정렬 해시 동일. 관심 665, 삭제 내신 목표 7·활성 0, 지원 19·이벤트 40, 개인 D-Day 171, 홈 설정 revision 649행 유지. 지난 검사 648행에서 설치 직전 649행으로 변경된 상태를 기준으로 했다. 일정 관리자 RPC는 계획한 갱신 후 보호본의 installed_digest 일치, 계정 잠금 함수 해시 유지, 탈퇴 시 새 목표 정리 트리거 추가(총 11→12). 탈퇴 실행은 하지 않았다. 환산 OFF, internal_admissions_analyze 미설치. university_news 기본 숨김·release-hold 유지.
- **노출 구분**. 기존 검색은 활성 대학 전부를 사용한다. 운영 authenticated 조회 135→192, 신규 가야대 포함. 관심·온보딩 검색 범위가 57곳 확대됐다. 기존 명단과 검색 코드 유지, 기존 정렬·제한으로 결과 순위는 달라질 수 있다. 논술 신규 대학 시험 0, 기존 478·활성 21, 42개교 앱 카탈로그 유지. 일반 사용자 신규 입시 기능은 차단했다.
- **권한**. 신규 8개 RPC 모두 anon 실행 불가, QA UID 가드 적용. 비로그인 실제 검색·개인 조회·목표 저장은 401/42501. 별도 QA 관리자 로그인 400으로 두 번째 실계정 검증 NOT_TESTED. 운영 읽기 전용 트랜잭션에서 임의 타인 UUID와 authenticated 역할로 8개 모두 42501 확인. QA 학생 인증 정상, 사용자 직접 INSERT 불가.
- **실데이터**. Chromium에서 대학명·연대·연대 미래 간호, 대학·캠퍼스, 미래 간호학과 시행계획 수시 5명·정시 10명 및 입결 114행 확인. 운영 비교 허용 DTO 0건으로 그래프 대신 비교 불가 문구 확인. 실제 그래프 렌더링 NOT_TESTED. 2028 대교협 공통 일정은 전체 10건, 내 대학 필터와 구분. 연세대 내신·수능 LAB 링크 응답 200, 논술 준비 링크는 숨김. 공개 안 함.
- **동일 학생 계정**. Flutter 실제 SDK·Riverpod로 간호 목표와 관심 전형 2개 등록 → WEB 읽기와 1개로 편집 → 앱 저장소에서 revision 2 및 1개 확인. WEB IT융합공학전공 추가 후 같은 대학 목표 2개 앱 조회. 관심 대학 추가·해제, 개인 D-Day 등록·조회·삭제, 지원 생성→지원 완료→최초합격 3개 이벤트 및 삭제 확인. WEB에서 생성분 두 ID만 삭제, 활성 목표 0, 삭제 표식 2(수기명·전형 비움). 기존 관심·지원·결과·일정·홈 집계 재일치. Android 연결 없음, iOS 오프라인. 실기기 UI 교차 검증 NOT_TESTED. 공개·위젯 해제 전 실기기와 두 번째 실계정 및 논술 지원 대학 연결 확인이 남았다.

### 12/23 추가 후보와 보류 근거

- [회원교 대조](https://github.com/LC3808/legendstudy-app/blob/cfd2ce1a/data/track_c/members_pending.json) 197곳 모두 분류, 활성 일치 187곳과 회원명단 외 5곳. [서울여대](https://admission.swu.ac.kr/)와 [한국항공대](https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr=2027&unvCd=0000194)는 모집 확인. 기존 swu·kau는 비활성, 논술 11·15개 시험 모두 비활성. 과거 비활성 사유 자체는 Git·Wiki·현 DB에서 확정 불가. 기존 ID와 slug 일치 및 활성 시험 0 조건의 [활성화 후보](https://github.com/LC3808/legendstudy-app/blob/cfd2ce1a/supabase/candidates/track_c/activation_pending.sql)만 준비. 적용 전 관심·온보딩·논술 노출 재확인 필요.
- [국립경국대](https://www.gknu.ac.kr/main/board/view.do?board_idx=221237&manage_idx=1&menu_idx=72)는 안동대·경북도립대 통합 이력 대조 후 편입. 방송통신대는 별도 원격대학 모집, [한국전통문화대](https://www.knuh.ac.kr/weblink/download/viewer/1775114981883/index.html)와 [경찰대·육군·해군·공군·국군간호사관학교](https://www.ice.go.kr/upload/ice/na/bbs_2090/2026/02/1cdf8137ad36d6e27cc8ef3a0e977004.pdf#page=125)는 별도 선발. 10곳 중 폐교로 판정한 곳 없음. 검색 후보와 일반 분석은 분리한다. 소재지와 본교 표기만으로 물리 캠퍼스를 확정하지 않는다.
- [후보 생성기](https://github.com/LC3808/legendstudy-app/blob/cfd2ce1a/tool/track_c/prepare_increment.py)에 C0 추출 루트와 Git 밖 새 폴더를 전달한다. 기존 확인 자료를 재추출하지 않고 후보 해시와 audit을 사용한다. 비공개 review.sql SHA256 `92733065e9501b2980ef777a433d723a158d9d6b203790711306cb1137eef3c9`. 운영 활성 ID 집합과 동일한 격리 PostgreSQL에서 37,163행 전부 매칭, anon·authenticated SELECT 금지, 별도 활성화 후보 포함 롤백 검사 PASS. 서비스 테이블 직접 적재·공개 불가. 운영 재검토 및 별도 승인 필요.
- **2028 시행계획**. 기존 출처 통과 25,946값과 0 포함만 사유인 행의 양수 1,762값 중 중복·동일 학과 검토 47개 분리, 27,661값 후보. 기존 보류분 중 9,880값 계속 보류. 비율 1,423행 중 대학·지역·발표 캠퍼스 표기·군·정원·유형·전형·모집단위 전체 정확히 매칭 569행(2,737연결), 나머지 854행은 원문 범위만 보존. 추가 31행은 캠퍼스 16·비활성 15 보류. 확정 요강·환산 사용 금지.
- **2023~2025 결과**. 54건 출처와 기존 원문 URL·해시 및 대학·연도·모집단위·전형 대조. 기존과 충돌 0, 표 머리글과 전형 일치 미확정 1,280셀 보류. 8,079경로 45,618셀(수치 42,787·미공개 null 2,831) 비공개 후보. 지표·단위·산출 모집단·위치·출처 revision 보존. 물리 캠퍼스·모집 시기·비교 분모와 기준 미확정, 비교·예측 금지. [2026 정시 공식 자료](https://github.com/LC3808/legendstudy-app/blob/cfd2ce1a/data/track_c/outcomes_2026_sources_pending.json)는 숙명여대·동명대·청주대·동아대·전주대 신규 PDF 5건 페이지·해시 확인, 지표 검증 전. 어디가 18개교 2027 페이지의 2026 결과 섹션은 빈 목록. 서울대 첨부 4건은 HTTP 404로 미확보. 기존 54건 재다운로드 없음. 원문은 Git 밖 보관, 재배포 금지.
- **입학처와 일정**. 서울여대·서울시립대·국립경국대·방송통신대 입학 페이지 확인 추가(기존 후보 8곳과 합계 12곳). [2027 정시 일정](https://github.com/LC3808/legendstudy-app/blob/cfd2ce1a/data/track_c/calendar_2027_pending.json) 고려대 서울 16·서울대 15건 PENDING 공개 승인 후보. 원서·서류·면접·실기·최초·충원·등록의 대상과 입실·발표 이후·기한을 구분. 2028 공통 일정과 분리. 운영 공개 0. Worker 기존 72시간·실패 1시간·revision 및 예외 분리 유지, 운영 OFF, 신규 유료 AI 호출 없음.

#### 12/23 입결 후보 추가 검증 · PARTIAL

- [2026 정시 출처·페이지·집계](https://github.com/LC3808/legendstudy-app/blob/3132a9f1/data/track_c/outcomes_2026_sources_pending.json)와 [추출 도구](https://github.com/LC3808/legendstudy-app/blob/3132a9f1/tool/track_c/outcomes_2026.py). 보존 PDF 5건에서 숙명여대 16, 동명대 25, 청주대 57, 동아대 62, 전주대 55묶음. 215묶음 2,124항목 중 수치 2,022, 미공개 93, 대시 5, 실기 표기 4. 합계·계열·통합 단위를 학과별로 복제하지 않으며 최초와 최종 합격자를 구별한다. 비공개 SQL SHA256 `bec2258505c12d078f9e28f3af62ab757fe27437011c995227a4cbaee0ce38f5`.
- [경북대 2025학년도 예외 처리](https://github.com/LC3808/legendstudy-app/blob/3132a9f1/tool/track_c/knu_pending_delta.py). 지역인재·교과우수자 표의 전형 제목과 다단 머리글을 분리해 보류 1,280항목을 원문과 대조했다. 입학인원·입학자 학생부등급 표준편차·85%컷 480항목 추가. 160경로 1,760항목 중 수치 1,730, 대시 30. 기존 8,079경로와 ID 중복 0. 2023~2025 누적 후보 8,239경로 47,378항목. 비공개 SQL SHA256 `e0afb5bd9ea0e7d00c8bf001b4dd715a722283b847c1b21fe14609c1ebedebb6`.
- 신규 2,604항목과 보류 해소 1,280항목 합계 3,884항목. 수치 3,752개 외 132개는 사유 보존 및 null 유지. 기존 통과분 재처리와 재다운로드 없음. 신규 테스트 4개, 격리 PostgreSQL 두 후보의 접근 차단(anon·authenticated) 및 롤백, Git 밖 보존본 해시 대조 PASS. 원문 재배포 금지. PENDING_SCOPE_REVIEW 유지. 캠퍼스·통합 모집단위·산출 모집단과 환산 기준을 확인하기 전 비교·예측 금지. 운영 추가 반입은 별도 승인 필요. 공개·Worker·환산 OFF.

#### 12/23 APP96 공식 발표 이력과 추가 자료 · PARTIAL

- [APP·데이터 813217fb](https://github.com/LC3808/legendstudy-app/commit/813217fb) 및 [WEB 3ff4aa2](https://github.com/LC3808/legendstudy-lab/commit/3ff4aa2)는 각각 codex/app96-personalized에만 반영했다. 3132a9f1의 49,502항목과 기존 검증을 재사용했다. 이번에는 기존 자료를 다시 받지 않았다.
- [경희대 입학처](https://iphak.khu.ac.kr/detail.do?board_seq=17321&categoryid=37&menuurl=CQ%2BtdVujMr8ZrNNooONqJw%3D%3D) [2026 통계 추출 범위](https://github.com/LC3808/legendstudy-app/blob/813217fb/data/track_c/official26_khu.json). 2026년 1개교 추가, 기존 2023~2025 대상과 중복. 수시 지역균형 79개 1,106수치, 정시 가군 46개·나군 35개 1,572수치 및 대시 48칸. 26종 2,726항목 추가. 2025 병기 474칸은 대조용으로만 보존했다. 2023~2025 18개교 47,378항목, 2026 6개교 4,850항목. 추가 후보 누계 52,228항목 중 수치 49,217개. 나머지 대학의 이번 회차 2026 자료는 미확보.
- A는 신규 공식 수치 표시 후보 2,678개다. 발표 모집단과 페이지, 표, 행, 열을 보존하고 대시를 수치로 해석하지 않는다. 합격자 평균, 최종등록자 컷, 상위 80% 평균을 분리한다. 실제 공개는 0건이다.
- B는 [양년 수시 모집요강·규칙](https://github.com/LC3808/legendstudy-app/blob/813217fb/data/track_c/series96.json)과 [이력 생성기](https://github.com/LC3808/legendstudy-app/blob/813217fb/tool/track_c/series96.py) 기준 106시리즈다. 2025·2026 모집요강 PDF 18~19, 28~30쪽과 대학의 전년도 병기, 어디가의 기존 경로 ID·발표값을 연결했다. 서울 23·국제 30 모집단위의 모집인원과 지원인원/모집인원 경쟁률만 포함한다. 지원 자격·추천 제한·교과 변화 안내를 표시한다. 합병된 경영회계계열과 모집군 연결 미확정 정시는 제외했다. 전형 난도나 성적의 동등성을 의미하지 않는다.
- C는 0건이다. 공식 산출 규칙 5건(경희대 지역균형 2개 학년도, 연세대 정시 3유형)을 부분 확보했다. 경희대 2025 PDF 106~108쪽과 2026 104~106쪽의 9등급·성취도, 이수단위, 학기, 교과 560·비교과 140·정성 300점을 구분했다. 발표 등급 평균과 전형점수의 동일 산식 여부, 컷 분모와 동점 처리, 개인별 입력 충족을 확인하기 전 직접 비교 금지.
- [연세대 서울 입학처](https://admission.yonsei.ac.kr/seoul/admission/html/counsel/dataView.asp?BBS_NO=3519&s_data=) [2027 정시](https://github.com/LC3808/legendstudy-app/blob/813217fb/data/track_c/calendar_delta_2027.json). 관심 순위 2위. 백분위 변환 101행 보존. 전형 요소는 경희대 4범위(지역균형, 네오르네상스, 논술, 미술 실기) 및 연세대 가군 일반 7범위. 기록 유무로 자격 판정 금지. 접수·서류·면접·실기·단계별 발표·최초·충원·등록 등 19건을 추가해 대학별 일정 후보 50건. 공통 일정과 분리하고 확정 시각이 없는 경우 추정하지 않는다.
- [2028 시행계획](https://github.com/LC3808/legendstudy-app/blob/813217fb/data/track_c/plan_delta_2028.json) 보류 288값 해소, 누계 27,949값. 0값 9,264개·비활성 328개 보류. 정시 비율 31행 중 캠퍼스 14·읽기 순서 2 해소, 비활성 15행 보류. 기존 854행 중 91행 및 신규 6행에서 568건 추가 연결. 누계 1,439행 중 666행 3,305연결, 773행은 발표 범위만 인정. 확정 모집요강으로 사용 금지.
- 격리 PASS. DTO v3 53개에서 APP 7건·WEB 18건 및 정적 검사 통과. 비교 ID가 명시되면 공란·불일치 시 그래프를 막는다. PostgreSQL에서 기존 정시 215키와 신규 160개를 대조하고 의도적 충돌 차단과 롤백 확인. 시행계획 단위 3건 및 395건 변경분 재적용 차단 확인. Git 외부 Additional_candidates 아래 official26, series96, calendar_delta_2027_yonsei, plan_delta_20261223에 보관. 원문 재배포 금지. series96 검토 SQL SHA256 05063aeaa0cf15a601d37b52ad620caf145eadae7849c569054797e1f874e135, history.json d0ec85077d3c8688943ff6d2bbf6709fb568d4e4397c82b20842764119597c6c.
- 운영 추가 반입·공개 0건. 검토 SQL은 격리 사전 대조용이다. 남은 캠퍼스·학과 UUID, 실제 조회 그룹·기존 운영 키 충돌, 일정 적용 대상 및 자격 조건을 확인한 뒤 반입 승인 필요. 실계정 보류, 이번 변경 실기기 NOT_TESTED. QA 보호 유지, Worker·환산·예측 OFF, APP95·스토어 변경 없음.

#### 12/23 Track C 다년도 이력과 통합 반입 후보 · PARTIAL

[APP·Backend ae18462a](https://github.com/LC3808/legendstudy-app/commit/ae18462a) 및 [WEB a774b43](https://github.com/LC3808/legendstudy-lab/commit/a774b43)는 codex/app96-personalized 후보로 유지한다. 아래 수량은 이전 52,228항목을 포함한다. 운영 13,551지표와 별도다.

- [이화여대 2024~2026 공식 입결](https://admission.ewha.ac.kr/admission/html/ewharo/noticeView.asp?idx=15334)과 [기록](https://github.com/LC3808/legendstudy-app/blob/ae18462a/data/track_c/expansion_ewha.json). 기존 수요 9위. 2026 수시 131경로 917칸, 정시 22경로 110칸. 총 1,003수치와 소규모 모집단위의 미공개 컷 24칸. 최초합격자·최종등록자와 이월 포함 여부를 구분한다. 2024~2026 고교추천 36개 모집단위의 50·70컷 72이력은 발표값·모집단·기존 ID와 전형 변경을 확인했지만 캠퍼스 UUID 미확정으로 B에서 제외했다. [2027 정시 요강](https://admission.ewha.ac.kr/upload/GUIDES/20260901162227VPFXS9.pdf) PDF 10쪽에서 접수 1·서류 1·단계 발표 5·실기 7·최종 발표 예정 1·등록 1·충원 1을 추가했다. 대학별 일정 67건 PENDING. 날짜만 있는 행의 시각을 추정하지 않는다.
- [경희대 2023·2024 요강과 2023·2025 통계 출처, 해시 및 대조 방법](https://github.com/LC3808/legendstudy-app/blob/ae18462a/tool/track_c/extend96.py). 요강 PDF 28~29쪽과 공식 통계 4~6쪽을 사용했다. 2024년 글꼴 인코딩 문제는 표 렌더링으로 확인했다. 기존 경로 ID 유지. 2025 수능최저 충족률과 실질경쟁률 51쌍 102수치를 추가하고 2023·2024 기존 발표값은 중복 집계하지 않았다. 2023~2025 47,480칸, 2026 7개교 5,877칸. 추가 후보 8,767경로 53,357칸 중 수치 50,322개. 신규 A 1,105수치. 미공개·대시 등은 null과 사유를 유지한다.
- [26종 지표 계약](https://github.com/LC3808/legendstudy-app/blob/ae18462a/tool/track_c/metrics96.py). B는 기존 106개 및 2025·2026 수능최저 충족률·실질경쟁률 각 51개로 총 208개. 기존 53개 모집단위 중 47개는 2023~2026, 1개는 2024~2026, 5개는 2025~2026이다. 전체 4년 94개·3년 2개·2년 112개. 적용 조건이 바뀐 해는 안내를 표시하고 발표값만 비교한다. 정시 등 미연결 107경로는 별도 DTO로 격리했다.
- [개인 성적 입력과 비교 근거](https://github.com/LC3808/legendstudy-app/blob/ae18462a/data/track_c/comparison96.json). C 0건. 경희대 2026 지역균형의 출결·봉사 배점과 동점 순서, 연세대 서울 2027 가군 일반의 학생부 등급표·출결 감점과 유형별 동점 순서 6개를 추가 확인했다. 합격 동점 처리 규정을 공식 컷 산식으로 사용하지 않는다. 경희대는 반영 과목·학기 완전성, 출결·봉사, 정성평가, 컷 분모·순위가 미확정이다. 연세대는 공식 국어·수학 표준점수, 개별 탐구 백분위·유형, 영어·한국사 등급 출처, 출결·비교평가·실기·면접 및 동년도 결과 근거가 부족하다. 기존 과목 입력 구조만 확인했고 실계정은 열지 않았다.
- [2028 공식 일러두기 3쪽](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000272120&fileSn=1) 및 [분류 기록](https://github.com/LC3808/legendstudy-app/blob/ae18462a/data/track_c/zero96.json). 0값 9,264개 중 7,921개는 수시 미충원 시 이월 가능, 인원 null이다. 완전한 그룹만 7,874개 조건부 ID 부여. 정시 혼합 정원내 937·외 74, 수시 혼합 내 3·외 36, 수시 정원외 무배정 293으로 1,343개 보류. 비활성 328값·비율 15행 별도. 확인값 27,949개 유지. [공식 반영방법](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000272120&fileSn=4)에서 세부 설명 469행 중 94행의 한국사·영어 등급점수, 탐구 반영·가산 및 별도 변환 조건을 구조화했다. 일반 매핑 666행 3,305건과 분리해 82개교 517행 2,211건을 조건부로만 연결했다. 256행은 발표 범위만 인정한다. 시행계획을 확정 모집요강으로 취급하지 않는다.
- [통합 생성기](https://github.com/LC3808/legendstudy-app/blob/ae18462a/tool/track_c/import96.py)와 [SQL](https://github.com/LC3808/legendstudy-app/tree/ae18462a/supabase/candidates/track_c/import96). Git 밖 Additional_candidates/import96_long이 최종 격리본이다. 선행 import96 패키지와 중복 적용 금지. SHA256SUMS 해시 60e684e5b2548fdf34d12743177e295fa938c6f516116e1d3c07be37ff7b245b, 10파일 일치. 원문·데이터 리터럴 재배포 금지. 운영 승인 전 실행 금지. 01 사전 검사, 02 설치 내 동일 검사와 원자적 적용, 03 사후 검사, 04 철회 순서의 후보를 검증했다. 04는 필요 시 동일 revision·ID·내용의 추가 DTO만 비활성화하며 참조 키, 사용자 기록과 비공개 후보를 보존한다.
- PostgreSQL 격리 환경에서 48,401개 비공개 검토 행과 경희대 53그룹 201개 연도별 DTO 1,140지표를 구분했다. 기존 QA 조회 함수의 접근 거부·연도별 응답, 재실행 차단, 철회 후 기존 13,551 유지 PASS. 실행 중 사용한 대학·일정·일부 RPC는 격리 검사용 대체 데이터다. 실제 운영 키·일정 중복 및 실환경 권한은 NOT_TESTED. 운영 반입·공개 0건. 다음 단계는 운영 승인 범위 확인 후 실제 사전 검사, 미확정 캠퍼스·세부 자격·일정 중복 대조다. Worker·환산·예측 OFF 유지.

#### 경희대 정시 조회 20261224

[APP96 최초 설치 후보](app-release-89-preparation-20261125.md#app96-출시-준비-20261224)의 연도별 조회에 기존 2026년 정시 53경로를 연결했다. 기존 53그룹 201개 DTO의 ID와 수시 1,140개 지표를 유지하며 정시 1,036개 수치와 비수치 대시 24개를 더해 이 범위만 2,200개다. 기존 비공개 data.sql은 바이트 동일하며 원천 추가 반입은 없다. 28개 경로는 근거 부족으로 보류한다. 연도·대학·캠퍼스·모집단위·revision과 미공개 값을 유지하고 비교 및 예측은 금지한다.

기존 통합 PostgreSQL 17 검증본을 격리 복제해 변경분만 트랜잭션으로 확인했다. 실제 보호된 admissions_public_outcomes에 합성 QA 권한으로 53개 경로, 수치 1,036개, dash_unspecified와 null 24개 반환. 비허용 계정 거부, 모형 공부시간 변경 감지, 비활성 철회 후 201행 보존 확인 후 rollback했다. 승인 전 운영 반입·일반 공개 0건이다.

## Track D 대학별 환산 20261224

**PARTIAL · 비공개 통합 개발**. Owner의 12/24 최종 지시를 적용한다. [기존 결정](decisions.md#app96-공식-입시-분석-20261224)과 [설치 순서·승인 경계](app-release-89-preparation-20261125.md#app96-track-d-20261224)를 함께 본다. 공식 자료 기반 정량 산출과 지원 준비를 다룬다. 합격 예측·셀티·새 결제·대학별 순위는 제공하지 않는다.

### 원문과 계산 범위

[대학별 규칙 생성](https://github.com/LC3808/legendstudy-app/blob/c8688023/tool/track_d/rules.py) · [추가 자료별 원문 URL·쪽·SHA256과 예외](https://github.com/LC3808/legendstudy-app/blob/c8688023/data/track_d/extra.json) · [추가 원문 대조](https://github.com/LC3808/legendstudy-app/blob/c8688023/tool/track_d/extra_verify.py) · [집계 방법](https://github.com/LC3808/legendstudy-app/blob/c8688023/tool/track_d/audit.py)

- 12/24 운영 읽기 전용 집계는 활성 192개교, 모집단위 1,537, 전형 4,206, 입결 DTO 661. APP96 QA 테이블과 신규 환산 RPC는 미설치. 기존 비공개 C 후보 파일에서 8,767경로, 지표 53,357칸 중 50,322수치, 일정 67개, 시행계획 27,949값(184개교), 정시 비율 1,439행(119개교) 재집계. 조회용 201개 DTO의 2,200칸에는 기존 수시 1,140과 경희대 정시 53경로 1,036수치·대시 24개가 포함된다. 연도별 208시리즈. 비공개 후보와 원천·조회본을 더하지 않는다. 정시 미연결 28경로 유지.
- D 기준으로 원문 28건 23개교. 대학 요강·산출 자료 13개교, 어디가 11개교, 시행계획 1개교에 중복이 있다. 신규 PDF 11개는 Git 밖 `~/LegendStudy_Private/TrackD_20261224`에 보관하고 이전 17건은 재사용했다. 원문, 탐구 변환표 및 설치본 재배포 금지. 신규 및 기존 대학 ID를 대조했으며 별도 대학 명부를 만들지 않았다. 발표·개정일이 확실하지 않으면 null을 유지한다. 산식 버전 `d-20261224.1`. 169개 활성 대학은 D 미연결이다. 비율만으로 환산하지 않는다. 부산가톨릭대·성신여대 자료 미확보, 중원대 미적분 가산 계열은 부분만 제공한다.
- 전형은 대학 UUID·캠퍼스 범위·학년도·시기·전형명 조합이다. 같은 전형에서 계열·모집단위의 조건이 다르면 세부 규칙을 나눈다. 목표 대학·학년도로 좁힌 뒤 학생이 캠퍼스·모집단위·전형 적용 범위를 확인해 선택한다. 전체 모집단위를 자동 매칭했다는 뜻은 아니다.

| 학년도 | 대학 | 전형 | 세부 규칙 | 정량 전체 | 부분 | 최저만 |
|---|---:|---:|---:|---:|---:|---:|
| 2025 | 1 | 1 | 5 | 5 | 0 | 0 |
| 2026 | 1 | 1 | 5 | 5 | 0 | 0 |
| 2027 | 23 | 39 | 68 | 24 | 38 | 6 |
| 2028 시행계획 | 1 | 2 | 11 | 0 | 11 | 0 |
| 중복 제거 | 23 | 43 | 89 | 34 | 49 | 6 |

- **정량 전체**는 8개교 12전형 34규칙에 해당하며 전형의 정성평가·면접 등은 별도다. 수시 경희대 지역균형 3개 학년도 15규칙은 학생부 700점(교과 560, 비교과 140) 기준이다. [2027 요강](https://iphak.khu.ac.kr/file/download.do?ofn=2027%ED%95%99%EB%85%84%EB%8F%84+%EA%B2%BD%ED%9D%AC%EB%8C%80%ED%95%99%EA%B5%90+%EC%88%98%EC%8B%9C+%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95-%EC%B5%9C%EC%A2%85.pdf&sfn=20260513065257380_2027%ED%95%99%EB%85%84%EB%8F%84+%EA%B2%BD%ED%9D%AC%EB%8C%80%ED%95%99%EA%B5%90+%EC%88%98%EC%8B%9C+%EB%AA%A8%EC%A7%91%EC%9A%94%EA%B0%95-%EC%B5%9C%EC%A2%85.pdf) 29·111~114쪽과 [2025·2026 근거](https://github.com/LC3808/legendstudy-app/blob/c8688023/data/track_c/series96.json)를 구분한다. 9등급 교과와 진로 상위 3과목, 이수단위·학기, 출결·봉사를 적용한다. 2027년 미인정 지각·조퇴·결과 합계 2회당 1일을 더한다. 진로 동점 선택이 가중평균에 영향을 줄 수 있으면 보류한다. 예시 표기 정밀도를 사용했다. 2026 예시 중 소계 표기 불일치는 세부 합과 최종 예시가 일치하는 7,927점을 사용한다.
- 정시 수능 전체는 2027년 7개교 9전형 19규칙. [연세대 서울 2027 산출](https://www2.yonsei.ac.kr/entrance/2027/jungsi/docu/2027ksat.pdf)은 국수 표준점수, 탐구 백분위 101개 변환과 과목별 가산, 영어·한국사, 최종 배점 및 반올림을 적용한다. 부산대 연제·남부대·호남대·상명대 천안·중원대·경남대는 원문이 정한 영역 상한, 탐구 상위 한 과목, 가중치, 가산점, 우수 영역 선택 등 해당 규칙만 계산한다. 상명대 자연계열 사·과탐 혼합은 보류. 경남대 군사학과의 별도 지원 자격은 자동 판정하지 않는다.
- **부분** 18개교 28전형 49규칙. 중원대 일반1은 모집단위별 전체·부분이 겹친다. 2027년 영어·한국사 등 38개와 [연세대 2028 시행계획](https://admission.yonsei.ac.kr/seoul/upload/info/20261218112831UZ8G4H.PDF) 수시 추천형 5등급 A군 4개, 정시 표준점수 7개다. 15~16쪽의 A군 등급·성취도와 학점 가중치를 적용하고 B군 감점 및 서류평가는 제외한다. 7·24·25·29쪽 정시 기준은 통합사회·통합과학 표준점수를 구분한다. 확정 요강 및 최종 정밀도는 재확인이 필요하다.
- **최저** 6개교 8전형 25규칙. 등급 합, 필수 영역, 한국사·영어, 탐구 평균·절사·우수 과목, 복수 조합과 한 등급 변화 시 충족 여부를 확인한다. 국민·이화여·한양·인하대 6규칙은 최저만 제공한다. **자격** 4개교 8전형 36규칙은 졸업·학기·학교·추천·응시 여부 등 해당 기본 조건만 판정한다. 미응답은 확인 필요, 대학 확인과 미충족을 구분한다. **점수 시뮬레이션** 23개교 39전형 83규칙. 부분 규칙은 확인된 항목에 한한다. 현재·가정·목표 값과 차이를 별도 표시하며 과목 개선 효과를 더하거나 약점으로 단정하지 않는다.
- **개인 점수 직접 비교 0경로**. 기존 입결 그래프·표는 그대로 제공한다. 학년도·대학·캠퍼스·모집단위·전형·등급제·배점·산식 버전과 출처, 산출 모집단·지표가 함께 확인돼야 한다. 모집인원·경쟁률·수능최저 충족률이나 단순 평균 등으로 개인 점수 차이를 계산하지 않는다. 미공개는 null 유지. 동일 조건의 합성 비교와 불일치 차단만 검증했다.

### 계산 계약과 학습 연결

[서버 계산·접근 보호](https://github.com/LC3808/legendstudy-app/blob/c8688023/supabase/candidates/app96_d/02_install.sql.in) · [APP](https://github.com/LC3808/legendstudy-app/blob/c8688023/lib/features/admissions/score.dart) · [WEB](https://github.com/LC3808/legendstudy-lab/blob/ef4f70d/src/components/admissions/score-panel.tsx)

`public.admissions_score(p_request jsonb)`는 대학별 규칙 목록 또는 선택한 university_id·rule_id와 values·scenario·target을 받아 정량 점수, 항목별 근거, 부족한 입력, 자격, 최저, 비교 조건, 개선 효과를 반환한다. PostgreSQL numeric 단일 계산. 신원은 auth.uid()로 확인하며 계정 이용 가능 여부·탈퇴·QA 목록을 검사한다. 사용자 ID를 입력받아 성적을 조회하지 않는다. 규칙은 비공개 RLS 테이블에만 저장한다.

[보존 검토](longitudinal-learning-admissions-data-strategy.md)의 일곱 항목을 적용했다. ① 성적·시험·정정 시점은 기존 LAB이 보존 ② 당시 규칙·학년도·출처 해시로 계산 근거 식별 ③ 원본 UPDATE 없음 ④ 본인 세션과 기존 소유권 유지 ⑤ 학습 기록을 활용한 의사결정 보조이며 실제 지원·결과와 분리 ⑥ 가정값·추천 여부 저장이나 신규 보관 기간 없이 기존 탈퇴 계약 유지 ⑦ 파생값은 화면에서만 계산해 실제 성적과 구별한다.

기존 5개 탭과 홈 카드 설정을 유지한다. 목표 및 상세 → 공식 산식 → 내신 LAB 목표·시뮬레이터 또는 수능 LAB 분석·실제 오답 → M9 연습으로 연결한다. 과목별 약점은 기존 성적에서 확인한다. 연습 성적은 환산 입력으로 자동 대체하지 않는다. 같은 시험 회차의 명시된 등급만 불러오고 확인되지 않은 표준점수·백분위는 직접 입력한다. 원점수에서 추정하지 않는다. 성적 변경을 감지하면 재선택 후 다시 계산한다. 입시 가정값을 내신 목표로 자동 저장하지 않는다. 홈은 목표 진입 위주이며 최근 환산값·최저를 계속 저장하거나 모든 목표에 자동 재산출하는 기능은 미구현이다. 기존 계측에 검색·목표 저장·환산·비교·최저·시뮬레이션·효과·내신·수능·연습 10개 행동을 연결하며 성적·식별자를 이벤트에 넣지 않는다. 실제 GA 수신은 NOT_TESTED.

### Track D 검증 화면

2026-12-24 KST, 1.0.14(96), m9-20261223.4. 기존 후보 83735d29와 815ff24에서 각각 분기한 `codex/app96-admissions-d`의 [APP·Backend c8688023](https://github.com/LC3808/legendstudy-app/commit/c8688023a36cab23818b3d3b1acad2a9ff976b15)와 [WEB ef4f70d](https://github.com/LC3808/legendstudy-lab/commit/ef4f70d530c88fe7ddc3f864118627ec8814f456) 기준이다. 캡처 코드 11·14파일의 SHA256과 커밋 객체를 대조했다. 기존 52장은 재사용하거나 재생성하지 않았다.

- [격리 사례](https://github.com/LC3808/legendstudy-app/blob/c8688023/tool/track_d/cases.py) 및 [계산·보호 검사](https://github.com/LC3808/legendstudy-app/blob/c8688023/tool/track_d/verify.py). PostgreSQL 17.11 로컬 소켓에 합성 계정과 선행 테이블·권한·탈퇴 트리거 모형으로 델타만 설치. 대학 공식 예시 19건(경희 3, 연세 9, 경남 5, 중원 1, 상명 1)이 제시된 정밀도와 일치했다. 경희 2025는 원문의 666.620… 표기 범위까지다. 대학 온라인 계산기 대조는 NOT_TESTED. 89규칙 하한·상한 입력 178건, 학기·학점·9/5등급·성취도·영어·한국사·가산·반올림·결측·자격·최저 조합·초기화·버전 불일치, 비허용·비로그인·잠금·탈퇴·중복 설치·철회 후 원본 표본 보존 확인. 추가 출처 22건의 90개 등급표 810값과 부호 대조. 모든 조합을 전수 검사한 결과는 아니다.
- APP Flutter 3.47.6 위젯 13건 및 OFF 1건, 정적 검사 통과. 390×844 100%, 360×844 200%, 테스트 한글 폰트 보완. WEB Node 22.23.2·Chrome 159 격리 실행, 390·1366×900 100%, 360×900 200%. 입시·계측 60건, 타입 검사 통과, 기존 exam.tsx 경고 1건. 양쪽에서 실제 PostgreSQL 응답 8개 재생(사례 묶음 SHA256 `62f55b776cf184893a61c09117545f8bdf1e4a66d8951102dc78a457ca969346`). WEB 숫자·문구 1,076개 일치, 가로 넘침 없음.
- 별도 로컬 어댑터로 Flutter 입력 8건을 실제 격리 SQL 함수에 전달해 전체 응답 일치. Chrome 모바일·PC에서 경희 660.19492 → 664.52047점, 연세 658.4712 → 664.4087점으로 가정 입력 후 실제 PG 계산과 화면 일치. 모형 인증과 합성 성적을 사용했다. Supabase 운영망·PostgREST·실계정·실기기·OS 키보드·실제 PDF·M9 완료 후 실제 성적 재등록까지의 여정은 NOT_TESTED.
- 71장 로컬 증거의 SHA256SUMS 해시 `e0b68bdf03355d08e3ffdb23866e27ef06d77f07e3c5db2fef943c40e3e92ad5`. APP 30장과 WEB 37장은 합성 화면 또는 격리 응답 재생, 추가 WEB 4장은 로컬 DB 연결이다.

| 구분 | 대표 캡처 |
|---|---|
| APP | [목표](assets/app96-d-20261224/synthetic-goal-390.0.png) · [교과와 가정](assets/app96-d-20261224/pg-0-khu-2027-human-summary.png) · [최저와 자격](assets/app96-d-20261224/pg-0-khu-2027-human-checks.png) · [수능 효과](assets/app96-d-20261224/pg-3-ys-2027-regular-0-effects.png) · [부분](assets/app96-d-20261224/pg-6-guide-2027-19-regional-parts.png) · [시행계획 200%](assets/app96-d-20261224/pg-5-ys-2028-regular-0-summary.png) · [관련 학습](assets/app96-d-20261224/synthetic-study-390.0.png) |
| WEB | [나의 입시](assets/app96-d-20261224/home-390.png) · [교과 모바일](assets/app96-d-20261224/input-0-390.png) · [수능 PC](assets/app96-d-20261224/input-3-1366.png) · [5등급 시행계획](assets/app96-d-20261224/pg-4-390.png) · [200%](assets/app96-d-20261224/big-360.png) |
| 합성 전용 | [직접 비교 가능 상태](assets/app96-d-20261224/synthetic-comparison-390.0.png). 실제 공개 입결과의 차이가 아니다. |

## Track D2 필수 대학 20261224

**PARTIAL · 비공개 개발 후보**. [APP·Backend 1fe5a11f](https://github.com/LC3808/legendstudy-app/commit/1fe5a11f686088e46becaf2de5838c6e2bf2cd12) · [WEB 594f799](https://github.com/LC3808/legendstudy-lab/commit/594f7990a090fd1bc1be6f196d71697a54e46d4f). 2026-12-24 KST에 기존 D 후보 c8688023 및 ef4f70d를 이어서 구현했다. [설치 순서·해시·보류 조건](app-release-89-preparation-20261125.md#app96-track-d2-20261224) · [Owner 기준](decisions.md#2026-12-24-track-d-필수-대학). 아래 집계는 운영 현황과 분리한다.

### 집계와 근거

|후보 기능|기존 대학·전형·규칙|통합 대학·전형·규칙|필수 대학 한정|증가한 규칙|
|---|---|---|---|---|
|산출·판정·전형 확인·지표 비교 전체|23 / 43 / 89|63 / 433 / 880|58 / 425 / 864|791|
|정량 완전|8 / 12 / 34|25 / 52 / 145|20 / 44 / 131|111|
|정량 부분|18 / 28 / 49|27 / 55 / 142|25 / 53 / 140|93|
|수능 최저|6 / 8 / 25|53 / 306 / 696|53 / 306 / 696|671|
|기본 자격|4 / 8 / 36|34 / 146 / 345|31 / 142 / 338|309|

[산출 코드](https://github.com/LC3808/legendstudy-app/tree/1fe5a11f686088e46becaf2de5838c6e2bf2cd12/tool/track_d) · [공식 자료·조건·출처 해시](https://github.com/LC3808/legendstudy-app/tree/1fe5a11f686088e46becaf2de5838c6e2bf2cd12/data/track_d) · [QA 전용 SQL](https://github.com/LC3808/legendstudy-app/tree/1fe5a11f686088e46becaf2de5838c6e2bf2cd12/supabase/candidates/app96_d2). 대학은 기존 UUID로, 전형은 대학·캠퍼스 표기·학년도·시기·공시 전형명으로 구분한다. 같은 전형의 모집단위별 규칙이 여러 개일 수 있다. 부분과 완전, 최저·자격은 서로 겹친다. 공식 요강 및 어디가 등 기준 해시 69종을 참조한다. 원문 열람·재배포 제한을 유지하고 원문은 Git 밖에 보관했다.

- 수시 교과 정량 완전 16개교 28전형 106규칙, 부분 7개교 16전형 68규칙. 정시 수능 완전 13개교 24전형 39규칙, 부분 26개교 39전형 74규칙. 정량 완전은 적힌 범위의 점수를 산출할 수 있다는 뜻이다. 부산대 학업역량평가, 서류·면접·실기 등은 별도다. 지원 자격 전체나 최종 선발을 확정하지 않는다.
- 2027 총 39개교 250규칙 중 수시 170, 정시 80. 요강 30개교 198규칙, 시행계획 12규칙, 어디가 기준 40규칙. 정량 완전 135건 중 요강 125, 어디가 10이다. 홍익대 서울 인문·자연, 세종 자연과 호서대 수능 일반·이공, 중원대 이공 등은 기존 일부 요소에서 해당 범위의 정량 전체로 확대했다. 기존 부분 규칙은 보존했고 세종 인문·실기 등 다른 범위까지 일괄 전환하지 않았다.
- 2028 총 57개교 619규칙 중 수시 550, 정시 69. 모두 변경 가능한 시행계획이다. 부분 환산 10개교 101건, 수능 최저 53개교 550건, 기본 자격 14개교 138건. 5등급과 기존 졸업자의 9등급은 해당 산식으로만 계산한다. 한국공학대 교과우수자는 [대교협 자료 648쪽](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000272120&fileSn=2)에서 확인된 한국사 응시 및 국·수·영 2개 합 8 이내 조합의 충족만 계산한다. 탐구 방식이 필요한 경우 확인 필요로 남긴다.
- 2025·2026에는 경희대 기존 교과 10규칙과 2026 정시 지표 비교 1규칙이 있다. 모든 880개를 완전 또는 부분 환산으로 세지 않는다. 287개 정량 규칙 외에 최저 전용 527건, 전형·자격 중심 65건, 지표 비교 전용 1건이 있다.

### 필수 대학 전체 현황

[66행 요약](assets/app96-d2-20261224/required.csv) · [캠퍼스·학년도·전형·모집단위별 규칙과 미연결 사유 908행](assets/app96-d2-20261224/rules.csv) · [기존 공식 모집·비율·입결 출처별 현황 1,693행](assets/app96-d2-20261224/catalog.csv) · [지역 거점 9개교 2028 모집단위 4,269행](assets/app96-d2-20261224/regional.csv) · [공식 지표 78종](assets/app96-d2-20261224/metrics.csv).

A~G 66행, 기존 UUID 65개를 추적한다. 한양대 서울과 ERICA는 한 대학으로 세고 규칙은 분리했다. 부산교육대의 2027 정시 일반은 [부산대 연제 요강](https://enter.bnue.ac.kr/upload/down/2027_BNUE_jungsi.pdf)에 따라 부산대에 한 번만 집계하고 G군에도 참조용으로 표시한다. 기존 부산교육대 ID와 2028 공시 명칭을 보존했다. 65개는 통합 논의 이전의 추적용 ID 기준이다. 운영에 존재하는 캠퍼스 6개와 Track C 경희대 후보 2개는 일치하는 범위만 연결하며 불명확한 본교·분교는 임의 치환하지 않는다. 서울여대·한국항공대 4개 규칙은 자료 확인용이며 기존 비활성 상태를 유지한다.

- 65개 ID 중 64개에 산식·판정 또는 기존 모집·비율·입결 조회 자료가 있다. 58개에 자체 규칙이 있다. 자체 규칙이 없는 7개는 부산교육대의 통합 참조, 교대 5곳의 모집·반영비율, DGIST 공지로 구분한다. 공주·전주·광주·대구·진주교대는 영역별 배점, 영어·한국사 등급표, 탐구 결합 및 동점 처리 근거가 더 필요하다.
- 필수군의 기존 Track C 스냅샷은 모집 57개교 13,109행, 반영비율 53개교 869행, 과거 입결 19개교 8,568경로, 경쟁률 수치 8,463개다. 기존 별도 공개 DTO·추가 검토 테이블을 합산하지 않았다. 앱·웹의 QA 자료 조회는 대학과 전형·모집단위별로 필터링하며 비율만으로 점수를 만들지 않는다.
- 표의 27은 요강/계획/어디가, 28은 시행계획 규칙 수, 교과·수능은 완전/부분, 최저·자격은 각 판정 규칙 수다. 비교는 개인 직접 비교 경로, 모집·비율과 입결은 위 스냅샷 기준이다. 0은 이 자료에서 확인·연결한 건수가 없다는 뜻이다. 미발표나 전형 부재로 단정하지 않는다. CSV의 기본 자격은 질문별 확인이며 지역인재 자격 전체 보장과 구분한다. QA 공통은 양쪽 코드의 공통 RPC 연결이고 전형별 전 화면 실측은 하지 않았다.

|군|대학|27|28|교과|수능|최저/자격|비교|모집/비율|입결|남은 범위|
|---|---|---|---|---|---|---|---|---|---|---|
|A|서울대학교|2/0/0|2|0/0|0/2|2/0|0|285/19|553|총점 산식·변환표 또는 확정 요강 필요|
|A|연세대학교|7/0/0|11|0/4|7/7|4/18|0|179/6|0|기재 범위 밖 전형·모집단위 근거 필요|
|A|고려대학교|6/0/0|7|0/0|0/6|7/0|0|437/16|707|총점 산식·변환표 또는 확정 요강 필요|
|A|서강대학교|0/0/1|6|0/0|0/1|6/0|0|133/3|231|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|성균관대학교|0/0/0|12|0/0|0/0|12/0|0|204/9|251|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|한양대학교 서울|0/0/4|10|1/0|0/2|12/1|0|273/17|279|27 확정 요강 연계 필요 · 기재 범위 밖 전형·모집단위 근거 필요|
|A|중앙대학교|2/0/0|21|0/0|0/2|21/3|0|297/31|344|총점 산식·변환표 또는 확정 요강 필요|
|A|경희대학교|5/0/0|8|15/0|0/0|23/15|100|328/30|478|기재 범위 밖 전형·모집단위 근거 필요|
|A|한국외국어대학교|0/0/2|6|0/0|0/2|6/0|0|387/0|840|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|서울시립대학교|0/0/5|2|1/0|0/4|2/1|0|292/26|470|27 확정 요강 연계 필요 · 기재 범위 밖 전형·모집단위 근거 필요|
|A|건국대학교|0/0/2|4|1/0|0/1|4/1|0|84/11|274|27 확정 요강 연계 필요 · 기재 범위 밖 전형·모집단위 근거 필요|
|A|동국대학교|0/0/2|2|2/0|0/0|2/2|0|359/19|339|27 확정 요강 연계 필요 · 기재 범위 밖 전형·모집단위 근거 필요|
|A|홍익대학교|4/0/5|6|4/0|3/2|10/7|0|337/10|514|기재 범위 밖 전형·모집단위 근거 필요|
|A|국민대학교|0/0/4|3|2/0|0/1|6/2|0|283/12|582|27 확정 요강 연계 필요 · 기재 범위 밖 전형·모집단위 근거 필요|
|A|숭실대학교|2/0/0|4|0/0|0/4|2/2|0|308/24|290|총점 산식·변환표 또는 확정 요강 필요|
|A|세종대학교|0/0/0|7|0/0|0/0|7/0|0|191/31|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|광운대학교|0/0/0|1|0/0|0/0|1/0|0|146/11|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|명지대학교|0/0/0|4|0/0|0/0|4/0|0|312/16|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|상명대학교|4/0/0|2|2/0|2/0|4/2|0|269/5|0|기재 범위 밖 전형·모집단위 근거 필요|
|A|서울과학기술대학교|0/0/0|1|0/0|0/0|1/0|0|202/20|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|한성대학교|0/0/0|2|0/0|0/0|2/0|0|88/9|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|서경대학교|0/0/0|4|0/0|0/0|4/0|0|70/0|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|A|삼육대학교|0/0/0|12|0/0|0/0|12/0|0|169/2|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|B|이화여자대학교|2/0/4|11|2/0|0/3|14/2|0|278/16|273|기재 범위 밖 전형·모집단위 근거 필요|
|B|숙명여자대학교|0/0/0|3|0/0|0/0|3/0|0|5/22|16|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|B|성신여자대학교|0/0/0|3|0/0|0/0|3/0|0|212/26|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|B|서울여자대학교|0/0/0|1|0/0|0/0|1/0|0|0/0|0|비활성 UUID · 활성화 전 목표 연동 보류|
|B|동덕여자대학교|0/0/0|4|0/0|0/0|4/0|0|185/2|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|B|덕성여자대학교|0/0/0|7|0/0|0/0|7/0|0|47/2|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|아주대학교|0/0/0|15|0/0|0/0|15/0|0|281/27|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|인하대학교|0/0/5|12|0/0|0/2|15/0|0|388/28|645|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|가천대학교|0/0/0|6|0/4|0/0|5/6|0|214/5|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|경기대학교|0/0/0|2|0/0|0/0|2/0|0|263/14|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|단국대학교|0/0/0|25|0/7|0/8|17/7|0|225/64|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|가톨릭대학교|0/0/0|9|0/0|0/0|9/0|0|238/15|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|한국항공대학교|0/0/0|3|0/0|0/0|3/0|0|0/0|0|비활성 UUID · 활성화 전 목표 연동 보류|
|C|인천대학교|0/0/0|2|0/0|0/0|2/0|0|441/26|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|한국공학대학교|0/0/0|1|0/0|0/0|1/0|0|188/14|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|C|한양대학교 ERICA|0/0/0|5|0/0|0/0|5/0|0|0/0|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|D|부산대학교|16/0/5|30|15/0|1/5|45/16|0|124/19|654|기재 범위 밖 전형·모집단위 근거 필요|
|D|경북대학교|15/0/1|49|15/21|0/2|62/32|0|376/16|828|기재 범위 밖 전형·모집단위 근거 필요|
|D|충남대학교|12/0/0|32|0/0|0/0|44/12|0|345/30|0|총점 산식·변환표 또는 확정 요강 필요|
|D|충북대학교|12/0/0|22|0/18|0/4|30/34|0|690/25|0|총점 산식·변환표 또는 확정 요강 필요|
|D|전남대학교|0/0/0|29|0/0|0/0|29/0|0|337/43|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|D|전북대학교|0/0/0|37|0/0|0/0|37/0|0|221/28|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|D|강원대학교|27/0/0|35|27/0|0/0|58/27|0|1013/24|0|27 춘천·삼척 기준 · 강릉·원주 별도 검증|
|D|경상국립대학교|11/0/0|34|11/0|0/0|45/11|0|645/29|0|기재 범위 밖 전형·모집단위 근거 필요|
|D|제주대학교|0/12/0|33|0/2|0/7|36/33|0|545/25|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|E|한국과학기술원(KAIST)|7/0/0|5|0/0|0/1|0/12|0|0/0|0|총점 산식·변환표 또는 확정 요강 필요|
|E|광주과학기술원(GIST)|5/0/0|5|0/0|0/1|0/10|0|0/0|0|총점 산식·변환표 또는 확정 요강 필요|
|E|대구경북과학기술원(DGIST)|0/0/0|0|0/0|0/0|0/0|0|0/0|0|27·28 공지 확인 · 원문 접근 오류|
|E|울산과학기술원(UNIST)|6/0/0|6|0/0|0/2|0/12|0|0/0|0|총점 산식·변환표 또는 확정 요강 필요|
|F|포항공과대학교(POSTECH)|6/0/0|6|0/0|0/0|2/12|0|6/0|0|총점 산식·변환표 또는 확정 요강 필요|
|F|한국에너지공과대학교|4/0/0|4|0/0|1/1|0/8|0|0/0|0|기재 범위 밖 전형·모집단위 근거 필요|
|F|한국기술교육대학교|16/0/0|23|6/12|2/2|18/39|0|0/0|0|기재 범위 밖 전형·모집단위 근거 필요|
|G|한국교원대학교|1/0/0|2|1/0|0/0|3/1|0|126/9|0|기재 범위 밖 전형·모집단위 근거 필요|
|G|서울교육대학교|1/0/0|8|1/0|0/0|9/1|0|7/0|0|기재 범위 밖 전형·모집단위 근거 필요|
|G|경인교육대학교|0/0/0|2|0/0|0/0|2/0|0|9/2|0|27 확정 요강 연계 필요 · 총점 산식·변환표 또는 확정 요강 필요|
|G|춘천교육대학교|5/0/0|11|0/0|5/0|16/5|0|8/4|0|기재 범위 밖 전형·모집단위 근거 필요|
|G|청주교육대학교|4/0/0|0|0/0|4/0|0/4|0|8/4|0|기재 범위 밖 전형·모집단위 근거 필요 · 28 규칙 필요|
|G|공주교육대학교|0/0/0|0|0/0|0/0|0/0|0|7/4|0|27 확정 요강 연계 필요 · 비율만으로 산출 불가 · 영역별 변환표와 배점 필요 · 28 규칙 필요|
|G|전주교육대학교|0/0/0|0|0/0|0/0|0/0|0|8/4|0|27 확정 요강 연계 필요 · 비율만으로 산출 불가 · 영역별 변환표와 배점 필요 · 28 규칙 필요|
|G|광주교육대학교|0/0/0|0|0/0|0/0|0/0|0|11/3|0|27 확정 요강 연계 필요 · 비율만으로 산출 불가 · 영역별 변환표와 배점 필요 · 28 규칙 필요|
|G|대구교육대학교|0/0/0|0|0/0|0/0|0/0|0|10/4|0|27 확정 요강 연계 필요 · 비율만으로 산출 불가 · 영역별 변환표와 배점 필요 · 28 규칙 필요|
|G|부산교육대학교|1/0/0|0|0/0|1/0|0/1|0|7/4|0|27 부산대 연제 재표시 · 28 원자료 명칭과 통합 범위 재확인|
|G|진주교육대학교|0/0/0|0|0/0|0/0|0/0|0|8/4|0|27 확정 요강 연계 필요 · 비율만으로 산출 불가 · 영역별 변환표와 배점 필요 · 28 규칙 필요|

### 지역인재와 특성화 전형

지역인재 또는 지역교과가 명시된 규칙을 따로 추렸다. 모집명·모집단위·학년도별로 분리하고 일반전형의 입결을 대입하지 않는다. 의예·치의·한의·약학·수의·간호 명칭과 교과·종합 및 기타 모집단위는 별첨 지역 표에서 원래 명칭으로 확인한다. 명칭 포함 여부만으로 선발 유무를 확정하지 않는다. 거주·졸업·지역 이수, 학교장 추천 등은 학생이 확인한 조건만 쓰며 미입력은 충족이 아니다.

|대학|27 지역 규칙|28 지역 규칙|최저|기본 자격|
|---|---|---|---|---|
|부산|10|0|8|8|
|경북|8|19|27|19|
|충남|6|11|17|6|
|충북|6|9|15|15|
|전남|0|6|6|0|
|전북|0|19|19|0|
|강원|14|0|12|14|
|경상국립|5|10|15|5|
|제주|6|12|18|16|

[강원대 공식 안내](https://admission.kangwon.ac.kr/admission/conts/1120/web.do)의 춘천·삼척 자료와 강릉·원주를 분리했다. 2027 전남·전북 요강과 제주 확정 기준, 2028 전남·전북 지역인재 자격 등은 추가 근거가 필요하다.

E·F군 7곳 중 6곳에서 공식 PDF 17건을 근거로 2027년 44건과 2028년 49건을 연결했다. 자격·복수지원·추천·교과 이수·인원·일정·서류·면접은 전형별 확인된 범위에서 제공한다. 정량 28건 중 2027 한국기술교육대 8건과 KENTECH 수능 1건이 정량 완전이다. 정성평가 점수를 추정하지 않는다. 2028 KENTECH는 대학이 부여한 공학역량 등급이 없으면 수능 부분만 산출한다. 한국기술교육대 2028 수시 마감연도 모순은 일정 생성 보류, 2027 KAIST·GIST·UNIST 과탐 변환표는 추가 근거 필요다.

**해당 없음**은 공식 근거가 있는 2028 KAIST 수능우수자·특기자 폐지, GIST 2028 정시 미운영 및 POSTECH 양 학년도 정시 등으로 제한한다. [DGIST 공지](https://www.dgist.ac.kr/bbs/BBSMSTR_000000000057/list.do)는 2027 요강과 2028 계획 모두 발표 확인, 이미지 PDF 추출·HTTP 403 및 첨부 오류로 본문 검증 보류다. 공식 미발표는 대학이 미발표를 확인한 경우에만 적용한다. [미확보 근거 링크](https://github.com/LC3808/legendstudy-app/blob/1fe5a11f686088e46becaf2de5838c6e2bf2cd12/data/track_d/special_pending.json).

### 입결과 개인 기록

전체 C 스냅샷 53,357칸 중 수치 50,322개, 비수치 3,035개를 분리했다. 같은 전형·모집단위·연도·캠퍼스·지표·모집단과 산식 범위를 확인한 경희대 2026년 100경로 247개만 신규 개인 비교에 연결했다. 조회용 기존 비교 플래그와 원본은 수정하지 않았다.

|종류|개인 직접 비교|근거와 한계|
|---|---|---|
|교과 환산|47경로 94개|지역균형 최종등록자 700점 기준 50%·70% 컷. 인문 21, 자연 25, 약학 1. 정성평가 300점과 예체능 등 6개는 제외|
|영어 등급|53경로 53개|정시 최종등록자 상위 80% 평균과 2025년 시행 수능의 영어 등급. 숫자가 낮을수록 우수|
|영역별 백분위|국어 53, 수학 47|같은 모집단의 영역별 평균과 비교. 영어와 같은 53경로이므로 경로 수는 중복 합산하지 않음|
|반영 교과 평균·수능 합성 평균·표준점수|0|반영 교과, 가중치·정규화, 비교 모집단 동등성 부족. 개인 전체 내신 평균이나 모의 성적으로 대체하지 않음|
|수능 최저|개인 판정 696규칙|공식 등급 조합으로 판정. 집단 충족률은 개인 점수 차이로 계산하지 않음|

기존 동일 기준의 공식 연도별 그래프를 유지했다. 명칭이 비슷한 전형을 이어 붙인 신규 시계열은 만들지 않았다. 추가 대학의 공식 성적 비교는 산식과 통계 계약을 맞춰야 한다. 개인 비교는 합격 예측이나 지원 구간 분류에 쓰지 않는다.

[장기 보존 검토](longitudinal-learning-admissions-data-strategy.md) 결과 ① 실제 성적·시험·목표 원본은 기존 LAB 및 목표에 유지 ② 원본 revision과 회차를 반영한 입력 식별값, 공식 산식 revision·기준 시점 보존 ③ 사용자 확인 후 목표에만 파생값 연결 ④ 같은 입력의 중복 방지, 같은 산식·상태·만점의 최근 8개 유효 시점만 표시 ⑤ 가정·목표값·M9 연습은 이력에서 제외 ⑥ QA·계정 상태·본인 소유권 확인, 원본 삭제·목표 해제·탈퇴 정리 ⑦ 분석 이벤트에는 성적·대학·원문을 전송하지 않는다.

목표 등록 후 전형 조건을 확인해 연결하면 홈의 기존 university_news 카드에 최근 한 건, WEB 입시 LAB 홈에 해당 목표 한 건을 표시한다. 카드 ID·기본 숨김·설정 revision은 유지한다. 성적 변경은 재계산 대기로 표시하고 다음 조회 시 다시 계산한다. 목표 수정 시 기존 연결을 제거하고 다시 확인한다. 동일 입력이면 파생값을 재사용한다. 실패 시 최신 점수로 표시하지 않는다. 변경된 원본이 없으면 새 이력을 쓰지 않는다. **한계**로 미연결 목표, 별도 입력이 필요한 표준점수·백분위·탐구·출결 등은 자동 복원되지 않는다. 과거 학기 전체를 소급 생성하지 않으며 입력 이력이 쌓인 시점부터만 표시한다. 목표별 이력 삭제는 원래 성적과 목표를 지우지 않는다.

### Track D2 실행 근거

2026-12-24 KST, APP96 1.0.14(96), M9 m9-20261223.4, [APP·Backend 1fe5a11f](https://github.com/LC3808/legendstudy-app/commit/1fe5a11f686088e46becaf2de5838c6e2bf2cd12) · [WEB 594f799](https://github.com/LC3808/legendstudy-lab/commit/594f7990a090fd1bc1be6f196d71697a54e46d4f). 기존 71장과 구분한 신규 APP 15장·WEB 22장. Flutter 3.47.6 위젯 390×844 100%와 360×844 200%, 테스트용 한글 폰트 보완. WEB 격리 Chrome 390·1280×900 100%와 360×900 200%에서 가로 넘침 없음. [Wiki 표·대표 이미지 해시](assets/app96-d2-20261224/SHA256SUMS).

- PostgreSQL 17 공통 엔진 확장 검사 2027년 1,381건, 2028년 2,043건, 특성화 406건. 대표 부산대 79.2621·경상국립 948.55·홍익 인문 89.84/자연 86.21·충북 78·제주 840·KENTECH 380 등 공식 예시 및 경계 확인. 별도 RPC 검사 1,616건에 한국공학대 추가 분기 및 100경로 247개 비교 수치·방향 대조가 포함된다. 대학 온라인 계산기에 실제 성적을 제출한 검증은 NOT_TESTED.
- [합성 여정](https://github.com/LC3808/legendstudy-app/blob/1fe5a11f686088e46becaf2de5838c6e2bf2cd12/tool/track_d/journey.sql)은 격리 DB의 목표 저장, LAB 기록, 정량 환산·입결·가정·최저, 기존 오답 분석과 M9 맞춤 3문항 시작·열기·채점·해설 접근과 성장 결과를 확인했다. 연습 후에는 실제 성적과 환산 이력이 그대로였고, 내신 수정 및 새 시험 등록 후 638.4→677.6점, +39.2점과 최저 충족을 확인했다. 두 번째 합성 계정 접근 차단과 원본 삭제 정리를 확인하고 롤백했다. 외부 계약 일부는 합성 테이블이다. 실제 PDF 렌더링, 실계정, 기기 두 대의 동기화, 모든 화면을 잇는 단일 사용자 조작은 NOT_TESTED.
- [APP 직접 입력](assets/app96-d2-20261224/live-390.png) · [WEB 직접 입력](assets/app96-d2-20261224/d2-live-390.png). 별도 테스트 어댑터를 통해 동일한 격리 PostgreSQL RPC에 경희대 서울 간호학과 정시 기준을 입력했다. 영어 −0.35등급, 국어 +4.71백분위, 수학 −4.13백분위가 일치했다. 운영 인증 및 네트워크 검증과 구분한다.
- 그 외 화면은 격리 RPC 결과 재생이다. [APP 홈](assets/app96-d2-20261224/home-390.png) · [WEB 홈](assets/app96-d2-20261224/d2-home-390.png) · [APP 변화](assets/app96-d2-20261224/recent-390.png) · [WEB 변화](assets/app96-d2-20261224/d2-recent-1280.png) · [APP 교과 입결](assets/app96-d2-20261224/school-390.png) · [WEB 교과 입결](assets/app96-d2-20261224/d2-school-1280.png) · [부산대](assets/app96-d2-20261224/x27-pnu-std-business-390.png) · [충북대 APP](assets/app96-d2-20261224/p28-cb-0-0-390.png) · [충북대 WEB](assets/app96-d2-20261224/d2-cb-390.png) · [최저 APP](assets/app96-d2-20261224/p28-483-5-360.png) · [최저 WEB](assets/app96-d2-20261224/d2-min-360.png). Flutter 변경 위젯 14건, WEB 패널 9건, 대상 정적 검사 통과.

## Track D3 필수 대학 20261224

**PARTIAL · 2026-12-24 KST · 비공개 개발 후보**. [D2 기준](#track-d2-필수-대학-20261224)에서 [APP·Backend 12133f78](https://github.com/LC3808/legendstudy-app/commit/12133f78c8acc2a7cc002021ab8a4d42169a74d3)와 [WEB bf549ab](https://github.com/LC3808/legendstudy-lab/commit/bf549ab8ddee28eead536833da2c12f9987ffadf)으로 확장했다. [필수 대학 원칙](decisions.md#2026-12-24-track-d-필수-대학) · [설치 검증과 보류 조건](app-release-89-preparation-20261125.md#app96-track-d3-20261224). 운영 반영·공개 0건.

### 필수 범위와 분모

기존 [대학별 66행](assets/app96-d2-20261224/required.csv) · [규칙 및 근거 963행](assets/app96-d2-20261224/rules.csv) · [캠퍼스·학년도·전형 1,693행](assets/app96-d2-20261224/catalog.csv) · [지역별 모집단위 4,269행](assets/app96-d2-20261224/regional.csv) · [지표 78종](assets/app96-d2-20261224/metrics.csv)을 같은 위치에서 갱신했다. [D2 당시 표](https://github.com/LC3808/legendstudy-app/tree/b357c2e6/wiki/assets/app96-d2-20261224)는 해당 시점의 기록이다. [생성기](https://github.com/LC3808/legendstudy-app/blob/12133f78c8acc2a7cc002021ab8a4d42169a74d3/tool/track_d/coverage.py)는 비공개 기존 원자료가 있는 환경에서 `python3 -B tool/track_d/coverage.py <출력경로> --d3`로 실행한다.

대학은 UUID, 전형은 UUID·캠퍼스·학년도·시기·공시 전형명으로 구분한다. 한양대 서울·ERICA는 두 항목 한 대학이다. 부산교육대 ID와 과거 자료는 보존하고 2027 초등교육은 부산대 연제로 표시했다. 참조 행을 합계에 두 번 넣지 않았다. 필수 자료 또는 연결 근거는 64→65개교다. 공식 규칙을 직접 가진 대학은 58→64개교이며 FAQ 안내만 있는 DGIST를 빼면 63개교다. 두 비활성 대학의 4개 규칙은 목표 연결 대기다.

|기능|필수 D2 대학 / 규칙|필수 D3 대학 / 규칙|전체 D3 대학 / 규칙|
|---|---|---|---|
|전형 정보·판정·산출·비교|58 / 864|64 / 935|69 / 951|
|완전 환산|20 / 131|26 / 173|31 / 187|
|교과 완전|16 / 106|17 / 134|17 / 134|
|정시 수능 완전|8 / 25|14 / 39|19 / 53|
|부분 환산|25 / 140|26 / 155|28 / 157|
|수능 최저|53 / 696|53 / 721|53 / 721|
|기본 자격|31 / 338|37 / 390|40 / 397|
|시행계획 2028|57 / 619|62 / 627|62 / 627|

전체 63개교 880개에서 96개 규칙을 추가하고 이전 25개를 현행 조회에서 교체했다. 이전 revision과 이력은 유지한다. 완전은 해당 모집 범위의 공개 정량 요소를 필수값 입력 시 산출할 수 있다는 뜻이다. 면접·정성평가·별도 결격·학폭 감점 등 총전형 결과를 의미하지 않는다. 부분과 완전은 대학별로 겹친다. 필수 교과 부분 8개교 83개, 수능 부분 24개교 72개다.

[집계 코드](https://github.com/LC3808/legendstudy-app/blob/12133f78c8acc2a7cc002021ab8a4d42169a74d3/tool/track_d/coverage.py)의 필수 정량 대상 중 연결된 세부 규칙이 모두 완전한 전형은 40/220(18.2%)에서 **58/245(23.7%)**로 늘었다. 산출 규칙과 교과·수능 명시 전형, 기존 최소기준 전용 대상 일부까지 포함한 보수적 분모다. 입결 비교 전용과 정성평가만 확인된 전형은 제외했다. 전국 미수집 전형과 모든 모집단위를 포괄하는 비율은 산출할 수 없다. 대상·근거·기술 구현을 분리하며 미발표·미공개는 공식 확인이 있을 때만 쓴다. 접근 오류와 자료 공백은 근거 확보 필요로 둔다. 규칙 표에는 부산대 재표시 1행과 공백 확인 27행이 포함된다. 기존·후보 캠퍼스 ID 추가 매핑 표시가 854행에 남아 있다. 캠퍼스 이름별 규칙 조회와 특정 목표의 ID 연결 성공을 구분한다.

### 신규 자료와 산출 범위

- 2027 전체 250→300개. 확정 요강 198→241, 계획 12→0, 어디가 40→39, 요강안 15, FAQ 5개다. 제주대 계획 12개를 확정 기준으로 교체했다. 국민대의 기존 어디가 부분 1개를 요강 기준으로 교체하고 인문·자연 등 7개 정시 완전 규칙을 연결했다. 해당 모집군별 탐구 유형·수학 및 과탐 가산·영어 환산·한국사 감점을 구분한다. 다른 2027 변환표 미확보 전형은 부분 유지다.
- 거점 9개교 443개 중 완전 5개교 97개, 최저 9개교 411개, 기본 자격 8개교 196개다. 제주대 20개, 강원대 강릉·원주 8개 교과 완전을 추가했다. 제주대 공통·일반·진로, 강릉 이수단위 하한, 원주 교과별 상위 과목을 구분한다. 일반·지역인재와 의약·수의·간호 등 해당 모집단위의 최저와 자격을 별도 적용한다. 전북대는 요강안 15개만 적용해 이수단위 조건 확인 전 총점 보류다. 전남대 2027 원문 요청 오류로 확정 근거를 확보하지 못했다. 두 대학의 기존 2028 규칙은 유지했다.
- 과학기술원·이공 특성화 7개교 93→98개. [KAIST 요강](https://admission.kaist.ac.kr/wz/api/board/52/2223/download/0)과 GIST 이미지 본문에서 추천·이수·면접·복수지원 등 조건을 보완했다. KAIST·GIST·UNIST는 본인이 확인한 공식 과탐 변환값에 적용할 반영 요소와 가감점만 제공한다. 2027 공식 변환표가 없어 원점수 변환과 완전 총점은 보류했다. POSTECH·KENTECH·한국기술교육대 기존 범위 유지. [DGIST FAQ](https://www.dgist.ac.kr/bbs/BBSMSTR_000000000060/list.do)에서 확인한 복수지원 등 5개 전형 정보만 연결했다. 공지·첨부와 대체 출처 확인 후에도 2027 원문 표 판독과 2028 첨부 접근이 해결되지 않았다. 빈 응답·403을 우회하지 않았다. 정량·자격·일정 추정은 없다.
- 교육 특성화 중 공주·전주·광주·대구·진주교대 2027 정시 정량 산출 5개, 2028 전주·진주 2개를 추가했다. 대구는 과목별 전국 최고점이 필요하다. 2028 공주는 부분, 광주·대구는 배점·세부 산식 보완이 필요하다. 지역 자격과 면접은 정량 점수와 구분한다.
- 2028 시행계획 62개교 중 최저 또는 성적 변경 효과를 확인할 수 있는 범위는 58개교다. 5·9등급을 교차 변환하지 않는다. DGIST·청주교대·부산교육대 독립 ID에는 2028 직접 규칙이 없다. 부산대 통합 적용 범위를 재확인해야 한다.

### 동일 기준의 입결 비교

[비교 기준과 자료 검증](https://github.com/LC3808/legendstudy-app/blob/12133f78c8acc2a7cc002021ab8a4d42169a74d3/tool/track_d/d3_compare.py)에서 기존 공식 지표 53,357개를 재사용했다. **1→5개교, 100→485경로, 247→1,017지표**다. 경희대 환산점수 94개, 국어·수학 백분위 53·47개, 영어 등급 53개를 유지했다. 2025 건국대 KU자기추천 42경로와 한국외대 서울·글로벌 253경로는 국영수사과 단순평균, 중앙대 서울 명시 범위 68경로는 이수단위 가중평균을 사용한다. 9등급제 최종등록자 50·70% 컷 726개다. 이화여대 2026 정시 22경로 44개는 공식 기준의 국수탐 평균 백분위만 비교한다. 새 값은 해당 기준을 확인하고 입력했을 때만 비교한다. 현재 산식의 총점·모의 성적·다른 모집단위로 대체하지 않는다. 영역별 표준점수·한국사 등 정의가 부족한 항목은 추가 연결하지 않았다. 미공개 값은 유지하고 합격 확률은 생성하지 않는다.

### 성적 보충과 학습 이력

[보존 검토 7항목](longitudinal-learning-admissions-data-strategy.md)을 적용했다.

1. LAB 시험 제출과 학생의 보충 입력, 파생 결과 기록은 별개다. 시험 시점과 환산 기록 시점을 구분한다. 별도 보충값 정정 시각은 보관하지 않는다.
2. 목표·규칙별 최신 회차와 직접 기록 또는 자동채점 출처, 원천 버전 식별값과 산식 revision을 확인한다. 표준점수·백분위·탐구 등 허용 필드만 학생 확인 후 저장한다.
3. 보충값 정정은 현재값을 갱신하고 최신 결과를 무효화한다. 기존 파생 시계열을 남기되 과거 보충 원문은 보존하지 않아 전부 역산할 수 없다. 원천 변경·삭제 시 보충값을 정리하고 삭제·탈퇴는 기존 삭제 계약을 따른다.
4. APP·WEB에서 동일 인증 소유자와 자신의 목표·최신 회차만 허용한다. 동명이인이나 다른 시험은 합치지 않는다.
5. 목표 비교는 의사결정 보조다. 실제 지원·합격 기록과 학습 원장은 변경하지 않는다. 가정·목표값이나 M9 연습으로 실제 성적을 대체하지 않는다.
6. QA 허용 목록과 계정 상태를 확인하고 명시적으로 연결한 경우에만 저장한다. 직접 테이블 접근은 막고 연결 해제 시 해당 이력과 보충값을 정리한다. 분석 이벤트에는 성적을 넣지 않는다.
7. 다음 조회에서 충분한 입력만 재산출한다. 값이 부족하거나 회차가 바뀌면 과거 결과를 최신값에서 제외한다. 동일 조건의 파생 결과만 비교한다. 제주대 20개는 LAB v5가 공통·일반을 함께 보관하므로 APP·WEB에서 반영 과목을 직접 구분한다. 이번 계산에만 사용하며 홈 자동 계산은 차단했다.

### 실행과 검증 근거

- 2026-12-24 KST · APP96 1.0.14(96) · M9 m9-20261223.4 · 위 두 후보의 제품 소스. Flutter 3.47.6 위젯 390×844 100%, 360×844 200%, 테스트용 폰트 적용. 로컬 Chrome 390·1280×900 100%, 360×900 200%에서 가로 넘침 없음. 합성 계정과 시험 목록, 테스트 어댑터로 격리 PostgreSQL 17의 실제 환산·목표 RPC를 호출했다. [화면 16장과 CSV 해시](assets/app96-d2-20261224/SHA256SUMS). 실기기·실계정·실제 PDF는 NOT_TESTED.
- [변경 검사](https://github.com/LC3808/legendstudy-app/tree/12133f78c8acc2a7cc002021ab8a4d42169a74d3/tool/track_d)에서 지역·국민대 167건, 교육 100건, 특성화 59건의 공식 예시·독립 산식·경계 조건을 확인했다. 공통 RPC로 96개 신규 규칙 응답과 신규 비교 770지표, 잘못된 기준·모집단위·권한·오래된 입력 거절, 이력 중복 및 삭제 처리를 검사했다. Flutter 5건과 추가 과목 구분 1건, WEB 9건과 추가 과목 구분 1건 통과. 변경 영역 Dart 분석과 WEB 타입·린트 통과.
- [제주대 공식 산출 파일](https://ibsi.jejunu.ac.kr/10000048?bbs_seq=43336&mode=view)의 전과목 시트에서 합성 E8 등급 3·1·9에 대한 E2가 986.6·988.0·982.5점으로 DB와 일치했다. 공식 원본 SHA256 `97a9a45e0bbbdea38d2daf231d1ba5194f2836a0f437438b7a16c6b4fc6c6421`을 Git 밖에서 보관하고 메모리에서 계산했다. 전북대 988.95·989.65는 요강안의 예시 검증이다. 온라인 계산기·Excel 앱 직접 실행은 NOT_TESTED. 학생 데이터 외부 전송 없음.
- 건국대 KU자유전공학부 동일 기준 비교 [APP 360](assets/app96-d2-20261224/app-d3-grade-360.png) · [APP 390](assets/app96-d2-20261224/app-d3-grade-390.png) · [WEB 모바일](assets/app96-d2-20261224/web-d3-grade-390.png) · [WEB PC](assets/app96-d2-20261224/web-d3-grade-1280.png). 공주교대 2028 부분 [APP](assets/app96-d2-20261224/app-d3-partial.png) · [WEB](assets/app96-d2-20261224/web-d3-partial-390.png). [진주교대 2028 계획 200%](assets/app96-d2-20261224/web-d3-plan-360.png).
- 진주교대 2027 목표에서 국어 90·수학 80·영어 2등급·탐구 81/84를 반영해 [APP](assets/app96-d2-20261224/app-d3-exam-90.png)와 [WEB 모바일](assets/app96-d2-20261224/web-d3-exam-390.png)·[PC](assets/app96-d2-20261224/web-d3-exam-1280.png)에서 699/800점을 확인했다. [개선 효과](assets/app96-d2-20261224/app-d3-improve.png) → 보충값 저장 → [영어 오답·맞춤 학습](assets/app96-d2-20261224/app-d3-learning.png) → 복귀 후 [국어 95로 정정](assets/app96-d2-20261224/app-d3-exam-95.png) → [홈 709](assets/app96-d2-20261224/app-d3-home.png). 같은 합성 계정에서 WEB이 709를 읽고 [국어 92로 수정하여 703 저장](assets/app96-d2-20261224/web-d3-synced-390.png) → [APP 홈 703 및 −6](assets/app96-d2-20261224/app-d3-return.png)을 확인했다. DB 이력은 699·709·703 세 건이다.
- 대표 화면 연속 조작은 위 범위만 확인했다. M9 분석 응답은 격리 결과 재생이다. 목표 최초 생성부터 내신 LAB·새 시험 원장 등록·M9 세트 완주를 한 번에 조작하는 여정은 미검증이다. D2의 638.4→677.6 근거를 보존했다. 다음 확인 대상은 전남·전북 확정 자료, DGIST 원문, 2027 변환표, 비교 기준 및 캠퍼스 매핑, 승인 후 실제 계정 동기화다.

## Track D4 필수 대학 20261224

2026-12-24 KST · APP96 1.0.14(96) · m9-20261223.4 · **PARTIAL**. [정책](decisions.md#2026-12-24-track-d-필수-대학) · [설치·출시 검사](app-release-89-preparation-20261125.md#app96-track-d4-20261224). 두 저장소의 `codex/app96-admissions-d`에만 반영했다. 운영 설치·공개·실계정 검증은 하지 않았다.

[APP·Backend 3fad3853](https://github.com/LC3808/legendstudy-app/tree/3fad38539429092dc4ce1edb26b9a545b63082cf) · [WEB f0092e1](https://github.com/LC3808/legendstudy-lab/tree/f0092e13d2c047913fcd52dd3f115fc729358900) · [공통 엔진과 검증 코드](https://github.com/LC3808/legendstudy-app/tree/3fad38539429092dc4ce1edb26b9a545b63082cf/tool/track_d) · [D3 당시 표](https://github.com/LC3808/legendstudy-app/tree/fecca4b50bd575886f3125587b70eada0ccfd10e/wiki/assets/app96-d2-20261224)

### 필수 대학 현황과 집계

[필수 66항목](assets/app96-d2-20261224/required.csv) · [산식·전형·공식 자료 1,129행](assets/app96-d2-20261224/rules.csv) · [캠퍼스 검토 854행](assets/app96-d2-20261224/campus-audit.csv) · [대학·시기·전형 1,693행](assets/app96-d2-20261224/catalog.csv) · [지역 모집단위 4,269행](assets/app96-d2-20261224/regional.csv) · [공식 지표 78종](assets/app96-d2-20261224/metrics.csv) · [해시](assets/app96-d2-20261224/SHA256SUMS)

대학 UUID 65개 모두 추적한다. 한양대 서울·ERICA는 각각 표시하고 대학은 한 번 센다. 부산교육대는 기존 기록을 유지하고 2027·2028 부산대 연제 11행을 참조한다. 순수 규칙 보유 UUID는 64개다. 이 중 DGIST는 경남교육청 분석에 근거하므로 대학 확정 자료와 구분한다. 전체 표시 행에서 부산교육대 참조 11행과 규칙 외 자료 안내 24행을 제외하면 필수 규칙 1,094개다. 비활성 대학도 후보 집계에 포함한다.

|연결 기능|필수 D3 대학 / 규칙|필수 현재 대학 / 규칙|전체 현재 대학 / 규칙|
|---|---|---|---|
|산식·기준·안내·비교|64 / 935|64 / 1,094|69 / 1,110|
|공개 정량 요소 완전 환산|26 / 173|29 / 291|34 / 305|
|교과 완전|17 / 134|20 / 248|20 / 248|
|정시 수능 완전|14 / 39|14 / 43|19 / 57|
|부분 환산|26 / 155|29 / 145|31 / 147|
|최저|53 / 721|53 / 792|53 / 792|
|기본 자격|37 / 390|39 / 501|42 / 508|
|2028 시행계획|62 / 627|63 / 689|63 / 689|

전체 951개에서 신규 revision 207개를 연결하고 이전 48개를 현행 조회에서 교체했다. 과거 규칙은 유지한다. 완전 환산은 해당 조건의 공개 정량 요소에 한정하며 면접·정성평가와 대학 최종 선발 결과까지 산출하지 않는다. 필수 부분은 교과 7개교 65개, 수능 27개교 80개로 대학 간 중복이 있다.

- 대학 UUID·캠퍼스·학년도·시기·공시 전형명이 같은 묶음 중 모든 세부 규칙이 완전한 전형은 **58/245 → 83/270**이다. 분모에는 교과·수능 명시 또는 기존 최소 기준 전용 일부도 포함한다. 모집단위 전체를 확보했다는 뜻은 아니다. 정성 전용과 입결 비교 전용은 제외한다.
- 잔여 187전형 중 부분 산출만 60, 총점 연결 전 120, 세부 범위별 상태 혼재 7이다. 학년도별로 2027년 38, 2028년 149다. 근거와 개발이 모두 필요한 범위를 포함한다. 공개 산식까지 전부 확보한 뒤 구현만 남은 전형 수는 미확정이며 0으로 처리하지 않는다.
- 필수 2027년 327개 중 확정 요강 33개교 265개, 어디가 39개, 전북대 요강안 15개, DGIST 계획안 분석 8개다. 전체 확정 요강은 241→281개. 2028년은 **시행계획**이며 완전 56개, 부분 90개, 최저 582개, 자격 207개다. 충북대 25개 모집 범위의 5·9등급 산식은 각각 세고 전형은 중복하지 않는다.
- 지역 거점 9개교 546개 중 완전 215개, 최저 482개, 기본 자격 278개다. 과학기술원·이공 특성화 7개교 101개 중 완전 9개, 부분 21개다. 교육 특성화는 연제 참조 포함 81개 중 완전 23개, 부분 7개다. 지역인재 자격은 학교·거주 등 조건별 응답을 요구하고 추정하지 않는다.

### 신규 공식 근거와 검증 한계

1. [전남대 확정 요강](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000257031&fileSn=1) 12–15·22–25·48–50·59–60쪽. 15개 모집단위 33개 조합 445명, 일반 170·지역인재 266·지역균형 9명이다. 광주 31개와 여수 2개를 구분했다. 석차·진로 상위 3개와 비교내신·미인정 출결을 반영한다. 진로 예시 222.521→14.83을 대조했다. 출결 비교내신 예시와 식이 일치하지 않아 출결란이 없는 지원자 등은 제외한다. 학폭 감점 전 기준이다.
2. 충북대 2027 교과 19개, 2028 계획 25개씩 두 등급제, 충남대 2027 교과 12개를 연결했다. 석차가 없는 충북대 5등급제 과목은 분포 환산까지만 허용한다. 합산 근거가 없으면 총점을 내지 않는다. 충남대 기타 교과는 직접 반영 대상을 확인해야 하며 홈 자동 합산을 제한한다. 전북대 재확인 자료는 기존 안과 동일해 확정으로 올리지 않았다.
3. [부산대 연제](https://enter.bnue.ac.kr/board/detail/helper01/44432?pageIndex=1&searchCategory=title) 2028 계획 10개 중 정시 4개 완전, [청주교대](https://www.cje.ac.kr/attach/cms/board/2026/04/3280594FDCE244B6A92286D7D757CE42.pdf) 11개 중 4개 부분, [대구교대](https://webbook.dnue.ac.kr/view/b2a9d8dd-5558-4eb8-813e-7f04c6e0a11e) 10개 중 영어·출결 2개 부분이다. 대구교대 해시는 웹북 4개 렌더링의 순차 결합 기준이다. [경남교육청](https://jinhak.gne.go.kr/fileupload/univ2027.pdf) 181·184쪽 기반 DGIST 2027년 8개 중 정시 2개 부분. 대학 확정본·과탐 변환표 및 2028 원문은 추가 확보 대상이다.
4. 공식 표와 산식 기반 독립 계산·경계 사례로 지역 1,406건, 교육·특성화 301건을 PG17에서 대조했다. 기존 제주대 공식 계산 파일과 전북대 안 예시 검증은 유지했다. 신규 온라인 계산기 직접 대조는 NOT_TESTED. 문서별 일자 미확인 값은 공란으로 두며 PDF 생성일로 대신하지 않는다. 원문은 Git 밖에 보관한다.

### 비교와 캠퍼스 검토

- 공식 입결 53,357개 중 수치 50,322개, 미공개 등 3,035개를 유지했다. 비교는 **5→15개교, 485→2,121경로, 1,017→4,240지표**다. 신규 1,636경로 3,223지표를 원자료 및 RPC에서 대조했다. 1,475경로의 50·70% 컷 2,950개는 해당 연도·캠퍼스·전형·모집단위·만점이 같은 본인 공식 환산점수를 확인한 경우만 허용한다. 나머지는 112경로 224개 등급 컷과 동국대 49개 평균이다. 모의값·다른 기준·미공개·가정값을 사용하지 않는다.
- 부산대 양산·밀양·부산 및 경북대 대구·상주는 [부산대 자료](https://go.pusan.ac.kr/down/mojib/RF%280%29_260611154120.pdf) 16–18쪽과 [경북대 자료](https://en.knu.ac.kr/download/gra_guide_kr2024-2.pdf) 12쪽 등을 위치 확인에만 썼다. 모집단위·연도·출처가 모호한 비교는 제외했다.
- D3 검토 854행은 부산교육대 참조 포함 고유 853개다. **근거 추가 612, 대조 목록에 ID 없음 226, 통합 관련 16**. 같은 대학·학년도·시기·전형명이 있는 69행은 대조 자료의 캠퍼스가 모두 비어 있어 연결을 유보했다. 854개 모두 오류라는 뜻이 아니다. 기존 연세대 서울·미래, 단국대 죽전·천안, 중앙대 서울, 건국대 GLOCAL 6개 ID와 경희대 서울·국제 후보 2개를 대조했다. 고려대 서울·세종, 한양대 서울·ERICA, 외대 서울·글로벌, 홍익대 서울·세종, 상명대 서울·천안, 강원대 통합 및 부산대 연제 등은 명칭만으로 ID를 발급하지 않았다.
- 필수 고유 규칙 중 944개는 독립 계산·조회 가능하나 캠퍼스 지정 연결에 제한이 있다. 78개는 실제 목표 ID별로 검사하고 68개는 동일 기준 직접 선택, 4개는 목표 활성화 대기다. 구체적인 단위·캠퍼스·전형을 지정했을 때 근거가 맞지 않으면 연결을 차단한다. 단위가 없는 대학 단위 목표에서는 사용자가 적용 범위를 확인한다. 집계 대조는 개별 학생 목표 전수 검증을 대신하지 않는다.
- 재생성 시 `python3 -B tool/track_d/coverage.py 출력경로 --d4 메타데이터경로`를 쓴다. 입력은 기존 Track C 비공개 패키지 및 필수 대학의 캠퍼스 목록 `campdata.json`과 활성 단위·전형 집계 `tracks.json`이다. 각각 id·university_id·name, uid·year·campus·phase·track별 units·tracks 수다. 명부와 기존 ID가 다르면 재검토한다. 학생 자료를 넣지 않는다.

### 공통 성적과 보존 검토

[장기 보존 검토](longitudinal-learning-admissions-data-strategy.md)의 일곱 질문에 따른 결정이다.

1. LAB 원천 성적, 보충값 확인·정정, 목표별 환산 결과와 기록 시각을 구분한다. 자동채점과 수기 기록은 같은 시험 ID여도 별개다.
2. 목표·시험·입력 revision과 산식 revision을 사용한다. 과거 보충값 원문은 전부 복원할 수 없다. 기존 성적·공식 기준을 별도로 보존한다.
3. 별도 동의가 있는 보충값만 같은 시험의 참여 목표에 갱신한다. 현재값과 파생 이력을 분리하고 출처 수정·삭제, 목표 변경·해제, 탈퇴에는 기존 무효화·삭제 계약을 따른다. 이전 적용 규칙이 교체되면 과거 결과를 최신으로 표시하지 않는다.
4. auth.uid()와 QA 허용·잠금 검사를 거친 본인 기록만 사용한다. 동일 수험 연도·원천·시험·버전 및 과목 입력 정의가 모두 같은 국어·수학·탐구 1·2의 표준점수 또는 백분위만 재사용한다. 원천 등급은 직접 덮어쓸 수 없다.
5. 목표 환산은 의사결정 보조다. 가정·목표 시나리오와 M9 연습은 실제 성적·지원·결과로 쓰지 않는다. 대학별 선택 조건·변환점수와 가산점도 공유하지 않는다.
6. 학생이 성적표 일치와 공통 사용에 각각 동의한다. 기존 보충 기록에 소유자별 동의 행만 연결하고 학생 공통 원장을 새로 만들지 않았다. 동시 편집으로 이전값이 바뀌면 재선택해야 한다. 원천 삭제·탈퇴 시 동의도 삭제한다. 성적과 식별자를 계측에 추가하지 않았다.
7. 홈은 기존 university_news 설정과 지연 계산을 유지한다. 동일 입력 재조회 시 파생 이력을 늘리지 않는다. 같은 산식·만점·상태의 변화만 연결하고 원천 누락·새 시험·불일치 시 재계산을 대기한다.

### 화면과 종단 검증

2026-12-24 KST · APP96 1.0.14(96) · m9-20261223.4. 화면 실행 소스 [APP 2def4591](https://github.com/LC3808/legendstudy-app/commit/2def4591d2215db18d73719c4d1d216d106eef8e) / [WEB 43264cc](https://github.com/LC3808/legendstudy-lab/commit/43264cc48c7fb6c6afcc6e124b7bb72bdcc83415). 후속 3fad3853 / f0092e1은 빌드 설정 검사 및 격리 테스트만 변경했고 실행 코드·데이터·SQL 차이가 없음을 대조했다. Flutter 3.47.6 위젯 390×844 100%, 360×844 200%와 테스트 글꼴, 로컬 Chrome 390·1280×900 100% 및 360×900 CSS 200%다. 합성 소유자와 외부 목록·로그인 대역, 로컬 PG17의 실제 계산·이력 RPC를 사용했다. 기기·운영 연결 증거로 사용하지 않는다.

- 부산대 양산 2025 간호학과 학생부교과 지역인재. 같은 기준으로 확인한 79/80점과 등록자 50% 컷 78.8, 70% 컷 78.58의 차이 +0.20·+0.42점이 일치했다. [APP 360](assets/app96-d2-20261224/app-d4-grade-360.png) · [APP 390](assets/app96-d2-20261224/app-d4-grade-390.png) · [WEB 360](assets/app96-d2-20261224/web-d4-grade-360.png) · [WEB 390](assets/app96-d2-20261224/web-d4-grade-390.png) · [WEB 1280](assets/app96-d2-20261224/web-d4-grade-1280.png)
- [진주교대 699/800](assets/app96-d2-20261224/app-d4-exam-90.png) → [과목별 개선](assets/app96-d2-20261224/app-d4-improve.png) → [수능 LAB·유형 분석](assets/app96-d2-20261224/app-d4-learning.png) → [첫 홈](assets/app96-d2-20261224/app-d4-home.png). [WEB 전주교대](assets/app96-d2-20261224/web-d4-synced-390.png)에서 동일 회차 4개 값을 다시 입력하지 않고 국어 백분위만 90→92로 정정했다. 775.13/900점과 [APP 홈 진주교대 703/800점](assets/app96-d2-20261224/app-d4-return.png)을 확인했다. 서로 다른 학교의 점수끼리 변화량을 계산하지 않았다.
- [격리 여정](https://github.com/LC3808/legendstudy-app/blob/3fad38539429092dc4ce1edb26b9a545b63082cf/tool/track_d/d4_fixture.py)에서 Track C 목표 저장 함수와 합성 성적 원장, 경희대 서울 국어국문학과 단위와 합성 전형 연결, 가정 +39.2점·입결 지표 2개, 영어 M9 3문항 채점·해설, 새 성적·최저 충족 및 최근 결과 638.4→677.6을 확인했다. 이 흐름은 SQL로 실행했다.
- 별도 WEB TopicPractice를 390×900에서 실행했다. 농업 기초 기술 오답에서 실제 M9.4 3문항 세트를 시작했다. 로컬 자료 전달 대역은 격리 app96_m9_pdf_allowed 확인 후 Git 밖 원문을 전달했다. 제품 뷰어에서 SHA256과 실제 PDF 렌더링, 첫 답안 제출 후 페이지 재시작과 1/3 이어 풀기, 공통 해설 보호, 세트 완료, 학습 분석 복귀를 확인했다. 합성 1번 답안 3건은 모두 오답으로 채점됐고 추가 연습 0/3과 기존 분석 1/2가 분리됐다. open 3·submit 3·solution 2를 확인했다. 첨부 화면에는 원문이 없다. 운영 PDF 전달·실제 사용자 세션·APP 기기 PDF는 미검증이다.
- [계정·입결 검사](https://github.com/LC3808/legendstudy-app/blob/3fad38539429092dc4ce1edb26b9a545b63082cf/tool/track_d/d4_cases.sql)와 별도 철회 복제본에서 잠금, 비허용 사용자, 다른 QA 사용자, 원천 삭제, 탈퇴, 이전 회차, 동시 수정, 잘못된 캠퍼스·연도·전형을 확인했다. APP 변경 영역 분석 및 대상 테스트 6건, WEB 타입·린트와 10건을 확인했다. 전체 사용자 여정을 한 계정의 두 실제 기기에서 처음부터 끝까지 조작한 결과는 NOT_TESTED다.

### 자체 평가와 독립 리뷰 범위

- 잘못된 캠퍼스·연도·전형의 조회 및 목표 연결 위험, 원천 등급 덮어쓰기, 자동·수기 회차 혼합, 오래된 보충값 재저장, 석차 보유 진로선택 누락과 5등급 무석차 과목 누락을 수정했다. 80점 완전 산출 이후 무석차 융합선택 과목을 추가했을 때 이전 총점이 표시되지 않았다. APP·WEB 설정에서 입시 플래그 누락도 차단했다.
- 현재 확인한 변경 범위에서 미해결 P0는 발견하지 못했다. 전수 검증은 아니다. P1은 187전형의 근거·미구현 요소 분리, 캠퍼스 및 모집단위별 ID 연결, 목표→원장 등록→학습→홈 양쪽 화면의 단일 연속 검증이다. 남은 P2는 과목별 입력 문구와 빈 상태·장문 표시, 추가 자료 확대다. 2027년 잔여는 수시 10개(전북대 6개 포함)와 정시 28개다. 수시 교과 및 정시 영역별 변환표·모집단위 가산점을 먼저 보완한다. 단위별 캠퍼스 ID 대조를 이어간다. 기존 계산 파일과 확정 요강안은 다시 받지 않는다. 기존 GA 이벤트의 실제 수신과 재방문·구독 가치는 운영 관측 전 미확정이다.
- 대학 공식 변환표, 전북대 확정본, DGIST 공시 및 광주교대 2028 세부 기준은 보완 대상이다. 접근 실패와 미발표를 혼동하지 않는다. 기존 APP95, Track A·B·C 및 내신 v5를 유지한다. 초기 무료·related_allowed와 논술·결제 원장을 보존한다. 일반 전환, 셀티·예측, 학교별 기출·AI 공개, 신규 Worker와 유료 호출은 실행하지 않았다. 개발 종료 및 출시 완료 판정은 보류한다.

## Track D5 필수 대학 20261224

2026-12-24 KST · PARTIAL · APP96 1.0.14(96) · M9 m9-20261223.4 · d-20261224.5. [APP·Backend e19c315d](https://github.com/LC3808/legendstudy-app/tree/e19c315d731c3379f2c7e85e15a11b6afbeb0d82) · [WEB fbe0195](https://github.com/LC3808/legendstudy-lab/tree/fbe01959862d22a31a322184d65b0832f50a6193) · [격리 설치와 철회](app-release-89-preparation-20261125.md#app96-track-d5-20261224). D4 기준을 보존했다. 운영 설치·실계정·일반 공개·제출은 보류했다.

### 필수 대학과 목표

[대학별 현황](assets/app96-d5-20261224/required.csv) · [캠퍼스·학년도·전형·범위·기능·원문 위치](assets/app96-d5-20261224/rules.csv) · [기존 944건 대조](assets/app96-d5-20261224/restricted.csv) · [기존 854행 대조](assets/app96-d5-20261224/campus-audit.csv). 두 집단은 중첩된다. 대학 공통 전형은 대학과 학년도만으로 먼저 볼 수 있다. 아래 실적은 대학명만 지정한 검색을 제외했다.

| D4 기준 | 상세 목표 조회 성공 | 캠퍼스 ID | 기존 단위·전형 ID | 공시 학과명 | 상세 목표 중 완전 규칙 |
|---|---:|---:|---:|---:|---:|
| 연결 제한 944 | 853 | 299 | 71 | 739 | 410 |
| 종전 대조 854 | 749 | 254 | 71 | 645 | 335 |
| 그중 근거 추가 612 | 532 | 37 | 59 | 532 | 242 |
| 그중 대조 목록 ID 부재 226 | 201 | 201 | 12 | 101 | 79 |
| 그중 통합 16 | 16 | 16 | 0 | 12 | 14 |
| D5 필수 규칙 전체 1,206 | 1,034 | 406 | 96 | 884 | 531 |

- [격리 목표 검사](https://github.com/LC3808/legendstudy-app/blob/e19c315d731c3379f2c7e85e15a11b6afbeb0d82/tool/track_d/d5_paths.sql)에서 합성 QA 하나의 목표를 저장·수정한 468개 revision마다 인증 역할로 조회했다. 규칙별·방식별 대표 1건을 확인했다. 944건 중 299건만 물리 캠퍼스 지정이 가능하다. 나머지 645건은 기존 단위·전형 ID와 학과명 양쪽 59, 학과명만 495, 상세 미연결 91이다. 캠퍼스 지정 중 12건은 세 방식 모두 가능하다. 학과명은 직접 입력 필드에 담으며 실제 전형 ID를 발급하지 않는다. 모든 학과·경로 조합의 실기기 검증은 남아 있다.
- 854행은 기존 통합 참조를 유지한다. 근거 추가 80행과 ID 부족 25행은 상세 미연결이다. 학교 공통 공시 구분인 본교·제2·제3캠퍼스를 물리 주소로 바꾸지 않았다. 강원대 강릉 치의예과는 [강릉 시행계획](https://admission.kangwon.ac.kr/admission/bbs/1147/detail.do?pageIndex=5&pageItm=10&pstSn=2155&searchGbn=0&searchOrderSort=0) 23~25·29·34·36쪽을 근거로 춘천과 분리했다. 경기대 수원·서울, 상명대 천안, 홍익대 서울·세종은 2028 계획의 해당 범위만 지정했다.
- 충북대 2028의 졸업 연도·등급제 접미어와 경북대 모집단위 표기를 분리했다. 충북대 단과대 예시는 전형별 양수 정원과 대조했다. 춘천교대는 2027 요강 18쪽의 단일 학과 근거를 적용했다. 한국공학대 2028 교과우수자는 계획 4~6·14쪽과 기존 정원을 대조한 게임공학·인공지능·기계공학·신소재공학·생명화학공학 5개 학과를 연결했다. 상위 4과목 처리와 최종 배점은 별도다.
- 65 UUID, 66개 표시 행을 유지했다. 한양대 서울·ERICA를 별도 표시하고 부산교육대는 종전 UUID를 보존하며 부산대 연제 11개 규칙으로 참조한다. 규칙 보유 64 UUID 중 62 UUID가 상세 목표로 조회됐다. 표시 기준 63행이고 23행은 물리 캠퍼스도 지정할 수 있다. 서울여대와 한국항공대는 기존 비활성 ID를 보존했다. DGIST 대구는 경남교육청이 정리한 계획안 범위의 자격 안내이며 대학 확정본 확인이 남았다.
- 4,903개 내부 연결 후보 중 C0 단위·전형 ID와 실제 대조한 631개 연결에 대해 캠퍼스·전형·연도·직접입력 충돌을 거부했다. 전형·모집단위·활성 상태와 출처 해시가 맞아야 한다. 이 검사는 631개 목표를 별도로 저장했다는 의미가 없다. 다른 Track C 추가 후보의 ID가 존재한다고 가정하지 않았다.

### 정량 전형

[187개 전형별 사유와 변화](assets/app96-d5-20261224/quantitative.csv). 대학 UUID·종전 캠퍼스 구분·연도·시기·전형으로 D4 분모를 고정하고 해당 정량 규칙이 모두 완전한 전형만 셌다. 완전은 명시한 대상·단계의 정량산식 기준이다. 정성평가, 학폭 등 별도 감점, 미공시 변환표나 최종 선발을 추정하지 않는다.

| 분류 | D4 미완료 | 이 중 총점 미연결 | D5 완전 전환 | 남은 전형 |
|---|---:|---:|---:|---:|
| A 산식 확보 후 구현 | 4 | 3 | 1 | 3 |
| B 공식 자료 구조화 | 119 | 98 | 48 | 71 |
| C 기존 엔진 연결 | 10 | 0 | 5 | 5 |
| D 세부 산출표 등 | 46 | 11 | 7 | 39 |
| E 캠퍼스 등 연결 | 7 | 7 | 4 | 3 |
| F 발표 예정 명시 | 1 | 1 | 0 | 1 |
| G 미공개 확인 | 0 | 0 | 0 | 0 |

주원인은 확보 자료·산식과 전형별 규칙을 바탕으로 분류했다. B·D에는 추가 구조화나 대조가 필요한 건이 포함된다. 미발표로 일괄 분류하지 않는다. 기존 완전 83건은 그대로다. 총점 미연결 120건 중 52건 완전, 8건 부분, 60건 미연결이다. 부분 60건 중 12건, 혼재 7건 중 1건이 완전으로 전환됐다.

| 기준 | 완전 전후 | 부분 | 혼재 | 총점 미연결 |
|---|---:|---:|---:|---:|
| 기존 270 | 83 → 148 | 56 | 6 | 60 |
| 2027 기존 106 | 68 → 74 | 26 | 4 | 2 |
| 2028 기존 162 | 13 → 72 | 30 | 2 | 58 |
| 2025·26 기존 2 | 2 → 2 | 0 | 0 | 0 |
| 2028 신규 3 포함 전체 273 | 151 | 56 | 6 | 60 |

필수 규칙 1,094→1,206개 중 완전 584개, 부분 124개, 비교 전용 73개, 정성 전형 33개, 정량 여부 추가 확인 287개, 산식 등 추가 근거 필요 105개다. 최저 896개와 조건 759개는 중첩되며 자격 확인 질문도 포함한다. 2027은 각각 200·285개, 2028은 686·464개다.

- 2027 [고려대 서울 정시 계산기](https://oku.korea.ac.kr/oku/cms/FR_BBS_CON/BoardView.do?BBS_SEQ=1829&BOARD_SEQ=5&CONTENTS_NO=4&MENU_ID=750&SEARCH_SEQ=3&SITE_NO=2&pageNo=1&pagePerCnt=10)와 탐구표로 6전형을 연결했다. 서울대는 지원자 집단 최고·최저점, 전북대는 확정 요강 및 평균 이수단위 대조가 필요하다.
- 2028은 시행계획으로 표시한다. 전남·전북과 광주교대의 계획안은 확정 요강으로 올리지 않는다. 강원·전북·전남·제주·경북·경상국립·가톨릭·충남의 교과 반영 조건을 분리했다. 서강대 계획 28쪽 예시 교과 706.66 + 79.47점에 합성 출결 100점을 더해 886.13점, 지각 조건 변경 시 884.13점을 확인했다. 경기대는 2028 졸업예정자에 한정한다. 서경대는 100점 기준 부분값만 제공한다.
- 광주교대 계획안 정시 수능 4전형 중 3개는 신규다. 수능 1,000점과 해당 가산 규칙까지 산출하며 출결을 합한 선발 총점은 제공하지 않는다. UNIST 2028에 없는 반도체 범위를 제외했다. 기초자료가 있는 조건·배점과 별개로 DGIST 확정본, 과학기술원별 탐구표, 서강대 발표 예정 변환표, 교대별 합산·반올림 세칙이 필요하다. 5·9등급제 간 변환은 없다.

### 공식 입결과 성적 입력

[비교 방식·근거](assets/app96-d5-20261224/comparison.csv) · [조회용 경희대 지표 대조](assets/app96-d5-20261224/projection.csv). 15개교 유지, 2,121→2,307경로, 4,240→4,612지표다. 한국외대 2024 자료에서 186경로 372지표를 보탰다. 과거 공식 규칙 43개 중 38개를 교체하고 5개를 추가했다.

- **A/B** 10개교 1,277경로 2,505지표가 해당 연도 9등급제 내신과 직접 연결된다. 기존 공식 환산점수 필요 지표 1,134개, 기존 교과 지표 999개, 신규 372개다. A는 이미 성적이 충분한 경우, B는 누락 과목·학기 등을 내신 LAB에서 채우고 다시 불러오는 경우다. 학생별 입력 상태에 따라 달라져 중복 집계하지 않는다. 528개는 계열 확인도 필요하다. 대학·캠퍼스·전형·모집단위·연도·만점·최종등록자 기준을 유지했다.
- **C** 기존 1,475경로 2,950지표 중 908경로 1,816지표가 동일한 대학 공식 환산값을 직접 입력해야 한다. 2023 과거 산식, 경북대 2024 표 불일치, 고려·인하대 소인수 과목 처리, 숭실대 가중치, 외대 2025 상위 과목 기준 등 별도 대조가 남았다. 이외 기존 경희대 교과 산식 94개와 동일 기준 성적표·평균을 쓰는 197개는 위 전환 실적에 포함하지 않았다.
- **D** Track C 경희대 조회 후보 254경로에서 경로 ID·지표·수치가 일치한 247개 비교, 조회 전용 수치 1,929개, 미공개 등 24개를 분리했다. 모집인원·경쟁률 등도 포함한다. 전체 자료 53,357칸 중 수치 50,322개와 비수치 3,035개는 보존 범위다. 조회 계약 밖의 보관 자료를 화면 제공으로 집계하지 않았다. 합격 확률·예측 OFF.

### 격리 여정과 자체 평가

[화면·현황표 해시](assets/app96-d5-20261224/SHA256SUMS). 12/24 macOS, Flutter 위젯 390×844, Chrome 390×900, 기본 글자 크기, 합성 계정 하나. 인증과 목표·성적 목록은 로컬 대역과 합성 원장 스냅샷이다. 계산·홈 조회에는 PostgreSQL 17의 실제 인증 역할 RPC를 사용했다. 입시 화면에 PDF를 포함하지 않았다.

1. [목표와 성적 원장 준비](https://github.com/LC3808/legendstudy-app/blob/e19c315d731c3379f2c7e85e15a11b6afbeb0d82/tool/track_d/d5_journey.sql)에서 내신·모의 성적을 합성 원장에 넣고 목표 저장 RPC로 강원대 강릉 치의예과를 등록했다. [APP](assets/app96-d5-20261224/app-d5-campus.png) · [WEB](assets/app96-d5-20261224/web-d5-campus.png). 춘천·다른 학과 배제를 확인했다. 수능 862→897점 가정과 최저 충족·미충족은 SQL로 확인했다. 실제 성적 기록은 가정으로 바꾸지 않았다.
2. [입학 연도 제한](assets/app96-d5-20261224/app-d5-cohort.png) · [APP 비교](assets/app96-d5-20261224/app-d5-auto.png) · [WEB 비교](assets/app96-d5-20261224/web-d5-auto.png). 부산대 양산 2025 교과 지역인재 간호학과를 별도로 선택했다. 2025년 고교 입학 자료를 거부하고 2022년 입학 5학기 내신으로 79.2/80점, 50% 컷 78.8점, 70% 컷 78.58점과의 차이 +0.4·+0.62점을 두 화면에서 확인했다. 과거 입결 선택은 강릉 목표의 개인 비교 사례에 포함하지 않았다.
3. 동일 합성 계정의 별도 WEB M9.4 실행에서 농업 기초 기술 3문항 세트를 열었다. 격리 RPC 권한 확인과 로컬 전달, 실제 PDF 1,122×1,587 캔버스·풀이·해설을 확인했다. 1문항 후 재진입하여 이어 풀고 의도한 오답 3개와 분석 복귀를 확인했다. 이 구간은 D5 중간본에서 실행했고 이후 변경은 입시 범위에 한했다. 원문과 캡처를 배포하지 않는다.
4. [새 시험과 내신 수정](https://github.com/LC3808/legendstudy-app/blob/e19c315d731c3379f2c7e85e15a11b6afbeb0d82/tool/track_d/d5_return.sql) 후 추적한 강릉 교과 규칙은 973→1,003점이었다. [APP 홈 카드](assets/app96-d5-20261224/app-d5-home.png) · [WEB 나의 입시](assets/app96-d5-20261224/web-d5-home.png) · [WEB 입시 홈](assets/app96-d5-20261224/web-d5-return.png). 실제 재산출 이력 2건과 +30점을 확인했다. 모의고사 필수 영역이 부족해 자동 최저는 미확인이다. 연습 결과를 시험 성적에 산입하지 않았다.
5. 목표·홈은 APP df84949e와 WEB 9dbcafc에서 최종 D5 SQL로 실행했다. 입학 연도 수정 후 자동 비교와 잘못된 연도에서 복귀는 APP 69e256e8와 WEB 9458837에서 재검증했다. APP 입시 테스트 7개, WEB 11개, Dart analyze, TypeScript와 변경 파일 ESLint 통과. Flutter 분석 래퍼가 중단되어 동일 SDK의 Dart 분석기로 직접 검사했다. 로그인·원장 작성 UI부터 M9까지 한 번에 탐색하는 통합 여정, APP 실물 PDF, Android·iOS 실기기와 운영 회귀는 NOT_TESTED. 실계정 HOLD.

6. 추가 교차 검증은 최종 APP e19c315d와 WEB fbe0195에서 실행했다. 같은 D5 복제본에서 기존 강릉 치의예과 목표를 유지한 채 [APP 목표 추가](assets/app96-d5-20261224/app-d5-save.png)로 춘천 간호학과를 저장했다. WEB에서 읽어 가정교육과로 편집하고 [WEB 새로고침](assets/app96-d5-20261224/web-d5-reload.png)과 [APP 재열기](assets/app96-d5-20261224/app-d5-updated.png)에서 revision 2의 변경을 확인했다. 합성 인증, 캠퍼스 목록·조회 대역, 동일 격리 원장을 사용했다. 학과 추천·계산과 두 클라이언트의 저장은 실제 인증 역할 RPC를 호출했다. WEB은 새로고침 뒤 확인했고 즉시 동기화는 미검증이다. revision 1로 저장을 시도하면 REVISION_CONFLICT로 차단되고 강릉 목표와 1,003점이 유지됐다. 이름으로 등록한 목표에는 전형 ID가 없음을 명확히 했다. Flutter 목표 회귀 1개 추가 통과, 변경 파일 분석과 WEB ESLint도 통과했다.

**수정과 다음 검증**. 학과명과 학년도 변경이 계산·추적에 반영되도록 하고, 접미어 때문에 누락된 전형과 무관한 캠퍼스 노출을 수정했다. 과거 내신은 잘못된 입학 연도를 불러오기 전에 안내한다. 불리한 과목만 제외하거나 직접 입력값과 자동값을 섞지 못하게 했다. 교체 전 과목 중복과 진로선택 분류 차이도 수정했다. 저장한 성적 재사용과 전후 변화 확인은 가능하다. 입결 비교 대부분은 기존 목표에서 한 번에 진입하는 흐름까지 검증되지 않았다. 비교 결과만으로 약점이나 유료 전환 필요성을 추정하지 않는다.

[장기 보존 원칙](longitudinal-learning-admissions-data-strategy.md)에 따라 원문 해시·시점, 대학·캠퍼스·규칙 ID, 수정 전 원장과 산출 이력, 계정 소유권·동의, 목표와 실제 지원·결과의 분리, 삭제 경로, 규칙별 재산출 가능성을 유지한다. 과거 비교에 입학 연도만 추가하고 원점수·평균은 필요한 산식에 한정한다. 새 학생 원장·구독·유료 AI·Worker를 추가하지 않았다.

남은 자체 개발은 91개 상세 미연결의 전형별 학과 소속, 645개 물리 캠퍼스 미지정의 공식 대조, 성신·인하 상위 교과 처리와 2028 교과 배점 구조화, 6개 혼재 전형 분리, 과거 계산 기준 확대, 두 제품에서 성적 작성부터 재방문까지의 연속 검증이다. 자료 추가 확보, 운영 승인, 실기기 조건을 각각 분리한다. 전체 개발 종료 기준은 충족하지 않았다.

## Track D6 필수 대학 20261224

2026-12-24 PARTIAL · APP96 1.0.14(96) · d-20261224.6 패키지 R2 · M9 m9-20261223.4 유지. [APP·Backend 8f3552b5](https://github.com/LC3808/legendstudy-app/commit/8f3552b50f51ce42cfc095fbab3174c180ca4498) · [WEB e91d591](https://github.com/LC3808/legendstudy-lab/commit/e91d5912c18212a69269e48b4591c908e2925e23) · [설치와 철회](app-release-89-preparation-20261125.md#app96-track-d6-20261224). 두 제품은 codex/app96-admissions-d에만 반영했다. 일반 환산·합격 예측 OFF. 운영·실계정·배포·스토어·Worker HOLD.

### 고정 전형 비교

[대학별 66행](assets/app96-d6-20261224/required.csv) · [규칙별 1,213행과 출처](assets/app96-d6-20261224/rules.csv) · [정량 273전형과 남은 근거](assets/app96-d6-20261224/quantitative.csv) · [기존 제한 944행](assets/app96-d6-20261224/restricted.csv) · [캠퍼스 854행](assets/app96-d6-20261224/campus-audit.csv) · [입결 비교](assets/app96-d6-20261224/comparison.csv) · [표와 화면 해시](assets/app96-d6-20261224/SHA256SUMS)

| 동일 전형 집합 | D5 완전 | D6 완전 | 부분 | 혼재 | 총점 미연결 |
|---|---:|---:|---:|---:|---:|
| A 기술 구현 3 | 0 | 1 | 2 | 0 | 0 |
| B 구조화 71 | 0 | 31 | 22 | 2 | 16 |
| C 기존 엔진 5 | 0 | 4 | 0 | 1 | 0 |
| E 대학 연결 3 | 0 | 0 | 3 | 0 | 0 |
| D 배점 등 근거 39 | 0 | 0 | 37 | 0 | 2 |
| F 향후 공지 1 | 0 | 0 | 0 | 0 | 1 |
| 기존 완전 151 포함 전체 273 | 151 | 187 | 64 | 3 | 19 |
| 2027 기존 106 | 74 | 80 | 26 | 0 | 0 |
| 2028 기존 162 | 72 | 102 | 38 | 3 | 19 |
| 2028 D5 추가 광주교대 3 포함 165 | 75 | 105 | 38 | 3 | 19 |
| 2025·2026 기존 2 | 2 | 2 | 0 | 0 | 0 |

완전은 해당 정량 요소에서 검증한 범위에 한한다. 정성평가나 선발 총점을 추정하지 않는다. 82개 중 완전 전환 36개는 미연결 30개, 부분 2개, 혼재 4개에서 나왔다. 기존 혼재 중 홍익대 두 캠퍼스 산식과 국민·한양대 동일 출처의 최저 중복 규칙을 정리했다. 가천·제주는 혼재 유지, 단국대는 의학 등 모집단위별 차이로 부분에서 혼재로 바뀌었다. D5 규칙 1,222개에서 101개 교체, 중복 2개 정리, 순수 추가 9개로 유효 1,229개다. 과거 규칙 이력은 보존한다.

필수 1,206→1,213개 중 완전 656개, 부분 135개, 비교 전용 74개, 정성 33개, 정량 해당 여부 확인 287개, 산식 등 추가 근거 28개다. 최저와 지원 조건은 각각 902·837개로 중첩된다. 2027년 325개 중 198·288개, 2028년 804개 중 694·539개다. 조건에는 추천·지역인재 등 본인 확인 문항이 포함된다. 학생의 자격을 추정하지 않는다.

- 2027 인하대 교과 진로 상위 3개와 동점 학점, 이화여대, 홍익대 정시 등을 연결했다. [인하대 기준](https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr=2027&unvCd=0000169)의 표 이미지 2개도 해시로 고정했다.
- 2028은 시행계획 또는 계획안이다. [대교협 배포본](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000256178&fileSn=1)에서 성신여대 지역균형Ⅰ은 공통과 선택 상위 10개, 분포 감점과 출결을 반영한다. 아주대 고교추천은 교과 90점과 출결 10점, 사회·과학 융합선택 상위 5개 동점 시 학점 우선, 인문·자연 최저 분리로 검증했다. 같은 전형 두 계열을 한 번만 센다. 5·9등급 간 환산은 없다.
- 성신Ⅱ의 졸업자 석차표, 인하대 2028의 등급 환산표, 서울여대의 결석 초과 감점 구간, 항공대의 학점·가산 적용, 한성대 합산법 및 숙명여대 성취도 변환은 부분 범위다. 총점 근거가 부족하면 부분값과 이유를 반환한다.

### R2 원문 대조

기존 2028 시행계획의 이미지와 문자 추출 실패 부분은 기기 내 문자 인식으로 찾고 원문 배점과 대조했다. [국민대 배포본](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000256175&fileSn=2) PDF 15·16·51~54쪽의 학교장추천Ⅰ은 5등급제 공통·일반 85%와 진로 석차 15%, Ⅱ는 졸업 시기와 9등급제를 구분하고 진로 상위 3개 동점 시 이수단위 우선이다. 미이수 예외를 포함해 1,000점 만점으로 산출했다. 합성 입력의 Ⅰ 955점, Ⅱ 997.375점과 진로 미반영 1,000점 확인. Ⅱ의 2021년 2월 이전 조건은 해당 내신 입력이 존재할 때에만 계산할 수 있다.

[경희대 배포본](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000256172&fileSn=1) 22·57~60쪽에서 계열별 교과·진로 유리 등급·조기졸업·미인정 2회당 결석 하루·봉사 15시간을 확인했다. [이화여대 배포본](https://m.adiga.kr/mob/cmm/com/file/fileDown.do?fileId=00000000000000256181&fileSn=2) 10쪽의 석차등급별 10점 기준 학점 가중평균과 출결 50점 구간을 표시한다. 경희대 등급별 배점·출결 세칙, 이화여대 교과 800점 최종 산출 방식이 더 필요하다. 정성 서류 점수는 계산하지 않는다.

### 실제 목표와 비교 가능 범위

- 목표에서 인증 조회된 필수 규칙 1,126개 중 완전 653개. 65 UUID 중 62개에서 1개 이상 성공했다. 한양대 ERICA 구분을 포함한 표시 63행이다. 서울여대·한국항공대는 비활성 UUID 보존, 옛 부산교대는 부산대 연제에 합산한다. 임의 활성화·물리 ID 생성은 없다.
- 853→935/944로 기존 성공 누락 0, 91개 중 추가 82개다. 물리 ID 299개와 미지정 645개 중 636개가 연결된다. 미지정 중 기존 단위·전형 ID 59개와 학과명 우선 577개다. 중복 가능한 전체 방식별 수는 CSV를 따른다. 935개 중 15개는 전북대 2027 초안 조회로 확정 근거가 필요하다. 나머지 9개는 서강대 공통, 경북대 일반, 부산대 예술, 서울시립대 2개, 인하대 4개다. 계열 예외와 소속 확인 전에는 개별 학과에 강제 연결하지 않는다.
- 캠퍼스 별도 검토 749→831/854, 잔여 105→23행. 이 중 추가 근거 13행과 후보 ID 대조 10행이 남았다. 두 집합의 증가분을 합산하지 않는다. 연결은 대표 일치 경로에서 인증 조회된 규칙 수이며 전 학과 지원 보장이 아니다.
- 비교 15개교 2,307→2,355경로, 4,612→4,660지표. A/B는 10→13개교, 1,277→1,840경로, 2,505→3,583지표다. 기존 원장이 충분하면 A, 빠진 학기·교과·계열 등 보완 후 산출하면 B로 사용자별로 달라진다. 전부 무입력으로 집계하지 않는다. C는 직접 입력 908→393경로, 1,816→786지표다. 1,030개 자동 전환과 [동국대 2023 공개 결과](https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr=2024&unvCd=0000100) 48개 추가를 구별한다. 기존 경희대 교과 94개, 동일 기준 성적표·평균 입력 197개도 별도 유지한다.
- 과거 공식 기준 HTML 10건과 표 이미지 5건을 D6 비교 근거로 보강했다. 직접 입력 잔여는 건국 2023·24 분모, 국민·이화 2023 배점, 경북 2024 산출 기준 불일치, 고려 2025 소인수, 외대 2025 상위 과목 조건이다. D 조회 전용은 D5의 경희대 수치 1,929개와 미공개 등 24개 구분을 유지한다. 원문은 Git 외부에서 재배포 제한을 유지한다.

### 실제 실행과 검증 한계

1. Flutter 위젯 390×844의 [9등급제 입력](assets/app96-d6-20261224/app-d6-editor.png)과 [5등급제 입력](assets/app96-d6-20261224/app-d6-five.png)에서 각 5학기를 조작했다. 합성 인증과 메모리 저장소를 쓰고, 입력값을 격리 원장에 연결했다. 동국대 서울 2023 Do Dream 계열 가정교육과에서 전 과목 평균 2.20과 공개 2.84, 차이 −0.64를 [APP](assets/app96-d6-20261224/app-d6-auto.png)과 [WEB](assets/app96-d6-20261224/web-d6-auto.png)에서 확인했다. 정성평가 점수나 합격 가능성을 뜻하지 않는다.
2. 모의고사 직접 입력 화면과 45문항 마킹 화면에서 합성 정답표로 실제 클라이언트 채점 1개 정답, 44개 미응답, 2/90점을 확인했다. 직접 입력 영어 3등급을 읽고 최신 모의고사 등급이 없을 때 이전 영어 값을 섞지 않았다. 두 화면은 테스트 저장소다. [격리 시나리오](https://github.com/LC3808/legendstudy-app/blob/8f3552b50f51ce42cfc095fbab3174c180ca4498/tool/track_d/d6_journey.sql)는 화면 산출값을 테스트 원장에 넣어 실제 목표 저장·추적·최근 조회를 호출했다. 실서비스 채점·저장 RPC 왕복은 NOT_TESTED.
3. 부산대 기계공학부 2028 목표에서 합성 내신 revision 2 반영 후 77.92→78.72/80점, 이력 2건과 +0.80을 [APP 최근 카드](assets/app96-d6-20261224/app-d6-home.png)와 [WEB 준비 현황](assets/app96-d6-20261224/web-d6-home.png)에서 확인했다. 길게 나열된 범위를 검증된 목표 학과로 줄여 점수를 먼저 보여 준다. 실제 계산·최근 조회 RPC, 테스트 계정·목록 어댑터, WEB Chrome 폭 390 환경이다. 일부 명칭은 합성 fixture다. 캡처는 R2 이전 D6 개발 중 해당 경로를 실행한 증거다. 마지막 3개 대학은 격리 SQL과 성적 입력 회귀로 검증했다. R2의 세 대학별 신규 화면 캡처는 없다.
4. APP·WEB 간 성적 불러오기 확인 절차를 일치시켰다. 석차만 필요한 과목에 성취도 입력을 강제하지 않고 성신 반영 대상만 수강자 수를 전달한다. Flutter 입시 8건, 추가 입력·채점 3건, WEB 11건 통과. Dart 정적 분석, TypeScript, 변경 범위 ESLint 오류 0. 기존 M9 실제 PDF 증거를 유지한다. 하나의 로그인 세션에서 맞춤 세트 완료→새 실제 시험 성적→전체 홈까지 연속 검증, 기기·실계정·운영 호환은 NOT_TESTED. 연습을 실제 시험 성적으로 바꾸지 않는다.
5. 다음 내부 작업은 B의 미연결 16개 중 경인교대 배포용 HWP의 열람 가능 원문 대조 및 잔여 표 구조화, 등급별 반영표의 예외 처리, 혼재 3개의 모집단위 구분, 동일 학년도 입결 대조, 실제 저장 어댑터로 이어지는 종단 검증이다. DGIST·전북대 2027 확정본, 과학기술원별 탐구표 및 대학별 반올림·배점 근거는 이번 확인에서 미확보다. 접근 실패를 미발표로 단정하지 않는다. 서강대 2028 변환표만 별도 발표 대기 분류다. 추가 개발 종료 조건은 충족하지 않았다.
6. 보존 검토는 소유자별 입력 원본·수정 시점·규칙 버전·동의·철회·삭제 권한·목적을 분리했다. 원장과 과거 비교 기준은 유지하고 기존 동의 범위에서 파생 이력만 갱신한다. 실제 지원·결과·결제·사용자 신원과 연결 범위를 늘리지 않는다. 기존 LAB 이동·학습 복귀·무료/구독 권한을 유지했다. 재방문 효과나 유료 전환은 아직 측정하지 않았다.

## Track D6 R3 20261224

2026-12-24 KST · PARTIAL · APP96 1.0.14(96) · M9 m9-20261223.4 · d-20261224.6 최초 설치 후보. [APP·Backend c60b5047](https://github.com/LC3808/legendstudy-app/commit/c60b504759f4830d7e8d7dcfb51691b619cc0a64)와 [WEB 084ccd6](https://github.com/LC3808/legendstudy-lab/commit/084ccd6de0623e95c3f556ed0de74f9c0fa93019) · [패키지·심볼·급식·검증 범위](app-release-89-preparation-20261125.md#app96-track-d6-r3-20261224).

### 기존 집합과 증감

[필수 대학](assets/app96-d6-20261224/required.csv) · [규칙과 출처](assets/app96-d6-20261224/rules.csv) · [정량 전형과 남은 조건](assets/app96-d6-20261224/quantitative.csv) · [목표](assets/app96-d6-20261224/restricted.csv) · [캠퍼스](assets/app96-d6-20261224/campus-audit.csv) · [비교](assets/app96-d6-20261224/comparison.csv) · [표·화면 체크섬](assets/app96-d6-20261224/SHA256SUMS). 이 경로의 여섯 표는 R3로 갱신했다. [R2 시점](https://github.com/LC3808/legendstudy-app/tree/f2915aed2cd658f2b6f182a592c27598cdfdeccc/wiki/assets/app96-d6-20261224)은 해당 시점의 근거다. 표의 D5와 주원인은 최초 비교 기준이며 아래 증감은 R2 대비다.

|고정 집합|R2 완전|R3 완전|부분|혼재|총점 미연결|
|---|---:|---:|---:|---:|---:|
|2027 요강 등 106|80|84|22|0|0|
|2028 시행계획 165|105|109|37|3|16|
|2025·26 2|2|2|0|0|0|
|전체 273|187|195|59|3|16|
|R2 미완료 중 내부 A·B·C·E 46|0|2|28|3|13|
|추가 근거 D 39|0|6|31|0|2|
|추후 공지 F 1|0|0|0|0|1|

완전은 확인된 지원자·계열의 정량 산식 기준이다. 면접·정성·감점이나 합격 판단까지 포함하지 않는다. 이전 완전 전형의 후퇴는 없었다. 전체 규칙 1,229→1,236, 필수 1,213→1,220. 필수 중 최저 규칙 표시 902→907, 자격 등 조건 표시 837→861, 시뮬레이션 표시 1,043→1,046. 입력 부족 시 판정을 유보한다. 서로 중복되며 전체 자격 판정 건수가 아니다.

- 2027 [부산대](https://go.pusan.ac.kr/college_2016/pages/index.asp?p=50&b=B_1_1&bn=50597&m=read) 일반·지역인재, [숭실대](https://admission.ssu.ac.kr/board/notice_view.asp?flag=2&page=1&number=2356&page_no=10__) 일반, [GIST](https://www.gist.ac.kr/uadm/html/sub03/0301.html?mode=V&no=225179&GotoPage=1) 수능우수자까지 4개를 완전으로 전환했다. 부산·숭실은 각각 101개 백분위, GIST 과탐 8과목 312행에서 과탐Ⅱ 10% 중복 가산을 막았다. 원표는 Git 밖에 둔다.
- 2028 청주교대 기회균형·농어촌·장애인 3개와 가천 지역균형 1개를 완전으로 전환했다. 가천 5등급 졸업예정자 1단계와 2단계 교과 기여분만 계산한다. 가천 학생부우수자 의예·한의예·약학은 등급제별 계산, 일반·바이오로직스는 동점 선택 확인 전 혼재다. 홍익 2개·숭실 1개는 총점 미연결에서 부분으로 개선했다. 건국·외대·세종·한양 양 캠퍼스·광운 등은 선발 조건과 총점 지원을 구분한다.
- 내부 잔여 44개는 원문 표 구조화, 학점·동점·졸업자 조건, 일부 배점 미확인 등이 섞여 있다. 성신·인하의 과목 선택, 제주 융합·상대 분기, 경인교대 HWP 원문 표 추출, 건국 17·46쪽, 시립 10·21쪽 전형명과 배점, 중앙 15·48쪽을 후속 대조한다. 서울교대 266.7×3과 총점 800의 처리, 청주교대 일반 배율, 단국 천안 의치약 국수 분모를 추정하지 않는다. 전북 2027 초안 15건을 확정으로 바꾸지 않았다. 과기원별 해당 연도 표, [DGIST 요강](https://www.dgist.ac.kr/thumbnail/mtcltnData/MD_20260429133944989Qt90.pdf) 접근 실패(403), 서강 2028 별도 공지 대기는 서로 구분한다.

### 목표에서 확인하는 범위

고정 제한 집합은 935→944/944다. 캠퍼스 ID 299, 단위·전형 ID 71, 학과명 830은 중복 가능하다. 필수 규칙 전체는 1,148/1,220으로, 944는 제한 집합일 뿐이다. [목표 저장·조회 시험](https://github.com/LC3808/legendstudy-app/blob/c60b504759f4830d7e8d7dcfb51691b619cc0a64/tool/track_d/d6_paths.sql)은 동일 요청에 포함된 규칙을 묶어 533회 저장·재조회 후 롤백했다. C0 연결 631개에 대해 잘못된 캠퍼스·전형·학년도·상충 입력을 검사했다. 모든 학과의 전수 저장 시험은 아니다.

- [서강대 모집단위](https://www.adiga.kr/ucp/uvt/uni/univDetailRecruit.do?menuId=PCUVTINF2000&searchSyr=2027&unvCd=0000120) 중 나군 19·다군 3개를 연결했다. 503+110명과 [전형 기준](https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr=2027&unvCd=0000120)의 623명 차이 10명은 배정하지 않았다. [경북대](https://ipsi1.knu.ac.kr/upload_data/mojib/20260901175338_58.pdf#page=5) 일반 18개, [부산대](https://go.pusan.ac.kr/_common/new_download_file.asp?menu=boardfile&file_no=4436) 예술 7개, 서울시립 [수시](https://file.uos.ac.kr/upload/admission/2027학년도%20수시모집%20신입생%20모집요강.pdf) 3개와 [정시](https://file.uos.ac.kr/upload/admission/2027학년도%20정시모집%20신입생%20모집요강_최종.pdf) 자연 17개를 연결했다. 이월 전용은 제외했다.
- [인하대 지역균형](https://www.adiga.kr/ucp/uvt/uni/univDetailRecruit.do?menuId=PCUVTINF2000&searchSyr=2027&unvCd=0000169) 인문 22·자연 및 공학 29개를 연결했다. 별도 반영교과인 자유전공 인문을 수시 인문에 넣지 않았다. [정시 자유전공](https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr=2027&unvCd=0000169)의 인문·자연 영어 배점만 각각 연결했다.
- 캠퍼스 검토 831→850/854. 위 9행 외 외대 2025 양 캠퍼스 6, 건국 2025 1, 이화 2026 3은 해당 연도·대학·모집 시기·전형에서 공시 명칭을 하나로 특정할 때만 비교한다. 학과 선택지와 통계를 함께 제한하고 다른 이름을 거부했다. 새 캠퍼스나 환산 이력은 만들지 않는다. 남은 서울여대 1·한국항공대 3행은 기존 비활성 UUID로 보존했다. 필수 66표기·65 UUID 중 62개 연결, 옛 부산교대는 부산대 연제로 합산해 이전 UUID를 보존한다. 한양 ERICA는 별도 전형이다. 논술 공개 범위 유지.

### 같은 기준의 입결 비교

16개교(+1) 2,417경로(+62) 4,772지표(+112). A 기존 내신·B 보완 후 자동 비교는 입력 상태에 따라 갈리므로 합산 14개교 1,996경로 3,883지표(+300)로 센다. 기존 교과 산식 94와 동일 성적표·평균 197은 별도다. C 직접 환산점수 299경로 598지표(−188)는 경북 176 정성 포함, 건국 156 만점 혼재, 국민 84 배점 불명, 외대 182 원점수 기준 부족이다. D 조회 전용은 비교 건수에서 제외했다.

- [고려 2025](https://oku.korea.ac.kr/attach/202408/1724218250755_0.pdf) 114와 [이화 2023](https://admission.ewha.ac.kr/upload/GUIDES/2022081015361185M3JR.pdf) 74를 자동으로 전환했다. [고려 2024](https://oku.korea.ac.kr/attach/202306/1688015004296_0.pdf) 기존 112는 소인수 기준을 교정했다. APP·WEB에서 적용 코호트와 석차 과목 수강자 수 확인을 맞췄다. [홍익 2024 서울·세종](https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr=2025&unvCd=0000212) 62경로 112지표 추가. 표 제목의 50%*는 각주에 따라 평균으로 구분하고 70%컷과 분리했다.
- 격리 PostgreSQL 17 산식 시험은 수능 169, 교과 53 및 조건 12, 입결 367건이다. 합성 과목으로 인증 RPC에서 고려·이화·홍익 대표 산출값 79·760·95.4 및 동일 기준 미동의 시 비교 없음 확인. 서로 다른 만점이므로 상호 비교하지 않는다.

### 성적에서 학습과 재방문까지

이번 캡처는 위 소스의 Flutter 위젯 390×844dp와 로컬 Chrome 390×900 CSS px, 기본 글자 크기, 합성 계정이다. WEB은 실제 컴포넌트와 격리 RPC를 연결한 로컬 실행이다. 로그인·자료 목록·목표 개요 등 외곽은 합성 대역이다. 앱의 내신 입력·수기 모의고사·45문항 마킹 화면은 R2 검증과 저장 요청을 재사용했다. 새 저장 시험에 운영 세션이나 사용자 데이터는 없다.

1. [저장·재조회 시험](https://github.com/LC3808/legendstudy-app/blob/c60b504759f4830d7e8d7dcfb51691b619cc0a64/tool/track_d/d6_scoring.sql)은 실제 save_own_manual_scores, list_own_manual_scores, submit_mock_attempt, fetch_own_mock_attempt, list_own_mock_results를 실행했다. 영어 수기 3등급, 자동 45답안·1정답·44미응답·2/90점·스냅샷 1건과 재시도 중복 방지, 다른 계정 목록 0건을 확인했다. 최신 자동 등급이 없을 때 예전 수기값으로 최저를 판정하지 않았다.
2. 부산대 기계공학부 2028 합성 5과목의 내신 원장 revision 2에서 77.92→78.72/80, +0.80, 최저 확인 필요. [APP 계산](assets/app96-d6-20261224/app-r3-pnu.png) · [WEB 계산](assets/app96-d6-20261224/web-r3-pnu.png) · [APP 홈](assets/app96-d6-20261224/app-r3-home.png) · [WEB 최근 점수](assets/app96-d6-20261224/web-r3-home.png). [1366px](assets/app96-d6-20261224/web-r3-pc.png)와 [360px 글자 200%](assets/app96-d6-20261224/web-r3-scale.png)에서 문서 가로 넘침 없음. 후자는 세로 길이가 길어 핵심 정보 도달성은 후속 확인한다.
3. 같은 합성 계정·원장을 이어받은 격리 복제본에서 지구과학Ⅰ 20문항을 채점·저장했다. 16번 오답 → 실제 WEB TopicPractice → 3문항 세트 → 첫 문항 후 새로고침·1/3 이어 풀기 → 추가 채점·해설 → 결과 → 학습 분석 복귀. app96_m9_pdf_allowed와 로컬 인증 대역을 거쳐 보유 문제지 3건과 해설 3건을 표시했다. 문제 캔버스 1122×1587, 해설 1122×1585. 원문 재다운로드·캡처 배포 없음. 연습 1/3 정답, 원시험 19/20 유지. 별도의 [영어 3/3 RPC 시험](https://github.com/LC3808/legendstudy-app/blob/c60b504759f4830d7e8d7dcfb51691b619cc0a64/tool/track_d/d6_practice.sql)은 트랜잭션을 롤백했다.
4. [연습 후 검증](https://github.com/LC3808/legendstudy-app/blob/c60b504759f4830d7e8d7dcfb51691b619cc0a64/tool/track_d/d6_after_practice.sql)에서 새 영어 45/45 저장 후 내신 점수와 이력 2건 불변. 이어 내신 revision 3에서 같은 학점 5과목 모두 2등급이므로 98×0.8=78.40, 이전 대비 −0.32, 이력 3건. [APP 홈](assets/app96-d6-20261224/app-r3-after.png)과 [WEB 최근 점수](assets/app96-d6-20261224/web-r3-after.png)가 일치했다. 국어 반영 과목 한 등급 개선 가정은 +1.60이다. 실제 원장에 가정을 쓰지 않았다.
5. 내신 수정은 격리 원장에 합성 revision을 입력했다. 실사용 내신 저장 RPC, 전체 APP→WEB 단일 로그인·단일 화면 여정, 같은 학생의 과거 입결 자동 비교와 실제 PDF 학습 전 구간은 통합 PASS로 보지 않는다. 입결 비교는 별도 연도·입력 시험이다. 시뮬레이션을 학습 약점이나 합격 예측으로 바꾸지 않는다. 홈 숨김·순서, 목표와 실제 이력, M9 초기 무료 및 related_allowed, 논술·결제 정책은 유지한다.

**종료 판단은 PARTIAL이다.** 변경 범위에서 새 미해결 P0는 발견하지 못했다. P1은 위 표의 구조화·산식 보완, 내신 입력부터 동일 세션 교차 검증, 급식 운영 계약과 실제 키보드 확인이다. P2는 추가 심볼과 확대 시 긴 입력 동선 개선이다. 공식 원문 부족·접근 실패, 기기 미연결, 승인 대기는 별도로 추적한다. 자체 수정한 오류는 학과 범위, 고려대 석차 수강자, 심볼 하단 영문, 급식 인증 초기화와 확대 시 입력 여백이다. 운영 출시와 제품 전체 개발 완료를 선언하지 않는다.

## Track D6 R4 20261224

2026-12-24 KST · PARTIAL · APP96 1.0.14(96) · M9 m9-20261223.4 · d-20261224.6. [APP·Backend 6d3dc493](https://github.com/LC3808/legendstudy-app/commit/6d3dc49354569c42a901f91de69c4d57ff2f0685) · [WEB fea8147](https://github.com/LC3808/legendstudy-lab/commit/fea8147a618d1882f1e5234c981f32500e45c4ee) · [최초 설치와 철회](app-release-89-preparation-20261125.md#app96-track-d6-r4-20261224). [R3 고정 집합](https://github.com/LC3808/legendstudy-app/tree/a2a40989833c1a8f404055fc3bb57d804358ef2a/wiki/assets/app96-d6-20261224)과 대학·UUID·기존 캠퍼스·학년도·시기·전형 6개 키로 대조했다.

### 산식과 목표 연결

[필수 대학](assets/app96-d6-20261224/required.csv) · [전형별 근거와 한계](assets/app96-d6-20261224/quantitative.csv) · [규칙·출처·쪽](assets/app96-d6-20261224/rules.csv) · [목표](assets/app96-d6-20261224/restricted.csv) · [캠퍼스](assets/app96-d6-20261224/campus-audit.csv) · [입결](assets/app96-d6-20261224/comparison.csv) · [CSV·화면 해시](assets/app96-d6-20261224/SHA256SUMS).

|R3 기준|R3 완전|R4 완전|부분|혼재|총점 미연결|
|---|---:|---:|---:|---:|---:|
|2027 106|84|90|16|0|0|
|2028 계획 165|109|116|33|2|14|
|2025·26 2|2|2|0|0|0|
|기존 273|195|208|49|2|14|
|R3 내부 44|0|11|20|2|11|
|추가 근거 33|0|2|29|0|2|
|공식 공지 대기 1|0|0|0|0|1|

기존 완전 195개 모두 유지. 완전은 등록된 지원자 범위에서 해당 정량 산식을 끝까지 계산할 수 있다는 뜻이다. 서류·논술·실기·면접 총점과 지원 가능성은 별도다. 기존 분모에는 경북대 정시 수능 경로와 교과 경로가 따로 있다. 실제 서로 다른 모집 전형 수와 구분한다. 경인교대 저소득층을 추가하면 2028은 117/166, 전체는 209/274다.

- 내부 11개는 2027 이화여대 2·경북대 1·중앙대 1, 2028 경인교대 2·제주대 1·한국기술교육대 2·경북대 2다. 추가 자료로 해결한 2개는 2027 한국외대와 한양대다. 8건의 [출처·고정 해시와 표 추출 코드](https://github.com/LC3808/legendstudy-app/blob/6d3dc49354569c42a901f91de69c4d57ff2f0685/tool/track_d/d6exam_r4.py)로 10표 1,010값을 연결했다. 비공개 r4.json SHA256은 ef442e1352ab454669136e4c70b769fba3771041268eb72b11eb724098ca28c0이다.
- [이화여대](https://admission.ewha.ac.kr/admission/html/regular/noticeView.asp?idx=15526) 예시 924.03742·939.92848·933.88721·926.92807·557.59570, [중앙대](https://admission.cau.ac.kr/detail.do?menuurl=bmyV1ovIAzYtqDXLjUSVtw%3D%3D&board_seq=3374&pageNo=1&categoryid=&userpwd=) 711.194·701.523을 대조했다. 중앙대 체육교육 서류·비교내신 별도. [한양대](https://go.hanyang.ac.kr/web/notice/notice_view.do?bn=22396&m_type=JEONGSI&nPage=1) 4표는 가산 후 순위를 적용하고 전형 배율 전 1,000점 기준으로 표시한다. [한국외대](https://adms.hufs.ac.kr/cms/FrBbsCon/BoardView.do?MENU_ID=380&CONTENTS_NO=1&SITE_NO=2&BOARD_SEQ=4&BBS_SEQ=21234) 국수 최고점은 입력이 필요하다. [경북대 수정본](https://ipsi1.knu.ac.kr/upload_data/mojib/20261123182708_50.pdf) 24·64쪽 모바일AI 수학과 과탐 평균 절사 합 3을 분리했다.
- 경인교대 2028 대교협 묶음 HWP SHA256 73662d09584ebe11f0095fe14d58046489900f5396472002b9ec332cc9d847bf. 한컴 뷰어로 8쪽까지 원문 표를 대조했다. 학교장추천은 석차 우선, 없을 때 성취도를 사용하고 교과 900점과 출결 100점으로 구분한다. 정시 일반은 한국사 4등급 이내, 저소득층은 5~9등급 2~10점 감점이다. 5·9등급 간 임의 변환 없음. 제주대는 동일 출처·전형·등급제 범위만 통합하며 최저는 모집단위별로 유지한다.
- [한국기술교육대 계획](https://www.koreatech.ac.kr/boardDownload.es?mid=a40601000000&bid=0036&list_no=55718&seq=1) 12~13쪽 일반과 지역인재의 석차·성취도·이수단위 반영 차이를 유지했다. 5·6학기 누락과 중복을 차단하고 졸업생 D·E를 추정하지 않는다. [경북대 계획](https://ipsi1.knu.ac.kr/upload_data/mojib/20260602095809_31.pdf) 5등급제 논술은 5학기 교과 150점만 지원하며 논술 350점은 별도다. 일반학과 정시는 6학기 교과 100점과 수능 900점, 한국사 최대 10점 가산을 연결했다. 인증 RPC로 국어국문학과 합성 교과 99와 수능·가산 510의 합 609, 시험 영역 누락 시 교과만 표시, 한국사 변경 시 608을 검사했다.
- 전체 1,248규칙, 필수 1,232개 중 1,153개 목표 연결. 최저 911·조건 878·시뮬레이션 1,051은 중복 가능한 규칙 표시 수다. 표시 66·UUID 65·상세 목표 62개교 유지. 변경된 규칙·조회 경로 해시 55개를 검사하고 인증 목표 32개를 저장·조회 후 롤백했다. 변경 없는 R3 결과를 이어서 제한 944/944, 캠퍼스 850/854를 확인했다. 서울여대 1·한국항공대 3행은 비활성, 옛 부산교대 UUID는 부산대 연제로 연결한다. 신규 캠퍼스 28개의 QA 보호를 유지한다.

### 공식 입결과 저장 경로

[국민대 2023 요강](https://admission.kookmin.ac.kr/nonschedule/application.php?no=148) 인쇄 67쪽에 따라 42경로 84지표를 직접 입력에서 내신으로 전환했다. 2025 기준과 다음 연도 공시 III-2 최종등록자 자료에서 [충남대](https://www.adiga.kr/ucp/uvt/uni/univDetailSelection.do?menuId=PCUVTINF2000&searchSyr=2026&unvCd=0000029) 일반 72·지역인재 71, 서울과기대 28, 숙명여대 37, 아주대 32, 인천대 교과 45·지역균형 39를 추가했다. 원문 URL은 비교 CSV의 전형별 행에 있다.

- 전체 16→21개교, 2,417→2,741경로, 4,772→5,420지표. A/B 내신 19개교 2,362경로 4,615지표(+732). C 직접 입력 3개교 257경로 514지표(−84). 기존 교과 94 및 같은 기준 성적표·평균 입력 197은 별도다. 경북 176은 정성, 건국 156은 분모, 외대 182는 원점수표 문제로 직접 입력을 유지한다. 충남대 미분류 과목, 아주대 학점이 다른 경계 동점, 국민대 계열 충돌은 자동 확정하지 않는다.
- 합성 한 계정으로 [Flutter 성적 입력](assets/app96-d6-20261224/app-r4-entry.png) → 실제 internal_grade_save와 동일 요청 재시도 → internal_grade_list로 5학기 5과목을 확인했다. [저장 시험](https://github.com/LC3808/legendstudy-app/blob/6d3dc49354569c42a901f91de69c4d57ff2f0685/tool/track_d/d6_grade_editor_test.dart)은 APP93 089ab4d9에서 고정한 5개 내신 함수와 생명주기 보호를 소켓 전용 PostgreSQL 17 복제본에 설치한 뒤 로컬 어댑터로 호출한다. 학교 검색·인증은 합성이다. 학생 원장을 직접 삽입하지 않았다.
- 부산대 기계공학부 교과우수 목표를 저장하고 77.92/80, 국어 개선 효과 +1.76을 확인했다. 직접 기록 수학 미적분 3·영어 3·한국사 3에서 영어만 2로 고치면 최저 미확인→충족, 교과 77.92 유지. 누락 영역 때문에 처음부터 미충족으로 단정하지 않는다. 수정 전후 행을 중복으로 세던 문제와 선택과목 표기 누락을 고쳤다. 같은 회차·같은 출처에서 영역이 중복되면 가져오지 않고, 시험 전환 시 이전 응시·선택·최고점을 지운다.
- 지구과학Ⅰ 실제 채점 저장 RPC 19/20 → 16번 오답 → M9.4 맞춤 3문항 제출·해설 → 본 시험 응답 및 분석, 환산 이력 불변. 원문 표시는 [R3 증거](#track-d6-r3-20261224)를 재사용했다. 두 차례 [국어 3→1](assets/app96-d6-20261224/app-r4-update1.png)·[1→2](assets/app96-d6-20261224/app-r4-update2.png) 수정 후 [환산](assets/app96-d6-20261224/app-r4-pnu.png), [APP 변경 전](assets/app96-d6-20261224/app-r4-home.png)·[변경 후](assets/app96-d6-20261224/app-r4-after.png), [WEB 변경 전](assets/app96-d6-20261224/web-r4-home.png)·[변경 후](assets/app96-d6-20261224/web-r4-after.png)가 78.72→78.40과 −0.32로 일치했다. Flutter 390×844dp 홈 카드와 로컬 Chrome 390×900 CSS px 입시 관리 화면, 기본 배율. 로그인·목표 개요는 대역이고 성적 및 진척 조회는 격리 RPC다. R4 중간 검증 화면이며 뒤에 추가한 경북대·한기대 산식의 화면 증거는 아니다.
- 같은 계정의 별도 트랜잭션에서 9등급제 5과목을 내신 RPC로 추가했다. 충남대 2025 일반 간호학과 90점과 50% 기준 89.56의 차이 +0.44, 동일 기준 미확인 시 비교 차단, 부산대 5등급제 점수 78.40 유지 후 롤백했다. 서로 다른 교육과정의 자료를 섞지 않았다.

### 남은 범위

내부 33개는 상위 과목 동점·제외 과목·가산 및 감점의 적용 범위와 총점 연결을 더 검토해야 한다. 성신여대 사회·과학 분리, 인하대 과목 부족, 서울여대 결석, 항공대 동일 학점 및 가천대 제외 과목의 결과가 유일한 구간을 보완했다. 가천·단국 일부 모집단위는 혼재한다. 서울교대는 영역별 소수 넷째 자리 반올림까지 확인했지만 분모와 266.7×3의 총 800점 경계를 확정하지 않았다. 추가 근거 31개에는 단국 의치약 국수 분모, DGIST 공식 자료 접근 403, 전북대 확정본 대조와 과기원별 탐구표가 포함된다. 접근 실패와 미발표를 구분한다. 서강대 1개는 후속 공지 대기다.

변경분은 독립 리뷰 가능하다. 잔여 내부 전형과 실제 로그인·기기·운영에서의 연속 검증은 미완료다. M9 무료·구독 권한, 내신 v5, 기존 결제·논술·APP95, 심볼·급식 수정은 유지한다. 합격 예측과 Worker는 OFF다.

## Track D6 R5 20261224

2026-12-24 KST · PARTIAL · APP96 1.0.14(96) · M9 m9-20261223.4 · d-20261224.6. [APP·Backend 271ca156](https://github.com/LC3808/legendstudy-app/commit/271ca1560cf148e38e6ee604db931c66958631ce) · [WEB 00d729b](https://github.com/LC3808/legendstudy-lab/commit/00d729b581213f56f6bd914f633fd49797ad79f4) · [설치 순서와 해시](app-release-89-preparation-20261125.md#app96-track-d6-r5-20261224). Claude 독립 리뷰 기준은 [R4](#track-d6-r4-20261224) 6d3dc493 / fea8147로 유지했다. 새 독립 리뷰 결과는 이번 반영 범위에서 확인되지 않았다.

### 정량 전형과 남은 근거

[대학별](assets/app96-d6-20261224/required.csv) · [캠퍼스·학년도·모집단위별 규칙과 원문 위치](assets/app96-d6-20261224/rules.csv) · [274전형별 R4→R5 및 차단 사유](assets/app96-d6-20261224/quantitative.csv) · [입결](assets/app96-d6-20261224/comparison.csv) · [상세 목표](assets/app96-d6-20261224/restricted.csv) · [캠퍼스](assets/app96-d6-20261224/campus-audit.csv) · [파일 해시](assets/app96-d6-20261224/SHA256SUMS). 과거 캡처는 각각의 당시 증거다.

학교·UUID·기존 캠퍼스 구분·학년도·시기·전형 키를 [R4 고정표](https://github.com/LC3808/legendstudy-app/blob/68046c7ce1590da3abad0880e653144d93748829/wiki/assets/app96-d6-20261224/quantitative.csv)와 전수 대조했다. 경인교대 추가 1전형 포함 274개가 일치하고 기존 완전 209개는 유지됐다. 완전은 등록된 모집단위·지원자 범위에서 해당 정량 산식을 끝까지 계산하는 경우다. 실기·면접·서류·별도 감점 및 지원 자격은 구분한다. 혼재는 같은 전형 안에서 일부 산식만 완전한 경우다.

|R4 집합|완전|부분|혼재|총점 미연결|
|---|---:|---:|---:|---:|
|기존 완전 209|209|0|0|0|
|내부 33|3|24|2|4|
|추가 근거 31|1|30|0|0|
|공지 대기 1|0|0|0|1|
|전체 274|213|54|2|5|

2027학년도 93/106, 2028학년도 시행계획 118/166, 2025·2026학년도 각 1/1이다. 시행계획은 확정 요강과 구분한다.

- 2027 정시 [서강대](https://admission.sogang.ac.kr/upload/BBS0004/20261224185645FFS7EA.PDF), [건국대](https://admission.konkuk.ac.kr/bbs/admission/6282/1233127/download.do), [서울시립대](https://admission.uos.ac.kr/common/board-download.do?listId=OB1&seq=1322&fSeq=2) 3전형 6규칙을 완전 환산에 연결했다. 변환표 6종 각 백분위 0~100, 총 606값과 원문 해시를 고정했다. 서강대 [요강 36~37쪽](https://admission.sogang.ac.kr/upload/GUIDES/20261127091537FVYX5F.pdf) 예시 A 504.82, B 503.42와 12/24 표 적용 509.54를 구별했다. 건국대 실기 별도, 시립대 계열 일치 탐구 2과목 3% 가산과 스포츠과학과 영어표를 확인했다.
- [연세대 서울 시행계획](https://admission.yonsei.ac.kr/seoul/upload/info/20261218112831UZ8G4H.PDF) 7·24·25·29쪽의 정시 수능 7개 범위에서 유형별 가중, 850·900점 변환 후 한국사를 반영했다. 종전 교과·출결 50점을 더하지 않는다. 넷째 자리 표시는 참고용이다. 수시 추천형 15~16쪽은 A군 석차 70·성취도 30 학점 가중과 B군 감점 대상 학점을 분리한다. 성취도 C는 평가 단계 확인이 필요하다. 감점 단가 불명 또는 B군 미확인 시 총점을 보류한다.
- [단국대 계획 20·21·33·34쪽](https://ipsi.dankook.ac.kr/bbs/filedown.php?bbsid=juk_ipca&file_seq=6715) 수시 4전형은 5등급제 5학기와 9등급제 6학기, 석차 우선과 보통교과 성취도, 사회·과학 융합선택 합산 상위 3과목을 구분한다. 체육교육과는 5교과와 교과 65%·출결 5%·실기 30%, 천안 스포츠경영학과·운동처방재활전공은 국영사로 분리했다. 교과 합산과 출결 차등표가 없어 과목별 환산과 선택 결과까지만 제공한다. 정시 의치약 표준점수 분모는 미확인이다.
- 미연결 9전형에 부분 계산을 연결했다. 한국공학대 상위 4과목, 건국대 상위 20과목은 경계 동점으로 달라질 학점을 확정하지 않는다. 중앙대·한국외대·한양 서울은 교과별 반영 대상과 등급별 학점, ERICA는 사회·과학 융합 성취도를 구분한다. 광운대는 진로 성취도와 융합 제외, 세종대 두 전형은 계열·교과별 이수학점과 진로 유무에 따른 80/20 또는 100/0을 반영한다. 점수표가 필요한 곳에 석차 자체를 점수로 대입하지 않는다.
- 잔여 61개는 산출 근거 46, 전북대 수정안 53쪽 확정본·적격자 평균 이수단위 6, 서울대 단계별 모집단 최고·최저점 2, DGIST·인하대 접근 실패 3, KAIST·UNIST 연도별 공지 확인 2, 서강대 2028 공식 공지 대기 1, 시립대 수시 고교추천·지역균형 명칭 대조 1이다. 접근 실패는 미발표로 분류하지 않았다. 가천대 각 군 5과목 제외 순서·동점, 숭실대 표준점수 분모, 서울교대 266.7×3과 총점 800 경계 및 분모는 공통 산식으로 추정하지 않는다. 근거가 보완되면 해당 행만 다시 검증한다.

### 비교와 변경분 검증

- 공식 비교 21→23개교, 2,741→2,884경로, 5,420→5,706지표. 2025 충북대 일반 80·지역인재 54, 세종대 지역균형 8·항공 1을 분리했다. [세종대 계획 8·22쪽](https://ipsi.sejong.ac.kr/ipsi/assistant/notice.do?articleNo=2474&attachNo=2572&mode=download#page=22)과 계열·자유전공을 대조했다. 충북대 미공개 24개와 세종대 1인 성적과 구별할 수 없는 동일 컷 25개는 제외했다.
- A/B 내신 자동 4,615→4,901지표, 기존 교과식 94, 동일 기준 성적표·평균 입력 197, 공식 환산점수 직접 입력 514다. 경북대 176은 정성평가 포함, 건국대 156은 1,000점과 정량 700점 불일치, 한국외대 182는 공식 원점수 구간표와 기존 비교 입력의 원점수가 부족하다. 등급제 간 변환과 합격 예측을 하지 않는다.
- 전체 1,263규칙, 필수 1,247 중 목표 조회 1,164. 최저 922·조건 896·시뮬레이션 표시 1,062는 중복 가능한 규칙 수다. 필수 66행, 대학 UUID 65개, 활성 상세 목표 연결 62개교. R4 대비 규칙 또는 경로 해시가 달라진 55개를 검사했다. 격리 인증 목표 43회 저장·조회와 기존 전형 ID 경로 86건의 소속·연도·불일치 차단을 확인하고 롤백했다. 동일한 경로의 검증을 재사용해 제한 목표 944/944, 캠퍼스 대조 850/854를 유지했다.
- 격리 PostgreSQL 17에서 공개 RPC 형태의 합성 34규칙, 교과 11규칙, 정시 32건, 비교 122건 통과. Flutter 환산 11개 및 Dart 분석, WEB 16개 및 TypeScript·ESLint, 두 저장소 공백 검사 통과. 성취도 평가 단계와 석차 우선 입력을 맞췄다. 동일 공통 엔진의 변경분 검사이며 단말·실계정의 교차 결과는 NOT_TESTED다. R4 내신·시험 저장, M9 PDF, 홈 갱신 여정은 재실행하지 않았다.
- 새 수집이나 기존 원장 수정 없이 본인 확인 입력으로 파생값만 계산한다. 학년도·대학·캠퍼스·전형·원문·revision과 성적 이력을 유지한다. 단국대 자유 입력 과목명은 파생 이력으로 보내지 않는다. 입결은 개인 합격 결과로 저장하지 않는다. 기존 삭제·철회와 QA 권한 경계를 유지한다. 원문 및 추출표는 Git 밖에서 재배포 제한을 유지한다.

## Track D6 R6 20261224

2026-12-24 KST · PARTIAL · 1.0.14(96) · m9-20261223.4. [Claude 원문](app96-r4-review-claude-20261224.md)은 APP 6d3dc493·WEB fea8147·Wiki 68046c7c 기준이다. 원문을 보존한 공식 main e79adac2에서 [R5](#track-d6-r5-20261224) APP 271ca156·WEB 00d729b와 대조했다. 아래 APP·SQL·도구는 [2e410cb9](https://github.com/LC3808/legendstudy-app/commit/2e410cb9ec6de6a30a33e2b2da904215447e6653), WEB은 [61fd3f1](https://github.com/LC3808/legendstudy-lab/commit/61fd3f14061783edb75a4cb04c595fb5288ac5b0)이다. 두 제품은 codex/app96-admissions-d에만 반영했다. [설치·플래그·철회](app-release-89-preparation-20261125.md#app96-track-d6-r6-20261224).

### 독립 리뷰 변경분

P0 지적 0건. FIXED는 후보 코드·격리 검사 기준이다. Claude 재검토, 모바일 실기기, 실계정 및 운영 승인은 별도다. 경로는 lib/features/admissions, WEB src/components/admissions, supabase/candidates/app96_d6, tool/track_d 아래다.

|지적|상태|재현 조건과 변경 파일|검증과 제한|
|---|---|---|---|
|P1-1|FIXED|비점수 23개 라벨과 R5 추가 산식 검토. d6_display.sql·d6_display.py에서 parts의 label·value에 unit, 등급에 direction=lower를 추가. score_result.dart·progress.dart와 score-view.tsx·score-progress.tsx가 공유|d6_review_cases.sql에서 2.0등급, 15과목의 단위, 일·시간·학점·이수단위·배·%·무단위 계수와 점수 분리. 동일 과목명도 산식에 따라 구분. 미확인·과거 응답은 단위 추측 없이 수치 유지|
|P1-2|FIXED|score_result.dart·score-view.tsx에서 점수·양의 공식 기준점이 함께 있을 때만 막대와 설명 표시. 초과 가산은 숫자로 안내|R4 재현 23건과 별개로 전체 DB에서 complete=true이고 maximum 없는 규칙 R5 42→R6 40. 한양 2개에 기본점 연결. 점수만 있는 경우·부분·확인 필요·가산 초과를 구분|
|P1-3|FIXED|score.dart·score-panel.tsx·score-data.ts 및 d6_display.py. 현재 목표의 단위 ID가 없는 과거 입결을 이 대학 입결 비교에서 대학 UUID로 조회. 연도·전형·당시 모집단위를 직접 선택|과거 unit_id 없는 indicator R5 88규칙 2,784그룹→R6 104규칙 2,996그룹. 실제 격리 목표 저장 후 부산·충북·세종 및 추가 정시 15규칙 확인. 기준·연도 불일치, 모의 성적, 타 대학 차단과 현 목표 이력 0건 확인. 비교 규칙 없으면 공개 자료 조회와 자료 없음 구분|
|P1-4|FIXED|한양 서울 d6exam.sql·d6exam_r4.py의 영어·한국사 배율 및 안내 교정|아래 원문과 독립 계산, d6exam_cases.py. 대학이 제공한 완성 예시는 미확인|
|P2-1|FIXED|d6_display.py와 양쪽 progress 화면. 기존 pending·latest 유지. 입력 부족, 공식 기준 부족, 성적 변경, 규칙 변경, 일시 오류, 내부 오류 구분|d6_review_cases.sql에서 revision 불일치 및 롤백 전용 장애 주입. 다음 행동·재시도 제공. 예외 원문과 성적은 로그에 남기지 않음. 분류 불가 예외는 internal|
|P2-2|FIXED|d6_summary와 score.dart·score-panel.tsx의 목록 검색 인덱스, 상세 재조회와 revision 대조. 기존 전체 조회 호환|아래 동일 코퍼스 실측. 단말 성능 NOT_TESTED|
|P2-3|FIXED|d6_chart와 양쪽 결과 화면. 임의 700점 축 제거. 공식 분모가 있는 점수 및 백분위 100만 같은 축 사용|등급·분모 미확인·범위 밖 값은 수치로 비교. 서버 단위·클라이언트 막대 경계 검사|
|P2-4|FIXED|test/app96_admission_score_test.dart·score-panel.test.tsx의 잘못된 점수 단위 기대값 수정|Flutter 입시 14건, WEB 24건 통과. Flutter 분석·WEB 타입과 lint 통과|
|P2-5|FIXED|lib/features/meal_community/meal_pages.dart. 200자 중 180자부터 줄바꿈 포함 안내|test/meal_community_test.dart 179·180·200·201자 등 변경 범위 4건 통과. 기존 키보드·실패 보존 경로 유지. 서버 SQL 적용 보류|
|P2-6|FIXED|tool/store-release, WEB scripts/check-app96.mjs를 [출시 명령](app-release-89-preparation-20261125.md#app96-track-d6-r6-20261224)과 대조|기존 설정 검사 APP 6건·WEB 2건 통과. 실제 서명·일반 권한 전환은 미실행|

**화면 근거** · 위 커밋에 포함된 클라이언트 변경본. Flutter 위젯 390×844, 글자 1배, 합성 [목표→과거 선택](assets/app96-d6-20261224/app-r6-history.png) · [비교 결과](assets/app96-d6-20261224/app-r6-comparison.png) · [단위와 기준점 없는 점수](assets/app96-d6-20261224/app-r6-units.png). Chrome headless 폭 390px 100%, 격리 중간 후보의 부산대 응답을 쓴 [대학 한정 목록](assets/app96-d6-20261224/web-r6-history.png) · 합성 [부분 환산](assets/app96-d6-20261224/web-r6-units.png). 화면용 수치는 공식 예시가 아니다. 최종 설치본의 인증 RPC 검증은 화면과 분리했다. 신규 PDF 열람이나 운영 로그인은 없었다.

**성능** · 로컬 PostgreSQL 17 인증 RPC의 JSON 텍스트 바이트 및 서버 시간, 요청별 1회 예열 후 6회 중앙값. R5 전체 1,263건 3,175,769 B, gzip 173,535 B, 445.50ms. R6 최종 동일 1,279건을 기존 전체와 요약으로 비교하면 3,239,994→643,465 B, gzip 178,961→40,871 B, 1,023.76→181.57ms. 중간 후보에서는 443.52→115.48ms로 부하에 따른 변동이 있다. 전체 탐색 최초 1회 유지, 키 입력 0회, 상세를 열 때만 대학·학년도 1회 추가. 부산대 2025년 6건 12,605 B, 30.44ms. 목표에서 입결 탭은 해당 대학 1회 79건 191,273 B, 40.14ms. 계산 요청 별도. Node 22.23.2 동일 1,279건, 검색어 20개 한 묶음 5회 예열·30회 중앙값 9.281→1.993ms, 색인 최초 0.403ms. 검색별 건수 일치. 네트워크와 렌더링 제외.

### 한양 서울 2027 수능

[R5에도 남은 두 규칙의 공식 근거와 입력](assets/app96-d6-20261224/sources-r6.csv) · [요강 38~40쪽](https://go.hanyang.ac.kr/file/download.do?menu=boardfile&file_no=3653)과 [12월 24일 공지 1·2·4·5쪽](https://go.hanyang.ac.kr/file/download.do?menu=boardfile&file_no=3798)을 대조했다. d6e-adiga-2027-203-hum 및 nat에 한정한다. 서울·ERICA 2028 시행계획은 유지한다.

- 국어·수학·탐구는 인문 315·270·225, 상경 315·315·180, 자연 225·360·225로 이미 수능 90%가 적용돼 합계 810이다. 1,000점 척도 영어와 한국사에만 0.9가 빠졌다. 영어 최고 100→90, 한국사는 인문·상경 4등급 및 자연 5등급부터 등급당 0.09 감점이다. 학생부종합평가 100점은 별도다. 기존 910과 선발 총점 1,000의 차이 90을 보충하지 않는다.
- 과탐 가산 후 상·하 1.2·0.8배. 수능 기본 900점, 자연 가군 1% 902.25점, 나군 3% 906.75점, 간호 900점. 종전 910·912.25·916.75를 재현해 교정했다. 국수 119·129, 탐구 사86·과92, 영2·한2 독립 계산과 격리 결과는 인문 가 821.890100, 자연 가 834.965245다.
- [원문 대조표](assets/app96-d6-20261224/sources-r6.csv) 17행에 비공개 위치·판본·쪽·SHA256·검증 유형을 구분했다. 7개교 15표 1,515셀 일치, 이 중 R5 6표 606셀. 이화 5건·중앙 2건 공식 예시와 확정표 입력을 분리했다. 경인교대는 HWP 멤버·압축본과 기존 뷰어 표를 사용했다. 원문과 변환표 원본은 Git 밖의 기존 권한을 유지한다.

### 환산과 입결의 실제 증가분

- [정량 274전형](assets/app96-d6-20261224/quantitative.csv) 완전 213(+0), 부분 54→55, 혼재 2, 총점 미연결 5→4. 2027 완전 93/106, 2028 완전 118/166, 나머지 2건 기존 범위. R5 분모와 기존 완전 범위를 보존했다. [필수 대학·캠퍼스](assets/app96-d6-20261224/required.csv) · [전형별 규칙과 출처](assets/app96-d6-20261224/rules.csv) · [상세 목표](assets/app96-d6-20261224/restricted.csv) 944/944 · [캠퍼스 대조](assets/app96-d6-20261224/campus-audit.csv) 850/854. 전체 1,263→1,279규칙 중 규칙 또는 경로가 달라진 19건을 분리하고 동일한 경로의 R5 검증을 재사용했다.
- 잔여 61건의 R6 주원인은 D 일부 근거 부족 49, E 접근 실패 3(DGIST 2·인하 1), F 향후 공지 1, G 지원자 모집단 8(서울대 최고·최저 2, 전북대 적격자 평균·확정판 6)이다. A 기술 미구현·B 표 미구조화·C 기존 엔진 미연결·H 정량식 없음으로 확인된 잔여 주원인은 각 0이다. 현 보유본에서 추가 근거가 필요한 경우 D로 관리한다. KAIST·UNIST의 공지 예고만으로 현재 미발표를 확정하지 않았다.
- R4 내부 33 중 R5에서 3건 완전, 나머지 30건은 D 29·E 1이다. CSV의 R4 잔여 구분·R5 상태와 R6 잔여 구분·세칙·대조 문서를 함께 본다. 연세 B군 학점당 단가, 숭실 표준점수 분모, 서울여대 PDF 23쪽 결석 2회 초과 시 감점 기산점, 성신 졸업자 9등급 점수 등은 자료 내에서 확정할 수 없다. 미확보 표의 존재·미발표를 단정하지 않는다. 새 공식 근거가 확인되는 범위에서만 재개한다.
- 서강대 2028 나군 농어촌 시행계획 20·32·33쪽은 국수 128·135에 1.2·1.4와 반대 조합 중 큰 342.6, 영어 3등급 48.5, 한국사 5등급 49.5를 표시한다. 최저 미충족을 유지하고 탐구 변환표 공지 전에는 총점을 내지 않는다. 미연결은 서울교대 3건(5쪽 266.7×3과 800 경계·분모), 서울시립대 1건(10·21쪽 고교추천과 지역균형선발 명칭·석차표)이다. 혼재는 가천대 6/10 규칙과 단국대 3/4 규칙 완전. 가천 상위 과목 제외·동점 순서와 단국 의치약 표준점수 분모를 추정하지 않는다.
- [공식 입결 비교](assets/app96-d6-20261224/comparison.csv) 23→27개교, 2,884→3,096경로, 5,706→6,970지표. 2026 어디가의 2025 결과 con_42에서 경상국립 91·전남 83·전북 25·제주 11경로를 연결했다. 최종등록자 50%·70% 위치 학생의 국어·수학 백분위와 영어 등급 1,260개는 해당 연도 수능 성적표 입력용이다. 각 과목의 독립 컷으로 해석하지 않는다. 소수 모집·동점·불완전 자료·실기 혼재 등 모호한 행은 제외했다.
- 한국외대 글로벌 SW인재 con_22의 5교과 산술평균 2경로 4지표로 A/B 내신 4,901→4,905. 기존 교과식 94, 동일 기준 성적표·평균 197 유지. C 공식 환산점수 514 유지. 경북 176의 정성 요소, 건국 156의 총점 1,000과 교과 700, 외대 182의 원점수 구간을 임의 변환하지 않는다. 동일 기준이 없으면 조회 전용·비교 불가로 두고 비교 수치에서 제외한다. 5·9등급 변환과 합격 예측은 없다.
- 신규 212경로는 d6compare_r6_cases.py에서 실제 격리 인증 RPC로 비교했다. d6_review_cases.sql의 목표 등록→대학 한정 조회→연도·전형·단위 선택→비교와 이력 미저장을 확인했다. 정시 281사례와 계획 34규칙 통과. R4의 성적 저장·재산출·홈·M9 실제 PDF 여정은 기존 근거를 유지한다. 이전 결과와 비교하고 기존 내신·수능 LAB에 돌아가는 경로를 유지하며 환산점수에서 약한 단원을 역추정하지 않는다. 재방문·구독 의향은 아직 사용자 검증 전이다.
- 저장 정책은 본인 인증 범위의 기존 원장·revision·샘플 모집단·출처를 유지한다. 비교 입력과 결과를 현 목표의 성적이나 지원 결과로 저장하지 않는다. 추가 원장·개인정보 로그를 만들지 않고 기존 탈퇴·철회 경계를 보존한다. [화면·표 체크섬](assets/app96-d6-20261224/SHA256SUMS). 다음 독립 검토 범위는 위 10건, 신규 16개 입결 규칙, 서강 부분식, 설치·철회 차이로 한정한다.
