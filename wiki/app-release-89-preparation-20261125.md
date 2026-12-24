# APP 1.0.7+89 출시 준비 — 2026-11-25

**양 OS 1.0.12 공개 · [1.0.13(95) 후보](#app95-20261223)**. 이전 후보의 상태는 각 검증일 기준이다.

**2026-11-25 당시 PARTIAL / 스토어 제출 전 QA 필요.** 양 스토어 최신1.0.6+88을 실제 콘솔에서 확인,89미등록. 기준08345b69의 PDF수정·기존출시기능을 보존했다. main을강제reset하거나운영DB를변경하지않았다.

## 변경 범위

- 출시 브랜치 `codex/operations-commercial-20261113`, 시작34d2ee9(무료2안내). 기존D-Day6cd4c1a7의lib/test7파일만적용: SupabaseDayEventRepository,providers,AdmissionDayEvent,DayEvent,repository계약,DayTargetCard,테스트. 새동기화시스템없음.
- pubspec1.0.7+89. 자동일정배지·숨김·복원·KST·기존수동일정·대표1/가까운2 UI 재사용.
- `integration_test/admission_day_event_smoke_test.dart`는기존MockClient/fake저장소테스트를native런타임에재사용. 실제학생계정/운영DB연결없음.
- 다른출시후Flutter개선은[기존 전체diff](project-cross-review-flutter-files-20261125.md)에따라구분하며이번에미검증대규모변경을끼워넣지않았다. 논술결과UI/엔진은검토만수행.

## 이번 검증

|검증|결과|
|---|---|
|D-Day관련집중테스트4파일|59PASS|
|전체Flutter test|2655PASS/9SKIP/0FAIL|
|Flutter analyze|No issues|
|iOS Simulator build|PASS|
|iOS 합성Home/Study Native UI|8PASS|
|iOS 자동D-Day Native 계약/화면(1x/2x)|23PASS|
|Android 자동D-Day Native 계약/화면(1x/2x)|23PASS|
|Android production signed AAB|PASS,1.0.7+89,101997636 bytes|
|iOS production signed Archive/IPA|PASS,IPA Info.plist1.0.7/89,34496265 bytes|
|실제스토어설치88→89업데이트|NOT TESTED|
|실학생WEB↔APP동기화·RLS E2E|NOT TESTED;Mock계약검증과구분|

기존 출시용 ignored config를 값 노출 없이 `tool/store-release --config .../app-release-rc-20261113/legendstudy-app/config/store-rc.local.json`로 재사용. APP_ENV production,기존publicdefines유지,필수3releaseflags true. 실제결제/로그인/환불/Finance갱신호출0.

AAB SHA256 `ec01a477de470036da208352dfd0b140b324c1d442ed6c06148bfb6a05c87567`.
IPA SHA256 `28bf4601491e0f5f0f35785e2240960a9fd10f970b1d643cc13e80cbe0c68e5d`.
산출물은해당checkout `build/app/outputs/bundle/release/app-release.aab`, `build/ios/ipa/legendstudy_app.ipa`;Git에넣지않음. 추후제품코드변경시재빌드/해시갱신필수.

빌드경고:기존Kotlin2.2.20지원예고/SDK XML도구버전,CupertinoIcons font참조,flutter_tts SwiftPackageManager미지원. 현재빌드실패는아니지만아이콘누락/플랫폼회귀를실기기QA에포함한다. 무관패키지전체업그레이드하지않음.

## 출시 전 반드시 확인

1. Owner 무료2 SQL적용/pre/postcheck→WEB공지동시반영. 미적용현재3개를새정책적용완료로표시하지않음.
2. 동일실기기에서스토어88설치후89업데이트:로그인유지/수동D-Day·draft·타이머outbox·PDF다운로드보존. 삭제재설치로대체검증하지않음.
3. iOS/Android 소셜로그인,PDF열람/다운로드,자료검색/저장,타이머백그라운드/복원,학교랭킹,KST,MY,이용권잔액,논술기존결과/오류안내. 실제결제실행없이구매화면·정책표시확인;TossLIVE승인결제금지.
4. 자동일정:검증된본인일정표시→삭제→재진입/날짜변경에도유지→직접복원,수동D-Day보존,계정A/B격리. 운영학생일정으로테스트하지말고승인된QA계정사용.
5. Android15이상edge-to-edge/insets,작은화면·큰글자,VoiceOver/TalkBack,긴문항결과.이번build성공만으로QA완료라하지않음.
6. ASC심사노트의three complimentary credits와만료된베타기간을신규정책에맞춰수정할초안검토.89번호가여전히미사용인지업로드직전재확인.개인정보/서명/아이콘/스크린샷기존정책검토.

## 업데이트 안내 초안 (아직 게시 안 함)

“지원한 대학의 공식 입시 일정을 D-Day에서 확인할 수 있습니다. 자동으로 표시된 일정은 숨기거나 다시 복원할 수 있습니다. 논술 LAB 무료 첨삭권 안내를 최신 정책에 맞게 정리했습니다.”

정책적용전에는무료2개가현재지급된다는문구를게시하지않는다. 심사설명은‘New eligible users receive two complimentary essay credits after the policy rollout; existing balances remain unchanged. Official admissions events can be dismissed and restored.’로제안하며실제적용상태에맞춰최종검토.

업로드·TestFlight배포·Play트랙등록·심사제출모두0. Owner승인전금지. 실기기QA0.5~1일+발견결함수정,스토어심사시간은보장하지않는다.


## 2026-11-30 재개 준비 재검증

**PARTIAL / 기존 BUILT·UNRELEASED 유지.** 후보branch codex/operations-commercial-20261113, 현재HEAD b894ffb4e224cbc5def68e0c9920a8999649660f, tracked/untracked clean. 빌드source76cc405028308ceddcc76dca77285e6795346640와 현재HEAD를 구분한다. 출시88 source08345b69의 ancestry PASS. 빌드source 이후 변경은 Wiki/AGENTS/검사도구이며 lib·pubspec·플랫폼 제품 변경없음.

기존 checkout IPA34,496,265bytes SHA25628bf4601491e0f5f0f35785e2240960a9fd10f970b1d643cc13e80cbe0c68e5d 및 AAB101,997,636bytes SHA256ec01a477de470036da208352dfd0b140b324c1d442ed6c06148bfb6a05c87567 재계산일치 PASS. 재사용가능, 신규빌드0. 이번 서명재검증/스토어콘솔최신확인/실기기QA는 NOT_TESTED.

tool/flutterw와store-release는 FVM3.47.6을명시선택하며 SDK실체·version metadata 존재, iOS FLUTTER_ROOT와Android flutter.sdk도3.47.6. 후보checkout에 .fvm/flutter_sdk는없으므로 임의fvm/PATH호출로대체하지않는다. 전역development/flutter→FVM3.32.0호환링크는정상이며 APP89용SDK가아니다. 통합후실행/빌드재시험없이 경로·버전파일만확인. 생성된iOS xcconfig의FLUTTER_TARGET은과거test listener이고Android buildMode도debug이므로 향후빌드는기존store-release가설정을재생성하는정상절차를따른다. 이것은보존된서명산출물의변경이나해시불일치가아니다.

자동D-Day 기존59단위/양OS합성23검사씩·2655전체PASS 기록재사용; 오늘재실행아님. 실제학생동기화·88→89업데이트/세션·초안·다운로드·수동일정보존 및 접근성/소셜로그인/PDF/타이머 QA는미완료. 무료2helper는운영조회에없고 기존signup3/v1계약유지. 따라서현재89의무료2안내는DB정책적용/WEB정합성승인후출시해야한다. 무료2미적용상태로89출시완료선언금지. 코드수정이필요해지면그때재빌드한다.

## 2026-11-30 알림센터 조사에 따른 범위 판단
APP88→89 알림/공지 코드diff0, 기존개인RPC부재404라89업데이트만으로복구되지않음. IPA/AAB해시재확인일치,새빌드·Archive변경0. 서버소비계약복구는OwnerSQL승인후구버전호환가능; 통합Native센터·배지는다음릴리스분리권장.89편입결정시새산출물경로/재QA필수. [진단·검토안](notification-loading-fix-20261111.md#2026-11-30-학생-활성화-재진단--read-only--개선-승인-대기).


## 2026-11-30 학생 활성화 릴리스 분리 결정

Owner 지시에 따라 통합 알림센터·배지는 별도 신규 릴리스로 진행하며 버전/빌드 번호는 추후 결정한다. APP88 및 기존 APP89 IPA/AAB/Archive는 보존한다. [P0 서버 복구 패키지](notification-loading-fix-20261111.md#p0-ab-owner-적용-패키지--2026-11-30)는 소비 계약/ACK 수정안이며 운영 승인 전 미적용, 이번 작업에서 앱 재빌드·산출물 변경·스토어 제출 없음.


## 2026-12-02 신규 배지 후보와의 관계

APP89 후보/IPA/AAB/Archive 미변경. 학생 활성화 개발 `5aea2f3`는 APP88 기반이고 APP89 D-Day/무료2 안내10경로는 미통합이다. 신규후보에 선택 통합 후 회귀해야 하며 이번 Wiki 게시는 제품병합/출시가 아니다. 버전/빌드번호와89 독립출시 여부는Owner결정. [정확한 범위 및 QA한계](student-activation-ui-20261130.md#신규-릴리스-통합-경계).

- 12/2 최종준비: IPA/AAB SHA256재확인동일,기존10경로통합patch-checkPASS/실제통합0. 운영무료2helper없음/기존가입3지급확인→2개문구정합해결전출시금지. [전체QA·운영근거](student-activation-ui-20261130.md#2026-12-02-전체-출시-준비-검증).

## 2026-12-06 신규 개발 후보 선택 통합

APP89 source `76cc405028308ceddcc76dca77285e6795346640` 및 기존 산출물은 BUILT/UNRELEASED 그대로 보존했다. 새 개발 브랜치 `codex/mock-three-year-lab-20261206`에 기존 D-Day/무료2 안내10경로와 학습 배지·통합알림·수능 LAB 성적 기능을 선택 통합했다. University Collection/Evolution은 HOLD·이번 출시 제외다. 이 개발 후보는 최종 스토어 버전/빌드 미정이며 APP89 원본을 대체하거나 배포하지 않았다.

12/6 재확인 원본 IPA SHA256 `28bf4601491e0f5f0f35785e2240960a9fd10f970b1d643cc13e80cbe0c68e5d`, AAB `ec01a477de470036da208352dfd0b140b324c1d442ed6c06148bfb6a05c87567`. Archive 변경0.

신규 개발 source `c9a1d5eef5afa526b366f5b3996cc1cca87e8b14`: Flutter2,745 PASS/9SKIP, Analyze PASS, Android debug/iOS simulator build PASS. 실제 iOS/Android 기기 및 APP88 업데이트 QA NOT_TESTED. 신규 signedIPA/AAB/업로드/제출/승인/출시0. 운영 배지 설치·최종정책·dry-run·실행자 및 실제 DB3/후보안내2 불일치가 잔여다. 성적 DB SQL·소급 별도 승인, 신규22시험 최종정정 검수,45시험 전체자료 준비는 미완료다.

[개발 범위·운영 적용 경계·전체 데이터 현황](task03-result-ux-20261111.md#2026-12-06-최근-3개년-자동채점과-수능-lab-성적-통합). 운영 DB/ACK 전환/배포/스토어 제출은 이번 작업에서 실행하지 않았다.


## 2026-12-06 APP90 최종 통합 후보

**PARTIAL — 신규 후보 1.0.8+90, 운영 적용·활성 빌드·스토어 제출 대기.** 작업 브랜치는 `codex/app90-data-release-20261206`이다. 앞 절의 중간 개발 후보 수치와 이번 최종 검증 결과를 구분한다. APP89 승인 기능을 선택 통합하고 학습 성취 배지·통합 알림센터·수능 LAB 성적 기능을 함께 준비했다. 기존 APP89 IPA/AAB/Archive와 출시 APP88은 보존했다. University Collection/Evolution은 HOLD·이번 출시 제외이며 학습 Catalog 25개 중 `essay_growth` HOLD를 제외한 획득 가능 24개 정책 후보를 유지한다.

### 자료 범위와 운영 상태

| 구분 | 최종 확인 |
| --- | --- |
| 최근 3개년 공식 시험 범위 | 45시험·932선택 단위. 모든 단위의 자동채점 공개 완료를 뜻하지 않는다. |
| 기존 운영 READY | Registry 186행 / canonical 선택 단위 192개. 서로 다른 집계 단위를 합산하지 않는다. |
| 신규 검수 답안 후보 | 86과목·2,210문항, 정수 배점 78키·소수 배점 8키. 기존 46키 및 1,385문항의 ID·payload 보존. |
| 신규 등급 후보 | 동일 시험·범위에 연결된 A 공식 절대평가 18개 / C 외부 예상 원점수 68개. 실제 학생 확정 등급 또는 AI 품질 검수 결과가 아니다. |
| 운영 변경 | DB·실제 배지 지급·삭제 ACK 전환·배포·스토어 제출 모두 0건. 신규 86개는 검증된 적용 후보이며 운영 공개 완료가 아니다. |

[C 최종 답안 SQL 및 검증](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/app90_answers_final_20261206/package.json), [D 최종 등급 SQL](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/app90_cutoffs_final_20261206/01_seed_after_answer_keys.sql), [A–J 적용 순서·정책 결정·출시 준비 기록](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_release_20261206/release_readiness.json)을 재사용한다. 최종 86개 패키지가 이전 46개 실행안을 대체하며 두 패키지를 순차 중복 적용하지 않는다. 신규 4시험의 inactive Registry 후보는 별도 적용 단위다.

C 답안 전용 격리 1,055 PASS, 실제 A18/C68 정책과 공개 게이트를 함께 검증한 C/D 통합 1,322 PASS 및 86키 등급 경계 2,224개를 확인했다. 통합 결과에는 답안 검사가 포함되므로 두 PASS 수를 더하지 않는다. 기존 공개 키·사용자 기록·권한 보존, 계정 격리, 제출·재시도, 비파괴 철회와 동일 정책 ID 재적용을 검증했다. G 배지 엔진 51 PASS, H 실행자 26개 고유 시나리오 검증은 운영 지급과 구분한다.

### 최종 빌드 및 QA

| 항목 | 결과와 한계 |
| --- | --- |
| 전체 Flutter 테스트 | **2,761 PASS / 9 SKIP**. SKIP을 PASS로 확대하지 않는다. |
| 정적 분석 | **PASS** |
| Android release | **서명 AAB 1.0.8+90 빌드 PASS**. 업로드·제출·승인·출시 미수행. |
| iOS release | **unsigned compile PASS**. 서명 Archive/IPA 생성 또는 배포 완료가 아니다. |
| iPhone 12 Pro Max | 별도 `com.legendstudy.app.app90qa` 설치·실행 PASS. 기존 앱을 보존했다. Owner의 LAB ‘준비 중’ 제보에 따라 router를 실제 ScoreOverview로 연결하고 재설치·실행 PASS. **수정 화면 진입 후 Owner 필터 오류 확인. A 운영 RPC 미설치로 정상 조회 차단**. |
| Android 실기기 | 연결된 실기기 없음 — **NOT_TESTED** |
| Android Emulator `LS_phone` | 게스트로 기존 2026년 6월 한국사 20문항 채점 → 0/50점·9등급 → 수능 LAB 성적 반영을 실제 확인 — **PASS**. 신규 86개 운영 공개나 로그인 계정 저장 검증을 뜻하지 않는다. |
| 서버 저장·계정 전환 | 실제 계정 E2E **NOT_TESTED**. 격리 DB·자동 테스트와 구분. |
| 기존 앱 업데이트 | APP88/APP89 → APP90 업데이트 시 세션·초안·학습 기록·다운로드 보존 **NOT_TESTED**. 별도 QA 설치로 대체하지 않는다. |

기본 빌드 설정 `BADGES_RELEASE_ENABLED=false`, `MOCK_DECIMAL_SCORING=false`를 유지했다. 승인된 운영 DB 설치·검증 후 해당 기능을 활성화한 빌드를 별도로 만들고 재검증해야 한다. 현재 AAB·unsigned compile 성공만으로 신규 배지 또는 소수 배점 기능이 운영 활성화됐다고 보고하지 않는다.

### 남은 출시 조건

1. Owner의 배지 미확정 정책 결정, G/H 설치 OFF·dry-run·승인 활성화 순서를 각각 확인한다. 실제 배지 지급은 별도 승인 대상이다.
2. 성적·등급·답안 후보 SQL을 A–J 기록의 의존 순서대로 검토·적용하고 운영 조회 및 계정별 저장을 확인한다. 승인 전 현재 DB나 기존 사용자 기록을 변경하지 않는다.
3. 현재 운영 신규 가입 지급 3개와 후보 무료 2개 안내의 불일치를 기존 무료2 패키지로 해결한다. 기존 회원 잔액·원장을 변경하지 않는다.
4. 삭제 알림 토큰 ACK 전환은 배지 확인 ACK와 별도 작업이다. 현재 pending 10건을 강제 ACK하지 않으며 별도 승인·정상 수신 후 처리한다.
5. iPhone 수정 화면 Owner 확인, 로그인·계정 전환·서버 저장, 양OS 업데이트 호환성과 기존 공부 타이머·PDF·논술 LAB 실기기 회귀를 마친다. 미수행 항목은 NOT_TESTED로 유지한다.
6. 운영 적용 이후 활성 빌드와 iOS 서명 산출물을 준비하고 업로드 직전 스토어 버전·빌드 번호 사용 여부를 재확인한다. APP89 원본은 계속 보존한다. **BUILT와 UPLOADED / SUBMITTED / APPROVED / RELEASED를 구분**하며 이번 후보는 스토어 업로드·심사 제출되지 않았다.

19:26 KST 후속: Owner가 수정 화면의 필터 조회 실패를 확인했다. 운영 SELECT에서 `own_mock_result_filters`, `list_own_mock_results`, `mock_exam_result_snapshots`, `mock_grade_reference_bindings` 부재를 확인했으며 기존 detail RPC는 존재한다. 로그인 수능LAB은 정상PASS가 아니라 **BLOCKED_BY_UNDEPLOYED_SCHEMA**. [원인·A 적용 순서](task03-result-ux-20261111.md#2026-12-06-app90-자료-확대-및-통합-검증). 운영변경0.


## 2026-12-06 성적 DB A 적용 후 출시 경계

Owner 승인으로 A만19:45:42 KST 운영 적용·DB계약 검증 DONE. Migration `20261206104542_app90_mock_result_snapshot_a`, 기존347함수/권한·성적30·답안 보존, 신규357참조 연결·capture ON. [실제 검증·같은 계정 QA](task03-result-ux-20261111.md#2026-12-06-성적-db-a-운영-적용). 앞 절의 A RPC부재는 해소했지만 iPhone저장/조회/재실행은 Owner가 확인했다. 고1·고2 채점자료 운영 미적용은 별도 잔여 범위다. B/C/D·소수활성·86키공개·배지·무료2·삭제ACK·앱배포/스토어 변경0. APP89 원본 및 기존APP90 QA 설치본 보존.


### 2026-12-06 모의고사 데이터 운영 연결 구분

[신규740채점단위·전체932 연결](task03-result-ux-20261111.md#2026-12-06-고1고2-포함-정답등급-운영-연결)은 기존APP89 IPA/AAB/Archive 변경이나 APP 배포가 아니다. 현재QA의 소수채점 flag는 OFF여서23개 소수키는 별도 승인된 활성빌드가 필요하다. 기존 정수조회 계약 보존, 새 실기기검수 NOT_TESTED. 배지·무료2·ACK 운영조건을 완료로 확대하지 않는다.

최종 채점 데이터 연결은932/932단위이나 등급E15는 준비중이며 기존192의 최신등급 전수재검증 아님. Native 실제 공개 메타데이터/학년 조회 PASS, 확대 후 실기기 NOT_TESTED. 이번 후속 Flutter89PASS·scoped Analyze는 전체 회귀/출시검증을 대체하지 않는다.


## 2026-12-08 배지 OFF 설치 및 삭제 ACK 전환 후 후보 상태

APP89 기존IPA/AAB/Archive 보존. 새스토어업로드/제출/승인/출시0. 별도QA 앱 iOS·Android 모두1.0.8(90), 현재설치LAB통일소스40f771b9이며스토어출시본이아니다. 이번P01 5분안내·SQL수정소스9690b527은IMPLEMENTED/변경범위TESTED, 새APP빌드/배포는수행하지않았다. 과거절의 무료2·성적RPC부재·고1/2자료미연결/소수OFF 차단은 최신[성적기록](task03-result-ux-20261111.md)과[무료2CLOSED](signup-credit-policy-two-20261125.md)결과로대체한다. 932키·914등급/E18, Android고1/2소수·절대평가경계·서버저장/복원, iPhone기존성적복원Owner확인·LAB UI통일결과보존.

배지G/H운영OFF설치·전체dry-run은DONE, 실제소급/자동지급/획득알림은미승인·비활성. P04/P05반복성취이력GAP와실제아트Owner확인을남긴다. 삭제ACK tokenV2/v39전환·대기10건정상수신ACK완료,1h/24h관측별도. Android계정A→B/재실행격리PASS, B→A확인대기; iPhone잔여·기존운영앱업데이트호환성NOT_TESTED. 전체릴리스회귀PASS로확대하지않는다. **출시후보확정APPROVAL_PENDING**, 기존APP89를임의대체하지않는다.


후속 LAB 설명 복원: 149bb773의 서비스 설명/보조문구 및 P01 5분 안내를 별도 양OS QA1.0.8(90)에 빌드·설치했다. Android 실제 카드 확인PASS, iPhone 실행PASS/새 문구 시각확인NOT_TESTED. Android B→A 기존6건 복원PASS로 계정 전환 검수 종료. [최신 증거](task03-result-ux-20261111.md#2026-12-08-lab-설명-복원-및-계정-복귀-검수). QA 업데이트는 운영앱 업데이트/스토어 출시가 아니다.


## 2026-12-08 APP90 최종 출시 차단 항목 정리

LAB UI는Owner결정으로DONE. 서비스핵심설명 유지, iPhone새문구시각검수만잔여. 추가UI개편0. 개발제품근거c14a1cd2, 설치된양OS별도QA1.0.8(90)의빌드소스149bb773(P01 5분포함); c14a1cd2차이는unusedimport제거/문서다. Android debug·iOS release QA이며 최종Store용양OS release후보확정/업로드/제출은아니다. APP89산출물보존.

| 실제 출시 게이트 | 남은 완료 조건 |
|---|---|
| 배지 지급 준비 | 승인된P04/P05 반복이력 최소보완·검증, QA/무효근거확인,24아트최종확인 |
| 배지 운영 기능 | 최종소급/자동지급 별도승인→지급·중복·기록보존 및 알림/읽음/축하ACK 실계정검증. 현재OFF/지급0 |
| 실기기·업데이트 | iPhone잔여채점·계정격리·새LAB문구, 정식운영앱88→최종후보업데이트시기록/세션보존, 무료2로그인안내 확인 |
| 출시 산출물 | 최종소스/버전/빌드번호확정,양OS정식release서명빌드·해당후보QA 및Owner출시승인 |

Android계정격리는동일계정복원만으로판정하지않았다. QA1성적6건→OwnerQA2직접로그인→정상0건/QA1미노출→QA완전종료재실행후0건→OwnerQA1복귀→기존6건확인을각각수행했다. 이범위PASS이며반복검수불필요; iPhone계정격리는NOT_TESTED. [실제증거](task03-result-ux-20261111.md#2026-12-08-lab-설명-복원-및-계정-복귀-검수).

E18은932채점·914등급을유지하는부분기능잔여이며전체출시준비중단사유로취급하지않는다. 추가3수학컷표는원출처/시점/하위경계검증대기,검증된D대상0;근거없는보간/운영적용0. 삭제ACK전환은DONE/15분PASS,1h/24h미도래관측은별도운영관찰잔여. 무료2CLOSED,대학심볼/Evolution/샤/essay_growthHOLD는재개대상아님.


2026-12-08 보완: P04/P05기간이력·소급묶음중복방지 구현8b54e706/격리94PASS. [최종승인패키지](study-badge-system-v1-design.md#2026-12-08-p04p05-최소-보완-및-최종-소급-승인-패키지): 30명82개/기간48행/묶음30건,운영증분미적용·실제지급0. 기존P04/P05개발GAP는후보구현으로해소했으나운영적용승인및실제지급검수는남음. iPhoneLAB새문구는Owner“잘보여”로PASS. Android계정격리중복검수요청중단;미수행iPhone별도검수는확대PASS하지않음. APP소스/QA빌드는기존149bb773·1.0.8(90)유지,이번APP재빌드/배포0.


삭제ACK1시간관측PASS(12/8 01:06:52종료창),24시간은12/9 00:06:52미도래. 배지증분/지급후보94PASS는서버격리테스트이며새전체Flutter회귀/실기기배지지급검증으로확대하지않음. 이번실기기추가결과는iPhoneLAB문구OwnerPASS뿐,실제소급·획득알림·자동지급·Store0.

소급승인후조회가능성보완af572be4: 일회성지급승인에학생배지조회·원천queue ON포함,자동실행H/cron/알림전달OFF유지. 현재실제운영변경0.

## 2026-12-08 APP90 UI 개편 출시 게이트

Owner 최신 전체 UI 지시로 이전 LAB 디자인 종료 범위는 설명/기능 보존 전제 아래 재개. 구현 `c9f70f01`은 PHASE1/2 후보(2799PASS/9SKIP·AnalyzePASS)이며 release BUILT/UPLOADED/SUBMITTED/RELEASED가 아니다. [7개 화면](student-activation-ui-20261130.md#2026-12-08-app90-light-refined-phase-1-2) 방향 확인 후 나머지 화면을 확대하고 새 release source/version/build를 확정한다. 기존 APP89 및 설치된 APP90 QA1.0.8(90)는 보존; 새 UI 실기기/업데이트 호환성 NOT_TESTED. 실제 차단: 디자인 방향·후속 화면·기기QA·배지 증분/지급/live 승인 및 검증·최종 스토어 승인. E18은 별도 보완하며 이를 전면 중단 조건으로 삼지 않는다. ACK24h는12/9 00:06:52KST 관측 예정, 아직 미도래. 운영변경/새 배포0.

## 2026-12-08 PHASE1/2 QA 기기 설치

소스 b0e70b8b, 1.0.8(90), 별도 com.legendstudy.app.app90qa. Android debug/iOS release BUILT·INSTALLED·실행PASS, 검수 harness는 Android debug/iOS profile. [실제 기기 fixture 각7개](student-activation-ui-20261130.md#2026-12-08-phase-1-2-양os-실기기-디자인-검수) 확보 후 일반 QA 앱복원. UPLOADED/SUBMITTED/APPROVED/RELEASED 아님. 기존APP89보존. 디자인미승인·PHASE3미착수·실계정잔여QA/운영업데이트호환성NOT_TESTED, StoreHOLD. 이 업데이트는 앞 절의 새 QA빌드NOT_TESTED만 해소한다.

### 2026-12-08 경계선 보강 QA

소스fe1f22f4,테스트정합1094cd0b. 양OS별도QA1.0.8(90) build/installPASS, Android실행·표면확인, iPhone잠금으로launch검수NOT_TESTED. 전체2799PASS/9SKIP·AnalyzePASS. [가독성수정](student-activation-ui-20261130.md#2026-12-08-owner-실기기-피드백-경계선-보강). StoreHOLD·기존APP89보존.


## 2026-12-08 APP90 독립 리뷰 반영 및 PHASE3 QA 후보

Source `22e67a62`, version1.0.8/build90. Android debug APK/iOS development-signed release QA 앱 **BUILT**, 상품 bundle과 분리된 `com.legendstudy.app.app90qa`/LS APP90 QA. 최종QA Dart 소스 일치 및 iOS codesign deep/strict PASS. [해시 영수증](assets/student-activation-20261130/app90-review-phase3-20261208/receipt.json). 로컬 `/private/tmp/app90-review-phase3-artifacts/final/{app90.apk,LSAPP90QA.app}`. 기존APP89/앞선QA산출물보존; UPLOADED/SUBMITTED/APPROVED/RELEASED 아님.

전체Flutter2816PASS/9SKIP·AnalyzePASS. 리뷰R1–R3/긴필터 보완 및 PHASE3 홈·자료·학습/통계·MY 실제Flutter전후/작은화면/200% 검증. [개별화면·발견사항·보존범위](student-activation-ui-20261130.md#2026-12-08-claude-독립-리뷰-반영-및-phase-3).

신규소스 기기설치/실기기/OS스크린리더/운영앱업데이트 **NOT_TESTED**. 설치직전기기연결해제, Owner ‘지금 연결 어려움’ 확인. 이전기기PASS와구분. 최신빌드재연결검수→PHASE3방향확인→PHASE4→최종전체변경Claude2차독립리뷰가남았다. 배지추가설치·실지급·live승인경계, E18별도보완, 삭제ACK24h관측후속유지. UI작업으로DB/운영배포/지급/Store변경0. 스토어제출HOLD.

## 2026-12-08 PHASE4·5 통합 후보 및 Claude 2차 리뷰 범위

후보 `1b19415a12f7b2121fda8b68ddc12ef906deb320` (제품56348388), QA **1.0.8(90)**. [검수 및 빌드 기록](student-activation-ui-20261130.md#2026-12-08-app90-phase45-최종-통합-후보). Android BUILT/기기NOT_TESTED, iOS BUILT/12ProMax QA설치PASS·Locked실행실패/기기NOT_TESTED. UPLOADED·SUBMITTED·APPROVED·RELEASED 아님. APP89 76cc4050/1.0.7(89) BUILT·UNRELEASED 보존.

Claude2는 **준비 완료 / 리뷰 실행 NOT_TESTED**. 실제 출시 APP88 `08345b69b1d71c9038be50767bd849a7354d2b8e` → 후보 `1b19415a12f7b2121fda8b68ddc12ef906deb320` 전체 diff가 범위다. ancestry 확인PASS. UI만 또는 직전PHASE3만 리뷰하지 않는다. diff에 대규모 원문/산출물/Wiki 포함: lib 제품 변경53파일과 데이터/SQL/Worker/테스트를 분리해 읽되 제외로 간주하지 않는다.

| 리뷰 영역 | 기존 코드·근거 및 확인 포인트 |
|---|---|
| UI/UX 전체 | lib/core/theme,shared/widgets,app/router·navigation_shell,각presentation; 설명/접근성/내비게이션 보존 |
| 자동 D-Day | lib/features/home/day_event*,domain,repository; 학년도·KST·표시 기준 |
| 전 학년·소수·등급 | lib/features/study/scoring,official_mock_selector,ingestion/candidates; decimal exactness·914/932·E18·추정 표시 |
| 성적 DB/수능 LAB | mock_result_history,scoring_repository,lab/mock_results_panel 및 SQL; 응시 회차·계정 격리·재실행 |
| 배지·P04/P05·소급 | lib/features/badges,study_badge candidates; 평생1회·기간이력·OFF gate·dry-run·묶음1건·원복 |
| 통합 알림센터 | notifications controller/models/page,기존 RPC; 부분 실패·읽음·신규배지ACK |
| 계정 삭제 ACK | APP diff만으로 대체 금지. token_v2 rollout manifest 및 실제 통합소스710f400/운영v39 대조; 오래된5f7dfa7 재배포금지. [운영 근거](notification-loading-fix-20261111.md) |
| 무료2 | [CLOSED 정책/WEB·DB 근거](signup-credit-policy-two-20261125.md),credits/essay_beta_credit; 재실행/SQL재적용 금지 |
| 인증·권한·격리 | 전체 변경의 RLS/RPC/owner 조건/캐시초기화; Android 과거계정격리PASS와 최신 후보 구분 |
| 업데이트 호환성 | APP88→APP90 저장자료/성적/학습/로그인/잔액 보존; 별도QA bundle설치를 운영앱 업데이트검증으로 간주하지 않음 |

리뷰 재현: `git diff --stat 08345b69..1b19415a12f7b2121fda8b68ddc12ef906deb320`, `git diff 08345b69..1b19415a12f7b2121fda8b68ddc12ef906deb320 -- lib test supabase tool android ios pubspec.yaml pubspec.lock`. 외부WEB/운영Worker는 위 기존 공식문서 소스·manifest와 별도 대조. 새 리뷰 인수인계 문서 생성 없음. 실제 출시 차단 항목은 UI 문서의 최신 항목을 따른다.


## 2026-12-08 최종 폴리싱 리뷰 후보

제품 후보 `e403f2cd6d9ff98bc83726013391196adf25f5ca`. 위 Claude2 영역별 전체 리뷰표를 그대로 재사용하며 종료 SHA를 이 후보로 갱신한다. 실제 출시 APP88→후보 전체 범위, `git diff 08345b69..e403f2cd6d9ff98bc83726013391196adf25f5ca -- lib test supabase tool android ios pubspec.yaml pubspec.lock`. [최신 검증·18화면·출시 차단](student-activation-ui-20261130.md#2026-12-08-app90-최종-정보-위계-폴리싱). QA1.0.8(90), 운영 RELEASED 아님. 기존 APP89 산출물 및 운영 계약 보존.


## 2026-12-08 최종 실행 점검 및 리뷰 종료

Owner 최종지시로 Claude1/2·잔여리뷰 종료 수용: P0/P1/P2=0, P3=1. P2-01은 현재932조합 정수만점으로 철회; numeric 만점Migration 없음. P3 ACL자료는 비밀노출발견없음/기존증거·Git이력보존, 향후 최소권한결과·해시만 기록. Claude 독립 Flutter3.47.5 전체2841PASS/9기존SKIP/0FAIL·Analyze0은 Owner 전달 결과이며 이번 재실행 결과와 구분. 제품 e403f2cd 보존, 새제품수정0.

### 소수 배점 출시 설정 구분

| 구분 | 확인 상태 |
|---|---|
| Migration 초기값/코드 기본값 | 초기 OFF와 bool.fromEnvironment 기본false는 현재운영값이 아님 |
| 실제운영DB | 12/8 19:29KST policy_enabled=true,decimal_enabled=true, 이번변경0 |
| 양OS 별도QA | qa.local.json MOCK_DECIMAL_SCORING=true, production Backend; Android debug/iOS release QA. Store서명후보 아님 |
| Android/iOS 정식release | 현재 checkout config/store-rc.local.json 없음. 최종AAB/IPA 설정 NOT_TESTED |
| 활성조건 | APP빌드flag true→v3 availability + DBdecimal=true + READY/current published key. 개인별신규rollout추가없음 |

현재 운영스위치를 다시 켤 필요 없음. 정식빌드시 기존 production config에 MOCK_DECIMAL_SCORING=true를 명시하고 tool/store-release의 동일config로 양OS를 빌드한다. wrapper는 기존필드를보존하며 decimal을강제로켜지않으므로 누락방지 사전검사가 필요하다. 최종버전/서명/소스확정후 빌드·검수, 제출은별도승인. DB타입변경/추가Migration 불필요.

기존 운영응답을 원본 APP88 parser와 APP90 parser로 대조: legacy1160개 양쪽PASS, v3 1183개 APP90 PASS, 2.3+2.2 정확4.5 PASS. 932단위/946key에는 소수만점0·배점합불일치0,소수문항key23. legacy는소수버전미노출/정수points유지. 이는현재응답호환이며 운영앱위업데이트PASS 아님. 이번 store-release 오프라인검사3PASS.

### 기기·출시 잔여

Android 기존별도QA에 e403 APK install -r SUCCESS, 19:30:19 업데이트/1.0.8(90)·실행/홈렌더확인. 화면꺼짐의첫검은캡처는재기동후홈조회로해소; 모든화면/실계정전수PASS아님. iPhone기존설치/실행PASS 보존, Owner legendstudy1 확인. Android계정격리기존PASS 유지, Owner지시로 iPhone중복격리생략(미실행을PASS로확대안함). 신규시험/성적삭제0.

APP88→후보의 동일bundle·서명 업데이트는 NOT_TESTED. QA의별도bundle로대체불가. Android는Play서명동일내부테스트경로, iOS는동일앱TestFlight등업데이트경로에서 세션/학습/성적/저장/설정/D-Day/잔액 전후를확인해야한다. 운영앱삭제/초기화0. VoiceOver/TalkBack·iPhone잔여채점·무료2로그인표시·최종디자인승인 및정식서명후보는잔여.

배지 추가OFF설치는별도승인후완료: [운영증거·v3후보](study-badge-system-v1-design.md#2026-12-08-p04p05-운영-off-설치-및-v3). 실제지급/live는미승인. ACK현재11/11·pending0·소진0,24h관측은12/9 00:06:52이후. 기존예약00:10 유지. 무료2 CLOSED/WEB배포근거보존, 새WEB실계정종합검증NOT_TESTED. E18추가검증완료0/기존914연결보존.


## 2026-12-08 v3 실제 지급 및 release 설정 보완

[승인v3지급](study-badge-system-v1-design.md#2026-12-08-v3-승인-소급-지급-완료):30명82개/기간48/묶음축하30·알림30,누락·추가·중복0. 조회ON/H·cronOFF. 검수계정1/2는실제대상0이므로양OS획득·읽음·ACK검증은권한있는대상계정확보전NOT_TESTED.

첨부9항승인에따라공통 tool/store-release REQUIRED에MOCK_DECIMAL_SCORING=true 추가. Android/iOS공통경로로명시OFF입력도출시필수ON으로정규화,기존설정보존. 오프라인release설정4PASS·diff checkPASS. 실제정식서명AAB/IPA는아직미확정이며출시PASS아님. 이번제품Dart변경0,전체Flutter재실행없음/기존2841PASS9SKIP보존;변경은빌드wrapper뿐으로독립전체리뷰재실행없음.

기존QA빌드iOS DART_DEFINES에BADGES_RELEASE_ENABLED없음(코드defaultfalse)확인. 운영지급과앱조회gate를구분하고동일제품e403소스의별도QA에BADGES_RELEASE_ENABLED=true/MOCK_DECIMAL_SCORING=true로양OS빌드준비. 기존APP89/기존QA산출물보존. APP88동일서명업데이트/Store제출은미실행.

배지ON QA: 양OS build/install PASS(1.0.8/90,별도bundle),source e403f2cd 동일·BADGES_RELEASE_ENABLED=true/MOCK_DECIMAL_SCORING=true. Android APK SHA2564e9577a281f97273d2cbeb3320af16664efdb5adf569a2708cb605377785b1bc, iOS Runner SHA256bfb262ed45e8063d57263fd40ef8bdb1743725569982ffb79c5abbb16d521c7e. 별도보존 /private/tmp/app90-badge-liveqa-20261208. Store wrapper변경46bd2d76는Dart QA소스변경아님. 기기설치를실제지급대상UI검증PASS로확대하지않음.

## 2026-12-08 최종 Precision Neon 후보 및 설치 보존 사고

최종 제품 소스 `59aaab2f0810bdd531911b5ba59e27695a99383c`는 `4b9bcb9e` 주변 UI 정돈에 정지 메달 DPR 캐시를 추가한다. 디자인은 Owner 승인한 다층 네온을 그대로 사용한다. 전체2842PASS/9SKIP·AnalyzePASS, 합성 실제기기 양OS Profile·상세/축하/테마복귀 PASS. [시각/성능/설치 사고 근거](student-activation-ui-20261130.md#2026-12-08-precision-neon-최종-확정-및-출시-검증).

**설치 보존 FAILED:** Flutter drive 기본 종료정리가 Android 기존APP88을 삭제했다. Google Play1.0.6(88) 재설치/실행은 완료했으나 로컬 로그인/학습/저장자료/설정 복원은 확인되지 않았다. 복원 후 D-Day/학교 미설정 표시. 서버데이터변경0. 신규설치를 업데이트PASS로 처리하지 않는다. iPhone 운영APP88 설치는 보존됨. 앞으로 QA ID 사전확인·기빌드산출물·keep-app-running 필수.

정식 bundle `com.legendstudy.app`의 Play서명과 로컬 upload서명이 달라 기존APP88에 로컬AAB/APK로 직접 업데이트하는 검증은 불가하다. 동일Play/TestFlight 경로의 업데이트 호환성은 **NOT_TESTED**, 승인된 업로드 없이 수행하지 않는다. QA 별도bundle `com.legendstudy.app.app90qa` 설치를 운영업데이트로 간주하지 않는다. 기존APP89 및 이전QA/4b9bcb9e 서명산출물은 보존한다.

출시잔여: 실제review 묶음확인 ACK(NULL) 불일치/Owner실검증, 자동실행기·2분cron·신규전달 활성화 별도승인 및 적용후관측, APP88동일앱업데이트 보존, iPhone잔여채점/무료2실로그인안내/WEB·APP실계정연계/VoiceOver·TalkBack 미확인 범위, 삭제ACK24h(12/9 00:06:52 이후 00:10 1회예약), 최종Owner출시승인. 이미통과한 Android계정격리 등은 재검수 요구하지 않는다. E18은 별도 보완이며 다른출시준비를 중단시키지 않는다. Store **HOLD**, 추가운영지급/ACK쓰기/자동활성/업로드/제출0.

### 최신 서명 산출물 — 59aaab2f

2026-12-08 빌드: 양OS **1.0.8(90), BUILT**, UPLOADED/SUBMITTED/APPROVED/RELEASED 아님. wrapper SDK3.47.6, production config 기존 항목 유지, BADGES_RELEASE_ENABLED=true/MOCK_DECIMAL_SCORING=true/ACCOUNT_DELETION_ENABLED=true 확인. 성적저장·통합알림·신규배지ACK 기존계약/경로 보존. 최종수신/ACK 실계정완료와 빌드설정 확인은 별개다.

| 산출물 | SHA256 | 근거 |
|---|---|---|
| `/private/tmp/app90-59aa-release/app90.aab` (102883708 bytes) | `37a42be7bbb71bfc69cbe5d38f4e4318af1a03defc89d30b89b359cf033a3482` | upload signing, com.legendstudy.app |
| `/private/tmp/app90-59aa-release/legendstudy_app.ipa` (34667071 bytes) | `85041469df05b11c62c1da6d426e63ac195b595b271e2a7ce2093254015defda` | app-store-connect export, Apple Distribution Copacabana VUKFS69GB4, codesign deep/strict PASS |

QA SDK3.47.7·별도ID·동일버전90 일반앱은 `/private/tmp/app90-59aa-qa/`에 보존. iPhone 정상설치/실행 및 표시명 **LS APP90 QA** 확인. 실기기 합성 Profile 이후 일반 main.dart로 복원했다. 정식release와 QA 서명/ID는 다르며 QA 설치가 운영 배포는 아니다. 이전 `/private/tmp/app90-final-neon-release/` 4b9 후보는 보존하되 최신결과로 사용하지 않는다.

Android 일반 QA APK도 QA ID 사전확인 후 `adb install -r` Success/Activity 실행 완료. 직후 운영 APP88 version88 설치 유지 확인. 양OS 일반 QA 최신설치·실행은 PASS이며 실제 review 로그인/ACK 전과정, 운영 업데이트·장기간 GPU 관측까지 PASS로 확대하지 않는다.

## 2026-12-08 최종 출시 잔여 검증 — 운영 데이터와 기기 복원 구분

기준 제품 `59aaab2f`/공식 직전 `23319b7b`. 이번 제품/Dart/디자인 변경0, 전체2842PASS/9SKIP·Analyze·양OS59aa서명/QA 결과를 보존하며 재빌드/전체검사 반복0. 도구 보호 커밋 `a6055534`: `tool/qa-profile-safe`는 검증된 두 기기와 QA ID `com.legendstudy.app.app90qa`만 허용, 사전 빌드 산출물 신원검사 후 keep-app-running을 강제한다. 임의 추가 명령/운영 ID/알 수 없는 기기를 차단한다. unittest3PASS, 양OS 실산출물 check PASS, uninstall/clear-data/no-keep-app-running 옵션 모두 실행 전 거부 확인. 이 보호는 해당 검수 실행기 범위이며 OS 전체의 raw adb를 봉쇄했다고 주장하지 않는다. 이후 자동 Profile은 이 경로만 사용한다.

### Android APP88 복원 관측

SM-G950N `ce021712a597b93505`, package `com.legendstudy.app` **1.0.6(88)**, 재설치시간12/8 21:48:29 유지 확인. iPhone12ProMax `00008101-001C39E02E61001E` 운영동일bundle1.0.6(88) 유지 확인. 이번 설치/삭제/초기화0. Owner가 삭제 전 계정으로 **admin 계정**을 지정했다. 22:30–22:31 운영MY 실화면은 로그인 버튼이며 로그인 세션 복원 안 됨. 계정명 확인을 로그인 성공으로 오인하지 않는다. 직접로그인 요청을 남겼으며 비밀번호/세션 우회 없이 기다린다.

22:30–22:34 KST 서버 읽기와 기기 복원은 다음처럼 구분한다. 서버 존재만으로 사고 전후 완전 동일/기기복원 완료를 보증하지 않는다.

| 항목 | admin 서버 현재값 | 재설치 APP88 기기 복원 |
|---|---|---|
| 사용자 계정 | 계정 존재, 마지막 로그인21:43:28(삭제 전) | 로그인 화면, 세션 미복원 |
| 학습 기록 | 6건/합계1414초 | 로그인 후 대조 대기 |
| 성적 | 4건 | 로그인 후 대조 대기 |
| 이용권 | spendable92, paid0/signup_free0/other92 | 로그인 후 대조 대기 |
| 배지 | 3개, 묶음ACK21:43:34 | APP88의 APP90 배지UI 없음; 최신QA 실제검수와 구분 |
| 저장 자료 | bookmarks0 | 원래0/삭제 영향 판단 불가, 로그인 대조 대기 |
| 홈 설정 | 서버 revision2, 이력2개 | 로그인 대조 대기, guest 기본화면 |
| D-Day | day_targets0, profile target_date/label NULL | 미설정 표시; 복원 완료 아님 |
| 최근 본 자료 | 2건 | 로그인 대조 대기 |
| 기타 로컬 데이터 | 로컬 draft/outbox/집중설정/다운로드 등은 서버수량으로 입증 불가 | 삭제 전 snapshot 없음, NOT_TESTED/복구 미입증 |

홈설정은 서버 revision+사용자별 SharedPreferences 캐시, 학습은 원자적 로컬 파일+서버동기화, 저장/최근자료는 bookmarks/recent_views로 구분. 기존 backup rules는 focus prefs·essay drafts를 제외한다. 임의 데이터 생성/서버수정/강제동기화/로컬자료 꾸며넣기0.

### 동일 앱 업데이트 검수 준비

삭제 전 원본상태 기준 업데이트는 **수행 불가**, PASS 금지. 재설치APP88에 Owner로그인 후 기존 기록/설정의 기준값과 화면을 먼저 고정하고, 필요한 저장자료/D-Day 검수상태는 Owner가 지정한 값으로만 구성한다. 임의 운영데이터 생성 없음. 이후 동일Package/Bundle·유효서명·88→90 증가·세션/학습/성적/저장/설정/D-Day/잔액 비교를 각각 기록한다. 설치 전 별도확인 필요, 앱삭제로 서명오류를 우회하지 않는다.

Android Play인증서 SHA256 `4d9694e8525102cf3f65193bbc8c4061212a43b63d2c15061614a976df6371ac`와 AAB upload인증서 `c00f4260d5b95a084335576c03bf36b8914a2f33cb3da701403e0adbacfb8ef1`는 다르다. 로컬 직접업데이트 미실행. [공식 Play 내부 테스트](https://support.google.com/googleplay/android-developer/answer/9845334?hl=en-en)의 같은 앱 트랙을 검토했고 업로드/테스터배포 별도승인 전 미실행. iOS 최종IPA 동일bundle/AppleDistribution VUKFS69GB4·AppStore export는 확인했으나 설치된AppStore앱과 실제업데이트 성공은 미검증. [TestFlight 내부검수](https://developer.apple.com/help/app-store-connect/test-a-beta-version/add-internal-testers) 및 [빌드업로드](https://developer.apple.com/help/app-store-connect/manage-builds/upload-builds)를 검토했으며 업로드/기기교체설치 미실행. 문서확인일12/8.

### 정식 산출물 재확인 및 남은 범위

위59aa AAB/IPA의 byte수·SHA256 모두 재계산 일치. IPA com.legendstudy.app/1.0.8/90, AAB upload서명 SHA 확인. 정식 iOS compile defines production/BADGES_RELEASE_ENABLED=true/MOCK_DECIMAL_SCORING=true 유지; Android는 기존 store wrapper의 필수ON 설정 및 동일서명산출물 근거 보존. QA 설정으로 대체하지 않는다. 성적저장·알림센터·ACK는 별도 신규flag가 아닌 기존경로/계약이며 실제기기E2E 미실행을 설정PASS로 확대하지 않는다.

iPhone 잔여채점/소수배점/저장복원/실계정격리, 양OS 실제배지 흐름 전수, 무료2 실제로그인안내, WEB·APP 실제계정 연계, 동일앱업데이트는 **NOT_TESTED**인 범위만 유지. 과거PASS/Owner중복생략은 보존. 삭제ACK24h는00:06:52 경계 미도래,00:10 기존1회예약 ACTIVE 확인; 관측완료 아님. 실행기/cron OFF·추가지급0·Store HOLD.


### 2026-12-08 자동 지급 활성화 후 출시 잔여

22:48:13KST H·2분cron·G알림전달 활성화 DONE. [첫2회 성공/기존기록보존/관측예약](study-badge-system-v1-design.md#2026-12-08-자동-지급-및-신규-알림-운영-활성화). 기존 승인 패키지 대기 항목은 해소됐고 15분/1h/24h 및 실제 신규조건 자동지급 E2E는 아직 NOT_TESTED. Owner 디자인/실제adminACK PASS 보존,reviewACKNULL 정상미확인.

제품59aaab2f·기존 정식 AAB/IPA/해시/필수ON 설정·APP89/QA 산출물 유지, 재빌드0. Android 운영APP88 로그인 후 실제표시/서버 대조는 대기 중이며 서버수량으로 복원PASS 처리하지 않는다. 삭제 전 원본로컬 상태 복원 불입증은 유지. 동일앱 업데이트는 Android Play서명 호환 경로 및 iOS 실제 업데이트 미실행, 내부테스트 업로드/기존운영앱 변경은 별도 Owner 확인 필요. 미완료 iPhone채점/소수배점/저장복원·실계정흐름/무료2/WEBAPP 범위는 위 기록대로 NOT_TESTED, 이미 완료된 디자인/QA/계정격리 검증은 반복하지 않는다. 삭제ACK24h12/9 00:10 예약 유지. 출시 차단 해소 전 Store제출 승인 요청/제출 없음.


### 2026-12-08 현재 후보 메타데이터 구분

현재 제품 소스59aaab2f의 pubspec은1.0.6+88이며 정식 빌드 override 산출물은1.0.8(90)이다. 제품코드/버전파일을 재작성하거나 재빌드하지 않는다. current-status JSON의 candidate.version/build는 기존검사기의 소스 pubspec 대조값(1.0.6/88), artifact_version/artifact_build는 실제 정식산출물(1.0.8/90)로 명시한다. 현재후보 source/branch는59aaab2f/codex/app90-data-release-20261206, BUILT/UNRELEASED. 이는 운영APP88이나 보존APP89를 현재후보로 지정한 것이 아니다. 기존 정식 필수ON 설정·서명·SHA256 근거 보존.

기기 보호check 통과 후 Android 운영 com.legendstudy.app1.0.6(88)/Play설치를 읽기로 확인했다. 현재시스템UI만 노출되어 로그인 후 서버/표시 대조는 NOT_TESTED, Owner에게 잠금해제/운영앱MY 요청. 실제 업데이트 설치/내부테스트 업로드 승인과 잔여실기기검증은 미완료다. 운영앱삭제/초기화/강제ACK/재빌드0. 배지1h12/8 23:49·삭제ACK24h12/9 00:10·배지24h12/9 22:49 기존예약ACTIVE 확인, 중복생성0.


### 2026-12-08 Owner 직접 업로드용 최종 산출물 전달

Owner가 직접 스토어 업로드/심사 제출 진행을 결정했다. 에이전트 개발작업 종료, 실제 업로드/제출 결과는 미수신이며 **RELEASE_CONFIRMATION_PENDING**. BUILT를 UPLOADED/SUBMITTED/RELEASED로 올리지 않는다. 기존 미검증 QA/업데이트/복원 기록은 유지한다. 배지ON·기존3관측예약 유지, 추가운영변경0.

Finder 전달 폴더 `/Users/woojinchang/Downloads/LegendStudy_APP90_1.0.8_90_59aaab2f`를 열었다. 원본 `/private/tmp/app90-59aa-release` AAB/IPA 및 build/ios/archive/Runner.xcarchive 보존. 다운로드폴더는 QA가 아닌 정식 제품59aaab2f의1.0.8(90)/com.legendstudy.app 산출물만 포함한다. 재빌드0, 복사한 AAB/IPA 해시원본일치.

| 파일(위 폴더 기준) | 크기 bytes | SHA256 |
| --- | ---: | --- |
| app90.aab | 102883708 | 37a42be7bbb71bfc69cbe5d38f4e4318af1a03defc89d30b89b359cf033a3482 |
| legendstudy_app.ipa | 34667071 | 85041469df05b11c62c1da6d426e63ac195b595b271e2a7ce2093254015defda |
| Runner.xcarchive.zip | 64015282 | d5629f1e867dfbc560c06f8afcd12569936988912d18d34b349638c18dc733d9 |

Runner.xcarchive는 디렉터리248파일/217986783bytes(내용합계); 단일파일SHA 대신 위운반ZIP SHA 및 archive-files.sha256 manifest SHA `ccca0fc62653e4716fa854e90ddff49271b413dd19239ff1c226fd09253504d0`로 식별한다. Archive 자체 Apple Development:woojin chang(7P4MAL37T7), export IPA Apple Distribution:Copacabana Co.(VUKFS69GB4). 양쪽 codesign deep/strict 검증PASS(키체인접근 허용상태). IPA AppStoreConnect export, Archive버전1.0.8/90. AAB jarsigner jar verified, 기존upload인증서C00F4260…CFB8EF1 일치. JDK의 self-signed/타임스탬프 부재 및 JarInputStream ZIP순서 경고는 보존하며 Play 업로드검증PASS로 확대하지 않는다. 파일 변경/재서명0.

production/BADGES_RELEASE_ENABLED=true/MOCK_DECIMAL_SCORING=true/ACCOUNT_DELETION_ENABLED=true 재확인. 성적저장·통합알림센터·신규배지ACK 기존경로 보존. QA별도ID com.legendstudy.app.app90qa 및 기존QA파일은 제출대상이 아니다.

Google Play 업데이트 설명:

- 더 깔끔해진 화면과 명확한 구분으로 학습 정보를 편하게 확인하세요.
- 최근 3개년 모의고사 자동 채점과 소수 배점 지원으로 성적을 관리하세요.
- 수능 LAB에서 저장한 성적을 모아보세요.
- 학습 성취 배지와 알림으로 쌓여가는 성장을 확인하세요.
- 수능 D-Day와 학습 통계, 자료 열람 화면을 개선했어요.

App Store 업데이트 설명:

공부의 기록과 성장을 더 편하게 확인하세요.

• 앱 전반의 화면과 글자, 정보 구분을 개선했어요.
• 최근 3개년 모의고사 자동 채점과 소수 배점을 지원해요.
• 수능 LAB에서 저장한 성적을 모아볼 수 있어요.
• 학습 성취 배지와 신규 획득 알림을 만나보세요.
• 수능 D-Day, 학습 통계와 자료 열람의 사용성을 개선했어요.


## 2026-12-12 무료 오답노트 운영 적용과 APP91 출시 후보

Owner확인: APP90 **Android/iOS1.0.8(90) RELEASED**, 이후 업로드빌드없음. 12/12 Apple공개lookup도1.0.8(90)/12/9 13:13:04KST, Google Play공개1.0.8확인. Android정확한공개일은미확인. 위12/8 RELEASE_CONFIRMATION_PENDING은당시이력이다. APP90제품59aaab2f와기존Downloads AAB/IPA/Archive는보존한다. 실제관리콘솔로그인은미수행;출시확인근거는Owner+공개Store다.

**APP91 1.0.9(91), 양OS BUILT/UNRELEASED.** 제품 `9d668c2d96519557ddcdd44b52c1f12d69a75b27`; branch codex/wrong-note-phase2-quality. 증거919fe8a5는문서/패키지상태뿐이며제품수정없음. 실행기tool/store-release/Flutter3.47.6·기존production config를재사용, WRONG_NOTE_ENABLED/BADGES_RELEASE_ENABLED/MOCK_DECIMAL_SCORING/ACCOUNT_DELETION_ENABLED 및기존Essay쓰기/평가 ON. 성적저장/알림센터/배지ACK경로보존. Supabase무료오답패키지14:05:11적용·postflight PASS_SCOPED. [운영·검증범위](task03-mixed-scoring-20261111.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보).

정식 전달 폴더: `/Users/woojinchang/Downloads/LegendStudy_APP91_1.0.9_91_9d668c2d` (QA아님). Package/Bundle `com.legendstudy.app`. 소스pubspec의역사값1.0.6+88은건드리지않고실제artifact version/build override1.0.9/91을양OSmanifest/plist로확인했다.

| 파일 | bytes | SHA256 |
| --- | ---: | --- |
| app91.aab | 102959504 | fe60f36a41a1044c55011519af8af259b7e91a35ee263fdd1d97e884ad23a603 |
| legendstudy_app.ipa | 34703804 | dbe1d13603064e3641a47c3b85c15fa1fc350903b458a083b5afa326b8d87b93 |

Archive: 위폴더`Runner.xcarchive`, 빌드원본은개발worktree`build/ios/archive/Runner.xcarchive`. Android기존upload인증서SHA256 `c00f4260d5b95a084335576c03bf36b8914a2f33cb3da701403e0adbacfb8ef1`, jarsigner jar verified. 기존self-signed/타임스탬프/ZIP순서경고보존·Play업로드검증PASS로확대하지않음. IPA AppStoreConnect export, Apple Distribution Copacabana Co./VUKFS69GB4, codesign deep/strict PASS, ZIP CRC양쪽PASS. [실제파일/설정/빌드로그](https://github.com/LC3808/legendstudy-app/tree/919fe8a5/data/wrong_note_content/20261212-free-release).

새후보 양OS IMPLEMENTED·TESTED(상기범위)·BUILT, **UPLOADED/SUBMITTED/APPROVED/RELEASED 아님**. Owner업로드이후확인전에는RELEASE_CONFIRMATION_PENDING. 운영앱교체설치·삭제·초기화0. 새제품코드수정·전체리뷰·전체회귀반복0. 실제기기기본실행/외부E2E NOT_TESTED,Owner수용후속범위.현재추가DB/서명빌드차단사항없음.

Google Play 업데이트 설명:

- 무료 오답노트가 추가됐어요.
- 자동 채점한 오답과 미응답을 시험·과목별로 모아보세요.
- 반복 오답을 확인하고 복습 완료·숨김·삭제로 관리하세요.
- 원본 시험지로 연결해 다시 학습할 수 있어요.

App Store 업데이트 설명:

무료 오답노트로 틀린 문제를 꾸준히 복습하세요.

• 저장한 채점 기록의 오답과 미응답을 자동으로 모아볼 수 있어요.
• 시험·과목별 분류와 반복 오답 확인을 지원해요.
• 복습 완료, 숨김·복원, 개별 삭제로 나의 복습 목록을 관리하세요.
• 원본 시험지를 바로 열어 학습을 이어갈 수 있어요.

문제·해설 통합보기/프리미엄재풀이는이번출시미포함. Store업로드/공개는Owner가진행하며,배포후전용계정검증·로그관측을후속한다.

## 2026-12-12 APP91 정식 출시 완료

**출시 DONE / Android·iOS RELEASED, 1.0.9(91).** Owner가 2026-12-12 정식 스토어 출시 완료를 확인했다. 이전 APP91 BUILT/UNRELEASED·업로드대기 표시는 당시 이력으로 대체한다. 확인 근거는 이번 Owner 보고이며 Store 관리 콘솔·플랫폼별 정확한 공개 시각을 독립 조회했다는 의미는 아니다. 출시일 기록은 Owner 확인일 2026-12-12(KST), 마지막 검증일도 동일하다. 업로드·제출·승인 개별 시각은 미수집이며 출시 보고로 완료 사실을 기록한다.

| 항목 | 현재 기록 |
|---|---|
| 제품 소스 | `9d668c2d96519557ddcdd44b52c1f12d69a75b27`, `codex/wrong-note-phase2-quality` |
| 제품 단계 | IMPLEMENTED · TESTED(기존 기록 범위) · BUILT; UPLOADED · SUBMITTED · APPROVED · RELEASED(Owner 출시완료 근거) |
| 버전 | 실제 양OS artifact 1.0.9(91), package/bundle `com.legendstudy.app`; 소스 pubspec 역사값1.0.6+88 보존 |
| 포함 | 무료 오답/미응답 자동 집계, 시험·과목 분류, 반복 오답, 복습 완료·숨김·복원·명시적 삭제, 원본 시험지 연결; 기존 성적·배지·알림·논술 유지 |
| 미포함 | 프리미엄 문항/해설 통합·재풀이, 내신 LAB 제품 출시 |
| 다음 후보 | 미지정. 내신 격리 구현 후보를 Store 출시 후보로 승격하지 않음 |

기존 전달 폴더 `/Users/woojinchang/Downloads/LegendStudy_APP91_1.0.9_91_9d668c2d`에서 AAB102959504bytes·SHA256 `fe60f36a41a1044c55011519af8af259b7e91a35ee263fdd1d97e884ad23a603`, IPA34703804bytes·SHA256 `dbe1d13603064e3641a47c3b85c15fa1fc350903b458a083b5afa326b8d87b93`를 다시 읽어 기존 기록 일치를 확인했다. `Runner.xcarchive` 디렉터리 존재 확인. Archive 전체 서명/manifest 검증을 이번에 반복했다는 의미는 아니다. 소스·APP90/91 산출물 수정·재빌드·재서명·재업로드0.

### 출시 후 별도 운영 검증

출시 사실과 검증 범위를 분리한다. 아래는 **운영 PARTIAL / NOT_TESTED**이며 내신 상세 설계의 선행조건이 아니다. 실제 장애 보고 시 기존 운영 대응 절차를 적용한다.

| 운영 작업 | 남은 증거 | 상태 |
|---|---|---|
| 전용 계정 Auth·회원탈퇴 HTTP | 기존 승인 범위 내 성공/실패·데이터 정리 확인 | NOT_TESTED |
| 학습·배지 queue와 신규 지급 | 실제 신규 이벤트부터 알림까지 E2E | NOT_TESTED |
| 무료 오답 실사용·성능 | 집계/복습/숨김/복원/삭제·성적 불변·응답시간 | NOT_TESTED |
| Android/iOS 동일 앱 업데이트 | 기존 계정·저장 성적·복원 보존, 잔여 기기 QA | NOT_TESTED |

기존 scoped34PASS·운영 postflight·ACK 관측 결과는 유지한다. 출시 확인만으로 이 표를 PASS로 바꾸지 않는다. 내부테스트 업로드·운영앱 설치 변경 등 별도 권한 경계도 유지한다. 신규 개발은 [내신 LAB 우선](decisions.md#2026-12-12-app91-출시와-내신-lab-최우선)이며 운영 검증은 별도 작업으로 관리한다.

## 2026-12-12 급식 커뮤니티 격리 빌드

[급식 구현·검수·출시 경계](roadmap-monetization-and-in-app-learning.md#meal-community-20261212). APP91 source9d668c2d 기반 독립 branch `codex/meal-community-20261212`. Android debug APK/iOS simulator Runner.app BUILT, 공유 Flutter/SQL/서버 검증 TESTED. 이 검증 빌드는 저장소 pubspec 기본값1.0.6(88)을 유지한 컴파일 산출물이며 기기 설치·출시 후보가 아니다. 운영 APP91 1.0.9(91) 정식 산출물·출시 상태는 보존한다. 양OS 업로드/제출/승인/출시0, 새 출시 버전/날짜 미지정. 기능 기본OFF, 운영 Migration/Edge/Storage/cleanup·실계정/실기기 QA APPROVAL_PENDING/DEPLOYMENT_PENDING/NOT_TESTED. 마지막검증2026-12-12.

Source SHA: `e0fd604b` ([격리 소스](https://github.com/LC3808/legendstudy-app/commit/e0fd604b)).

### 2026-12-12 Muselry 자산 이식 후 재검증

급식 작업 branch의 [독립 이식·원본과 차이](roadmap-monetization-and-in-app-learning.md#muselry-reuse--20261212): SQL113/Flutter65·변경 analyze·Edge typecheck PASS. 최신 코드로 Android debug APK/iOS simulator Runner.app 및 격리 Web 재빌드 BUILT. pubspec1.0.6(88) 컴파일 검증용·기기설치/신규 Store 후보 아님. 브라우저 합성 학생1→학생2 차단→피드 숨김→차단목록→해제→동일 피드 복구 실제 확인. 앱 공개/업로드/제출/승인/출시 없음, APP91 보존. 최종검증2026-12-12. 운영/실기기 미검증과 기능기본OFF 유지.

검증 소스: [`bbb5d3d4`](https://github.com/LC3808/legendstudy-app/commit/bbb5d3d4).

### 2026-12-12 급식 UI·알림·운영 패키지 마무리

[구현/화면/실행/잔여](roadmap-monetization-and-in-app-learning.md#meal-release-preparation--20261212). bbb5d3d4 기준 보존 후 공통UI·문의/UGC검수·기존inbox 연동·수신설정·서버중지·v39보존 worker 패키지를 추가했다. SQL154+rollout7/Flutter120+flagOFF4/변경Analyze PASS. 기존Deno26 보존, v39결합 Storage3/typecheck PASS. 실제15PNG·브라우저 댓글→알림→상세→읽음 확인. Android debug APK/iOS simulator Runner.app 및격리Web BUILT. pubspec1.0.6(88)은 기존 컴파일값이며 기기설치/새 Store 후보 아님. 양OS IMPLEMENTED/격리TESTED/BUILT, UPLOADED/SUBMITTED/APPROVED/RELEASED 진행0. 새version/build/source 통합·출시일 미지정. APP91 1.0.9(91) RELEASED 보존. 마지막검증2026-12-12. 운영 승인/적용·Storage/Auth/admin/탈퇴·실기기/UGC운영 확인 잔여, 기능기본OFF. 전체 PARTIAL.

검증 제품 source: [`a348b7b5c01b1fc0ac1b0227bbab2dc974202a3b`](https://github.com/LC3808/legendstudy-app/commit/a348b7b5c01b1fc0ac1b0227bbab2dc974202a3b). 공식 main에는 Wiki·이미지만 선택 게시하며 미출시 제품 merge/배포 없음.

### 2026-12-12 급식 최종 UI 출시 준비 종료

[UI/정책/운영패키지/차단](roadmap-monetization-and-in-app-learning.md#final-ui-closeout--20261212). Flutter123+OFF4/변경Analyze PASS. SQL154/복구7 및 기존서버검증 근거보존, SQL/권한 변경0. 17개 실제 Flutter 합성렌더·키보드inset/사진스와이프 확인. 운영metadata preflight만 PASS_SCOPED. 실제Auth/Storage/HEIC·탈퇴·UGC운영·Owner 적용/Store 잔여. 기존1.0.6(88) 컴파일 검증값 유지·새 Store 후보/기기설치 아님, APP91 1.0.9(91) RELEASED 보존. 최종검증2026-12-12. OS푸시는 후속이며 출시 차단으로 보지 않는다.

최종 UI source로 Android debug APK·iOS simulator Runner.app·격리 Web 재빌드 BUILT. 서명/설치/UPLOAD/SUBMIT/APPROVED/RELEASED 진행0.

최종 제품 source: [`58008f25`](https://github.com/LC3808/legendstudy-app/commit/58008f25). 공식 main은 Wiki/검수이미지 선택 게시이며 제품 merge/운영 배포 없음.

## 2026-12-12 급식 즉시 공개·APP92 통합 후보

[정책/수정/통합/패키지/승인 게이트](roadmap-monetization-and-in-app-learning.md#latest-main-integration-candidate--20261212). 급식 제품23de56ca(behavior05bb428f), main fdf6046d + APP91 9d668c2d 기반 별도 통합 후보. 전체Flutter2898 PASS/9 SKIP, 급식ON·알림·탈퇴123 PASS, SQL170/복구7/실제로컬HTTP19/배포guard8 PASS. main에 제품 반영 안 됨. 운영 신규SQL/Storage/Edge 배포0.

다음 버전 **1.0.10(92) 제안, 미확정**. APP91 Android/iOS1.0.9(91) RELEASED는 기존 Owner 확인 근거로 보존한다. 이번 Apple 공개 lookup(id6820826957, KR)은 1.0.8(90)/2026-12-09T04:13:04Z를 반환하여 Owner 출시 기록과 공개조회 시차가 남음; 공개 응답으로 운영 상태를 되돌리지 않는다. Play/ASC 관리 콘솔의 최신 업로드 build는 NOT_TESTED. 고유 build 확인 전92 확정/업로드 금지.

범위: 무료 급식 자랑(즉시공개·댓글/좋아요·신고/차단·관리자 사후관리·in-app알림), 기존APP91 성적/오답/배지/논술/인증/삭제 보존. 미완성 내신 LAB 활성화 없음; 별도 작업 보존, 준비가 늦어도 급식 출시를 지연하지 않음. OS push/AI 이미지검사 등 후속 제외. `MEAL_COMMUNITY_ENABLED=true`는 hosted QA 완료 후 최종 서명 빌드에만 확정하고 기존 production 설정/필수ON 항목 유지. 합성 검수 엔트리/자료는 실제 app main에서 사용하지 않는다.

Android/iOS 각각 IMPLEMENTED·격리TESTED. **새 정식 signed build는 미생성**(최종 main 통합/출시범위/버전 승인 전), AAB/IPA/Archive 경로·크기·SHA 없음. 이전 debug/simulator 빌드를 APP92 정식 산출물로 재명명하지 않음. UPLOADED/SUBMITTED/APPROVED/RELEASED 모두 미진행. APP91 산출물·운영 보존. 실제 Auth/Storage/카메라/HEIC/운영자 문의·신고 대응·탈퇴/cleanup/기능OFF 복구는 승인 후 hosted/기기 검증 대상.

예정 업데이트 설명(양OS): “급식 자랑이 추가됐어요. 우리 학교와 전국의 급식 사진을 나누고, 댓글과 좋아요로 소통해 보세요. 신고와 차단 기능으로 편하게 이용할 수 있어요.”

통합 후보 source [`5957b94a`](https://github.com/LC3808/legendstudy-app/commit/5957b94aa5f9cd10376c46077b6eae0e9d940847) push 완료, main 반영 APPROVAL_PENDING. 운영 패키지/ZIP 해시는 위 연결된 feature 문서에 고정 기록. 정식 signed build·스토어 제출은 아직 진행하지 않았다.

최종 통합 head96da348b는 공식Wiki 동기화만 추가했고 검증제품5957b94a와 제품파일 동일. 제품의 main 반영은 여전히 승인 대기.

2026-12-12 소비자 UI 추가 보완: 제품cb0d634a/통합후보03246144, [사진 피드/작성/댓글 실제20렌더](roadmap-monetization-and-in-app-learning.md#consumer-photo-ui--20261212), Flutter관련126/최종UI15/Analyze PASS. 기존 운영 패키지SHA 불변. main 제품 반영·정식 서명 빌드·배포/Store는 이전 승인 대기 상태를 유지한다.

### APP92 20261215

[후보 55d04e00 및 검증](roadmap-monetization-and-in-app-learning.md#app92-20261215). APP91 1.0.9(91) RELEASED 소스 9d668c2d는 패치 이식으로 직접 조상은 아니다. 공통 조상 4b6e8dd7. 비교 결과 Android·assets·pubspec 동일, iOS는 사진/카메라 사용 설명만 변경, lib 22개는 급식·학교·달력·라우팅·프로필·알림·관리 연동 범위다. APP91 산출물은 유지했다. main 제품 병합 없음.

Android와 iOS 모두 IMPLEMENTED / 로컬 TESTED. 목표 1.0.10(92), 저장소 기본 1.0.6+88을 출시 번호로 사용하지 않는다. Play는 현재 계정에서 개발자 가입 화면, ASC는 로그인 화면이라 최신 업로드 번호 NOT_TESTED. Android 미연결, iPhone 오프라인. 전용 계정·두 기기·APP91 업데이트와 신규 설치·실제 카메라 및 키보드 NOT_TESTED. 두 OS 모두 BUILT/UPLOADED/SUBMITTED/APPROVED/RELEASED 미진행. 최종 범위·운영 QA·번호 확인 후 승인 소스와 서명 빌드의 SHA 및 AAB/IPA SHA256을 기록한다. 제출은 별도 승인.

12/15 [Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content)·[Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937) 대조. 게시 전 동의·텍스트 필터·신고·차단·관리·이용 기준과 문의(/my/feedback) 구현. 공개 연락처 유효성·신고 대응과 계정 삭제는 운영 확인 필요. [Apple 개인정보](https://developer.apple.com/app-store/app-privacy-details/)·[Play 데이터 보안](https://support.google.com/googleplay/android-developer/answer/10144311)에서 사진·글/댓글·닉네임·학교와 계정 연결, 공개 범위와 삭제·보존 설명을 대조하고 [삭제 요청 웹 경로](https://support.google.com/googleplay/android-developer/answer/13327111)와 연령 등급의 UGC 응답을 확인한다. 콘솔 선언 변경 없음.

2026-12-15 후속. [APP92 통합 후보 284021de](task03-result-ux-20261111.md#app92-수능-lab-결과와-오답-복습)에 수능 LAB 결과 및 오답 원본 PDF 수정 반영. [사진 자동 정리](roadmap-monetization-and-in-app-learning.md#app92-20261215) 예약 적용 및 첫 빈 큐 실행 확인. 급식·알림 OFF. APP91 유지, 양 OS APP92 정식 빌드·제출 미진행.

### APP92 홈과 순위 통합

2026-12-15 [후보 0a8ce777](https://github.com/LC3808/legendstudy-app/commit/0a8ce777d0638c142268db2407a858c7ba710255) 1.0.10(92) 목표. 55d04e00·284021de·121ba3a1·31cc93b1 포함. [수능 LAB 홈](task04-home-university-news-20261111.md#app92-수능-lab-카드) · [개인 순위·SQL·렌더](app82-post-rc-ux-20261112.md#app92-주간-공부-순위). 내신 dd5d3eb2 분리, APP91 산출물 보존. 제품 main 미병합. 로그인 직후 홈 갱신 회귀 5건 수정 후 관련 24 PASS, 최종 전체 2972 PASS / 기존 9 SKIP / 신규 0 / FAIL 0. Flutter analyze PASS(한글 경로 LSP JSON 오류 후 동일 인덱스 Dart·설정의 ASCII 임시 사본). Android/iOS 별도 Analytics 설정 --check PASS.

운영 읽기 확인. 급식·알림 OFF, 사진 정리 15분 예약 1건 최근 cron 성공, 이전 HTTP 200 빈 큐와 구분. meal-media 2·neis 43·account-deletion-worker 41 ACTIVE. calendar_preferences와 양쪽 RPC 확인. 관심 대학 게이트 미설치, 비활성 유지. 개인 백분위와 admin_app_growth RPC 미설치, 관리자 WEB b815269 별도 원격 브랜치만 확인. 프리미엄 HOLD. DB·Secret 변경 없음.

Android 미연결·iPhone 오프라인. 로그인 계정 간 분리, 홈 저장·학교 일정 2기기 동기화, NEIS, 수능 답안→오답→PDF 연속 전환·재시도→복습 복귀, 양OS GA4 실수신 NOT_TESTED. 급식은 공개 전 격리 계정으로 사진·신고/차단·탈퇴 정리 및 운영 대응을 확인한다. [Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content)·[Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937) 기준 동의·필터·신고·차단·운영자 문의 동선 유지. 실제 사진 대응·공개 연락처·등급 및 심사 표기 확인 대기.

양OS IMPLEMENTED·로컬 TESTED. Play 개발자 가입 화면·App Store Connect 로그인으로 번호 충돌 NOT_TESTED. 서명 설정 연결 대기, 양OS BUILT 미완. 업로드·제출·승인·출시 없음. APP91 RELEASED 유지.

### APP92 정식 서명 빌드 및 운영 연결

2026-12-15 Owner 승인. [0a8ce777d0638c142268db2407a858c7ba710255](https://github.com/LC3808/legendstudy-app/commit/0a8ce777d0638c142268db2407a858c7ba710255) codex/meal-release-integration-20261212. 빌드 전후 추적 파일 차이 없음. Flutter 3.47.6 기존 전체 2972 PASS / 기존 9 SKIP / FAIL 0 재사용. pubspec 기본 1.0.6+88은 검사기 소스 기준이며 양OS 출시 도구 인자로 1.0.10(92)를 지정했다. manifest와 IPA plist 모두 com.legendstudy.app, 1.0.10(92) 확인. Android와 iOS 각각 IMPLEMENTED / TESTED(로컬) / BUILT / UNRELEASED. UPLOADED·SUBMITTED·APPROVED·RELEASED 모두 미진행. 기존 APP91 AAB·IPA 해시 일치 및 Archive 보존. 내신 별도, 프리미엄 HOLD.

보관 위치 `/Users/woojinchang/Downloads/LegendStudy_APP92_1.0.10_92_0a8ce777`에 기존 형식으로 Archive와 artifacts.json 포함.

| 배포 파일 | bytes | SHA256 |
|---|---:|---|
| app92.aab | 103535166 | `18b0b002d06f26daf42820e0261cd6d404650508633833ff1f1a7cb27285cc46` |
| legendstudy_app.ipa | 34818118 | `a1f100bceaa4461960aff0450765c7bc4fd990a52716715b34b8631c303770ae` |

Android 최초 --no-pub 빌드에서 integration_test 생성 등록 오류. 표준 의존성 준비 포함 재빌드 성공. jarsigner verified, APP91 업로드 인증서 일치. 자체서명 체인·타임스탬프 없음·POSIX 메타데이터 경고 유지. IPA Apple Distribution, codesign deep strict 및 배포 프로비저닝·Google URL scheme 확인. 압축 해제 기준 각 파일의 해당 OS Firebase 앱 ID 존재, 상대 OS ID 없음. 임시 Android 링크·iOS 공개 콜백·WEB 배포 사본 제거. 기존 키와 Secret 변경 없음.

[주간 백분위](app82-post-rc-ux-20261112.md#app92-개인-순위-운영-적용) 및 [관리자 KPI](app-usage-analytics-implementation-20261115.md#app92-회원-집계-운영-배포) APPLIED. 급식·알림 OFF, 관심 대학 게이트 미설치, 달력 동기화 RPC 2개 유지. meal-media v2·NEIS v43·계정 삭제 v41 ACTIVE, 사진 정리 15분 예약 한 건 최근 cron 성공. 실제 삭제 대상 처리 재검증 없음.

Play는 개발자 계정 생성 화면, ASC는 로그인 화면으로 최신 빌드 92 중복 NOT_TESTED. Android와 iPhone 온라인 연결 0. 위 홈·순위 통합 절의 미검증 경로에 APP91 업데이트 데이터 보존과 두 OS 실기기 GA4를 포함한다. 실제 번호 확인과 기기 검수 후 Store 제출 별도 승인. 급식은 별도 공개 승인 전까지 OFF. [Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content)·[Google Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937) 동의·텍스트 필터·신고·차단·문의·탈퇴 정리 경로 보존. 사진 파일 검증만으로 부적절한 이미지 대응을 입증할 수 없다. 공개 전 실사진 신고 대응·운영 연락·삭제 및 [App Privacy](https://developer.apple.com/app-store/app-privacy-details/)·[Data safety](https://support.google.com/googleplay/android-developer/answer/10787469) 선언과 약관 반영 확인 필요.

#### APP92 내부 테스트 준비 · 2026-12-15

기존 0a8ce777 서명 파일 두 개의 SHA256이 위 표와 일치한다. 재빌드·운영 변경·업로드·심사 제출·공개 없음. 양OS BUILT 유지, 제출 및 공개는 Owner 최종 승인 대기.

- Android는 기존 개발자 계정의 레전드스터디+ Play Console에서 프로덕션 91(1.0.9), 내부 테스트 40(1.0.1)을 확인했다. 최신 버전 및 번들 → 앱 버전에서 92 검색 결과 없음. 조회 시점 충돌 없음.
- iOS는 [공개 버전](https://apps.apple.com/kr/app/id6820826957) 1.0.9(91). [TestFlight](https://appstoreconnect.apple.com/apps/6820826957/testflight/ios) 로그인 필요. 1.0.10 빌드 92 사용 여부 NOT_TESTED. 양쪽 번호 확인 후 기존 파일로 내부 검수 진행.
- 연결된 실기기 없음 · NOT_TESTED. APP91 삭제 없이 업데이트해 로그인·데이터, 수능 LAB 홈 카드 저장·복원, 주간 순위, NEIS와 기기 간 동기화, 답안→오답 상세→원본 PDF 연속 전환·재시도→복습 완료→위치 복귀를 확인한다. 양OS 별 GA4 수신을 확인할 때까지 APP91 Android 수집 문제는 미해결로 둔다.
- [Play 데이터 보안](https://play.google.com/store/apps/datasafety?id=com.legendstudy.app)에 사진·기타 사용자 제작 콘텐츠·삭제 요청, Apple 앱 기능에 사진 또는 비디오·기타 사용자 콘텐츠가 표시된다. [처리방침](https://lab.legendstudy.com/privacy)과 [약관](https://lab.legendstudy.com/terms/)에서 급식 사진·댓글 공개 범위와 보관·신고 처리 안내는 확인되지 않았다. 급식 공개 전 실제 처리와 대조 필요.
- 급식·알림 OFF 유지. 기존 activate.sql은 계정 한정이 아니므로 미실행. APP92 배포본에서는 진입 불가. 격리된 검수 환경에서 실사진 업로드·댓글·좋아요·신고 대응·차단·탈퇴·사진 정리 NOT_TESTED. 공개 별도 승인.

#### APP92 실기기 자체 검수 및 심사 대기

2026-12-15 PARTIAL. Owner가 실기기 핵심 검수 후 양대 Store 심사 제출을 승인했다. 위 내부 테스트 계획은 취소했다. Google 내부 테스트 및 TestFlight 테스트 없음. Play 92 검색 결과 없음, Apple 로그인 후 빌드 업로드 최신 1.0.9(91), 1.0.10(92) 중복 관측 안 됨. 양쪽 모두 BUILT, 이번 작업에서 업로드·심사 제출 없음. 승인·출시 미진행. 제출 시 위 0a8ce777 정식 파일과 SHA256을 그대로 사용하고 기존 출시 정책 유지.

- Galaxy S8 SM-G950N과 iPhone 12 Pro Max의 com.legendstudy.app은 모두 1.0.8(90). 삭제·초기화 없이 보존했다. Play 서명과 업로드 서명이 다르다. APP91→92 및 정식 앱 데이터 승계 NOT_TESTED.
- 양쪽 LS APP92 QA는 기존 별도 ID com.legendstudy.app.app90qa, 1.0.10(92). Android는 제품 소스의 격리 APK로 기존 QA90을 업데이트했다. 첫 사본 폰트 누락 해결 후 설치 성공. iPhone은 정식 Archive 복사본을 기존 QA 개발 프로파일로 서명해 설치했다. 두 앱 실행 확인. 정식 산출물·제품·운영 변경 없음.
- Android 비회원 홈에서 수능 LAB 선택·순서 이동·저장·종료 후 두 번째 위치 복원·채점하기→모의고사 및 성적 분석→수능 LAB 진입 확인. 카드 숨김 복구. D-Day 없이 12월 펼침·1월 이동·7일 선택·복귀·접기 확인. 네트워크 없음, 시험 목록 재시도 UI와 로그인 연결 안내까지 확인. iOS는 XCTest로 온보딩·로그인 화면 확인 후 기기 잠금으로 중단.
- GA4 실시간 앱 버전 1.0.10과 플랫폼 비교에서 iOS app_open·menu_view·screen_view·mock_scores_view·result_cutoff_view 수신 관측. 개별 기기 식별 및 전체 이벤트 검증 아님. Android 데이터 미확인, 오프라인 상태로 APP91 수집 오류 해결 판정 보류.
- 다음 단계는 Galaxy 인터넷 연결, iPhone 잠금 해제, 두 QA 앱 동일 검수 계정 인증. 로그인 유지·계정 분리·기존 기록·순위 RPC·NEIS/두 기기 고정 동기화·성적/오답→PDF 전환 및 재시도→복습 복귀·플랫폼별 검색/PDF 등 실제 수신 검수 후 제출. 급식과 알림 OFF, 전용 경로 없는 운영 UGC 검수 NOT_TESTED. 관심 대학 OFF·프리미엄 HOLD 유지.

#### APP92 최종 파일 및 검수 결과

2026-12-15 최신 Owner 지시로 양OS BUILT에서 종료. 업로드·심사 제출은 Owner 담당, 결과 미확인. 내부 테스트·TestFlight 배포·심사 제출·공개를 진행하지 않았다. 새 폴더 ~/Downloads/LegendStudy_APP92_1.0.10_92_a5935510/ 사용. com.legendstudy.app 1.0.10(92).

- Android app92.aab [a5935510](https://github.com/LC3808/legendstudy-app/commit/a593551038d6ec298288d096003d969fa94dfef5) SHA256 0478ab7d1222e056d53f9c860141b0ea30721eaf871d3597d65e61bf2836b7d1. 기존 0a8ce777 AAB 사용 금지. jarsigner 검증 및 APP91 인증서 일치, 기존 자체서명 경고 동일. 임시 서명 링크 제거.
- iOS legendstudy_app.ipa 기존 0a8ce777 그대로 SHA256 a1f100bceaa4461960aff0450765c7bc4fd990a52716715b34b8631c303770ae. 기존 Archive 보존.
- Android 전용 Gradle 수정 후 [GA4 수신 확인](app-usage-analytics-implementation-20261115.md#app92-android-실수신). 두 기기 별도 QA 로그인. Galaxy 학교 순위 12위·자료 검색·오답 원본 PDF 재진입·학교 일정 확인. 관리자 계정 수학 기하 1번 복습 완료를 오터치한 직후 다시 복습으로 복구해 미완료·오답 1회 확인. 변경 이력까지 원복됐는지는 미확인.
- iPhone Review 계정 10/100 및 4.5/50점·등급컷·정오답 수와 필터, 국어 오답 1번과 미응답 25번 원본 1쪽·9쪽, 1번 복습 완료 후 필터 복귀 및 재진입 확인. 12/23 학교 일정 고정·재실행 유지·해제·원래 일정 유지, 개인 일정 숨김 및 복원 확인.
- 계정이 달라 Owner 지시대로 유지. 동일 계정 동기화·계정 전환 격리, APP91 업데이트, PDF 네트워크 재시도와 긴 목록 위치 복원 미검증. 두 계정 주간 공부 0으로 실제 앱 순위 RPC 미호출, 임의 표본 없음. 급식·알림 OFF 및 실계정 UGC 미검증 유지.

## APP92 실기기 수정 20261215

2026-12-15 PARTIAL · [제품 43eed720](https://github.com/LC3808/legendstudy-app/commit/43eed7207a8b320cd8358c154c8c171441a5bee0) · codex/meal-release-integration-20261212 · com.legendstudy.app 1.0.10(92). 양 OS IMPLEMENTED / 집중 TESTED / 정식 BUILT. Play 최신 번들과 Apple 빌드 업로드 이력은 모두 1.0.9(91). 92 미사용 확인, UPLOADED·SUBMITTED·APPROVED·RELEASED 미진행. 출시일 미정. 내부 배포 없음. 심사 보류, 업로드는 Owner 담당. 기존 0a8ce777·a5935510 파일은 보존용.

- 새 로컬 폴더 ~/Downloads/LegendStudy_APP92_1.0.10_92_43eed720/ 및 QA/ 실기기 캡처 18장. Git에 실계정 화면을 올리지 않는다.
- app92.aab SHA256 ebea4ce9368e1871082c69242f4731cf0c268642fa7b4412e7aa5bd7c2405f95. jarsigner 검증, APP91 인증서 일치. 자체서명 체인 및 타임스탬프 경고 유지.
- legendstudy_app.ipa SHA256 8e6e7a51ecb717a87c2987b0d03df2f6fa5ff0310ff31e1a5df09ac7ca03eb32. codesign deep strict 및 Apple Distribution·프로비저닝·로그인 스킴 확인. Archive 보관. 각 바이너리에서 해당 OS Firebase 앱 ID만 확인. 임시 서명 링크 및 로그인 설정 제거.
- 첨부 IMG_1417~1424 대조. 앱 삭제 없이 별도 QA92 갱신, Galaxy 일반91·iPhone 일반90 유지. iPhone 홈에 종업식 D-16과 12/31, 펼친 달력 고정 내역, 일정 추가 폼 확인. 기존 개인 대표만 읽던 접힌 배너가 달력 주요 일정과 같은 목록을 사용한다. 유효한 대표 우선, 미래 일정이 있으면 지난 대표 제외. 2건과 추가 개수 표시. 개인 일정 복제·대표 변경 없음. 더보기로 관리 유지.
- Galaxy에서 고3·고2·고1 순과 논술 후속 표시 확인. [자료 근거](ingestion.md#app92-20261215). iPhone에서 두 LAB 공통 LabEntryCard, 수능 LAB 전체 탭으로 채점·분석·오답 메인 진입. csat_lab 저장 계약 유지.
- [기간·목표](app82-post-rc-ux-20261112.md#app92-20261215). Galaxy 모의고사 탭에서만 누적 오답 진입 확인. 양쪽 타이머에서 목표 입력 및 키보드·저장 버튼 확인 후 기존 값 유지. 로그인·학습 원장 불변. 실제 두 계정 모두 주간 기록이 없어 주간은 no_records. 실제 insufficient_sample 화면은 NOT_TESTED.
- Flutter 3.47.6. 집중 회귀 278 PASS. 최종 레이아웃 관련 154 PASS, 목표·달력 동기화 15 PASS, 360/390dp 1.7배 키보드 2 PASS. 급식 ON 테스트 61 PASS/2 FAIL 후 로딩·오류 제목 수정, 해당 파일 31 PASS. 중복 포함 수치로 합산 금지. 원본 경로 분석기 LSP 오류 후 동일 lib/test 임시 복사본에서 Analyze 0건. 전체 재검사 없음.
- 급식 미노출은 빌드 플래그와 서버 정책 OFF. QA만 앱 ON으로 Galaxy 카메라·화살표→전국/우리 학교→준비 중 확인. 급식 로딩·실패 시에도 활성 빌드 진입 유지. 서버 일반 계정 경로 COMMUNITY_PAUSED, 계정 한정 예외 없음. 운영 enabled·notifications_enabled false. 15분 cron 활성·최근 호출 예약 성공, 응답 시간대 3건으로 개별 귀속 미확인. 정리 대기·연결 사진 0. 실사진 업로드·확대·글·댓글·좋아요·신고·차단·삭제·전용 계정 탈퇴·정상/숨김 사진 보존 및 정리는 NOT_TESTED.
- [Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content)·[Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937) 기준 기존 동의·필터·신고·차단·문의 유지. 격리 운영 검수와 사진 신고 대응, 약관·공개 연락처·개인정보 및 Store 사진/사용자 콘텐츠 선언 대조, 별도 공개 승인 필요. **현재 정식 파일은 급식 OFF**. 급식 포함 출시는 앱 ON 재빌드와 출시 시점 서버 활성화가 필요하다. 알림은 별도 승인 전 OFF. 기존 일괄 활성화 SQL 미실행. Worker·Secret·관심대학 OFF·프리미엄 HOLD 보존.
- 기존 수능 답안·오답·PDF 및 GA4 실수신 근거는 이전 절 참조. 서로 다른 로그인 유지로 동일 계정 양 기기 동기화, 기존 일반 앱 직접 업데이트, PDF 네트워크 재시도 및 최종 정식 파일 실사용은 NOT_TESTED.

## APP92 급식 운영 검수 20261215

- 2026-12-15 KST PARTIAL. [서버 영향과 승인](roadmap-monetization-and-in-app-learning.md#app92-급식-운영-20261215). Flutter 43eed720 유지. 서버 ccbdcea7 운영 적용, RPC 본문 6397780dc78007b0734e5d725c8ca05f. 비로그인 전국 피드 응답, 내 학교·내 글 SIGN_IN_REQUIRED 확인. 미인증 정리 401, 없는 사진 400. 격리 SQL 91·HTTP 19·차단 48·활성화 7 통과, 패키지 32·Deno 검사 통과.
- Galaxy와 iPhone QA 1.0.10(92) 학교 설정 상태 홈 버튼 → 전국 빈 피드 확인. Galaxy 작성 전 규칙 표시, 오프라인 고2 수학 PDF 실패 후 Wi-Fi 복구·재시도 열람 성공. 기존 산출물 폴더 QA/meal-live/ 7장 로컬 보관.
- 게시물·사진 0건. 14:45 KST 15분 cron 성공은 실삭제 증거가 아님. 학교 미설정·닉네임, 업로드부터 즉시 공개·열람·수정·댓글·양쪽 좋아요와 신고·차단·운영 숨김/복원·삭제·탈퇴·실사진 정리 NOT_TESTED. 관리자·Review 계정 보존. 검수 전용 계정 필요.
- [Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content) 및 [Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937) 대조. 작성 전 동의·금칙어·신고·차단·운영 검토·연락처·계정 삭제 경로 존재. 실제 대응 미검증. 양 스토어 사진·사용자 콘텐츠 공개 표시 확인. WEB a688b8f 약관·개인정보 공개 범위와 정리 고지 21 PASS, DEPLOYMENT_PENDING.
- [GA4](app-usage-analytics-implementation-20261115.md) 양 OS QA 수신 증거 재사용. 다른 계정이라 동일 계정 D-Day 동기화, 정식 앱 업데이트 보존, iOS PDF 실패 재시도 NOT_TESTED. QA 업데이트와 구분.
- Android·iOS 1.0.10(92) OFF 서명본은 보존 전용. 실사진·정책 확인 전 ON 빌드·서명·SHA256·제출 직전 번호 재확인 보류. 양쪽 이번 업로드·심사 제출·출시 없음. 기존 APP91 보존.

## APP92 급식 최종 20261215

2026-12-15 KST. 제품 codex/meal-release-integration-20261212 0fbf3099b0fb8a604917e62a0eed2de6765aee01, 1.0.10(92), com.legendstudy.app. APP91과 43eed720 OFF 보존. 제품 main 병합 없음.

- 서버 커뮤니티 ON, 알림 OFF. ccbdcea7 경로 보호 유지. Galaxy 사진 열람 오류는 PNG 응답을 SDK가 텍스트로 처리한 문제로 3f32d5d1 meal-media v4 다운로드만 application/octet-stream 적용. 사진 및 저장 경로 권한 유지. 68d6feef report_visibility.sql로 신고자에게만 숨기던 조건 제거. 전체 자동 블라인드는 없었다. [즉시 공개와 관리자 사후 처리](decisions.md#2026-12-15-급식-자랑-즉시-공개와-신고-처리).
- 2a801a93 진입 안내 모달 제거, 첫 게시·댓글 동의와 운영자 연락 유지. [Apple 1.2](https://developer.apple.com/app-store/review/guidelines/#user-generated-content), [Play UGC](https://support.google.com/googleplay/android-developer/answer/9876937) 관련 신고·차단·필터·연락처·약관·탈퇴·정보 공개 점검. WEB a688b8f 약관과 개인정보 고지만 배포해 운영 페이지 및 회원 탈퇴·관리자 분석 경로 확인. WEB 21건 통과.
- Galaxy QA에서 사진 게시, iPhone QA에서 피드·사진 확인 및 좋아요. Galaxy에서 신고 접수 후 표시 유지, 직접 차단 시 제외, 해제 시 복귀, 댓글 등록·삭제와 글 삭제 확인. 검수 글 두 건 피드 제외 확인. 계정 API로 수정·댓글 좋아요·게시글 및 댓글 신고, 운영자 숨김·복원 확인. 15:30 cron 성공 및 HTTP 200과 별도로 앞선 검수 이미지 두 파일 삭제와 연결 파일 8개 보존 확인. 15:45 이후 cron 성공, 정리 대기 0, 15:29:30~15:33 검수 시간대 파일 0, 남은 6개 모두 게시글 연결 확인. 전용 계정 1건 탈퇴 대기, 12월 29일 유예 종료 후 실제 삭제 NOT_TESTED.
- 격리 SQL 93, 미디어 19, 운영 전환 7 통과. Flutter ON 집중 57건 통과. 73bbdccb 급식 제목·녹색 급식 자랑·학교명 한 줄 배치와 좁은 화면 줄바꿈, ab720b59 홈·피드 작성 버튼 ‘급식 자랑하기’ 통일. 마지막 두 변경은 360·390dp Flutter 렌더 및 집중 테스트 2건과 3건 통과. 실기기 기능 검수는 68d6feef 기준이며 최종 문구 실기기 재확인은 NOT_TESTED.
- 기존 QA 양 플랫폼 GA4 수신과 Galaxy PDF 재시도 확인. 서로 다른 로그인 유지로 동일 계정 D-Day 동기화, 배포판 업데이트 보존, iOS PDF 재시도 NOT_TESTED. 별도 내부 테스트 없음.
- 0fbf3099 직접 추가·고정한 일정명 19sp 파랑 굵게, 접힌 배너 날짜 14sp 보조색. 360dp 렌더와 D-Day 25건, 변경 파일 분석 통과. 실기기에서 마지막 강조 스타일은 NOT_TESTED. ab720b59까지의 중간 빌드는 제출 대상에서 제외.
- Android/iOS BUILT, 서명·앱 ID·버전·플랫폼별 Firebase·ON 확인, 임시 설정 제거. 로컬 Downloads/LegendStudy_APP92_1.0.10_92_0fbf3099_ON/에 서명 파일, Runner.xcarchive, QA 보관.
- app92.aab SHA256 5521f982ac625ff3b479dbdd92f307080e569b898b2259977b2ac17c9208b976
- legendstudy_app.ipa SHA256 00d49b1118fb715e8ab8e8f1ce27fc54eb83b50a5b277c3a32b97294468c458e
- 15:48 양쪽 최신 91 확인 후 출시 노트 입력, iOS 1.0.10 초안 저장. Google Chrome 파일 URL 접근 권한 제한. 양쪽 업로드·제출 전, 출시일 미정.

### 공부 시간 배너 변경 후 최종 후보

- 2026-12-15 제품 3a37851b288a857ffee75e171fa8f0330a02c991 (codex/meal-release-integration-20261212). 이전 0fbf3099 산출물은 보존만 한다. 홈 순위는 전체 기간 RPC를 유지하며 기간 문구 생략, 홈 배지 56→40dp 및 최근 획득 문구 제거. 학습 기간 선택 유지. 집중 테스트 3건, 360·390dp 배지 포함 합성 렌더 2건, 변경 4파일 정적 분석 통과. 최신 문구·크기 실기기 재확인은 NOT_TESTED.
- 1.0.10(92) Android/iOS BUILT. ON, 서명, ID, 버전, Firebase 분리 확인. 임시 설정 정리. Downloads/LegendStudy_APP92_1.0.10_92_3a37851b_ON/
- app92.aab SHA256 bf5a649853684eed022abd48e15536dac313335d7b748de1b2ff6c8c6c8df72d
- legendstudy_app.ipa SHA256 bdbd7a94fb4016e324bad9312fda863ae023d86e04ddb35a838783f63532cf70
- Owner가 출시를 직접 진행하도록 변경. Android BUILT, 파일 선택 취소, 업로드 없음. iOS UPLOADED, 이전 지시로 시작한 전송이 15:58 KST Transporter에서 완료되어 Apple 처리 중. 빌드 재업로드 불필요. 양쪽 심사 미제출·미출시. RELEASE_CONFIRMATION_PENDING.

## APP93 2026-12-16

12월 16일 공개 Store 확인 결과 [Apple](https://apps.apple.com/kr/app/id6820826957)과 [Google Play](https://play.google.com/store/apps/details?id=com.legendstudy.app)는 APP92 1.0.10 RELEASED. 기존 제품 3a37851b와 이전 산출물 보존. 실제 공개 시각과 비공개 업로드 번호는 확인하지 못했다.

APP93 제품 `74326bb05827236dccef02a7870cc5c83e068608` (codex/app93-lab-integration-20261216). Android와 iOS 1.0.11(93) IMPLEMENTED, TESTED(아래 범위), BUILT. 업로드·제출은 Owner 담당. UPLOADED / SUBMITTED / APPROVED / RELEASED 확인 전으로 RELEASE_CONFIRMATION_PENDING. 양대 콘솔 93 중복 여부 NOT_TESTED.

- [수능 LAB](suneung-lab-manual-score-input-ui-2026-12-16.md)의 성적 직접 입력·시험별 기록과 기존 자동채점·오답노트, 학습 개인 순위·학교 순위, 홈 D-Day 터치, 학교·대학 선택 연출, 급식 자랑 유지. [내신 무료 범위와 후속](internal-lab-phase0-20261212.md#app93-2026-12-16).
- 실제 로그인 직후 홈 달력에서 관심 대학 Provider 갱신이 위젯 빌드와 겹치는 오류 수정. 신규 목표 설정 시 기존 프로필을 덮어쓰지 않고 누락된 본인 프로필만 초기화. 미지원 기능은 준비 중.
- 통합 실행 3198 통과, 11 건너뜀, 12 실패. 자료 시험명·검색 필드·LAB 경로의 이전 기대값 수정과 달력 오류 수정 후 실패한 12건 각각 재검증 통과. 최종 로그인·달력 19건 통과, Flutter Analyze lib/test 문제 없음. 전체 재실행은 하지 않았다. 실기기는 분리 검수 앱으로 확인했다. Store 서명 파일 자체의 설치 검증은 NOT_TESTED.
- 전달 경로 `~/Downloads/LegendStudy_APP93_1.0.11_93_74326bb0/`. SHA256SUMS, Runner.xcarchive와 QA 화면 포함. 두 바이너리에서 플랫폼별 Firebase 공개 구성, 성적·목표 RPC, 오답노트·급식 경로 확인.
- Android `app93.aab` SHA256 `8365dac770346ceed9bb8302e27ea814de0d6cf96d1821edad8ec1bf401d74ee`. Manifest com.legendstudy.app 1.0.11(93), jarsigner 검증 및 기존 업로드 인증서 일치. 최초 개발용 플러그인 참조로 실패하여 Flutter 등록 목록 재생성 후 성공.
- iOS `legendstudy_app.ipa` SHA256 `9232599825a024d949e64df1f0a8257b3ac8f2a5eb0c822ccd7e78916a025318`. Info.plist com.legendstudy.app 1.0.11(93), Apple Distribution, codesign strict 통과.

## APP93 출시 확인 20261218

Android와 iOS 모두 1.0.11(93) RELEASED. Owner가 2026-12-18 지시서에서 양대 스토어 정식 배포 완료를 확인했다. 출시일은 이날까지로 확인되며 정확한 플랫폼별 최초 공개 시각은 미확인. 최종 확인 12/18. 앞 절의 IMPLEMENTED·TESTED·BUILT 소스 74326bb05827236dccef02a7870cc5c83e068608, 내신·수능 LAB 직접 입력과 통합 기록, 순위·달력·시험명 개선. UPLOADED·SUBMITTED·APPROVED는 출시 확인에 포함되며 별도 콘솔 영수증 미열람. 이후 [양형 선택 후보](suneung-lab-manual-score-input-ui-2026-12-16.md)는 미출시.

## 1.0.12 (94) 20261218

2026-12-18 PARTIAL. 공개 1.0.11(93) 74326bb0 기반 [제품 cb0d9adb](https://github.com/LC3808/legendstudy-app/commit/cb0d9adbc7ae82df39c1b3cfef96ef78011abe1d) · codex/release-1.0.12. main에는 Wiki만 반영.

- [급식](roadmap-monetization-and-in-app-learning.md#급식-사진과-키보드-20261218) 14f9eeb2 → e29c59a0. 촬영·앨범 변환 후 5 MiB 이하로 비율 유지 축소. 완료·외부 탭·스크롤로 키보드 닫기, 글 바로 아래 게시. 기존 즉시 게시·신고 정책 유지.
- [수능](suneung-lab-manual-score-input-ui-2026-12-16.md) d0e7cc64 → afa718c4. 자동채점 홀수형, 직접 입력 양형. 운영 [6개년](task03-result-ux-20261111.md#6개년-20261218) 90회 채점·등급 각 1913/1913 및 기존 짝수형 35개 유지. 2021~2023년 운영 REST 과목별 채점 가능 자료 표본 확인. 격리 PostgreSQL 17 isolated_csat_forms.sql 저장·재조회·학생 등급 보존·재시도·삭제 PASS. 운영 쓰기 없음.
- 홈 f94ab876. 오늘 공부와 전체 기간 개인 순위를 2열로 묶고 정상 조회 시에만 0분 표시. 인사 옆 최근 획득 배지 0~3개, 기존 상단 아이콘과 학습 이동 유지. 시험명 수정 2c2b1d28은 APP93에 이미 포함.
- 내신 별도 브랜치 codex/app94-school-exams-20261216은 급식 14f9eeb2·양형 81b25370 유지, 홈만 7a914cb9로 동기화. 5103cf83은 시험지 테스트라 제외. 기존 내신 성적·목표 유지, 시험지 디지털화·AI·B2B·신규 포인트·결제 제외. 내신 출시 번호는 추후 별도 확인.
- Flutter 3.47.6. 짧은 경로에서 기존 통합 테스트의 폐기된 인자와 테스트 의존성 선언을 수정해 analyze PASS. 급식·수능 41, 홈·배지·학습·검색 등 94, 신규 홈 6건 PASS. Flutter 위젯 검수 데이터 화면 screens/A~D는 빌드 전 인사·공부 카드 확인 후 전체 홈으로 추가 캡처한 화면, E는 급식 작성, F는 짝수형 선택. 320dp 긴 이름과 배지 수, 상단 배지와 학습 이동 포함. 실기기 촬영물 아님.

### 서명 및 전달 결과 (이전본 cb0d9adb · 아래 수정본으로 대체)

Android·iOS 각각 1.0.12(94) IMPLEMENTED, TESTED(위 범위), BUILT, UNRELEASED. UPLOADED·SUBMITTED·APPROVED·RELEASED 미확인. DEPLOYMENT_PENDING / RELEASE_CONFIRMATION_PENDING. 최종 확인 2026-12-18. 스토어 제출은 Owner 담당. 양대 콘솔 인증 세션이 없어 비공개 94 중복 여부 NOT_TESTED. 공개 93과 별도 번호를 적용했다.

- Android `~/Downloads/LegendStudy_1.0.12_94/LegendStudy_1.0.12_94.aab` SHA256 `254c619b025e8c197dc89af1779a358b2585c09defecca3f2ece0829e31bbfa3`. 최초 --no-pub 사용 시 integration_test 등록 오류. 동일 커밋 git archive에서 표준 의존성 준비 후 성공. 패키지·버전·기존 업로드 인증서 일치, jarsigner verified. 자체 서명 체인·타임스탬프 없음 경고 유지.
- iOS `~/Downloads/LegendStudy_1.0.12_94/LegendStudy_1.0.12_94.ipa` SHA256 `4d4470475c9e4ef43a846373dbc08af54d51f824c2cf37895184ce3739981d76`. Apple Distribution, codesign deep strict, 배포 프로필·버전·Google 콜백 PASS. 양 OS com.legendstudy.app, 플랫폼별 Firebase 앱 ID 일치. 같은 폴더 SHA256SUMS 검증 9/9 PASS (두 파일·SOURCE.txt·화면 6장).
- 실기기 NOT_TESTED. iPhone 최초 인식 후 Xcode unavailable, ADB 연결 없음. 실제 촬영·앨범 게시 및 목록 갱신, 운영 계정 홀수 자동채점과 양형 저장·재조회, 홈 기기 동선은 미검증. 이전 운영 RPC 롤백 검증과 이번 검수는 구분한다. 제출 전 비공개 빌드 번호와 기기 동선 확인 권장.

### 94 게시 버튼 수정 및 iPhone 검수 20261218

최종 [d20d06ea](https://github.com/LC3808/legendstudy-app/commit/d20d06ea69f00daf60e0e14ea06f3875a196243a) codex/release-1.0.12. Android·iOS 1.0.12(94) IMPLEMENTED, TESTED(부분), BUILT, UNRELEASED. 2026-12-18 확인. Owner 제출 전, 비공개 번호 NOT_TESTED. 이전 파일은 Downloads의 별도 _cb0d9adb_이전본 폴더에 보존. 내신 개발 브랜치 b26c3d66 동기화.

- iPhone 12 Pro Max 분리 앱에서 기존 아카이브로 홈 1분·상위 36%·배지 3개 및 배지·학습 이동 확인. 급식 작성 완료키·외부 터치·스크롤 닫기와 입력 보존 PASS. 촬영·앨범·업로드·게시·피드 갱신은 Owner 요청으로 생략. Android 기기 및 Store 설치 NOT_TESTED.
- 2024학년도 수능 한국사 짝수형 37.5점 저장. 첫 조회 재시도 안내 후 재조회·새로고침·상세 37.5점 2등급 PASS. 첫 실패 원인 미확정. 해당 검수 성적만 삭제 후 목록 확인. 수능 코드 변경 없음.
- 실기기에서 확인한 게시 버튼 중복 여백만 제거(기본 72→48dp). 관련 테스트 3 PASS, 변경 파일 analyze PASS. 재빌드 후 동일 기기 분리 서명으로 버튼 높이·키보드 표시 및 닫기 확인. 기기 화면은 전달 폴더 iPhone에만 보관.
- Android `~/Downloads/LegendStudy_1.0.12_94/LegendStudy_1.0.12_94.aab` SHA256 `bece20493dc8cfe00d74514e180aa1f541906971707568cce43c0c84a9430b88`. jarsigner verified, 기존 자체서명·타임스탬프 경고 유지.
- iOS `~/Downloads/LegendStudy_1.0.12_94/LegendStudy_1.0.12_94.ipa` SHA256 `4522393ed9c868683ca15107249d382782269dbf9b6fad5fefdcdde794fef51f`. Apple Distribution·codesign·프로필·Google scheme PASS. 양 OS 버전·식별자·Firebase 및 SHA256SUMS PASS.

## 차기 확장 20261223

12/23 확인. 출시 APP93 1.0.11(93) 74326bb0 양OS RELEASED 유지. 1.0.12(94) d20d06ea 양OS BUILT 미제출 → 78e05867 → be86b5f0 → [codex/app-next-20261223 90d59c9c](https://github.com/LC3808/legendstudy-app/commit/90d59c9c706ca34774cb523ff9993c957a4d2dba). 새 버전·출시일 미정. 양OS 공유 코드 IMPLEMENTED·Flutter 61 TESTED 및 변경 Dart 분석 PASS. 양OS 신규 빌드·기기 NOT_TESTED, 업로드·제출·승인·출시 없음. [홈](task04-home-university-news-20261111.md#나의-내신-20261223) · [다운로드 승인 대기](operations-commercial-20261113.md#최근-3개년-pdf-20261223) · [과거 시험 PARTIAL](task03-result-ux-20261111.md#과거-시험-20261223). WEB d492001·내신 v5 보존, 기출·AI 비공개 및 v6 보류 유지.

## APP95 20261223

12/23 재확인으로 위 초기 판단 갱신. 마지막 Owner 확인은 1.0.11(93) 74326bb0 양 OS. [App Store](https://apps.apple.com/kr/app/id6820826957) KR lookup 1.0.12 공개일 2026-12-19 KST (12/18 21:07:34 UTC), [Play](https://play.google.com/store/apps/details?id=com.legendstudy.app&hl=ko&gl=KR) 공개 버전 1.0.12 업데이트 표시 12/18. 공개 버전 양쪽 RELEASED. 94 후보 d20d06ea와 스토어 바이너리 동일 여부, 콘솔의 실제 빌드 번호·제출 이력 및 Android 정확한 출시 시각은 RELEASE_CONFIRMATION_PENDING. 95 사용 이력은 제출 전 콘솔 확인.

codex/app-next-20261223 [빌드 소스 c38e21b5](https://github.com/LC3808/legendstudy-app/commit/c38e21b5e726660eb399b3ebfa83c673f71cfd30) → PDF SQL fed9e8d7 → [데이터·테스트 ed83b645](https://github.com/LC3808/legendstudy-app/commit/ed83b645fd1e3af9cca62a8fa99d2ee2fbfb1d75). 이후 APP 코드 변경 없음. APP94 급식 사진·키보드·게시·홈·홀짝 정책, 78e05867 입력·be86b5f0 정정 간격, 90d59c9c [내신 위젯](task04-home-university-news-20261111.md#나의-내신-20261223) 포함. [PDF](operations-commercial-20261113.md#pdf-1425-20261223) v2 및 [공통 목록](task03-result-ux-20261111.md#2015-20261223) 페이지 상한 수정. 내신 v5·기존 WEB 유지, 기출·AI·입시 환산 OFF, v6·Track C·유료 AI 작업 없음.

1.0.13(95) 각 OS IMPLEMENTED, TESTED(부분), BUILT, UNRELEASED. UPLOADED, SUBMITTED, APPROVED, RELEASED 모두 미진행. 서명본 위치 ~/Downloads/LegendStudy_1.0.13_95/ 및 SHA256SUMS 재검사 PASS.

- Android LegendStudy_1.0.13_95.aab SHA256 527a35e95ff40a21185161f106fbfb12e8aa6f005bdf4369a3f0208f73beae71. jarsigner·업로드 인증서 일치.
- iOS LegendStudy_1.0.13_95.ipa SHA256 b7fdb3fb35f46a3b3b407ab017537434ee14dbbc79d85fd0bce160bc831a7b6f. Apple Distribution, codesign deep strict·버전·팀 확인.

Flutter 관련 세트 103·33 PASS, 최종 v3 목록 포함 18 PASS(중복 합산 금지). 변경 범위 분석 PASS. devices는 macOS·Chrome만 발견, 무선 -27. 양 OS 로그인, 홈 표시·정렬·복원·실성적·수정 복귀·미등록, 입력 및 정정 화면, 학습·성적, 학년별·유형별 PDF 저장과 MY·오프라인·기존 파일은 실기기 NOT_TESTED. Track A는 B와 분리해 기기 QA 후 별도 제출 승인. 운영·스토어 자동 실행 없음.

## APP95 v4 20261223

**제출 후보 교체**. [351d08d1](https://github.com/LC3808/legendstudy-app/commit/351d08d1250045115732734589776a16af24052f) codex/app-next-20261223. [v4 조회](task03-result-ux-20261111.md#카탈로그-v4-20261223)로 APP 소스가 바뀌어 양 플랫폼 재빌드. 후속 450da223은 데이터·SQL·테스트만 변경. 기존 c38e21b5 파일은 previous-c38e21b5 하위로 보존, 제출 제외. 최종 파일은 ~/Downloads/LegendStudy_1.0.13_95/ 최상위. owner-sql 하위에 실행용 SQL과 체크섬 준비.

- Android 1.0.13(95) IMPLEMENTED · TESTED 부분 · BUILT. LegendStudy_1.0.13_95.aab SHA256 0579e7ad2864ae8c3ef558e63d92edd880c1d857bdc453bc5b64a3ab64fe2a9c. jarsigner verified·기존 업로드 인증서 일치. 자체 서명 인증서 체인 경고 유지.
- iOS 1.0.13(95) IMPLEMENTED · TESTED 부분 · BUILT. LegendStudy_1.0.13_95.ipa SHA256 e5ed025532ff9648bd8cb47582f49243c419186e2dde49d05620ac9dc1e81ffb. Apple Distribution·팀·번들·버전·codesign deep strict PASS.
- 12/23 최종 확인. 공개 버전 1.0.12 유지. Play Console은 개발자 계정 생성 화면, App Store Connect는 로그인 화면. APP94 제출 소스와 내부 번호 및 95 사용 가능 여부 미확인. ADB 기기 0, iPhone 2대 unavailable, USB 미감지. 휴대폰 로그인·홈·간격·다운로드·새 시험·오답·동기화는 NOT_TESTED. v4 운영 확인, 콘솔 확인, 양 OS 실기기 검증 후 제출 별도 승인. 두 플랫폼 UPLOADED·SUBMITTED·APPROVED·RELEASED 모두 미진행.

### 12/23 운영 반영 후 콘솔·기기 확인

- Android 1.0.12(94) RELEASED. Play Console 프로덕션 전체 출시 2026-12-18 15:31 표시, 최신 활성 번들 94. iOS 1.0.12(94) RELEASED. App Store Connect 배포 준비됨, 연결 빌드 및 TestFlight 최신 94, 한국 공개 12/19. 양쪽 95 업로드 이력 없음. 94 후보 d20d06ea와 제출 바이너리 소스 일치는 RELEASE_CONFIRMATION_PENDING.
- Android·iOS 1.0.13(95) 351d08d1 IMPLEMENTED · TESTED 부분 · BUILT 유지. 양쪽 UPLOADED / SUBMITTED / APPROVED / RELEASED 모두 미진행. 앱 재빌드 없음. 95 번호 충돌 징후 없음. 실제 업로드 검증 전.
- iPhone 12 Pro Max USB 인식, 잠금 해제 후 정식 94 실행 성공. 95 설치 없음. Android 미연결. 93·94 실기기 시험 선택과 95 로그인, 나의 내신 표시·순서·저장·LAB 복귀 갱신, 입력·정정 간격, 다운로드·MY·오프라인, 신규 채점·직접 입력·오답 저장과 APP↔WEB 대조 NOT_TESTED. QA 성적 생성·삭제 없음. 기기용 95 설치 경로 확보와 양 OS 검증 후 제출 별도 승인 필요.

### 12/23 시뮬레이터 검증 후 최종 재빌드

Owner 지시로 351d08d1 그대로 양 OS 1.0.13(95) 재빌드. 출시 입력 파일 487개 일치. 앱 소스 변경 없음. ~/Downloads/LegendStudy_1.0.13_95/ 최상위 AAB·IPA·SHA256SUMS가 최종본. 직전 파일은 previous-before-simulator-20261223/ 보관.

- iPhone 17 Pro 시뮬레이터·Android LS_phone 에뮬레이터에서 임시 integration_test로 플랫폼별 32건 통과. 합성 내신 위젯·LAB 복귀·미등록·5/9등급·설정 저장/순서, 정정, PDF 버튼 상태 및 앱 저장소 코드의 운영 읽기 전용 v4 3,987행·자동 3,952개·180회·2015~26 확인. Android 테스트 분석 수집 OFF. Android 읽기 전용 가상 기기의 버전 충돌은 테스트 앱 재설치로 해소.
- 양쪽 최초 간격 테스트는 스크롤 후 위젯을 찾지 못해 실패. 별도 테스트에서 기본 화면 크기로 목록 위치를 조정해 입력·정정 각각 8곳 20dp 확인(플랫폼별 2건 통과). 다운로드·이력·채점·내신 일괄입력 로컬 69건 PASS. 실제 로그인·사용자 저장·오프라인·APP↔WEB 실기기 검증을 대체하지 않음.
- Android BUILT. AAB 서명 및 기존 인증서 일치, 패키지·버전 확인. SHA256 0579e7ad2864ae8c3ef558e63d92edd880c1d857bdc453bc5b64a3ab64fe2a9c.
- iOS BUILT. IPA codesign deep strict 및 번들·버전 확인. SHA256 71579c43a6426679ad15480e2a677f15ca193e7532151204e0197489df8473cd.
- 두 플랫폼 모두 TESTED 부분, UPLOADED·SUBMITTED·APPROVED·RELEASED 미진행. Gradle·AGP·Kotlin 및 flutter_tts 향후 호환 경고 있음. 실기기 확인과 별도 제출 승인 대기.
- Android AAB는 직전 파일과 SHA256 동일. jarsigner verified, 자체 서명 체인·타임스탬프 부재·JarInputStream manifest 등 경고 출력도 이전과 동일. iOS Apple Distribution 서명 확인.

### 12/23 Track C 준비 중 APP95 콘솔 관찰

2026-12-23 KST. 1.0.13(95) 로컬 최종 서명본 기준 351d08d1. 기존 내신 위젯·입력 간격, 2015~2026 자동채점 180회 및 최근 3개년 다운로드 유지. 제출 파일의 바이트 동일성은 미확인. Track C 기능이나 빌드를 추가하지 않았다.

- Android Google Play Console 게시 개요에서 프로덕션 1.0.13(95) 전체 출시 시작이 검토 중인 변경사항으로 표시됐다. UPLOADED · SUBMITTED · APPROVAL_PENDING. 최근 게시일 12/18. 95 승인·출시 미확인.
- iOS App Store Connect 배포 화면에서 1.0.13(95) 제출 준비 중, 1.0.12(94) 배포 준비됨을 확인했다. 당시 95 선택 빌드가 보이지 않았고 이후 탭이 닫혀 최신 업로드·제출 상태는 RELEASE_CONFIRMATION_PENDING. 95 승인·출시 미확인. 두 콘솔 모두 조회만 했다.
- 입시 LAB은 별도 1.0.14(96) 후보. 실기기 검증 및 제출 이력 재확인 전 버전 확정·빌드·업로드·제출 없음.

### 12/23 APP95 제출 활동과 출시 확인

2026-12-23 KST 재확인. 1.0.13(95) 로컬 최종 빌드 기준 351d08d1. 서명 파일과 스토어 제출본의 바이트 동일성은 RELEASE_CONFIRMATION_PENDING. 내신 위젯·입력 간격, 2015~2026 자동채점 180회 및 최근 3개년 PDF 포함. Track C는 별도 후보이며 이 빌드에 합치지 않았다.

- Android IMPLEMENTED · TESTED 부분 · BUILT · UPLOADED · SUBMITTED · APPROVED · RELEASED. [Play Console 제출 활동 16](https://play.google.com/console/u/6/developers/6807727077532562397/app/4972317086113621808/publishing/submission-activity/16/details)에서 프로덕션 1.0.13(95) 전체 출시 시작, 13:13 제출 및 13:40 출시됨 확인. 실기기 설치 확인은 별도다.
- iOS IMPLEMENTED · TESTED 부분 · BUILT · UPLOADED · SUBMITTED · APPROVAL_PENDING. [App Store Connect](https://appstoreconnect.apple.com/apps/6820826957/distribution/ios/version/inflight)에서 1.0.13(95) 심사 대기 중 확인. 95 승인·정식 출시 미확인, 직전 공개 1.0.12(94) 유지. 콘솔 조회만 수행했다.

## APP96 QA 20261223

[구현·검사 범위](app67-learning-integration-20261111.md#app96-m9-20261223) · 1.0.14(96) 후보 APP 0dfd31c3, WEB 1778b9f. 양 플랫폼 IMPLEMENTED, TESTED는 격리 범위만 해당한다. 이 소스의 서명 빌드·업로드·제출·승인·출시 이력 없음. APP95와 배포 설정은 유지한다. 신규 기능의 기본값은 OFF이며 release-hold 상태다.

다음은 기존 비공개 QA 설정에 더할 조합이다. QA 계정·운영 URL·개인 키를 명령이나 저장소에 넣지 않는다. APP95와 식별자가 겹치는 기기에는 설치하지 않는다. 아래 명령은 재현용이며 이번 회차에 정식 빌드는 실행하지 않았다.

```sh
./tool/flutterw run --dart-define-from-file="$APP96_QA_CONFIG" --dart-define=INTERNAL_LAB_ENABLED=true --dart-define=WRONG_NOTE_ENABLED=true --dart-define=MOCK_DECIMAL_SCORING=true --dart-define=APP96_QA=true --dart-define=APP96_GOALS=true --dart-define=APP96_M9=true
NEXT_PUBLIC_WRONG_NOTE_ENABLED=true NEXT_PUBLIC_APP96_QA=true NEXT_PUBLIC_APP96_GOALS=true NEXT_PUBLIC_APP96_M9=true corepack pnpm build
```

- APP96_QA는 개인화 화면, APP96_GOALS는 공유 목표, APP96_M9는 분류·연습을 제어한다. 목표와 M9에는 상위 QA 플래그가 함께 필요하다. WEB은 각각 NEXT_PUBLIC_ 접두사를 붙여 빌드 시 설정한다. WEB의 기존 공개 클라이언트 설정과 PDF Worker 복사 단계는 유지한다. 기존 오답노트·내신 기능의 승인 상태는 변경하지 않는다.
- 서버에서는 기존 Track C 접근 보호와 목표 허용 목록을 별도로 유지한다. M9에는 app96_private.qa 본인 허용, 정상 계정, 본인 시험, 설치한 후보 RPC와 활성 분류가 필요하다. 클라이언트 설정으로 이를 해제할 수 없다. 운영 설치와 허용 목록 변경은 이번 범위에 없다.
- 향후 출시 승인 범위별로 기존 APP96 로컬 출시 JSON에 위 dart-define 키를 같은 이름의 boolean으로 넣는다. 개인화 승인 시 APP96_QA=true, 목표 승인 시에만 APP96_GOALS=true, 연계 분석 별도 승인 전 APP96_M9=false를 사용한다. 기존 LAB·오답노트 설정과 필수 운영 설정을 보존한다. WEB은 위 빌드 줄의 대응 플래그에 같은 true/false를 지정하고 다시 빌드한다. 현재 서버는 QA만 허용하므로 일반 권한 계약, 실계정·기기 검증과 공개 승인 전 배포하지 않는다.
- 스토어는 기존 tool/store-release가 --dart-define-from-file을 생성하므로 개별 override를 넘기지 않는다. APP95 원본 설정과 분리한 APP96_STORE_CONFIG를 사용한다. 아래는 승인 이후의 절차이며 제출은 별도다.

```sh
./tool/store-release android --config "$APP96_STORE_CONFIG" --check
./tool/store-release ios --config "$APP96_STORE_CONFIG" --check
./tool/store-release android --config "$APP96_STORE_CONFIG"
./tool/store-release ios --config "$APP96_STORE_CONFIG"
```

### M9 맞춤 세트 검증 20261223

1.0.14(96) 후보 [APP·Backend f7312bf9](https://github.com/LC3808/legendstudy-app/commit/f7312bf952ff4c787a36951daad83b6ae0a7e3d0) 및 [WEB 47dce6f](https://github.com/LC3808/legendstudy-lab/commit/47dce6f0fa66e181b4e57417daded206ce928605)로 진행했다. 위 플래그와 [접근 보호·설치 순서·실행 근거](app67-learning-integration-20261111.md#m9-맞춤-세트-20261223)를 함께 적용한다. QA 서버의 M9_QA_PDF_ORIGIN은 비공개 HTTPS 호스트 한 곳에만 설정한다. 동일 출처·인증·자료 권한·활성 분류·QA RPC가 모두 필요하다. 운영 환경에는 추가하지 않았다. 실제 QA 호스트 접근과 모바일 실기기, 실계정은 미검증이다. 양 플랫폼 IMPLEMENTED, TESTED는 격리 범위다. 서명 빌드부터 스토어 제출까지 보류한다.

### M9 확대 검증 20261223

1.0.14(96) 후보 [APP·Backend 2f0e28d9](https://github.com/LC3808/legendstudy-app/commit/2f0e28d924417b2977378fffdcb2375a58069793) 및 [WEB 2ef95e9](https://github.com/LC3808/legendstudy-lab/commit/2ef95e9f34d1718523cedbc853837c8dad4f4012). [M9.3 설치 순서와 검증](app67-learning-integration-20261111.md#m9-확대-20261223)을 따른다. 양 플랫폼 IMPLEMENTED, TESTED는 격리 범위다. APP95 및 기존 플래그 유지. 실계정 HOLD, 실기기 및 비공개 QA 호스트 NOT_TESTED. 운영 설치·WEB 공개 DEPLOYMENT_PENDING. 서명 빌드·업로드·제출은 진행하지 않았다.

### M9 연습 검증 20261224

APP96 1.0.14(96) 후보 [APP·Backend bed8e2bb](https://github.com/LC3808/legendstudy-app/commit/bed8e2bbe368d20726e53504f5efdf20362aa1ff) 및 [WEB 370da7f](https://github.com/LC3808/legendstudy-lab/commit/370da7fd145ba0cf9fadab76dfe267d01724c64c). [M9.4 격리 검증과 설치 순서](app67-learning-integration-20261111.md#m9-연습-20261224) 참조. Android·iOS 공통 구현 IMPLEMENTED, TESTED는 Flutter 및 격리 환경에 한정한다. 실기기와 비공개 QA 호스트 NOT_TESTED, 실계정 HOLD. 이 변경의 서명 빌드·업로드·제출·승인·출시 이력 없음. 운영 설치·WEB 공개 DEPLOYMENT_PENDING. APP95 상태와 배포 설정은 그대로다.

## APP96 출시 준비 20261224

**PARTIAL · 비공개 후보 1.0.14(96) · m9-20261223.4**. [APP·Backend 83735d29](https://github.com/LC3808/legendstudy-app/commit/83735d296958700d1dee79f4abbb6df268a622ef) 및 [WEB 815ff24](https://github.com/LC3808/legendstudy-lab/commit/815ff24529a9b9f3f51fd1a5b46f04e13bf51765)는 각각 codex/app96-personalized에서 bed8e2bb와 370da7f의 후손이다. 제품 main 병합 없음. b09db0f9 기준 [Claude 원문](app96-final-review-claude-20261224.md) PR #18은 Wiki 5파일만 확인하고 a2a5eb66으로 병합했다. #16 [구조](app96-structure-review-claude-20261223.md)와 #17 [제품](app96-product-review-claude-20261223.md)은 main에 동일 blob이 있어 병합 없이 닫았다. [수정·계측·화면](app67-learning-integration-20261111.md#app96-최종-검증-20261224)과 [정시 연결](internal-lab-phase0-20261212.md#경희대-정시-조회-20261224)을 함께 본다.

Android와 iOS는 IMPLEMENTED, TESTED 부분. iOS 분리 QA Profile만 실행했다. 양쪽 정식 BUILT·UPLOADED·SUBMITTED·APPROVED·RELEASED 미진행. WEB은 컴포넌트 검증 부분, 정식 빌드·배포 미진행. 12/24 스토어 전용 API 연결 없음. App Store Connect와 Play Console 브라우저에서 대상 버전 목록을 읽지 못해 96 중복 여부는 두 곳 모두 NOT_TESTED. 번호 유지. [APP95 351d08d1](#1223-app95-제출-활동과-출시-확인)의 12/23 마지막 확인은 Android RELEASED, iOS APPROVAL_PENDING. iOS 최신 심사 변경 여부는 RELEASE_CONFIRMATION_PENDING.

### 실행 설정과 복구

아래가 앞선 12/23 예시를 대체한다. APP96_QA는 개인화·분석 화면 진입 조건이고 APP96_GOALS는 내신·공부시간 목표, APP96_M9는 로그인한 성적 결과에서 연계 분석·연습을 켠다. GOALS와 M9는 상위 QA 조건이 필요하다. INTERNAL_LAB_ENABLED는 내신, WRONG_NOTE_ENABLED는 오답노트, MOCK_DECIMAL_SCORING은 소수점 채점이다. WEB에는 세 APP96 플래그와 오답노트에 NEXT_PUBLIC_ 접두사가 붙고 내신·소수점은 APP의 두 define을 읽지 않는다.

| 환경 | 클라이언트 | 서버 조건 |
|---|---|---|
| APP95 호환 | 기존 95 배포 설정 유지. 세 APP96 값 생략 또는 false | 기존 RPC·데이터·로그인과 자료 권한 유지. 강제 업데이트 없음 |
| 비공개 QA | 아래 6개 APP 값 true, WEB 4개 true, private-qa | 격리 또는 승인된 설치 후 계정 정상·본인 소유·허용 목록과 활성 분류 확인. Track C의 별도 계정 보호도 필요 |
| 일반 출시 후보 | 동일 기능 true, 별도 스토어 구성 및 WEB release, Preview 값 제거 | **HOLD**. 현재 서버는 QA 전용이다. Owner 승인된 일반 사용자 정책과 관련 자료 권한, related_allowed 및 Track C 게이트 전환 검증 전에는 출하 금지. 허용 계정·일반 계정·타인 데이터·비로그인 검사가 각각 필요 |

```sh
# QA 전용 앱 ID가 검증된 작업본에서만 실행
./tool/flutterw run --dart-define-from-file="$APP96_QA_CONFIG" --dart-define=APP96_QA=true --dart-define=APP96_M9=true --dart-define=APP96_GOALS=true --dart-define=WRONG_NOTE_ENABLED=true --dart-define=INTERNAL_LAB_ENABLED=true --dart-define=MOCK_DECIMAL_SCORING=true

# 스토어 설정 점검
./tool/store-release android --app96 --config "$APP96_STORE_CONFIG" --check
./tool/store-release ios --app96 --config "$APP96_STORE_CONFIG" --check

# 운영·기기·실계정 검증, 번호·서명 확인과 출시 소스 확정 이후에만 실행
./tool/store-release android --app96 --config "$APP96_STORE_CONFIG"
./tool/store-release ios --app96 --config "$APP96_STORE_CONFIG"
```

APP96_STORE_CONFIG는 기존 production 공개 클라이언트·로그인 설정을 별도 보존한다. [최신 필수 플래그](#app96-track-d4-20261224)에 맞춰 APP96_ADMISSIONS까지 JSON boolean true로 둔다. 기존 소수점·결제 등 릴리스 기본값 유지. store-release는 선택 누락·부분 플래그 빌드를 거부한다. --check만으로 서버 이용 가능 여부나 최종 서명이 확인되지는 않는다. 최종 AAB·IPA와 WEB 산출물은 동일 소스·설정·서명·SHA256SUMS를 다시 대조한다.

```sh
# WEB 공통. 공개 가능한 기존 publishable key와 로그인 제공자 목록만 로컬 환경에서 공급
export NEXT_PUBLIC_APP96_QA=true NEXT_PUBLIC_APP96_GOALS=true NEXT_PUBLIC_APP96_M9=true NEXT_PUBLIC_APP96_ADMISSIONS=true NEXT_PUBLIC_WRONG_NOTE_ENABLED=true
export NEXT_PUBLIC_SUPABASE_URL=https://stlhijzpjfgwwdgunlsd.supabase.co
export NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY="$LAB_PUBLISHABLE_KEY"
export NEXT_PUBLIC_SUPABASE_AUTH_PROVIDERS="$LAB_AUTH_PROVIDERS"
unset NEXT_PUBLIC_AUTH_PREVIEW_ORIGIN NEXT_PUBLIC_AUTH_PREVIEW_SUPABASE_URL NEXT_PUBLIC_LOCAL_QA_ENABLED
# 비공개 QA 빌드
export NEXT_PUBLIC_APP96_PRIVATE_ORIGIN=https://app96-qa.legendstudy.com
export M9_QA_PDF_ORIGIN="$NEXT_PUBLIC_APP96_PRIVATE_ORIGIN"
APP96_BUILD_MODE=private-qa corepack pnpm run build:app96
# 일반 출시 승인과 권한 전환 확인 후 별도 깨끗한 환경에서 공통 설정을 적용하고 실행
unset NEXT_PUBLIC_APP96_PRIVATE_ORIGIN M9_QA_PDF_ORIGIN
APP96_BUILD_MODE=release corepack pnpm run build:app96
```

app96-qa.legendstudy.com은 **후보 주소**다. DNS·인증 리디렉션·접근 제어·배포는 미적용이다. 기존 pages.dev Preview는 운영 프로젝트를 계속 거부한다. 전용 빌드는 공개 도메인에서 인증이 닫힌다. 승인 후 전용 HTTPS 호스트 전체를 인증된 QA 사용자에게만 허용하고 정적 WEB과 같은 출처의 /api/materials/exam-paper만 연결한다. Functions 런타임에도 M9_QA_PDF_ORIGIN 동일값, MATH_SUPABASE_URL과 MATH_SUPABASE_PUBLISHABLE_KEY에 위 프로젝트 URL과 공개 키를 넣는다. 서버가 요청 Origin·Bearer·auth 사용자·app96_m9_pdf_allowed·활성 자료·resolver 대상을 검사하고 뷰어가 SHA256 대조 후 연다. 캐시 재사용 때도 권한을 재확인한다. wildcard·서비스 키·비로그인·일반 Preview 확대 없음. Worker 운영 활성화 없음.

비활성화는 전용 호스트 차단과 PDF 원점 제거, 기존 WEB 산출물 복원, 호환 클라이언트 설정으로 재빌드한다. 설치 후 필요시 아래 04를 별도 승인 범위에서만 실행한다. 이미 배포된 앱의 빌드 플래그는 원격 스위치가 아니다. 서버 차단을 유지하며 원인과 보존 상태를 확인한 뒤 검증된 권한만 복구한다.

### 운영 설치 후보와 남은 절차

- 12/24 운영 메타데이터 조회 한정. Track A 오답 목록·상태와 v4 채점 자료·혼합 및 소수점 채점, B 자료 권한 테이블·resource_download_policy_v2, C 보호 RPC 8개와 분석 OFF를 확인했다. internal_admissions_analyze, app96_private, app96 신규 RPC 및 이번 Track C 추가 검토 테이블은 없었다. 기존 설치본 재실행 없음. 실제 설치 직전 사전 검사 및 설치 후 APP95 회귀는 NOT_TESTED.
- Git 밖 LegendStudy_Private/TrackC_20261223/Additional_candidates/app96_final_20261224에 SQL 16파일. [생성기](https://github.com/LC3808/legendstudy-app/blob/83735d296958700d1dee79f4abbb6df268a622ef/tool/track_c/final96.py)는 기존 app96_integrated 매니페스트 4689a63d…와 M9_20261223/m9-20261223.4 원본 02 SHA256 `2e5f0fab4d3c1ed145af03bfb824824b3326d1f6aef4ff07e7e65cd080b751dd`를 고정한다. 두 원본은 보존했다. 최종 SHA256SUMS 자체 `29614254c6899113e2688b3ff04609f9b5d4894efe506fd48b50d886708ae72d`, 02_install.sql `5b5efac947e84d1f2b188a29d6c71cafe42639e31b3476837e0ff584d9f9e89b`. 16개 대조 및 4개 진입점의 포함 경로·단일 트랜잭션 경계 확인. 격리 검증은 변경분 한정이다.
- **운영 승인 후에만** 해당 폴더에서 매니페스트 해시와 `shasum -a 256 -c SHA256SUMS`를 확인한다. 승인된 대상에 새 세션으로 `psql -X -v ON_ERROR_STOP=1 -f 파일명`을 쓴다. ① 01_preflight.sql은 충돌·권한·선행 계약과 현재 기록을 확인하고 rollback한다. ② 02_install.sql은 사전 검사를 반복해 한 repeatable read 트랜잭션에서 통합 입시 조회와 목표 계약, M9.4 최초 설치 및 사후 보존 검사를 수행한다. M9.1~3 또는 기존 02를 따로 실행하지 않는다. ③ 03_postflight.sql은 QA 허용 목록이 빈 상태에서 실행한다. 실패·중복·권한 부족 시 진입을 중단하고 기존 행을 수정하지 않는다. ④ 04_withdraw.sql은 비상 철회 전용이다. M9 실행을 회수하고 태그를 끄며 일치하는 201개 이력을 비활성화하고 목표 실행권을 회수한다. 사용자 기록과 탈퇴 트리거 유지. 재설치로 복구하지 않는다.
- [보존 검사](https://github.com/LC3808/legendstudy-app/blob/83735d296958700d1dee79f4abbb6df268a622ef/tool/track_c/preserve96.sql)는 설치 직전 같은 스냅샷에서 계정·탈퇴, 성적·모의고사·오답, 공부시간, 논술·첨삭권·결제, 홈 revision, 대학·관심·목표·일정·기존 입결과 자료 권한을 집계하고 기존 함수·테이블 접근권과 RLS를 대조한다. 과거 운영 행 수를 기준으로 쓰지 않는다. 격리 사본의 누락 테이블은 모형으로 보완했고 변경 감지와 비허용 접근 차단을 확인했다. 실제 운영 권한·부하·전체 설치는 미검증이다.
- 실계정 HOLD 해제 후 분리된 두 계정으로 본인 동기화, 타인·비허용·비로그인 거부를 확인한다. 내신 입력→강약점·시뮬레이터→목표, 모의고사→오답→실제 PDF→채점·해설→재개→분석 갱신, 저장 논술 평가→재작성, 입시 목표→공식 전형·입결·준비·일정, 홈·과목 분석→공부시간 목표·학습→갱신을 양방향으로 검증한다. 새 유료 호출 없이 QA 생성분만 정리한다. APP95 로그인·성적·채점·오답·공부·논술·결제·자료와 95→96 설정 보존 검증을 남긴다. 실계정·운영 설치·비공개 배포·일반 공개·스토어 제출은 각각 해당 승인까지 보류한다.

## APP96 Track D 20261224

**PARTIAL · IMPLEMENTED · 격리 TESTED · DEPLOYMENT_PENDING**. APP96 1.0.14(96)·M9 m9-20261223.4 유지. [APP·Backend c8688023](https://github.com/LC3808/legendstudy-app/commit/c8688023a36cab23818b3d3b1acad2a9ff976b15) 및 [WEB ef4f70d](https://github.com/LC3808/legendstudy-lab/commit/ef4f70d530c88fe7ddc3f864118627ec8814f456)는 기존 [출시 준비 후보](#app96-출시-준비-20261224)를 보존한 별도 개발 브랜치 `codex/app96-admissions-d`다. [산식·시험 근거](internal-lab-phase0-20261212.md#track-d-대학별-환산-20261224). 12/24 APP95 스토어 등록은 Owner 보고이며 플랫폼별 신규 확인을 수행하지 않았다. 기존 증거와 95 심사 이력은 보존한다.

**격리 QA 설정**. 기존 비공개 APP96 명령과 동일한 QA 전용 앱 ID·로컬 설정에서만 아래 값을 추가한다. 기존 APP95와 기존 일반 환경에서 신규 값은 생략 또는 false. 일반 출시 플래그 전환은 승인 대기다.

```sh
./tool/flutterw run --dart-define-from-file="$APP96_QA_CONFIG" --dart-define=APP96_QA=true --dart-define=APP96_M9=true --dart-define=APP96_GOALS=true --dart-define=WRONG_NOTE_ENABLED=true --dart-define=INTERNAL_LAB_ENABLED=true --dart-define=MOCK_DECIMAL_SCORING=true --dart-define=APP96_ADMISSIONS=true
# 위 기존 WEB 비공개 환경의 공통값과 QA origin 설정을 그대로 사용
NEXT_PUBLIC_APP96_ADMISSIONS=true APP96_BUILD_MODE=private-qa corepack pnpm run build:app96
```

클라이언트에서 APP96_QA와 APP96_ADMISSIONS가 모두 true인 경우에만 진입한다. WEB은 NEXT_PUBLIC_ 접두사 적용. 서버의 기존 QA 허용 목록·계정 보호와 별개다. 비공개 호스트 배포, M9 PDF 출처·이용권한 변경, 일반 빌드 및 스토어 제출은 하지 않았다.

**이후 Owner 승인 시** 현재 상태 사전 검사 → A·B·C 선행 계약 확인 → 아직 설치하지 않은 기존 app96_final_20261224 한 번(정시 53경로와 M9.4 최초 설치 포함, SHA256SUMS `29614254c6899113e2688b3ff04609f9b5d4894efe506fd48b50d886708ae72d`) → 기존 사후 검사 → [Track D 추가 패키지](https://github.com/LC3808/legendstudy-app/blob/c8688023/tool/track_d/build.py) 순이다. 설치된 단계는 재실행하지 않는다. 이전 M9.1~3 또는 M9.4 중복 실행 금지.

- D 비공개 경로 `~/LegendStudy_Private/TrackD_20261224/app96_d`. SHA256SUMS 자체 `9c9377d217a7b0e56ad8e71205f59e176e582238b7abc4a15cacd1825f6d7b41`, 02_install.sql `33a7f382faa69835bc7de2cc08b4ba32a575abf1dc5494c75ef78b6c0f41c9c1`. 4파일 무결성 확인. Git의 .in은 원문 표가 빠진 템플릿이며 실행 대상에서 제외한다.
- 승인 후 매니페스트 자체 대조 및 `shasum -a 256 -c SHA256SUMS` 확인. QA 추가 전 승인된 대상에서 `psql -X -v ON_ERROR_STOP=1 -f 파일명`으로 01_preflight.sql → 02_install.sql(트랜잭션에서 선행 검사와 사후 검사 포함) → 03_postflight.sql 순서. 충돌·권한 이상 시 중단. 기존 보호와 APP95 사용자 기록 보존을 대조한다. 문제 시 진입 플래그를 끄고 04_withdraw.sql로 두 진입 함수의 실행 권한만 철회한다. 테이블·기록 삭제 없음.
- 이후 비공개 WEB 배포 승인, 실계정 HOLD 해제와 두 QA 계정 격리·교차 검증, Android·iPhone 확인, GA 수신 확인, QA 생성분만 정리. 일반 권한 전환과 최종 소스 확정, 서명·웹 공개·스토어 제출은 각각 해당 승인과 검증 후에 진행한다. 기존 v5·Track A/B/C·오답·논술·결제·홈·related_allowed 유지. Worker 신규 활성화, v6, 학교별 기출 및 AI 공개, 예측은 보류한다.

## APP96 Track D2 20261224

**PARTIAL · IMPLEMENTED · 격리 TESTED · DEPLOYMENT_PENDING**. [APP·Backend 1fe5a11f](https://github.com/LC3808/legendstudy-app/commit/1fe5a11f686088e46becaf2de5838c6e2bf2cd12) · [WEB 594f799](https://github.com/LC3808/legendstudy-lab/commit/594f7990a090fd1bc1be6f196d71697a54e46d4f) · [필수 대학·기능·검증 현황](internal-lab-phase0-20261212.md#track-d2-필수-대학-20261224). 기존 D QA 플래그를 그대로 사용한다. APP95와 M9.4를 보존하며 실계정·운영 DB·일반 WEB·스토어·Worker는 HOLD, 예측은 OFF다.

1. 별도 승인 후 당시 운영 현황과 사용자 기록을 확인한다. 위 A·B·C → APP96 통합 및 M9.4 → D1의 **미설치 의존성만** 적용한다. D1 89규칙 및 Track C 비공개 조회 테이블과 목표·계정 계약이 필요하다. 기존 설치본은 재실행하지 않는다.
2. Git 밖 `~/LegendStudy_Private/TrackD_20261224/app96_d2`의 목록 자체 SHA256은 `7aca313848a93841f3cf27cfa37418917e1f74cf5319e2dab4cf4006c8f19055`이다. `shasum -a 256 -c SHA256SUMS`와 01 사전 검사 후 02 단일 트랜잭션을 사용한다. [생성기](https://github.com/LC3808/legendstudy-app/blob/1fe5a11f686088e46becaf2de5838c6e2bf2cd12/tool/track_d/expand.py)는 신규 791개와 경희대 3개 개정분을 D1 위에 조회용으로 결합한다. 기존 원문과 입결 데이터를 재반입하지 않는다.
3. 03 권한·개수 및 기존 보존 검사 후 실제 QA 승인 범위를 다시 확인한다. APP·WEB은 기존 admissions_score와 추가 admissions_progress를 호출하며 QA 명단·본인·계정 허용 조건을 모두 유지한다. 기록 저장은 목표 연결에 동의한 경우에 한한다.
4. 04는 신규 RPC 권한을 철회하고 D1 조회로 복구한다. 기존 이력·원본 및 삭제 처리는 유지한다. 격리 복제본에서 중복 설치 사전 차단, 880→89개 조회 복구와 신규 권한 차단을 확인했다. 이후 추가한 캠퍼스 확인은 [별도 검사](https://github.com/LC3808/legendstudy-app/blob/1fe5a11f686088e46becaf2de5838c6e2bf2cd12/tool/track_d/campus_cases.sql)에서 연세대 미래 목표에 서울 규칙을 차단하고 목표 변경 시 연결 정리를 확인했다.

```text
fa792d71a65867c8722d6e2e9234371171df61c0a412a669a01ead72adb30617  01_preflight.sql
306144077f4f6235386cfafd1b3c83cc3e94c59dd2efd878ec508dbc70b918f8  02_install.sql
de9dd2177e131cec015e7acaa1940491319949f67ad5d394c924d1cbab36ff12  03_postflight.sql
ed1b50351a7e8c85de21a8d713559d7a8c8e3c4d1b1d05f6632b823def00c1ab  04_withdraw.sql
```

## APP96 Track D3 20261224

2026-12-24 KST · 1.0.14(96) · m9-20261223.4 · [구현 범위·후보 소스·격리 화면](internal-lab-phase0-20261212.md#track-d3-필수-대학-20261224). APP·Backend 12133f78 / WEB bf549ab, codex/app96-admissions-d. IMPLEMENTED, 변경 범위 격리 TESTED, 운영 DEPLOYMENT_PENDING, 실계정 HOLD. 신규 서명·업로드·제출·일반 공개 없음. APP95와 기존 APP96·M9·A/B/C·내신 v5·논술·결제·홈 계약 유지. 예측·Worker·학교별 기출 및 AI 공개 OFF.

1. 승인 이후 운영 실상과 기존 기록·권한을 먼저 대조한다. 충돌 시 중단한다. [APP96 통합](#app96-출시-준비-20261224) → [D1](#app96-track-d-20261224) → [D2](#app96-track-d2-20261224) → D3 순이다. 이미 적용된 설치본은 건너뛴다. 이전 M9·입결 원자료 재반입이나 대학 활성화는 포함하지 않는다. D2 SHA256SUMS `7aca313848a93841f3cf27cfa37418917e1f74cf5319e2dab4cf4006c8f19055` 및 02 `306144077f4f6235386cfafd1b3c83cc3e94c59dd2efd878ec508dbc70b918f8` 일치.
2. [생성기](https://github.com/LC3808/legendstudy-app/blob/12133f78c8acc2a7cc002021ab8a4d42169a74d3/tool/track_d/d3.py)와 [SQL](https://github.com/LC3808/legendstudy-app/tree/12133f78c8acc2a7cc002021ab8a4d42169a74d3/supabase/candidates/app96_d3). Git 외부 TrackD_20261224/app96_d3. SHA256SUMS 파일 SHA256 `8270b7c800dc62e14561af8ef844b78e2a2a2edff32c37afdebfc3bca83a8a42`. 파일 검사 후 01 선행 계약·권한·충돌 → 02 단일 트랜잭션 및 재검사 → 03 개수·권한과 보존 대조. 04는 철회 시에만 사용한다.

```text
9a4f900fecb6189ff52756c13dae7e2b0c38a9aac9ac3e0d5edb5af6fdebbcb2  01_preflight.sql
fdb462127fdc5b949c978b07246e330545c584e8162d62aa7afa8d16fdc49974  02_install.sql
c70028e229d64ea4a727fe591c5addd3275a512560a2ab5d69aacca92b7754da  03_postflight.sql
373cd26225ebbf0605107ba32c977d595f945cf26c8051e8e139bc4d8e10407d  04_withdraw.sql
```

3. PG17 로컬 소켓과 합성 기존 계약으로 전체 설치 순서를 한 차례 통과했다. 최초 합성 환경의 service_role 누락은 격리 역할을 보완했다. 제주대 자동 계산 보호 추가 후에는 동일한 선행 상태를 복원해 최종 D3 단계만 다시 확인했다. M9 17,081문항·방향 포함 401,828관계, Track C 검토 48,401행, D2 880개, 입결 이력 201행, 합성 계정 2개와 홈·결제 각 1행 보존. 중복 설치 차단, anon 차단 및 인증 사용자 QA·소유권 검사. APP96_QA와 APP96_ADMISSIONS 및 WEB의 NEXT_PUBLIC_ 대응 설정은 화면 진입 조건이다. 서버 허용 목록을 대체하지 않는다.
4. 격리 복제본에서 04로 D3 호출 차단과 D2 880개 조회 복구를 확인했다. D3 규칙·목표·기존 기록 보존. 별도 이력 복제본에서는 보충값 1건·파생 이력 3건 보존과 D2 최신값 분리, 이후 합성 QA 삭제 정리를 확인했다. 후속 버전이 있으면 역순으로 철회한다. 파괴적 원복 금지.
5. [서울여대](https://admission.swu.ac.kr/bbs/board.php?bo_table=notice&sfl=wr_subject%7C%7Cwr_content&stx=2027&wr_id=29265)와 [한국항공대](https://ibhak.kau.ac.kr/admission/html/guide/noticeView.asp?p_board_idx=6125) 모집 근거와 운영 메타데이터를 읽기 전용으로 확인했다. 각각 기존 swu `eba1d65c-5bb6-5454-afd4-82a18c57262a`, kau `881976e7-8e3d-53e3-8bd8-4ebe5d3a0445` 비활성이다. 두 행의 생성·변경일은 2026-10-21로 같고 논술 11·15건은 모두 비활성이다. 조회한 캠퍼스·입시 정보·모집단위·목표·관심·일정·지원·규칙 연결은 0건이다. 과거 비활성 사유는 확정할 수 없다. 별도 승인용 [기존 활성화 후보](https://github.com/LC3808/legendstudy-app/blob/12133f78c8acc2a7cc002021ab8a4d42169a74d3/supabase/candidates/track_c/activation_pending.sql)와 [검사](https://github.com/LC3808/legendstudy-app/blob/12133f78c8acc2a7cc002021ab8a4d42169a74d3/supabase/candidates/app96_d3/verify_activation.sql)로 격리 환경에서만 두 행의 false→true 전후를 대조했다. 운영 적용 전 검색·온보딩·논술 범위를 재확인한다.

## APP96 Track D4 20261224

**PARTIAL · DEPLOYMENT_PENDING · APPROVAL_PENDING**. APP96 1.0.14(96) · m9-20261223.4. [실행 화면과 자체 평가](internal-lab-phase0-20261212.md#track-d4-필수-대학-20261224). 제품은 후보 브랜치에만 있다. APP·Backend `3fad38539429092dc4ce1edb26b9a545b63082cf` 및 WEB `f0092e13d2c047913fcd52dd3f115fc729358900`. 운영 및 앱스토어 상태를 변경하지 않았다.

### 설치 순서와 보존 결과

1. 별도 승인 후 현행 사전 검사와 사용자·권한 보존 기준을 다시 잡는다. Track A 자동채점·오답, B 자료 권한, C QA 보호 RPC와 내신 v5를 먼저 대조한다. [통합 설치](#app96-출시-준비-20261224)에 포함된 M9.4 최초 설치·C 조회 연결분을 중복 실행하지 않는다. 기존 설치 여부는 운영 계약으로 판정한다.
2. 미설치 항목만 APP96 통합 → [D1](#app96-track-d-20261224) → [D2](#app96-track-d2-20261224) → [D3](#app96-track-d3-20261224) → [D4](https://github.com/LC3808/legendstudy-app/tree/3fad38539429092dc4ce1edb26b9a545b63082cf/supabase/candidates/app96_d4) 순서다. 패키지별 SHA256SUMS와 01 사전 검사 → 02 원자적 설치 → 03 사후 검사를 확인한다. 실패하면 중단한다. 04는 별도 철회용이다. [생성기](https://github.com/LC3808/legendstudy-app/blob/3fad38539429092dc4ce1edb26b9a545b63082cf/tool/track_d/d4.py)는 D3 매니페스트 및 설치 SQL 해시를 고정하며 원자료와 설치본은 Git 밖이다.
3. `~/LegendStudy_Private/TrackD_20261224/app96_d4/SHA256SUMS` 해시는 `215d96e6062946855c526d44406d8bc41b0002402c872447e214a5e7ac58f3be`다. 아래 마지막 두 파일은 별도 승인 항목이며 통합 실행에 포함하지 않는다.

```text
9e92f3276e41106b06e1a8e615b6fb36a91565ab5ab62f82a1e54a190196db9f  01_preflight.sql
14ecb09b8a49ba913c75ef6c0356cbcd8e13e7f463dbc7ed7b57c7a178e0f699  02_install.sql
d6dd149eec4db16d9fe60fc5e18763234a9e7c88f285a6fc4cdef2c922698c82  03_postflight.sql
95954dde2607c861549244ed9691346bfef9f57566004e9baa564174db08f49a  04_withdraw.sql
722fa0216d73bbb2ef66200299ece1d1d3b055eb1d7d5fd85ce0cd61e3e464ac  optional_verify.sql
7a11ecdfeada2318059f2a442b25dc0dfab4babcfcecdad68087361bc056f7cf  optional_activate.sql
```

4. PG17 소켓 전용 합성 환경에서 설치 순서와 중복 설치 거부를 확인했다. D4 변경 후 같은 D3 선행 상태에서 최종본만 적용했다. M9 17,081개·양방향 401,828개, C 48,401행, D2 880개, D3 951개, 입결 이력 201행, 합성 사용자 2명과 홈·결제 표본 각 1건 보존. APP95의 기존 API 일부는 합성 계약으로 검증했다. 로그인·열람·논술·결제 등 실제 운영 회귀는 NOT_TESTED다. 실제 데이터에 고정 집계 수치를 요구하지 않는다.
5. 04는 새 접근을 닫고 D3로 복귀한다. 합성 복제본에서 1,110→951개 조회, D4 내부 호출 차단·D3 허용, 목표 2건·공통 동의 2건·이력 3건·신규 규칙 207개 보존과 진주교대 703점 복귀를 확인했다. 탈퇴 트리거는 별도 롤백 트랜잭션으로 검증했다. 철회는 사용자 기록 삭제나 스키마 제거를 하지 않는다.
6. 선택 설치는 별도 복제본에서 `optional_verify.sql` → `optional_activate.sql` → `optional_verify.sql`로 확인했다. 서울여대 `eba1d65c-5bb6-5454-afd4-82a18c57262a`·한국항공대 `881976e7-8e3d-53e3-8bd8-4ebe5d3a0445`의 검색·상세·목표가 차단에서 허용으로 바뀌고 기존 비활성 논술 자료 11·15건은 유지됐다. 기존 공용 대학 목록에도 두 학교가 보이는 영향이 있어 승인 전 운영은 그대로 둔다. 2028 최저 1·3개만 후보이고 환산 총점·자격·실제 입결 연결은 미확보다. 임의 단위의 미공개 응답만 검증했다.

### 클라이언트와 서버 권한 분리

- APP95 호환은 신규 APP96 키를 끈다. APP96 후보는 기존 QA 전용 앱 ID와 [기존 설정](#app96-track-d-20261224)을 유지한다. APP96_QA, APP96_GOALS, APP96_M9, APP96_ADMISSIONS, INTERNAL_LAB_ENABLED, WRONG_NOTE_ENABLED를 true로 확인한다. MOCK_DECIMAL_SCORING은 기존 릴리스 도구가 유지한다. WEB은 기존 공통 설정에 NEXT_PUBLIC_APP96_ADMISSIONS=true를 추가한다. [APP 검사](https://github.com/LC3808/legendstudy-app/blob/3fad38539429092dc4ce1edb26b9a545b63082cf/tool/store-release)와 [WEB 검사](https://github.com/LC3808/legendstudy-lab/blob/f0092e13d2c047913fcd52dd3f115fc729358900/scripts/check-app96.mjs)에 누락 방지를 추가했다. 합성 설정 APP 6건·WEB 2개 모드 확인. 서명 빌드·배포는 하지 않았다.
- 아래는 기존 플랫폼 공통 설정을 준비한 뒤 쓰는 설정 검사 및 WEB 빌드 명령이다. 제품 QA 플래그는 클라이언트 노출 조건이다. 서버는 QA 허용 목록과 계정 잠금·소유권·자료 권한을 별도로 검사한다.

```sh
./tool/store-release android --app96 --config "$APP96_STORE_CONFIG" --check
./tool/store-release ios --app96 --config "$APP96_STORE_CONFIG" --check

export NEXT_PUBLIC_APP96_QA=true NEXT_PUBLIC_APP96_GOALS=true NEXT_PUBLIC_APP96_M9=true
export NEXT_PUBLIC_APP96_ADMISSIONS=true NEXT_PUBLIC_WRONG_NOTE_ENABLED=true
export NEXT_PUBLIC_APP96_PRIVATE_ORIGIN=https://app96-qa.legendstudy.com
export M9_QA_PDF_ORIGIN="$NEXT_PUBLIC_APP96_PRIVATE_ORIGIN"
APP96_BUILD_MODE=private-qa corepack pnpm run build:app96

# 일반 공개 승인 및 서버 권한 전환 검증 이후의 별도 환경
unset NEXT_PUBLIC_APP96_PRIVATE_ORIGIN M9_QA_PDF_ORIGIN
APP96_BUILD_MODE=release corepack pnpm run build:app96
```

- 일반 사용자는 QA 명부에 일괄 추가하지 않는다. 일반 전환 전에는 계정별 서비스 허용 정책, 기존 QA 소유권·삭제 연쇄, related_allowed와 PDF 자료 권한을 분리하고 QA·일반·잠금·비로그인·타인 경계 검사가 필요하다. 현재 설치본은 QA 전용이다. [격리 전환 후보 검증](https://github.com/LC3808/legendstudy-app/blob/3fad38539429092dc4ce1edb26b9a545b63082cf/tool/track_d/d4_release_cases.sql)은 일반 서비스 대상을 별도 테이블에 두고 기존 QA 명부를 유지한다. 미지정 사용자 거부, 지정 후 학습 목표·내신·입시 조회와 목표 저장, 타인 기록 거부, 잠금·PDF 제한·탈퇴를 합성 2계정으로 확인하고 트랜잭션을 철회했다. 테스트 테이블이 남지 않았음을 확인했다. C의 나머지 6개 RPC는 대역이므로 전환을 검증하지 않았다. 운영 전환 SQL과 실제 대상 정책은 미확정이다. 실패하면 비공개 호스트 차단·QA 정책 유지·호환 빌드로 복귀한다.
- 독립 리뷰, 운영 승인과 사전·사후 검사, 기존 APP95 실제 호환, 비공개 WEB 배포 및 실계정 HOLD 해제 후 두 계정 교차 검증, Android·iPhone 실제 PDF·저사양·GA 검증, 승인된 공개 권한 전환과 최종 서명·해시·공개·제출을 각각 구분한다. 이번 작업에서 위 운영 절차를 수행하지 않았다.

## APP96 Track D5 20261224

**PARTIAL · DEPLOYMENT_PENDING · APPROVAL_PENDING**. 2026-12-24 KST 기준 APP96 1.0.14(96), m9-20261223.4, d-20261224.5. [APP·Backend e19c315d731c3379f2c7e85e15a11b6afbeb0d82](https://github.com/LC3808/legendstudy-app/tree/e19c315d731c3379f2c7e85e15a11b6afbeb0d82) · [WEB fbe01959862d22a31a322184d65b0832f50a6193](https://github.com/LC3808/legendstudy-lab/tree/fbe01959862d22a31a322184d65b0832f50a6193) · [실행 증거와 잔여 범위](internal-lab-phase0-20261212.md#track-d5-필수-대학-20261224). 두 제품 모두 codex/app96-admissions-d에만 푸시했다. 기존 APP95와 운영 상태에는 변경이 없다.

1. 운영 반영은 별도 승인 후 [D4 순서와 출시 설정](#app96-track-d4-20261224)을 따른다. Track A·B·C 및 내신 v5·앱 원장과 탈퇴·권한을 대조한다. APP96 통합과 M9.4, D1~4는 미설치분만 선행한다. D4의 선택적 공개 전환은 실행하지 않는다. D4 SHA256SUMS와 설치 SQL을 고정한 [생성기](https://github.com/LC3808/legendstudy-app/blob/e19c315d731c3379f2c7e85e15a11b6afbeb0d82/tool/track_d/d5.py)를 사용한다.
2. Git 밖 LegendStudy_Private/TrackD_20261224/app96_d5에서 SHA256SUMS를 확인한다. D5 전용 01_preflight → 02_install → 03_postflight 순이다. 기존 D4 규칙 1,110개, QA 인증 함수 및 RLS, 변경 트리거 8개, 탈퇴 트리거, 출처 SHA 열을 대조한다. 캠퍼스 UUID·대학·명칭 충돌 또는 선행 누락 시 중단한다. 기존 사용자를 변경해 조건을 맞추지 않는다.
3. PostgreSQL 17 소켓 전용 D4 합성 복제본에 부족한 카탈로그 대학 8개와 C0의 모집단위·전형 및 출처 열을 [테스트 전용 자료](https://github.com/LC3808/legendstudy-app/blob/e19c315d731c3379f2c7e85e15a11b6afbeb0d82/tool/track_d/d5_fixture.py)로 재현했다. 이 스크립트는 운영 적용 대상에서 제외한다. 실제 대학·선행 카탈로그 상태는 NOT_TESTED. 34개 캠퍼스 중 비교 목록의 연세 서울·중앙 서울·단국 죽전 및 천안 4개, Track C 경희 서울·국제 2개와 일치한다. 나머지 28개는 기존 ID 생성 규약의 후보이며 별도 운영 대조가 필요하다. 복제본 자체는 경희 2개에서 34개로 증가했다. 기존 목록 노출 영향은 승인 전 확인한다.
4. 설치·사후 검사와 재설치 거부, D4 1,110→D5 1,222개, 추가·교체 350개와 내부 연결 4,903개를 확인했다. 격리 SQL 지역 2,914·특성화 등 446·과거 비교 549개 사례, 가중치·출결·중복·누락 사례와 [권한 검사](https://github.com/LC3808/legendstudy-app/blob/e19c315d731c3379f2c7e85e15a11b6afbeb0d82/tool/track_d/d5_access.sql) 통과. 비로그인 EXECUTE 권한 없음, 잠금·비허용 거부, 별도 QA의 타인 최근 이력 노출 0, 연결표 직접 조회 차단을 확인했다.
5. 별도 복제본의 04_withdraw는 D4 조회 1,110개로 복귀하고 D5 내부 두 함수의 인증 역할 실행을 차단했다. 목표 1·추적 1·이력 2·규칙 350·캠퍼스 34개를 보존했다. 해당 추적은 재산출 대기로 돌린다. 신규 캠퍼스 행은 남으므로 목록 노출까지 되돌리는 절차로 사용하지 않는다. 철회 뒤 자동 재설치할 수 없다.
6. APP96_QA·APP96_GOALS·APP96_M9·APP96_ADMISSIONS·INTERNAL_LAB_ENABLED·WRONG_NOTE_ENABLED와 WEB NEXT_PUBLIC_APP96_ADMISSIONS는 D4 비공개 QA 기준이다. 신규 일반 권한이나 전환 SQL을 추가하지 않았다. 운영 DB·실계정·공개·스토어·Worker HOLD. 일반 사용자 환산·예측 OFF. 결과는 구현과 격리 시험 범위다.

```text
6b85ea03256c764a5733abc6681acdc2e770dd9a3096a88e72a9b3f69cafe0e8  SHA256SUMS
719cdfed7a72c93c32e047c037ff70a961189a429b94bd553018c64aeb70f083  01_preflight.sql
5e78ac8ae0e541935b8c3e786f8c83d19f8d98b9c0459fd0c5a4c6a2c806e875  02_install.sql
d32f88cbc4124c731d427ad42e6102547e20f82f6f98d35f60a8588092ba94c8  03_postflight.sql
39ab07c31aaf9287688b0fc8a54fd11b563fd14948c6c428c96b0aa0103c7075  04_withdraw.sql
```

## APP96 Track D6 20261224

2026-12-24 · PARTIAL · IMPLEMENTED / TESTED 격리 범위 · DEPLOYMENT_PENDING. APP96 1.0.14(96) [APP·Backend 8f3552b5](https://github.com/LC3808/legendstudy-app/commit/8f3552b50f51ce42cfc095fbab3174c180ca4498) / [WEB e91d591](https://github.com/LC3808/legendstudy-lab/commit/e91d5912c18212a69269e48b4591c908e2925e23). [D6 범위·테스트·보류](internal-lab-phase0-20261212.md#track-d6-필수-대학-20261224). 서명 빌드·공개·실계정·스토어 HOLD. APP95와 D5의 비공개 플래그 및 서버 허용 목록, 기존 M9.4를 유지한다.

1. 최종 비공개 후보는 `~/LegendStudy_Private/TrackD_20261224/app96_d6_r2`. 같은 경로의 형제 폴더 `app96_d6`와 `app96_d6_final`은 R2 이전 중간본이므로 실행 대상에서 제외한다. [생성기](https://github.com/LC3808/legendstudy-app/blob/8f3552b50f51ce42cfc095fbab3174c180ca4498/tool/track_d/d6.py)는 [D5](#app96-track-d5-20261224)의 설치 SQL과 매니페스트 SHA256을 대조한다. Git에는 원문과 생성 패키지를 넣지 않는다.
2. 별도 운영 승인 후 기존 Track A·B·C 선행 계약, 내신 v5, APP95 원장·권한·탈퇴와 실시간 설치 여부를 먼저 확인한다. 미적용 APP96 통합, M9.4, D1~4를 기존 순서로 적용한다. D4 상태에서 **D6 00_before_d5.sql → 보존 D5 01·02·03 → 최종 D6 01·02·03** 순서다. 각 매니페스트와 사전·사후 검사 필수. D5 기설치, 기존 캠퍼스 불일치, 공개 함수 계약 변경, 권한 충돌 시 중단한다. 기설치본을 재실행하지 않는다. 일반 공개 전환은 제외한다.
3. 소켓 전용 PostgreSQL 17에서 D4 복제본과 합성 권한·카탈로그를 사용했다. 00은 검색 목록·상세·목표 저장 함수에서 기존 호출 부위를 확인하고 새 캠퍼스만 QA에 제한한다. D5 대상 34개 중 기존 6개를 확인하고 추가 28개를 구분했다. 기존 경희대 2개 포함 총 36개다. [카탈로그 시험](https://github.com/LC3808/legendstudy-app/blob/8f3552b50f51ce42cfc095fbab3174c180ca4498/tool/track_d/d6_catalog.sql)에서 비허용·잠금 시 새 항목 숨김, 기존 검색·상세 유지와 허용 QA 신규 목표 저장을 확인했다. 익명 실행 권한과 다른 QA 이력 접근 차단을 검사했다. APP95 실제 설치 기기·운영 DB 상태는 NOT_TESTED.
4. D6 설치 전후 검사, 110개 추가·교체와 5,316개 내부 연결, 중복 설치 거부 확인. 인증 목표 저장·재조회 515건과 기존 C0 경로 631건을 확인했다. 변경분 시험은 교과 43, 수능 97, 비교 241 사례 및 [학기·성취도·동점·출결 경계](https://github.com/LC3808/legendstudy-app/blob/8f3552b50f51ce42cfc095fbab3174c180ca4498/tool/track_d/d6_focus.sql)를 포함한다. 숭실대 공개 예시에서 2023 자연 96.469, 2024·25 인문 95.899점을 재현했다. 전체 수치가 대학 공식 계산기와 대조된 범위는 아니다.
5. 별도 복제본에서 최종 D6 04_withdraw.sql로 D5에 복귀해 허용 QA의 캠퍼스 노출을 유지했다. D5까지 철회할 때만 이어서 D5 04_withdraw.sql을 사용한다. 이때 28개 캠퍼스 신규 선택은 모두 거부되고 기존 36행과 목표는 유지된다. 00 보호는 남긴다. 동일한 04 파일로 시험한 R2 직전 이력 복제본에서도 각 철회 직후 목표 1건, 환산 이력 2건, 내신 이력 6행의 원본 일치와 추적 1건의 갱신 대기, D6 실행 권한 해제를 확인했다. 자동 재설치나 파괴적 원복은 하지 않는다.

```text
5130044f4062d2feb3cf56d063ffcbc3d947bd393206efbe23ad978d5572034f  SHA256SUMS
1e6e47ed81ef07250a0d0f4b52a5ce41002e6c5eb0e59ef6b6a4696e9180d116  00_before_d5.sql
1119b3cdb7f0d7bf93c63510874a32dcb040e0ec9ccaa6a4fc4b4d4229bcad1c  01_preflight.sql
61086fcf1cbf39969ffb352fe8321efab9351934608c07ba07660d9193b3289e  02_install.sql
9c470df71000fbb6e045ccd35cdb3ead32dce7065ea7654e4307a0f438258abb  03_postflight.sql
cf41734fa6c46ca7878a44e2a7493b03892cb546567cadc9e2529e1b19294475  04_withdraw.sql
```

## APP96 대학 심볼과 급식 입력 20261224

12/24 · 1.0.14(96) · PARTIAL · APP [6646d840](https://github.com/LC3808/legendstudy-app/commit/6646d8408a62a2cd761d9571309b9d6b244437f7) (8f3552b5 후속, codex/app96-admissions-d) IMPLEMENTED. Flutter 및 격리 DB TESTED. 운영 DEPLOYMENT_PENDING. Android·iOS 실기기 NOT_TESTED. 실계정 HOLD. 빌드·스토어·WEB·운영 변경 없음.

- [42개 대학 심볼 검수표](assets/app96-small-20261224/university-symbols.png)에서 실제 Flutter 대학명 위젯을 확인했다. 관심·지원 대학, MY 요약, 입시 목록에서 UUID로 32dp 심볼과 학교명을 한 번씩 표시한다. 논술 배너와 같은 방식으로 WEB e91d591의 대학 로고 자산 25개를 SHA256 대조 후 재사용하고 기존 APP 자산 17개를 유지했다. 가로형은 심볼 영역만 표시한다. 미매핑 대학은 이름을 유지하고 입시 목록은 기본 아이콘을 쓴다.
- [급식 작성 화면](assets/app96-small-20261224/meal-newline.png)은 Flutter 합성 자료, 390×844dp, 키보드 영역 320dp 모사다. 하단 빈 영역에 OS 키보드는 렌더링하지 않았다. 작성·수정은 Enter로 줄바꿈하며 입력 중 우측 상단에 키보드 내리기를 표시한다. 게시·저장 전, 작성 화면 이탈 및 홈 등 탭 전환 때 포커스를 해제하고 키보드 숨김을 요청한다. 두 줄 입력 후 별도 스크롤 없이 버튼 전체 노출, 게시 성공·실패, 초안 유지와 홈 이동을 확인했다. Dart 분석 이상 없음. 대학 관련 25건과 급식·탭 8건 통과, 검수표 별도 렌더링. 실제 iPhone 한글 키와 게시 후 홈 이동은 기기 QA 필요.
- APP92 기존 서버 후보는 본문 LF를 제어문자로 거부한다. [SQL 후보](https://github.com/LC3808/legendstudy-app/tree/6646d8408a62a2cd761d9571309b9d6b244437f7/supabase/candidates/meal_post_newlines_20261224)는 create·edit 본문만 LF를 허용한다. 줄 경계 공백 치환과 연결 양쪽으로 기존 검사를 수행하고 저장 시 줄바꿈을 유지한다. 댓글·닉네임 및 사진·신고 정책은 그대로다.
- 운영 승인 후 APP 배포 전에 APP92 이미지 보호·신고 표시 패치 적용 여부와 함수 본문을 대조한다. apply.sql은 meal_community 본문 md5 af0693b597cb9472fddca96c7ffc454f 및 text_ok 4842a09277c508739c746a1c769e2e7b 불일치 시 중단한다. 적용 후 bc9342d69aecc3e03c87b1041a4b28ed, 소유자·실행 권한·설정·security definer 보존을 확인한다. 승인된 QA로 작성·수정·조회 확인 후 출시한다. 철회 시 rollback.sql로 기존 검사를 복원하고 저장된 글은 유지한다.
- test_isolated.sql은 빈 로컬 DB 전용이다. 격리 PostgreSQL 17에서 이전 거부 재현, 빈 줄 포함 작성·조회, 200자 수정, 201자·줄로 나눈 금칙어·전화번호·URL·탭·CR 거부, 댓글·닉네임 제한과 철회 후 데이터 보존을 확인했다. 운영 상태는 미확인이다.
- SHA256 apply.sql `5afe7f0195f7113b1a66dab621de3c15b6861283e4c62fb43060b39155c53407`, rollback.sql `c12891006ec25c94519da1a7f7a913397adcca5be74f9e670bf0f4ab6afbe1a6`.

## APP96 Track D6 R3 20261224

2026-12-24 KST · PARTIAL · 1.0.14(96) · IMPLEMENTED / TESTED 격리 범위 · DEPLOYMENT_PENDING. [APP·Backend c60b5047](https://github.com/LC3808/legendstudy-app/commit/c60b504759f4830d7e8d7dcfb51691b619cc0a64) · [WEB 084ccd6](https://github.com/LC3808/legendstudy-lab/commit/084ccd6de0623e95c3f556ed0de74f9c0fa93019) · [전형별 결과·실행 근거·잔여 P1](internal-lab-phase0-20261212.md#track-d6-r3-20261224). 두 저장소의 codex/app96-admissions-d에만 제품을 반영했다. APP 8f3552b5 → 6646d840 → c60b5047은 직접 선후 관계다. 첫 차이 42파일(이미지 25 포함), 후속 27파일. WEB e91d591 → 084ccd6은 4파일이다. Wiki f2915aed는 417a6eee를 포함한다.

- [42개 실제 심볼](assets/app96-d6-20261224/app-r3-symbols.png)은 Flutter 780×784dp 검수용 배치다. 42개 원본 디코딩·표시와 서울과기대 하단 영문 제거를 확인했다. 관심·지원·MY·입시에서 UUID 기준 심볼과 이름을 사용한다. 미보유·디코딩 오류에는 32dp 공통 대학 아이콘을 사용하고 이름을 한 번만 읽는다. 긴 캠퍼스명과 글자 200% 검사. 논술 배너 원본은 보존했다.
- [급식 작성](assets/app96-d6-20261224/app-r3-meal.png)은 합성 자료 390×844dp, 가상 키보드 여백 320dp다. Enter 줄바꿈과 우측 상단 키보드 내리기, 게시·닫기·화면 이동 시 포커스 해제, 실패 후 본문·사진 보존을 확인했다. 360dp 글자 200%·하단 340dp에서 세 줄 수정·실패 후 재시도와 나가기를 검사했다. 편집 중 초기 로그인 응답으로 닫히는 문제를 수정했다. 실기기 한글 조합과 다른 탭으로 이동 후 OS 키보드 잔류 여부는 NOT_TESTED다.
- 변경 대상 Flutter 11개, 42종 디코딩 및 격리 점수 화면, WEB 점수 패널 12개, Dart 분석·TypeScript·ESLint 및 Git 공백 검사 통과. 전체 회귀나 스토어 빌드는 실행하지 않았다. APP95 1.0.13(95) 351d08d1의 본문 표시 방식과 기존 단일 행 요청 계약을 확인했다. 급식 격리 시험은 이전 형식 사진 게시·수정, 빈 본문과 사진 동시 누락 거부, 다중 행·200자, 타인 수정 및 금칙어·제어문자 우회 차단, 철회 뒤 본문·이미지 보존을 포함한다. 기존 앱 설치본과 운영 서비스의 호환성은 NOT_TESTED다.

### 승인 후 설치 경로

비공개 보관 위치는 `~/LegendStudy_Private/TrackD_20261224/app96_d6_r3`이다. R2 해시 5130044f4062d2feb3cf56d063ffcbc3d947bd393206efbe23ad978d5572034f 보존. R3가 R2를 대체하며 두 설치본을 중복 적용하지 않는다. [생성기](https://github.com/LC3808/legendstudy-app/blob/c60b504759f4830d7e8d7dcfb51691b619cc0a64/tool/track_d/d6.py)는 D5와 급식 해시를 고정하며 기존 폴더 덮어쓰기를 거부한다. 원문과 생성 SQL은 Git 밖에 보관한다.

1. 별도 승인 후 현재 운영 계약·권한·실시간 원장과 기설치 여부부터 확인한다. [선행 계약](#app96-track-d6-20261224)에 따라 Track A·B·C, 내신 v5, APP96 통합, M9.4 최초 설치 및 D1~D4를 확인한다. 이미 적용된 항목은 건너뛴다. D4 상태 → R3 00 → 보존 D5 01·02·03 → R3 01·02·03 순이다. D5 기설치·버전 충돌·권한 이상은 중단한다. 04는 철회 전용이다.
2. [급식 APP92 기준](#app96-대학-심볼과-급식-입력-20261224) 이미지 보호·신고 표시와 함수 본문 해시를 확인한 후 05를 독립 적용한다. APP 배포 전에 실제 여러 줄 저장·재조회 확인이 필요하다. 06은 급식 철회 전용이며 기존 다중 행과 사진을 유지한다. 파일 전체를 순차 실행하면 안 된다.
3. 소켓 전용 PostgreSQL 17에서 D4·00·D5 격리 기준 재사용, R3 01~03, 재설치 거부, QA 허용·비허용·잠금·타인 차단을 확인했다. 별도 복제본에서 04로 D5에 복귀하고 D5 철회 시 새 캠퍼스 28개 선택 차단, 36개 기존 행과 새 시험 목표 포함 2개 보존을 확인했다. 기존 목표, 환산 이력 2, 내신 5개·이력 6, 수기 1, 답안 45·시험 1·스냅샷 1, M9 태그·관계, 합성 결제 주문·연산·이벤트 테이블의 철회 전후 내용을 대조했다. 급식 05·06은 APP92 별도 복제본에서 같은 원본 해시로 검증했고 중복 적용을 거부했다. 전체 운영 DB나 실제 논술·결제 원장 검사 결과는 아니다.
4. [플래그 계약](#클라이언트와-서버-권한-분리)을 유지한다. APP96_QA·APP96_GOALS·APP96_M9·APP96_ADMISSIONS와 WEB 대응 플래그는 서버 허용 목록을 대체하지 않는다. 자동채점·LAB, PDF 인증·해시·출처 제한, 계정 잠금·탈퇴를 유지한다. 일반 권한 전환, 실계정, 운영 SQL, WEB 배포, Worker, 유료 AI, 서명·스토어 제출은 실행하지 않았다. 다음 단계는 미해결 산식과 독립 리뷰, 별도 승인 후 실제 사전·사후 검사, 두 QA 계정과 양 OS 실기기·PDF·급식·GA 검증이다.

```text
fa61a52c983330a8b7ed1012e3a362b479c73f57c9925ce9ac83bf05c46b2ac4  SHA256SUMS
1e6e47ed81ef07250a0d0f4b52a5ce41002e6c5eb0e59ef6b6a4696e9180d116  00_before_d5.sql
1119b3cdb7f0d7bf93c63510874a32dcb040e0ec9ccaa6a4fc4b4d4229bcad1c  01_preflight.sql
d30d6a6f54db70b9b2d185e323f5d086f3db95db4b42b7b294e342d2a3fa513d  02_install.sql
de4c577aca5a7e466e37f2d75c5406b2d32657dcd47567775f95f6b53ed5f6e5  03_postflight.sql
cf41734fa6c46ca7878a44e2a7493b03892cb546567cadc9e2529e1b19294475  04_withdraw.sql
5afe7f0195f7113b1a66dab621de3c15b6861283e4c62fb43060b39155c53407  05_meal_apply.sql
c12891006ec25c94519da1a7f7a913397adcca5be74f9e670bf0f4ab6afbe1a6  06_meal_withdraw.sql
```

## APP96 Track D6 R4 20261224

2026-12-24 KST · PARTIAL · APP96 1.0.14(96) · M9 m9-20261223.4 · IMPLEMENTED / TESTED 격리 범위 · DEPLOYMENT_PENDING. [APP·Backend 6d3dc493](https://github.com/LC3808/legendstudy-app/commit/6d3dc49354569c42a901f91de69c4d57ff2f0685) · [WEB fea8147](https://github.com/LC3808/legendstudy-lab/commit/fea8147a618d1882f1e5234c981f32500e45c4ee) · [정량 산식·비교·저장 여정과 잔여 과제](internal-lab-phase0-20261212.md#track-d6-r4-20261224). 제품은 양쪽 codex/app96-admissions-d에만 반영했다. APP c60b5047과 WEB 084ccd6의 후속이다. 공식 main은 Wiki만 갱신했다.

운영 Supabase에 대해 카탈로그 객체 존재 여부만 읽었다. 기존 public의 internal_grade_save, admissions_goal_save, save_own_manual_scores, submit_mock_attempt는 존재했다. app96_private 스키마와 qa, m9_tags, d2_follow, d5_rules, d6_rules 및 public의 app96_m9, app96_m9_session, app96_m9_pdf_allowed, admissions_score, admissions_progress는 없었다. 현재 후보의 APP96 통합·M9.4·D 계열은 미설치 상태다. 이 확인은 실제 설치 직전 사용자 기록·권한·함수 본문 사전 검사를 대신하지 않는다. 운영 원장 조회·변경, 운영 급식 패치, 실계정 로그인, 일반 공개, Worker, 스토어 빌드·제출은 실행하지 않았다.

### 설치 후보 보존 및 순서

비공개 경로 `~/LegendStudy_Private/TrackD_20261224/app96_d6_r4`. R2와 R3의 [고정 해시](#app96-track-d6-r3-20261224)와 전체 파일을 다시 대조했다. R4는 R3 대비 02·03만 변경됐다. D5의 1,222개 규칙과 접근 보호가 선행되어야 하며 D6 객체가 있으면 중단한다. R2·R3·R4는 동일 선행 상태의 대체 후보로 하나만 적용한다. R4의 200개 추가·대체 규칙을 합한 유효 규칙 1,248개, 경로 5,795개를 확인했다.

1. 별도 승인 후 [선행 계약](#app96-track-d6-20261224)과 [출시 설정](#클라이언트와-서버-권한-분리)에 따라 APP95 원장·탈퇴·권한, Track A 자동채점·B 자료 보호·C 비공개 조회·내신 v5 및 APP96 통합과 M9.4 최초 설치 여부를 실시간 대조한다. 중복 설치를 피하고 누락된 계약만 적용한다. D1→D2→D3→D4 후 공개 전환은 계속 보류한다.
2. D4 상태에서 R4 00 → 보존 D5 01·02·03 → R4 01·02·03. D5가 이미 있거나 계약·해시·권한이 맞지 않으면 중단한다. R4 04는 D6 접근을 끊고 D5로 복귀하는 비파괴 철회 전용이다. 기존 기록을 지우지 않는다.
3. [APP92 급식 보호 조건](#app96-대학-심볼과-급식-입력-20261224)을 확인하고 별도 승인 후에만 05를 적용한다. 06은 급식 철회 전용이다. R3와 같은 해시이며 기존 여러 줄 본문과 첨부 사진 보존 시험을 재사용한다.
4. PostgreSQL 17 격리 D4·00·D5 기반에서 01~03, 재설치 거부, 별도 복제본의 QA·비허용·타인 캠퍼스 차단과 04·D5 철회를 확인했다. 설치 전후 13개 합성 테이블을 건수 및 행 내용으로 대조했다. 내신 5과목·이력 5, M9 태그 17,081 및 방향별 링크 401,828, 결제 주문·연산·이벤트 각 1건을 포함한다. 운영 데이터 검증은 NOT_TESTED다.
5. 단계별 변경 검증은 정시 241건, 비교 495건, 교과 경계·예시, 추가 교과 20개 범위 및 경북대 정시 결합 산식, Flutter 10개와 별도 실제 저장 시험, WEB 15개, 고정 SDK Dart 분석·TypeScript·ESLint·공백 검사를 포함했다. 실계정·실기기·스토어는 HOLD 또는 NOT_TESTED다. 후보 변경분의 독립 리뷰에서 5·9등급 과목 선택과 시험 수정, 비교 조건, 결합 산식 및 QA 차단을 우선한다.

SHA256SUMS 파일 SHA256은 `059bc659881f65bbb70a64cbc079c1101b66792abf7c9ef7c81a7edb4e77446f`이다. 7개 파일 대조 통과.

```text
1e6e47ed81ef07250a0d0f4b52a5ce41002e6c5eb0e59ef6b6a4696e9180d116  00_before_d5.sql
1119b3cdb7f0d7bf93c63510874a32dcb040e0ec9ccaa6a4fc4b4d4229bcad1c  01_preflight.sql
ef63b303b5ac3ca198fc1c8c7339525a2f3daf450f11c09db62720a23ba879c9  02_install.sql
e12b35e7d095841004f832b39ac581d738aaa3e817fca68e2af8ea369a5450f4  03_postflight.sql
cf41734fa6c46ca7878a44e2a7493b03892cb546567cadc9e2529e1b19294475  04_withdraw.sql
5afe7f0195f7113b1a66dab621de3c15b6861283e4c62fb43060b39155c53407  05_meal_apply.sql
c12891006ec25c94519da1a7f7a913397adcca5be74f9e670bf0f4ab6afbe1a6  06_meal_withdraw.sql
```

## APP96 Track D6 R5 20261224

2026-12-24 KST · PARTIAL · APP96 1.0.14(96) · M9 m9-20261223.4 · IMPLEMENTED / TESTED 격리 범위 · DEPLOYMENT_PENDING. [APP·Backend 271ca156](https://github.com/LC3808/legendstudy-app/commit/271ca1560cf148e38e6ee604db931c66958631ce)와 [WEB 00d729b](https://github.com/LC3808/legendstudy-lab/commit/00d729b581213f56f6bd914f633fd49797ad79f4)는 양쪽 codex/app96-admissions-d 후보로만 푸시했다. 공식 main에는 Wiki만 반영한다. [정량 213/274, 입결 23개교, 검증과 차단 사유](internal-lab-phase0-20261212.md#track-d6-r5-20261224).

비공개 폴더 `~/LegendStudy_Private/TrackD_20261224/app96_d6_r5`의 7개 파일 검증 통과. SHA256SUMS 파일 SHA256은 `9882fe343a75daf9407342279fe710eb21b6204ec7d42da38aa37e497f317536`이다. [R4 원본 및 해시](#app96-track-d6-r4-20261224) 대조 통과. R5는 02·03 변경, 추가·대체 243규칙, 유효 1,263규칙과 5,873경로다. R2·R3·R4는 보존하며 R5와 중복 실행하지 않는다.

|파일|SHA256|
|---|---|
|00_before_d5.sql|`1e6e47ed81ef07250a0d0f4b52a5ce41002e6c5eb0e59ef6b6a4696e9180d116`|
|01_preflight.sql|`1119b3cdb7f0d7bf93c63510874a32dcb040e0ec9ccaa6a4fc4b4d4229bcad1c`|
|02_install.sql|`3ce13adf2ac87e59109aa5e95dbce1777829f6065072e0c5c0ddc6401c121903`|
|03_postflight.sql|`f060d0a295840992ab0c3df7b52ed972804de26d3252b32f77bcddff8532ef88`|
|04_withdraw.sql|`cf41734fa6c46ca7878a44e2a7493b03892cb546567cadc9e2529e1b19294475`|
|05_meal_apply.sql|`5afe7f0195f7113b1a66dab621de3c15b6861283e4c62fb43060b39155c53407`|
|06_meal_withdraw.sql|`c12891006ec25c94519da1a7f7a913397adcca5be74f9e670bf0f4ab6afbe1a6`|

[R4 읽기 전용 확인](#app96-track-d6-r4-20261224) 당시 내신·모의고사·목표 저장 RPC는 존재하고 APP96 통합 스키마·M9.4 객체·D6 환산·진척 RPC는 미설치였다. R5에서 운영 상태를 다시 조회하거나 변경하지 않았다. 다음 순서는 별도 승인 이후에만 적용한다.

1. 실제 적용 직전 APP95 기록·결제·탈퇴·권한과 Track A·B·C 및 내신 v5, [통합 선행 조건](#app96-track-d6-20261224)을 대조한다. 기존 설치는 건너뛰고 누락된 계약만 순서대로 적용한다. APP96 통합에 포함된 M9.4는 한 번만 설치한다. D1→D2→D3→D4의 선행 상태를 확인한다.
2. D4에서 R5 00으로 신규 캠퍼스 28곳을 보호하고 보존 D5 01→02→03, R5 01→02→03을 적용한다. D5 또는 D6가 이미 존재하거나 해시·권한·계약이 다르면 중단하고 재대조한다. 철회 시 04로 D6 접근을 닫고 D5로 복귀한다. 기록은 삭제하지 않는다.
3. 급식은 별도 승인과 [APP92 보호 조건](#app96-대학-심볼과-급식-입력-20261224) 충족 후 05로 적용한다. 06은 철회 전용이다. 여러 줄 본문과 사진 보존 검사는 동일한 기존 파일의 검증을 재사용한다.
4. 격리 PostgreSQL 17의 D4·00·D5 복제본에서 01~03 적용, 중복 설치 거부, 별도 복제본에서 계정별 캠퍼스 보호와 D6·D5 비파괴 철회 통과. 설치 전후 13개 합성 테이블의 건수와 내용이 일치했다. 내신 원장·이력 각 5, M9 태그 17,081 및 방향별 링크 401,828, 결제 주문·연산·이벤트 각 1건을 포함한다.
5. 운영 DB·급식 SQL·실계정·WEB 일반 공개·스토어 제출 HOLD. 실기기 NOT_TESTED. 신규 Worker·합격 예측 OFF. APP95와 기존 Track A~D, 내신 v5·M9.4·논술·결제·심볼 42종·급식 키보드는 보존한다. 출시 전 실제 권한과 두 QA 계정의 APP·WEB 교차 검증, 실기기 확인이 남았다.

## APP96 Track D6 R6 20261224

2026-12-24 KST · 1.0.14(96) · m9-20261223.4 · PARTIAL · IMPLEMENTED / TESTED 격리 범위 · DEPLOYMENT_PENDING. [APP 2e410cb9·WEB 61fd3f1의 변경 근거와 검사](internal-lab-phase0-20261212.md#track-d6-r6-20261224) · [원문 리뷰](app96-r4-review-claude-20261224.md). APP95 실제 스토어 상태는 이번에 재확인하지 않았다. 제품 main 병합·서명·업로드·심사·공개는 하지 않았다.

### R6 설치 및 철회

Git 외부 `~/LegendStudy_Private/TrackD_20261224/app96_d6_r6`. 7개 파일을 저장 후 `shasum -a 256 -c SHA256SUMS`로 대조했다. [R5](#app96-track-d6-r5-20261224)와 이전 폴더를 보존하고 R5의 매니페스트와 설치 SQL도 재대조했다. 00·04·05·06은 R5와 바이트 동일하다.

|파일|SHA256|
|---|---|
|SHA256SUMS|`97876e0b7a8031982fefe0ce3a0c9422408053c2a672efb6f8a2ff8e064147be`|
|02_install.sql|`692749b119c58ffc6b296096b6e0bcff73b1f7ff5264ef5ec19f34c4b554e760`|

1. 운영 설치 별도 승인 전 HOLD. [R4 읽기 전용 확인](#app96-track-d6-r4-20261224) 당시 내신·모의고사·목표 저장 RPC 존재, APP96 통합 스키마·M9.4·D6 미설치. 현재 상태는 미조회다. 승인 후 직전에 실제 APP95 기록·원장·홈·결제·탈퇴와 권한, Track A·B·C, 내신 v5 계약을 검사한다. 충돌·기존 D6·해시 불일치 시 중단한다.
2. [통합 의존성](#app96-track-d6-20261224)에 따라 누락된 APP96 통합과 포함 M9.4를 단 한 번 반영한다. D1→D2→D3→D4 존재 여부를 확인하고 누락분만 적용한다. D4에서 R6 00_before_d5.sql로 캠퍼스 28곳을 보호한 다음 보존 D5 01→02→03, R6 01_preflight.sql→02_install.sql→03_postflight.sql 순이다. 이전 D6 회차는 실행하지 않는다. 이미 D5가 있다면 00과 D5를 재실행하지 않고 보호 계약과 상태부터 대조한다.
3. 비파괴 철회는 R6 04_withdraw.sql로 D5 복귀, 필요한 경우에만 기존 D5 철회를 검토한다. 급식은 [별도 승인 조건](#app96-대학-심볼과-급식-입력-20261224) 후 05_meal_apply.sql, 철회 전용 06_meal_withdraw.sql이다. 기존 본문·사진을 변경하지 않는다.
4. 격리 PG17의 D4·00·D5 복제본에서 01~03, 중복 설치 거부, 비허용 조회 차단, 기존 RPC 호환, 캠퍼스 접근 보호, 별도 복제본 D6·D5 철회 통과. 설치 전후 합성 13개 테이블 수와 내용 일치(내신 기록·revision 각 5, M9 17,081문항·방향별 링크 401,828, 결제 3종 각 1). 철회 검사에서 추가한 목표 1건도 그대로 보존했다. APP95 실제 단말·운영 호환성은 승인 후 검증한다.

### R6 빌드와 서버 경계

- APP95 호환은 기존 설정을 보존하고 APP96 네 키를 켜지 않는다. APP96_QA는 개인화 화면, APP96_ADMISSIONS는 환산, APP96_GOALS는 목표, APP96_M9는 맞춤 학습의 클라이언트 표시 조건이다. 비공개 QA와 향후 일반 후보 모두 네 키가 필요하다. APP의 INTERNAL_LAB_ENABLED·WRONG_NOTE_ENABLED·MOCK_DECIMAL_SCORING과 기존 LAB·자동채점 계약 유지. WEB은 scripts/check-app96.mjs의 다섯 키를 검사한다.
- 아래는 설정 명세다. 비공개 QA는 기존 별도 앱 ID와 프로비저닝이 확인된 QA 작업본에서만 실행한다. 일반 제품 ID가 있는 체크아웃에 그대로 설치하면 안 된다. APP96_QA_CONFIG는 기존 공개 클라이언트 값만 담은 로컬 파일이다. QA용 APK 및 미서명 iOS 기기 빌드는 설치·배포를 수행하지 않는다.

```sh
./tool/flutterw build apk --debug --build-name=1.0.14 --build-number=96 --dart-define-from-file="$APP96_QA_CONFIG" --dart-define=APP96_QA=true --dart-define=APP96_ADMISSIONS=true --dart-define=APP96_GOALS=true --dart-define=APP96_M9=true --dart-define=INTERNAL_LAB_ENABLED=true --dart-define=WRONG_NOTE_ENABLED=true --dart-define=MOCK_DECIMAL_SCORING=true
./tool/flutterw build ios --debug --no-codesign --build-name=1.0.14 --build-number=96 --dart-define-from-file="$APP96_QA_CONFIG" --dart-define=APP96_QA=true --dart-define=APP96_ADMISSIONS=true --dart-define=APP96_GOALS=true --dart-define=APP96_M9=true --dart-define=INTERNAL_LAB_ENABLED=true --dart-define=WRONG_NOTE_ENABLED=true --dart-define=MOCK_DECIMAL_SCORING=true
```

일반 후보용 APP96_STORE_CONFIG는 APP_ENV=production, REVIEW_READ_ONLY=false, 기존 Google·Apple·Kakao OAuth 활성화와 Google 서버·iOS 공개 ID, 승인된 SUPABASE_URL·SUPABASE_PUBLISHABLE_KEY, 위 APP96 네 키와 INTERNAL_LAB_ENABLED·WRONG_NOTE_ENABLED=true 필수. tool/store-release는 자동채점 소수점·배지·탈퇴·논술 쓰기 및 평가 요청 설정을 유지한다. 기존 분석 설정 사용 시 플랫폼별 공개 구성도 확인한다. 아래 마지막 두 줄은 운영·실계정·실기기·빌드 번호·서명 및 승인 확인 뒤에만 사용한다.

```sh
./tool/store-release android --app96 --config "$APP96_STORE_CONFIG" --check
./tool/store-release ios --app96 --config "$APP96_STORE_CONFIG" --check
./tool/store-release android --app96 --config "$APP96_STORE_CONFIG"
./tool/store-release ios --app96 --config "$APP96_STORE_CONFIG"
```

WEB 저장소에서 기존 NEXT_PUBLIC_SUPABASE_URL과 NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY를 로컬 환경으로 주입한다. APP과 WEB은 동일한 승인 프로젝트를 사용한다. preview·로컬 QA 우회를 제거하고 두 모드는 각각 독립적으로 빌드한다. 아래는 배포 명령을 포함하지 않는다.

```sh
export NEXT_PUBLIC_APP96_QA=true NEXT_PUBLIC_APP96_ADMISSIONS=true NEXT_PUBLIC_APP96_GOALS=true NEXT_PUBLIC_APP96_M9=true NEXT_PUBLIC_WRONG_NOTE_ENABLED=true
unset NEXT_PUBLIC_AUTH_PREVIEW_ORIGIN NEXT_PUBLIC_AUTH_PREVIEW_SUPABASE_URL NEXT_PUBLIC_LOCAL_QA_ENABLED
export NEXT_PUBLIC_APP96_PRIVATE_ORIGIN=https://app96-qa.legendstudy.com
export M9_QA_PDF_ORIGIN="$NEXT_PUBLIC_APP96_PRIVATE_ORIGIN"
APP96_BUILD_MODE=private-qa corepack pnpm run build:app96

# 일반 출시 승인 이후 별도 환경
unset NEXT_PUBLIC_APP96_PRIVATE_ORIGIN M9_QA_PDF_ORIGIN
APP96_BUILD_MODE=release corepack pnpm run build:app96
```

서버 인증·QA 허용 목록·본인 소유·계정 잠금·탈퇴·PDF 권한 및 SHA256 검사는 독립적으로 유지한다. 비공개 PDF 출처 일치와 app96_m9_pdf_allowed를 확인한다. 허용 목록만 유효하면 일반 출시 차단이다. 별도 승인된 일반 이용 정책 및 허용·비허용·비로그인 검증 후에만 공개 가능하다. 비활성화는 서버 접근 차단 후 기존 호환 클라이언트 설정으로 복귀하고 필요 시 04로 철회한다. 실계정 2개 교차 검증·운영 설치·급식 SQL·WEB 일반 공개·서명·스토어 HOLD, 실기기 및 저사양 NOT_TESTED. Worker·합격 예측 OFF. 신규 결제·유료 AI·내신 v6 변경 없음.
