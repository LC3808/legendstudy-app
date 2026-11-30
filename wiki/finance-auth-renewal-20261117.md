# Finance 인증 자동 갱신 — 2026-11-17

상태 **DONE — 단계적 운영 적용 완료. Shadow 통과 후 Automatic 활성화·운영 읽기·재시작 복원 확인**. 11/23 자연주기 갱신은 아래 11/25~26 P0 운영 로그 조사로 확인했다. 학생 첨삭 진입 장애는 별도 Registry JWT 만료로 확인했고, 11/26 Secret 저장·보존 재배포 후 Owner 정상 작동 확인으로 복구 DONE이다. 아래 과거 PARTIAL/BLOCKED는 당시 기록이다.
기존 [LIVE 승인·환불 기록](toss-live-owner-qa-preflight-20261115.md)과 [인증 수명 검토](essay-jwt-lifecycle-review-20261023.md)를 계승한다. Owner가 WEB `923f87a` 기준 Worker/DO/Secret/private binding/Shadow 및 Shadow 통과 후 Automatic 전환을 명시 승인했다. 아래 승인 전 준비 기록은 역사적 근거이며 최신 실제 상태는 후속 영수증을 따른다. 실제 결제·환불 시험은 금지되어 수행하지 않았다.

## 기존 계약 및 실제 확인

- Pages `legendstudy-lab` Production → Supabase `stlhijzpjfgwwdgunlsd` REST RPC. Edge Function 발급/검증 구조가 아니다.
- 기존 로컬 발급 스크립트 `/tmp/payment-public-20261117/preflight.mjs`: Owner 보관 EC 키로 JWT 발급, 읽기 검증 후 Secret 교체·Pages 배포. 장기 보존 구현은 이번 WEB `cloudflare/finance-auth/credential.ts`로 이전한다.
- 알고리즘 ES256 / EC P-256, kid는 현재 Supabase JWKS와 대조. issuer `https://stlhijzpjfgwwdgunlsd.supabase.co/auth/v1`, audience `authenticated`, role `essay_finance`, 기존 sub 유지, iat/exp만 갱신. TTL 604800초(7일).
- 서명 신뢰는 Supabase JWT 검증 계층, RPC 실행권은 PostgreSQL ACL이 검증한다. `payment_process`/`payment_support`는 기존 `essay_private.uid()` 검사와 전용 ACL을 유지한다.
- `essay_finance`: login/super/bypassrls 모두 false, 직접 테이블 grant 0. service_role 대체0, SQL/GRANT/함수 변경0.
- 현재 `PAYMENT_FINANCE_TOKEN` Secret 만료 **2026-11-24 18:03:34 KST**. Production LIVE/enabled=true 유지. review TEST 전용 유지.
- 기존/신규 후보 모두 `payment_process(get, 00000000-0000-0000-0000-000000000000)` → HTTP404/PT404. 실제 함수 정의에서 미존재 주문은 잠금·쓰기 전에 예외 종료하는 것을 확인했다. 익명 동일 호출 HTTP401.
- 서명키는 과거부터 Owner 로컬 보안 파일에 존재한다. 승인 전 준비 단계에서는 메모리에서만 사용했다. Owner 승인 후 전용 Worker Secret에 등록했으며 로그/Git에는 저장하지 않았다. Node crypto에서는 허용하던 JWK 사용 메타데이터가 WebCrypto import와 호환되지 않아 EC 숫자·kid를 보존하고 import 속성만 정규화했다. 새 키 생성/회전 없음.
- [비밀 없는 사전검증 영수증](evidence/finance-auth-preflight-20261117.json).

## 방식 비교와 선택

| 방식 | 보안·권한 | 복잡도·안정성 | 만료·복구·배포 |
|---|---|---|---|
| A: Pages 직접 서명 | JWT role 고정 가능하지만 WEB 공격면에 프로젝트 서명권한을 둠 | 단순하나 다중 인스턴스 조율·영속 상태 별도 필요 | 재배포 없이 발급, 서명키 침해 영향이 큼 |
| B: 스케줄러가 Pages Secret 교체 | 서명키와 Cloudflare 설정/배포 권한 모두 필요 | 설정 PATCH·배포·부분 실패를 매번 처리해야 함 | 배포 실패가 갱신 실패가 됨; 이전 배포/Secret 복원 필요 |
| C: Supabase Auth 구조 변경 | 전용 클라이언트/역할 연결 검토 필요; service_role 대체 금지 | 기존 Auth·DB 계약 변경과 추가 운영 검증 필요 | 이번 P0에서는 기존 계약 보존을 우선 |
| **선택: A의 발급을 비공개 전용 Worker에 격리** | WEB에는 서명키 없음, private service binding만 사용. 발급 claims/대상 고정 | 하나의 Durable Object로 전역 직렬화·암호화 영속 상태 관리 | 요청 시 갱신 + alarm/cron 감시. 갱신마다 Secret 변경/재배포 불필요 |

같은 프로젝트 서명키는 **암호학적으로 Finance 역할에만 제한된 키가 아니다**. 전용 Worker의 코드가 role/sub/audience/issuer를 고정하지만, Worker/Secret 관리자 권한이 침해되면 더 넓은 토큰 발급 위험이 있다. 이 때문에 공개 라우트·workers.dev·preview URL을 모두 금지하고 서명키는 Pages에 등록하지 않는다. 신규 Worker에 기존 서명키를 보관하는 행위까지 Owner 운영 승인 범위에 명시한다.

## 구현

WEB 저장소 `cloudflare/finance-auth/`:

- `credential.ts`: 고정 Production issuer/JWKS와 키 일치 확인 → ES256 서명 → 공개키로 자체 서명/claims 검증 → 읽기 RPC 검증.
- `core.ts`: 기존7일 TTL, 남은20%(33시간36분) 이하 갱신. 실패 시 유효한 active 보존, 60/300/900/3600초 재시도(최대1시간). 만료·거절 토큰은 반환하지 않는다.
- `worker.ts`: `FinanceVault` 단일 이름 `production-v1`. 동일 DO의 promise 직렬화로 요청/alarm 경쟁을 방지한다. 새 토큰 검증·영속 저장 성공 뒤 교체. active/previous와 메타데이터는 AES-256-GCM 암호문으로 저장한다. 서명키·암호화키는 Worker Secrets만 사용.
- 정상 alarm 최대1시간, cron15분은 같은 singleton을 깨워 갱신/읽기 상태를 확인한다. 상태 확인 시 읽기 probe 최대15분 간격. 장애 로그는 event/유한 오류 코드/시각/잔여시간만 포함한다.
- `wrangler.bootstrap.jsonc`: cron 없이 초기 설치; `wrangler.jsonc`: 15분 cron. 둘 다 public route 없음, workers_dev=false, preview_urls=false.
- `finance-client.ts`: Pages private binding에서 토큰을 얻는다. `PAYMENT_FINANCE_AUTO` 미설정/false는 기존 동작, `shadow`는 상태만 후보를 검증하고 결제는 기존 토큰, `true`일 때 자동 토큰 사용. 브로커 장애 시 유효하고 거절되지 않은 기존 Secret만 fallback.
- Finance 전송 목적지는 Production의 payment_process/payment_support/payment_compensate 세 RPC로 제한. 사용자 세션은 기존 buyer RPC에 그대로 사용한다.
- HTTP401+PGRST301/303처럼 RPC 실행 전 JWT 거절이 확인된 경우에만 새 토큰으로 동일 본문을 딱1번 재시도. timeout/네트워크/5xx/403/업무 오류/토스 API는 재실행하지 않는다. 기존 요청키·원장 멱등성 계약 유지.
- `/api/payments/finance-auth-status`: fresh Auth로 고정 Owner UID 확인, 일반/다른 관리자 거절. 서비스 응답에서 허용한 메타데이터만 재구성하여 반환한다. 토큰/개인키 반환 없음.
- 기존 `/admin/payment/`에 Finance 인증 상태 패널 추가: 수동/검증/자동/fallback, 남은시간, 만료, 마지막 성공·실패, 재시도, 경고. ‘인증 상태 확인’으로 조회한다. 별도 관리자 시스템/사용자 알림 탭은 만들지 않았다.

## 모니터링 범위

Owner는 기존 외부 알림 채널이 없고 관리자 화면으로 확인한다고 답했다. 따라서 이번 범위는 관리자 경고 + 비밀 없는 Cloudflare 로그이다. 이메일 후보는 ceo@copacabana.co.kr/admin@legendstudy.com이나 **발송 수단·수신 주소 확정/전송 승인 없음**, 메일/Slack/Telegram 발송0. 신규 WEB 알림 탭은 후속 설계 대상으로 분리한다.

관리자가 열지 않아도 받는 push 경고, Cloudflare 전체 장애를 탐지하는 외부 heartbeat 감시는 **미구현**이다. cron+alarm은 모두 Cloudflare 의존이며 외부 독립 감시라고 표현하지 않는다. 키 폐기/네트워크 장애가 갱신 여유기간 전체에 지속되면 중단 위험이 남는다.

## 승인 전 검증 기록

- 전체 WEB 회귀: **2161 PASS / 5 SKIP**(최종 목적지 제한·shadow 추가 전). 이후 변경 관련 최종 결과는 아래 마감 기록에 기재한다.
- 정상/20% 경계/만료/실패 보존/지수 backoff/거절 토큰/동시40요청/재시작/저장 실패/읽기 네트워크 오류/401/PGRST303/비허용 대상/Owner 권한/Secret 비노출을 합성 테스트.
- 새 ES256 후보로 실제 Production 읽기 성공, old/candidate 비시간 claims 일치. 익명 요청 차단. 후보 토큰은 운영 Secret에 등록하지 않았다.
- 검증 전후 주문22·작업13·원장889행 동일, payment_process 정의 MD5 `0dcccf66129e06eb3535da797b56f8f6` 동일, RPC ACL 동일. 실제 결제·환불·SQL 변경0.
- TS/ESLint/Next production build/Pages Functions compile/전용 Worker dry-run 검증. 실제 CF 다중 지역 실행·alarm/cron·관리자 화면 운영 E2E는 **NOT TESTED — 승인 후**. 시간 이동/동시 요청 테스트와 운영 증거를 구분한다.

## 승인된 운영 변경안 — 아래 단계 실행 완료

1. 현재 Pages deployment/config/API/static manifest를 다시 읽고 보존 영수증을 만든다. 최종 실행 시작 기준은 `00d02c96-c227-42d6-b28d-edbe4456dcde`; 다른 배포가 생기면 새 기준으로 재검토한다.
2. 동일 LegendStudy Cloudflare 계정에 **legendstudy-finance-auth** Worker + **FinanceVault SQLite Durable Object namespace**를 bootstrap 설정으로 설치한다. 공개 routes/workers.dev/preview URL은 없다. 기존 서비스/DB는 변경하지 않는다.
3. 전용 Worker Secrets **FINANCE_SIGNING_JWK**, **FINANCE_SUBJECT**, **FINANCE_PUBLISHABLE_KEY**, **FINANCE_STORAGE_KEY** 등록. 기존 서명키/subject/publishable을 안전한 메모리 경로로 재사용하고 저장 암호화키만 암호학적 난수32바이트로 신규 생성한다. 로그/채팅/CLI 인자/Git으로 전달하지 않는다. 기존 키를 Rotate/Revoke하지 않는다.
4. Worker 정상 설정을 배포하여15분 cron 설치. Pages Production service binding **FINANCE_AUTH → legendstudy-finance-auth** 추가. Preview에는 연결하지 않는다.
5. Pages에 **PAYMENT_FINANCE_AUTO=shadow** 추가하고 검증한 결제 Worker 코드·관리자 상태 화면만 배포. 기존 PAYMENT_FINANCE_TOKEN은 그대로 보존. 그 외 모든 설정·정적 페이지·API 입력을 비교한다. `PAYMENT_MODE=LIVE`, `PAYMENT_ENABLED=true`, `PAYMENT_PUBLIC_ENABLED=true`, Toss 키, review 설정은 변경하지 않는다.
6. Owner 상태 API/관리자 패널에서 후보 읽기·만료·마지막 성공 확인. 비Owner API403. 실제 알람/cron heartbeat와 encrypted storage 재시작을 확인한다. 실패 시 여기서 중지하며 기존 결제 토큰은 계속 사용한다.
7. 성공 시 **PAYMENT_FINANCE_AUTO=true**로 바꾸고 Pages 재배포. 이후 갱신은 환경변수 쓰기·재배포 없이 DO 내부에서 처리된다. 상태/읽기 probe, 비Owner 차단, 원장 비교, 기존 LIVE/review runtime 확인. 실제 결제·환불 실행 없음.
8. 신규 Worker/DO/binding/Secrets/Pages 두 단계 전환에 대한 **Owner 승인 수령·실행 완료**. Supabase SQL/DB 권한 변경은 필요하지 않다.

## 원복·수동 복구

- 유효한 기존 Secret이 남아 있으면 PAYMENT_FINANCE_AUTO=false + Pages 배포로 기존 경로 복원. 또는 전환 직전 Pages 배포 복귀. 신규 Worker/DO는 자격 증명과 진단 이력을 보존하고, 필요 시 cron만 제거한다. 기존 주문·원장 DELETE/UPDATE 금지.
- 기존 Secret이 만료됐다면 flag만 끄면 복구되지 않는다. 보관한 기존 서명키와 같은 비시간 claims로7일 토큰 발급 → JWKS·서명·Finance 없는 주문 get/PT404 확인 → PAYMENT_FINANCE_TOKEN **한 항목만** Secret 교체 → Pages 배포 → Owner 읽기 확인. 마스킹된 설정 전체를 PATCH하지 않는다.
- 자동화 승인·설치가 늦어지면 **11/24 18:03:34 KST 전에 수동 갱신 우선**. 기존 Owner 지시가 이 fallback 갱신을 승인한다. 현재11/17에는 아직 여유가 있어 추가교체하지 않았다.
- 암호화키를 임의 교체하면 저장된 토큰을 읽지 못한다. 이전 키를 복원하거나 승인된 재초기화 계획으로 후보를 다시 검증한다. 키 분실을 해결하려고 권한/서명 검증 우회 금지.
- SIGNER_INVALID: 기존 key와 JWKS/kid/프로젝트 확인. PROBE_401/PGRST303: JWT 시각/검증 신뢰 확인. PROBE_403: 기존 role/ACL 확인(권한 확대 금지). BROKER_UNAVAILABLE: service binding/Worker/DO/Secrets 확인. 네트워크 오류: backoff/기존유효토큰 확인. 오류 본문/키를 복사하지 않는다.

## 근거 및 후속

- [Supabase Signing Keys](https://supabase.com/docs/guides/auth/signing-keys), [Cloudflare Durable Objects alarms](https://developers.cloudflare.com/durable-objects/api/alarms/). Supabase11/17 changelog 확인; 이번 작업과 관련된 라이브러리 업그레이드는 하지 않았다.
- 자동 토큰 만료는11/24 20:02:52 KST이며 각 토큰7일/잔여20% 갱신 정책이 운영 중이다. 기존 수동 토큰11/24 18:03:34 KST는 원복 경로로 보존한다.
- 운영 전환·재시작·재시도 영수증은 아래에 기록했다. 미래 자연주기와 다중리전 실부하는 미검증으로 남기며 합성검증을 실제관측으로 표현하지 않는다.

## 승인 전 준비 보고 (역사 기록)

| 항목 | 상태·결과 |
|---|---|
| 1 기존 인증 | DONE — ES256/7일/essay_finance, 기존sub/iss/aud 확인 |
| 2 선정 방식 | DONE — private Worker + singleton DO, 기존 계약 유지 |
| 3 구현 | DONE — 발급/20%갱신/검증/교체/fallback/backoff/경고 |
| 4 저장 | DONE(코드) — Worker Secrets + AES-GCM 암호화DO, 서버전용 |
| 5 Finance API | DONE — old/candidate PT404·익명401·동일claims |
| 6 실패 복구 | DONE(합성) — 유효토큰 보존·재시도·실패폐쇄·수동원복 |
| 7 동시 안전성 | DONE(합성40요청·재시작), CF 다중리전 NOT TESTED |
| 8 권한 보존 | DONE — role/ACL/DB함수/직접테이블권한 불변 |
| 9 운영 적용 | PARTIAL — 미적용, Owner 승인 대기 |
| 10 LIVE 영향 | DONE — 기존배포/설정 유지, 실제 결제·환불0 |
| 11 테스트 | 전체2161 PASS/5 SKIP 후 최종관련202 PASS, TS/ESLint/Next/Pages/Worker dry-run PASS |
| 12 자동갱신 실제운영 | NOT TESTED — 설치·shadow·알람검증·true 전환 필요 |
| 13 남은 위험 | signer침해 영향·CF 의존·외부 push/독립heartbeat 없음·기존11/24만료 |
| 14 WEB Git HEAD | `923f87a495e39577bdf4f82f7cd0209b39f9d2fc` Commit·Push 완료 |
| 15 Wiki | 이 문서 및 WEB `wiki/finance-auth-operations-20261117.md` |
| 16 승인 | 위 운영변경1–8: 새 Worker/DO/Secrets/private binding/shadow→true. DB SQL 없음 |

실패한 빌드는 기존 Cloudflare OAuth 세션 만료의 읽기 설정 조회 오류였으며 정상 세션 갱신 후 최종 Next build PASS. 운영자 OAuth는 개발 실행에만 사용했고 자동 갱신 시스템에 저장하지 않았다. 인증 메타데이터를 포함한 동작만 기록하며 Secret 원문은 노출하지 않았다.


## 2026-11-17 — Owner 승인 및 Shadow 적용 기록 (완료)

Owner가 Worker/암호화DO/기존키 Secret/Production private binding을 승인했고, Shadow 통과 시 Automatic까지 진행하도록 승인했다. 실제 결제·환불 및 DB 권한·원장·기존주문 변경은 제외한다.

- 운영 시작 기준 Pages `00d02c96-c227-42d6-b28d-edbe4456dcde`(이용안내2안). API의 실제 기존 번들은 일반 LIVE `01d2624` 계열이며 정적 메타데이터 SHA만으로 Finance 설치를 추정하지 않았다.
- Worker `legendstudy-finance-auth`, SQLite namespace `f7736b5bb58440f088c9a2105c39cea3`, singleton `production-v1`. Worker Secret4개 이름 확인; 기존 서명키 재사용, AES32바이트 신규키 로컬0600 보관. 원문 출력0.
- Pages Production만 `services.FINANCE_AUTH={service:legendstudy-finance-auth,environment:production}` 및 `PAYMENT_FINANCE_AUTO=shadow`. Preview·기존서비스·그 외 환경변수 동일. 공개 Worker URL·preview disabled, cron `*/15 * * * *` 설치.
- 최초 Shadow `ed2d55a9-3540-4101-b319-ccb0799a3346`, 호환성 보완 Shadow `96eb8a1a-5f9c-410d-8bf4-0d9aed53ace3`. 기존 정적3081경로 보존, 관리자 결제5파일과 신규자산만 반영.
- Shadow 발급 실패의 원인은 Workers에서 지원하지 않는 `redirect: error`. JWKS 호출 전 실패했으므로 신규인증 활성화0, 결제는 기존수동경로. [공식 Request 문서](https://developers.cloudflare.com/workers/runtime-apis/request/)에 따라 `manual`로 고치고3xx거절을 유지. 키·권한검증 우회0.
- 재시도60→300→900초가 실제 DO alarm으로 실행됨. 상태조회가 retryAt을 계속 뒤로 미루는 별도 경계조건도 수정·회귀검증. 오류로그는 고정stage, 암호화복원로그는 존재여부/만료/성공시각만 기록.
- 기준 DB: orders22/operations13/ledger889, orders MD5 `0078ed26b2c37c96a952d6ccc09908ed`, ledger MD5 `2837249bfaa1e3862c24b0beec4a2b4d`, 함수MD5/ACL은 기존과 동일.
- 전체2166 PASS/5 SKIP 후 리다이렉트거절 포함 관련50 PASS. 로컬 별도 workerd 실행은 도구 호환성 오류로 NOT TESTED이며 Vitest 검증·운영 Cloudflare 검증과 구분한다.
- 실제운영 `runtime` 익명200/LIVE/consumer_purchase=false, Finance 상태 익명401. Owner 관리자에서 Shadow 경고·실패·다음재시도 표시 확인. 일반 LIVE와 review TEST 분기 코드·설정 유지.
- 다음 성공/Automatic/불변성 결과는 아래 최종 영수증으로 별도 확정한다.


## 최종 운영 영수증 — 2026-11-17 20:10 KST

| 요청 항목 | 실제 결과 |
|---|---|
| Worker 배포 | DONE — `legendstudy-finance-auth`, 최종 version `d14a757e-5b46-448c-8b66-325d181c2a9f` |
| Durable Object | DONE — SQLite `FinanceVault`/singleton `production-v1`, AES-256-GCM 저장, 재배포 후 복호화·동일토큰 메타데이터 복원 |
| Secret | DONE — 4개 등록, 기존 서명키 재사용. 기존 수동 Finance Secret·Toss LIVE/TEST 키 보존, 값 출력0 |
| Shadow | DONE — 실패단계 보완 후 실제 alarm 재시도로 발급·읽기 성공. 기존 결제는 수동 경로 유지 |
| Automatic | DONE — `PAYMENT_FINANCE_AUTO=true`, Pages **`9201e47a-f06c-4c35-92a0-3fd6e08ad0da`**, 원복용 Shadow **`96eb8a1a-5f9c-410d-8bf4-0d9aed53ace3`** |
| Finance 읽기 | DONE — 신규 JWT가 고정 없는주문 get의 HTTP404/PT404를 통과해야만 저장·활성화. 기존 역할/claims 검증도 필수 실행 |
| 자동 갱신 | 실제 신규발급·alarm 재시도복구·cron기동 DONE. 20% 경계/만료/실패유효토큰보존/40동시/서버재시작 합성 PASS. 자연주기·다중리전 실부하 NOT TESTED |
| LIVE 영향 | 일반LIVE 설정 유지, review TEST 분기·설정 보존, 현재 관리자 잔액92. 실제결제/환불 실행0, 거래 E2E 재시험 없음 |
| 관리자 | DONE — [결제 관리](https://lab.legendstudy.com/admin/payment/) → ‘인증 상태 확인’: ‘자동 갱신 · 인증 유효’. 익명 상태요청401, 비Owner거절은 자동화 테스트 |
| 원복 | DONE — 기존 수동 Secret 보존. false+Pages 재배포 또는 위 Shadow 배포 복귀 후 읽기확인. 수동 Secret은11/24 18:03:34 KST까지 유효; 이후 먼저 같은계약 수동발급·읽기검증 필요 |
| 다음 만료 | **2026-11-24 20:02:52 KST**. 갱신 임계시각 **11/23 10:26:52 KST** 이후 다음 요청/alarm/15분 cron에서 갱신 |
| Git/Wiki | 운영코드 WEB **`d2d607a151ae4fdefde0e9d9b10ca537ce4f9a4b`**, 이 문서가 정본. 후속 문서 커밋은 Git 이력 참조 |

검증 전/Shadow 후/Automatic 후 모두 orders22·operations13·ledger889, 주문/원장 MD5 및 payment_process MD5/ACL 동일. essay_finance login/super/bypassrls=false, 직접 테이블grant0. DB SQL변경·Credit/주문/원장쓰기0. 초기3081정적경로·Preview·그 외 Production설정 불변; 관리자5정적파일만 변경.

최종 전체 **2168 PASS / 5 SKIP**, 관련50 PASS, TypeScript/ESLint/Pages compile PASS. 화면은 마지막 실패19:47:52와 회복20:02:52를 이력으로 보존하여 ‘인증 오류 기록 있음’을 표시한다. 현재 ‘인증 유효’이고 다음재시도가 없으므로 지속 중인 장애를 뜻하지 않는다. 오류 이력을 지워 정상처럼 꾸미지 않았다.

새 Worker 재배포 후 `finance_vault_restore`가 credentialPresent=true, expiresAt=1795518172, lastSuccess=1794913372를 기록했고 관리자 재조회도 같은 만료/성공시각이었다. Secret·토큰 원문을 읽어 출력하지 않고 복호화/복원 성공을 확인했다. 최초 장애 중 유효했던 **수동 경로의 보존**은 실제 확인, 자동 active 갱신 실패 시 보존은 합성 테스트다.

[비밀 없는 최종 설정·배포 영수증](evidence/finance-auth-production-20261117.json). 로컬 복구 키 경로는 `~/review-signing-key.jwk` 및 새 `~/review-finance-storage-key.b64`(0600)이며 Git에 넣지 않는다. 기존 수동토큰은 안전한 기존 보관본을 재사용한다. 원복/키복원 시 Worker와 저장키를 임의로 바꾸거나 권한을 확대하지 않는다.

남은 위험: Cloudflare 공통 장애·프로젝트 서명키 침해 영향·외부 push/독립heartbeat 부재는 기존 보안 검토대로 남는다. 이번 승인 범위의 추가 승인 대기사항은 없다. 외부알림·새 알림탭·실제 거래 재시험은 이번 적용 범위 밖이다.

Automatic 전환 뒤 **20:15:35 KST 실제 cron**도 outcome=ok로 실행됐고 해당 호출의 Finance 경고0을 확인했다. 이것은 스케줄러 기동 증거이며 아직 도래하지 않은20% 만료 경계의 운영 갱신 증거로 확대하지 않는다.


## P0 Finance JWT와 학생 첨삭 진입 장애 교차검증 — 2026-11-25~26 KST

**PARTIAL: Finance 갱신 확인 DONE, 학생 진입 장애 확인 DONE, Registry 세부 거절 사유/복구 NOT TESTED.** 신규 제품 구현·배포·운영 설정 변경 없이 읽기 조사와 합성 테스트만 수행했다. 기존 11/23 갱신 미확인 기록은 당시의 상태이며 이 절이 최신 증거다.

### 운영 증거

- Finance Cloudflare 기존 Observability `finance_vault_restore`,11/25 18:00:35.500 KST: `credentialPresent=true`, `lastSuccess=1795397435`(11/23 10:30:35 KST), `expiresAt=1796002235`(11/30 10:30:35 KST). 버전 `d14a757e-5b46-448c-8b66-325d181c2a9f`. 기존 갱신 임계11/23 10:26:52 이후 다음15분cron 시각과 일치한다. 저장된 성공은 서명·claims·읽기 probe 통과 뒤에만 기록된다. 원래 수동 fallback11/24 만료와 새 active를 혼동하지 않는다.
- 기존 최근1시간 cron4건(11/25 23:00/15/30/45) 성공, 해당 화면12 Success/0 Errors. 최근7일 `finance_auth_warning` 검색0건이나 UI에 high volume/incomplete 경고가 있어 전체 무오류 보증은 아니다. 로그API403은 관리 관측 권한 오류이며 Finance JWT401이 아니다.
- Supabase `edge_logs`를 KST11/22,23,24,25 하루씩 조회: `payment_process` HTTP404 각각90/89/83/84회. 11/25 마지막23:45:35.834. 고정 없는주문 get 프로브의 기대값은404/PT404이다. 로그404 집계만으로 결제 승인 E2E를 보증하지 않는다. 이번 조사에서 token/status endpoint나 인증 상태 버튼을 호출하지 않았다.
- 운영 Pages `6e4b8189-5a6c-4f28-8d16-e15bf4508500`,소스 `ecac36e5b31dbf980ee0eebbb433626bb33c477e`,11/25 23:08 배포 확인. `ESSAY_REGISTRY_WORKER_JWT` secret 이름 존재. API의 마스킹된 value 공란을 실제 미설정으로 해석하지 않는다.
- 기존 로그인 브라우저 WEB 대학목록 및 서강2026수시 경제경영에서 조회 오류 재현. 잔액92(무료0/구매0/기타92) 표시는 성공. Owner 계정 관찰이며 전체 학생 잔액 검증으로 확대하지 않는다.
- 읽기 전용 Pages tail: `GET /api/essay/public-service-status` HTTP503/outcome ok, `POST /api/essay/exam`(action=availability,답안 입력/제출 없음) HTTP503/outcome ok. 후자의 실제 로그 `EXAM_WORKER_PREFLIGHT {bindingReady:true,credentialValid:false}`. `exam.ts`40~41행의 이 분기는 응답 `WORKER_UNAVAILABLE`이며 DB 예약/Worker dispatch 이전이다. public discovery 실패 응답은 `PUBLIC_STATUS_UNAVAILABLE`(내부 원인을 catch로 숨김). 무인증 GET401도 별도로 확인했으며 로그인된503과 구분한다.
- 확인된 직접 원인은 **Pages의 첨삭 전용 Registry credential 사전검사 실패**다. Finance credential 실패가 아니다. `registry-credential.ts`의 누락/형식/alg/role/exp/nbf 검사 중 구체적으로 어느 조건인지는 현재 로그가 구분하지 않는다. **만료로 단정 금지.** 운영 Secret 원문을 추출하거나 로그로 노출하지 않았다. bindingReady는 어댑터 구성 확인이지 downstream Worker 정상 보증이 아니다.
- 운영 DB `essay_exam_private.runs`11/16 이후12건: completed11/reserved1. 최신 생성11/22 17:53:44.301624 KST. session_ready 마지막 관측200=11/22 22:37:48.414,submit_source 마지막200=11/22 17:53:44.171. 11/23~25 해당 RPC 관측0. 이는 실제 요청 부재와 현재 장애가 양립함을 보일 뿐 최초 장애 발생 시각·모든 학생 이탈의 인과 증거는 아니다.

### 인증 의존성 및 APP 영향

|기능|실제 경로/인증|Finance JWT 의존|
|---|---|---|
|무료/유료 잔액|학생 Auth→credit_summary/기존 원장 조회|없음. 운영 Owner 잔액/HTTP200 확인|
|대학별 첨삭 가능 여부|학생 Auth→WEB public-service-status→essay_worker Registry/session_ready/preflight|없음. 현재 공통 진입503|
|무료 재첨삭 견적|학생 Auth→exam quote→essay_exam_quote(_source),부모/기간/이용권 검사|없음|
|생성/예약/차감|학생 Auth→WEB admission→essay_exam_submit(_source/cycle)→private reserve/finalize/원장|없음. 같은 credit 테이블을 공유하지만 Finance JWT 호출과 다름|
|Worker/Provider/결과|별도 service binding/token,essay_worker DB JWT,Provider API key→checkpoint/finalize|없음. 이번 운영 Provider 호출/실행 없음|
|수리 회차 billing|math_private authorize/settle/release→session_finance|이름의 finance는 DB 내부 회차 원장 함수. 실제 함수 확인 결과 HTTP/JWT broker 의존 없음|
|이용권 구매/결제 승인|학생 payment_order 후 서버 financeFetch→payment_process/support/compensate|있음. Finance 장애 시 신규 구매·승인/정산 영향 가능,보유권 첨삭과 구분|

공통 middleware는 test-preview-access이며 Finance broker를 사용하지 않는다. serverTransport는 MATH 설정/학생 Auth/별도 worker credential을 사용한다. 실제 운영 essay_exam_preflight/quote/submit 및 math require_active/authorize_billing/settle_billing/release_billing/session_finance 정의를 조회했다. 호출되는 계정 lifecycle 검사는 Finance JWT 검사가 아니다. Worker entry.py/runtime은 essay_worker·Provider 별도 자격증명을 사용한다. DB 함수명 검색만으로 의존성 부재를 판정하지 않았다.

출시 APP88 `08345b69`의 `lib/features/essay/math_gateway.dart`는 동일 public-service-status, `exam_submission.dart`는 동일 WEB exam gateway를 사용한다. 따라서 WEB만의 UI 문제로 격리할 수 없고 해당 APP 경로도 영향 대상이다. **iOS/Android 실기기 재현 NOT TESTED**, 실제 신규 제출 가능 DONE 선언 금지. 무료/유료 개별 학생 계정을 바꾸거나 impersonation하지 않았다.

### 격리 테스트와 보존

WEB 테스트 소스 `6e6cf2d`: public-service-status/exam-endpoint에 과거exp=1인 합성 essay_finance JWT와 호출하면 실패하는 Finance binding을 주입. discovery200,무료 재첨삭quote200,submit202,예약RPC1회/기존Worker admission+evaluate2회,Finance 호출0을 확인. 모두 mock transport/Worker이며 실제 예약·차감/Provider 실행이 아니다.

5파일 **111/111 PASS**: public-service-status,exam-endpoint,registry-credential,finance-auth/core,finance-client. 기존 검사는 credential 만료/near expiry/role/형식 거절,정상 계약,Finance갱신/backoff/실패 보존을 포함한다. 실제 격리 DB 원장차감·Provider/Worker 전체 E2E는 NOT TESTED이며 테스트 통과를 운영 복구로 해석하지 않는다.

이번 실행은 SQL read-only transaction,로그GET/UI열람,availability 조회만 사용했다. 실제 학생 요청 재실행·신규 제출·예약/차감·환불·원장 수정·JWT 강제만료·설정 변경·배포 모두0. 기존 q1 요청03629605…를 재실행하지 않았다. 전후 전역 원장 해시를 측정한 것은 아니므로 다른 정상운영의 변경까지 불변으로 주장하지 않는다.

### 즉시 복구안 / 남은 확인

1. P0 학생 진입 장애로 유지. Finance 설정은 변경하지 않는다. 현재 인증 검사 우회·role 확대·임의 완료 금지.
2. Owner 관리 환경에서 Pages `ESSAY_REGISTRY_WORKER_JWT`의 존재/role/exp/nbf/형식을 **메타데이터만** 확인. 비밀값을 채팅/로그에 붙이지 않는다. 기존 `tool/cloudflare_essay/issue_worker_jwt.py` Owner 터미널 도구는 동일 좁은role의 발급→Registry 읽기 검증→클립보드 전달을 지원한다. 정확한 키 종류/서명 방식이 기존 운영 계약과 같은지 먼저 확인하고 필요할 때만 교체한다. 자동 발급/설정 변경은 이번 조사에서 실행하지 않았다.
3. 교체가 필요하면 Pages 해당secret만 변경하고 기존 배포 절차로 적용. Worker의 별도credential까지 같은 문제인지 비파괴 진단 후 필요한 범위만 처리. 정상 Finance·Toss·원장·학생 결과는 그대로 보존. 마스킹된 전체 설정을 덮어쓰지 않는다.
4. 사후 discovery/시험별availability/quote→학생 APP88 양OS를 비파괴 재검증. 운영 submit 없이 정상 표시와 읽기 RPC 권한을 확인하고, 실제 생성/완료 보증은 별도 승인된 테스트 요청으로 구분한다.
5. 재발방지 제안: 서버 비밀값 없는 credential 오류 세분화(없음/형식/role/만료/nbf),만료 메타데이터 경보 및 배포전 읽기 검사. 구현/배포 승인 범위가 정해지기 전에는 새진단 엔드포인트/자동갱신 시스템을 임의로 추가하지 않는다. DB Migration 필요 근거 없음.

현 단계 Owner 필요사항: **첨삭 전용 credential 메타데이터 확인 및 필요한 경우 동일권한 교체·배포의 실행 범위 확정**. Finance 재발급·실학생 재실행·이용권 보정은 필요하다는 근거가 없으며 요청하지 않는다. 상세 만료시각과 최초 장애시점은 미확인으로 유지한다.


## 학생 QA 재현 및 만료 원인 확정 — 2026-11-26 00:18 KST

**원인 확인 DONE / 서비스 복구 BLOCKED(Owner credential 갱신 대기).** 로그인 완료를 알린 QA 학생 화면에서 이용권95(무료0/구매0/기타95) 조회 성공, 관리자 메뉴 없음. 서강2026 수시 경제경영 시험을 선택하면 “일시적으로 첨삭 가능 여부를 확인할 수 없습니다” 재현. 일반권한의 별도 DB role 검증이나 실제 제출 성공으로 확대하지 않는다. 답안 입력·저장·첨삭 제출·차감0.

최소 진단 패치 WEB `513e641fe3bec9f33906ca37a5e828f64702ac09`를 배포한 후 기존 Pages tail로 확인:

- `GET /api/essay/public-service-status` HTTP503, `ESSAY_REGISTRY_PREFLIGHT {credentialIssue:EXPIRED}`.
- `POST /api/essay/exam` availability HTTP503, `EXAM_WORKER_PREFLIGHT {bindingReady:true,credentialValid:false,credentialIssue:EXPIRED}`.
- Finance가 아닌 **Pages ESSAY_REGISTRY_WORKER_JWT 만료**로 기존 preflight에서 차단. 정확한 exp 시각·최초 장애시점·주말 이후 요청 감소의 전체 인과는 여전히 미확인. 서강 외 모든 시험을 실제 순회한 것은 아니며 공통 preflight 사용 범위가 잠재 영향 범위다.

수정: registry-credential.ts의 기존 판정 조건을 유지하면서 MISSING/FORMAT/ALGORITHM/ROLE/EXPIRY_INVALID/EXPIRED/EXPIRING/NOT_BEFORE 고정 코드만 반환; exam.ts/public-service-status.ts에서 원문 토큰/claims 없이 사유 기록. 오류 응답의 일반 공개 문구·권한·예약/평가/Finance 경로는 유지. 만료 허용이나 검증 우회 없음. 기존 Finance 격리111 PASS에 더해 이번 관련3파일79 PASS, TypeScript PASS, Pages compile PASS.

배포 `5fd50a21-ef56-42f5-8913-91b0b11e1ad8` 00:14:11 KST success. postflight: 기존 정적3207경로 manifest 동일, deployment_configs 동일. `scripts/deployment/essay-credential-preserved.mjs`로 API 범위만 반영; 무료2 정적 안내는 아직 배포하지 않았다. 진단 배포를 서비스 복구 완료로 표시하지 않는다. Worker/DB 배포0.

Owner 인계: 기존 `tool/cloudflare_essay/OWNER_JWT_RECOVERY.md`의 Essay Registry 절과 기존 helper를 재사용. 기존 서명키를 숨김 입력하고 동일 essay_worker role/검증된30일 후보의 읽기 HTTP200 통과 후 Pages Production 해당secret 하나만 Owner가 입력·저장한다. Math/Service Token/Finance 키를 변경하지 않는다. 비밀값 전달 금지. 저장 완료 후 현재 설정을 유지한 API 배포 및 학생 availability/APP 진입 재검증이 남는다. 인증정보 변경의 브라우저 입력·저장은 Owner handoff 대상이다.

## 2026-11-26 22:43 KST P0 운영 장애 대응

[현재 상태](current-status.md#p0-논술-lab-운영-장애--2026-11-26-2243-kst-owner-보고). Owner가 출시 iOS 및 모바일 WEB에서 장애를 재확인했다. 00:18 KST 학생 QA의 만료 판정 및 두 진입 API의 HTTP 503이 현재 확보된 직접 증거다. Owner 터미널 사용 가능 시점은 회신 기준 최소 한 시간 뒤다. 운영 Secret 교체와 재배포는 대기 중이다.

- 등록 대상은 [Cloudflare Pages legendstudy-lab Production 설정](https://dash.cloudflare.com/b9d221b20fdf8b9a9a8df0971a6b2347/pages/view/legendstudy-lab/settings)의 Variables and Secrets에 있는 `ESSAY_REGISTRY_WORKER_JWT` 하나다. 동일 `essay_worker` 30일 후보의 읽기 200 확인 후 저장한다.
- 저장 확인 후 WEB 운영 브랜치에서 실제 canonical 배포와 설정의 새 private 스냅샷을 확보한다. 기존 `scripts/deployment/essay-credential-preserved.mjs`에서 plan을 실행해 런타임 번들·라우팅·정적 manifest 보존을 확인하고 production 모드로 배포한다. 완료 후 canonical deployment ID와 설정 및 노출 경로를 대조한다. 이전 배포를 그대로 되돌리면 JWT 만료 상태도 되돌아갈 수 있다.
- 학생 QA는 운영 WEB 및 출시 1.0.6 (Build 88)에서 대학 상태와 서비스 가능 대학 표시, 시험·문항, availability와 이용권, 답안 작성 및 제출 직전까지 확인한다. discovery와 availability의 503 해소를 확인하고 Owner iOS 결과를 기록한다. 실제 제출·기존 요청 재실행·이용권 및 원장 변경 0.
- Supabase edge logs에서 11/22~26 구간을 나눠 조회했으나 이 장애는 Pages 사전검사에서 응답하므로 최초 503·사용자 수의 근거는 Pages 요청 로그다. 만료 시각은 기존 자격증명 exp 메타데이터로만 확인한다. Pages에서는 두 API별 최초 인증 오류·최초 503과 실패 요청을 집계하고, 보관된 구조화 필드가 있는 범위에서 대학·채널·고유 사용자 수를 확인한다. 마지막 정상 요청 11/22 17:53 KST는 Owner 보고이며 시작 시각과 규모는 미확인이다.

### 재발 방지 설계 초안

|인증 경로|확인된 근거|복구 후 확인할 사항|
|---|---|---|
|Pages Registry JWT|HS256 / essay_worker, 만료 확인, 30일 수동 후보|운영 exp, 승인된 자동 발급·전환 방식|
|Essay Worker 인증|별도 Worker Registry JWT와 Pages→Worker Service Token|각 소비자의 role·실제 exp·발급/교체 절차, Service Token 회전 지원|
|Finance JWT|private Worker/DO 자동 갱신, 11/23 성공, 당시 active 11/30 10:30:35 KST까지|관측 로그로 현재 메타데이터 재확인. 설정 변경 없음|
|기타 서비스 간 인증|Math evaluation/extraction 별도 역할, 과거 수동 30일 후보|현재 사용 경로·실제 exp·소유자·자동 갱신 지원|
|Provider 인증|Worker/Math 별도 Provider API key|활성 키 메타데이터, 만료 정책과 교체 지원. 읽기 인증 검사만 사용|

Finance의 private binding, 단일 DO 직렬화, 검증 후 원자적 교체를 참고한다. Registry 서명 권한을 격리하고 role·TTL·대상 RPC를 고정한다. 기존 키의 프로젝트 범위 영향과 두 소비자 전환 방식을 검토한 뒤 적용 여부를 승인받는다. 30일 토큰은 D-7 갱신을 시작하고 새 후보의 서명·읽기 검증 성공 후 교체한다. 실패 시 남은 유효 토큰을 유지하고 재시도한다. 첫 실패와 D-3/D-1/6시간에 승인된 Owner 채널로 알린다. 독립 HTTPS 감시에서 운영 discovery와 승인 학생 권한 availability를 읽기 검사하고 실행 누락과 503을 탐지한다. 관리자 화면에는 소비자별 만료 시각·마지막 갱신·마지막 API 검사와 안전한 오류 코드만 제공한다. 운영 변경·알림 활성화는 별도 승인을 받는다.


## Registry Secret 저장 후 보존 재배포 — 2026-11-26 23:40 KST

**배포 DONE / 서비스 복구 확인 PARTIAL.** Owner의 Secret 저장 완료 및 보존 검증 후 Production 배포 지시에 따라 기존 `essay-credential-preserved.mjs`를 실행했다. 원격 main 최신화 후 실제 WEB HEAD와 기준 배포 소스가 모두 `513e641fe3bec9f33906ca37a5e828f64702ac09`임을 확인했다. 제품 코드 변경0.

- 기준 `5fd50a21-ef56-42f5-8913-91b0b11e1ad8`의 최신 프로젝트 설정·파일 manifest·Functions 라우팅을 private 임시 백업. 기존 Wrangler OAuth 정상 갱신 후 관리 API 읽기 성공. Secret 값 출력/교체0.
- Pages Functions compile PASS. 기존 script plan PASS: 정적3207경로 보존, 변경0; API·cloudflare·lockfile 및 `_headers`/`_redirects`/`_routes.json` 소스 차이0. 함수 라우팅 동일. Toss LIVE, Finance automatic=true 및 두 service binding 유지.
- Production `6ac93a1b-15a8-488a-99c0-b306213683f1`, 23:39:58 KST success. canonical 전환 확인. 사후 정적3207 manifest·Functions 라우팅·전체 deployment_configs(Production/Preview) 동일. 배포가 저장된 Production Secret을 소비하도록 동일 소스를 재배포했으며 설정 PATCH 없음.
- [비밀 없는 사후 영수증](evidence/essay-registry-redeployment-20261126.json). 현재 로그인된 Chrome Owner 화면에서 이용권92 및 서강 시험목록 확인. 대학 상태는 확인 중, 2026수시 계열은 비활성 상태여서 discovery/availability 정상 복구를 확정하지 않았다. 별도 urllib HTTP 검사는 세 경로 모두403이어서 학생 인증 API 판정 근거로 사용하지 않는다.
- 학생 권한 discovery/availability HTTP200 및 출시 APP88 iOS/Android 진입은 **NOT_TESTED**, 후속 확인 필요. 실제 제출·기존 요청 재실행·예약/차감·결제/환불·DB/Worker 변경0. 이전 배포 롤백은 만료 Secret 상태로 돌아갈 수 있으므로 단순 원복 금지, 현재 저장된 Secret을 보존하는 재배포 기준으로 검토한다.


## Owner 정상 작동 확인 — 2026-11-26

**DONE — 복구 확인 수령.** Production `6ac93a1b-15a8-488a-99c0-b306213683f1` 재배포 보고 후 Owner가 “확인 완료, 정상 작동.”이라고 확인했다. 배포 직후 서비스 복구 확인 PARTIAL을 이 Owner 결과로 마감한다. 앞선 에이전트의 독립 API/기기 검증 한계는 역사적 증거로 보존한다.

Owner가 기기·계정·실제 제출 여부를 개별 명시하지 않았으므로 학생 API HTTP200 계측·iOS/Android 각각의 실기기 PASS·실제 첨삭 완료로 확대 기록하지 않는다. 이번 후속은 Wiki 기록만 변경했으며 추가 배포·Secret/설정·DB·원장·학생 요청 실행0. Registry 자동 갱신/만료 감시 및 영향 로그 분석은 기존 후속 과제로 유지한다.


## 2026-11-30 개발 재개 읽기 검증

**PARTIAL — Finance 갱신·Registry 유효 요청 PASS; Cloudflare 관리 로그 전수 및 일반학생/양OS QA NOT_TESTED.** 확인 약19:10~19:20 KST. 운영 DB/Worker/Pages/인증/원장 변경0, 새 첨삭·재실행·실결제0. 관리 인증 갱신도 실행하지 않았다.

### Finance 자연 갱신 및 현재 유효성

Supabase edge_logs에서 토큰 본문/서명/subject 없이 role·iat·exp·HTTP 상태·시각만 집계했다. 11/29 01:00:35.116 KST까지 이전 iat1795397435/exp1796002235가 보였고, **01:00:35.480부터 새 iat1795881635/exp1796486435**로 바뀌었다. 새 발급 시각은 **11/29 01:00:35**, 다음 만료는 **12/6 01:00:35 KST**다. 기존20% 잔여 임계와15분cron에 부합하는 자연주기 전환이며 11/30 만료 당일에 처음 갱신한 것이 아니다. 11/29 19:00~11/30 19:00 구간 payment_process83건 모두404, 마지막18:45:35; 추가19:00:35도404. 고정 미존재주문 get probe의 기대404/PT404는 기존 함수의 잠금/쓰기 전 예외 경로다. 유효한 essay_finance 인증과 읽기 경로의 연속 동작을 확인했으며 결제 승인·환불 E2E PASS로 확대하지 않는다.

Cloudflare Dashboard는 로그인 화면, 기존 Wrangler 관리 인증의 Pages/Worker settings/schedules GET은401이었다. 이는 관리 인증 제한이며 운영 Finance JWT 실패가 아니다. 강제갱신 가능성이 있는 /token·/status·관리자 인증상태 버튼은 호출하지 않았다. Worker 내부 lastSuccess/lastFailure/cron outcome 전수 및 현재 배포버전·설정 재확인은 NOT_TESTED. 기존11/17 구현/11/25 확인 버전 d14a757e의 변경 없음은 새로 인증하지 않는다. 정상 운영 로그에서 새 인증 전환과 최신 읽기 성공은 확인했으므로 Finance 복구·재발급 근거 없음.

### Registry와 LAB

운영 essay_exam_preflight/session_ready의 essay_worker 인증은 iat1795703164=**11/26 23:26:04**, exp1798295164=**12/26 23:26:04 KST**. 11/30 08:29에 preflight180건/session_ready1건 HTTP200. 19:12 조사 세션에서도 preflight177건/session_ready4건200, history authenticated200을 확인했다. 이 인증 메타데이터는 실제 수락된 요청 근거이며 마스킹 Secret 존재만으로 추정한 값이 아니다. 다른 Math/Essay Worker 소비자의 모든 credential 만료를 같은 값으로 확대하지 않는다.

기존 Owner 로그인 WEB에서 discovery 대학목록이 서비스 가능 링크로 전환되고 서강2026수시 경제경영 availability가 문제1/2·답안입력·요청직전 화면으로 정상 전환됐다. 입력/저장/제출0. 현재 읽기 경로에서503 재현 없음. Pages 응답HTTP200 직접 캡처·복구후 전체503 집계는 관리로그 접근 제한으로 NOT_TESTED; downstream200/정상UI와 구분한다. Owner 세션을 일반학생권한검증으로 간주하지 않으며 별도학생계정·출시APP88 양OS 실기기 NOT_TESTED.

### Owner 첨삭2건 대조

기준은 복구 배포11/26 23:39:58 KST 이후 생성된 essay_exam_private.runs다. 정확히2건 모두completed/result존재:

|요청|생성 KST|완료 KST|관리자 화면 시험|
|---|---|---|---|
|d82630f9…|11/27 00:16:06|11/27 00:16:54|한양2027모의 인문|
|c950508d…|11/28 22:32:14|11/28 22:37:18|외대2026수시 인문T3|

관리자 LAB 대시보드의 최근7일 고유학생2/요청2/완료2/실패0과 일치. 전체DB completed60/failed10/reserved2; reserved는10/26 e7af7e52…와11/22 01:31의03629605…로 모두복구이전. 보관reserved1개가 제외되어 관리자 활성처리중1개인 것은 집계범위 차이다. q1 실제복구 완료로 기록하지 않는다. 신규2건의 내용/평가품질은 이번 미검수.

Owner의 유료결제실적0은 사업보고로 보존. 별도DB조회는 paid_at있는 WEB주문 TEST/PAID10, LIVE/CANCELLED1, LIVE/PAID0; 관리자 최근7일 WEB완료0. 과거 QA취소와 TEST를 신규매출로 세지 않는다. 앱스토어 전체정산 전수검증은 아님.

### 비용 증가 없는 재발 방지 후속안

기존 Finance는 단일DO/검증후교체/20%임계/cron15분/alarm/실패backoff/관리자패널/구조화경고 구현. 갱신마다 Pages배포 불필요. Registry는 현재수동Secret·Pages재배포 의존, EXPIRED 등 안전진단코드만 구현; 자동갱신·사전경보는 설계단계다. 두 경로 모두 관리자가보지않아도받는 외부경보·독립heartbeat는 검증된구현없음.

추가 유료서비스 없이 기존관리화면/로그와 기존CI 실행예산을 재사용하는 작은감시를 제안: 인증별exp·최종성공·마지막probe·안전오류코드만 기록, Registry D-7/D-3/D-1/6시간, Finance 갱신실패·만료임박·스케줄누락 감지. 15~60분 간격 최소호출·중복억제; 현재관리자전용상태조회가갱신을유발한다는특성 명시. 독립CI는 기존무료잔여한도 안에서만 운영하며 새서명키/서비스롤을 배포하지 않는다. 알림수신자/채널·권한·실행예산·운영적용은 별도승인. Registry 다음D-7은12/19 23:26 KST이므로 그전 교체준비. 현 Finance 다음20%임계는12/4 15:24:35 KST(기존스케줄유지시다음cron관측). 이시각은 예상이며 미래성공보장아님.

PITR월$100은 최신Owner결정으로보류. 이전백업점검에서확인한 삭제알림ACK23514 반복과 독립DB/Storage·삭제복원기록 공백은 별도후속안으로유지하며 이번변경0. 신규기능·추가디스크정리·실제복구자동화실행 없음.


## 2026-11-30 Cloudflare 관리 인증과 Registry 만료 감시 제안

Finance/Registry정상운영판정을유지하고이번token/status/갱신/Secret수정/배포0. 관리Dashboard로그인/CLI401은학생APIJWT만료와별개다. Owner조치: 기존LegendStudy Cloudflare계정으로Dashboard재로그인. CLI관리작업이필요할때만기존Wrangler `login` OAuth승인후 `whoami`로계정확인. 브라우저로그인만으로CLI자격이자동복구되지는않는다. 여전히403이면Pages/Worker관측권한을확인하고전체권한확대·Finance/Registry토큰교체로대체하지않는다. 비밀번호/토큰을채팅으로보내지않는다. [Cloudflare 공식 login/whoami](https://developers.cloudflare.com/workers/wrangler/commands/general/). 이번로그인flow시작0.

Registry현재만료12/26 23:26:04 KST 기준D-7 **12/19 23:26:04**,D-3 **12/23 23:26:04**,D-1 **12/25 23:26:04**. 실제secret갱신시새exp로재계산하며하드코딩일정만믿지않는다.
무료범위후보:기존CI 또는기존Worker의스케줄을재사용해1시간마다expiry metadata/마지막성공시각만확인(대략월720회). credential원문을CI/공지/로그로복사하지않고공개가능exp·안전상태만보관. 단계별dedupe키=credential generation+threshold,3단계각1회알림. 두주기heartbeat누락/읽기실패는검사실패로표시하고정상으로간주하지않음. 필요하다면하루1회기존부작용없는조회probe만실행;갱신을유발하는Finance상태endpoint대체금지. 기존CI무료잔여한도/권한·알림채널·수신자확정후별도승인. 외부유료모니터링/자동토큰갱신/Pages재배포는범위아님. 스케줄지연가능하므로정각도착보장안함. 자동화설치·cron변경·테스트메시지전송0.

탈퇴ACK반복은이번운영SQL/로그에서별도진단했다. [앱알림과다른23514원인·요청량](notification-loading-fix-20261111.md#2026-11-30-p0-추가-조사--삭제-ack와-요청량). Mac정리CLOSED/PITR보류유지.
