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
