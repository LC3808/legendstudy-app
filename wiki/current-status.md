# Current Status

12/23 [APP95 최종](app-release-89-preparation-20261125.md#app95-v4-20261223) Android 출시·iOS 심사 대기 기록, 12/24 등록 보고·재확인 대기 · [v4·WEB](task03-result-ux-20261111.md#카탈로그-v4-20261223) · [PDF](operations-commercial-20261113.md#pdf-1425-20261223) 운영 반영 완료.

12/23 [입시 C0](internal-lab-phase0-20261212.md#입시-c0-20261223) DONE · [V2](internal-lab-phase0-20261212.md#track-c-v2-20261223) PARTIAL. 운영 DB QA 전용·사후검사·APP SDK↔WEB PASS. 실기기 NOT_TESTED. 후보 53,357항목·208시리즈. 공개 OFF.

[M9 17,081](app67-learning-integration-20261111.md#m9-연습-20261224) PARTIAL · 실계정·운영 보류 · [최종리뷰](app96-final-review-claude-20261224.md) P0 0·P1 8.

12/24 [D6 R3](internal-lab-phase0-20261212.md#track-d6-r3-20261224) [설치](app-release-89-preparation-20261125.md#app96-track-d6-r3-20261224) PARTIAL · 완전 195/273 · 목표 944/944 · 운영·실계정 HOLD.

[index](index.md) · [정상화 절차/검사 한계](project-cross-review-20261125.md).

[12/12 사업 전략](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄): 무료우선·통합후공동출시·신규구독HOLD.

**내신 LAB PARTIAL** [성적·목표 ON, WEB 배포](internal-lab-phase0-20261212.md#app93-2026-12-16). [APP94 실물 8쪽·23문항, 겹친 필기 PARTIAL](internal-lab-phase0-20261212.md#app94-문서-정제-20261218). [학원 콘텐츠 파트너](internal-lab-system-spec.md#학원-콘텐츠-파트너-20261218) 설계 · [학원 공통 설계·결제 HOLD](internal-lab-system-spec.md#학원-교재-확장-20261218) · [실물 서비스 v5](internal-lab-phase0-20261212.md#실물-서비스-v5-20261218) → [실물 무인 처리 v4](internal-lab-phase0-20261212.md#실물-무인-처리-v4-20261218) → [실물 AI 판독 v3](internal-lab-phase0-20261212.md#실물-ai-판독-v3-20261218) → [정제 v2·자동본 배포 보류](internal-lab-phase0-20261212.md#실물-분할과-재조판-v2-20261218). 기존 DB 적용·증분 배포 대기. 운영 메뉴·유료 AI OFF.

12/18 DONE [6개년](task03-result-ux-20261111.md#6개년-20261218) 운영 90회 채점·등급 각 1913/1913. [Student 360](admin-data-task11.md#데이터별-조회-20261218) DB·WEB 배포. Chrome CSV PASS. APP93 RPC 보완 43 PASS.

**자료 찾기** [시험명 수정](ingestion.md#자료-찾기-시험명-20261216) 2c2b1d28 APP93 포함.

[급식](app-release-89-preparation-20261125.md#app92-급식-최종-20261215) ON, 알림 OFF. APP96 심볼 후보·줄바꿈 DB HOLD.

[앱 KPI](app-usage-analytics-implementation-20261115.md) 회원RPC·WEB 운영. GA4 기기검수 대기.

## 2026-12-12 오답노트

[APP91 출시 DONE](app-release-89-preparation-20261125.md#2026-12-12-app91-정식-출시-완료): 양OS1.0.9(91) RELEASED·12/12 Owner확인. 운영APPLIED·핵심34PASS 보존. 배포후검증은별도운영 PARTIAL/NOT_TESTED. 콘텐츠160/READY685·premium설계보존.

## 2026-12-06 학습 배지·모의고사 성적 통합

**PARTIAL — 출시 잔여 QA/운영 관측.** [성적](task03-result-ux-20261111.md): 90시험1913조합. Android계정격리/6건복원PASS·업데이트/iPhone잔여NOT_TESTED. [배지](study-badge-system-v1-design.md#2026-12-08--owner-정책-확정-및-운영-off-설치): 30명82개/기간48보존. [22:48 활성화](study-badge-system-v1-design.md#2026-12-08-자동-지급-및-신규-알림-운영-활성화):H·2분cron·G알림ON,24h720회성공·신규0·지급E2E미검증. [삭제ACK전환](notification-loading-fix-20261111.md#2026-12-08--토큰-ack-운영-전환): v39/tokenV2ON, 정상수신11/ACK11/pending0;15분/1h/24h PASS·23514/ACK실패0. 무료2CLOSED, 대학심볼/Evolution/essay_growthHOLD. APP89보존, 양기기QA1.0.8(90), 당시 앱배포/Store제출0(현재APP91출시는아래확인). [APP90 최종 폴리싱](student-activation-ui-20261130.md#2026-12-08-app90-최종-정보-위계-폴리싱): 양OSQA/정식서명BUILT·시각승인PASS·업데이트잔여·Claude2종료. [최종 출시 게이트](app-release-89-preparation-20261125.md#2026-12-08-app90-최종-출시-차단-항목-정리).

## 2026-12-02 학생 활성화 제품 검수

**대학 심볼 배지 HOLD — Owner 결정 유지.** 시안 미승인·확대 보류, 개발 후보 보존, 운영 변경 0. 학습 성취 배지와 통합알림센터 작업은 유지한다. [결정](student-activation-ui-20261130.md#2026-12-02-owner-대학-심볼-배지-보류) · [원문](history/status-checkpoints.md#2026-12-02-학생-활성화-제품-검수).

## 2026-12-01 알림 복구·A 전환 준비

[B 조회복구 DONE](notification-loading-fix-20261111.md#2026-12-01-b-운영-복구-종료-및-a-최종-전환-패키지) 유지(재적용금지). A는2026-12-08 Owner승인으로Supabase tokenV2/v39전환·정상수신10건ACK완료. 기존Cloudflare403은별도이며이번배포대상이아님. [실제운영전환·관측](notification-loading-fix-20261111.md#2026-12-08--토큰-ack-운영-전환) 참조. 24h관측PASS·월간비용절감미검증. APP89/Claude설계/PITRHOLD 보존.

## P0 논술 LAB 운영 장애 — 2026-11-26 22:43 KST Owner 보고

11/26 Owner확인 복구DONE. [상세·후속](finance-auth-renewal-20261117.md), [역사 보존](history/status-checkpoints.md#2026-12-08-registry-복구-상세-상태-보존).

## APP 실제 출시와 다음 후보

[APP93 1.0.11(93)](app-release-89-preparation-20261125.md#app93-2026-12-16) Android/iOS RELEASED (12/18 Owner 확인). 내신 APP94 기출 OCR·정제 미리보기·쪽 누락 안내 c68c86a4 TESTED·미빌드.

## 운영 상태와 DB

- [무료 정책](signup-credit-policy-two-20261125.md).
- Essay Worker: `29f4f6cc-433f-4e8e-8da4-9ca5710f2e71`,11/22 배포·11/25 확인. 관리자 복구/정확 인용 보정 운영, 부분 재생성·신규 상한은 비활성. [런타임](admin-recovery-runtime-fix-20261122.md).
- DB: 프로젝트 stlhijzpjfgwwdgunlsd. [D-Day 설치](admissions-dday-implementation-20261120.md)와 [복구 설치](admin-run-recovery-deployment-20261122.md) 확인. [무료2 SQL](signup-credit-policy-two-20261125.md)은12/7 APPLIED. WEB2 일치확인. 모든 migration이 적용됐다는 뜻은 아니다.
- 결제: Toss LIVE 유지. Finance Worker `d14a757e-5b46-448c-8b66-325d181c2a9f` **11/29 01:00:35 자연주기 새 인증 전환**,active 만료12/6 01:00:35 KST를 Supabase 로그에서 확인(11/30). Worker 버전은11/25 마지막관리확인값이다. [P0 교차검증](finance-auth-renewal-20261117.md). 별도 Pages Registry JWT 만료 장애는 Secret 저장·보존 재배포 후 **Owner 정상 작동 확인으로 복구 DONE**.

## 진행·미완료·승인·다음 작업

12/30 이후 신규 검수 계정 탈퇴 실제 삭제 확인.

1. q1 요청03629605…는 reserved,완료1/2. 복구 연결 수정과 실제 완료는 다르다. Owner 승인 후 직전 잠금·완료문항 해시·이용권0 재확인→기존 복구1회. 이번 실행 없음.
2. **Registry 장애 복구 DONE(Owner 확인)**. 후속: 영향 로그 분석·자격증명 만료 감시/자동 갱신 검토. 운영 적용은 별도 승인.
3. APP91출시DONE. 별도운영: 배포후외부E2E·실사용·업데이트검증. 기존미검증QA·삭제전로컬복원한계는PASS로바꾸지않는다.
4. [무료2 CLOSED](signup-credit-policy-two-20261125.md): SQL재실행·반복조사 금지, 표시 실기기QA만 이관. 배지확정/지급/활성화·삭제ACK전환 완료. 남은 관측·실기기QA는 구분.
5. [품질V1](quality-console-v1-20261125.md) PARTIAL:70요청118문항 대조,내용20요청38문항 검토. Q15 개별 저장·Owner 집계·나머지 내용/Claude 검토 미완료. 새 DB는 exact SQL 준비 후 별도 승인.
6. 아주·인하 자료의 부족 범위와 [통합 후속](integrated-followup-20261125.md) QA. 배지·OCR·수리 확장·Evidence ID는 구현/설계/활성화를 각각 구분한다.

## 개발 기준과 인수인계

- [11/28 개발환경 정리 CLOSED·보존 결과](development-storage-cleanup-20261128.md). 추가 정리 없음.

- 공식 문서와 출시된 APP 기준: `origin/main`. main은 출시88을 포함한다. 이후 Wiki 커밋은 버전 증가나 운영 배포가 아니다.
- 보존APP90: `codex/app90-data-release-20261206`; 출시APP91: `codex/wrong-note-phase2-quality`; 보존 APP89: `codex/operations-commercial-20261113`; 운영/SQL/Worker: `codex/material-service-app-20261022`; WEB 별도 저장소: `codex/lab-admin-operations-20261114`.
- 작업 전 원격 main의 AGENTS/index/current를 읽고 실제 branch/HEAD와 출시 ancestry를 확인한다. 오래된 작업 branch 전체를 APP에 덮어쓰지 않는다.
- 종료 시 작업 결과를 공식 main Wiki에 선택 통합하고 원격 일치 검사를 한다. 다른 기능의 미커밋 변경을 섞지 않는다.

## Daily Sync status

자료 운영은 [closeout](materials-final-closeout-2026-09-27.md) 보존. [Taxonomy15fe19c2 HOLD](day-9-subjects-taxonomy.md#2026-12-11--과거-taxonomy-확장-후보-hold): seed/병합 금지.

## 과거 상태

[이전 상태](history/status-checkpoints.md#pre-normalization-release-branch-status--2026-11-25) · [정책](decisions.md) · [이력](log.md)

## 검사 입력 (동일 문서의 구조화된 요약)

자동 검사 범위는 Wiki·Git 정합성이다.

<!-- handoff-status -->
```json
{
  "wiki_branch": "main",
  "last_verified": "2026-12-23",
  "release_record": "pdf-white-screen-hotfix-20261117.md",
  "candidate": {"source":"351d08d1250045115732734589776a16af24052f","branch":"codex/app-next-20261223","version":"1.0.13","build":95,"platform":"ios","state":"SUBMITTED","release_state":"UNRELEASED","evidence":"app-release-89-preparation-20261125.md"},
  "unreleased": ["iOS95 심사 대기","시험지·AI·프리미엄 HOLD"],
  "web": {"source":"fa96a06d2349a117a1085e60e0dd373a858d2923","deployment":"c48af388-25fd-4e17-bcf5-2e591eefa63e","state":"DEPLOYED","evidence":"suneung-lab-manual-score-input-ui-2026-12-16.md"},
  "worker": {"essay_version":"29f4f6cc-433f-4e8e-8da4-9ca5710f2e71","finance_version":"d14a757e-5b46-448c-8b66-325d181c2a9f","evidence":"project-cross-review-20261125.md"},
  "db": "무료오답20261212050511 APPLIED·postflight PASS_SCOPED;38응시/461발생/339고유/3해시불변. 기존배지H·cron·G ON보존 · 개인백분위/KPI·수능 직접입력·내신 성적/목표 APPLIED · v4 채점3952·PDF2270 ON",
  "payment": "Toss LIVE 유지,이번 변경0",
  "finance": "11/29 01:00:35 새 인증 전환;active 만료12/6 01:00:35 KST;11/30읽기성공;CF내부로그 NOT_TESTED",
  "development": {"app":"codex/app-next-20261223","backend":"codex/app94-exam-backend","web":"codex/expanded-catalog-20261223"},
  "work": ["APP94 81d785e0/932ce62d/a53fa9d4 운영 DB·Storage 적용, 상시 Worker 대기","내신A/B/C SQL318·Rule98 근거보존·소비자UI개선·APP91보존","APP90 잔여 실기기QA/복원/동일앱업데이트 NOT_TESTED","배지/삭제ACK24h PASS; 신규지급E2E NOT_TESTED","품질 Q15/Owner 집계"],
  "blocked": ["APP95 실기기·저장 E2E NOT_TESTED","과거 Android 삭제 전 로컬 원본 복원 불입증"],
  "approval": ["공식 내부테스트 업로드/운영앱 업데이트 설치","q1 실제 복구","부분 재생성/상한 활성화","Q15 DB/Owner 역할 계약","프리미엄 콘텐츠 공개/구독 활성화 별도"],
  "next": ["iOS95 출시 확인","12/30 이후 탈퇴 삭제 확인","국어·영어·수학 실제 시험지 및 수업 자료 A/C 비교, Storage·기기·Worker 연동"],
  "release_record_scope": "APP88 baseline, see current_store_release",
  "current_store_release": {"platforms":{"android":{"version":"1.0.13","build":95,"state":"RELEASED"},"ios":{"version":"1.0.12","build":94,"state":"RELEASED"}},"build_source":"RELEASE_CONFIRMATION_PENDING","evidence":"app-release-89-preparation-20261125.md"}
}
```
