# 신규 무료 첨삭권 2개 정책 — 2026-11-25

현재: 2026-12-07 무료2 운영 DB 적용 DONE. WEB도2개 안내 배포 DONE, 실제 가입 UI/스토어 업데이트 NOT_TESTED. 아래11/25 결과는 당시 이력이며 최신 운영 결과는 마지막 절을 따른다. 기존 회원·원장 변경0, 실결제/환불0. 이 문서는 [기존 G1 계약](essay-lab-server-transactions.md)과 [베타 안내](essay-beta-credit-design-20261027.md)의 신규 지급 수량만 후속 변경한다.

## Owner 결정과 단일 기준

신규 지급 대상만2개. 기존3개 지급/잔액/소진 이력 보존, 소진 회원 추가 지급 없음. 유료 가격과 무료 재첨삭 유지. 기존 재가입 방지 namespace `essay_signup_3_v1`은 수량이 아닌 identity 계약이므로 바꾸지 않는다. 기존 사용자의 잔액을2로 제한하지 않는다.

실제 프로젝트 `stlhijzpjfgwwdgunlsd`에서 lifecycle enabled=true 확인. 운영 함수 원본·권한은 [preimage](https://github.com/LC3808/legendstudy-app/blob/fee6af5237dfcf5a8ff05aceea6ed69feaeb4f9c/supabase/candidates/signup_credit_two_20261125/preimage.json)에 보관했다. 실제 지급은 `account_benefit_claim(uuid,jsonb)` 및 legacy `credit_profile_signup()`/`essay_claim_signup_credit()`의 서버 경로다. APP/WEB은 지급 RPC를 호출할 뿐 수량을 결정하거나 별도 원장을 만들지 않는다.

새 비공개 `essay_private.credit_signup_grant(uuid,text)`에 신규2개를 집중한다. 기존 grant가 있으면 소진 여부와 관계없이 해당 ID를 반환한다. 이 보호 없이 수량만3→2로 바꾸면 기존 grant의 idempotency payload 충돌이 발생한다. 기존 `credit_post_grant`의 비교·잠금·고유 제약은 그대로 둔다. 새 reason은 `signup_bonus_v2`, 기존 사유는 보존. 기존 eligibility/identity marker/claim 권한은 유지한다.

## 변경 파일과 화면 조사

| 영역 | 실제 수정 및 결과 |
|---|---|
| DB | `supabase/migrations/20261125125051_signup_credit_two.sql`, 같은 내용의 candidate install. 내부 helper 추가·지급 진입점3개 연결 |
| WEB | `src/lib/pricing.ts`의 표시 기준2. 요금/환불/약관이 재사용. `legal-documents.ts` 기존 지급분 보존·소진 재지급 없음 명시 |
| WEB LAB | `essay-beta-credit.tsx`가 표시 기준을 import; 고정3 제거, 베타·유료·무료 재첨삭 별도 정책 유지 |
| WEB 관리자·이력 | `credit-display.ts`가 v2를 신규 가입 무료로 표시, 실제 delta/잔액 유지 |
| APP | release88 작업 트리 `lib/features/credits/essay_beta_credit.dart`의 안내2 및 기존 잔액 보존, 해당 테스트 변경 |
| 기타 | 온보딩/마케팅/구매/FAQ 검색: 해당 무료 수량 안내는 위 WEB 공통 정책에서 파생. 유료3회 상품·실제잔액 fixture의3은 변경하지 않음 |

APP 배포 기준은 main보다 앞선 `08345b69`의 `codex/operations-commercial-20261113`이며 그 체크아웃에 수정했다. WEB 기준 `4e865437`, SQL/Wiki 기준 `7ad4be95`. 최종 변경 commit은 각 저장소 Git 기록을 확인한다.

## 구버전 호환성

양 스토어1.0.6/build88에는 베타 안내의 고정3개 문자열이 있다. 종료된 베타 배너는 현재 노출되지 않지만 이미 배포된 바이너리 문구를 WEB 배포로 바꿀 수 없다. 이번 Flutter 변경은 다음 스토어 업데이트에 포함한다. 구버전 balance DTO와 거래 type `signup_bonus`는 그대로이므로 신규2/기존3 실제 잔액과 이력은 읽을 수 있고 수량 clamp는 없다. 서버 reason v2 추가로 앱의 거래 type 표시 계약을 바꾸지 않는다.

DB 적용 후 WEB 요금/약관 안내와 기존 공지 기능으로 신규 지급2·기존 지급분 유지 정책을 안내하는 것이 구버전 대응안이다. 이번에 공지 게시/스토어 제출/강제 업데이트는 실행하지 않았다. 구버전 실기기 신규 가입 E2E는 NOT TESTED이며 정책 전환 후 정상 신규 가입을 읽기 검증할 수 있다. 운영 계정을 테스트 목적으로 만들거나 지급하지 않았다.

## 보존 검토 일곱 질문

1. 사실은 당시 grant/ledger 수량·사유·생성 시각이며 미래 정책과 분리한다.
2. 원장·원 grant ID/사유를 보존해 당시 지급을 재현한다.
3. 기존 row UPDATE/DELETE/backfill 없음. 미래 helper 수량만 변경한다.
4. 기존 auth subject 및 identity marker namespace를 유지해 재가입 중복 지급을 막는다.
5. 이용권 entitlement 사실이며 Learning/Decision/Outcome 평가 자료를 변경하지 않는다.
6. 새 개인정보 수집·retention 변경 없음. 기존 server/authenticated 권한과 내부 helper 최소 권한 유지.
7. 잔액은 원장 파생값 그대로; 표시 정책2를 과거 원장 사실에 덮어쓰지 않는다.

## 검증 결과

- 신규 SQL 합성 PostgreSQL17: **24 PASS**. 신규2, 기존3/소진0, lifecycle/legacy, 동시4회, marker 재가입, 권한 거절, 기존 원장 해시, 유료10, 미래3 원복 후 과거2 보존. 비슈퍼유저 postgres와 운영형 SET/CREATE ACL로 실행했다. 실제 운영 인증 E2E 대체는 아니다.
- 기존 결제 이후 G1 **84 PASS**: 유료 및 무료 재첨삭 계약 회귀. 기존 baseline migration 검증이며 새 migration 통합24와 구분한다.
- WEB/Finance/결제 관련 **12 suites 288 PASS**, 최종 가격·약관·credit 관련 **5 suites 101 PASS**(서로 중복 가능, 합산하지 않음). Node22 사용. TypeScript/ESLint 및 webpack production build PASS. Turbopack는 기존 node_modules 외부 symlink 제약으로 실패하여 공식 webpack 옵션으로 검증했다.
- Flutter credit **21 PASS**, 변경 파일 analyze PASS. Store build/실기기/배포 UI NOT TESTED.
- 운영 읽기 전후(21:58:13→22:05:03 KST) grant938/ledger1057 건수 및 전체 row hash 동일. signup923건 모두 기존3/v1. [기준값](https://github.com/LC3808/legendstudy-app/blob/fee6af5237dfcf5a8ff05aceea6ed69feaeb4f9c/supabase/candidates/signup_credit_two_20261125/production-before.json). helper 미설치 재확인. 실제 학생 원장 변경0.
- Toss LIVE·Finance 설정 및 Worker 엔진 수정0. 결제/환불 실행0. 자연 갱신을 유발하는 운영 인증 상태 호출 없음.

## 적용·승인·원복

[Owner SQL 패키지와 정확한 순서](https://github.com/LC3808/legendstudy-app/blob/fee6af5237dfcf5a8ff05aceea6ed69feaeb4f9c/supabase/candidates/signup_credit_two_20261125/README.md): precheck→install 전체1회→postcheck. Migration과 install을 중복 실행하지 않는다. 함수 hash/owner/ACL drift 시 중단, 기존 이력 hash 및 임시 권한 원복 검증을 단일 transaction에서 수행한다. 운영 기존 회원을 호출해 테스트하지 않는다.

AGENTS §4와 이번 Owner 지시에 따라 **DB 적용 승인 및 Owner 실행이 남았다**. 승인 전 운영 DB 변경 금지. SQL 성공 확인 후 WEB을 배포해 지급3/안내2 불일치를 방지한다. WEB 운영 배포·브라우저 확인은 따라서 아직 수행하지 않았다. APP은 다음 별도 스토어 업데이트에 포함한다.

rollback은 미래 지급만3으로 복구하고 기존2/3 이력을 보존한다. 예전 함수 전체를 복원하면 이미2개 받은 계정의 재호출 충돌이 생기므로 호환 wrapper를 유지한다. 실제 원복도 Owner 결정 후 수행한다. 신규 정상 가입이 조사 이후 발생하면 과거 전체 건수를 강제로 복구하지 않는다.

## 2026-12-07 — Owner 승인 후 무료2 운영 적용

**운영 DB DONE / WEB 표시 불일치 PARTIAL / 실제 가입·재로그인 UI NOT_TESTED.** Owner가 신규 가입 무료2 변경의 직접 운영 적용·검증을 승인했다. 기존 `fee6af5237`의 install/Migration 원문을 SHA256 `8b94bb4cfa0a4669e2e47ec068e870eef1d65099c13f048e7bd43f52ec8cdda2` 그대로 재사용했다. 사전 함수6개 body/owner/ACL 검사가 통과했고 당시 signup 1,073건 모두3개, helper 미설치였다. 동일 승인 재요청 없이 단일 transaction 적용; 사후 확인 **2026-12-07 20:47:44 KST**. `20261125125051_signup_credit_two` 이력 등록 확인(설치 SQL 재실행0).

변경: private `credit_signup_grant(uuid,text)` 신규2 및 기존3 진입점 연결. 원 grant 반환·소진 후 재지급 방지·`essay_signup_3_v1` 재가입 방지 namespace 보존. RPC ACL/owner/security/search_path 및 임시 권한 원복 검사 PASS; helper anon/authenticated/service_role 직접 실행 차단.

보존: credit_accounts1,075 / grants1,088 / transactions1,211 / payment_events50 / payment_orders23 / payment_operations13 — 적용 전·후·검수 롤백 후 전체행 해시 동일. 기존 회원 잔액/무료지급/원장/결제 UPDATE·DELETE 없음. 운영의 합성 신규2계정을 단일 트랜잭션에서 기존 lifecycle 역할로 호출해 신규2개·원장1건, 중복 worker claim, authenticated 본인 claim, 인증주체 해제·재설정 후 claim, 같은 marker 다른계정 재가입0건 확인. **모든 검수 쓰기 ROLLBACK, auth 검수잔존0**. 이는 실제 운영 함수/권한 검증이며 이메일가입·실제 JWT 재로그인/UI E2E로 확대하지 않는다.

[운영 검증 영수증](../supabase/candidates/signup_credit_two_20261125/production-applied-20261207.json) · [롤백 전용 검수 SQL](../supabase/candidates/signup_credit_two_20261125/production-runtime-rollback-20261207.sql). 기존 미래 지급3 원복 SQL 준비, 실행0. 실제 기존 사용자 대상으로 지급 호출하지 않음.

**표시 잔여:** 운영 공개 `https://lab.legendstudy.com/pricing` HTML에는 여전히 **신규 가입3 이용권 무료**. 따라서 WEB·DB 일치 FAIL. APP 후보는2개 안내와 실제 지급이 일치하지만 출시88의 고정3 문구는 기존 바이너리이며 신규 출시까지 남는다. 이번 DB 승인으로 WEB/APP 배포·배지/삭제ACK 전환은 실행하지 않았다. 다음 작업은 기존 WEB 무료2 준비본의 정책 문구 반영 및 공개 응답 재검증; 신규 개발/정책 재승인 문제와 구분한다.

## 2026-12-07 — WEB 무료2 안내 운영 배포 완료

**WEB·DB 신규 지급2 일치 DONE.** Owner의 WEB 수정·배포 승인에 따라 기존 준비본 `712ff3a`가 포함된 실제 운영 소스 `513e641`을 재사용했다. 공통2·베타 가입안내·기존 지급분 보존·v2 이력표시는 기존 구현 그대로, `제공 예정/NOT_IMPLEMENTED` 표시만 실제 활성 상태로 정정했다. WEB source **dd71b63fe7c57264c3375e250fdab467dea4186f**, Production **224662a3-98c7-4e7f-9e42-28706965c6e0**, 배포 성공 **2026-12-07 21:11:14 KST**. 기존 Wrangler 인증 자동갱신으로 접근 복구; Finance/Registry Secret 교체0.

- 운영 `https://lab.legendstudy.com/pricing/`, `/terms/`, `/refund/` HTTP200·신규2 표시 PASS. 약관 기존지급분·잔량보존·소진후재지급없음 PASS. `/essay-lab/` HTTP200, 가입안내 component 기존2 및 실제 배포 manifest 연결 PASS. 종료 베타 dialog를 강제로 열거나 실사용자의 상태를 변경하지 않았다. 로그인 후 dialog 수동 UI는 NOT_TESTED.
- 관련4 suites **81 PASS**, TypeScript·ESLint·webpack production build·Pages Functions compile PASS. 기존 준비본을 전면 재개발하지 않았다.
- 대상 밖 정적자산2723개 보존, 기존 hash 자산 덮어쓰기0, 전체 manifest 계획일치, Functions source변경0·라우팅동일, Production/Preview 설정동일. DB는 읽기만 수행했고 실제 신규2 helper 활성 확인. credit계정1075/grant1088/원장1211/payment_events50/orders23/operations13 전체행 해시 이전 적용 전과 동일. 기존회원잔액·지급이력·결제 변경0.
- APP 배포·스토어제출·배지지급·삭제ACK전환0. APP 후보2 안내 유지, 이미 출시된88 고정문구는 이번 WEB 배포로 변경되지 않는다.

[WEB 운영 검증 영수증](evidence/signup-two-web-production-20261207.json). WEB 소스·배포 스크립트 commit/push 완료. 무료2 DB의 기존 위절 운영 검증을 재사용했으며 운영 회원에게 재지급 호출하지 않았다. 이전 불일치 보고는 위 배포로 해소됐다.

## 2026-12-07 — Owner 종료 확인 및 QA 이관

Owner가 공식 Wiki `6cafe70c`의 DB DONE·WEB DONE·기존 회원 보존 PASS·중복 지급 방지 PASS를 확인하고 무료2 정책 변경 개발 과제를 **CLOSED** 처리했다. SQL 재작성·Migration 재실행·반복 조사·동일 범위 승인 재요청을 하지 않는다. 실제 로그인 후 안내창 및 APP 표시만 [통합 릴리스 실기기 QA](task03-result-ux-20261111.md#2026-12-07-무료2-종료-후-출시-잔여-작업)로 이관하며 개발 과제를 재개하지 않는다.
