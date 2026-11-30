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

[소비 계약 설치 검토안](../supabase/candidates/notification_consumer_recovery/install.review.sql), [검증SQL](../supabase/candidates/notification_consumer_recovery/verify.sql), [원복](../supabase/candidates/notification_consumer_recovery/rollback.review.sql), [격리시험](../supabase/candidates/notification_consumer_recovery/local_test.sql).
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
