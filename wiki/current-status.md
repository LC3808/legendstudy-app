# Current Status

공식 기준: **LC3808/legendstudy-app origin/main:wiki/**. 검증 시점·범위를 구분한다. [index](index.md) · [정상화 절차/검사 한계](project-cross-review-20261125.md).

[APP90 디자인·실기기 이력](student-activation-ui-20261130.md#2026-12-08-precision-neon-최종-확정-및-출시-검증) 보존. 최신 출시는 아래 APP91 항목 참조.

[내신 Phase1 PARTIAL](internal-lab-phase0-20261212.md#phase-1-transcript-tables--2026-12-12): 표OCR·교차검산·연구Import. 운영0·기기검증잔여·셀티HOLD.

## 2026-12-12 오답노트

[무료 오답 출시 PARTIAL](task03-mixed-scoring-20261111.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보): 운영APPLIED·38응시/461발생/339고유/성적해시불변. 핵심34PASS·양OS1.0.9(91)정식BUILT/미업로드. Owner출시우선·외부E2E배포후. ClaudeCLOSED·기술160/READY685·premium설계보존.

## 2026-12-06 학습 배지·모의고사 성적 통합

**PARTIAL — 출시 잔여 QA/운영 관측.** [성적](task03-result-ux-20261111.md): 45시험932조합·등급914/E18 보존. Android계정격리/6건복원PASS·업데이트/iPhone잔여NOT_TESTED. [배지](study-badge-system-v1-design.md#2026-12-08--owner-정책-확정-및-운영-off-설치): 30명82개/기간48보존. [22:48 활성화](study-badge-system-v1-design.md#2026-12-08-자동-지급-및-신규-알림-운영-활성화):H·2분cron·G알림ON,24h720회성공·신규0·지급E2E미검증. [삭제ACK전환](notification-loading-fix-20261111.md#2026-12-08--토큰-ack-운영-전환): v39/tokenV2ON, 정상수신11/ACK11/pending0;15분/1h/24h PASS·23514/ACK실패0. 무료2CLOSED, 대학심볼/Evolution/essay_growthHOLD. APP89보존, 양기기QA1.0.8(90), 당시 앱배포/Store제출0(APP90출시는아래최신확인). [APP90 최종 폴리싱](student-activation-ui-20261130.md#2026-12-08-app90-최종-정보-위계-폴리싱): 양OSQA/정식서명BUILT·시각승인PASS·업데이트잔여·Claude2종료. [최종 출시 게이트](app-release-89-preparation-20261125.md#2026-12-08-app90-최종-출시-차단-항목-정리).

## 2026-12-02 학생 활성화 제품 검수

**대학 심볼 배지 HOLD — Owner 최신 결정.** 현재 시안 미승인/DESIGN_REJECTED, 추가 디자인·전체 대학 확대·출시 반영 보류. 개발 후보는 보존하며 삭제/운영 적용하지 않는다. 학습 성취 배지·통합알림센터의 기존 작업은 유지한다. [보류 결정](student-activation-ui-20261130.md#2026-12-02-owner-대학-심볼-배지-보류). 기존 [V3·대학후보 근거](student-activation-ui-20261130.md#2026-12-02-v3-및-university-collection-동시-출시-후보)는 당시 상태이며 대학 디자인 진행 근거로 사용하지 않는다. Catalog25·APP89 산출물·무료2정책 조건 보존, 대학배지 운영변경0. 재개는 Owner 별도 결정 후.

## 2026-12-01 알림 복구·A 전환 준비

[B 조회복구 DONE](notification-loading-fix-20261111.md#2026-12-01-b-운영-복구-종료-및-a-최종-전환-패키지) 유지(재적용금지). A는2026-12-08 Owner승인으로Supabase tokenV2/v39전환·정상수신10건ACK완료. 기존Cloudflare403은별도이며이번배포대상이아님. [실제운영전환·관측](notification-loading-fix-20261111.md#2026-12-08--토큰-ack-운영-전환) 참조. 24h관측PASS·월간비용절감미검증. APP89/Claude설계/PITRHOLD 보존.

## P0 논술 LAB 운영 장애 — 2026-11-26 22:43 KST Owner 보고

11/26 Owner 정상 작동 확인으로 DONE. [당시 상세·QA 한계](history/status-checkpoints.md#2026-12-08-registry-복구-상세-상태-보존) 보존. 영향 분석·만료 감시는 후속이며 신규 운영 적용 별도 승인.

## APP 실제 출시와 다음 후보

**Android/iOS APP90 1.0.8(90) RELEASED** — 12/12 Owner확인, 이후업로드없음. 제품59aaab2f·산출물보존. Apple공개12/9출시·Google공개1.0.8확인. Android정확한출시일미확인. [실제출시 및 새후보](app-release-89-preparation-20261125.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보).

**후속 APP91 1.0.9(91)**: 무료오답 제품9d668c2d, 양OS정식서명BUILT/UNRELEASED, 운영DB준비완료·Owner업로드절차. [파일·해시](app-release-89-preparation-20261125.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보). 과거APP89/90파일보존. [APP88기록](pdf-white-screen-hotfix-20261117.md)은아래구조화검사의소스기준이력으로만유지하며현재Store버전은current_store_release를따른다.

## 운영 상태와 DB

- WEB: source `dd71b63`/Pages `224662a3` 무료2 안내12/7 배포. 대상외2723자산·API·설정 보존. [배포·검증](signup-credit-policy-two-20261125.md). 개발 CLOSED, 로그인안내·APP표시는 최종QA로 이관.
- Essay Worker: `29f4f6cc-433f-4e8e-8da4-9ca5710f2e71`,11/22 배포·11/25 확인. 관리자 복구/정확 인용 보정 운영, 부분 재생성·신규 상한은 비활성. [런타임](admin-recovery-runtime-fix-20261122.md).
- DB: 프로젝트 stlhijzpjfgwwdgunlsd. [D-Day 설치](admissions-dday-implementation-20261120.md)와 [복구 설치](admin-run-recovery-deployment-20261122.md) 확인. [무료2 SQL](signup-credit-policy-two-20261125.md)은12/7 APPLIED. WEB2 일치확인. 모든 migration이 적용됐다는 뜻은 아니다.
- 결제: Toss LIVE 유지. Finance Worker `d14a757e-5b46-448c-8b66-325d181c2a9f` **11/29 01:00:35 자연주기 새 인증 전환**,active 만료12/6 01:00:35 KST를 Supabase 로그에서 확인(11/30). Worker 버전은11/25 마지막관리확인값이다. [P0 교차검증](finance-auth-renewal-20261117.md). 별도 Pages Registry JWT 만료 장애는 Secret 저장·보존 재배포 후 **Owner 정상 작동 확인으로 복구 DONE**.

## 진행·미완료·승인·다음 작업

1. q1 요청03629605…는 reserved,완료1/2. 복구 연결 수정과 실제 완료는 다르다. Owner 승인 후 직전 잠금·완료문항 해시·이용권0 재확인→기존 복구1회. 이번 실행 없음.
2. **Registry 장애 복구 DONE(Owner 확인)**. 후속: 영향 로그 분석·자격증명 만료 감시/자동 갱신 검토. 운영 적용은 별도 승인.
3. APP91 Owner업로드/심사/공개확인 및 배포후외부E2E·실사용·업데이트검증. 기존미검증QA·삭제전로컬복원한계는PASS로바꾸지않는다.
4. [무료2 CLOSED](signup-credit-policy-two-20261125.md): SQL재실행·반복조사 금지, 표시 실기기QA만 이관. 배지확정/지급/활성화·삭제ACK전환 완료. 남은 관측·E18·실기기QA는 구분.
5. [품질V1](quality-console-v1-20261125.md) PARTIAL:70요청118문항 대조,내용20요청38문항 검토. Q15 개별 저장·Owner 집계·나머지 내용/Claude 검토 미완료. 새 DB는 exact SQL 준비 후 별도 승인.
6. 아주·인하 자료의 부족 범위와 [통합 후속](integrated-followup-20261125.md) QA. 배지·OCR·수리 확장·Evidence ID는 구현/설계/활성화를 각각 구분한다.

## 개발 기준과 인수인계

- [11/28 개발환경 정리 CLOSED·보존 결과](development-storage-cleanup-20261128.md). 추가 정리 없음.

- 공식 문서와 출시된 APP 기준: `origin/main`. main은 출시88을 포함한다. 이후 Wiki 커밋은 버전 증가나 운영 배포가 아니다.
- 출시APP90: `codex/app90-data-release-20261206`; 새APP91: `codex/wrong-note-phase2-quality`; 보존 APP89: `codex/operations-commercial-20261113`; 운영/SQL/Worker: `codex/material-service-app-20261022`; WEB 별도 저장소: `codex/lab-admin-operations-20261114`.
- 작업 전 원격 main의 AGENTS/index/current를 읽고 실제 branch/HEAD와 출시 ancestry를 확인한다. 오래된 작업 branch 전체를 APP에 덮어쓰지 않는다.
- 종료 시 작업 결과를 공식 main Wiki에 선택 통합하고 원격 일치 검사를 한다. 다른 기능의 미커밋 변경을 섞지 않는다.

## Daily Sync status

자료 운영은 [closeout](materials-final-closeout-2026-09-27.md) 보존. [Taxonomy15fe19c2 HOLD](day-9-subjects-taxonomy.md#2026-12-11--과거-taxonomy-확장-후보-hold): seed/병합 금지.

## 과거 상태

과거 Store BLOCKED/AI OFF/10월 우선순위는 [정상화 전 상태 원문](history/status-checkpoints.md#pre-normalization-release-branch-status--2026-11-25)에 보존했다. 현재 판정으로 사용하지 않는다. 제품 정책은 [decisions](decisions.md), 실제 과거 작업은 [log](log.md)를 따른다.

## 검사 입력 (동일 문서의 구조화된 요약)

자동 검사는 문서/Git 정합성만 확인한다. 외부 운영 사실은 실행·업로드 전에 재확인한다.

<!-- handoff-status -->
```json
{
  "wiki_branch": "main",
  "last_verified": "2026-12-12",
  "release_record": "pdf-white-screen-hotfix-20261117.md",
  "candidate": {
    "version": "1.0.6",
    "build": 88,
    "source": "9d668c2d96519557ddcdd44b52c1f12d69a75b27",
    "branch": "codex/wrong-note-phase2-quality",
    "state": "BUILT",
    "release_state": "UNRELEASED",
    "owner_upload": "NOT_UPLOADED",
    "evidence": "app-release-89-preparation-20261125.md",
    "artifact_version": "1.0.9",
    "artifact_build": 91,
    "version_scope": "version/build는 소스 pubspec; artifact_*는 정식 빌드 override"
  },
  "unreleased": [
    "APP91 무료오답; 운영APPLIED/양OS정식BUILT, Owner업로드·제출대기"
  ],
  "web": {
    "source": "dd71b63fe7c57264c3375e250fdab467dea4186f",
    "deployment": "224662a3-98c7-4e7f-9e42-28706965c6e0",
    "state": "DEPLOYED",
    "evidence": "signup-credit-policy-two-20261125.md"
  },
  "worker": {
    "essay_version": "29f4f6cc-433f-4e8e-8da4-9ca5710f2e71",
    "finance_version": "d14a757e-5b46-448c-8b66-325d181c2a9f",
    "evidence": "project-cross-review-20261125.md"
  },
  "db": "무료오답20261212050511 APPLIED·postflight PASS_SCOPED;38응시/461발생/339고유/3해시불변. 기존배지H·cron·G ON보존",
  "payment": "Toss LIVE 유지,이번 변경0",
  "finance": "11/29 01:00:35 새 인증 전환;active 만료12/6 01:00:35 KST;11/30읽기성공;CF내부로그 NOT_TESTED",
  "development": {
    "app": "codex/wrong-note-phase2-quality",
    "backend": "codex/material-service-app-20261022",
    "web": "codex/lab-admin-operations-20261114"
  },
  "work": [
    "무료오답 운영APPLIED/APP91양OSBUILT;외부E2E배포후. 콘텐츠160/READY685·premium설계보존",
    "APP90 잔여 실기기QA/복원/동일앱업데이트 NOT_TESTED",
    "배지/삭제ACK24h PASS; 신규지급E2E NOT_TESTED",
    "품질 Q15/Owner 집계·E18 별도 보완"
  ],
  "blocked": [
    "현재 무료오답 DB/서명빌드 차단0; 실제실기기/외부E2E NOT_TESTED 배포후",
    "과거 Android 삭제 전 로컬 원본 복원 불입증"
  ],
  "approval": [
    "APP91 Owner 기존 Store 업로드/심사/공개 절차",
    "공식 내부테스트 업로드/운영앱 업데이트 설치",
    "q1 실제 복구",
    "부분 재생성/상한 활성화",
    "Q15 DB/Owner 역할 계약",
    "프리미엄 콘텐츠 공개/구독 활성화 별도"
  ],
  "next": [
    "Owner APP91 AAB/IPA 업로드 및 결과확인",
    "배포후 dedicated계정 Auth/탈퇴HTTP/학습·배지queue·오답실사용·성능검증",
    "콘텐츠검증유형만확대/권리·운영공개별도"
  ],
  "release_record_scope": "APP88 historical source baseline for existing checker; latest public release is current_store_release",
  "current_store_release": {
    "version": "1.0.8",
    "build": 90,
    "source": "59aaab2f0810bdd531911b5ba59e27695a99383c",
    "platforms": {
      "android": "RELEASED",
      "ios": "RELEASED"
    },
    "owner_confirmed": "2026-12-12",
    "ios_public_release_date": "2026-12-09",
    "android_release_date": "NOT_CONFIRMED",
    "evidence": "app-release-89-preparation-20261125.md"
  }
}
```
