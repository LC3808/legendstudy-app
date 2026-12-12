# 알림 화면 무한 로딩 안정화 — 2026-11-11

**코드·자동 테스트·빌드 DONE / 실기기 PARTIAL**. 개인 알림 백엔드 활성화는 이번 범위가 아니다.
브랜치 `codex/task04-applications-app75`, 수정 전 소스 `efb6b59`; 기존 APP75 자동채점·학습·공지사항을 보존한다.
[공통 공지사항](notices-system.md), [홈 개인화](home-personalization-and-events.md), [04-C 기기 검수](task04c-device-verification-20261111.md)의 후속이다.

## 원인과 실제 운영 상태

운영 catalog SELECT: `public.user_notifications` 및 아래 소비 RPC4개가 모두 없다.
`user_notifications_list`, `user_notifications_unread_count`, `user_notification_mark_read`, `user_notifications_mark_all_read`.
실제 목록 API의 읽기 요청은 HTTP404/PGRST202(스키마 캐시에 함수 없음)로 실패한다.
기존 feedback_notifications/inquiry_notifications와 공지사항 RPC는 별도 계약이며 대체하거나 변경하지 않았다.

기존 Riverpod3.3.2 AsyncNotifier는 오류 시 기본 자동 재시도 최대10회,200ms부터6.4초까지 지연해 약38초의 backoff가 추가된다. 네트워크 요청 자체에는 명시적 타임아웃이 없어 더 오래 대기할 수 있었다.
따라서 ‘데이터0개라 무한 루프’가 아니라, 준비되지 않은 API 실패·자동 재시도·요청 제한시간 부재가 길게 보이는 로딩의 원인이다. 유한한 기본 재시도를 문자 그대로 무한 재시도라고 보고하지 않는다.
수정 전 회귀 테스트에서 누락 RPC 오류 이후 로딩이 남는 현상을 재현했다. 홈 배지는 공지사항 미읽음도 합산하므로 배지5가 개인 알림 RPC 정상의 증거는 아니다.

## 변경 파일과 상태 계약

- `lib/features/notifications/application/notification_providers.dart`: feed 자동 재시도 비활성화, Auth 대기와 목록 조회에 각각8초 제한. 계정 identity로 구독해 초기 인증 완료 시 중복 목록 호출 방지. 재시도 중 추가 refresh 합치기, dispose/계정 전환 후 늦은 결과 보호. 읽음 변경도 시간 제한과 사용자 동일성 검사.
- `lib/features/notifications/data/notification_repository.dart`: 목록 transport 자동 재시도 비활성화, notification-v1/목록/항목ID 응답 검증. 잘못된 payload를 빈 목록으로 변환하지 않는다. RPC 이름·인자·권한·저장 계약 유지.
- `lib/features/notifications/presentation/notifications_page.dart`: refresh/reload 중 이전 데이터 대신 Loading 표시, Empty 문구 명확화. 공지사항 메뉴는 feed 밖에 유지.
- 테스트: `test/notification_loading_test.dart`, `test/notification_repository_test.dart`, 기존 `test/notification_center_test.dart` 기대값 정정. 공지사항 테스트 그대로 유지.

| 상태 | 조건 | 표시 |
|---|---|---|
|Loading|최초/수동 조회 진행|로딩 인디케이터|
|Success|정상 DTO,1개 이상|기존 목록·읽음 동작|
|Empty|정상 DTO,0개|‘새로운 알림이 없습니다.’ / ‘새로운 소식이 도착하면\n이곳에서 확인할 수 있어요.’|
|Error|네트워크/API/Auth/시간 초과/비정상 응답|‘알림을 불러오지 못했습니다.’ / ‘다시 시도’|

Auth와 API 제한은 순차 단계별8초이므로 전체가 항상8초 이내라고 주장하지 않는다.
Future.timeout은 화면 대기와 결과 반영을 제한하며 기존 SDK의 소켓 요청을 물리적으로 취소하지 않는다. 시간이 지난 요청 결과는 화면을 덮어쓰지 않는다.
운영 RPC가 없는 현재 실제 기대 화면은 **Error**이며 Empty가 아니다. 개인 알림 정상 제공 완료나 운영 백엔드 구축 완료로 보고하지 않는다.

## 검증

- 알림·공지 관련 **46 PASS**: 0개/1개 이상, network/API401/404·인증 실패, 비정상 DTO8종, 지연/시간 초과, 중복 재시도 억제, 초기 Auth 단일 요청, 계정 전환·logout·dispose 늦은 응답, 재진입, 공지 이동·홈 배지.
- 전체 **2,532 PASS / 8 SKIP / 5 FAIL**. 기존 APP75와 동일한 D3 runner1+mobile IA4. 신규 제품 실패0. [기존 실패 상세](task04b-production-preflight-20261111.md#기존-fail5--app75-동일-조건-비교).
- `flutter analyze --no-pub`: No issues found. iOS profile/no-codesign PASS, Android debug PASS. 기존 flutter_tts SPM/Kotlin 미래 지원 경고는 남아 있다.
- 정상 main.dart를 별도 **LS04C QA 1.0.2(76)**로 서명·설치했다. 기존 iPhone APP75 및 Android 기존67 설치본은 보존한다. 릴리스 산출물·스토어 업로드가 아니다.
- Android Galaxy S8: 기존 로그인 세션에서 홈 종→오류/재시도, 재시도 후 로딩 종료, 공지사항5개 목록, 뒤로·재진입 및 완전 종료/재실행 후 오류 상태 전환 확인. [오류 화면](assets/notification-loading-20261111/android-error.png) / [공지 목록](assets/notification-loading-20261111/android-notices.png).
- iPhone: 별도 앱 업데이트·실행 DONE. 화면 동작 Owner 회신 대기, 현재 **NOT TESTED**. 미회신을 PASS로 처리하지 않는다.
- 실제 운영 0개/1개 fixture·네트워크 장애·Auth 장애는 만들지 않았다. 해당 분기는 자동 테스트 PASS이며 실기기 운영 장애 시험이 아니다. 로그아웃/재로그인 알림 전용 실기기 회귀는 NOT TESTED.

## 보존·한계

[장기 데이터 전략](longitudinal-learning-admissions-data-strategy.md)의7항 검토:
1. 새 historical fact 수집 없음. 기존 알림 read 상태만 기존 RPC로 요청한다.
2. 기존 원본/출처/시점 변환 없음. 실패는 원본 부재로 추정하지 않는다.
3. 기존 UPDATE/이력 정책 변경 없음. 공지/학습/결과 원본을 수정하지 않는다.
4. 기존 인증 user identity 유지, 이전 계정의 늦은 결과 반영 차단.
5. Learning/Decision/Outcome와 화면 조회 상태를 혼동하지 않는다.
6. 새 권한/PII 수집/동의/retention 없음. 계정 원문·토큰을 증거에 저장하지 않는다.
7. Empty는 실제0개 응답에서만 파생, 오류/타임아웃을 데이터 사실로 저장하지 않는다.

알림 생성·푸시·DB provisioning을 재설계하지 않았다. 운영 DB/RPC/Auth/WEB 변경0, 릴리스 병합/스토어 제출0.
운영 개인 알림 제공은 별도 계약/배포 검토가 필요하며 이번 승인으로 SQL을 적용하지 않는다.


## 2026-11-30 학생 활성화 재진단 — READ-ONLY / 개선 승인 대기

복원 기준 APP 공식 origin/main 90fdec6, 출시88 08345b69, 후보89 빌드76cc4050/후속문서b894ffb. WEB 운영작업checkout 513e641을 읽었다. 제품코드 변경·빌드·운영 DB 쓰기·배포·배지 지급·Provider 호출0. 본 절은 기존 알림 문서의 현황 갱신이며 새 인수인계 체계가 아니다.

### 원인: 설치되지 않은 개인 알림 계약

11/30 재조회에서 public.user_notifications 및 notification_private schema 없음. 소비 RPC4개(user_notifications_list/user_notifications_unread_count/user_notification_mark_read/user_notifications_mark_all_read) 모두 없음. 따라서 해당 함수의 실행권한이나 RLS를 고치는 문제 이전에 객체 자체가 부재한다. 운영 anon HTTP 목록 요청은404/PGRST202, 인자 p_limit/p_offset/p_unread_only 함수 미발견. 동일 환경 공지 notice_list(app,0,20)는200/3건. 네트워크 연결/전체 Supabase 장애/정상0건/JSON 파싱 오류가 이 재현의 원인은 아니다.

실제 학생 JWT·Owner 오류 순간 로그를 수집하지 않았으므로 **실학생 계정 재현·해당 순간 Auth 세션 상태는 NOT_TESTED**. 이 한계를 DB 객체 부재 확인과 구분한다. 기존46개 Flutter 테스트는 11/30 공식main에서 재실행 PASS(0/유효목록·network/Auth404·bad JSON·timeout·dispose·계정전환·공지 이동 포함). 실제 학생 데이터/읽음 변경 없음.

APP88→89 notification/notices 디렉터리 diff0. 89후속HEAD도 lib/ios/android/pubspec 변경0. 따라서 기존89 IPA로 업데이트만 해도 이 서버 계약 누락은 해결되지 않는다. 현재 오류 문구는11/11 무한 로딩 수정 후의 올바른 Error 상태다. 이를 Empty로 치환하면 안 된다.

### 기존 구현 복원과 서버만 복구 가능한 범위

과거 APP commit02cf12c/e2b9b61에 user_notification_center SQL과 검증70건 기록이 존재한다. WEB66a3533에도 공유센터 consumer 구현이 있으나 현재 WEB513e641 ancestry가 아니며 현 운영 경로와 혼동하지 않는다. 옛 docs/APP_NOTIFICATION_HANDOFF의 ‘이미 쌓이는 알림’ 문구는 현재 DB로 입증되지 않아 운영 사실로 채택하지 않는다.

서버에서 기존 notification-v1 4RPC/저장소를 승인·설치하면 **APP88/89의 목록 조회 계약은 바이너리 변경 없이 복구 가능**하다. 그러나 저장소 설치만으로 이벤트가 생기지는 않는다. 실제0행이면 진짜Empty이며, 개인 학습/배지/일정/논술 알림 서비스 활성화와 별도다. 공지사항을 추가 클릭 없이 통합하는 Native UI는 APP 수정이 필요하다.

[소비 계약 설치 검토안](../supabase/candidates/notification_consumer_recovery/20261130113342_personal_notification_consumer.sql), [검증SQL](../supabase/candidates/notification_consumer_recovery/verify.sql), [원복](../supabase/candidates/notification_consumer_recovery/rollback.review.sql), [격리시험](../supabase/candidates/notification_consumer_recovery/local_test.sql).
기존e2b9b61의 테이블·4소비함수를 재사용하되 auth.uid/account_private.allowed로 현재 탈퇴대기·삭제중 guard를 연결하고 clock_timestamp 사용. 옛 SQL의 Credit/결제/문의/첨삭 trigger·daily producer·emit을 통째 적용하지 않는다. 후보는 producer 없는 저장소/읽음 계약만, 기존 객체가 하나라도 있으면 abort한다. 신규 배지 종류/지급조건 추가 없음.

임시PostgreSQL17 합성 fixture 검증 PASS: 실제0건/1건, A/B격리, 중복키, 단일/모두읽음·멱등성, 인증없음, 차단계정, 직접테이블/anon권한, rollback후행보존. 운영RLS/Auth E2E·트래픽부하·동시성은 NOT_TESTED; 설치 승인 전 추가 gate다. 원복은 새RPC권한 회수만; 사용자행/공지함수/학습/Credit 보존. 그때 구버전APP은 다시Error로 표시될 수 있다. SQL원복을 운영에서 시험하지 않았다.

운영 순서 제안: exact object/guard/권한 baseline 재확인→격리 부하/실제Supabase 계약 검증→Owner SQL 승인→migration 승격/설치→실제 검수계정 조회·격리→별도 producer 범위 승인. 이번 승인 요청은 문서 검토이며 설치를 자동 실행하지 않는다.

### 통합 Native UI 구현 계획

기존 noticeFeedProvider와 notificationFeedProvider를 병렬·독립 구독한다. 공지 본문은 notice_private에 유지하고 개인별 공지 복제행을 생성하지 않는다. 출처키 notice:id / personal:id, 서버 정렬정보를 유지하며 [전체][서비스 소식][나의 알림] 제공. 각 원천의 다음페이지 상태를 별도로 유지하고 합친목록에서 중복·누락을 검사한다. 기존개인 offset 계약은 보존하되 신규이벤트 삽입 중 경계 중복은 ID dedupe/재조회; 안정cursor확장은 별도 후속이다.

- 정상0건: 두 원천 모두 성공하고0건일 때만 전체Empty.
- 부분실패: 성공 원천은 계속 표시, 실패 원천 배너+그 원천만재시도.
- 전체실패: 사용 가능한 성공 결과/캐시 없으면 오류와재시도.
- 캐시: 계정+채널별 기존성공응답만, 마지막갱신시각/‘이전내용’ 표시. logout/A→B 즉시분리·폐기. 캐시를최신성공으로표시하지 않음. 현재 명시stale캐시는 미구현.
- 모두읽음: 현재개인RPC만 있음. 공지 모두읽음은 없으므로 통합버튼의대상/서버cutoff·버전보호 정의 후 추가. 전체50건중보이는건수와서버unread를혼동하지 않음.
- 이동: 현재개인 target6종만허용, 문의는/my/feedback, 나머지는/lab이며 target_id별결과직행아님. badge/study/material/admissions 허용경로·권한검사 추가필요. 서버임의URL 탐색금지.
- 신규학습자료는 기존자료·공식게시사실, 입시일정은 기존공식일정, LAB은 실제완료이벤트만 참조한다. 이번단계 데이터복제/발송 없음.

### 성능·비용 및 출시 판단

현재개인목록 최대50/offset인자는 있으나 Flutter다음페이지UI 없음. 공지는20개페이지/최대50, notice_feed 인덱스와 reads PK 사용. 종/공지화면60초timer는 기존구현이며 통합시 foreground·복귀·수동refresh 중심으로 요청공유/짧은TTL 검토. N분마다 전체학습기록을읽거나AI판정하지 않는다. 현재Study111세션/44사용자는 저장량이며DAU/요청량이 아니다. 신규유료인프라0, 비용액/절감률은 실측 전 산정하지 않는다. 개인알림량은수신이벤트수, badge는dirty-user/day 작업량에 비례하도록 설계한다.

권장: ①승인 후 서버소비계약복구 ②공지직접표시+부분실패UI ③Owner후보Catalog확정 ④기존학습집계기반배지/소급dry-run ⑤승인후지급·개인알림연결. 별도고급엔진/푸시구축은 선행조건 아님.
APP89현산출물보존: IPA28bf4601…/AABec01a477… SHA256재계산일치. Archive쓰기/재빌드0. **권장 다음APP릴리스에 통합센터·배지를 분리**해89 D-Day/무료2정책gate에섞지 않는다. Owner가긴급센터만89에포함하기로결정하면 새산출물경로로재빌드·88→후보QA가필요하며현IPA덮어쓰기금지. 배지는Policy/DB/소급/QA미완료이므로89기존포함기능으로표시하지 않는다.

Claude검토: 첫화면공지직접노출/세필터·고정공지중복규칙, 부분실패/캐시/읽음범위, 긴제목·큰글자·스크린리더·44/48터치, 배지미획득/진행률/동기화대기·묶음획득안내, 과도한연속학습압박·성적향상암시금지. Claude에게 메시지전송/검수실행은 이번에하지 않았다.

보존7항: 원천공지/학습사실유지; source ID·rule version추적; 읽음projection과획득사건구분; 기존auth UID; Behaviour와Outcome분리; 본인권한·계정삭제정책준수; 캐시/진행률은파생값표시. [기존배지설계](study-badge-system-v1-design.md)와 [공지운영상태](notices-system.md)의동일문서후속절 참조.


## 2026-11-30 P0 추가 조사 — 삭제 ACK와 요청량

Owner재개기준90fdec6에앞선동일날조사70e3f8e가공식main으로추가되어그결과를재사용했다. 배지/통합센터가신규기능최우선이며Mac정리CLOSED,Finance/Registry정상판정을유지한다. 기존제품재개발/인증갱신/재배포0.

**APP개인알림404와탈퇴운영ACK400은서로다른원인이다.** 전자는소비RPC4개미설치. 후자는존재하는 account_deletion_notification_ack가 notification_pending=false UPDATE할때 account_private.guard_request가ERASED/CANCELLED terminal행의모든변경을23514로거절한다. DB로그 context는 guard_request line4→account_deletion_notification_ack statement1. 현재ERASED8행 notification_pending=true,DELETION_PENDING4행false. ACK실패가삭제작업실패/개인알림삭제실패라는뜻은아니다. 일반앱은이ACK를호출하지않고개인알림삭제버튼/RPC도없다.

매분cron legendstudy_account_deletion_dispatch_worker가알림목록→운영sink수신→ACK순서로진행한다. ACK실패는catch후다음주기재시도이고알림별backoff/ACK실패횟수영속화없음. pending이남아동일내용이반복전송된다. sink는사람에게보내는push가아니라sha256/크기/시각영수증을account_ops_record에INSERT하는endpoint다. 따라서앱의8초timeout/수동재시도를고쳐도이루프는해결되지않는다. 권한오류401/42501이아니며23514가실제원인이다. 운영ACK호출/재실행/플래그수정0.

현재guard본문과동일한격리PostgreSQL17 fixture에서ERASED행ACK UPDATE→23514 terminal request·pending유지재현PASS,transaction ROLLBACK. 운영사용자행은복사/수정하지않았다.

### 11/29 완료된 KST 하루 관측

범위2026-11-29 00:00:00~11/30 00:00:00 KST(UTC11/28 15:00~11/29 15:00), Supabase unified edge_logs 집계. 로그보존/수집누락가능성이있으므로과금대시보드월총량과동일분모로주장하지않는다.

|경로|요청수|상태/전체36,254 대비|
|---|---:|---|
|관측edge전체|36,254|100%|
|앱개인목록|11|모두404|
|앱미읽음|77|모두404|
|공지목록/상세/읽음|136|130+3+3,모두200|
|개인+공지|224|0.62%|
|탈퇴운영ACK|8,744|400실패8,743/204성공1,24.12%|
|탈퇴알림목록|1,437|별도운영조회|
|account_ops_record|10,161|28.03%;checkpoint도포함,모두알림으로분류금지|

독립DB영수증집계:동일기간notification8,767행/고유payload digest8개,checkpoint1,443행/고유4개. API로그와DB건수는수집원/실행경계가달라동일성주장안함. PostgreSQL23514로그8,766건도HTTP8,743과별도집계다. 반복알림영수증확인은개인정보원문이나실제운영자수신확인이아니다.

**월100만요청중알림정확비중은NOT_TESTED**:월전체usage동일정의/기간로그전수미확보. 하루표본을월비중으로외삽하지않는다. 그래도앱공지polling보다탈퇴ACK재시도가큰관측부하임은명확하다.

### 수정 검토 범위와 우선순위

ACK수정은학생inbox설치와분리한다. 권장최소안:terminal행의notification_pending true→false만허용하고그필드를제외한to_jsonb(old/new)가완전히같을때만통과. ID/주체/기한/상태/phase/삭제완료·보존기한은계속불변. ACK는where notification_pending로멱등no-op하고현재worker권한만유지한다. 단순트리거disable/terminal전체허용/알림목록에서terminal숨김/삭제cron중단으로고치지않는다. 다음구현단계exact guard-hash/preimage/설치·원복SQL과동시성/차단계정/terminal기한보존검증을준비한뒤Owner승인;이번에는수정안만기록하고운영미적용. 원복은함수정의만이전버전복구하고이미수신확인된플래그·영수증·삭제기록을되감지않는다.

backoff/jitter·영속오류계수·같은request/event멱등receipt는후속으로검토하되삭제기한준수작업과분리한다. 수신성공/ACK실패는재전달가능하므로운영sink멱등키또는receipt참조계약을먼저정의한다. 로그원문/전체학생자료를새로그에저장하지않는다.

배경복귀/중복호출:개인feed는auth identity변경·재진입·수동refresh,refresh동시요청합치기,defaultretry없음. 별도주기polling없음. 개인unread오류는종표시0으로만처리하며목록오류는유지. 공지60초timer와WEBfocus조회는현재존재하므로통합센터에서는화면가시성·전경복귀·짧은TTL/공유요청을검토. 아직cache/부분실패통합UI는구현하지않음. Flutter46PASS는직전70e3f8e 조사실행결과재사용(이번중복실행없음).

권장순서보완: **ACK반복부하수정안검증·승인**과학생소비RPC복구안을각각P0검토→통합센터NativeUI→기존배지조건확정/저비용이벤트집계→소급dry-run→별도승인후지급. ACK수정이기존개인알림RPC부재를해결한다고보고하지않는다. [인증관리·만료감시안](finance-auth-renewal-20261117.md#2026-11-30-cloudflare-관리-인증과-registry-만료-감시-제안)·[기존배지상태](study-badge-system-v1-design.md).


## P0-A/B Owner 적용 패키지 — 2026-11-30

기준 공식 main `0dc2162`. **수정안 구현·격리 검증 DONE / 운영 적용 APPROVAL_PENDING / 실제 APP88 복구 NOT_TESTED**. 앞 절의 “다음 구현 단계”를 이번 패키지로 대체한다. 운영 SQL 실행·플래그 변경·배포·배지 지급·Provider 호출은 0건이다.

### A — 삭제 알림 ACK 및 제한 재시도

[Migration](../supabase/candidates/account_notification_ack_recovery/20261130113340_account_notification_ack_recovery.sql) · [사전 SELECT](../supabase/candidates/account_notification_ack_recovery/preflight.sql) · [사후 SELECT](../supabase/candidates/account_notification_ack_recovery/verify.sql) · [원복](../supabase/candidates/account_notification_ack_recovery/rollback.sql) · [설치 후 함수 해시](../supabase/candidates/account_notification_ack_recovery/expected-function-hashes.json).

변경 범위는 기존 guard/list/ACK 함수 3개와 비공개 retry metadata 테이블 `account_private.notification_delivery` 1개다. 새 RPC·Worker 배포는 없다. terminal 행은 `notification_pending=true→false` 단독 변경만 추가 허용한다. 나머지 모든 필드는 JSON 전체 비교로 보호하며 상태 재활성화·기한·phase·완료일·신원 변경과 혼합 UPDATE를 차단한다. 기존 subject 삭제 시 분리 예외는 그대로 유지한다. 동일 ACK/없는 ID는 no-op이다.

무한 재시도 방지: 기존 list 호출을 **전달 claim**으로 사용한다. 최대 5건, 행 잠금/SKIP LOCKED, 이벤트 fingerprint별 최대 8회, 대기 2/4/8/16/32/60/60/60분. 네트워크 실패·Worker 중단도 claim을 소비한다. 상한 이후 pending은 true로 보존하고 `needs_operator_review`로 남긴다. 정상 일시 오류는 다음 예약시각에 재시도하며 실제 이벤트 내용이 바뀌면 새 버전으로 재시작한다. sidecar 직접 접근은 서비스/Worker를 포함해 회수하고 기존 SECURITY DEFINER RPC만 사용한다. ACK는 claim의 이벤트와 현재 이벤트가 같을 때만 처리한다. 설치 직전 Worker의 미등록 claim ACK는 no-op 후 다음 주기 정상 처리한다.

**설치 후 list RPC를 진단 조회로 호출하지 않는다.** 재시도 횟수를 소비한다. 사후 조회는 verify.sql의 직접 SELECT만 사용한다. 최대 8회 소진 시 수신 로그·현재 이벤트·실패 원인을 검토한 뒤 해당 건만 별도 승인으로 재개한다. 일괄 초기화/일괄 pending=false SQL은 제공하지 않는다. 수신 저장소 자체의 중복 영수증 제거는 이번 범위가 아니다.

설치 시 기존 함수 정의 해시와 앱/익명 권한, sidecar 부재를 확인하고 불일치면 transaction 전체 중단한다. 기존 Worker/service_role 실행 권한을 유지한다. 원복도 수정 후 함수 해시를 확인하고 원본 3함수만 복원한다. 이미 ACK된 플래그·영수증·retry metadata·탈퇴 기록은 되감거나 삭제하지 않는다. 원복하면 종전 반복 전송 결함이 돌아오므로 장애 대응 전용이다.

### 기존 pending 8건 수신 확인

2026-11-30 **20:34 KST** 읽기 스냅샷에서 ERASED/pending 8건의 현재 payload를 기존 Worker와 같은 직렬화로 SHA256 대조했다. 8/8 모두 운영 sink의 동일 payload 영수증이 있었다. 건별 누적 영수증 수는 익명 순서로 14,411 / 11,938 / 11,516 / 4,521 / 3,514 / 3,185 / 1,361 / 159, 최신 수신시각은 모두 20:34:00~02 KST다. 이는 **sink 저장 성공** 근거이며 사람의 열람/푸시 수신을 뜻하지 않는다. 실제 ID·원문은 Wiki/Git에 저장하지 않는다.

운영 적용 직전 현재 pending과 영수증을 재조회한다. A 설치 자체는 8건을 변경하지 않는다. 기존 Worker가 다음 주기에 새 수신 성공 응답을 받은 뒤 ACK하도록 둔다. 한 번에 최대 5건이므로 8건은 최소 두 주기가 필요하다. 수신 실패 건은 pending 유지·backoff 대상이며 확인 없이 완료 처리하지 않는다.

### B — 기존 notification-v1 소비 계약 설치

[Migration](../supabase/candidates/notification_consumer_recovery/20261130113342_personal_notification_consumer.sql) · [사전 SELECT](../supabase/candidates/notification_consumer_recovery/preflight.sql) · [사후 SELECT](../supabase/candidates/notification_consumer_recovery/verify.sql) · [원복](../supabase/candidates/notification_consumer_recovery/rollback.review.sql).

기존 소스 `e2b9b61`의 `public.user_notifications`, private 인증 guard 및 소비 RPC 4개를 복원한다. list(limit/offset/unread_only)→notification-v1 객체(items 배열·unread·페이지 메타데이터), unread_count→정수, mark_read→boolean, mark_all_read→정수(앱은 반환값을 사용하지 않음). 새 중복 inbox/RPC를 만들지 않는다. 과거 원본의 Credit/결제 producer trigger는 포함하지 않는다. 기존 notice 함수·본문·읽음 데이터는 변경하지 않는다.

인증 UID와 기존 account_private.allowed를 사용한다. RLS로 본인 데이터만 조회, 직접 쓰기 차단, 다른 사용자 ID 읽음 처리 false, 탈퇴 차단·미인증 거절, 0건 []/0 정상 응답을 검증했다. 신규 알림 생성/배지 알림 발행은 이번 소비 복구와 별도다. 설치만으로 실제 학생 알림이 생성됐다고 보고하지 않는다. 원복은 신규 소비 RPC 실행 권한만 회수하고 table·기존 수신/읽음 이력을 보존한다. APP88/89는 재빌드 없이 서버 계약 복구 가능하나 실제 단말 성공은 설치 후 확인해야 한다.

### Owner 적용 순서와 중단 기준

1. A/B 각각 승인 여부를 구분하고 대상 프로젝트 `stlhijzpjfgwwdgunlsd`를 확인한다. 전체 migration push/과거 producer SQL 실행 금지.
2. 먼저 해당 preflight SELECT 결과와 함수 정의/ACL·기존 데이터 스냅샷을 비공개로 보관한다. A 원본 3함수 해시 일치·sidecar 없음, B table/4함수 없음·기존 auth/allowed 있음이 조건이다. 기존 데이터나 정의가 바뀌었으면 적용 중단 후 차이 확인.
3. 승인된 파일 **하나만** transaction으로 실행한다. 권장 A→관측→B지만 두 변경은 의존하지 않으며 별도 적용·원복 가능하다. 적용 시각/파일 해시/실행 결과를 이 문서에 기록하고 migration 이력도 해당 버전만 정합화한다.
4. 각 verify SELECT로 함수/권한/상태·기존 공지 해시를 비교한다. A는 원본 삭제 사실 보존, 정상 Worker ACK만 pending 변경. B는 본인 테스트 계정으로 list/count/읽음/0건 확인; 운영 일반 사용자 데이터를 테스트 목적으로 수정하지 않는다.
5. 검증 실패 시 추가 적용 중단. A는 hash-guard 원복, B는 revoke 원복을 독립 실행한다. 함수 drift 시 원복도 멈추고 현재 정의를 검토한다. 기존 자료 DROP/DELETE 또는 성공 ACK 역전 금지.

### 검증 결과 및 운영 관측 계획

|검증|결과|범위/한계|
|---|---|---|
|A 기존 23514 재현→수정|PASS|격리 PostgreSQL17, 합성 ERASED/CANCELLED/진행 요청|
|A 보호·권한·멱등성|PASS|terminal 9종 변조 거절, 동일/없는 ACK, 미claim/이벤트변경 ACK, 원본 사실 보존|
|A 재시도·동시성|PASS|8회 상한/pending 보존, 같은 이벤트 동시 claim 1회, 변경 이벤트 재시작|
|B 격리 소비 계약|PASS|0건·본인/타계정·미인증·탈퇴 차단·읽음·중복키·공지 sentinel 보존|
|A/B 독립 적용·원복|PASS|동시 설치 후 각각 원복, 상대 함수 해시/기록 보존|
|Flutter 알림·공지|**47 PASS**|4개 test 파일, APP88/89 4RPC DTO/파라미터 HTTP mock 포함|
|변경 테스트 정적 분석|PASS|notification_repository_test.dart, No issues found|
|운영 설치·실제 학생/단말·부하 감소|NOT TESTED|별도 승인 대기, 운영 수정 0|

재현 소스: A [local_test](../supabase/candidates/account_notification_ack_recovery/local_test.sql), [baseline](../supabase/candidates/account_notification_ack_recovery/baseline.fixture.sql), [동시성/독립 원복](../supabase/candidates/account_notification_ack_recovery/cross_package_test.py); B [local_test](../supabase/candidates/notification_consumer_recovery/local_test.sql). 모두 빈 격리 DB 전용이다. 운영 데이터 복제 없이 실행했고 local socket 접근은 sandbox 권한 확장으로 수행했다.

승인 적용 후 15분/1시간/완료된 24시간의 동일 edge 경로·분모로 ACK 400/23514, pending/attempts, notification 수신·checkpoint 별도 건수, 전체 요청을 비교한다. 설치 전 실행 중 요청은 따로 구분한다. 기대는 후속 ACK23514=0, 성공 수신된 기존8건 pending 해소, 같은 이벤트 반복 영수증 감소다. 공지200·APP88 목록200/빈 상태·로그인/계정격리도 확인한다. 비용 절감이나 월100만 대비 절감률은 관측 전 DONE으로 보고하지 않는다. 장애/상한 건은 운영자 조회 대상이며 감시 자동화 추가 배포는 없다.

### 통합 센터·배지 후속 인계와 릴리스

위 독립 feed/부분 실패/캐시/페이지네이션 계약과 기존 notices-system 관리자 기능을 Claude 검토 입력으로 사용한다. 첫 진입에 서비스 소식과 개인 알림을 직접 보여주고 [전체][서비스 소식][나의 알림] 제공. 서비스 업데이트 요약은 기존 공지의 서버 승인 내용으로 표시하고 사용자별 본문 복제 금지. 개인 알림 실패가 공지 노출을 막지 않게 한다. 읽음 버튼의 대상, 서버 기준 미읽음 수, 출처별 next-page, 계정별 캐시 및 로그아웃 폐기, 긴 제목/큰 글자/접근성, 허용 딥링크를 검토한다. 별도 검수 서비스·중복 인계문서·Claude 메시지 전송은 만들지 않았다.

[기존 배지 Catalog25 및 엔진 설계](study-badge-system-v1-design.md)에 ID별 원천·소급·진행률·지급 시점·승인/구현 상태를 확장했다. 기존 확정 원칙은 유지하고 수치 조건/일부 예외 정책만 Owner 판단 대상으로 구분했다. 지급 엔진·소급 dry-run은 설계이며 실제 지급/AI 판정은 하지 않았다.

**Owner 결정: 통합 알림센터·배지는 별도 신규 릴리스, 버전/빌드 추후 결정.** APP88 및 APP89 기존 산출물은 변경하지 않는다. 앞 절의 “89 포함 가능 권장안”은 이 결정으로 대체한다. 이번 변경은 SQL 후보·테스트·Wiki이며 lib/네이티브/IPA/AAB/Archive 변경·빌드·배포 없음.

### 통합 알림센터 Claude UI/UX 설계 — 2026-11-30

위 독립 feed·부분 실패·캐시·페이지네이션·딥링크 계약을 Claude가 UI/UX로 구체화했다. 최초 진입 공지 직접 표시 + `[전체][서비스 소식][나의 알림]` 필터, 서비스 업데이트 제목+핵심 변경 2줄, 상단 고정·읽지않음·모두 읽음(대상/서버 cutoff 정의), 정상0건/부분실패(공지는 표시·개인만 재시도)/전체실패/캐시 상태, 긴 제목·큰 글자·스크린리더·허용 target 딥링크를 포함한다. 서버 소비 RPC 복구 여부와 독립적으로 부분 실패를 견디는 UI다. 운영 변경·발송·배포 0. [학생 활성화 UI/UX 명세](student-activation-ui-20261130.md#결과물-1--통합-알림센터-uiux). DESIGNED / NOT_IMPLEMENTED.


## 2026-11-30 A 최종 경계 검토 — APPLY HOLD

**앞 절 504f8e8의 A 적용 준비 완료 판정을 철회한다. A-2는 운영 적용하지 않는다.** B는 독립 계약이나 Owner 지정 순서에 따라 A 완료 후 진행한다. 운영 DB 변경·배포·전체 진단 재실행 없음.

### 지연 ACK / 신규 claim 경쟁: 운영 적용 차단 결함

기존 worker.ts118~128은 notify(event) 성공 뒤 ACK에 request_id만 보낸다. 단일 dispatch 안에서 순차 await하지만 dispatch 전체를 직렬화하는 전역 lease는 없다. 기존 삭제 작업 lease는 알림 수신까지 잠그지 않으며 알림 SELECT의 행 잠금은 DB transaction 종료 시 해제된다. 매분 실행과 외부 HTTP 요청·상태 전이 사이의 동시 실행을 배제하지 못한다. 10초 timeout은 요청 취소 경계이지 DB 이벤트 버전 fencing이 아니다. 후보 list는 fingerprint가 바뀌면 기존 대기시간과 무관하게 새 claim을 허용한다.

격리 추가 시나리오 하나: E1 claim → 같은 ID state 변경(E2) → E2 claim → E1의 p_id-only ACK → E2 pending=false. **결함 재현됨.** 새 이벤트 수신 없이 ACK된다. [재현 SQL](../supabase/candidates/account_notification_ack_recovery/delayed_ack_defect_test.sql). 기존 local_test는 E2 claim **전** stale ACK만 검증했고 concurrent test는 같은 이벤트 claim 중복만 확인했다. 과거 PASS는 이 경계를 보증하지 않으며 정정한다. 기존 ERASED8건 자체는 terminal이어서 상태변경 경로가 제한되지만 같은 RPC가 진행 중 요청에도 적용되므로 전체 안전성 근거가 될 수 없다.

최소 수정안(미구현): sidecar claim_token UUID를 매 claim마다 갱신, list 응답에 반환, Worker는 수신 성공한 event의 token을 ACK로 돌려보낸다. DB는 token·현재 fingerprint·pending을 함께 검사하고 불일치는 no-op. 같은 fingerprint로 되돌아오는 ABA도 토큰으로 차단한다. legacy p_id-only ACK는 이행 중 안전 no-op으로 유지하고 token 인자를 받는 ACK 계약을 추가한다. Worker는 token 없는 응답을 새 전송 대상으로 취급하지 않는다. DB 계약 선적용 → Worker token 전달 배포 → 정상 claim/수신/ACK 확인 순서이며 이행 중 pending 보존. 원복도 Worker/DB 버전 조합과 in-flight drain을 포함해야 한다. “Worker 재배포 불필요”는 이 수정안에 더 이상 해당하지 않는다. 실제 코드/SQL 수정·배포 및 수정 후 검증은 아직 하지 않았다.

### 재시도 소진 인지·재처리

needs_operator_review는 verify.sql의 SELECT 별칭일 뿐 알림/관리자 이벤트가 아니다. 후보 패키지에 관리자 경고 연결·자동 감시·재처리 RPC 없음. 기존 essay 운영 경고는 essay 비용/실패/지연 규칙이고 Finance 패널은 인증 상태 대상이며 이 새 sidecar를 조회하지 않는다. 따라서 기존 경고에서 자동 인지된다고 보장할 수 없다. 기존 Wiki도 외부 push/자동 background 경고 미구현을 명시한다. 운영 관리자 UI 실로그인 검증은 NOT_TESTED.

무인 운영 전 소진 건 가시성 또는 명시적 수동 점검 담당/주기를 확보해야 한다. 최소 보완안은 기존 관리자 경고 체계에 notification delivery exhausted 규칙을 연결하고 request/event 단위 중복을 막는 것(유료 인프라 없음). 수동 임시 점검은 기존 verify SELECT로 가능하나 자동 경보와 같지 않다. 안전 재처리안: 원인·수신영수증 확인 → 서버 관리자 권한 → 대상 request/token/version 일치 및 pending=true/ack 없음 재확인·행 잠금 → 기존 시도 이력을 append-only 보관 → 새 retry cycle/token 발급. pending=false 강제 변경·전체 attempts 초기화 금지. 현재 해당 재처리 실행 SQL/RPC는 준비되지 않았으므로 완료로 주장하지 않는다.

### 원복 이후 재적용

A-4는 metadata를 남기고 A-2는 존재시 중단한다. **현재 패키지에는 기록 보존 재적용 절차가 구현되어 있지 않다.** 테이블 DROP이나 존재 guard 제거로 우회하지 않는다. 기존 원본 함수 해시·sidecar 정확 schema/제약/RLS/권한 확인 후 기존 metadata/ACK 상태를 보존하며 함수만 재설치하는 별도 reapply 경로가 필요하다. 토큰 수정안에서는 원복 전/중 in-flight 토큰 무효화·세대 관리와 성공 ACK 유지도 포함한다. 첫 적용 자체의 실행 오류는 아니지만 운영 복구 패키지 완결성의 차단 항목으로 분류한다.

판정: A BLOCKED(수정 필요), 운영 적용0. 필수 선행은 token fencing 수정·추가 경계 검증, 소진 감시/안전 재처리 운영안, 기록 보존 재적용 검증. 자동 push/고급 대시보드·jitter는 후속 개선 가능. B와 배지·APP 배포 범위는 변경하지 않는다.


## 2026-12-01 토큰 ACK 구현 및 독립 B 제출

**A 코드·격리 계약 검증 DONE / 운영 적용·Worker 배포 APPROVAL_PENDING / 운영 효과 NOT_TESTED.** `f94150a`의 결함을 수정한 개발 소스는 `codex/ack-token-recovery-20261201` / **5f7dfa7**. 공식 main에는 검토용 SQL 후보·DB 테스트·이 문서만 선택 게시하고 Worker 제품 코드는 병합하지 않았다. 기존 Claude 설계·APP88·APP89 및 산출물 보존, DB/스케줄/배포/지급/Provider 변경0. 기존 11/30 A Migration은 계속 사용 금지이며 아래 token_v2만 신규 검토 대상이다.

### 계약과 Worker 변경

- `account_deletion_notifications_v2(p_limit default 5)`가 실제 claim마다 새 UUID token을 반환한다. request 행 잠금/SKIP LOCKED와 gate 공유 잠금으로 동시 claim/관리 전환을 조정한다. 동일 이벤트 재시도도 token이 바뀌며 최대8회/backoff 유지.
- `account_deletion_notification_ack_v2(p_id,p_token)`는 gate·pending·token·현재 fingerprint 일치를 검사한다. 이전/잘못된 token·중복 ACK는 no-op. 현재 이벤트 canonical payload의 UTC fingerprint도 함께 확인한다.
- legacy list는 `[]`, legacy ID-only ACK는 no-op. 구 Worker는 신 DB에서 전송/claim/시도 소진을 일으키지 않는다. 신 Worker가 구 DB를 만나면 v2 조회 실패를 기록 가능한 dispatch `notification_retryable=1`로 반환하고 legacy fallback 없이 기존 삭제/유지보수 흐름은 계속한다.
- Worker는 v2 조회/ACK만 변경한다. sink에 보내는 필드는 기존 request_id/deadline/state/error_code로 한정하고 원래 key 순서를 유지한다. token/내부 부가필드는 전송하지 않는다. JSON bytes 순서까지 검증했다. sink 실패 시 ACK 없음, ACK 실패 시 즉시 반복하지 않고 다음 예약 claim으로 재처리한다.
- terminal guard는 pending true→false **단독 변경**만 추가 허용한다. 기존 ID·상태·기한·신원 보호와 Auth 삭제에 따른 기존 subject 분리 예외 유지.

[Worker 소스](https://github.com/LC3808/legendstudy-app/blob/5f7dfa7/supabase/functions/account-deletion-worker/worker.ts) · [토큰 전송 테스트](https://github.com/LC3808/legendstudy-app/blob/5f7dfa7/supabase/functions/account-deletion-worker/token_worker_test.ts).

### Owner A 운영 패키지

|단계|파일/의미|
|---|---|
|사전 확인|[preflight.sql](../supabase/candidates/account_notification_ack_recovery/token_v2/preflight.sql): 원본 함수/트리거·권한·pending·기존/new table 부재|
|정지 상태 설치|[20261201042231 Migration](../supabase/candidates/account_notification_ack_recovery/token_v2/20261201042231_account_notification_token_recovery.sql): gate=false, 기존 pending 변경 없음|
|배포 후 활성화|[activate.sql](../supabase/candidates/account_notification_ack_recovery/token_v2/activate.sql): 검증된 신 Worker 배포 확인 후 Owner만 실행|
|조회·소진 확인|[verify.sql](../supabase/candidates/account_notification_ack_recovery/token_v2/verify.sql): gate/상태/감사집계 및 소진 request·cycle·token·cooldown|
|개별 재처리|[retry-one.sql](../supabase/candidates/account_notification_ack_recovery/token_v2/retry-one.sql): Owner가 조회된 request/token과 비민감 원인근거를 입력; 기본 zero UUID는 변경0|
|안전 원복|[rollback.sql](../supabase/candidates/account_notification_ack_recovery/token_v2/rollback.sql): 전달 정지·in-flight token 무효화, 기록/성공 ACK 보존|
|보존 재적용|[reapply.sql](../supabase/candidates/account_notification_ack_recovery/token_v2/reapply.sql): 신 Worker 확인 뒤 기존 설치 재활성화, 테이블 재생성/횟수 초기화 없음|
|drift 기준|[expected-manifest.json](../supabase/candidates/account_notification_ack_recovery/token_v2/expected-manifest.json): 함수 정의와 schema fingerprint|

activate/retry/rollback/reapply는 함수 hash·table column/default/constraint·RLS·ACL 검사 후 실행하며 다르면 transaction 중단한다. **원복은 원래 결함 함수로 되돌리는 DDL 삭제가 아니라 비파괴적인 전달 중지**다. gate/sidecar/감사/수정 guard/legacy no-op 함수는 유지한다. 이 상태에서 구 Worker로 원복해도 알림 전송/시도 소진이 없다. 원래 ID-only ACK와 무제한 list를 되살리는 전면 원복은 제공하지 않는다. fresh Migration 재실행은 의도적으로 거절하며 재적용에는 reapply.sql을 사용한다.

설치 baseline은 기존 11/30 A 미적용 상태다. 옛 notification_delivery가 이미 생겼거나 함수/권한이 달라졌다면 자동 업그레이드하지 않고 중단한다. 코드/SQL만으로 운영 배포 완료를 주장하지 않는다.

### 전환 절차와 실패 경계

**구 DB+구 Worker는 이미 알려진23514/반복전송 결함 상태**다. 새 패키지를 설치하기 전에는 이를 해결했다고 주장할 수 없다. 초기 전환 중 DB 적용 자체가 실패해도 종전 반복전송을 방치하지 않으려면 다음 짧은 유지보수 절차를 별도 승인받는다.

1. Owner가 기존 `legendstudy_account_deletion_dispatch_worker` 스케줄·활성 상태와 배포 버전을 기록한다. 해당 dispatch cron을 잠시 정지하는 조치는 **별도 승인 후에만** 수행한다. 이는 알림뿐 아니라 삭제 dispatch도 멈추므로 짧은 유지보수 창으로 관리한다. 이번 작업에서는 실행0.
2. 구 Worker 실행 중 요청의 종료를 실제 로그로 확인한다. 단순10초대기/cron HTTP 응답만으로 전체 dispatch 종료로 판단하지 않는다. 5분 내 종료·작업 진행이 안 되면 Owner에게 중단 원인과 삭제 처리 지연을 보고하며 무기한 무인 정지하지 않는다.
3. 사전 SELECT 일치 시 새 Migration 적용(gate=false). 오류 시 전체 transaction rollback. 아직 변경이 없다면 구 DB/Worker의 알려진 결함도 그대로이므로 실패 복구 판단 없이 cron을 자동 재개하지 않는다.
4. 개발소스5f7dfa7의 Worker만 기존 배포 절차로 배포하고 버전·진입점 확인. 실패하면 gate=false 유지, 정상적인 삭제 처리 재개를 위해 기존 Worker를 **신 DB**에 되돌릴 수 있다(legacy list []). 알림 pending은 보존되고 전달 시도는 소비되지 않는다.
5. Worker 배포 성공/원복 선택 확인 후 cron을 원래 스케줄로 재개한다. gate=false에서 삭제/유지보수 흐름·알림0전송을 확인한다. 신 Worker가 확인된 경우에만 activate 실행.
6. 기존8건은 다음 정상 claim→sink 성공→token ACK로 처리한다. 설치/검증 SQL이 강제 ACK하지 않는다. 5건씩이므로 최소2주기이며 실제 완료시각은 운영 로그로 확인한다.
7. 이상 발생 시 rollback으로 먼저 전달을 정지한 뒤 Worker 원복 가능. reapply는 신 Worker 준비/manifest 일치/기존 기록 보존 확인 후 실행. 구 토큰은 재활성화 후에도 유효해지지 않는다.

동일 이벤트의 sink 성공 후 ACK 실패/프로세스 중단은 **at-least-once 전달**이므로 같은 이벤트 재수신이 가능하다. exactly-once 외부 수신을 보장하지 않는다. token fencing으로 새 이벤트 오ACK를 막고, backoff/최대8회로 무한전송을 막는다. 전환 중 gate=false/legacy no-op은 전달 시도를 소비하지 않는다. 실제 cron 정지·배포·drain 시간 측정은 NOT_TESTED이며 mock/격리 결과와 구분한다.

### 소진 점검 및 안전한 재처리

초기에는 Owner의 명시적 수동 점검을 사용한다. activate 후15분/1시간, 첫24시간 매시간, 안정화 이후 매일 verify.sql 확인을 운영 체크리스트로 제안한다. 자동 관리자 경고·외부 push는 구현하지 않았다. 기존 관리자 체계에 연결 가능한 후보지만 별도 UI/경고 기능을 이번 복구에 추가하지 않는다. 추가 유료 인프라0.

소진 행의 request_id+cycle+claim_token으로 사건을 식별한다. 마지막 시도 cooldown이 지난 뒤 수신영수증/실패원인 확인→원인 해결→해당 건의 expected token과 비민감 사유로 retry-one 실행. `true`는 새 cycle 1개, `false`는 변경0이므로 상태 재확인하며 무작정 반복하지 않는다. 함수는 pending/미ACK/attempts=8/동일 fingerprint/token/cooldown을 검증하고 행 잠금으로 관리자 중복 재처리를 차단한다. 이전시도8개와 retry 사유는 private 감사 이력에 보존, cycle 증가·새 token 생성, 실제 claim 때 token 재발급. 일반사용자·Worker·service_role은 제어/재처리/감사 조회 권한 없음. postgres SQL 운영자 전용이다.

기존 데이터 보존7항: ①claim·ACK·retry 발생시각 분리 ②삭제 원본 사실 유지 ③시도/재처리 append 감사로 과거 소실 방지 ④기존 request/auth ID 변경 없음 ⑤수신 사건을 학생 행동·성과로 오인하지 않음 ⑥private 권한·원 요청 retention 종료 시 FK cascade 동반정리 ⑦pending/attempts는 파생 전달 상태, 원문 payload/토큰을 외부 로그로 확대하지 않음. 토큰은 private 감사에만 보관하며 원본 학생 답안·Credit·결제 변경0.

### 검증 매트릭스

|ID|격리/Mock 검증|결과|
|---|---|---|
|A01|정상 claim→token ACK|PASS|
|A02|같은 token 중복 ACK·감사 중복 없음|PASS|
|A03|잘못된 token|PASS(no-op)|
|A04|E1 claim→E2 변경→E1 ACK|PASS(no-op)|
|A05|E1→E2 변경→E2 claim→E1 ACK, legacy ACK|PASS(no-op)|
|A06|E2 정상 ACK|PASS|
|A07|같은 이벤트의 이전 재시도 token|PASS(no-op)|
|A08|두 DB 세션 동시 claim|PASS(단일 claim)|
|A09|수신 성공 뒤 ACK transaction 실패→재시도|PASS|
|A10|Worker 중단 모델·대기 후 새 token|PASS|
|A11|8회 소진·pending 유지·즉시 reset 차단|PASS|
|A12|운영자 한 건 재처리·두 운영자 CAS|PASS(한 번만 true)|
|A13|기존8회·재처리·후속 ACK 이력|PASS|
|A14|terminal 상태·ID보호 관련 기존 필드 변경 차단|PASS(검사한 mutation 범위)|
|A15|일반계정 차단·Worker/service_role 운영자기능 차단|PASS|
|A16|원본DB 원본Worker baseline, 신규DB 구Worker/정지, 신규Worker 구DB 실패, DB mid-DDL 실패 atomic|PASS(계약); 실제 배포·스케줄 NOT_TESTED|
|A17|전달 정지 원복·in-flight 무효화, B 설치/원복 독립|PASS|
|A18|이력 보존 재적용·성공ACK 유지·ACL/schema drift 거절|PASS|

추가: gate row 누락 시 fail-closed PASS. Worker 전체 **62 PASS / 0 FAIL**, `deno check .../index.ts` PASS. sink 네 필드·key 순서·내부 token 제거·수신 실패 시 미ACK 검증 PASS. [격리 재현 스크립트](../supabase/candidates/account_notification_ack_recovery/token_v2/test_contract.py)는 PostgreSQL17 로컬 소켓의 **새 빈 DB 전용**이며 baseline.fixture 후설치한다. 시간 경과는 합성 metadata로 모델링, 실제 8회 대기시간 실측이 아니다. 운영 학생/실기기·실제 sink/Worker 배포·운영 요청량 감소는 NOT_TESTED.

### 독립 B 상태 및 관측

Owner에게 기존 B-1~4 **SQL 원문을 변경 없이 먼저 제출**했다. [B package](../supabase/candidates/notification_consumer_recovery/20261130113342_personal_notification_consumer.sql)는 A 완료와 무관하게 Owner 적용 가능하다. 이번에 B 운영 SQL은 실행하지 않았으며 새 승인 전에 직접 적용하지 않는다. B 실행 결과 수신 후APP88/89 인증 RPC·0건·계정격리·공지 hash/조회 보존을 확인한다. 이번 A에 Flutter 변경/재빌드 없음; 이전47PASS를 최신 실기기 PASS로 확대하지 않는다.

A 운영 활성화 이후15분/1h/24h 동일 경로 로그로 ACK23514,기존8건 pending/수신영수증,새 tokenACK 성공,claim/ops_record 요청량을 비교한다. 구 11/29 일별36,254/ACK8,744 기준과 다른 날짜·분모의 차이를 구분한다. 소비 B의404복구와 A의반복전송 감소는 독립 집계한다. 관측 전 비용절감 DONE 금지.


## 2026-12-01 B 운영 복구 종료 및 A 최종 전환 패키지

**B 개인 알림 조회 복구 DONE — Owner 14:21 KST 실제 APP 정상 확인.** Owner가 B-2를 SQL Editor에서 직접 실행했다. 에이전트는 재실행/운영 쓰기0. 14:25~후속 SELECT: 테이블/RLS/소비4RPC/definer/빈search_path/인증실행true·익명/service실행false/직접테이블권한0 일치. 현재inbox0행, 공지공개3건. 14:15–14:25 KST 운영로그: list200 1건,unread200 1건,notice_list200 13건,해당경로non200 0. 개인PGRST202/404가 이 관측구간에서 해소된 근거이며 월전체/양OS전수/알림생성완료가 아니다. 실제iOS client 요청 확인; 빌드번호와 Android 전수검증 NOT_TESTED.

공지9함수 해시·권한은 **기존 계약과 일치**. 5개는11/2 보관DB정의, media2개는rich-v1, editor2개는WEB519f22a(11/7)의notice-editor-v2 소스를 격리PostgreSQL에서정규화한해시와대조했다. v1에만비교하면editor2개는차이가나므로v2정식변경을반영했다. 권한은기존GRANT계약과일치. 직전B-1실행의원시결과를Owner에게받았다는뜻은아니다. [9개해시/관측기록](../supabase/candidates/notification_consumer_recovery/production-verification-20261201.json).

**B Migration 이력 정합성 PARTIAL:** 실제객체는설치됐으나 `20261130113342` 또는동일소비계약의schema_migrations행은없다. SQL Editor실행은이력자동기록을보장하지않는다. 아래metadata repair는별도Owner승인/실행대상이며B-2재적용금지. 조회복구DONE과관리이력잔여를분리한다. 알림생성producer/배지발행은별도미구현.

### 실제 운영 Worker 및 인증 정정

A dispatch는 **Supabase Edge Function** `account-deletion-worker`다. cronjob2→`https://stlhijzpjfgwwdgunlsd.supabase.co/functions/v1/account-deletion-worker/dispatch`, 매분active=true. Worker ACTIVE v38, verify_jwt=false, bundle SHA256 `fad74e88a2b5308f19b165e33759bf28b71818d67ba3b4853e55266a452f86a6`. sink도Supabase `account-ops-sink` v29다. CloudflareWorker에배포하지않는다.

Supabase CLI2.114.0 관리조회 PASS. Cloudflare 기존OAuth의read-only user조회 **HTTP403**,재인증/토큰교체0. Cloudflare는별도관리문제이며이번A의필수배포인증이아니다. 필요시Owner `npx wrangler whoami`,실패시`npx wrangler login`후재확인. Finance/RegistrySecret/배포변경금지. [공식Wrangler명령](https://developers.cloudflare.com/workers/wrangler/commands/general/).

**배포 소스 정정: 5f7dfa7 그대로 배포 금지 → 710f400 사용.** 실제v38에는혜택실패진단(server.ts/benefit-diagnostics.ts/worker.ts)이있어옛후보로덮어쓰면그진단이사라진다. v38을기준으로token ACK만통합했다. 운영11개파일중10개byte-identical,worker.ts만알림계약·notification_retryable필드변경. 혜택정책/지급로직변경0. [파일manifest](../supabase/candidates/account_notification_ack_recovery/token_v2/rollout/worker-manifest.json). 기존62검사+운영혜택진단보존회귀1=**63PASS**,타입검사PASS. DB SQL/A01–18은동일하므로전체재진단재실행없음.

### 1. 적용 전 확인 SQL

운영변경은아직승인전이다. 아래순서를통째로자동실행하지않고단계마다결과를확인한다. 원본3함수해시일치,옛sidecar/v2table부재,보호트리거활성,현재pending8건을확인했다. 직전실행시다시조회하고drift면중단.

```sql
-- READ ONLY: do not invoke notifications() after install: it claims a delivery attempt.
select p.oid::regprocedure signature,md5(pg_get_functiondef(p.oid)) hash,p.proacl from pg_proc p where p.oid in ('account_private.guard_request()'::regprocedure,'public.account_deletion_notifications(integer)'::regprocedure,'public.account_deletion_notification_ack(uuid)'::regprocedure);
select to_regclass('account_private.notification_delivery') delivery_must_be_null;
select state,notification_pending,count(*) from public.account_deletion_requests group by state,notification_pending;
select jobname,schedule,active from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';
-- Expected original hashes: guard ec2b8f8ffcb86b30a001265563b0d16d; list ec59befb802d9fff30caee85ab73d3c1; ACK 1ad4b8b75e09962770107b96c62871a8.

select to_regclass('account_private.notification_gate_v2'),to_regclass('account_private.notification_delivery_v2'),to_regclass('account_private.notification_audit_v2');
select tgname,tgenabled,pg_get_triggerdef(oid) from pg_trigger where tgrelid='public.account_deletion_requests'::regclass and not tgisinternal;
```

### 2. 인증·배포 전 소스 보관 명령

다음은조회/로컬준비만한다. Downloads의새임시폴더에보관하여APP89/기존checkout을덮어쓰지않는다. CLI인증실패시`supabase login`을Owner가직접수행한다. 비밀번호/토큰채팅전달금지. download또는manifest불일치면cron정지전에중단. [Supabase공식배포](https://supabase.com/docs/guides/functions/deploy).

```sh
ACK_REPO=/Users/woojinchang/.codex/worktrees/app-release-rc-20261113/legendstudy-app
ACK_RUN=$(mktemp -d /Users/woojinchang/Downloads/legendstudy-ack-20261201.XXXXXX)
mkdir -p "$ACK_RUN/candidate" "$ACK_RUN/before/supabase" "$ACK_RUN/after/supabase"
git -C "$ACK_REPO" fetch origin codex/ack-token-recovery-20261201
git -C "$ACK_REPO" archive 710f400 supabase/config.toml supabase/functions/account-deletion-worker | tar -x -C "$ACK_RUN/candidate"
cp "$ACK_RUN/candidate/supabase/config.toml" "$ACK_RUN/before/supabase/config.toml"
cp "$ACK_RUN/candidate/supabase/config.toml" "$ACK_RUN/after/supabase/config.toml"
supabase functions list --project-ref stlhijzpjfgwwdgunlsd --output json
supabase functions download account-deletion-worker --project-ref stlhijzpjfgwwdgunlsd --use-api --workdir "$ACK_RUN/before"
python3 "$ACK_REPO/supabase/candidates/account_notification_ack_recovery/token_v2/rollout/verify_worker.py" before "$ACK_RUN/before/supabase/functions/account-deletion-worker"
python3 "$ACK_REPO/supabase/candidates/account_notification_ack_recovery/token_v2/rollout/verify_worker.py" after "$ACK_RUN/candidate/supabase/functions/account-deletion-worker"
```

### 3. 기존 스케줄 정지 — 별도 승인 후

job2·매분·command해시·현재active=true일때만정지한다. command/secret/schedule수정0. 성공후active=false,나머지값동일이어야한다. 실제운영실행NOT_TESTED.

```sql
-- Owner approval required. Only the existing job's active flag changes.
begin;
set local lock_timeout='5s';
do $$ declare j record;begin
 select jobid,schedule,active,md5(command) command_hash into strict j
 from cron.job where jobname='legendstudy_account_deletion_dispatch_worker' for update;
 if j.jobid<>2 or j.schedule<>'* * * * *' or j.command_hash<>'6be7fb9e0541eea0c0644bffb35a0fbf' or j.active is distinct from true
 then raise exception 'CRON_STATE_DRIFT_STOP';end if;
 perform cron.alter_job(j.jobid,active:=false);
end $$;
commit;
select jobid,jobname,schedule,active,md5(command) command_hash
from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';
```

### 4. 기존 Worker 종료 확인

cron succeeded는비동기HTTP enqueue성공이지Worker완료가아니다. 아래queue0 + activefalse를확인하고SupabaseLogs Explorer의function_edge_logs에서function_id=`7d3e6584-dbea-4624-a328-57d4ddcb53f3`,pathname끝`/dispatch`의마지막실행종료/상태를확인한다. 정상200반환은handler가dispatch를await한결과다. timeout/종료불명확시진행하지않는다.

종전“5분내”는drain완료보증으로사용하지않는다. [공식상한](https://supabase.com/docs/guides/functions/limits)은유료planwallclock400초이므로보수적유지보수창10분을확보하고queue가빈시점과마지막발견된호출중늦은시점부터최소420초+로그종료확인을사용한다. 새로운요청이계속되거나종료를입증하지못하면계속정지한채Owner에게알리고임의Migration/활성화금지. 실제drain은NOT_TESTED,이번대기/정지실행0. 삭제dispatch도함께정지되므로무기한방치하지않는다.

```sql
-- Read-only. Cron success means enqueue, NOT Worker completion.
select now() at time zone 'Asia/Seoul' checked_kst,jobid,schedule,active
from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';
select count(*) as queued_dispatch_requests from net.http_request_queue
where url='https://stlhijzpjfgwwdgunlsd.supabase.co/functions/v1/account-deletion-worker/dispatch';
select runid,status,start_time,end_time from cron.job_run_details
where jobid=2 order by start_time desc limit 10;
-- Also check Edge Function invocation completion. Empty queue alone is insufficient.
```

### 5. 전달 정지 상태 DB Migration

정상은COMMIT/gate=false/기존8건pending보존이다. hash/ACL/table충돌오류면부분재실행금지. Worker는아직배포하지않는다.

```sql
-- Owner approval required. A only. No pending rows are acknowledged by installation.
begin;
set local lock_timeout='5s';
do $$ begin
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'ec59befb802d9fff30caee85ab73d3c1' then raise exception 'BASELINE_DRIFT_account_deletion_notifications';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'1ad4b8b75e09962770107b96c62871a8' then raise exception 'BASELINE_DRIFT_account_deletion_notification_ack';end if;
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ec2b8f8ffcb86b30a001265563b0d16d' then raise exception 'BASELINE_DRIFT_guard_request';end if;
 if has_function_privilege('authenticated','public.account_deletion_notification_ack(uuid)','EXECUTE') or has_function_privilege('anon','public.account_deletion_notifications(integer)','EXECUTE') then raise exception 'BASELINE_ACL_DRIFT';end if;
 if to_regclass('account_private.notification_delivery') is not null then raise exception 'DELIVERY_TABLE_EXISTS';end if;
 if to_regclass('account_private.notification_delivery_v2') is not null then raise exception 'V2_ALREADY_INSTALLED_USE_REAPPLY';end if;
end $$;
CREATE OR REPLACE FUNCTION account_private.guard_request()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$begin
 if new.requested_at<>old.requested_at or new.scheduled_deletion_at<>old.scheduled_deletion_at or new.id<>old.id then raise exception 'immutable deadline' using errcode='23514';end if;
 if old.subject_id is not null and new.subject_id is null and not exists(select 1 from auth.users where id=old.subject_id) and (to_jsonb(old)-'subject_id')=(to_jsonb(new)-'subject_id') then return new;end if;
 if old.notification_pending is true and new.notification_pending is false
 and (to_jsonb(old)-'notification_pending')=(to_jsonb(new)-'notification_pending') then return new;end if;
 if old.state in ('ERASED','CANCELLED') then raise exception 'terminal request' using errcode='23514';end if;
 if old.subject_id is distinct from new.subject_id and not(new.subject_id is null and not exists(select 1 from auth.users where id=old.subject_id)) then raise exception 'invalid subject detach' using errcode='23514';end if;
 return new;
end$function$;


-- No delivery until the Owner enables the verified v2 Worker.
create table account_private.notification_gate_v2 (
 singleton boolean primary key default true check(singleton), enabled boolean not null default false
);
insert into account_private.notification_gate_v2 values(true,false);
create table account_private.notification_delivery_v2 (
 request_id uuid primary key references public.account_deletion_requests(id) on delete cascade,
 fingerprint text not null, cycle integer not null default 1 check(cycle>0),
 attempts integer not null default 0 check(attempts between 0 and 8),
 claim_token uuid not null, next_attempt_at timestamptz not null,
 acknowledged_at timestamptz
);
-- Append-only through the authorized functions; follows request retention.
create table account_private.notification_audit_v2 (
 id bigint generated always as identity primary key,
 request_id uuid references public.account_deletion_requests(id) on delete cascade,
 action text not null check(action in ('claim','ack','retry','pause','enable')),
 cycle integer, attempt integer, token uuid, fingerprint text,
 reason text, actor text not null default session_user,
 recorded_at timestamptz not null default clock_timestamp()
);
do $$declare t text;begin
 foreach t in array array['notification_gate_v2','notification_delivery_v2','notification_audit_v2'] loop
 execute format('alter table account_private.%I enable row level security',t);
 execute format('revoke all on account_private.%I from public,anon,authenticated,service_role,account_lifecycle_worker',t);
 end loop;
end$$;
revoke all on sequence account_private.notification_audit_v2_id_seq from public,anon,authenticated,service_role,account_lifecycle_worker;
create function account_private.notification_event_v2(r public.account_deletion_requests)
returns jsonb language sql stable set search_path='' set timezone='UTC' as $$
 select jsonb_build_object('request_id',r.id,'deadline',r.scheduled_deletion_at,'state',r.state,'error_code',r.error_code)
$$;
revoke all on function account_private.notification_event_v2(public.account_deletion_requests) from public,anon,authenticated,service_role,account_lifecycle_worker;
-- Legacy Worker is harmless with new DB: no claim, no delivery, no spent attempts.
create or replace function public.account_deletion_notifications(p_limit integer default 20)
returns jsonb language sql security definer set search_path='' as $$select '[]'::jsonb$$;
create or replace function public.account_deletion_notification_ack(p_id uuid)
returns void language plpgsql security definer set search_path='' as $$begin return;end$$;
create function public.account_deletion_notifications_v2(p_limit integer default 5)
returns jsonb language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests;d account_private.notification_delivery_v2;
 e jsonb; fp text; enabled_ boolean; now_ timestamptz:=clock_timestamp(); result jsonb:='[]';
begin
 select enabled into enabled_ from account_private.notification_gate_v2 where singleton for share;
 if enabled_ is distinct from true then return result;end if;
 if p_limit is null or p_limit not between 1 and 5 then raise invalid_parameter_value;end if;
 for r in select q.* from public.account_deletion_requests q
 left join account_private.notification_delivery_v2 m on m.request_id=q.id
 where q.notification_pending and (m.request_id is null or
 m.fingerprint is distinct from md5(account_private.notification_event_v2(q)::text) or
 (m.attempts<8 and m.next_attempt_at<=now_))
 order by q.requested_at,q.id limit p_limit for update of q skip locked
 loop
 e:=account_private.notification_event_v2(r);fp:=md5(e::text);
 insert into account_private.notification_delivery_v2(request_id,fingerprint,claim_token,next_attempt_at)
 values(r.id,fp,gen_random_uuid(),now_) on conflict do nothing;
 select * into d from account_private.notification_delivery_v2 where request_id=r.id for update;
 if d.fingerprint is distinct from fp then
 update account_private.notification_delivery_v2 set fingerprint=fp,cycle=cycle+1,attempts=0,
 claim_token=gen_random_uuid(),next_attempt_at=now_,acknowledged_at=null where request_id=r.id returning * into d;
 end if;
 if d.attempts>=8 or d.next_attempt_at>now_ then continue;end if;
 update account_private.notification_delivery_v2 set attempts=attempts+1,claim_token=gen_random_uuid(),
 next_attempt_at=now_+make_interval(secs=>least(120*power(2,d.attempts)::integer,3600))
 where request_id=r.id returning * into d;
 insert into account_private.notification_audit_v2(request_id,action,cycle,attempt,token,fingerprint)
 values(r.id,'claim',d.cycle,d.attempts,d.claim_token,fp);
 result:=result||jsonb_build_array(e||jsonb_build_object('claim_token',d.claim_token));
 end loop;return result;
end$$;
create function public.account_deletion_notification_ack_v2(p_id uuid,p_token uuid)
returns void language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests;d account_private.notification_delivery_v2;enabled_ boolean;
begin
 select enabled into enabled_ from account_private.notification_gate_v2 where singleton for share;
 if enabled_ is distinct from true then return;end if;
 select * into r from public.account_deletion_requests where id=p_id for update;
 if not found or not r.notification_pending then return;end if;
 select * into d from account_private.notification_delivery_v2 where request_id=p_id for update;
 if not found or p_token is null or d.claim_token is distinct from p_token or d.attempts=0 or
 d.fingerprint is distinct from md5(account_private.notification_event_v2(r)::text) then return;end if;
 update public.account_deletion_requests set notification_pending=false where id=p_id;
 update account_private.notification_delivery_v2 set acknowledged_at=clock_timestamp() where request_id=p_id;
 insert into account_private.notification_audit_v2(request_id,action,cycle,attempt,token,fingerprint)
 values(p_id,'ack',d.cycle,d.attempts,p_token,d.fingerprint);
end$$;
-- Operator ONLY (postgres): compare-and-set, no force ACK and no bulk reset.
create function account_private.notification_retry_v2(p_id uuid,p_expected_token uuid,p_reason text)
returns boolean language plpgsql security definer set search_path='' as $$
declare r public.account_deletion_requests;d account_private.notification_delivery_v2;
begin
 perform 1 from account_private.notification_gate_v2 where singleton for share;
 if p_reason is null or length(trim(p_reason)) not between 5 and 200 then raise invalid_parameter_value;end if;
 select * into r from public.account_deletion_requests where id=p_id for update;
 if not found or not r.notification_pending then return false;end if;
 select * into d from account_private.notification_delivery_v2 where request_id=p_id for update;
 if not found or p_expected_token is null or d.claim_token is distinct from p_expected_token or
 d.attempts<>8 or d.acknowledged_at is not null or d.next_attempt_at>clock_timestamp() or
 d.fingerprint is distinct from md5(account_private.notification_event_v2(r)::text) then return false;end if;
 insert into account_private.notification_audit_v2(request_id,action,cycle,attempt,token,fingerprint,reason)
 values(p_id,'retry',d.cycle,d.attempts,d.claim_token,d.fingerprint,p_reason);
 update account_private.notification_delivery_v2 set cycle=cycle+1,attempts=0,claim_token=gen_random_uuid(),
 next_attempt_at=clock_timestamp() where request_id=p_id;
 return true;
end$$;
-- Safe rollback/reapply: pause invalidates in-flight tokens, keeps attempts and history.
create function account_private.notification_control_v2(p_enabled boolean,p_reason text)
returns void language plpgsql security definer set search_path='' as $$
declare current_ boolean;
begin
 if p_enabled is null or p_reason is null or length(trim(p_reason)) not between 5 and 200 then raise invalid_parameter_value;end if;
 select enabled into current_ from account_private.notification_gate_v2 where singleton for update;
 if not found then raise exception 'GATE_MISSING';end if;
 if current_=p_enabled then return;end if;
 update account_private.notification_gate_v2 set enabled=p_enabled where singleton;
 if not p_enabled then update account_private.notification_delivery_v2 set claim_token=gen_random_uuid() where acknowledged_at is null;end if;
 insert into account_private.notification_audit_v2(action,reason) values(case when p_enabled then 'enable' else 'pause' end,p_reason);
end$$;
revoke all on function account_private.notification_retry_v2(uuid,uuid,text),account_private.notification_control_v2(boolean,text)
 from public,anon,authenticated,service_role,account_lifecycle_worker;
revoke all on function public.account_deletion_notifications_v2(integer),public.account_deletion_notification_ack_v2(uuid,uuid)
 from public,anon,authenticated,service_role,account_lifecycle_worker;
grant execute on function public.account_deletion_notifications_v2(integer),public.account_deletion_notification_ack_v2(uuid,uuid)
 to service_role,account_lifecycle_worker;
-- Retain old execution grants but no-op semantics during transition.
commit;
```

### 6. 신규 Worker 배포 명령 — Owner 승인 후

SQL설치성공·gate=false·구실행종료후한함수만배포한다. no-verify-jwt는기존설정을보존하며handler의dispatch secret검사를유지한다. secret설정명령/전체함수deploy/prune없음.

```sh
supabase functions deploy account-deletion-worker --project-ref stlhijzpjfgwwdgunlsd --no-verify-jwt --use-api --workdir "$ACK_RUN/candidate"
```

### 7. 신규 버전·계약 확인

ACTIVE·같은function ID·verify_jwt=false·새version·파일11개after일치를확인한다. 버전이정확히39일것이라고가정하지않는다. 새source확인전에스케줄복원/활성화금지. 소스10개보존과token RPC사용이manifest에포함된다.

```sh
supabase functions list --project-ref stlhijzpjfgwwdgunlsd --output json
supabase functions download account-deletion-worker --project-ref stlhijzpjfgwwdgunlsd --use-api --workdir "$ACK_RUN/after"
python3 "$ACK_REPO/supabase/candidates/account_notification_ack_recovery/token_v2/rollout/verify_worker.py" after "$ACK_RUN/after/supabase/functions/account-deletion-worker"
```

### 8. 기존 스케줄 복원

gate=false인상태에서원래매분스케줄만재개한다. 1회정상dispatch응답·notification_retryable=0·v2claim결과없음/전달시도미소비를확인한뒤활성화한다. 일반운영dispatch를검증목적으로수동호출하지않는다(삭제/혜택처리를실행하기때문).

```sql
-- Owner approval required. Only the existing job's active flag changes.
begin;
set local lock_timeout='5s';
do $$ declare j record;begin
 select jobid,schedule,active,md5(command) command_hash into strict j
 from cron.job where jobname='legendstudy_account_deletion_dispatch_worker' for update;
 if j.jobid<>2 or j.schedule<>'* * * * *' or j.command_hash<>'6be7fb9e0541eea0c0644bffb35a0fbf' or j.active is distinct from false
 then raise exception 'CRON_STATE_DRIFT_STOP';end if;
 perform cron.alter_job(j.jobid,active:=true);
end $$;
commit;
select jobid,jobname,schedule,active,md5(command) command_hash
from cron.job where jobname='legendstudy_account_deletion_dispatch_worker';
```

### 9. 전달 활성화

manifest/권한/RLS일치시에만gate=true. 기존8건은이후정상수신+tokenACK로처리,강제ACK없음. 5건씩최소2주기. 신규claimRPC를확인용으로직접호출금지.

```sql
-- Owner only. Never automatically executed. Data and successful ACKs are retained.
begin;
set local lock_timeout='5s';
do $check$ declare schema_hash text; n text; role_ text; begin
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ab2d5125e6490b20152eed688925903b' then raise exception 'DEFINITION_DRIFT: account_private.guard_request()';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'7f4717b359a092095bd42fcd77bb45cd' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'ca61f5917678e879ab3eb53144a12263' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack(uuid)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications_v2(integer)'::regprocedure))<>'49c18d14fd641ba6359c92ae906116d5' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications_v2(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack_v2(uuid,uuid)'::regprocedure))<>'641196d74a0d8847a93560138c1b3eef' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack_v2(uuid,uuid)';end if;
 if md5(pg_get_functiondef('account_private.notification_retry_v2(uuid,uuid,text)'::regprocedure))<>'81a18e587eda199800623ceb76738395' then raise exception 'DEFINITION_DRIFT: account_private.notification_retry_v2(uuid,uuid,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_control_v2(boolean,text)'::regprocedure))<>'7b79a453fb900d4d1ce181f0d62ee7ee' then raise exception 'DEFINITION_DRIFT: account_private.notification_control_v2(boolean,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_event_v2(public.account_deletion_requests)'::regprocedure))<>'b2e36ea45e30b9db62f5ad7386087cab' then raise exception 'DEFINITION_DRIFT: account_private.notification_event_v2(public.account_deletion_requests)';end if;
select md5(coalesce(string_agg(piece,'|' order by piece),'')) into schema_hash from (
select c.relname||':'||a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text||':'||a.attidentity::text||':'||coalesce(pg_get_expr(d.adbin,d.adrelid),'') piece
from pg_class c join pg_namespace n on n.oid=c.relnamespace join pg_attribute a on a.attrelid=c.oid
left join pg_attrdef d on d.adrelid=c.oid and d.adnum=a.attnum
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2') and a.attnum>0 and not a.attisdropped
union all select c.relname||':'||pg_get_constraintdef(k.oid) from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_namespace n on n.oid=c.relnamespace
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2')) x;
 if schema_hash<>'66c88fa3bbf7528363543c479e005b62' then raise exception 'SCHEMA_DRIFT';end if;
 if (select count(*) from account_private.notification_gate_v2)<>1 then raise exception 'GATE_MISSING';end if;
 foreach n in array array['notification_gate_v2','notification_delivery_v2','notification_audit_v2'] loop
 if not (select relrowsecurity from pg_class where oid=('account_private.'||n)::regclass) then raise exception 'RLS_DRIFT';end if;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_table_privilege(role_,'account_private.'||n,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'TABLE_ACL_DRIFT';end if;
 end loop;end loop;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_function_privilege(role_,'account_private.notification_retry_v2(uuid,uuid,text)','EXECUTE') or has_function_privilege(role_,'account_private.notification_control_v2(boolean,text)','EXECUTE') then raise exception 'CONTROL_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['anon','authenticated'] loop
 if has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'CLIENT_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['service_role','account_lifecycle_worker'] loop
 if not has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or not has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'WORKER_ACL_DRIFT';end if;
 end loop;
end $check$;
select account_private.notification_control_v2(true,'Owner verified v2 Worker deployment');
commit;
```

### 10. 적용 후 검증

pending감소·ack감사발생·소진0·권한/RLS보존확인. 실제sink수신로그와대조하며SQL상pendingfalse만으로수신완료를추정하지않는다. activate후15분/1h/완료24h에동일경로/기간의HTTP400·23514·ACK수·ops_record수와전체분모를비교한다. 실제요청량감소/비용절감NOT_TESTED.

```sql
-- Read only. Never invoke a claim for diagnostics.
select * from account_private.notification_gate_v2;
select state,notification_pending,count(*) from public.account_deletion_requests group by state,notification_pending;
select action,count(*) from account_private.notification_audit_v2 group by action;
select d.request_id,d.cycle,d.attempts,d.claim_token,d.next_attempt_at,
 d.next_attempt_at<=clock_timestamp() as retry_window_elapsed
from account_private.notification_delivery_v2 d join public.account_deletion_requests r on r.id=d.request_id
where r.notification_pending and d.attempts=8 and d.acknowledged_at is null;
select p.oid::regprocedure,p.proacl,p.proconfig from pg_proc p where proname in
('account_deletion_notifications_v2','account_deletion_notification_ack_v2','notification_control_v2','notification_retry_v2');
select relname,relrowsecurity from pg_class where oid in
('account_private.notification_gate_v2'::regclass,'account_private.notification_delivery_v2'::regclass,'account_private.notification_audit_v2'::regclass);
```

다음관측문은PostgreSQL SQL Editor가아닌**Supabase Unified Logs Explorer**용이다. UI에서각관측기간을명시한다.

```sql
-- Supabase unified Logs Explorer, NOT PostgreSQL SQL Editor.
-- Select an explicit observation window: 15m / 1h / completed 24h.
select log_attributes['request.path'] path,
       log_attributes['response.status_code'] status,count(*) requests
from logs where source='edge_logs' and
(log_attributes['request.path'] like '/rest/v1/rpc/account_deletion_notification%'
 or log_attributes['request.path']='/rest/v1/rpc/account_ops_record')
group by path,status order by path,status;
-- Last completed invocations; time range selected in Logs Explorer.
select timestamp,log_attributes['version'] version,
 log_attributes['response.status_code'] status,
 log_attributes['execution_time_ms'] execution_ms
from logs where source='function_edge_logs'
 and log_attributes['function_id']='7d3e6584-dbea-4624-a328-57d4ddcb53f3'
 and log_attributes['request.pathname'] like '%/dispatch'
order by timestamp desc limit 20;
```

### 11. 소진 점검·개별 재처리

최초24h매시간/안정화후매일Owner수동점검. 자동경고미구현. verify의소진행request/token과수신실패근거확인,마지막cooldown경과후아래zero UUID둘을해당값으로교체한다. 개인정보/secret을사유에쓰지않는다. true=한건수락,false=변경0. 무작정반복/일괄초기화금지.

```sql
-- Owner SQL Editor only. Replace the two UUID placeholders and the reason.
-- Obtain expected_token from verify.sql for this exhausted event. Never guess it.
-- The all-zero placeholders intentionally match no production request.
begin;
set local lock_timeout='5s';
do $check$ declare schema_hash text; n text; role_ text; begin
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ab2d5125e6490b20152eed688925903b' then raise exception 'DEFINITION_DRIFT: account_private.guard_request()';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'7f4717b359a092095bd42fcd77bb45cd' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'ca61f5917678e879ab3eb53144a12263' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack(uuid)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications_v2(integer)'::regprocedure))<>'49c18d14fd641ba6359c92ae906116d5' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications_v2(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack_v2(uuid,uuid)'::regprocedure))<>'641196d74a0d8847a93560138c1b3eef' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack_v2(uuid,uuid)';end if;
 if md5(pg_get_functiondef('account_private.notification_retry_v2(uuid,uuid,text)'::regprocedure))<>'81a18e587eda199800623ceb76738395' then raise exception 'DEFINITION_DRIFT: account_private.notification_retry_v2(uuid,uuid,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_control_v2(boolean,text)'::regprocedure))<>'7b79a453fb900d4d1ce181f0d62ee7ee' then raise exception 'DEFINITION_DRIFT: account_private.notification_control_v2(boolean,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_event_v2(public.account_deletion_requests)'::regprocedure))<>'b2e36ea45e30b9db62f5ad7386087cab' then raise exception 'DEFINITION_DRIFT: account_private.notification_event_v2(public.account_deletion_requests)';end if;
select md5(coalesce(string_agg(piece,'|' order by piece),'')) into schema_hash from (
select c.relname||':'||a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text||':'||a.attidentity::text||':'||coalesce(pg_get_expr(d.adbin,d.adrelid),'') piece
from pg_class c join pg_namespace n on n.oid=c.relnamespace join pg_attribute a on a.attrelid=c.oid
left join pg_attrdef d on d.adrelid=c.oid and d.adnum=a.attnum
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2') and a.attnum>0 and not a.attisdropped
union all select c.relname||':'||pg_get_constraintdef(k.oid) from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_namespace n on n.oid=c.relnamespace
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2')) x;
 if schema_hash<>'66c88fa3bbf7528363543c479e005b62' then raise exception 'SCHEMA_DRIFT';end if;
 if (select count(*) from account_private.notification_gate_v2)<>1 then raise exception 'GATE_MISSING';end if;
 foreach n in array array['notification_gate_v2','notification_delivery_v2','notification_audit_v2'] loop
 if not (select relrowsecurity from pg_class where oid=('account_private.'||n)::regclass) then raise exception 'RLS_DRIFT';end if;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_table_privilege(role_,'account_private.'||n,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'TABLE_ACL_DRIFT';end if;
 end loop;end loop;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_function_privilege(role_,'account_private.notification_retry_v2(uuid,uuid,text)','EXECUTE') or has_function_privilege(role_,'account_private.notification_control_v2(boolean,text)','EXECUTE') then raise exception 'CONTROL_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['anon','authenticated'] loop
 if has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'CLIENT_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['service_role','account_lifecycle_worker'] loop
 if not has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or not has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'WORKER_ACL_DRIFT';end if;
 end loop;
end $check$;
select account_private.notification_retry_v2(
 '00000000-0000-0000-0000-000000000000'::uuid,
 '00000000-0000-0000-0000-000000000000'::uuid,
 'REPLACE: verified failure cause and recovery evidence'
) as retry_accepted;
commit;
-- true: exactly one new retry cycle. false: no mutation; re-read state, do not loop.
-- Final attempt cooldown must elapse first. No forced ACK, no bulk resets.
```

### 12. 안전 원복·재적용

DB원복은전달정지+구token무효화이며원본위험계약을되살리지않는다. 데이터·시도이력·성공ACK보존. 먼저아래rollback,그뒤필요시Worker를보관소스로원복한다. 정지된v2 DB에서구Worker list는[]이므로알림무한전송/시도소진없음. Migration실패로v2 DB가없다면이원복SQL을실행하지말고스케줄정지를유지한채원인확인한다.

```sql
-- Owner only. Never automatically executed. Data and successful ACKs are retained.
begin;
set local lock_timeout='5s';
do $check$ declare schema_hash text; n text; role_ text; begin
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ab2d5125e6490b20152eed688925903b' then raise exception 'DEFINITION_DRIFT: account_private.guard_request()';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'7f4717b359a092095bd42fcd77bb45cd' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'ca61f5917678e879ab3eb53144a12263' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack(uuid)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications_v2(integer)'::regprocedure))<>'49c18d14fd641ba6359c92ae906116d5' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications_v2(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack_v2(uuid,uuid)'::regprocedure))<>'641196d74a0d8847a93560138c1b3eef' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack_v2(uuid,uuid)';end if;
 if md5(pg_get_functiondef('account_private.notification_retry_v2(uuid,uuid,text)'::regprocedure))<>'81a18e587eda199800623ceb76738395' then raise exception 'DEFINITION_DRIFT: account_private.notification_retry_v2(uuid,uuid,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_control_v2(boolean,text)'::regprocedure))<>'7b79a453fb900d4d1ce181f0d62ee7ee' then raise exception 'DEFINITION_DRIFT: account_private.notification_control_v2(boolean,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_event_v2(public.account_deletion_requests)'::regprocedure))<>'b2e36ea45e30b9db62f5ad7386087cab' then raise exception 'DEFINITION_DRIFT: account_private.notification_event_v2(public.account_deletion_requests)';end if;
select md5(coalesce(string_agg(piece,'|' order by piece),'')) into schema_hash from (
select c.relname||':'||a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text||':'||a.attidentity::text||':'||coalesce(pg_get_expr(d.adbin,d.adrelid),'') piece
from pg_class c join pg_namespace n on n.oid=c.relnamespace join pg_attribute a on a.attrelid=c.oid
left join pg_attrdef d on d.adrelid=c.oid and d.adnum=a.attnum
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2') and a.attnum>0 and not a.attisdropped
union all select c.relname||':'||pg_get_constraintdef(k.oid) from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_namespace n on n.oid=c.relnamespace
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2')) x;
 if schema_hash<>'66c88fa3bbf7528363543c479e005b62' then raise exception 'SCHEMA_DRIFT';end if;
 if (select count(*) from account_private.notification_gate_v2)<>1 then raise exception 'GATE_MISSING';end if;
 foreach n in array array['notification_gate_v2','notification_delivery_v2','notification_audit_v2'] loop
 if not (select relrowsecurity from pg_class where oid=('account_private.'||n)::regclass) then raise exception 'RLS_DRIFT';end if;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_table_privilege(role_,'account_private.'||n,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'TABLE_ACL_DRIFT';end if;
 end loop;end loop;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_function_privilege(role_,'account_private.notification_retry_v2(uuid,uuid,text)','EXECUTE') or has_function_privilege(role_,'account_private.notification_control_v2(boolean,text)','EXECUTE') then raise exception 'CONTROL_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['anon','authenticated'] loop
 if has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'CLIENT_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['service_role','account_lifecycle_worker'] loop
 if not has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or not has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'WORKER_ACL_DRIFT';end if;
 end loop;
end $check$;
select account_private.notification_control_v2(false,'Owner safe rollback: stop notification transport');
commit;
```

```sh
supabase functions deploy account-deletion-worker --project-ref stlhijzpjfgwwdgunlsd --no-verify-jwt --use-api --workdir "$ACK_RUN/before"
```

재적용은710f400소스재배포·after manifest일치확인후아래실행. Migration재실행/테이블삭제/횟수초기화금지. 실제스케줄/배포/원복은아직NOT_TESTED.

```sql
-- Owner only. Never automatically executed. Data and successful ACKs are retained.
begin;
set local lock_timeout='5s';
do $check$ declare schema_hash text; n text; role_ text; begin
 if md5(pg_get_functiondef('account_private.guard_request()'::regprocedure))<>'ab2d5125e6490b20152eed688925903b' then raise exception 'DEFINITION_DRIFT: account_private.guard_request()';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications(integer)'::regprocedure))<>'7f4717b359a092095bd42fcd77bb45cd' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack(uuid)'::regprocedure))<>'ca61f5917678e879ab3eb53144a12263' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack(uuid)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notifications_v2(integer)'::regprocedure))<>'49c18d14fd641ba6359c92ae906116d5' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notifications_v2(integer)';end if;
 if md5(pg_get_functiondef('public.account_deletion_notification_ack_v2(uuid,uuid)'::regprocedure))<>'641196d74a0d8847a93560138c1b3eef' then raise exception 'DEFINITION_DRIFT: public.account_deletion_notification_ack_v2(uuid,uuid)';end if;
 if md5(pg_get_functiondef('account_private.notification_retry_v2(uuid,uuid,text)'::regprocedure))<>'81a18e587eda199800623ceb76738395' then raise exception 'DEFINITION_DRIFT: account_private.notification_retry_v2(uuid,uuid,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_control_v2(boolean,text)'::regprocedure))<>'7b79a453fb900d4d1ce181f0d62ee7ee' then raise exception 'DEFINITION_DRIFT: account_private.notification_control_v2(boolean,text)';end if;
 if md5(pg_get_functiondef('account_private.notification_event_v2(public.account_deletion_requests)'::regprocedure))<>'b2e36ea45e30b9db62f5ad7386087cab' then raise exception 'DEFINITION_DRIFT: account_private.notification_event_v2(public.account_deletion_requests)';end if;
select md5(coalesce(string_agg(piece,'|' order by piece),'')) into schema_hash from (
select c.relname||':'||a.attname||':'||format_type(a.atttypid,a.atttypmod)||':'||a.attnotnull::text||':'||a.attidentity::text||':'||coalesce(pg_get_expr(d.adbin,d.adrelid),'') piece
from pg_class c join pg_namespace n on n.oid=c.relnamespace join pg_attribute a on a.attrelid=c.oid
left join pg_attrdef d on d.adrelid=c.oid and d.adnum=a.attnum
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2') and a.attnum>0 and not a.attisdropped
union all select c.relname||':'||pg_get_constraintdef(k.oid) from pg_constraint k join pg_class c on c.oid=k.conrelid join pg_namespace n on n.oid=c.relnamespace
where n.nspname='account_private' and c.relname in ('notification_gate_v2','notification_delivery_v2','notification_audit_v2')) x;
 if schema_hash<>'66c88fa3bbf7528363543c479e005b62' then raise exception 'SCHEMA_DRIFT';end if;
 if (select count(*) from account_private.notification_gate_v2)<>1 then raise exception 'GATE_MISSING';end if;
 foreach n in array array['notification_gate_v2','notification_delivery_v2','notification_audit_v2'] loop
 if not (select relrowsecurity from pg_class where oid=('account_private.'||n)::regclass) then raise exception 'RLS_DRIFT';end if;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_table_privilege(role_,'account_private.'||n,'SELECT,INSERT,UPDATE,DELETE') then raise exception 'TABLE_ACL_DRIFT';end if;
 end loop;end loop;
 foreach role_ in array array['anon','authenticated','service_role','account_lifecycle_worker'] loop
 if has_function_privilege(role_,'account_private.notification_retry_v2(uuid,uuid,text)','EXECUTE') or has_function_privilege(role_,'account_private.notification_control_v2(boolean,text)','EXECUTE') then raise exception 'CONTROL_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['anon','authenticated'] loop
 if has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'CLIENT_ACL_DRIFT';end if;
 end loop;
 foreach role_ in array array['service_role','account_lifecycle_worker'] loop
 if not has_function_privilege(role_,'public.account_deletion_notifications_v2(integer)','EXECUTE') or not has_function_privilege(role_,'public.account_deletion_notification_ack_v2(uuid,uuid)','EXECUTE') then raise exception 'WORKER_ACL_DRIFT';end if;
 end loop;
end $check$;
select account_private.notification_control_v2(true,'Owner verified v2 Worker before reactivation');
commit;
```

### Migration 이력 보완 — 실행 승인 별도

B는기존객체/함수정의일치확인후**이력만**보완한다. SQL을재실행하지않는다. 아래는Owner용으로CLI help문법확인했으나실행하지않았다. 완료후schema_migrations의version/name/statements와실제DB를다시조회한다.

```sh
mkdir -p "$ACK_RUN/b-history/supabase/migrations"
cp "$ACK_RUN/candidate/supabase/config.toml" "$ACK_RUN/b-history/supabase/config.toml"
cp "$ACK_REPO/supabase/candidates/notification_consumer_recovery/20261130113342_personal_notification_consumer.sql" "$ACK_RUN/b-history/supabase/migrations/"
supabase migration repair 20261130113342 --status applied --project-ref stlhijzpjfgwwdgunlsd --workdir "$ACK_RUN/b-history"
```

A도Owner가SQL Editor로설치한뒤에만해당버전이력정합화를한다. 아직미적용인A를applied로표시하지않는다. B복구완료와이력잔여를구분하고,알림생성/양OS전수검증/자동경고/운영비절감완료로확대하지않는다. Claude네온G/H·APP89·통합센터설계보존/PITRHOLD/유료인프라추가0.


## 2026-12-01 통합 알림센터 개발

기존 B 운영소비복구 DONE 유지·재설치0. [실제 구현·화면·66개 검사](student-activation-ui-20261130.md#2026-12-01-phase-1-개선-및-phase-24-구현)를 추가했다. 공지와 개인알림 독립조회, 최초공지직접노출,3필터,상태분리,계정cache격리,개인만모두읽음. 제품코드는개발branch 미배포. 배지알림enum/outbox는격리검증후보이며 운영생성0. A ACK 전환·Worker·스케줄은이번변경에포함하지않음.


## 2026-12-06 운영 재확인 및 APP90 준비

**B 소비 복구 DONE 유지 / 통합 알림센터 개발 TESTED / 운영 배지 알림 생성·삭제 ACK 전환 APPROVAL_PENDING**. 이번 작업에서 운영 DB·함수·Worker·cron 변경, 알림 강제 ACK, 배포 및 배지 지급은 수행하지 않았다. [비식별 운영 읽기·출시 영수증](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_release_20261206/release_readiness.json).

### 개인 알림 B와 통합 알림센터

12/6 18:31–18:34 KST SELECT로 `user_notifications` 설치·RLS=true와 소비 RPC4개의 SECURITY DEFINER·빈 search_path·authenticated 실행 허용·anon 실행 차단을 재확인했다. anon/authenticated/service_role 직접 테이블 권한은0이다. B를 재설치하지 않았으며 기존 공지 계약을 변경하지 않았다.

현재 함수 MD5: `user_notifications_list` **2c29a2a9487cbd0cd0af82010498c0ff**, `user_notifications_unread_count` **8178424a41dc59cc6e34d269e2997cd3**, `user_notification_mark_read` **730ac5d60dda957bcbac503368a43f37**, `user_notifications_mark_all_read` **79e1d1618d054ca7781974d68669d345**. 이번에 실제 학생 JWT 호출·양OS 앱 전수 검증·기존 공지 RPC9개 해시 전체 비교까지 수행한 것은 아니다. 기존 12/1 Owner 정상 작동 확인 범위를 유지한다.

통합 알림센터의 공지/개인 독립 조회, 전체·서비스 소식·나의 알림, 부분 실패·캐시·계정 격리, 배지 화면 이동은 기존 구현을 재사용했다. 이번 Flutter **4파일38 PASS**는 배지 진입·알림 이동·숨김 정책을 포함한 집중 검증이며 전체 앱 테스트 수치가 아니다. 개인 알림 소비 복구를 알림 생성·배지 운영 지급 완료로 표시하지 않는다.

### 삭제 알림 ACK A — 현재 pending은10건

기존 과거 **8건**은 당시 관측값이다. 이번 읽기 결과는 **ERASED + notification_pending=true 10건**, DELETION_PENDING + pending=false 2건이다. 이를 다시8건으로 고정해서 운영 계획을 작성하지 않는다. pending 각 건은 정상 sink 수신 성공 후 토큰 ACK로 처리해야 하며 강제 ACK나 일괄 초기화는 실행하지 않는다.

토큰V2의 gate/delivery/audit 테이블과 ACK RPC는 여전히 미설치다. 기존 함수 MD5는 유지됐다: `account_private.guard_request()` **ec2b8f8ffcb86b30a001265563b0d16d**, `account_deletion_notifications(integer)` **ec59befb802d9fff30caee85ab73d3c1**, ID-only ACK **1ad4b8b75e09962770107b96c62871a8**. cron job2는 `* * * * *`, active=true. 운영 Supabase Edge `account-deletion-worker`는 v38이며 이번에 재배포하지 않았다.

검토된 토큰 Worker 후보 **710f400**과 [기존 전환 manifest](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/account_notification_ack_recovery/token_v2/rollout/worker-manifest.json)의11파일 해시를 재확인했다. 이전 위험한 ID-only 수정안으로 전환하지 않는다. 전환 순서는 기존 패키지대로 **사전 기준 확인 → 전달 스케줄 정지 → 실행 종료 확인 → DB gate OFF 설치 → 신규 Worker 배포·해시 검증 → 스케줄 복원 → 전달 활성화 → 사후 확인**이다. 실행·배포·스케줄 변경은 별도 Owner 승인 대상이다.

15분·1시간·24시간 요청량/오류 관측은 실제 전환 이후 수행한다. 현재 요청량 감소 및 ACK23514 해소는 **NOT_TESTED**이며, pending 증가만으로 현재 실패율이나 비용을 추정하지 않는다. 기존 source·성공 ACK·audit를 보존하는 rollback/reapply와 개별 재처리 절차를 재사용한다.

### 배지 ACK 및 다른 출시 조건과 분리

배지 축하 확인 `badge_celebration_ack(uuid)`는 사용자 소유 축하의 확인 시각을 기록하는 계약이며, 삭제 알림 토큰 ACK와 다른 기능이다. 배지 H 실행기는 기존 G 지급/outbox 함수를 호출하는 OFF 후보로 구현·격리 검증했으나, 운영 badge schema 자체가 아직 없다. [H26 검증·G 정책 경계](study-badge-system-v1-design.md#2026-12-06-app90-실행자-및-운영-준비)를 따른다. 알림 B4개 설치를 배지 RPC 설치로 간주하지 않는다.

무료 첨삭권도 독립 조건이다. 이번 운영 읽기에서 signup3 함수3개와 신규 공통 helper 부재를 확인했고, APP 후보는2개 안내를 유지한다. [기존 무료2 적용 패키지](signup-credit-policy-two-20261125.md)를 별도 승인 후 적용하며 기존 회원 잔액·원장·재가입 방지 계약을 변경하지 않는다. APP89 IPA/AAB/Archive는 보존했고 스토어 제출은 하지 않았다.

## 2026-12-07 — 통합센터 확인 및 삭제 ACK 승인 패키지 D

읽기확인: 개인알림 소비4RPC 존재, user_notifications RLS=true. list/읽음/모두읽음/개수 함수는 auth.uid·account_allowed·본인 user_id 조건 유지. 읽음단건은coalesce로최초시각보존, 모두읽음은미읽음만변경. 기존 공지 함수 조회완료; 이번 공지/개인알림 쓰기0. badge_earned/target badge enum 및 badge_celebration_ack 미설치라 **운영 배지알림 연동 미완료**. Native통합센터 기존테스트 근거유지, 실제계정센터 최종QA NOT_TESTED. 알림 read_at과 배지축하 확인ACK는독립.

현재 삭제ACK: Edge **v38 ACTIVE**, ID-only ACK/guard기존hash유지, tokenV2/gate없음. ERASED+pending10건, DELETION_PENDING+pending=false2건. cron job2 매분active, 최근15분 enqueue15건 succeeded, netqueue0. **enqueue성공은sink수신·ACK성공이 아님**. 기존23514 결함이 있는원본유지 확인; 이번15분실제23514 로그건수는미계측. 대기10건강제ACK0.

Owner 승인할 범위: **기존job2 일시정지 + 검증된 tokenV2 DB OFF 설치 + 검증된 Worker710f400 배포 + 동일스케줄 복원 + 전달활성화**. 새 sink/재전송대상/권한확대 없음. 과거ID-only수정안 적용금지. [기존12단계 원문·명령](#2026-12-01-b-운영-복구-종료-및-a-최종-전환-패키지)을 그대로 사용한다.

| 단계 | 기존 패키지·실행 | 정상/중단 기준 |
|---|---|---|
| 사전 | token_v2/preflight.sql + Worker download/manifest | version38·원본hash·job2기준 일치; 불일치 중단 |
| 정지/종료 | rollout/pause-cron.sql → drain-check.sql | job2 OFF, queue0 + 마지막Edge실행종료; 보수적10분창,420초+종료로그, 불명확시 DB진행금지 |
| DB OFF | token_v2/20261201042231_account_notification_token_recovery.sql | 전달gate OFF·보호trigger/권한·기존데이터보존 |
| Worker | 기존710f400 후보 deploy→download→verify_worker.py after | sink payload유지·claim token전달·실제배포hash일치 |
| 재개 | resume-cron.sql → token_v2/activate.sql | 스케줄기존값, 새토큰계약만활성; 기존10건 정상수신후ACK |
| 관측 | 기존postcheck/observe-logs |15분/1시간/24시간23514·pending·재전송·요청량 비교; 비용절감은관측후판정 |

실제 SQL 파일명과 원문은 token_v2/rollout 및 기존12단계절 참조. 예상 영향은삭제dispatch 및 알림의 유지보수창 지연이며사용자 원장/배지/학습 변경없음. 실행종료를입증하지못하면무기한방치하지않고Owner에알린다. 실패시스케줄OFF→drain→실패변경만원복; 정상sink전달이력·토큰audit보존, 강제ACK/횟수일괄초기화금지. DB와Worker의조합이일치하기전재개금지. 소진8회는기존read-only점검→event fingerprint확인→권한있는관리자의개별retry-one만허용. 이번운영전환0.


### 2026-12-07 최종 승인 요청 범위 확정

배지 OFF 설치/지급 승인과 독립적으로 **삭제ACK job2 정지→실행종료입증→tokenV2 DB OFF설치→검증된710f400 Worker배포→동일스케줄복원→전달ON** 한 단위를 제출한다. 기존12단계 SQL/명령·원복을 재사용하며 새 SQL/Worker 개발0. 최근관측 pending10건은 실행 직전 재조회하고 정상sink수신 후 토큰ACK만 허용한다. 기존8건이라는 과거 숫자에 고정하지 않는다. 운영승인 전 스케줄/DB/Worker 변경0. 전환 후15분·1h·24h 실제23514·pending·재전송·전체대비요청량으로 판정한다. 배지확인ACK와 별개이며 이 승인으로배지지급·앱배포를 수행하지 않는다.


## 2026-12-08 — 토큰 ACK 운영 전환

2026-12-07 Owner 승인으로 기존12단계 전환을 실행했다. 위험한 ID-only 후보 미적용, 검증된 tokenV2 DB/Worker710f400 재사용. 사전 guard/legacy list/ACK3해시·job2 schedule/command해시·미설치상태 모두일치. old Worker v38 다운로드11파일/후보11파일 일치.

전환 중 두 운영 역할 제한을 확인했다. 삭제pause/resume의 cron.job FOR UPDATE는 postgres의 managed table UPDATE권한이 없어 실패·전체ROLLBACK. 직접 권한을 추가하지 않고 transaction advisory lock + 기존 cron.alter_job 소유자검사 + 변경후정합성검사를 사용하도록 최소수정, ROLLBACK 실행으로 원상태복구 확인 후 실제정지했다. badge H의 명시 username superuser 제한과는 별개이다.

2026-12-07 23:57:04 KST job2 OFF/queue0. 마지막old dispatch23:56:02.625 KST HTTP200/v38. 2026-12-08 00:04:05 KST 재조회 OFF/queue0, 새호출없음, queue0확인이후420초이상+마지막실행종료 입증 후 DB gateOFF설치. Worker만 v38→**v39**, actualdownload11해시PASS, no-verify-jwt 기존false유지, 다른EdgeFunction 버전변경0. 배포경로는Supabase이며Cloudflare가아님.

기존job2 `* * * * *`/command hash `6be7fb9e0541eea0c0644bffb35a0fbf` 복원. 00:06:02 KST v39 dispatch200, gateOFF/pending10/claim0/ACK0 확인 후 검증된activate.sql 실행. 정상cron두번에 최대5건씩수신, 00:08:14 KST **claim10/ACK10/pending0/소진0/maxattempt1**. sink `/notification` HTTP200 10건/v29, dispatch200/v39와일치. 강제ACK·횟수초기화0.

보존: 탈퇴12행에서notification_pending만제외한원본digest 전후동일. 기존학습131·credit1076·공지0행digest동일, 기존RLS122동일. 기존함수변경은승인된guard/list/id-onlyACK3개뿐; 나머지보존. 신규token RPC/privateaudit는승인된변경. 외부payload에token추가없음. 운영원복실행0, 기존비파괴rollback/reapply보존. 실패시스케줄정지→drain→Worker/DB호환조합원복, 기록삭제/강제ACK금지.

전환전15분(23:41–23:56 KST) edge전체501/legacyACK149/실패149. 이번10건정상처리만으로월간비용절감완료를판정하지않는다. 15분/1시간/24시간동일정의의오류·요청량비교가필요하며미도래관측은NOT_TESTED다. 배지확인ACK와무관하며실제배지지급0.

구현 및 적용 SQL 근거: [9690b527](https://github.com/LC3808/legendstudy-app/commit/9690b527). 운영 설치는 검증된 후보 원문을 CLI `db query`로 실행한 실제 결과이며, 파일 존재나 Git만으로 설치를 판정하지 않았다.

### 15분 운영 관측 PASS / 장기 관측 미도래

활성화 실제시각 **2026-12-08 00:06:52.059 KST**. 00:06:52–00:21:52 고정15분: edge전체379, tokenACK10/실패0, postgres23514=0, sink정상수신10. pending0·claim10/ACK10·각1회·소진0 유지. 최초10건이후 반복수신없음. 전환전동일15분ACK149(모두실패)→10(모두성공), 해당ACK요청93.3%감소. 전체501→379는동시간사용량차이를포함하므로전부이번수정효과나월간비용절감으로단정하지않는다.

**1시간(12/8 01:06:52 KST), 24시간(12/9 00:06:52 KST)은 NOT_TESTED**. 로컬현재턴에서아직도래하지않았으며예약관측을설치했다는주장도하지않는다. 다음확인에는기존verify.sql/동일로그집계를사용하고강제ACK하지않는다. 장기관측미완료를DB/Worker전환실패와혼동하지않는다.


2026-12-08 00:37:40 KST 읽기 재확인: gateON, job2기존매분/commandhash동일, pending0, claim10/ACK10, acknowledged10/10, maxattempt1, exhausted0. 기존15분로그증거를 보존하며 이번조회는 추가DB상태확인이다. 1시간 관측예정01:06:52 및24시간12/9 00:06:52는 아직미도래·NOT_TESTED. 추가배포/재활성/강제ACK0.


### 2026-12-08 1시간 운영 관측 PASS

정확한창00:06:52.059–01:06:52.059 KST: tokenACK10건모두204/실패0,claim RPC60건모두200,account_ops_record70건모두204. 직전1시간23:06:52.059–00:06:52.059에는legacyACK498건모두400,old조회50건/새조회1건·ops543건. ACK요청498→10(약98.0%감소),관측창에유지보수중단이포함되므로일일/월간비용으로외삽하지않음.

Postgres로그268건중23514=0. function_edge_logs의해당Worker v39관측59건모두HTTP200, function_logs30건level=log/오류level0. 01:07:41 KST DB실조회pending0,claim10/ACK10/acknowledged10,maxattempt1,exhausted0,gateON·기존job2매분/hash동일. 최초10건후중복처리0. 재배포/강제ACK0. 로그수집지연가능성과HTTP200만으로내부동작을보증할수없는한계는DB감사와함께대조했다.

**24시간관측12/9 00:06:52 KST는미도래·NOT_TESTED**. 운영전환구현DONE/15분·1시간PASS,장기관측까지CLOSED로확대하지않음. 자동감시/예약실행을설치한것은아니다.

### 2026-12-08 최종 검수 시점의 24시간 관측 예약

기존 15분·1시간 PASS는 보존한다. 24시간 경계는 **2026-12-09 00:06:52 KST**, 실행 예약은 같은 날 **00:10 KST** 1회다. 기존 자동화 `58851b71-cb00-47a4-8823-c5d88f20f164` ACTIVE/COUNT1 및 현재 채팅 대상을 확인했다. 이 예약 확인은 관측 완료가 아니며 24h 결과는 NOT_TESTED. 읽기 전용 관측·공식 Wiki 통합 후 종료하도록 지정되어 있고 추가 DB/Worker/ACK 쓰기 권한은 없다. 과거 “예약 미설치” 기록은 당시 상태다.


### 2026-12-09 삭제 ACK 24시간 관측 PASS

고정창12/8 00:06:52.059~12/9 00:06:52.059 KST, DB관측12/9 00:10:46 KST. tokenACK11건 모두204/실패0, claim RPC1437건 모두200, account_ops_record1439건 모두204. edge전체19333건, postgres6557건의23514오류0. edge속성 전체 문자열의23514검색5건은 exams/feedback/support의HTTP200 기록이며 삭제ACK 오류가 아님(비오류식별자 일치와 SQLSTATE를 구분).

DB audit claim11/ACK11·acknowledged11/11·maxattempt1·pending0·소진0·동일request/cycle중복ACK0. 최초10건 이후 **12/8 10:53:03 KST 실제1건 추가**, cycle1/attempt1에서 claim03.056697→ACK03.176582로 정상처리. 기존 DELETION_PENDING2건 중 현재1건ERASED로전환되어 ERASED11/DELETION_PENDING1, 모두notification_pending=false. 고정창 이후감사0으로현재값과고정창결과일치. 강제ACK/재시도초기화0.

sink /notification v29 HTTP20011건, Worker dispatch v39 관측1433건모두200·function_logs747건모두level=log/오류level0. cron job2고정창1440/1440succeeded. cron enqueue·claim RPC·function 로그건수는동일계측이아니며1433을1440회실제종료보증으로올리지않음;수집차이한계보존. DB감사/sink/ACK11건은서로일치한다. 최초10건의반복수신없음. 월간비용/장기CPU절감은 NOT_TESTED이며24h요청량만으로외삽하지않는다.

실제운영Worker ACTIVE/v39 다운로드11파일을검증된710f400 manifest after SHA256과대조하여모두일치. 재배포0. DB gateON·job2매분·commandMD5 6be7fb9e0541eea0c0644bffb35a0fbf 유지. token claim/ACK/control/retry 함수MD5 4개는기존activate.sql 기대값일치, service_role/account_lifecycle_worker 및관리자권한/빈search_path계약유지. 기존15분/1시간근거보존. **삭제알림 토큰ACK 전환의24시간관측완료**, 배지ACK/배지24h와별개. 1회예약58851b71-cb00-47a4-8823-c5d88f20f164는완료후삭제. 운영쓰기/스케줄변경/배포/Store0.

### 2026-12-12 급식 알림센터 확장 후보

[급식 출시 준비](roadmap-monetization-and-in-app-learning.md#meal-release-preparation--20261212). 운영 user_notifications/consumer hash를 read-only 확인하고 기존 inbox/list/unread를 확장하는 미적용 후보를 작성했다. meal_comment/meal_like/meal_school + meal_post typed UUID 경로, private master/comments/likes/school 설정(학교 defaultOFF), 양방향 차단/본인활동/원본삭제/계정/설정 판정을 생성 및 list/unread 전 적용. 좋아요 하루대상1묶음, 재좋아요로 읽음 초기화 없음. 기존 타 알림·badge·tokenACK·알림sink/cron 변경0. 휴대폰 push 구현 아님. SQL41·Flutter 관련120/flagOFF4 PASS, 로컬 DB→공통 알림센터→상세→읽음 실제 확인. 운영 NOT_TESTED/DEPLOYMENT_PENDING. v39 삭제worker는 runtime11해시 재확인, 후보는 storage.ts만 교체·나머지10파일 byte 동일. 준비 및 복구 절차는 연결 문서 참조.

### 2026-12-12 급식 최초 등록 알림·배포 선행조건

[즉시 공개 변경](roadmap-monetization-and-in-app-learning.md#immediate-publication-and-post-publication-management--20261212): 학교 알림은 완료 업로드 후 최초 등록에 연결, 게시글 ID로 중복 방지(날짜 독립), 수정/숨김 해제는 재발송 없음. 댓글/일별 좋아요 묶음·읽음·설정·학교 opt-in·본인/양방향 차단·삭제 계약 유지, SQL44 PASS. 실행형 DB/Storage guard가 core+notifications 설치와 private bucket을 확인하기 전 worker 배포를 차단한다. v39 runtime11 hash 검증·storage 외10파일 보존, 운영 변경0.
