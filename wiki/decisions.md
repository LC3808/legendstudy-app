# 공식 Wiki 기준 — 2026-11-25 Owner 승인

APP 저장소 origin/main:wiki가 프로젝트의 단일 공식 상태다. 작업branch는 작업중 결과이며 종료시 선택적으로 공식main에 반영한다. Build88 소스까지 main FF, 미출시89 분리. 실제 스토어 결과 확인 전 RELEASE_CONFIRMATION_PENDING, 확인 후 플랫폼별 출시기록 회수. [감사 및 정상화](project-cross-review-20261125.md).

# Durable Decisions

## 2026-12-24 Track D 필수 대학

Owner는 서울·수도권, 지역 거점, 과학기술원, 이공·교육 특성화 66개 항목을 필수 구축으로 지정했다. 활성 192개교 장기 범위를 유지한다. 대학 집계는 기존 UUID, 캠퍼스·모집단위·전형은 별도 규칙으로 다룬다. 2027 확정 요강과 2028 시행계획을 구분한다. 5·9등급 임의 변환, 정성평가 수치화, 지역인재 자격 추정, 합격 예측은 하지 않는다. 동일 근거의 개인 비교만 QA 후보에 허용한다. 실제 기록 기반 목표 이력은 학생 확인 후 연결하며 가정·연습과 분리한다. [D2 적용](internal-lab-phase0-20261212.md#track-d2-필수-대학-20261224) · [D3 적용과 한계](internal-lab-phase0-20261212.md#track-d3-필수-대학-20261224) · [동일 회차 보충값 공유 동의와 보존](internal-lab-phase0-20261212.md#track-d4-필수-대학-20261224) · [장기 보존 기준](longitudinal-learning-admissions-data-strategy.md).

## 2026-12-15 — 학교 및 관심 대학 선택 Phase 1.2

APP92 출시 후 내신 LAB 통합과 함께 [기존 개인화 모션 기획](personalization-motion-ux.md)을 재개한다. [공통 대학 식별자](#2026-09-27--platform-university-identity-and-minimal-essay-exam-keys)와 기존 저장 계약을 유지하며 관심 대학 변경이 재학생 학교 정보에 영향을 주지 않도록 한다.


## 2026-11-13 — 기존 다운로드 활성화와 MY 완료 목록

Owner는 기존 PDF 다운로드를 재사용하여 활성화하고 자료 이용 검토를 반복하지
않도록 결정했다. 기존 private 권한 revision과 서버 검증은 유지하고 이번 정확한
Owner 결정으로 활성화 후보를 준비한다. MY 다운로드는 실제 저장 성공 후
기기·계정별 완료 목록이며 기존 bookmarks/recent_views를 대체하지 않는다.
[기존 PDF 통합](app-update-final-audit-20261105.md),
[실행·운영 SQL·검증](operations-commercial-20261113.md#phase-3)에 연결한다.

## 2026-11-13 — 로그인 인증 안내 조건과 hotfix 승인 경계

후속 Owner 승인: iPhone 로그인 화면 확인 후 hotfix의 main 병합·Push를 승인했다. 스토어 업로드·제출은 Owner가 직접 수행하며 Codex는 수행하지 않는다. 아래 초기 병합 보류는 이 승인으로 해소한다.

Owner는 일반 로그인 화면에서 인증 안내를 숨기고 가입 직후 인증 대기 또는 실제 Auth 미인증 오류 응답에만 재발송을 제공하도록 결정했다. 문자열 추측·새 계정 조회·인증 우회 없이 [기존 로그인 철학](#2026-09-12--login-philosophy)과 [완료 marker 정책](#2026-11-11--인증-이후-온보딩-완료-판별)을 보존한다. 네트워크/지연/서버 장애를 구분하고 무한 대기를 방지한다. 독립 브랜치 구현·테스트·커밋/Push·긴급 iOS 빌드 준비만 승인하며 main 병합/Push·스토어 업로드/제출은 후속 승인 대상이다. 운영 Auth/SMTP/DB·사용자·LAB/과금 변경 금지. [구현·검증·잔여 항목](auth-verification-ux-hotfix-20261113.md).

## 2026-11-12 — APP83 최종 릴리스 진행 승인

Owner는 [APP82 후속 UX](#2026-11-12--app82-post-rc-학습홈-ux-개선)와 중앙 스플래시 `6962c0f`의 최종 통합·전체 테스트·main 병합/Push·iOS/Android 릴리스 빌드·실기기 검증을 승인했다. 기존 논술/수능/학습·사용자 데이터 보존, 신규 기능 추가와 운영 DB/RPC 임의 변경 금지. 스토어 제출은 최종 빌드 검증 후 진행하며 미검증을 PASS로 대체하지 않는다. 신규 조회 RPC2는 앱 릴리스의 필수 의존성이 아니다: 미적용 시 기존 TOP10으로 복귀하고 추가 순위/순위권 밖 목록/개인 백분위는 활성화하지 않는다. 운영 적용 승인은 별도다.

후속 Owner 정정: 스토어 로그인 후 “빌드만 해주고 위치 알려줘. 그러면 내가 웹에서 업데이트할거야”로 Codex 범위를 빌드·검증·인계까지로 한정했다. 업로드/심사/게시와 실제 스토어 업데이트는 Owner가 수행하며, 최종 배포 산출물의 기기 설치도 이번 단계에서 수행하지 않는다. [APP83 인계](app83-store-handoff-20261112.md).

최신 후속: Owner가 빠른 스토어 신청 진행을 요청하여 제출 지원을 다시 승인했다. IPA/AAB 업로드는 Owner 수행, iOS 제출은 “ios는 지금 내가 하고 있어” 지시에 따라 Owner가 계속 진행한다. Codex는 기존 LegendStudy Android 출시 설정을 유지한 심사 전송을 수행한다. 제품·운영 DB/RPC 변경이나 미검증 항목의 PASS 전환은 포함하지 않는다. [플랫폼별 실제 제출 상태](app83-store-handoff-20261112.md#스토어-제출-후속--2026-11-12).

## 2026-11-12 — APP82 Post-RC 학습·홈 UX 개선

Owner는 [승인된APP82](#2026-11-12--app82-릴리스-승인검수-면제기존-회원-영향-수용)를 보존하고 별도 브랜치에서 순위 기본all/total·10개 더보기·허용된 순위권 밖·서버 개인백분위·스플래시·최초 홈 메뉴 가이드를 준비하도록 지시했다. 기존 브랜드3페이지/계정 온보딩·로그인/자료/PDF/LAB·학습 원본/임계 정책을 유지한다. 후속 Owner 승인 전 main 통합·신규 릴리스 빌드·스토어 제출 금지. 실제 운영임계는3/1로 확인되었고5로 바꾸지 않는다. 신규 조회2개와 최소표본20/동률 산식은 **적용 전 검토 후보**이며 운영 승인이 아니다. [구현·검증·플랫폼 차이·남은 게이트](app82-post-rc-ux-20261112.md).

후속 Owner 확정: “현행 운영 기준 유지”로 총·평균 기록자3명/참여1명 기준을 유지한다. “Android 시스템 화면 예외 허용”에 따라 Android OS 중앙 시작 화면을 보존하고 iOS·Flutter 상단1/3 그룹을 적용한다. 기기 연결 회신은 기존 앱을 보존하는 실기기 검증에 대한 진행 신호이며, 신규 RPC 운영 적용·main 병합·릴리스 빌드 승인으로 확대하지 않는다.

후속 시각 검수 정정: Owner가 “스플래시 화면 위로 올리니까 이상하네, 가운데 배치하자”로 상단1/3 배치를 철회했다. **최신 기준은 로고·서비스명 그룹의 화면 중앙 배치**다. 축소한20dp 간격·남색+·SafeArea와 기존 시작 시간 예산은 유지하며 iOS LaunchScreen 심벌 위치도 맞춘다. Android 시스템 중앙 아이콘은 그대로 유지한다.

## 2026-11-12 — APP82 릴리스 승인·검수 면제·기존 회원 영향 수용

Owner는 [전체 RC 통합 결정](#2026-11-12--app-전체-릴리스-후보-통합)의 후보 `975b3c0`를 승인하고 main 병합/원격 Push·iOS/Android 배포 빌드를 허용했다. 로그인 정상 작동을 확인하여 추가 Apple/Google 실기기 검증을 면제하고, 기존 논술 제품 소스 미변경을 근거로 추가 실사용 첨삭 검증을 면제했다. 면제는 PASS가 아니다. [완료 marker 기준 라우팅](#2026-11-11--인증-이후-온보딩-완료-판별)에 따른 기존46개 회원 온보딩 재노출을 수용하며 별도 보호 로직·강제완료/backfill을 개발하지 않는다. 기존 사용자 데이터·운영 DB/RPC/Auth·평가 엔진은 보존한다. 스토어 제출 직전에 [최종 빌드·검증 결과](app82-store-handoff-20261113.md)를 인계하며 이번 승인은 업로드/심사 제출 수행으로 확대하지 않는다.

## 2026-11-12 — APP 전체 릴리스 후보 통합

Owner는 Catalog만 main에 분리하는 작업을 중단하고 인증·온보딩·홈·알림·Catalog를 포함한 최신 APP RC를 별도 브랜치에서 통합하도록 결정했다. APP75 검증 기능과 최신main 변경을 보존하며 실제 검증 전 main을 덮어쓰지 않는다. 2026-11-13 업데이트가 목표이나 최종 Owner 승인 전 main merge/Push·스토어 제출은 금지한다. 운영 DB/RPC·WEB·기존 회원 데이터 변경도 금지한다. [이전 Catalog 분리 검토](university-catalog-main-integration-20261112.md)는 이 결정으로 종료하고 [RC 검증 보고](app-release-rc-20261113.md)로 연결한다.

## 2026-11-12 — 온보딩 저장 우선·현재 단계 건너뛰기

Owner 실기기 피드백으로 [컴팩트 폼](onboarding-compact-layout-20261111.md)을 보완한다. 제목/설명center·실제 기능 가치 카피, 지원 입력 중 다음 숨김/저장성공 후 복귀, 보조skip 본문 이동. 중간skip은 현재 단계만 이동하며 전체 완료/홈이동 금지, 최종 완료만marker저장. 과거 전체skip 완료 정책을 대체한다. 선택 입력·기존 데이터/계정 복원은 유지한다. 후속 Owner 승인으로 한국교원대 포함 Catalog78개 INSERT를 허용한다(보류7 제외). 기존 ID·사용자 데이터·논술지원 범위는 보존하며 추가 운영 변경·릴리스 HOLD는 유지한다. [구현·검수·카피표](onboarding-p0-ux-20261112.md).

## 2026-11-11 — 지원 대학 온보딩 카피·입력 부담 완화

Owner 지정 ‘합격의 순간까지, 함께할게요! 🎓’와 지원 일정 준비 설명을 적용한다. [기존 inline 입력](onboarding-inline-applications-20261111.md)을 [컴팩트 검색·2열 폼](onboarding-compact-layout-20261111.md)으로 정리하되 자동 합격 조회/알림 제공을 암시하지 않는다. 데이터·필수 검증·진행 복원·릴리스 HOLD 유지.

## 2026-11-11 — 온보딩 내부 지원 입력·유형별 단계

Owner APP78 검수 후 N수/기타 학교 단계 자동 생략과 N수 실제 지원 inline 입력을 승인했다. [기존 N수 정책](#2026-11-11--n수생-온보딩-실제-지원-대학)의 별도 MY 이동은 [공통 폼/온보딩 카드](onboarding-inline-applications-20261111.md)로 대체한다. 기존 관심/지원/결과 계약·학교 소속 보존, 선택 입력·운영 변경 금지·릴리스 HOLD 유지.

## 2026-11-11 — N수생 온보딩 실제 지원 대학

Owner는 N수생 온보딩에도 실제 지원 대학 입력을 요청했다. [기존 대학 관리 정책](my-college-management-20261026.md)의 관심/실제 지원 분리를 유지하고 기존 지원 등록 화면을 선택 단계에서 재사용한다. 미입력은 나중에 MY에서 보완하며 관심 대학을 자동 전환하지 않는다. [구현·보존 검토](onboarding-auth-routing-fix-20261111.md#n수생-실제-지원-단계--단계-복원--owner-후속-구현).

## 2026-11-11 — 인증 이후 온보딩 완료 판별

Owner는 Auth 가입/인증·profile 존재·온보딩 완료를 구분하도록 지시했다. [기존 개인화 설계](personalization-onboarding.md)의 완료/skip marker를 기준으로 미완료 회원은 시작/재개하고 완료 회원은 홈으로 보낸다. 선택 입력을 필수화하지 않으며 과거 shared profile 존재만으로 생략하던 정책을 대체한다. [구현·호환성·남은 검수](onboarding-auth-routing-fix-20261111.md).

## 2026-11-11 — 사용자 선택 홈·공식 대학 소식

Owner는 [기존 홈 개인화 설계](home-personalization-and-events.md)를 확장했다. 학년별 기본 홈 강제 없이 APP75 기본 구성을 보존하며 온보딩 마지막 선택/홈 편집에서 표시·드래그 순서를 명시 저장한다. 대학 소식은 기본 OFF, 기존 입시 일정 계획은 이 카드 안에 통합한다. 희망/실제 지원 데이터를 재사용하고 공식 출처·정확한 연도/전형/모집단위·개정 이력·KST를 검증한 정보만 제공한다. [닉네임 정책](#2026-11-03--마지막-선택형-닉네임-온보딩)은 유지하고 뒤에 홈 선택 단계를 추가한다. 구현·후보 계약만 승인, 운영/릴리스/스토어는 별도다. [작업04 구현·검수](task04-home-university-news-20261111.md).

## 2026-11-03 — 마지막 선택형 닉네임 온보딩

Owner는 전공 다음 마지막 선택형 닉네임 단계를 승인했다. 기존 [MY 닉네임](core-app-improvements.md)·[개인화](personalization-onboarding.md) 계약 재사용: 직접 입력·중복 허용·1~80자, 빈값/나중에 설정하기는 기존값 보존, 변경분 저장 성공 후 완료, MY에서 수정. 미래 커뮤니티 공개 기능/새 DB/고유성 정책을 추가하지 않는다. [구현·보존 검토·검수](app-release-integration-20261103.md#마지막-선택형-닉네임-승인구현--2026-11-03).

## 2026-11-03 — Kakao iOS App Review 인증 UX

Owner는 APP41 외부 브라우저 경로를 다음 릴리스에서 시스템 인증 세션으로 대체하도록 결정했다. 9/22 Safari창 종료 실패로 단순 롤백은 금지. 기존 Supabase PKCE/정체성·Google/Apple/이메일 보존, 실기기 승인 후 통합. [구현/검수](kakao-ios-system-auth-20261103.md).

## 2026-11-03 — 온보딩 프로필 정합성 및 학교 검색

Owner 후속: 기존 회원에게 MY 선택형 누락 안내만 제공한다. 상태 우선, 재학생 학교/학년 누락별 안내, 비재학생 학교 권유 없음. 완성 시 숨김·기존 편집기 재사용·추정 backfill/강제 온보딩 금지. [최종 통합 준비](onboarding-v2-final-integration-20261103.md).

[기존 개인화](personalization-onboarding.md)를 계승하여 고등학교 기본, 접미 학교급 지정 시 중학교, 초등학교 제외를 확정한다. 검색 첫 결과는 임시 선택이고 명시적 확인에만 저장한다. 상태/학년은 단계 이동·건너뛰기로 유실시키지 않는다. 학교 필수화/과거 누락값 추정은 금지. [V2 계약·보존 검토](onboarding-school-search-v2-20261103.md).

Owner 최종 리뷰: 건너뛰기 optional-field best-effort와 완료 기록 성공을 분리한다. 미저장값 안내·재시도 유지, 완료 실패 허위 성공 금지. MY 학교 미설정 확인 후 코드쌍 NULL 허용, 검색 해제 버튼 제거 유지. 확인 CTA는 선택 학교명 표시. [정확한 계약](onboarding-school-search-v2-20261103.md#final-review-fix).

## 2026-10-31 — 베타 일일 1회 및 종료 경계

[베타 v2](essay-beta-daily-v2.md): KST 날짜별 인문논술 1회, 무이월, 2026-11-11 00:00 KST 배타적 종료(11/10까지). 베타 원본 무료 재첨삭만 min(최초 완료+14일, 발급 캠페인 종료). 가입3·유료 정책 유지. 기존 2/일·5~7일·종료후14일 설계를 대체하며 원장/정산/출처확인 재사용. Production SQL/공지/활성화 별도 검수.

[10/31 최종 피드백 UX·빈 재작성·명시적 원본 불러오기·Draft 보존·검증/미완료](final-feedback-ux-refinement-20261031.md). 학생 중심 결과 정책의 후속이며 평가·과금·이력은 유지한다.

## 2026-10-31 — 학생 답안과 수정 행동 중심 결과

[학생 중심 첨삭 결과 정책·구현·검증·미완료](student-centered-essay-feedback-20261031.md) 공식 평가자료는 내부/관리자 검수에 보존하고 학생 결과 기본 화면에서는 비노출한다. 저장된 피드백만 재구성하고 누락된 가이드·총점·학생 인용을 생성하지 않는다. 기존 성장·무료14일·과금 분리 정책을 유지한다.

## 2026-10-29 — APP 계열 표시와 실행 계약 분리

Owner는 인문 / 사회·상경(수리 포함 가능) / 자연·공학·이학·의예 공개 보류를 분리한다. inputMode나 engine만으로 서비스 계열을 결정하지 않고, 혼합 문항 자동 제외·새 엔진 활성화·과금 변경을 금지한다. [10/26 기존 분리 정책](commerce-korea-20261026.md)을 유지하며 [10/29 APP 수정과 미완료](app-owner-fixes-20261029.md)에 적용한다. 정상 PASS OCR/편집/저장 보존, 운영 DB·Worker 변경은 별도 승인, 재작성/성장 재설계는 후속이다.

## 2026-10-28 — APP 학습 회차와 과금 분리·사진 OCR 입력 보조

Owner는 동일 canonical 시험·문항의 유료 후속 첨삭도 연속된 학습 성장으로 표시하도록 확정했다. 첫/2차/3차 첨삭 표시는 파생 UI이며 parent/paid lineage·무료14일·Credit 원장을 수정하지 않는다. 최신 시험 기본 펼침·이전 접힘·5개씩 표시, 동일 평가 pin만 비교하고 3회 이상 전체 꺾은선을 제공한다. 기존 [성장 정책](essay-growth-history-ui-20261026.md)을 확장한다.

[사진 OCR 연구](essay-photo-ocr-design-20261028.md)의 APP 통합을 승인: iOS Vision/Android ML Kit Korean 기기 내 인식 → 학생 확인·수정 → 명시 합치기/교체 → 기존 TEXT 초안 저장. 이는 10/26 TEXT 사진 첨부 금지의 평가 입력 계약을 변경하지 않는다. OCR 사진은 평가 첨부가 아니며 자동제출/유료 API/실제 Provider 검증은 금지. Claude eedd28f 작업을 보존해 별도 Worktree에서 통합한다. [구현 및 남은 게이트](app-final-integration-20261028.md).

## 2026-10-27 — MY 지원 현황 노출 및 성장 요약

지원 현황은 기존 student 3학년/retaker에게만 노출한다. 다른 상태에서는 관심 대학만 표시하며 지원 기록은 보존한다. 프로필 저장 후 즉시 재계산한다. MY는 간결한 성장 그래프, 상세 평가·이력·피드백은 전용 LAB에서 제공한다. [기존 MY 정책을 계승한 최종 적용](my-college-management-20261026.md#2026-10-27--최종-my-통합학년별-노출성장-요약).

## 2026-10-26 — 수리논술 코칭·성장 필수 후속

기존 MATH-4/5/6을 재사용해 실제 풀이 기반 코칭 → 재작성 → 재첨삭 → 성장으로 연결한다. 인문·사회·적격 상경 출시 준비 후 순차 착수한다. 자연·의예·과학 유료 공개 보류, 수리 무료 베타 별도 검토, 인문 일일 2 Credit 자동 적용 금지. 이번 결정은 Production DB·Worker·정산 변경 승인이 아니다. [수리 코칭 필수 후속](math-technical-review-20261026.md#2026-10-27--owner-필수-후속-ai-풀이-코칭성장) 및 기존 learning runtime 계약을 따르며 Issue #6은 실제 완료까지 유지한다.

## 2026-10-26 — 인하대 분리 연결·공통 브랜드 히어로

[전체 대학 STANDBY 정책](essay-batch-service-20261023.md#2026-10-25--전체-대학-standby-공통-정책)을 인하 인문·자연·의예에 적용한다. 자연/의예는 Math 유형을 공유하되 시험 ID와 해당 공식 문제·해설을 분리한다. Owner는 인하 한정 Registry/근거/프로필/실행/PDF SELECT/공개 SQL의 사전→적용→사후 실행을 승인했다. 실제 평가·차감은 Owner QA에 남긴다. 기존 공통 네이비 히어로 지시는 이 범위에서 화이트+대학별 Theme로 대체하며 로고·공식링크·일정·Native APP은 보존한다. [구현 및 적용 영수증](inha-standby-20261026.md).


## 2026-10-26 — 문항별 접힘 및 입력 계약

첫문항만 기본 펼침, 수동 저장 후 다음 미작성 문항 자동 펼침은 사용자의 직접 토글보다 후순위다. TEXT에는 촬영/새첨부 메뉴를 제공하지 않는다. Registry IMAGE 또는 기존 서버의 문항별 Math binding만 이미지·수식 입력을 제공한다. 대학·계열명 추정 금지. 기존답안/사진은 삭제하지 않으며 재진입 복원·부분제출·1/0Credit 보존. [구현·근거](essay-web-studio-ui-20261026.md).

## 2026-10-26 — 첨삭 직후와 History 결과 화면 통합

최신 Owner 승인: 상단4단계 표시 제거, 전체 문항 완료 후 기존 ID로 결과 전용 화면 자동 이동. History와 동일 컴포넌트·저장 결과 사용. 비교 대상이 없으면 성장 영역 숨김, 재작성/추가 첨삭은 명시적 선택. 기존 결과 상세 불변 지시 중 이 통합 범위만 대체한다. APP·DB·Worker·Secret 및 1/0Credit 계약은 보존. [구현·운영 확인](essay-web-studio-ui-20261026.md).

## 2026-10-26 — WEB 작성·진행 UI 범위 승인

Owner는 네이비 히어로·문항 카드·전체회차 제출·실제 서버 상태 진행 모달·History 목록 표현 변경을 승인했다. 기존 UI 동결 지시보다 이 범위만 우선한다. APP 및 결과 상세는 불변. 기존 회차 1/0 Credit 정책과 부분 제출·사진 명시 확인·멱등성은 유지한다. 가짜 진행률 금지, Provider 반복 호출 없이 UI 검사한다. [구현·배포·제한](essay-web-studio-ui-20261026.md).

## 2026-10-24 — 시험 회차 첨삭 단위 복원

Owner 확정: 동일 시험 회차 전체 문항은 최초1Credit, 기존 무료재첨삭0Credit. 문항별 텍스트/이미지 Draft 저장0Credit. 최소1답안, 부분제출은 미작성 문항 안내와 명시적 동의 후 작성분만 평가한다. 중복/재처리 추가차감 금지, 성공 문항 결과 보존, History는 회차 아래 문항 연결. Owner 추가 확정: 시험 ID와 제출 회차 ID를 구분한다. 미제출 문항을 나중에 첨삭받는 경우 새 유료 회차1Credit이며 기존 무료재첨삭에 추가하지 않는다. 각 회차의 실제 제출 문항 집합을 보존하고 부분제출 모달에서 현재1Credit/추후 새회차1Credit을 안내한다. 기존 [시험 단위 정책](essay-lab-product-v1.md) 복원이며 새 과금정책이 아니다. Owner는 회차 실행·재처리 계약에 한해 Worker 조정을 허용했다. 평가 엔진·프로필·Secret 변경은 범위 밖이다. Production SQL은 Owner 직접 실행. [실행 계약 및 차이](https://github.com/LC3808/legendstudy-lab/blob/codex/web-app-release-20261024/docs/owner-review-20261024/README.md).

## 2026-10-01 — Quality read authority and evidence access

Owner approves a narrow auth.users Quality allowlist, not admin_users/generic RBAC. Quality
Console is web; authorization is shared App/LAB backend. Authorized detail includes full
submitted answer; account direct identifiers excluded by default. Early detailed/near-census
review → mature problem-focused + sampled review. Privileged read audit POST_LAUNCH;
privileged-write audit required when introduced. [LSA-2C contract/package](essay-lab-worker-provider-l2.md#lsa-2c-shared-quality-authorization--2026-10-01)
defines the narrow shared read authority. No duplicate evaluation/sentence/history store or current Human QA
persistence. Production application remains Owner-controlled and separately verified.

## 2026-09-30 — Post-audit Owner clarification

Cross Review A/B: HEALTHY_WITH_DEBT; no broad refactor/consolidation. Owner preserves
[one Profile experience with domain-owned facts](product-architecture.md#post-audit-owner-alignment--2026-09-30),
[credit / one-time ad removal / period membership separation](roadmap-monetization-and-in-app-learning.md#post-audit-commercial-boundary--2026-09-30),
[post-CSAT then January phased/source-gated Academic/Admission](roadmap-academic-analytics.md#phased-and-source-gated--owner-clarification-2026-09-30),
[Deep Analytics and context without automatic anonymity](longitudinal-learning-admissions-data-strategy.md#deep-analytics-and-student-context--owner-clarification-2026-09-30),
and [read-mostly Quality v0 / pre-student-pilot Human Judgment design / Golden Set DB defer](essay-lab-worker-provider-l2.md#quality-console-boundary--owner-clarification-2026-09-30).
No new foundation implementation authorized. The separate day_targets ACL correction follows Owner-applied Production policy.

## 2026-09-30 — Essay learns from success and error

[Positive learning reinforcement](essay-lab-product-v1.md#l2-c2-positive-learning-reinforcement--2026-09-30)
requires concrete student move→WHY→criterion→reusable strategy, alongside corrective
where/what/why/how. Strong answers may have zero CORE; no forced defect or optional-polish
promotion. Examples are not answer keys or perfect-answer guarantees. This is student learning,
not model RL training; parser validity never certifies educational quality.


## 2026-09-30 — Sentence roots remain mandatory; CORE is a subset

Owner approves [Option A](essay-lab-scaffolding-persistence.md#l2-b4-option-a-implementation--2026-09-30):
every persisted sentence observation belongs to a real improvement; minor issues may be
NON-CORE. No null orphan links, fake CORE, parser repair or SQL weakening. Contract1.3 remains;
new prompt version expresses the accepted teaching semantics. Historical L2-B3 pending-choice
statements are superseded by this approval. Model selection/real calls remain separate gates.

This file records long-lived product and architecture decisions. Routine progress belongs in `log.md` and `current-status.md`.

## 2026-09-30 — Concrete student-anchored Essay instruction

[L2-B3 Product contract](essay-lab-product-v1.md#l2-b3-concrete-feedback-contract--design)
requires where/what/why/how/next-check, precise logical connections, selective sentence review,
strength/stance preservation and repeated student rewriting. Core1–2 preferred;3 exceptional,
existing hard cap preserved. Schema PASS or quantity never proves educational quality.
[Owner review](essay-lab-model-bakeoff-l2-b.md#l2-b3-owner-human-review-freeze--2026-09-30)
prefers GPT in two cases only, candidate not Production selection. [Root design](essay-lab-scaffolding-persistence.md#l2-b3-vnext-contract-design--no-implementation)
recommends real non-core roots without DB change; nullable independent storage awaits review.

## 2026-09-30 — Archive-first official Essay evidence

[Official evidence archive strategy](essay-lab-data-foundation.md#official-evidence-archive-strategy--owner-decision-2026-09-30) is canonical: verified Owner-held university PDFs precede web reacquisition;
raw PDF remains source truth, rubric is normative and multiple examples are calibration.
Explicit non-criteria/scoring-length rules and versioned transcription review are required
future evidence distinctions. Current frozen bake-off stays unchanged; next prompt/version
prefers1–2 core tasks. Documentation decision only, no ingestion/schema/AI authorization.

## 2026-09-12 — Project independence

LegendStudy is fully separate from Muselry, including repository, codebase, Supabase, secrets, OAuth setup, identifiers, wiki, and deployment.

## 2026-09-12 — Native app, not WebView

LegendStudy will not be implemented as a simple WebView wrapper around `legendstudy.com`.

## 2026-09-12 — Canonical knowledge location

The repository-local `wiki/` directory is the official long-term development knowledge base. There must be only one canonical `wiki/current-status.md`.

## 2026-09-12 — Agent role split

- Codex: main coder + implementation lead (updated Day 4-A)
- Claude: UI/UX lead + support coder / code reviewer (updated Day 4-A)
- ChatGPT: planning, architecture, specification, review
- Manus: execution, Git/build/deployment support; Supabase direct work only when specifically useful
- User: final product decisions and default direct executor of Supabase SQL/migrations

## 2026-09-12 — Public repository during early development

The repository starts public to reduce multi-agent access friction. Before private conversion, access for all required development agents must be verified. Secrets are forbidden from Git regardless of repository visibility.

## 2026-09-12 — Structured ingestion

The app should consume normalized structured data. `legendstudy.com` content should be ingested into the backend rather than scraped by the mobile app during normal usage.

## 2026-09-12 — Login philosophy

Public study-resource access should not require login where possible. Login is primarily for personalization and synchronization.

## 2026-09-12 — Production application identity

Owner-approved in Day 2 / issue #3: use `com.legendstudy.app` for both Android
applicationId/namespace and the iOS Runner bundle identifier. Dart package remains
`legendstudy_app`; both platforms display `레전드스터디`. The iOS test-only bundle
uses `com.legendstudy.app.RunnerTests` to remain distinct from the app target.

This decision replaces Day 1's temporary identity and is independent of Muselry.
It does not imply Apple/Google registration, signing or OAuth configuration.
If platform registration reports a conflict, report it to the owner and keep the
choice unresolved rather than silently inventing another production identifier.


## 2026-09-12 — Content normalization and source evidence

Separate private source_posts from public content_items. One source post may
contain multiple content items; exam-type items optionally have shared-ID exams
metadata and raw subject occurrences. All content types may have resource links. Preserve raw labels and source provenance after normalization;
unknown values remain NULL rather than forced into modern taxonomy. Curated
subjects are versioned; historical variants require their own reviewed mappings.
Calendar year and academic/CSAT year are distinct fields.

## 2026-09-12 — Content access and personal data

Public active content is readable without login; published descendants must also
have a visible parent content item and subject occurrence when scoped. Mobile clients cannot write content
or source metadata. Personal profiles/bookmarks/recent views are auth-user-owned
under RLS. Auth-user removal cascades only personal data; content deletion is
restricted and normal unpublishing is an explicit inactive state.

## 2026-09-12 — Resource locations and ingestion identity

Preserve source URLs first; landing pages are not assumed to be direct file URLs.
No bulk mirroring or Supabase Storage setup in v0.1. Future mirrors must preserve
original provenance. Persist stable ingestion keys independent of display order,
normalized labels and mutable link queries. Ambiguous reconciliation requires
review; unique constraints alone do not make parsing idempotent.

## 2026-09-12 — Recent views and historical design-task boundary

Keep one recent_views row per `(user_id, content_item_id)`, upserting the server timestamp;
analytics event history is separate future scope. Day 3 produces a draft migration
and offline static review only. No SQL application, project creation, remote push
or merge is authorized by this design task.

## 2026-09-12 — Day 3 independent-review remediation

Claude's reported verdict was C (important corrections needed). Preserve the
existing entity architecture and raw evidence; add a backend quarantine queue.

1. LegendStudy's mandatory external post ID with source is the canonical ingestion
   identity. URL is provenance/location, never a fallback conflict key.
2. Assign `legendstudy-{external_post_id}-{source_content_key}` once (key moved to content_items). main or stable
   semantic keys identify source exams; never title, taxonomy or display position.
3. Taxonomy activity does not control source-content publication. Publish reviewed
   exams/occurrences/resources independently; inactive master joins fall back to raw labels.
4. Source-link-first remains. Attachment identity must be deterministic; same-content
   normalized URL collisions go to quarantine. URL UNIQUE is deferred for lack of
   evidence about legitimate reuse. Provenance corrections preserve resource UUIDs.
5. Notifications remain v1.0 product scope, with specific schema deferred to a later
   v1.0 milestone. No speculative profile arrays.
6. pg_trgm and the broad active_filters index are deferred until measured need.
   Stored sort_date is an exam-date sorting proxy, not a historical fact.
7. Verified mappings are immutable to automated ingestion **by contract**. S-9 is
   partially applied: no override GUC or service-role protection trigger in v0.1.
   The checker requires the contract and document rule. Before actual ingestion,
   assess a separate enforcement migration/management workflow; runtime protection
   against arbitrary service_role writes is not claimed.
8. ingestion_quarantine persists ambiguous evidence privately, including failures
   whose normalized transaction rolled back. Only trusted backend CRUD; no app API.
9. Duplicate content remains inactive with merged_into_content_item_id; trusted transactional
   merges validate cycles and personal conflicts. No automatic personal migration.
10. Profile id UPDATE enables key-preserving upsert; recent UPDATE grants only its
    two conflict keys and the trigger stamps time. Runtime coverage is tracked in
    database.md; the post-deployment recent upsert test now passes.

The supplied directive identifies S-7/S-8 (taxonomy), S-9 (verified protection) and
S-12 (profile upsert). It does not supply Claude's complete S-1–S-15 numbered review;
other numbers cannot be reliably assigned. Coverage is recorded by directive topic
rather than fabricating review IDs. At this remediation stage, independent
re-review had not yet been performed.

## 2026-09-12 — General public content layer (supersedes exam-centric draft)

LegendStudy app uses a general public content layer (`content_items`).
`source_posts` is ingestion/provenance-only, and `exams` is specialized metadata
for exam-type content. Bookmarks and recent views target content_items, not exams.

- Move common source identity, slug/title, original URL, publication and soft-merge
  pointer to content_items. Keep one authoritative parent is_active; remove exams'
  duplicate identity/publication columns. Assigned slug values remain stable.
- Use exams.content_item_id as shared PK. A generated constant exam discriminator
  with composite FK enforces exam-type specialization. Occurrences reference that
  shared key; resource occurrence/content composite FK preserves same-exam integrity
  with no redundant exam_id. Non-exam PDFs and attachment-free columns are valid.
- Home is latest **known source** publication/modification (greatest of timestamps),
  not ingestion time. No reliable modified time means publication fallback without
  a synthetic bump. Exam sort_date remains separate historical-date sorting proxy.
- Source classification is a reviewed ingestion step. Ambiguity persists privately
  in quarantine; new resources/modified title never manufacture a new content ID.
- Unified title/summary search covers university/year wording. Actual multi-year
  essay evidence makes a universal single admission_year unsafe. Defer extra common
  university/year fields and separate essay metadata until typed filtering is needed;
  retain raw evidence. No university taxonomy/master now.
- Native content cards/details may open original articles externally. Full article
  bodies are deferred; normal app browsing never scrapes HTML or wraps the website.
- During pre-deployment design, the initial file was revised in place. This is
  superseded by the applied-migration immutability decision below.

## 2026-09-13 — Dedicated deployed backend and evidence policy

LegendStudy uses its own Supabase project, separate from Muselry. The project name,
ref `stlhijzpjfgwwdgunlsd`, region and verified-at-report server version may be
recorded in canonical docs as target identifiers; they are not credentials.
Never store test-user passwords, access/refresh JWTs, service-role or secret keys.
Reconfirm the intended target for future DB operations rather than borrowing any
other application's environment.

Applied migration artifacts are immutable, including historical comments. Future
DB changes must be new migration files; a successful deployment is not permission
to replay or rewrite the initial artifact. Generated fallback notes are contingency
options only and require a reviewed new migration if ever needed.

Validate client-path RLS with actual PostgREST REST requests and real anonymous or
user JWT contexts. SQL Editor SET ROLE is not authoritative client-path evidence
for this project because editor session behavior may differ. Distinguish owner-
reported runtime results, structural policy review and tests directly performed
by an agent; never promote a structural check into unreported behavioral coverage.

## 2026-09-13 — UI/UX and implementation ownership

Claude leads app-wide information architecture, screen hierarchy, interaction flow
and design-system refinement, and reviews Codex UI implementation. Codex remains
the implementation lead for Flutter/data/state/repositories/integration, tests and
builds, including implementation of Claude's specifications. ChatGPT retains
planning/architecture/specification/review/coordination; Manus operations support;
the owner retains final product/scope decisions and default SQL execution.
Day 4-A establishes minimal data states only; no final screen/card design is adopted.

## 2026-09-13 — Approved UI/UX v1.1 product decisions

- Four bottom destinations: Home / Materials / Study / MY. Saved moves under MY.
- Stored personalization requires authentication, including school/grade settings,
  bookmarks/recent views, study history/totals, personal notifications/account settings.
- School search/selection remains guest-accessible; school persistence requires login.
- Guest timer execution may be allowed; durable study history requires authentication.
- Social-login-only: Kakao / Google / Apple / Naver. Facebook, X and email/password
  signup are excluded from v1.
- Free-with-ads + ₩4,900 one-time support purchase removes ads permanently. This is
  neither a subscription nor a core-feature unlock. No interstitial ads in v1;
  protect PDF/timer/login/school flows and important CTAs from ads.
- School settings, NEIS meals and study timer/history are promoted into v1 product
  scope; implementation is staged and their backend is outside Day 5.
- wiki/ui-ux-v1.md is the canonical UI implementation specification, normalized
  from the owner's approved Day 5 directive; see its provenance statement.

## 2026-09-19 — Study analytics, achievement and admissions are three separate layers

Study and Mock Exam are the first data sources of a longer chain, not standalone
features: Study → Subject Study Tracking → Academic Record → Academic Analytics
→ Achievement Engine, and Academic Profile → Target University/Department →
Admissions Engine. The boundaries are binding:

- Study time belongs to learning diagnosis; score change belongs to Academic
  Analytics; admission probability belongs to the Admissions Engine and is
  computed only from 내신, 모의고사 성적, 대학별 반영 규칙, 모집단위, 수능최저,
  과거 입결 and official 전형 data.
- **Study time is never a direct predictor of admission probability.** A
  structure such as "100시간 공부 → 합격확률 +10%" is rejected.
- Correlation between study time and score change is expressed as correlation,
  trend or observed change — never as causation.
- A score gap against a target is not an admission probability.
- LS LAB 논술 evaluation results are never summed onto the same score scale as
  모의고사/내신; each domain stays independent and is combined only as context in
  the Academic Profile.

## 2026-09-19 — Achievements record behaviour and confirmed growth, never prediction

The badge idea returns as an Achievement Engine driven by real learning
behaviour and confirmed growth, not by logins, ads or arbitrary activity.
Behaviour-based and growth-based achievements are modelled separately, and study
volume alone never earns a growth-based achievement.

**Prediction-style badges are forbidden** — nothing of the shape "서울대 합격
가능", "합격 유력" or "상향지원 성공". The Achievement Engine and the Admissions
Engine stay separate systems: an achievement is never an input to an admission
estimate, and an admission estimate is never surfaced as a badge.

Both this and the entry above are roadmap decisions. They do **not** promote the
advanced achievement system or the early-admission prediction service into v1.0;
`product-scope.md` still excludes both. See
[roadmap-academic-analytics.md](roadmap-academic-analytics.md).

## 2026-09-19 — Web and App are different products

The App is not a second skin over the same content. Web keeps search
acquisition, the public archive and AdSense; the App carries the learning
workflow — FIND → VIEW → SOLVE → SCORE → RECORD → ANALYZE → IMPROVE. Every new
feature is designed with its role on four axes stated: user value, app
advantage, retention and monetization.

## 2026-09-19 — Premium sells intelligence, not basic access

Public educational material and the basic in-app viewer are not the centre of
the paywall; free users must be able to search and read well enough to see the
app's value. Paid value is analysis, AI evaluation and longitudinal data
continuity. The basic experience is never degraded to force conversion.

Candidate tiers FREE / BASIC / ADVANCED / MAX supersede the earlier
Free/Basic/Pro sketch as working vocabulary; the Entitlement-layer rule in
`architecture.md` still applies. The ₩4,900 one-time ad-removal purchase and a
premium subscription remain separate product roles.

## 2026-09-19 — Metadata coverage and viewer coverage are separate

Historical metadata may expand far beyond what the in-app viewer serves.
Resources outside viewer coverage fall back to the original LegendStudy source
page, and a primary viewer path never removes that fallback. Storage cost is
therefore not a reason to slow metadata expansion. Any mirrored copy still
depends on the deferred rights decision recorded in `day-9-ingestion.md`, and
the no-bulk-mirroring rule of 2026-09-12 stands until that decision is made.

## 2026-09-19 — AI-heavy features may combine subscription and credits

Features with a real marginal inference cost (LS LAB essay evaluation,
handwritten math Vision, multimodal evaluation) are entitled by a subscription
plus usage credits. MAX is not defined as unlimited AI. Quotas and prices are
set after cost measurement.

## 2026-09-19 — Community is a free retention feature, not a launch blocker

Community stays on the long-term product map as PLANNED, with the role FREE /
RETENTION, and is not the centre of the early paywall. Initial candidates are
학교 급식 자랑 (linked to the Meal feature) and 잡담; 공부 인증, 모의고사 후기 and
학습 팁 are later candidates. Single-user learning value — viewer, Mock Exam,
Academic Record — ships first. Because the users are students, reporting,
blocking, moderation, spam and banned-word handling, prevention of
personal-information exposure, image safety and an operator workflow are
designed together with the posting feature, never afterwards. This does not
promote Community into v1.0; `product-scope.md` still excludes it. See
[roadmap-monetization-and-in-app-learning.md](roadmap-monetization-and-in-app-learning.md).

## 2026-09-20 — In-App Exam learning loop and authority boundaries

Refinement below supersedes only mandatory Viewer ordering and the combined
implementation hold; the following original safety decision is retained.

In-App Exam V1 is FIND → VIEW → START ATTEMPT → SOLVE → AUTOSAVE → SUBMIT →
SERVER SCORE → RESULT → ACADEMIC RECORD. Basic history/Record are required;
deep Analytics and AI subjective scoring remain later/separate. Whole-PDF eager
rendering and client-only authoritative scoring are unacceptable architecture.
Use bounded lazy rendering, atomic answer preservation, continuous elapsed timing
with server reconciliation, one active device/session owner, immutable submitted
answers and pinned scoring provenance. Retakes create new attempts; corrections
must be auditable revisions, never silent current-key reinterpretation.

Design entitlement compatibility now (CHECK → RESERVE → EXECUTE/SCORE → SETTLE;
definitive failure releases/refunds); payment/tier quotas remain separate and
undecided. Rights gate media storage/access; metadata coverage is independent of
Viewer coverage. Existing Study pause and Guest preview remain unchanged.
Detailed requirements and open prerequisites have one owner:
[architecture-in-app-exam.md](architecture-in-app-exam.md). No implementation approval.

## 2026-09-20 — Paper-first / answer-first Exam Engine refinement

Primary mobile value is SOLVE → ANSWER → SUBMIT → SCORE → GRADE → RECORD →
ANALYZE → IMPROVE. Users can select an exam and create an Attempt after solving
on paper without ever opening a Viewer. Viewer is an independent resource-access
convenience layer; its failure cannot block answers/scoring/records. Optional
Tablet Viewer flow remains supported in direction. This supersedes mandatory
FIND → VIEW ordering above, not atomic persistence, revision/recovery, single
execution ownership, idempotency, immutable submissions or pinned server scoring.

Separate rights-gated resource delivery/mirroring from exam identities, validated
answer/scoring/grade data and Academic Record. PDF Storage/mirrors remain HOLD;
engine contracts may advance independently. No new data-use approval is implied.
User Academic History, not PDF collection, is the retention asset: Exam → Score
→ Grade → Subject Performance → Historical Trend → Weakness → Study Strategy.
V1 provides records/basic comparison; advanced/AI strategy remains later.
Monetization centres on repeat scoring, longitudinal records/comparisons and
personalized analysis, not file ownership. Free/basic access remains meaningful;
prices, FREE/BASIC/ADVANCED/MAX entitlements and quotas remain undecided.
[Canonical architecture](architecture-in-app-exam.md) owns separate track gates.

## 2026-09-23 — Owner device corrections and MY Achievement surface

Logout confirmation success returns HOME; failure stays Settings. Save success
returns to the previous edit caller. Photo success requires completed Storage
write and verified refreshed bytes/UI, including first upload, replace and remove.
All five main screen families share the section heading/divider primitive; avoid
heavy nested cards. Settings has one destructive deletion action, no duplicate
heading.

Owner now requests MY access to earned achievements and a compact profile badge.
This promotes the **surface direction**, not the Advanced Achievement Engine or
its catalogue into v1. Existing [Achievement philosophy](#2026-09-19--achievements-record-behaviour-and-confirmed-growth-never-prediction)
and [roadmap §9](roadmap-academic-analytics.md#9-achievement--badge-engine) remain
canonical. No catalogue/model/persistence exists in the current App migrations;
this task records FOUNDATION and exposes no fake awards/collection. Study Level
has no approved taxonomy and remains FUTURE.

## 2026-09-24 — Design System v2 approved scope

Owner selects Claude Palette A (orange/navy/cool neutral); white grouped surfaces
on cool page, no peach title strips, shared typography/components. MY Study CTAs
become navigation rows, preserving Trend→Timer order. Guest MY clearly offers
Login and hides private modules. Settings logout moves below policy/info, directly
above destructive deletion. Materials initial/load-more pages are10; existing
explicit load-more and query semantics stay unchanged. This supersedes the prior
2026-09-23 strip/outlined-MY-CTA/logout-order styling only. Feature/data contracts
remain; no Badge/backend/auth redesign. [Approved mapping](design-system-v2-proposed.md).

## 2026-09-24 — Device follow-up and analytics layer allocation

Owner refines v2: personalized own-nickname Home greeting (safe guest/fallback copy),
no Home wordmark/duplicate brand text; neutral cards with small D-Day orange,
Study blue/navy, Meal green semantic icons. Meal type and school share header,
existing selection unchanged. Notification trailing slot only, no fake bell/count.
Materials initial/load-more5 supersedes10, same query/pagination. Timer seven-day
chart reuses canonical included-time totals/Trend chart: oldest→newest, weekdays,
actualmax and zero bars. Mock subject label is optional-only; validation retained.
MY score is a snapshot with LAB detail CTA; push preserves MY/LAB caller context.

[Three-layer allocation](product-architecture.md#academic-analytics-three-layer-allocation--2026-09-24)
is canonical Owner direction. [Research](research-registry.md) is evidence, not
Owner approval: retain future admission bands behind explicit research gate, not
permanent deletion or implementation approval. Existing Achievement philosophy stays.

## 2026-09-24 — Owner device follow-up 2

Keep existing v2/analytics allocation. Compact own/Guest greeting + planned neutral
notification slot; D-Day name/date metadata and primary D-n; study label/value row;
Meal actual trailing school and chronological expanded date chips, no policy change.
Daily seven-slot chart adds actual durations and mean reference; shared included-time
aggregation stays canonical. Canonical scoring setup selects actual exam then its
subject/variant; independent timer practice is explicitly separate. Successful-state
repository-refresh control removed, entry loading/error retry retained. MY comments
only confirmed structured result facts. Materials5/load-more and MY→LAB→Back are
Owner PASS; preserve. New changes require device acceptance, no new admission claim.

## 2026-09-24 — Owner device follow-up 3

Owner confirms icon-derived **#FFA300** as Brand Primary. Earlier #FB8C00 and
peach selected surfaces are superseded; **PEACH UI PROHIBITED BY OWNER**. Keep
white/cool-gray/navy surfaces, small D-Day brand/Study blue/Meal green icons.
Meal expansion has an explicit trailing control; chips represent actual provided
meal dates only, at most three, date+weekday. Existing14/19KST and next7day preview
contracts remain. Expanded-only bounded context is detailed in Home policy.
Daily study mean is annotated beside its neutral dashed line, outside the bars;
“이번 주” is presentation copy for the existing recent7day window, not a new
Monday-based aggregation. Dynamic scale/zero/time inclusion/comments stay.

Mock has two purposes: **Official Past Exam Practice** uses canonical exam,
subject/variant and published verified key; **Free Practice** uses user title,
time and optional manual score. Manual scores are personal practice only, never
verified results or MY/LAB/admissions inputs. No new taxonomy, fake key or invented
official duration. Full key catalogue and analytics stay gaps. Implementation
scope and storage boundary: [Mock contract](day-8-d2-answer-scoring.md#owner-follow-up-3--dual-practice-modes).
Daily Sync Phase1 is explicitly outside this task.

## 2026-09-24 — Final Home and Study visual polish

Owner narrows this pass to Home daily white border/shadow, check-free Meal date
selection, and displayed7day Study total/max plus line-bound mean annotation.
Existing brand/Meal/Study contracts remain; [design](design-system.md#owner-final-ui-polish--2026-09-24)
and [Study](study-v1.md#owner-final-ui-polish--2026-09-24) own details. Future
study/score relationship analysis is descriptive PLANNED work, never automatic
causation; no Mock/LAB/Daily Sync/backend expansion is authorized by this pass.

## 2026-09-24 — Longitudinal learning and admissions data strategy

Owner adopts [Longitudinal Learning and Admissions Data Strategy](longitudinal-learning-admissions-data-strategy.md)
as HIGH / CANONICAL PRODUCT STRATEGY for Product/Data/Marketing/Business design.
Learning→performance→planning→application→outcome→analytics→guidance is the long-term
loop; preserve event time, academic context and provenance within purpose/retention/
rights boundaries. Existing three-layer UX, Achievement and Official/Free separation
remain. Cohort requires sufficient samples plus Privacy/Statistical review; predictions
remain MODEL/EVIDENCE GATED. Raw individual-data sale is not the default business.
This refines the 2026-09-19 analysis/retention decisions and final Study comparison
direction; it does not implement engines, fix catalogue/thresholds or authorize
new collection, use, sharing, payment, schemas or deployment.

## 2026-09-24 — Global major surfaces with fixed approved depth

Owner extends approved Home white/border/shadow to major groups across Home,
Materials, Learning, LAB, MY and Settings. Border may strengthen; Home shadow must
remain exactly unchanged. Nested items stay flat and inline controls keep existing
interaction. [Design system](design-system.md#global-surface-final-override--2026-09-24)
owns tokens and hierarchy. Study total is primary, daily maximum secondary with
neutral separators; approved mean position and all domain behavior remain fixed.

## 2026-09-25 — Materials direct PDF open is release-critical

The core Materials journey is search → detail → problem PDF → answer/explanation
PDF → immediate reading. Phase A now provides Guest-accessible in-app viewing for
metadata-validated current PDF targets; signed-URL re-resolution and verified
current-file availability are not implemented. The target is
`Content → stable resource identity → safe-open resolver → current target →
in-app viewer`, with original landing/source fallback. Direct source open is the
default copyright boundary; public reachability is not redistribution permission,
so no automatic PDF mirroring/rehosting or Storage copy is authorized.

## 2026-09-25 — Cold-start baseline is a Daily Sync gate

An empty accepted local state must not be interpreted as an empty Production
baseline. Before Phase 2, a reviewed bootstrap/reconciliation strategy must bind
the Production canonical baseline to accepted local/durable state. The complete
sitemap inventory must not be treated as new publication candidates.

## 2026-09-25 — Multi D-Day and role-based Home are planned directions

D-Day may expand from one target to a user-owned event collection with Home
nearest/representative emphasis and future Calendar support. Role-based Home
presets for student, N수생, parent, teacher and academy instructor are
recommendation/presentation settings, not permissions; show/hide and later reorder
are future UX. No schema, role authorization or implementation is approved here.

## 2026-09-25 — Analytics platform direction

`analytics.legendstudy.com` is a HIGH / CANONICAL PLATFORM STRATEGY — PLANNED for
internal operational, learning, score, application/outcome, cohort, data-quality,
metric-registry, privacy/RBAC/audit and research workflows. Aggregate/cohort
analysis is the default; individual raw-data browsing is not. No domain, schema,
pipeline, data collection or admin implementation is authorized by this decision.


## 2026-09-25 — Resolver fixed source and shared coarse quota

Owner B2 Resume refines the existing ephemeral delivery decision: build only
HTTPS legendstudy.com/numeric-id from canonical relations, reject all redirects,
recover provider only from matching persisted unsigned provenance/key. A minimal
resolver-only Postgres quota migration is authorized in repository, not Production.
Use shared resource/global bounds when no trusted Guest actor is established;
no fake per-user enforcement. No signed persistence, PDF mirroring or arbitrary
URL input. Fixed-host DNS/TLS infrastructure residual must be reviewed explicitly;
no unimplemented pinning claim. Cache optional. [Implementation and review gates](day-9-c-resource-detail.md#phase-b2-implementation-candidate--2026-09-25).


## 2026-09-25 — Public resolver activation and accepted MVP cost risk

Following reported Claude B2 acceptance and Owner quota runtime PASS, Owner accepts
Guest gateway invocation/DB-cost DoS as **ACCEPTED MVP OPERATIONAL RISK**. It is not
claimed solved by Postgres quota. Keep global600/min and resource12/min mandatory,
fail-closed; no Redis/Upstash/Cloudflare introduced. Public Guest entrypoint uses
verify_jwt=false with server-only platform credentials. Prepare checked-in wiring
now; deployment and Production calls are separate steps, not executed by this task.
[Current activation contract](day-9-c-resource-detail.md#production-activation-preparation--2026-09-25)
supersedes the candidate's pending runtime/gateway conditions without weakening
canonical identity, Safe Open, no-redirect or ephemeral-target boundaries.


## 2026-09-27 — Exam full-set canonical selection

SOURCE ARCHIVE ≠ APP CATALOG. Prefer one evidence-complete representative per exam;
partial SEO posts remain source/archive evidence with publication HOLD. Preserve
raw titles, historical subjects, source provenance and user references; ambiguity
requires review. Same rule applies to future browse/search/personalization/LAB and
historical ingestion. Archive-only areas remain discoverable direction, no ranking
or schema implementation. [Canonical policy](exam-full-set-canonical-policy.md)
owns full scope and Owner gates; the dated audit does not authorize publication.

## 2026-09-27 — Materials source rule and Essay LAB first

Owner's original grade full-set source collections define the exam catalog;
registry/classifier is QA support. Preserve partial sources, suppress duplicate
normal exposure, and do not build compatibility frameworks for pre-launch test
references. Essay targets2020+ minimum five years, with publication/admission
years separate and generic verified PDFs accessible. After Materials device PASS:
Essay LAB → internal-grade → mock-score → admissions. Shared university/field/track
canonical data precedes onboarding extensions; three free feedback experiences,
official-vs-AI provenance, minimal personal-data collection and later B2B remain
product directions. [Full handoff](materials-closeout-essay-lab-handoff.md).


## 2026-09-27 — Platform university identity and minimal Essay exam keys

Owner/ChatGPT schema review approves three canonical tables;
[foundation and application gate](essay-lab-data-foundation.md) own implementation status.
`public.universities` is the LegendStudy platform master shared by Onboarding, MY,
LAB, 모집요강, 입결, School and Analytics, not an Essay-only master.
Essay identity uses UUID PK + UNIQUE(university_id, admission_year, exam_key).
Campus/track/field/session are context metadata until real Pilot evidence justifies
stronger constraints. Existing source_locator text can cite page/section/question;
no Question entity now. Approval permits migration preparation, not Production apply
or Pilot seed. Existing resources, multi-role mappings and provenance are preserved.


## 2026-09-28 — Essay official original source and delivery separation

University admission-office postings/archives are official essay canonical sources.
App/LAB must show university attribution and verified original links; LegendStudy
blog/delivery URLs do not substitute for official provenance. Reuse existing
exam/mapping official_source_url fields; no signed URL as canonical source.
Attribution is not rights clearance; review before full public expansion.
[Canonical policy](essay-lab-data-foundation.md#official-source-policy--owner-decision-2026-09-28).


## 2026-09-28 — Essay learner-facing Korean and calibrated explanations

Explain achievement before improvement, reasons before scores. Ground criticism
in official criteria; consolidate the same root issue and prioritize concrete next
actions. Friendly concise Korean, no raw English/AI/internal status jargon to students;
technical keys stay stable. Uncertain findings remain qualified.
[Canonical details](essay-lab-hanyang-2024-benchmark.md#student-facing-language-and-evaluation-philosophy--canonical-owner-policy).

## 2026-09-28 — Student revision first; optional AI rewrite example

Students should first revise their own answer after diagnosis. An optional
“첨삭을 반영한 예시 답안” preserves their stance and wording while applying only
confirmed improvements. Its provenance is ai_generated, never university official
or model_answer. Keep official examples distinct; no compulsory early reveal.
[Pilot and private-body boundary](essay-lab-rewrite-pilot-v1.md). No UI/DB approval.

## 2026-09-28 — Essay learning cycle and student-preserving assistance

Owner confirms one credit represents first evaluation plus the first same-question revision
evaluation in a learning cycle, not one AI call. Keep entitlement policy/version/ledger separate
from attempts; no attempt-number pricing constraints. Primary action is direct student revision;
optional on-demand AI example stays collapsed, recommended after second evaluation but not locked.
Students retain their unstated judgments: do not add stance/conclusion; minimally edit only
confirmed problems. Per-criterion integer1–5 levels are educational fulfillment signals, separate
from official nullable weights. Overall sentence/no overall star is the review recommendation.
[Product v1](essay-lab-product-v1.md), [architecture](student-analytics-data-architecture.md).
Design only: no Production apply/UI/payment/AI run authorization from this record.

## 2026-09-28 — History-first Student Analytics

Retain immutable submitted answers, versioned judgments/dimensions, explicit issue observations,
meaningful stage actions, provider attempts and credit movements. Growth/current-strength views
derive from those facts. Do not overwrite issue history with current status, or conflate model
changes with student growth. This does not mean permanent click/autosave retention. Separate
learning/behavior/operations/financial retention; preserve correction evidence without rewriting
original judgment. [Final19-table review](essay-lab-final-schema-review.md); Production gate closed.


## 2026-09-29 — Essay criterion-led scaffolding

[Product contract](essay-lab-product-v1.md) is canonical: prioritize official criteria, normally1–3
core tasks and0–5 grounded sentence observations; review previous tasks before selecting the next.
Preserve student stance, use smaller guidance when unresolved, and derive progression from history.
Never conceal necessary feedback to drive payment. Own-answer quotes and official evidence have
distinct provenance. v1.2/Pilots stay frozen;1.3-review.1 and minimal persistence are review only.

## 2026-09-29 — Learning, Decision and Outcome History

Owner reaffirms the existing [canonical long-term data strategy](longitudinal-learning-admissions-data-strategy.md#learning-decision-and-outcome-history--owner-clarification-2026-09-29).
Preserve meaningful historical facts under one student identity; derive current views/analytics.
Target University and actual Application are separate. Application Result History preserves
initial/waitlist/supplementary/final outcomes instead of overwriting one result. Collect facts
progressively with immediate student value. B2C/B2B share models; membership and individual vs
aggregate permissions remain separate. Evidence-poor predictions stay UNKNOWN. The strategy's
seven review questions apply before future Student/LAB/Admissions/B2B/admin design.
Documentation only: no schema, data collection, UI, AI run or Production authorization.

## 2026-09-29 — Store launch and separate Analytics subscription / Essay credits

Owner adopts [2026–2027 canonical roadmap](roadmap-monetization-and-in-app-learning.md#20262027-roadmap-and-monetization--owner-decision-2026-09-29) as the single calendar/commercial strategy source.
Mid-October App+Essay Store launch target → end-October Essay stabilization → November
Mock/CSAT BETA → 2027 internal-grade/Admissions and Subscription direction supersedes the
prior internal-grade-before-Mock ordering. G1 is deployed; L1/worker/E2E/IAP/Store remain gates.
Essay prices are fixed; Analytics subscription and Essay credits are separate products,
not unlimited Essay. Subscription pricing/periods/benefits and Beta free scope remain undecided.
Learning/Decision/Outcome evidence and privacy gates remain. Strategy only, no implementation.

Owner adopts [School History & Coupon/Voucher design](school-history-and-coupon-design-v1.md)
(2026-09-29): high-school info becomes longitudinal **School History + current projection**
(not overwrite), change policy **2 free corrections + 14-day cooldown** (transfers supported,
server-authoritative); Essay Credit **Coupon/Voucher is Launch P0** as a distribution channel
into the existing G1 ledger (`credit_grants.origin` promotion/b2b_program, no separate coupon
balance), with server-side Campaign/Voucher/Redemption policy, per-user/total/budget limits, no
unlimited master code; **Academic School ≠ verified B2B Organization Membership** (school
selection alone grants no B2B eligibility and no access to student essays). B2B organization/
membership/batch = P1. Design only, no implementation.

## 2026-10-23 — 공통 UX·대학별 평가·문항별 근거 기반 전체 서비스

Owner 최종 지시: 일반계정 공개를 기본으로11대학512문항을 전수분류/입력검증하고 검증된 대학·유형·학년도 묶음을 활성화한다. 기존28프로필/423상속/89보완·엔진·ID·정책·기록 보존. 대표E2E와 전수입력검증을 구분하며 개별SQL/E2E반복을 기본절차로 삼지 않는다. [기존 프로필 전략을 구체화한 범위·분류·보존 검토](essay-batch-service-20261023.md).

## 2026-10-24 — 대학 단위 완성과 오류 격리

기존 [전체 문항 연결 결정](essay-batch-service-20261023.md#2026-10-24--대학-단위-실행-및-오류-일괄-관리)을 대학 단위로 실행한다. 하루1대학 목표(가능하면2), 전체문항 전수입력검증과 대표E2E 재사용, 정상묶음 공개 및 보류별도 기록. 보류가 있으면 대학 전체 완료 아님. 오류A공통은 즉시, B대학/유형·C개별은 정상작업과 분리. 개별오류30분 목표 후 명세와 후속방법을 남기되 Credit/Ledger/인증/개인정보/공통Worker는 예외. 기존정책·ID·기록 보존과 Owner 직접SQL 원칙 유지.

## 2026-10-25 — WEB MY 표시와공유 범위

Owner WEB MY 지시는 [기존 MY 공통 기반](my-shared-foundation.md)과 [학습/지원/결과 보존 전략](longitudinal-learning-admissions-data-strategy.md)을 재사용한다. 사용자 명칭은 크레딧으로 통일하되 내부 API/정산 단위를 바꾸지 않는다. 미입력 프로필은 공란, 목표 대학·학과는 한 번에 저장, 지원기록은 기존 이력 계약 유지. 공유는 대표주소와 개인식별정보·답안·내부근거를 제외한 실제 성장 PNG만 제공한다. 일반 사용자 해설/예시 공개 UI를 제거하며 평가 엔진/원본 자료는 보존한다. [Owner 원문](https://github.com/LC3808/legendstudy-docs/blob/codex/web-app-release-20261024/90_HISTORY/2026-10-25-web-my-owner-directive.md), [구현·검증](phase3-service-20261022.md#2026-10-25-web-my-재설계-운영-반영).

### 2026-10-25 — 성장 그래프 후속 표시 결정

위 WEB MY 결정의 후속 Owner 지시: 성장 변화는 최초·최근 세로 막대로 표시하고 평가 항목1/2 대신 저장된 평가 기준의 정확한 의미를 담은 명칭을 사용한다. 짧은 원래 제목은 보존하고 긴 평가 질문은 근거 있는 표시 별칭으로만 요약한다. 문항별 기준을 획일적인 역량명으로 바꾸거나 원본 평가/점수를 수정하지 않는다. 화면·PNG 동일 규칙.

## 2026-10-25 — 통합 WEB 마무리 범위

기존 회차1Credit·원래 문항 집합 무료재첨삭 정책을 유지한다. MY 목표는 프로필 내부 통합, 공유는 레이아웃을 밀지 않는 패널. 관리자 auth계정/profile·legacy문항/회차·게시플래그/실행승인·TEST/LIVE 지표를 구분한다. 기존 [PHASE3 결정](phase3-service-20261022.md#2026-10-25-web-통합-배포-및-집계-정정)에 연결하며 APP 코드·신규 대학·엔진·결제 변경은 범위 밖. [Owner 통합 지시와 실제 증거](https://github.com/LC3808/legendstudy-lab/blob/codex/web-app-release-20261024/docs/integrated-release-20261025/README.md).

## 2026-10-25 — 사용자 Credit 내역과 내부 정산 분리

Owner확정: APP/WEB 사용자내역에서reserve/release숨김,consume은동일decision별합산한논술첨삭사용으로표시. 구매·지급·실제환불/회수보존,예약반영가용잔액및관리자원장불변. DB계약변경없음. 앱수정완료전빌드/업데이트하지않음. [구현·보존검토](payment-app-foundation.md#2026-10-25-사용자-크레딧-내역-표시-정책).

## 2026-10-25 — APP MY 재설계 철회

Owner가 새 iPhone 앱을 확인한 뒤 MY를 기존 UI/UX로 되돌리도록 지시. APP의 프로필·목표·학습·LAB 카드 구성은 이전 화면 유지. 이는 위 WEB MY 결정의 철회가 아니라 APP 화면에 대한 후속 결정이다. 사용자 Credit 내역 중복 표시 개선과 논술 회차·결과·성장 기능은 유지한다. [복원 범위와 검증](app-release-20261025.md).

## 2026-10-25 — APP 복원 후 1-A 시험 회차 우선

Owner지정중앙·성균·경희의2022이후준비된인문/언어·수리·혼합형전체시험을대상으로한다. APP MY복원후UI/빌드/스토어중단. 첨삭결과UI원인은미확정으로기록하고3대학연결후Native기준일괄개선. 전체문항공식근거/입력을연결한회차를묶음공개하고부분문항성공을전체시험완료로보지않는다. 기존회차1/무료0Credit·기간·횟수·ID·History보존,Production SQL Owner직접실행. [실행명세](essay-group-1a-20261025.md).


### 2026-10-25 — 1-A 작업의 Production SQL 직접 실행 승인

Owner 추가 지시로 이번 1-A 작업은 Codex가 사전검사·격리검증·복구경로를 확보한 후 Production SQL까지 직접 실행한다. 기존 Owner 직접 적용 원칙의 이번 범위 예외이며, ID·Credit·Ledger·History·권한 보존과 APP UI/스토어 중단은 유지. [범위·실행 증거](essay-group-1a-20261025.md).

### 2026-10-25 — Owner 복귀: SQL 개별 승인 복원

위 포괄 SQL 실행 예외는 후속 “SQL은 오너 승인 하에 진행” 지시로 종료. 이번 중단요청 복구 SQL과 같은요청 재개만 추가 승인받아 실행. 예약해제 rollback은 승인대상 밖. 기존1-A전체회차·1/0Credit·APP중단 결정은 유지. [실행과미완료](essay-group-1a-20261025.md).

### 2026-10-25 — Manus 자료의 1-A 구조 대조 활용

[기존1-A 회차범위 및 SQL개별승인](essay-group-1a-20261025.md) 유지. Owner 조사자료는 대학/학년도/회차/대·소문항/실제답안단위/입력방식 대조용이며 채점근거는 공식자료만 사용한다. 조사와Registry 불일치는 자동덮어쓰기·새ID생성 없이 공식자료로 확인한다. 2027안내·모의를 과거 실제기출에 소급하지 않는다. 회차최초1Credit·기존무료0·미제출문항후속신규회차1Credit·History보존.


## 2026-10-25 — 1-A 전체 회차 연결 우선 및 승인된 중앙 묶음

[1-A SQL 승인 원칙](#2026-10-25--owner-복귀-sql-개별-승인-복원)을 유지한다. Owner는 중앙·성균·경희의 준비된2022+ 전체 시험 회차 공개를 유일한 성과 단위로 재확인했다. 문항별 가상답안/Provider 반복/표현 완성도 검수는 중단한다. 기존 공식 근거·전체 답안단위·ID·PDF·Worker입력·Credit/History 계약을 자동 검사하고 정상 회차를 묶음 연결한다. 문항 수 차이는 부모/소문항/답안단위부터 구분한다. APP UI/빌드 중단, 기존 버전 미지원은 호환성 GAP으로 기록한다. 권한 정책 변경은 별도 승인 대상이며 Owner가 인문3회차 및 중앙인문10회차의 정확 문제PDF SELECT 포함 SQL을 각각 승인했다. 삭제·기존 기록 변경·타 대학 확대 승인이 아니다.

## 2026-10-25 — 대학 카드 공개정책과 실행승인 분리

Owner는대학카드의활성표시를기존서버공개정책으로결정하고,평가Worker초기화에의존하지않도록지시했다. 확인중/공개/미공개/조회실패를구분하고실패를미제공으로표시하지않는다. 실제제출의기존권한·실행승인·Credit/History계약은보존한다. 앞선1-A전체회차공개결정을유지하며새시험공개권한추가가아니다. [구현·운영검증](essay-group-1a-20261025.md#2026-10-25-대학-카드-공개-상태-안정화).

## 2026-10-25 — 전체 대학 STANDBY와 Owner QA 분리

기존 회차 연결 결정의 최신 우선 정책: 개발팀은 전체 문항·PDF·입력/저장·공식 근거·Registry·기존 Worker/승인 연결을 완료하고 STANDBY / OWNER QA PENDING으로 보고한다. 실제 평가 호출·가상답안·문항별 품질 검수를 준비 조건에서 제외한다. Owner가 임의 검수하고 지정한 오류만 최소 수정한다. 기존 서버 승인/유료 공개/Credit/History 보존, 강제버튼활성화 금지. 모든 대학/유형 공통이며 실행 순서는 중앙인문→Owner확인→중앙경영경제→경희→성균이다. [공통 정책](essay-batch-service-20261023.md#2026-10-25--전체-대학-standby-공통-정책).

## 2026-10-25 — 경희·성균 연속 STANDBY SQL 사전 승인

기존 [전체 대학 STANDBY 정책](essay-batch-service-20261023.md#2026-10-25--전체-대학-standby-공통-정책)의 실행 순서를 경희인문·체육→경희사회→성균언어로 지정한다. Owner는 해당 범위의 기존자료·필요신규Registry·revision·Worker·정확PDF 접근·공개승인 SQL을 사전검사/적용/사후검사 조건으로 Codex 직접 실행 승인했다. 단계별 재승인 대기 없이 정상회차를 연결한다. 학생데이터삭제·Credit/Ledger/결제변경·광범위권한변경·기존정상실행정책변경은 제외. Provider호출/가상답안/APP빌드0 원칙, 실제평가는Owner QA. [실제 반영·보류](essay-group-1a-20261025.md#경희-신규10회차-운영-연결).

- 2026-10-25 Owner 최종범위: 기존 STANDBY 원칙으로 성균PDF·한양인문/상경만 처리 후 종료. 한양 Registry/공식근거/runtime/정확PDF권한/공개 SQL 제한승인; 학생ID·Credit·History 변경불가. Provider와APP빌드0, 상경수리미연결은보류. [적용결과](essay-group-1a-20261025.md#2026-10-25-최종-범위--성균-pdf-수정한양-standby).


## 2026-10-26 — 상경 정책 분리와 고려 업데이트

Owner는 인문사회/상경/자연의예의 논리적 정책 경계를 구분하되 기존 Essay·Math와 공통 회차1Credit·History를 유지하도록 지시했다. 기존 혼합형 계약 폐기·대규모 재설계는 금지한다. 고려 신규 자료 연결 및 한양·서강 대표 실전검증만 진행하며, 사진 내용은 Owner만 확인한다. 운영 SQL은 기존 승인 범위 밖이면 별도 승인받는다. 진행 직후 UI는 오후 Owner 지시 전 보존한다. [실행 상태·기존 정책 연결](commerce-korea-20261026.md).


## 2026-10-26 — 첨삭 시험 재진입 선택

기존 완료 결과 자동 이동 원칙은 새 요청 완료 시에만 적용한다. 시험 재선택 시 exact exam ID의 기록 확인/독립 새 작성 모달을 제공한다. 새 작성1Credit과 기존 결과의 무료 재작성0Credit은 분리하며 미제출 초안·평가·성장 이력을 보존한다. [구현·보존·복구](essay-web-studio-ui-20261026.md#2026-10-26--기존-첨삭-시험-재진입과-독립-초안).

## 2026-10-26 — 전체 대학 브랜드 색상 근거 구분

기존 화이트 히어로 결정을 42개 Catalog에 확장한다. A공식HEX/B공식RGB환산만 공식 포인트로 적용, C Pantone/D색명/E미확인은 임시 UI 색상과 분리한다. 조사표 충돌 시 공식 원문 우선이며 Manus도 원문 대조한다. 공통 컴포넌트+설정만으로 확장하고 학생 데이터·서비스 승인·APP을 변경하지 않는다. [구현·근거](university-brand-hero-20261026.md).

## 2026-10-26 — WEB 답안 사진 입력 단일화

PC·모바일·태블릿 WEB은 ‘답안 이미지 첨부’만 제공한다. 별도 촬영 버튼은 제거하며 APP의 기존 Native 촬영·첨부는 유지한다. 기존 사진·순서·추출·학생 확인 계약 불변. [기존 입력 UI 결정의 후속 적용](essay-web-studio-ui-20261026.md).

## 2026-10-26 — 논술 성장과 기록의 두 경험

Owner 확정: 개인 LAB은 성장 우선, History는 목록+동일 상세 결과. 기존 결과 URL/ID와 재작성 계약 유지. 비교 가능한 저장 결과만 사용하고 대학 간 평가 단계 합산·가짜 성장 지표 금지. [구현·검증](essay-growth-history-ui-20261026.md).

### 2026-10-27 — 성장 그래프 공통 표시 정책
Owner 최신 지시로 기존 최초·최신 비교를 확장: 1회 막대, 2회 비교 막대, 3회 이상 기본요약+펼침 전체 이력 꺾은선. 같은 기준/척도만 비교, 누락 보간 금지, 하락 보존. 기준ID별 짧은 표시명은 원문과 분리하고 불명확한 명명은 검수대기. 이용 정책 변경 없음. [기존 정책 연계·운영 범위](essay-growth-history-ui-20261026.md#2026-10-27--공통-성장-그래프-이력표시명).

### 2026-10-27 — 자연계열 등록 목록과 실행 승인 분리
등록된 자연계열 시험은 학년도·계열 선택에 노출한다. AI 첨삭은 기존 보류, PDF는 기존 공개 권한 유지. 미등록 시험 생성·버튼만 강제 활성화 금지. [공통 구현·근거](essay-all-university-standby-20261026.md#2026-10-27--자연계열-시험-목록과-첨삭-공개-분리).


## 2026-10-29 — APP 결과·기록·성장 통합 정리

[기존 성장/학습 회차 정책](essay-growth-history-ui-20261026.md)을 유지하며 APP 성장 목록은 무한 스크롤 대신 시험5개 이전/다음 페이지, 페이지별 최신1개 기본 펼침·동시에1개만 펼침으로 변경한다. 전체조회 미확인 시 전체페이지 수를 추정하지 않는다. 결과 펼침 카드는 원문1회 표시, 시험명 중복 제거, 개별 결과 성장공유 제거/PDF 유지. 기록의 유료후속도 학습 회차 기준 재첨삭 필터. Native UI·Credit/History/평가기준 불변. [범위·구현·검증](app-lab-refinement-20261029.md).

### 2026-10-29 — APP LAB 디자인 보완

위 결과/기록/성장 정책을 유지하고 Owner 시안은 시각 참고로만 사용한다. LAB 카드radius14·화이트/연한border·네이비 선택면·#FFAC14 강조. 장문은 왼쪽, 휴대폰 큰 글씨는 세로 그래프, 충분한 가용폭에서만2열. 평가 수치/문구를 시안으로 대체하지 않으며 전역 테마·계약은 불변. [구현 및 시안과의 차이](app-lab-refinement-20261029.md#owner-디자인-addendum--2026-10-29).

## 2026-10-30 — 빌드28 후속: 성장 페이지 펼침 정책 보완

Owner 10/29 실기기 후속 지시로 위 10/29의 “페이지별 최신1개 기본 펼침”을 대체한다. 최초1페이지 진입만 최신1개 펼침, 모든 이전/다음 전환은 전체 접힘, 이후 사용자가 직접 펼친 카드만 펼침. 5개페이지·학습회차·동일기준 비교는 유지. 종합단계는 실제 저장 계약이 있을 때만 표시하며 항목평균으로 만들지 않는다. [원인·검증·기존 정책 연결](app-device-followup-20261030.md).

## 2026-11-01 — Beta entry is read-only; allowance at submission

Owner TASK14-B addendum: beta introduction/start must not grant or spend Credit. Start authenticates and reads availability; display dismissal changes only the modal preference. Existing server-owned daily limit, KST reset, 2026-11-11 00:00KST cutoff and signup/paid isolation remain. Reuse the existing daily allocator only in initial submission, preserving quote consent and idempotency. [Contract and preservation review](essay-beta-daily-v2.md#task14-b-onboarding-addendum--2026-11-01).


## 2026-11-02 — November release and paid transition priorities

Owner RELEASE STRATEGY UPDATE fixes the beta cutoff at **2026-11-11 00:00 KST**, with no extension. Preserve [daily beta contract](essay-beta-daily-v2.md) and [existing commerce/type boundaries](commerce-korea-20261026.md). Store review submission remains immediate P0 and must not wait for additional features. Humanities stability, commerce/social and mathematics development, paid Credit/payment validation and November11 paid transition preparation are parallel product priorities, not authorization to enable unverified types or production payments. Keep official university criteria and type-specific evaluation boundaries; unverified types display 준비 중. Enable verified types sequentially only under the applicable Owner production activation approval; preserve existing free/purchased Credit policies. Development completion and paid activation are separate gates. Owner target is verified paid types from November11 and expanded coverage before the stated November19 examination period; this records the Owner planning dates, not external calendar verification.
## 2026-11-02 — 전용 결제 심사 권한

기존 REVIEW/TEST 결제를 payment@legendstudy.com의 인증된 user_id에만 허용한다. 기존 review@와 분리하고 admin권한은 부여하지 않는다. 기존 /pricing/·가격·TEST_RECORDED·미지급 정책과 일반사용자/관리자 HOLD 유지. 서버 전용 UUID allowlist를 payment_review 권한으로 재사용하며 이메일·클라이언트flag는 권한근거가 아니다. 심사종료 시권한회수/TEST경로·기록보존. LIVE는 별도Owner승인 전금지. [기존 결제계약을 계승한 TASK17](payment-app-foundation.md#task17-payment_review-전용-계정--2026-11-02).

## 2026-11-02 — Toss 최종심사 WEB 이용권·기존 review 계정

앞선전용결제심사권한결정의계정을review@legendstudy.com으로대체한다. 인증된기존user_id만TEST허용,일반/관리자HOLD. WEB결제관련사용자명칭은이용권,구매횟수만큼논술첨삭임을명시한다. 사용자노출상품명·설명에AI를붙이지않는다(Owner재확인;앞선AI표현은Agent의잘못된확대해석). APP/DB Credit구조·가격·지급정책변경없음,LIVE금지. [기존계약을계승한최종심사준비](payment-app-foundation.md#task17-toss-최종심사-준비--2026-11-02-오후).


### 2026-11-02 — WEB 이용권 명칭 전체 통일

[최종심사 명칭 결정](payment-app-foundation.md#task17-toss-최종심사-준비--2026-11-02-오후)을 WEB 전체로확장. Owner가관리자제외를철회하여관리자도이용권으로통일한다. APP/DB/내부식별자/기존거래원문은변경하지않으며금액·지급·LIVE HOLD정책불변.

## 2026-11-02 — 논술·수학 Provider 키 분리

Owner 확정: 논술 LAB `ESSAY_PROVIDER_KEY`와 수학 분석 `MATH_PROVIDER_API_KEY`는 별도 키로 운영한다. 기존 운영 Secret은 변경·삭제하지 않는다. [기존 TASK16-B 격리 정책과 실제 검증](task16b-commerce-social-integration-20261102.md#2026-11-02--수학-전용-provider-e2e-pass)을 계승하며, 키를 채팅/로그/Git/보고서에 출력하지 않는다. TEST 성공은 운영 활성화 승인이 아니다.

## 2026-11-02 — TASK16-C 인식·스캐폴딩 우선

Owner는 신규 엔진 대신 손글씨·수식 인식/학생확인, 단계별 오류, 점진 힌트·수정 비교, 정확한 수식/표/그래프 시각화를 우선한다. [기존 필수 코칭 결정](math-technical-review-20261026.md#2026-10-27--owner-필수-후속-ai-풀이-코칭성장)을 계승한다. 기존 통과 검증은 반복하지 않고 실제 구현과 품질 검증을 구분한다. AI 생성 이미지는 수학적 정답 근거가 아니다. [구현·검수·미완료](task16c-math-recognition-scaffolding-20261102.md), 운영은 Owner Preview 검수 후 별도 결정한다.

## 2026-11-02 — TASK16-E 원본 확인과 정답 공개

Owner 확정: 높은 인식 신뢰도는 원문 일치 보장이 아니다. UNCERTAIN을 임의 보충하지 않고 기존 Math 확인본 구조로 학생 확인을 거친다. 정답·완성 풀이 포함 출력은 학생의 명시적 공개 요청 뒤 표시한다. 기존 엔진/History를 재사용한다. [TASK16-E 구현과 남은 서버 공개 계약](task16e-recognition-disclosure-p0-20261102.md), [기존 수학 코칭 정책](math-technical-review-20261026.md). 운영 활성화 승인은 포함하지 않는다.


## 2026-11-02 — TASK16-F Native Academic Purple / 공통 공개 계약

[TASK16-C/E 결정](task16e-recognition-disclosure-p0-20261102.md)을 계승한다. Owner 최종 명세는 Flutter Native 수학 화면에 Academic Purple을 적용하며 WEB UI는 별도 작업이다. 최대 5개 실제 개선 과제, 기본 개념 탭, 학생 확인과 명시적 전체 풀이 공개를 제공한다. 임의 점수/완성도는 금지한다. 공개 제어는 UI뿐 아니라 WEB/APP 공통 서버 응답에 적용해야 한다. 이용권 1개+무료 1회 반복, 기존 14일/베타 종료 정책을 유지하되 운영 금융 로직 변경은 별도 승인한다. 기존 History/엔진 재사용, 별도 worktree, APP1.0.1(41) 및 운영 보호. [구현·후보·남은 검증](task16f-native-math-ux-20261102.md).


## 2026-11-02 — TASK16-G 디자인 PASS / 학습 루프 통합

Owner가 [TASK16-F Native UI/UX](task16f-native-math-ux-20261102.md)를 PASS 처리했다. 현재 Academic Purple 화면을 유지하고 디자인 개편하지 않는다. 서버 공개 제어·반복 1유료+1무료·같은 History·시험 단위 차감·실제 TEST 제출을 [TASK16-G](task16g-learning-loop-20261102.md)에서 통합한다. 무료는 각 유료 사이클 완료 후 14일/기존 베타 종료 제한, 중복 차감 방지. 운영 DB/Credit/Ledger/결제/릴리스 적용은 별도 승인이다.


## 2026-11-03 — TASK16-G Mobile First / TASK16-H WEB 분리

[기존 F 승인·G 학습 루프 결정](#2026-11-02--task16-g-디자인-pass--학습-루프-통합)을 유지한다. G는 모바일 실제 학습 루프와 E2E를 우선하며 디자인 개편하지 않는다. G 완료 후 H에서 원본 답안·첨삭 결과·기본 개념 동시 비교 PC 전용 WEB UX, LaTeX 수식 표시와 오류 영역 연결을 개발한다. G에서 공통 Backend/평가/History/이용권/재첨삭 계약 및 APP↔WEB 제출 조회를 정리한다. 별도 시스템을 만들거나 G 범위를 PC 레이아웃으로 확대하지 않는다. Owner 검수 전 운영 활성화 금지. [재개 체크포인트](task16g-learning-loop-20261102.md#mobile-first-결정-및-작업-중단-체크포인트--2026-11-03).

## 2026-11-03 — TASK16-G 기능 승인 / 품질 및 H 준비

Owner는 `b52ab42` Simulator 신규 사진·실제 평가·무료 재첨삭·History를 기능 PASS로 인정했다. 전체 품질/운영 활성화 승인은 아니다. [Mobile First/H 분리](#2026-11-03--task16-g-mobile-first--task16-h-web-분리)를 계승해 이번 H 범위는 공통 데이터 계약과 좌측 원본·중앙 결과·우측 개념/힌트/해설 PC UX 준비다. 기존 실제 결과 재사용, Provider 최소화, TEST만 사용한다. [품질·착수 조건](task16g-quality-closeout-task16h-preparation-20261103.md).

## 2026-11-03 — TASK16-H WEB 구현 승인

[기존 Mobile First/H 분리](#2026-11-03--task16-g-mobile-first--task16-h-web-분리)를 계승하여 Owner가 G `bdfea00` 기준 WEB 구현을 승인했다. Academic Purple과 PC 원본/결과/개념 3열→2열→1열, 동일 Backend·공개·History·반복 첨삭 계약을 사용한다. 평가 엔진/운영 LAB/금융/APP 릴리스는 변경하지 않는다. OCR·품질·혼합형 PARTIAL 및 운영 HOLD는 유지한다. [구현·검증](task16h-web-math-ux-20261103.md).

## 2026-11-03 — TASK16-I 통합 품질 검증

[H 승인](#2026-11-03--task16-h-web-구현-승인)을 계승하여 Owner가 실제 APP/WEB 학습 루프·혼합형·OCR/첨삭 품질 검증을 승인했다. Academic Purple과 구조를 유지하고 새 엔진 없이 기존 TEST·공식 자료·성공 결과를 재사용한다. 실제 Provider와 이용권 결과를 분리하며 운영 DB/Auth/금융/WEB/APP 릴리스 변경 및 운영 활성화는 승인하지 않았다. [A–J 결과와 차단](task16i-integration-quality-20261103.md).

### TASK16-I 기능 인정과 Owner 품질 검수

Owner는 실제 통합 E2E의 기능 PASS를 인정하되 전체 품질과 운영 활성화 HOLD를 유지했다. 기존 결과·원본 비교·학습 단계·혼합형·신규 제출/무료 재첨삭의 [검수 경로](task16i-owner-review-20261103.md)를 준비하고, 이미 확인된 결함과 Owner 판단 항목을 분리한다. 후속 품질 개선 범위는 Owner 검수 이후 확정하며 디자인/엔진 재설계나 운영 적용 승인으로 해석하지 않는다.

## 2026-11-03 — TASK16-J 출시 준비로 전환

[I 기능 인정과 품질 검수](#task16-i-기능-인정과-owner-품질-검수)를 계승한다. Owner는 수리·상경 핵심 기능 개발을 일단 마무리하고 실제 학생 이용·출시 차단·필요 연결 검증을 우선한다. 디자인/엔진 재설계 없이 기존 PASS를 재사용하며 Simulator를 실기기 PASS로 취급하지 않는다. 하루1회/00KST/이월0·11월11일00KST 종료, 유료1+무료1 반복·무료14일 및 베타 종료 제한은 유지한다. 운영 DB/Auth/Credit/Ledger/결제/WEB/APP1.0.1(41) 변경과 활성화는 별도 승인 대상이다. [출시 판정·TEST 접근·미완료](task16j-beta-release-readiness-20261103.md).

## 2026-11-03 — TASK16-K 수리·상경 베타 준비

Owner는 다음 WEB/APP 업데이트의 수리·상경 베타 준비를 승인했다. 기존 Registry/공식자료/평가/원장/History 재사용, 기존 공개 scope의 수리0을 데이터 부재로 해석하지 않는다. 기본 답안은 수학 문서 표시·원본 비교·학생 확인 후 평가, Academic Purple/명시 해설 공개와1/0반복·14일·11/11 00KST 종료 유지. 운영 활성화는 별도 최종 승인, 기존 APP1.0.1(41) 보존. [K 검증·적용 경계](task16k-beta-activation-20261103.md), [J 정책/환경](task16j-beta-release-readiness-20261103.md), [G 공통 계약](task16g-learning-loop-20261102.md).

## 2026-11-03 — APP 심사 수정과 베타 확장 후보 분리

Owner는 APP41을 보존한 별도 릴리스 통합을 승인했다. 후보 A는 Kakao 시스템 인증+온보딩 V2+MY 정보 보완, 후보 B는 A+수리·상경 기능이다. 기존 인문 서비스·Academic Purple 유지, A 우선 안정화, B 전체 E2E와 Owner 승인이 있어야 B 제출. 이번 승인은 운영 DB/Auth/Credit/Ledger/결제·WEB·Store 활성화가 아니다. [기존 11월 전략](#2026-11-02--november-release-and-paid-transition-priorities)과 베타11/11 종료를 유지한다. [검증·차단](app-release-integration-20261103.md).


### 2026-11-03 — 후보 B 실기기 가독성 보완

[기존 Academic Purple/F·G 구조 유지](#2026-11-02--task16-g-디자인-pass--학습-루프-통합)를 계승한다. Owner가 B49 결과 화면 표시를 확인한 뒤 가독성·버튼 간격·줄 간격·설명 강조·소제목/본문/항목 구분 보완을 요청했다. Native 표현 정리 범위로 적용하며 평가 내용·공개 정책·History·Credit 및 WEB 디자인 개편을 포함하지 않는다. [구현·검수](app-candidate-b-device-web-qa-20261103.md#b49-owner-화면-확인가독성-보완--2026-11-03). 전체 품질/출시 승인은 별도다.

후속 Owner: 원본 대조 영역은 인식 수식·본문의 길이에 맞게 크기를 조절하고 테두리를 더 선명하게 표시한다. 원본 확대와 학생 확인·수정 정책은 유지한다. [Native 적용·검증](app-candidate-b-device-web-qa-20261103.md#b53-원본-대조-높이테두리-보완--2026-11-03).


### 2026-11-03 — 수리 입력 진행·근거 가독성과 일괄 확인

[기존 후보 B 가독성 결정](#2026-11-03--후보-b-실기기-가독성-보완)을 이어간다. Owner는 인문논술 진행 바를 보라색으로 재사용하고, 모호한 버튼/0크레딧/장황한 입력 안내를 정리하며 학생 답안 근거의 문단·줄·수식 배치를 보완하도록 지시했다. B53 원본 대조 보완은 Owner PASS. 추가 일괄 체크는 정상 영역에 적용하며 불확실 영역 개별 확인/수정·별도 최종 확정은 유지한다. 원문·평가/공개/이용권 정책 변경이 아닌 Native 표현·진행 연결 범위다. [B54 구현/검증](app-candidate-b-device-web-qa-20261103.md#b54-답안-확인진행-표시결과-근거-정리--2026-11-03).

Owner 후속: `전체 내용 확인`을 누르면 가능한 영역을 일괄 체크하고, 제외된 필수 확인 영역의 번호를 알려준다. 반복 실행으로 기존 확인을 해제하지 않으며, 미식별 내용 수정과 원본 기호·값 대조를 구분한다. 번호는 기존 영역 순서를 사용하고 해당 원본 대조 위치로 연결한다. 최종 전사 확정/평가 요청은 별도 동작을 유지한다. [B55 원인·수정·검증](app-candidate-b-device-web-qa-20261103.md#b55-일괄-확인-동작필수-영역-번호--2026-11-03).


후속 정정 — B56: Owner는 일괄 확인이 미체크 번호 안내가 아니라 **읽힌 영역의 모든 미체크 항목을 한 번에 선택하여 답안 확정 가능한 상태로 만드는 동작**임을 명시했다. B54/B55의 `uncertain=true` 전체 제외·별도 최종 체크 유지 해석을 대체한다. `전체 내용 체크`는 읽힌 기호·값 대조 대상도 함께 확인한다. 비어 있거나 미인식 내용이 남은 영역만 제외해 번호를 알리고, 없으면 최종 동의도 체크해 `답안 입력 완료`를 활성화한다. 저장/평가/차감은 자동 실행하지 않으며 기존 버튼·서버 계약을 사용한다. 원문/uncertain 플래그를 지우거나 값을 추정하지 않는다. [B56 구현·검증](app-candidate-b-device-web-qa-20261103.md#b56-owner-정정전체-내용-체크--2026-11-03).


후속 확정 — 학생 답안 근거 표시: Owner는 TEST56에서 긴 답안 근거의 펼침/끝까지 읽기/접기, 문단·줄바꿈·수식 구분과 개선 과제 복귀를 PASS 처리하고, “추가 데이터가 더 들어오면 점차 개선”하는 방향으로 확정했다. [기존 후보 B 가독성 결정](#2026-11-03--후보-b-실기기-가독성-보완)을 이어 현재 표시 구조를 유지한다. 이 부분의 즉시 추가 개편은 종료하고 이후 축적된 실제 사례로 점진 개선한다. 신규 데이터 수집/Provider 호출/운영 활성화를 별도로 승인한 것은 아니다. [Owner 검수 범위](app-candidate-b-device-web-qa-20261103.md#b56-답안-근거-가독성-owner-pass점진-개선-확정).


## 2026-11-03 — 기존 서비스 통합·이용권 표시 통일

[TASK16-K 베타 준비](#2026-11-03--task16-k-수리상경-베타-준비)와 [후보 A/B 통합](#2026-11-03--app-심사-수정과-베타-확장-후보-분리)을 이어 Owner가 종합 보고·기존 서비스 통합·수리/상경 공개 차단 해제·배포용 빌드 진행을 명시했다. 기존 DB/평가/결제/History를 재사용하고 정확한 공식자료·문항 연결·실행 경로를 갖춘 범위를 공개한다. 이 승인과 실제 운영 적용 완료는 구분한다. Store 제출은 별도다. APP41과 기존 기록은 보존하며 베타 종료/횟수 정책은 변경하지 않는다.

추가 결정: 앱 전체 사용자 표시 `크레딧`/`Credit`을 **이용권**으로 통일하며 상품 수량은 **이용권 1개·3개·5개·10개**다. 상품 선택/구매 버튼 아래에 서버 확인 후 자동 충전·지연 문의 안내와 이용약관/환불조건 링크를 배치한다. 구매 전 링크 접근을 유지하고 내부 상품 ID·API·DB·가격·영수증 처리 계약은 변경하지 않는다. [구현·검수·빌드·적용 근거](app-math-commerce-integration-report-20261103.md).


## 2026-11-04 — APP 업데이트 확인과 정책 승인 분리

[기존 APP 통합·배포 빌드 결정](#2026-11-03--기존-서비스-통합이용권-표시-통일)을 이어 이번 릴리스에 Native 업데이트 확인을 포함한다. 진행 중 빌드는 중단하지 않고 완료·보존 후 최종 후보를 재빌드한다. iOS/Android의 실제 공개 스토어 버전·빌드를 숫자로 비교하고, 기본 OPTIONAL은 해당 공개 tuple에 대해 나중에 선택 시24시간 미룬다. 새 tuple은 다시 안내한다. REQUIRED는 Owner가 승인한 최소 버전 미만에만 적용하며 서버 실패·누락·timeout은 정상 이용을 유지한다. 로그인·온보딩은 가로막지 않는다.

운영 업데이트 정책은 초기 비활성이다. 심사·TestFlight·내부 후보는 공개 최신 버전이 아니다. 새 Migration은 먼저 작성하여 Owner 승인을 받고, 운영 DB/Auth/Credit/Ledger/결제 및 APP41은 보존한다. 실제 공개 확인과 필수 승인 근거를 별도로 저장하며 일반 사용자는 읽기 RPC만 사용한다. 기존 APP41에는 이 클라이언트 기능을 소급 추가할 수 없다. [구현·검증·제한](app-update-check-20261104.md), [후보 SQL](../supabase/candidates/app_update_policy_20261104/README.md).

후속 범위 승인(2026-11-04): Owner가 “업데이트 정책 TEST 적용은 승인”으로 기존 비활성 SQL의 격리 TEST 설치를 허용했다. 운영 적용·공개 버전 등록·필수 업데이트 활성화로 확대하지 않는다. [실제 적용·검증](app-update-check-20261104.md#2026-11-04--owner-승인-후-격리-test-비활성-적용).


## 2026-11-04 — Store 배포는 Owner 직접 실행

이전 APP58 업로드 승인은 Owner 최신 역할 정정으로 대체한다. Codex는 APP 개발·통합·빌드·서명/인증 검증·Backend 연결·산출물/절차 인계까지 담당한다. Store 업로드·심사 제출·최종 게시를 별도 명시 요청 없이 실행하지 않는다. APP41/58 산출물 보존, 수리·상경 운영 연결은 기존 확대 지시에 따라 계속한다. [APP58 인계](app58-store-handoff-20261104.md), [통합 정책](app-math-commerce-integration-report-20261103.md).


## 2026-11-04 — 학습용 5단계 평가 도입 승인

Owner는 [기존 종합 수치 금지](final-feedback-ux-refinement-20261031.md)의 제한을 **근거를 갖춘 학습용 5단계**에 한해 변경했다. 공식 점수·합격 가능성과 명확히 구분하고 대학별 기존 기준을 우선한다. 근거 부족 시 판단 보류, 과거 평가 소급 변경 금지, 최초/무료 재첨삭 변화 비교와 인문 UX 일관성을 유지한다. [계약·단계 앵커·보존 검토·검증 게이트](learning-completeness-policy-20261104.md). 도입 승인은 임의 별점 산정이나 운영 검증 완료를 뜻하지 않는다.

## 2026-11-04 — TASK16-L 학습 완성도 저장·비교
[기존 5단계 정책](learning-completeness-policy-20261104.md)을 새 평가 저장·History까지 연결한다. 과거 소급 생성 금지, 같은 공식 기준/정책의 실제 최초·재첨삭 관계만 비교. 관리자 전면 UI는 후속. [검증·운영 승인 경계](task16l-learning-persistence-history-20261104.md).

## 2026-11-05 — TASK19 등급컷 원점수 우선·기존 게시글 우선
Owner는 기존 LegendStudy 게시글을 우선 구조화하고 부족한 경우만 외부 공식 자료를 보완하도록 확정했다. 원점수(범위 포함) → 표준점수 → 자료 없음 순서, 원점수/표준점수 필드 및 추정/확정 상태 분리, 미확인값 NULL. 기존 시험/과목 Registry 재사용, 자료·학습 탭 동일 조회, 과거 채점 결과 소급 변경 금지. 학년도2024~26의6·9·수능 및2027의6·9 총11시험. 2027수능 제외. [기존 Mock 기준](day-8-d3-grade-result.md)을 변경하지 않는 [구현·보존 검토](task19-lab-ux-grade-cutoff-20261105.md). 운영 DB 적용과 Store 제출은 별도 승인이다.

## 2026-11-05 — TASK19 학생용 등급컷 간소화
Owner는 원점수 자료에 등급·원점수만, 표준점수 전용 자료에 표준점수·추정 원점수를 표시하도록 정정했다. 자료 상태/확정 여부 미제공/보조 표준점수 UI는 제거한다. 출처 기록은 내부 보존하며 미확보 추정값은 생성하지 않는다. [기존 결정의 UI 정정](task19-owner-ui-followup-20261105.md).

## 2026-11-05 — TASK19 과목군 비교·인라인 조회
Owner는 국어2/수학3/영어·한국사2/과탐Ⅰ4+Ⅱ4/사탐 여러 과목을 같은 화면에서 비교하도록 확정했다. 학습 공식기출 안의 ‘등급컷 확인’에서 시험을 선택하면 표가 즉시 열리며 과목군만 변경한다. 기존 개별 선택과목 선택 단계는 비교 조회에서 제거한다. 채점·성적 입력·점수 계약은 유지한다. [실기기 후속](task19c-device-verification-20261105.md).

## 2026-11-05 — TASK19 유사 시험 참고 원점수
Owner 승인: 해당 시험 출처 추정값과 다른 시험 기반 참고값을 구분한다. 후자는 ‘유사 시험 참고 원점수’·기준 시험명·범위로 표시하며 실제 등급 판정에 쓰지 않는다. 기존 실제 원점수와 과거 성적 보존. [산출 규칙·구현](task19-owner-ui-followup-20261105.md#2026-11-05--유사-시험-참고-원점수-승인구현).


## 2026-11-11 — APP67 학습·학교 순위·친구 초대 통합

Owner 작업02는 기존 Native 타이머를 유지하고 WEB 학생 RPC를 APP에 통합한다.
학교 순위 기본은 all/participation, 다른 학교 인원은 **, 시간 공개는 서버 3명 기준이다.
공유는 가입 전환이 아니며 학교는 자동 변경하지 않는다. 누적 시간/지원 중복 SQL은 후보만
작성하고 운영 DB·WEB·스토어 적용은 금지한다. 기존 [Study](study-v1.md),
[장기 데이터 보존](longitudinal-learning-admissions-data-strategy.md) 결정의 후속이다.
[구현과 검증 경계](app67-learning-integration-20261111.md).

## 2026-11-11 — 작업02 운영 승인·작업03 조사 분리
Owner가 누적·지원중복 두 함수 적용과 APP 누적 연결을 승인했다. 이전 작업02 운영 금지는 이 범위에서 해제한다.
작업03 정답/등급컷은 실제 커버리지 보고 선행, 운영 DB/RPC 변경 금지·미검수 채점 공개 금지다.
[후속 기록](app67-learning-integration-20261111.md), [조사](task03-mock-five-year-audit-20261111.md).

## 2026-11-11 — 작업03 연도 확정
Owner: 2022·2023학년도6·9월·수능6시험 추가, 기존2027학년도6·9월 유지. 완결5개년2022~2026의15시험과 추가2시험 총17개. 미시행2027수능 제외.

## 2026-11-11 — 작업03 단답형·검수·오답노트 계약

기존 MCQ/v1·immutable key/attempt 계약을 유지하며 mixed-v2의 수학 단답형,
공식 복수정답·정정·배점 검증을 추가한다. READY만 채점; PARTIAL/NOT_READY 비활성화.
추가2022/2023·기존2024~2026·2027범위는 위 연도 확정 결정 유지. 없는 값·단원 추정 금지.
오답노트는 사용자/시험/선택과목/문항/답안/정답/정오/배점/획득점/출처 계약 검토만 진행,
UI/유료 구독은 제외. 운영 DB/RPC 변경·스토어 제출 금지.
[구현 및 보존 검토](task03-mixed-scoring-20261111.md).

## 2026-11-11 — 작업03-B 검증된 과목만 공개 후보

[기존 작업03 검수·오답노트 계약](task03-mixed-scoring-20261111.md)을 유지한다.
Owner는 LegendStudy 자료를 활용한2025수능 잔여 검수·별칭/코드·원점수/백분위 검수와
승인용 SQL 준비를 지시했다. 미검증 과목은 NOT_READY, 기존 READY/ID/참조 보존,
운영 DB/RPC 변경·스토어 제출 금지, 완료 후 별도 승인 요청이다.
[검수 결과·운영 후보·미확정 분리](task03b-ready-candidate-20261111.md).


## 2026-11-11 — 작업03-C 검증 범위 운영 적용 승인
[03-B 결정](task03b-ready-candidate-20261111.md)을 이어 Owner는443키/11,170문항/1,029참고행과
396READY과목 공개·운영 검증을 승인했다. PARTIAL12/NOT_READY9 제외, 기존2,457행/권한/원장 보존.
검증용계정은 Owner 지정 review 계정이다. 실제JWT/기기 검증과 DBrole 검증을 구분한다.
스토어 제출은 미승인. [운영 결과](task03c-production-rollout-20261111.md).

## 2026-11-11 — 학생용 모의고사 결과 간소화
Owner는 [D3 결과](day-8-d3-grade-result.md)의 상세 출처·서버/공식성 설명과 중복 Home/Study 액션을
학생 화면에서 제거하도록 정정했다. 원본 근거는 보존. 점수/정오 요약 배너, 답안은 별도 화면,
정오 색상+문구, 원본 제목은 보존하고 짧게 표시한다. 공부시간3항목도 색·경계 구분.
예상 등급은 [TASK19 결정](task19-owner-ui-followup-20261105.md)을 조사해 대안을 보고한다.
현재 요청은 자료 없는 임의 표준점수 생성이나 운영 SQL 변경 승인이 아니다.
[구현·대안·보존 검토](task03-result-ux-20261111.md).


## 2026-11-11 — 연습 결과 예상/추정 등급 표시
Owner는 APP73 후속으로 원점수 컷이 있으면 “예상 등급”, 없으면 참고 원점수로 “추정 등급”을
표시하도록 지시했다. [TASK19 비교표](task19-owner-ui-followup-20261105.md)의 원본 불변 원칙을 유지하고
학습용 별도 파생 표시를 추가한다. 같은 시험/과목/선택과목 검수 원점수 우선,
비교 시 같은 과목/선택과목·시험 종류/월의 검수 자료 범위와 비교 근거를 사용한다.
표준점수 임의 역산과 원본 grade 소급 변경 없음. [범위·방법·보존·한계](task03-result-ux-20261111.md#app74-후속--기본-선택가독성예상추정-등급).

## 2026-11-11 — 홈 편집 위치와 카드 간격

Owner 작업04-C 첨부 화면 후속: 홈 편집은 알림과 나란히 배치하고 카드 간격을 동일하게 한다. [홈 개인화](home-personalization-and-events.md)의 명시적 저장/안정 card_id 정책을 유지한다. 구현은 알림 왼쪽 접근성 이름 ‘홈 편집’ 아이콘과 표시 카드 사이16dp 공통 간격이다. 카드 순서·표시 선택의 자동 변경/자동 저장은 없다. [구현·검증](task04c-home-production-20261111.md#홈-ui-변경).

## 2026-11-11 — 개인 알림 조회 상태와 공지사항 독립성

[기존 공통 공지사항](notices-system.md)의 별도 목록·읽음 계약을 유지한다. Owner는 개인 알림을 Loading/Success/Empty/Error로 구분하고 정상0개만 Empty, 오류·시간 초과는 오류/다시 시도로 처리하도록 결정했다. 공지 메뉴는 알림 조회 실패 중에도 이용 가능해야 한다. 자동 시간 경과를 빈 목록으로 처리하지 않는다. 이번 범위는 앱 안정화이며 운영 DB/RPC 변경은 금지한다. [구현·실제 운영 상태](notification-loading-fix-20261111.md).

## 2026-11-13 — 공부시간 과목·목표 및 학교 기준 재확정

Owner 요청에 따라 기존 공부 기록에 시작 전 선택 과목과 개인 일/주 목표를
연결한다. 과거 NULL 과목 추정0, 원본 interval 보존, 목표는 계획으로 분리.
학교 공개 기준 확인 질문에 Owner가 ‘현행 총·평균3명/참여1명 유지’를 선택해
[11/12 확정](app82-post-rc-ux-20261112.md)의 기준을 유지한다.
[실행 근거](operations-commercial-20261113.md), [학습 계약](study-v1.md).

## 2026-11-15 — 대학 소식 홈 노출 보류

Owner의 실기기 UI 검수에 따라 나의 대학 소식은 UX 개선 전 홈·홈 편집·온보딩에서 숨긴다. 저장된 관심/지원 및 홈 선택은 보존한다. [출시 QA](app-release-105-readiness-20261115.md).


## 2026-11-30 — 고1·고2 학습 강화 및 매출 전 운영비 억제

Owner는 고1·고2 중심 학습서비스 강화와 장기유료전환을 우선하며 매출전불필요한비용증가를억제한다. [기존학습·수익화로드맵](roadmap-monetization-and-in-app-learning.md)과 [제품범위](product-scope.md)의 후속방향이며 신규기능구현승인은아니다. **Supabase PITR월$100 도입보류**, Mac정리CLOSED. 이번은운영검증·기존APP89준비·공식Wiki통합만승인; DB/배포/인증임의갱신/실거래/첨삭실행/무료지급/스토어제출금지. 가입속도둔화·고1/고2꾸준한가입·유료실적0은Owner보고이며계측으로확정하지않는다. [실제인증·첨삭대조](finance-auth-renewal-20261117.md#2026-11-30-개발-재개-읽기-검증).


## 2026-11-30 — 고1·고2 학생 활성화와 통합 알림센터 우선순위

Owner는고1·고2의실제학습·재방문·장기이용을위해배지와통합알림센터의우선순위를상향했다. 실제학습소급인정·중복방지·기존획득시점/이력보존·미획득진행률·지급알림연결을요구한다. 기존행동/성장분리와합격예측금지를유지한다. 배지25개조건은승인후보이며이번지시로확정되지않는다. 공지/서비스소식을첫화면에직접표시하고개인알림실패와독립한다. 이번범위는복원·진단·계획/Claude검토범위이며DB변경·배포·신규지급은승인하지않았다. [기존배지설계](study-badge-system-v1-design.md), [기존알림문서의재진단](notification-loading-fix-20261111.md).


## 2026-12-01 — 학생 활성화 Precision Neon 방향 및 구현 승인

Owner는 기존 선형 아이콘/Glow안을 DESIGN_REJECTED로 정정하고 ChatGPT 제공 Concept A Precision Neon 원형 메달·숫자 중심 방향을 DESIGN_DIRECTION_APPROVED로 지정했다. 이미지의 숫자/등급/조건보다 공식 Catalog를 우선하며25개 개별아트와미확정정책은별도승인. 기존고유심볼/등급별외곽형태의무는이번방향으로대체. 학생활성화프로젝트한정ChatGPT기획/아트디렉션,Codex자산·엔진·Native구현,Claude사용성·정합성·코드리뷰. PHASE1실제자산·Flutter렌더·Catalog검수부터진행하며운영DB/지급/출시별도승인,APP89보존. [구현근거](student-activation-ui-20261130.md#2026-12-01-precision-neon-phase-1-실제-구현).


## 2026-12-02 — 배지 독립 진입 및 전용 다크 테마

Owner 결정: 배지는 MY 하위 전용이 아닌 독립 `/badges` 성취 페이지다. 홈 상단 순서는 알림→배지→홈 편집으로 하며 이전 홈 편집/알림 배치의 이 부분을 대체한다. MY·홈요약·축하·통합알림은 같은 페이지/상태를 재사용한다. 배지 페이지/상세는 차콜 다크, 나머지 앱 테마는 유지하며 복귀 시 시스템UI를 복원한다. 신규 점 해제는 성공한 획득 확인ACK, 알림 읽음과 분리한다. 기존HomeRegistry·사용자설정·Catalog25를 보존하고 활성분모를 계산한다. 대표7 개선 승인 후 나머지18 확장, 미확정 지급정책과 운영/출시는 별도승인. [구현·근거](student-activation-ui-20261130.md#2026-12-02-독립-배지-페이지-및-출시-준비).

- 12/2 최종UX 보완: 기존다크3열/배지크기보존,명칭+핵심조건만표시,상태는Semantics/상세유지. essay_growth학생컬렉션숨김을개발후보에적용하되공식CatalogHOLD유지/운영활성화아님. V2대표7승인권장≠Owner개별승인;18개리스타일은여전히승인후. [구현](student-activation-ui-20261130.md#2026-12-02-최종-디자인-ux-개선).

## 2026-12-02 Semantic Geometry 및 University Collection 동시 출시

Owner 최신 결정: 기존 APP89 승인기능+학습 Catalog25+Semantic Geometry+대학별논술배지/University Collection+통합알림센터를 같은 신규 APP릴리스 후보로 준비한다. 이전대학컬렉션후속분리안을대체한다. 학습/대학두탭·독립분모,기존UUID/획득이력보존. 서비스가능대학만출시대상후보,대학서열등급금지,공식로고복사대신독립상징재해석. 정책권장안은대학별최초유효완료1회/WEBAPP/무료유료/신뢰가능과거기록동일인정이며최종정책승인은별도. Sha/LS Monument/Legend Seal은별도특별성취후보. 자산권리·개별디자인·운영DB/지급/활성화·스토어는별도승인. [구현·서비스16대학·렌더·잔여](student-activation-ui-20261130.md#2026-12-02-v3-및-university-collection-동시-출시-후보).

## 2026-12-02 대학 심볼 배지 보류

Owner는 대표 시안 확인 후 대학 심볼 배지를 HOLD 처리했다. 현재 시안 미승인/DESIGN_REJECTED, 추가 디자인·전체 대학 확대·출시 반영 중단. 기존 후보/이력은 보존하고 재개는 별도 Owner 결정에 따른다. 앞선 대학 컬렉션 동시 출시 방향의 실행은 이 보류 결정에 종속된다. 학습 성취 배지·통합알림센터의 기존 작업은 유지한다. [보류 기록](student-activation-ui-20261130.md#2026-12-02-owner-대학-심볼-배지-보류).

## 2026-12-06 — 학습 배지 및 모의고사 성적 통합 범위

Owner는 기존 학습 Catalog25·essay_growth HOLD를 유지하고 University Collection/Evolution을 이번 출시에서 제외한다. 기존 APP89 기능·학습 배지·통합알림과 시행연도2024/2025/2026 고1/2/3 채점·등급컷·계정별 성적·수능 LAB 조회를 새 후보에 통합한다. 같은 시험·과목·선택형의 검증된 컷만 사용하며, 다른 시험의 컷 대입·기관 혼합·점수 기준 혼동·배점 추정을 금지한다. 발급 실제 등급과 예상/절대 규칙 계산값은 구분한다. 기존 원본/직접 입력/재시도 멱등성/실제 재응시 회차를 보존한다.

운영 Migration·소급·배지 지급·활성화·배포·스토어 제출은 별도 승인. [실제 구현·검증·미완료 근거](task03-result-ux-20261111.md#2026-12-06-최근-3개년-자동채점과-수능-lab-성적-통합). 이전 유사시험 참고등급 정책은 이번 신규 표시 정책으로 대체하며 과거 제출 원본은 수정하지 않는다.


## 2026-12-06 — 시험별 등급 우선순위와 검증된 자체 추정

Owner 수정: A공식 절대/B공식 원점수/C동일시험 외부 예상/D검증된 결정론적 자체 추정 순서. 같은 날 앞선 미확보 처리에서 자체 추정이 빠진 부분을 대체한다. 시험·실제 시행 맥락·학년·교육과정·과목·선택·만점·버전을 확인하고 표준점수 컷을 원점수 컷으로 사용하지 않는다. 공식/예상/추정/실제 등급을 분리하며 근거 부족은 준비 중으로 표시한다. 소수 배점은 정확 계산하며 반올림/정수화 금지. 재산출은 원본/실제등급을 보존한 버전 이력으로 추가한다. Provider 없이 학습/검증 분리된 backtest와 신뢰도/한계를 기록한다. 운영 설치·활성화·소급·지급·배포·스토어는 별도 승인. [구현·검증·전체 확대 잔여](task03-result-ux-20261111.md#2026-12-06-등급-정책-보완-및-소수-배점).


## 2026-12-07 — 배지 정책 확정과 분리된 운영 승인

Owner는 P01 유효5분/P02 KST일30분/P03 평생최초1회/P04·P05 반복달성 날짜·월·횟수기록을 승인했다. P06–P11 기존KST·union·소급·증거기반제외, P12 정당한획득보존/P13 개별무효화감사, P14·P15 검증된Essay완료·실재첨삭 인정(미연결Math/legacyHOLD), P16essay_growthHOLD/P17명칭/P18현재체계유지·실제아트Owner확인을 유지한다. [기존정책·구현GAP](study-badge-system-v1-design.md#2026-12-08--owner-정책-확정-및-운영-off-설치). P04/P05미지원은최소변경범위를보고하며반복배지·반복축하금지.

G/H 운영OFF설치·대표5명/전체paged dry-run은승인, 실제소급지급·live지급·획득알림은미승인. 삭제ACK는별도로기존스케줄정지/drain/tokenDB/검증Worker/복원/활성/관측까지승인. 배지확인ACK와구분하고강제ACK금지. 기존APP89/무료2CLOSED/대학심볼HOLD/Store별도승인유지.


## 2026-12-08 — 반복 성취 및 소급 묶음 확정

P04/P05 승인정책의최소이력보완을진행한다. 동일사용자/배지/날짜·월중복금지,일반정정은기존성취보존·감사,명시무효화만사유기록. 소급은사용자별묶음축하최대1회·개인알림최대1건,읽음과신규확인ACK분리. 추가Migration·실제지급·자동활성화는각각별도승인. 신규디자인/화면0. [구현·승인패키지](study-badge-system-v1-design.md#2026-12-08-p04p05-최소-보완-및-최종-소급-승인-패키지).

## 2026-12-08 APP90 UI 단계별 개편

Owner 첨부 지시서의 Light & Refined 네이티브 UI를 구현한다. PHASE1 공통 시스템·PHASE2 7화면 실제 Flutter 검수 후 Owner 방향 확인을 받아 나머지 화면으로 확대한다. 기존 서비스 설명·원형 배지·Catalog·데이터/정책/엔진 보존. 기존 LAB UI DONE은 기능/설명 보존 기준이며 새 명시적 디자인 범위를 막지 않는다. 가상 기능/통계는 추가하지 않는다. 기존 APP89·QA 산출물 보존, UI 개편/QA/Owner 승인 전 스토어 제출 금지. [구현과 검수](student-activation-ui-20261130.md#2026-12-08-app90-light-refined-phase-1-2).


## 2026-12-08 Claude 리뷰 제품 판단 및 PHASE3 승인

Owner는1차독립리뷰 PASS WITH FIXES를 수용하고 시험명에 없는 실제시행일/학년/학년도만표시, NULL날짜문구미복원, 원형타이머의분단위비자동Semantics, 일반light/배지독립dark유지 및회색nav배경미복원을 결정했다. 리뷰수정후PHASE3 홈/자료/학습/통계/MY를 기존데이터·메뉴보존으로 승인한다. PHASE4는실제Flutter방향검수후이며 운영지급/활성화/Store승인과구분한다. [구현·검증](student-activation-ui-20261130.md#2026-12-08-claude-독립-리뷰-반영-및-phase-3).

## 2026-12-08 Owner: APP90 PHASE4·5 범위 승인

PHASE3와 통계 개선을 보존하며 기존 하위 화면·공통 모달까지 디자인 일관성을 확대한다. 서비스 설명/기능/데이터 계약 및 독립 다크 배지는 유지. 최종 화면 Owner 승인 이후 확정하며, 이번 승인은 운영DB·배지 지급/live·스토어 제출 권한을 추가하지 않는다. [구현 증거](student-activation-ui-20261130.md#2026-12-08-app90-phase45-최종-통합-후보).


## 2026-12-08 — APP90 최종 표면 위계

Owner 통합 지시: Light & Refined 유지, 중요한 정보/클릭 카드·입력 경계는 명확히 유지하고 일반 정보는 여백·얇은 구분선 중심으로 표시한다. 테두리 보강을 모든 목록 카드의 반복 프레임으로 확대하지 않는다. 브랜드 Orange/기능 Blue 역할, 기존 서비스 설명·지급/저장 계약·독립 다크 배지를 보존한다. [최종 적용 및 검수](student-activation-ui-20261130.md#2026-12-08-app90-최종-정보-위계-폴리싱).


## 2026-12-08 Precision Neon C안 기준 및 튜브 발광

Owner는C안을기본으로선택하고기존원형/심볼/등급/조건을보존하면서중앙심볼·핵심숫자까지다층네온으로보완하도록결정했다. Tesla이미지는발광표현참고만,로고/형태복제금지. MY는밝은표면과약한주변광,독립컬렉션dark유지. 최종개선안시각확인후전체회귀/양OS빌드/기기/성능검증. 지급기록보존·임의ACK금지·실행기/cronOFF·StoreHOLD. [구현/검수](student-activation-ui-20261130.md#2026-12-08-c안-기반-다층-네온-튜브-검수).


## 2026-12-08 Precision Neon 최종 확정

Owner는 기존 원형·다층 튜브 발광·중앙 Semantic Geometry·핵심 숫자·등급색·획득/미획득 대비를 최종 채택했다. 추가 발광 탐색/메달 재설계 종료. 활성24/Catalog25·독립차콜·MY밝은미리보기 유지, 주변 타이포그래피/여백만 최소 정돈. review ACK 임의처리/추가소급 금지, 실행기·cron OFF·자동활성화 별도승인·Store HOLD. [최종 검증](student-activation-ui-20261130.md#2026-12-08-precision-neon-최종-확정-및-출시-검증).


## 2026-12-08 배지 자동 지급 운영 활성화 승인

Owner가 UI 검수 기간 OFF 지시를 해제하고 기존03/04/08 패키지에 따른 H ON·기존2분cron ON·G 신규알림전달 ON을 승인했다. 기존 학생조회/원천queue ON 유지, P01~P18 불변, 추가소급 및 review 강제ACK 금지. admin 실제ACK PASS를 보존하고 review NULL을 오류로 보지 않는다. 즉시/15분/1h/24h 관측과 중대한 오류 시 기존 비파괴 중단을 승인 범위에 포함한다. 제품59aa/서명산출물 보존, Store HOLD. [실제 적용 및 관측](study-badge-system-v1-design.md#2026-12-08-자동-지급-및-신규-알림-운영-활성화).

## 2026-12-10 수능 LAB 오답노트 Phase1

Owner는 무료 오답 관리와 premium 문항·해설 통합/재풀이를 분리하는 분석·설계를 승인했다. 기존 11월 오답 데이터 계약을 재사용한다. 원 성적 불변·멱등·반복 이력·무료 자료 접근·만료 후 기록보존·서버 구독 검증을 원칙으로 한다. 상품/가격 미정. 이번 승인은 분석만이며 DB/소급/결제/APP90 변경 권한이 아니다. [A–J 설계 및 미결 결정](task03-mixed-scoring-20261111.md#2026-12-10-오답노트-및-프리미엄-phase-1).

## 2026-12-10 오답 콘텐츠 원본 및 범위 확정

Owner 로컬원본은 읽기전용. 시행2024~2026 고1/2/3 학력평가·모평·수능, 직업탐구전체제외/외국어·한문은수능만포함. 기존운영Catalog/채점은삭제하지않는다. PDF+좌표+이미지cache C안과격리Pilot승인, 무료Phase2는독립유지. 원본/압축삭제·수정·rename금지, 파생은별도경로/Git원본금지. 문항검수·권리별도, 운영DB/소급/공개/결제별도승인. [실측·범위·후속](task03-mixed-scoring-20261111.md#2026-12-10-owner-원본-전수-조사-및-콘텐츠-pilot-1차).


## 2026-12-10 — 오답 콘텐츠 Pilot 고도화 및 무료 Phase2 병행

Owner는 기존 502 READY/전수조사를 재사용하고 미확정 매핑·누락 자료 자체 확보·로컬 검수 도구·대표 Pilot 개선과 무료 Phase2 격리 개발을 승인했다. 문항 번호/hash만으로 물리 문항을 병합하지 않으며 정확도 게이트 통과 전 전체 추출을 확대하지 않는다. PDF좌표+캐시, 권리/기술 검수 분리, 운영DB/소급/결제/공개 및 APP90 변경 금지를 유지한다. [결과·잔여](task03-mixed-scoring-20261111.md#2026-12-10-콘텐츠-pilot-고도화-및-무료-phase2-격리-후보).


## 2026-12-10 오답노트 숨김 및 명시적 삭제 계약 승인

Owner는 권고한 구분·삭제 계약을 승인했다. 복습 완료, 숨김·복원, 명시적 삭제를 분리한다. 숨긴 문항은 새 실제 응시에서 틀리면 기본 목록에 재표시한다. 명시적 삭제는 오답노트/복습 이력만 제거하고 기존 시험 성적을 보존하며, 삭제 전 attempt replay로 부활하지 않고 새 실제 응시의 오답만 등록한다. 재처리 방지용 최소 suppression marker는 유지한다. 기존 [Phase1 보존 결정](#2026-12-10-수능-lab-오답노트-phase1)을 구체화하며, [이전 후보](task03-mixed-scoring-20261111.md#2026-12-10-pilot-품질-검증-및-무료-phase2-진입-연결)의 deleted=숨김 구현을 대체한다. [구현·회귀·승인 경계](task03-mixed-scoring-20261111.md#2026-12-10-삭제-계약-승인-및-pilot-원본-대조-후속). 운영 DB 적용/소급 노출은 별도 승인이다.

## 2026-12-12 — 내신 LAB Phase 0와 셀티 HOLD

Owner는 [내신 LAB Phase 0](internal-lab-phase0-20261212.md)의 기존 자산 조사·설계·공식 Wiki commit/push만 승인했다. 성적 관리/대학별 공식 환산·근거 분석/무료 학교 기출/AI 응용 및 개인 맞춤을 기존 LegendStudy 공통 Backend 위에서 설계한다. APP Native·WEB 동일 데이터/엔진, 5/9등급 원척도 보존, 과목별1회 체험, 별도 기여 포인트 및 통합 구독 검토, 논술 첨삭권 별도 종량제 유지. 가격/포인트/체험 문항수 미확정. [기존 학업·예측 경계](roadmap-academic-analytics.md)와 [무료/유료 구분](roadmap-monetization-and-in-app-learning.md)을 계승하며 운영 Migration/배포/결제 활성화·Taxonomy HOLD 병합 금지. 오답노트 작업과 APP90 산출물 보존.

후속 Owner 결정: AWS EC2/저장소 삭제로 셀티 소스·데이터 대부분 유실 추정, Owner가 직접 백업을 찾는다. **셀티 조사·복구만 HOLD**, AWS 재가동/복구 시도 금지, 내신 LAB 개발 선행조건으로 삼지 않는다. 최신 입시제도·공식 대학별 자료로 계속 설계하고 향후 자산 확보 때 별도 재사용 검토한다. 프로젝트 전체 HOLD가 아니다.

## 2026-12-12 — 내신 Phase 1 격리 개발 착수

Owner는 [Phase0 계승 구현](internal-lab-phase0-20261212.md#phase-1-implementation--2026-12-12)의 성적 관리·학교 기출 기반·공식 환산 준비·Native UI 병행 개발과 격리 검증을 승인했다. 별도 worktree/branch, 오답·APP90 보존. 진접고/국영수사과 및8대학 2027/2028 Pilot 후보, 실제 원본 부족 시 합성 자료로 검증하되 실제 기출로 공개하지 않는다. 운영 DB/배포/공개·유료AI·포인트발행/차감·구독결제 금지, 셀티/AWS·Taxonomy HOLD 유지. 가격·포인트 정책 미확정 상태를 계승한다.


## 2026-12-12 — 성적표 표·셀 인식 우선 구현

Owner는 [Phase1 착수](#2026-12-12--내신-phase-1-격리-개발-착수)를 유지하며 완료된 Phase0 `42ef2ae5` 조사·설계를 반복하지 않고 성적표 사진 인식의 우선순위를 높였다. 단순 텍스트가 아닌 표/셀·빈칸/미이수·다중 페이지를 구조화하고 원본 대조 및 가중평균 재계산 후 확인한 값만 기존 성적 입력 경로로 전달한다. 여러 학기 동일 학생 연구 Import와 일반 학생 자동입력이 인식 계층을 재사용한다. 개발·검증은 합성/적법 비식별 fixture, 운영DB·배포·유료AI 금지 및 셀티/AWS HOLD 유지. [구현·검증](internal-lab-phase0-20261212.md#phase-1-transcript-tables--2026-12-12).

## 2026-12-12 무료 오답노트 출시 우선 및 SQL 직접 실행 위임

Owner는 기존 무료 Phase2를 출시 후보로 확정하고 완료된 검증을 재사용하며 외부 Auth/탈퇴 Worker/학습·배지 큐 및 실사용 E2E를 배포 후로 이관했다. 추가 기능/전체 리뷰/불필요한 리팩터링 금지. 최초 Owner SQL 실행 원칙은 후속 “니가 직접해”에 따라 이번 검증된 패키지의 Codex 직접 적용 예외로 대체한다. APP90 양OS1.0.8(90) 출시·이후업로드없음을 Owner가 확인, 후속1.0.9(91) 준비. 콘텐츠·프리미엄·내신 개발은 이번 무료 출시와 분리한다. Taxonomy HOLD 유지, Store업로드는Owner기존절차. [실제 적용·검증·보존](task03-mixed-scoring-20261111.md#2026-12-12-무료-오답노트-운영-적용과-app91-출시-후보).


## 2026-12-12 — 내신 Phase1 상세 명세 우선으로 순서 조정

Owner는 기존 [Phase1 착수](#2026-12-12--내신-phase-1-격리-개발-착수) 및 [성적표 우선](#2026-12-12--성적표-표셀-인식-우선-구현)의 다음 작업 순서를 변경했다. 완료된Phase0 `42ef2ae5`·기존구현후보를보존하고 **1A 전체아키텍처 / 1B DB·ERD·API·RPC / 1C 전체UI·동선의 상세 명세를 먼저 확정**한다. 명세의 Owner 검토 후 실제 Backend·제품 구현에 착수한다. 현재 실제 데이터 대량구축/학생 DB반입/운영 Migration/콘텐츠공개/유료AI/포인트·결제 활성화0.

진접고2027 대입 cohort 연구 후보: 2024고1-2, 2025고2-1·2, 2026고3-1의4학기, 고1-1미확보. 현재 원본 보존만, 전수OCR·엑셀재작업 HOLD, 기존OCR초안 운영사용금지. 적법한 미래 Import 계약만 설계하고 일반/농어촌/기회균형·실제합불/등록을 구별한다. Taxonomy15fe19c2/셀티·AWS/미승인오답코드 HOLD 및 APP90 보존은 유지한다. [A–N 상세 명세](internal-lab-system-spec.md).

## 2026-12-12 사용자 확보 우선 및 통합 프리미엄 출시

Owner는 단기 매출보다 신규 회원·활성·재방문·학습/성적 축적·학교 콘텐츠·신뢰도 확보를 우선한다. 완성된 무료 기능은 단계 출시(무료 오답노트 최우선), 수능·내신 프리미엄은 전체 통합 상품 완성 후 동시 출시하며 개별 유료 출시/상품등록/신규구독결제는HOLD. 기존 무료기능 임의 유료화 금지, 논술 유료첨삭/광고/별도Credit원장 유지. 학교기출무료·응용과목별1회체험·유효시험지기여포인트/프리미엄이용 정책 보존. APP/WEB 단일 서버 entitlement 공통화, 내신2028/5등급 상세설계·독립조사/교차검증 우선·대량구축후속. 기존 분석인프라/최소수집, 셀티HOLD·APP90/91보존·현재개발계속. 기존 정책과 충돌하면 이번 결정을 우선하며 후보의 상품경계는 통합설계에서 최종확정한다. [공식 전략](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄) · [기존 무료 출시 결정](#2026-12-12-무료-오답노트-출시-우선-및-sql-직접-실행-위임).


## 2026-12-12 — 내신 2028 중심 및 독립 교차 검증

Owner는 [상세 명세 우선 결정](#2026-12-12--내신-phase1-상세-명세-우선으로-순서-조정)을 유지하며 핵심 대상을 2028 대입/첫5등급 cohort로 지정했다. 9등급 지속 지원·척도별 입결 분리, 환산/조건/입결/예측 독립, 실제입결 전 근거기반 기능만 제공. Claude가 별도로 최신제도·아키텍처·UI를 독립 설계하고 Codex는 기다리지 않고 자체안을 완료한다. 두 결과 고정 후 교차검증/통합하며 그 전 대규모제품구현·실데이터구축·운영Migration 금지. 진접고2027은 향후연구후보 보존, DB반입/OCR재작업HOLD. [자체안·근거·비교계약](internal-lab-2028-design.md).

## 2026-12-12 APP91 출시와 내신 LAB 최우선

Owner는 APP91 1.0.9(91) 정식 출시 완료를 확인했다. [출시 기록](app-release-89-preparation-20261125.md#2026-12-12-app91-정식-출시-완료)에 반영하고 소스·산출물을 보존한다. 잔여 배포 후 검증은 별도 운영 작업이며 출시대기나 내신 설계 선행조건으로 취급하지 않는다.

신규 개발 최우선은 내신 LAB. 수능·논술 LAB은 안정적으로 운영하고 수능 문항 콘텐츠 구축은 독립 진행한다. [사용자 확보 우선·무료 단계 출시·통합 프리미엄](#2026-12-12-사용자-확보-우선-및-통합-프리미엄-출시), APP/WEB 공통 Backend·Flutter Native·공통 서버 entitlement를 유지한다. Codex는 상세 시스템/DB·ERD/API·RPC/Rule Engine, Claude는 최신 입시제도·독립 데이터 아키텍처/2028/UI·동선을 담당하며 양측 완료 후 교차 검증한다. 핵심은 2028·5등급·2022 교육과정·고교학점제·대학별 신규 평가·통합형 수능·농어촌/특별전형, 9등급 지속 지원이다.

[상세 명세 우선](#2026-12-12--내신-phase1-상세-명세-우선으로-순서-조정)과 [독립 교차검증](#2026-12-12--내신-2028-중심-및-독립-교차-검증)의 순서를 유지한다. 진접고OCR/실제학생반입/셀티복구·AWS/실제구독상품·결제 및 프리미엄 단독출시 HOLD는 해제되지 않았으며 설계 선행조건도 아니다. 공식 Wiki 기존 체계 안에서 계속하고 완료된 조사·설계를 반복하지 않는다.

## 2026-12-12 내신 LAB 설계 종료 및 실제 개발 승인

Owner는 Phase0·2028 상세 설계를 완료 기준으로 수용하고 실제 Backend/Native UI 구현을 승인했다. 기존 [명세 우선](#2026-12-12--내신-phase1-상세-명세-우선으로-순서-조정)과 [문서 교차검증 gate](#2026-12-12--내신-2028-중심-및-독립-교차-검증)는 이번 결정으로 대체한다. **CROSS_REVIEW_PENDING은 전체 구현 차단 조건이 아니다.** 전면 조사/재설계/문서 중심 교차검증을 반복하지 않고 실제 코드·SQL·RPC·UI 연결과 발견된 기술 문제를 검토한다.

Codex Backend, Claude UI/UX의 별도 branch/worktree·공통 API 협업 방향을 유지하며 동일 파일 중복 수정을 방지한다. 격리 코드·Schema·합성 테스트·UI 개발은 중간 승인 없이 진행한다. 중대한 제품정책·운영서비스 영향·운영 Migration/배포만 Owner에게 요청한다. 실제 학생 연구반입·진접고OCR·셀티/AWS·실상품등록·결제 HOLD 및 APP91 보존·사용자확보/무료순차·수능내신통합프리미엄 정책은 유지한다. 첫 목표는 내신진입→학기선택→과목입력→저장→전체/교과/학기분석→수정·삭제의 실제 검수판이다. [구현 증거](internal-lab-phase0-20261212.md#milestone-1-runtime--2026-12-12).


## 2026-12-12 — 내신 LAB 최종 통합 제품·Codex 구현 책임

Owner는 Claude 작업 종료 및 Codex의 Backend/Flutter/WEB/OCR/AI·검증 통합 책임을 확정했다. c211e9a0는 선택 재사용하며 중복 모델·repository·계산기를 만들지 않는다. 실제 코드 중심으로 수정하고 문서 교차검증 대기로 구현을 막지 않는다. 성적·입시, 학교시험, 학습·성적 인사이트의 세 축과 기존 LAB/하단 탭·Light & Refined·Native UI를 유지한다.

촬영 우선, 여러 과목/다중 페이지의 한 번 확인·원자적 저장, typed draft와 확정 revision 분리, 서버 평균과 실제 공부 기록 재사용을 우선한다. 첨부시안의 가상 수치/비교를 제품에 넣지 않는다. 2028 5등급 중심·9등급 지속 지원, 공식 환산/조건/입결비교/예측 분리와 기존 HOLD를 유지한다. 유료 AI는 모델·비용·범위 승인 후, 운영 Migration/배포·주요 정책 변경만 Owner 결정 대상이다. 무료 기능 순차·프리미엄 통합 출시를 계승한다. [실제 통합 구현과 검증·남은 범위](internal-lab-phase0-20261212.md#integrated-milestone-12--2026-12-12).

## 2026-12-12 — 내신 M1–2 보존 및 Track A/B/C 개발

Owner는 [통합 구현 책임](#2026-12-12--내신-lab-최종-통합-제품codex-구현-책임)을 계승해 b0d84733/ab980371의 M1–2를 보존하고 대학 입시분석 최우선, 학교시험·인사이트 독립 구현을 승인했다. 기존 브랜드/탭과 제공 시안의 세 축을 유지하며 예시 수치·미구현 기능은 활성 제품처럼 표시하지 않는다. 공식 환산/조건/입결/예측 분리·실성적과 시나리오 분리·5/9 구분·학교 기출 무료·프리미엄 통합 정책 유지. OCR 개선은 세 Track을 막지 않는다. 이번 촬영 검증 참여 질문에는 **자동 검증까지만 진행**으로 답했으므로 물리 촬영은 현재 범위에서 제외한다. 운영 Migration/배포·실자료 공개·유료AI·결제는 이번 승인 대상이 아니다. [실행 결과와 남은 범위](internal-lab-phase0-20261212.md#track-abc-runtime--2026-12-12).


## 2026-12-12 — 내신 LAB 소비자 UI 품질 우선

Owner는 [Track A/B/C 정책](#2026-12-12--내신-m12-보존-및-track-abc-개발)을 계승하고 04b98ff1/21f03410을 보존한 UI 개선을 지시했다. Backend 계산·계약은 유지하며 숫자/그래프/결과/짧은 메시지/다음 행동을 우선한다. 기존 AppTokens 위의 공통 여백·타이포를 적용하고 계산 상세는 펼치기로 이동한다. 12개 주요 실제 렌더, 개별 전후 이미지, 360dp/일반 모바일·글자 확대·자동 키보드 상태를 검수한다. 기능 테스트 통과를 UI 시각 승인으로 대체하지 않는다. 물리 촬영 제외·운영/APP91 보존 및 기존 HOLD 유지. [화면 기준과 결과](internal-lab-ui-spec.md#2026-12-12-소비자-ui-품질-개선).

## 2026-12-12 — 급식 자랑 무료 커뮤니티 격리 구현 승인

Owner는 [기존 무료 참여 커뮤니티 결정](#2026-09-19--community-is-a-free-retention-feature-not-a-launch-blocker)과 사용자 확보 우선 전략을 계승해 급식 자랑의 즉시 구현을 승인했다. 내신 LAB은 중단하지 않고 별도 branch/worktree로 병행한다. 기존 급식/NEIS 코드쌍·사용자 학교·닉네임·Auth·Storage·관리자 권한을 재사용한다. 전국/우리 학교·최신/인기 피드, 사진1–3장(서버정책), 코멘트200자, 댓글300자·좋아요, 본인 수정/삭제·MY, 신고/차단/관리자 처리와 탈퇴 정리를 초기 범위로 삼는다. 작성 당시 학교명은 공개 스냅샷으로 보존하되 실제 재학 인증을 주장하지 않는다. 실명/학번/이메일 공개 금지, 무료·Native·기존 탭 유지. 대댓글/개인메시지/신규 유료상품은 이번 범위 밖이다. 운영 Migration·배포는 별도 Owner 절차를 유지하며 격리 개발에 중간 승인을 추가하지 않는다. [구현·검증·운영 경계](roadmap-monetization-and-in-app-learning.md#meal-community-20261212).

## 2026-12-12 — Muselry 커뮤니티 자산 독립 이식

Owner는 [급식 구현 승인](#2026-12-12--급식-자랑-무료-커뮤니티-격리-구현-승인)을 계승해 Muselry의 확인된 소스·패턴·테스트·결함 수정 경험을 우선 재사용하도록 결정했다. Muselry repository는 읽기 전용, 운영 DB/사용자/Storage/키/Secret/인증토큰/서비스계정 공유 금지. LegendStudy Auth·학교·브랜드에 맞춰 독립 이식하고 테스트를 다시 실행한다. 원본에 없는 검증은 PASS로 추정하지 않으며 UI 숨김만으로 차단을 끝내지 않는다. 별도 장기조사/중간승인 없이 기존 격리 브랜치에서 구현하고 내신·APP91·Muselry 운영 보존. [원본·차이·실행 결과](roadmap-monetization-and-in-app-learning.md#muselry-reuse--20261212).

## 2026-12-12 내신 UI 마무리·후속 구현 범위

Owner는 소비자 UI와 카드/메뉴 경계를 유지하고 그래프 중심 분석, 목표 대학/성적의 APP·WEB 공통 서버 저장, 공식2028 규칙 증분, 기존 LAB Worker 재사용 응용문제 흐름 및 학습 기록 통합을 진행하도록 결정했다. 급식 자랑은 별도 브랜치/worktree로 병행한다. 무료 단계 출시·통합 프리미엄·실제 연구 자료/셀티/신규 결제 HOLD는 [기존 사용자 확보 정책](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄)을 계승한다. 격리 합성 검증은 자율 진행, 운영 적용·실제 유료 실행·출시는 별도 Owner 범위다. [실제 구현과 잔여](internal-lab-phase0-20261212.md#follow-up-runtime--2026-12-12).

## 2026-12-12 — 급식 자랑 출시 준비와 기존 알림센터 연동

Owner는 [독립 자산 이식](#2026-12-12--muselry-커뮤니티-자산-독립-이식)의 bbb5d3d4/SQL113/Flutter65를 보존하고 실제 렌더·공통 LAB 여백/타이포·출시 필수 누락만 보완하도록 승인했다. 기존 알림센터에 댓글·과다하지 않은 묶음 좋아요·학교 opt-in을 연결하고 자기활동/차단 사용자 및 수신설정을 서버에서 적용한다. 무료·사용자확보/재방문 목적, 후속 커뮤니티 확장을 초기 출시 조건으로 추가하지 않는다. 운영 적용은 Owner 절차, APP91·내신 LAB·Muselry 보존. [검증·출시 잔여](roadmap-monetization-and-in-app-learning.md#meal-release-preparation--20261212).

## 2026-12-12 — 급식 초기 출시 범위 확정

Owner는 [출시 준비 결정](#2026-12-12--급식-자랑-출시-준비와-기존-알림센터-연동)을 계승해 최종 UI만 보완하고 기능/권한 계약을 유지하도록 지시했다. 검증된 자동 검사 없이 게시글 자동 공개로 전환하지 않으며 현재 수동승인 유지. 앱안 알림센터 유지, OS푸시는 후속이며 출시 차단 조건이 아니다. 대댓글/팔로우/DM/별도 인기순위/급식배지는 후속 범위. 운영 적용·배포는 Owner 절차, APP91·Muselry·내신 보존. [최종 UI·공개정책·출시차단](roadmap-monetization-and-in-app-learning.md#final-ui-closeout--20261212).


## 2026-12-12 공식 입시 자료 구축과 운영 준비

Owner는 공공 교육기관의 종합자료를 우선 확보하고 실제 구조화·검증·서비스 연결까지 진행하도록 확정했다. 공개 입시 데이터 구축은 HOLD가 아니다. 대학별 계산은 원대학 공식자료와 대조하고, 자료 충돌/미확정은 보존하며 5/9등급·공식계산/입결/예측을 분리한다. 원문 권리와 사실 활용을 분리하고 제한을 우회하지 않는다. AI 준비·무료 기능 운영 준비·별도 급식 개발은 병렬, 먼저 준비된 무료 기능을 독립 출시한다. 유료AI는 승인 범위, 운영 적용/배포는 Owner 절차이며 연구학생·진접고OCR·셀티·신규결제·프리미엄 단독출시 HOLD 유지. [기존 무료단계/통합프리미엄 결정](roadmap-monetization-and-in-app-learning.md#2026-12-12-사용자-확보-우선과-통합-프리미엄), [구현 근거](internal-lab-phase0-20261212.md#official-public-data--2026-12-12).

## 2026-12-12 — 급식 즉시 공개 및 공통 단순성 원칙

Owner 최신 통합 지시가 기존 급식 사전승인 결정을 대체한다. 업로드 완료·서버 검증·원자적 등록 후 정상 글/수정은 즉시 공개, 숨김 글은 작성자 수정으로 복원 금지; 관리자는 사후 신고/숨김/삭제/복구/제한을 수행한다. 학교 알림은 최초 등록만. 모든 LAB에도 Backend 정교·Frontend 단순·운영 효율, 검증된 구현 재사용/불필요 수동 절차·반복 리뷰 금지를 적용한다. [상세·보존 검토](roadmap-monetization-and-in-app-learning.md#immediate-publication-and-post-publication-management--20261212). 운영/main/Store Owner 승인 게이트 유지.

- 2026-12-12 Owner — 급식 글/댓글 작성에만 기존 계정의 누락 닉네임·학교를 한 모달에서 설정하고 초안 보존/작성 재개. 별도 프로필·개인정보 닉네임 fallback 금지. 과거 글/댓글에는 현재 닉네임, 작성 당시 학교는 보존. [구현·정책 범위](roadmap-monetization-and-in-app-learning.md#inline-account-profile--20261212).

- 2026-12-12 Owner — 급식 학교 설정은 선택형 유도: 학교 없는 계정의 최초 진입1회만 안내, 나중에 하기는 전국 피드 유지. 우리 학교 탭은 학교 설정 후 재개, 글/댓글은 기존 누락 프로필 모달. 홈 조회·학교 선택 유지. [구현·계정별 기록](roadmap-monetization-and-in-app-learning.md#optional-school-welcome--20261212).


## 2026-12-12 입시 데이터 확대·통합 일정·소규모 AI 검증

Owner는 기존 [공식 공개 자료 구축](#2026-12-12-공식-입시-자료-구축과-운영-준비)을 계승하여 대학 원문 대조와 실제 환산 지원 확대를 우선하고, 추가 공개 입결·입시 일정을 같은 수집 과정에서 구조화하도록 지시했다. D-Day 통합 달력은 핵심 기능이며 기존 대학/캠퍼스/전형/모집단위/학년도·일정 revision·예정/확정·개인 숨김/복원을 재사용한다. 입결 시각화는 동일 산출 기준과 결측을 보존하고 5/9등급을 기계적으로 비교하지 않는다. 기본 OFF 운영 준비·별도 급식/학교설정/달력/수능 작업·APP91 및 기존 HOLD 유지, 운영 반입/배포는 별도 Owner 절차다.

이후 Owner는 구체 질문에 **“이번 범위 승인”**이라고 답해 독립 제작 원본 5과목×2문항, GPT-6.2 Sol 생성 + GPT-6.3 Astra 정답 비공개 풀이/독립 검수, 최대15호출, 예상$2.72·로컬 예산상한$5의 일회 검증을 승인했다. 재시도·공개·결제 활성화는 승인 범위 밖이다. 이는 이전 포괄적 유료AI 금지를 이 한정 실행에만 대체하며, 실제 결과는 원격 응답과 별도 실행 증거로 기록한다.


## 2026-12-12 결과 중심 공통 UI

Owner는 소비자 화면의 반복적 방어 문구를 제거하고 짧은 라벨·숫자·그래프를 우선하도록 확정했다. 출처·계산 기준·제한은 기존 정보 아이콘/상세보기로 이동한다. 정확성·Backend 검증은 유지하며 새 아키텍처/설명 시스템을 만들지 않는다. [공통 디자인 원칙](design-system.md#결과-중심-ui--2026-12-12-owner-결정).


## 2026-12-12 보편적인 입결 조회

전체 전형 기본값. 농어촌 독립 필터 결정은 폐기하고 대학별 세부 전형 선택으로 제공한다. 대학·캠퍼스→학년도→모집시기→전형 유형→세부 전형→모집단위 흐름을 따른다. 연구 목적/특정 사례를 일반 사용자 기본 UX로 확대하지 않는다. 공식 분류 미확인은 임의 매핑하지 않는다. [구현](internal-lab-ui-spec.md#2026-12-12-일반-수험생-중심-입결-조회).


## 2026-12-12 D-Day 통합 월간 달력 확정

Owner는 [기존 통합 일정 결정](#2026-12-12-입시-데이터-확대통합-일정소규모-ai-검증)을 구체화했다. 월요일 시작7열 탁상달력·날짜 위 방점·오늘 원형·선택 연한 배경. 학교 일정은 날짜 선택 후만 노출하고 고정한 것만 하단. 관심/실제지원 공식 일정과 명시 대입학년도 수능은 방점·주요 일정 자동 표시 및 숨김/복원. 학년/학생·N수생에 맞는 전국연합/6·9월 모의평가는 방점 기본·고정한 것만 하단. 학년/학년도 추정·미발표 날짜 생성 금지, 예정/확정 구분, 개인 D-Day 보존/중복 방지. 공식 입시 자료 수집과 일정 확보를 함께 진행하고 검증분부터 증분 연동한다. 추가 중간승인 없이 구현, 기존 운영 적용 gate 유지. [실제 구현·제약](home-personalization-and-events.md#monthly-integrated-calendar--2026-12-12).

- 2026-12-12 Owner 최종 잔여 지시: 대기29항목 지시서를 대체하고 실제 미완료만 처리. 기존11/20 운영 입시 DB 재설치 금지. 학교/모의고사 고정은 개인 D-Day의 불필요한 복제를 만들지 않으며 해제 후 방점 유지. 기존 표시 정책/운영 승인 gate 유지, 대학 자료 확보는 내신 LAB 담당. [변경 결과](home-personalization-and-events.md#잔여-마무리--2026-12-12-owner-최종-지시).


## 2026-12-12 학교·시험 달력 표시 설정 계정 동기화

Owner 확정: 학교·시험 고정/해제·숨김/복원을 계정 기준으로 기기 간 동기화한다. 기존 사용자별 Home 설정 revision/RPC를 확장하며 개인 D-Day와 입시 일정 계약은 보존한다. 운영 적용은 기존 Owner 절차를 유지한다. [구현·검증·운영 게이트](home-personalization-and-events.md#계정-간-달력-표시-설정-동기화--2026-12-12).

## 2026-12-15 학생용 학습 결과 표시 원칙

시험명과 자료 게시글 제목을 구분한다. 학생에게 필요한 결과만 표시하고 내부 검증 메모·원본 URL을 노출하지 않는다. 버튼 이름과 실제 동작을 일치시킨다. 오답 복습은 해당 문제를 직접 읽을 수 있어야 한다. [적용 범위](task03-result-ux-20261111.md#app92-수능-lab-결과와-오답-복습).

## 2026-12-15 APP92 개인 순위와 배너

개인 공부 순위는 전체 기간 상위 비율 기본, 학교 순위는 절대 순위 유지. 종료된 대표 일정은 다가오는 주요 일정을 가리지 않는다. 고정 정보는 개인 일정에 복제하지 않는다. 기존 학습·선택·결과 원장과 ID, 계정 경계, 보존·삭제 기준을 유지하고 파생 학습 데이터 추가 저장이나 타인 기록 전송은 없다. [검수](app-release-89-preparation-20261125.md#app92-실기기-수정-20261215).

## 2026-12-15 급식 자랑 즉시 공개와 신고 처리

12월 12일 급식 자랑 출시 결정에 이어 사진과 게시물은 작성 즉시 공개하고 댓글·좋아요도 즉시 반영한다. 관리자 사전 심사와 신고에 따른 자동 숨김은 적용하지 않는다. 관리자가 매일 신고를 확인하고 필요시 숨김 또는 삭제한다. 이용자 직접 차단과 금칙어·보안 검사는 유지한다. 알림 활성화는 별도 결정이다. [운영 근거](app-release-89-preparation-20261125.md#app92-급식-최종-20261215)

## 2026-12-16 내신 LAB AI 인증 분리

[내신 LAB](internal-lab-phase0-20261212.md#app93-운영-연결-2026-12-16)은 기존 Worker·Provider를 재사용하고 전용 INTERNAL_LAB_OPENAI_API_KEY만 사용한다. 논술·수리논술 운영 키와 설정은 보존한다. 결제 HOLD와 공개 전 품질 검증 원칙을 유지한다.

## 2026-12-16 내신 무료 운영 원칙

[내신 LAB](internal-lab-phase0-20261212.md#app93-2026-12-16)은 기존 일반 회원 권한과 본인 접근 정책으로 핵심 기능을 검수한다. 탈퇴 14일 유예와 기존 Worker를 유지하고 실제 삭제 확인은 후속 운영 검증으로 분리한다. 정상 동작하는 무료 범위부터 제공한다. 시험지·AI는 2차 개발이며 신규 결제는 HOLD다.

## APP94 시험지 20261216

학교별 시험지 검색·열람·다운로드는 무료다. 원본은 비공개 보존하고 공개용 자료는 권리·개인정보 확인 후 제공한다. AI 활용 권한을 별도로 확인한다. 기본 설정은 전체 범위·실전·10문항이다. 기존 결과 재다운로드에 생성 호출을 하지 않는다. 논술 첨삭권과 내신 기여 포인트를 분리하고 동일 자료에 중복 지급하지 않는다. 구독 또는 포인트 방식이며 [통합 프리미엄](roadmap-monetization-and-in-app-learning.md) 정책을 유지한다. 단가·사용량 미정, 신규 결제 HOLD. 시험지와 비용 범위 확정 전 유료 호출 없음.

## APP94 수업 자료 20261216

[APP94 시험지](#app94-시험지-20261216) 추가 결정. 모든 교과의 등록·검색·열람은 공통이다. AI 교육 품질 개발은 국어·영어·수학 우선, 다음 사회·과학, 이후 기타 교과 순이다. 기출 단독, 수업 자료 단독, 결합을 지원한다. 기출에서는 출제 유형·난이도·평가 요소·선지 구성, 수업 자료에서는 실제 범위·핵심 개념·수업 내용을 반영한다. 원문 복제 금지. 개인 자료는 본인 전용이며 기여 포인트를 지급하지 않는다. 공용 전환에는 별도의 공개·재사용 권리가 필요하다. 기존 구독·포인트 전략, 비용 미확정 및 결제 HOLD 유지.

## 수능 시험지 20261218

Owner 확정. [기존 채점](task03-mixed-scoring-20261111.md) 중 충돌하는 과거 지시보다 우선한다. 수능 기출 기본 문제지·정답·배점·자동채점은 홀수형, 구분 없는 과목은 공통. 등급컷은 시험·과목·선택별 공용이다. 짝수형은 신규 수집·검수·지원율 분모에서 제외하고 과거 자료와 기록은 보존한다. 직접 입력은 양형 모두 저장·분석하고 실제 입력 등급을 우선한다. 내신 시험지 확보 전까지 APP94 시험지·AI 응용 개발 보류.

## 등급컷 조사 20261218

Owner 후속 결정. 로컬 원본 → legendstudy.com 시험 게시물 본문·표·이미지·첨부 PDF/HWP/엑셀 → Registry·Storage → EBSi → 평가원·교육청 → 신뢰 가능한 입시기관 순으로 조사한다. 확보 순서와 신뢰도는 별개다. 자체 게시물의 외부 원점수표는 외부 예상으로 표시한다. 미배정과 추출 실패를 구별하고 표준점수 대입과 근거 없는 보간을 금한다. [홀수형 원칙](#수능-시험지-20261218)을 유지한다.

## APP94 전 과목 기출 20261218

Owner 확정. [시험지](#app94-시험지-20261216)와 [개인 수업 자료](#app94-수업-자료-20261216) 결정을 구체화한다. 국영수사과, 제2외국어, 한문, 정보, 기술가정, 예체능, 교양, 전문교과, 일반·진로·융합선택, 학교 자체 개설 등 실제 시행하는 모든 시험의 등록·검색·무료 열람·다운로드를 지원한다. 기존 교육과정 과목을 추천하고 미등록 명칭은 직접 입력한다. 관리자의 사전 과목 등록을 요구하지 않는다. 촬영·PDF, 스캔·보정, 원본 보존, 정리본 PDF, Registry, 기여 이력은 공통이며 OCR·AI 성공을 공개 요건으로 두지 않는다. 권리·개인정보 검수는 유지한다.

모든 교과의 유효한 기출, 누락 페이지, 정답지 기여는 동등한 지급 대상이다. 중복 등록·지급 방지 유지. 개인 수업 자료 제외. 지급량과 사용량 미정, 실제 지급·신규 결제 HOLD. AI 생성만 1단계 국영수, 2단계 사회·과학, 이후 수요와 품질에 따라 확대한다. 기출 단독·수업 자료 단독·결합 방식 유지. 미지원 시험지에는 생성 버튼과 반복 준비 안내를 숨긴다. 일반 기출에는 유료 AI를 호출하지 않는다.

## APP94 시험지 자동 입력 20261218

[전 과목 기출](#app94-전-과목-기출-20261218) 후속 Owner 결정. 촬영·파일 선택과 시험 정보 선입력을 모두 허용한다. 첫 장 상단에서 확인 가능한 정보만 기기 내 OCR과 규칙으로 제안한다. 기존 입력·프로필과 충돌하면 선택 후보로 제시한다. 학생 최종 확인값이 등록 기준이다. 교육과정 과목·별칭을 우선하되 미등록 과목과 OCR 실패는 등록을 막지 않는다. 과목 원표기·인식값·최종값·표준 ID를 구분한다. 일반 인식은 유료 AI와 독립이다.

## APP94 필기 제거 20261218

[전 과목 기출](#app94-전-과목-기출-20261218)과 [자동 입력](#app94-시험지-자동-입력-20261218)에 연결한다. 필기된 시험지를 받는다. 원본과 보정본을 보존하고 필기 제거를 기본으로 제공하되 해제할 수 있다. 분리하기 어려운 수식·그래프·선지는 원본 대조를 우선하고 가려진 획을 추측하지 않는다. OCR·정제 실패로 등록을 차단하지 않는다. 디지털 전사는 검수용 별도 결과다. 자료 확보와 공개 승인을 구분한다. 실제 표본은 비공개이며 유료 AI·결제·포인트 지급 HOLD 유지.

## 학원용 교재 20261218

Owner 결정. [전 과목 기출](#app94-전-과목-기출-20261218)과 [필기 제거](#app94-필기-제거-20261218)를 이어간다. 기출 등록·검색·열람·다운로드는 모든 과목, 응용 생성은 국영수부터 사회·과학으로 확대한다. [학생·학원 공통 Registry와 생성 엔진](internal-lab-system-spec.md#학원-교재-확장-20261218)에서 원본·생성 문항을 판별하고 문항 단위로 관리한다. 기관 전용 문제은행과 교재 제작, [분리 구독](roadmap-monetization-and-in-app-learning.md#학원-구독-20261218)은 향후 범위다. 현재 실물 정제 우선, 기관 구축·결제 HOLD.

## 학원 콘텐츠 기여 20261218

Owner 결정. [학원용 교재](#학원용-교재-20261218)와 [공용 기출](#app94-시험지-20261216)을 이어 학원을 콘텐츠 파트너로도 본다. 학생·개인 강사·학원·교육기관은 [공통 Registry](internal-lab-system-spec.md#학원-콘텐츠-파트너-20261218)를 사용한다. 학원 자체 교재는 기관 전용이다. [학생·학원 보상](roadmap-monetization-and-in-app-learning.md#콘텐츠-파트너-보상-20261218)은 분리한다. 일괄 등록과 기관 운영은 향후 범위다.

## APP94 기출 디지털화 20261218

[시험지 자동 입력](#app94-시험지-자동-입력-20261218)과 [전 과목 기출](#app94-전-과목-기출-20261218)을 유지한다. Owner 결정에 따라 문항별 멀티모달 판독, 수식 구조화, 원본 그림 보존, 대조와 제한 재판독, 2단·1단·선택 조판을 주력으로 한다. 이미지 정제는 보조 수단이다. 디지털화 실패는 기출 등록을 차단하지 않는다. 원문과 생성 문항, 디지털화 자산 비용과 응용 생성 비용을 분리한다. 미검증 그래프는 재작도하지 않는다. 학생·학원이 같은 구조를 쓴다. [실물 무인 처리 v4](internal-lab-phase0-20261212.md#실물-무인-처리-v4-20261218).

## 기존 서비스 확장 20261223

Owner 결정. [홈](task04-home-university-news-20261111.md#나의-내신-20261223) 내신은 기존 계산과 카드 설정 재사용. [PDF](operations-commercial-20261113.md#최근-3개년-pdf-20261223)는 시행연도 최근 3개년, 기존 권한·파일 보존. [2000년 이후 채점](task03-result-ux-20261111.md#과거-시험-20261223)은 6개년 원칙을 이어 실제 시험별 체계를 확인하고 자동채점과 등급 공개를 구분한다. 수능 자동채점 홀수/공통, 직접 입력 양형과 기존 짝수 기록 유지. 별도 플랫폼 엔진 금지.

## APP 확장 범위 정정 20261223

Owner 최종 통합 지시가 앞선 2000년 이후 목표를 대체한다. [2015년 시행부터](task03-result-ux-20261111.md#2015-20261223) 현재까지 APP·WEB 공통 카탈로그로 관리한다. 그 이전 자료는 보존만 한다. 검증한 채점과 등급을 구분하고 홀수·공통 자동채점 및 직접입력 양형 정책 유지. 홈 내신 기본 숨김, 다운로드 KST 최근 3년 유지. Track A 출시 준비는 B 완성과 분리한다.

## 2026-12-23 입시 LAB V2 목표와 공개 정보

[공식 자료 구축 결정](#2026-12-12-공식-입시-자료-구축과-운영-준비)을 이어 Owner가 [기존 설계 PR #15](https://github.com/LC3808/legendstudy-app/pull/15)의 G-1b를 확정했다. 관심 5개 대학과 기존 UNIQUE·삭제 연동을 유지한다. 입시 목표는 별도 저장하며 대학 20곳, 모집단위 40개, 단위별 관심 전형 5개까지다. 내신 목표는 활성분만 읽고 실제 지원은 본인이 명시할 때만 기록한다. 대표 목표는 가까운 일정순 3개다. 공개 입결은 환산과 독립 제공하며 환산 OFF, 기존 university_news 기본 숨김 및 검증 전 출시 보류를 유지한다. [구현과 승인 범위](internal-lab-phase0-20261212.md#track-c-v2-20261223).

## APP96 문항 분석과 연계 연습 20261223

Owner 결정으로 [M9](app67-learning-integration-20261111.md#app96-m9-20261223)를 표본 검증과 후보 개발 단계로 전환한다. 검증한 과목·교육과정·분류 버전 안에서만 제공한다. 미분류는 그대로 두며 전 문항 분류를 공개 전제로 삼지 않는다. 기존 기출 열람·검색, 자동채점, 오답 및 단원·유형 분석, 틀린 문제 다시 풀기는 무료다. 연계 문제 선별과 추가 연습은 처음에는 무료이며 이후 구독 전용으로 전환한다. [기존 구독 방향](roadmap-monetization-and-in-app-learning.md)을 따른다. 가격·시점 미정, 결제 개발 없음. APP·WEB은 같은 본인의 서버 권한을 사용하고 전환 후에도 학습 이력을 보존한다. 후보 개발 승인은 운영 설치나 공개를 포함하지 않는다.

[맞춤 세트 확장](app67-learning-integration-20261111.md#m9-맞춤-세트-20261223)도 위 정책을 적용한다. 분야·문학 갈래·개념·교차 분석과 틀린 문제 재도전은 무료다. 맞춤 3·5문항 세트와 개인별 추가 연습은 초기 무료 후 구독 영역이다. 교육과정 간 대응은 공식 근거가 있을 때만 연결한다. 추천 수를 맞추기 위해 관련성 기준을 낮추지 않는다.

[목적별 연계 학습](app67-learning-integration-20261111.md#m9-확대-20261223)에서 유형, 개념을 다른 방법으로 적용하는 연습, 근거가 있는 관련 개념을 구분한다. 국어는 분야·갈래와 평가 요소를 분리하고 영어는 독해 능력과 지문 분야를 구분한다. 한 세트 안에서는 학생이 선택한 목적만 적용한다. 이용 권한은 기존 related_allowed와 위 무료·구독 결정을 따른다. 자료 권한과 문항별 재생 근거가 없는 듣기는 연습에서 제외한다.

[분석과 풀이 연결](app67-learning-integration-20261111.md#m9-연습-20261224)에서는 상대 순위만으로 취약점을 정하지 않는다. 비교 조건과 표본, 서로 다른 시험의 반복 오답을 고려하며 연습 제안과 약점 판정을 분리한다. 개인 정답률은 문항 난이도가 아니다. 공식 출처의 응시 집단과 산출 기준이 없으면 난이도 미확정으로 둔다. 듣기 유형의 분석과 음원 재생 권한은 독립적이다. 위 무료·향후 구독 정책과 기존 기록을 유지한다.

## APP96 공식 입시 분석 20261224

12/24 Owner는 대학별 공식 산식의 격리 개발·검증을 승인했다. 환산 OFF는 일반 공개 보류다. [Track D](internal-lab-phase0-20261212.md#track-d-대학별-환산-20261224)에서 원문이 확인된 정량 요소·지원 조건·최저와 가정 변경 효과를 각각 제공한다. 개인 점수와 입결 차이는 같은 산식·모집단·지표와 적용 범위가 확인된 경우만 제공한다. 공식 자료 기반 분석과 별개인 셀티·합격 예측은 향후 별도 사업이다. 대학 분석의 유료 범위는 미정이다. 개인 성적과 가정값을 분리하고 기존 무료 기능, 연계 학습 초기 무료와 서버 이용 권한, 논술 첨삭권을 유지한다.

12/24 [Track D5](internal-lab-phase0-20261212.md#track-d5-필수-대학-20261224)는 필수 대학 UUID와 고정 전형 분모를 유지한다. 대학 공통 공시와 물리 캠퍼스, 학과명과 전형 ID를 구분한다. 공식 환산점수 직접 입력과 내신 자동 비교를 따로 집계한다. 운영·실계정·일반 공개는 각각 기존 승인 경계를 따른다.

12/24 [Track D6](internal-lab-phase0-20261212.md#track-d6-필수-대학-20261224)는 D5 필수 대학 및 정량 273전형을 고정 비교한다. 기존 성적 자동 비교와 보충 후 자동 비교는 학생별 입력 충족 상태로 구분한다. 공식 근거가 부족하면 부분값과 사유를 남긴다. 신규 캠퍼스는 기존 목표를 보존하며 조회·신규 선택만 제한한다. 운영·실계정·공개 보류를 유지한다.
