# APP 1.0.7+89 출시 준비 — 2026-11-25

**PARTIAL / 스토어 제출 전 QA 필요.** 양 스토어 최신1.0.6+88을 실제 콘솔에서 확인,89미등록. 기준08345b69의 PDF수정·기존출시기능을 보존했다. main을강제reset하거나운영DB를변경하지않았다.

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
