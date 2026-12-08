# 학생 활성화 UI/UX — 통합 알림센터 · 배지 디자인 시스템, 2026-11-30

> **2026-12-01 Owner 최종 구현 지시 우선:** 기존 선형 아이콘/Glow안은 DESIGN_REJECTED. ChatGPT 제공 Concept A — Precision Neon은 DESIGN_DIRECTION_APPROVED, 개별 25자산은 OWNER_REVIEW_PENDING. 본문 과거 프레임 형태·고유 심볼 원칙은 최신 원형 메달·숫자 중심 지시로 대체됐다. 학생 활성화 프로젝트 한정으로 ChatGPT=기획/아트 디렉션, Codex=자산·엔진·Native 구현, Claude=사용성·구현정합성·코드 검토. 프로젝트 전체 AGENTS 역할을 변경하는 결정은 아니다.

상태 **DESIGNED(UI/UX 명세) / NOT_IMPLEMENTED**. Claude(UI/UX lead) 설계 산출물이며 운영 DB·배지 지급·소급 실행·빌드·배포·스토어 제출은 0건이다. 기존 Owner 확정 Catalog 25개·조건·등급·브랜드 토큰을 재사용하고 배지 정책을 임의로 변경하지 않는다. 신규 Catalog·배지 종류·색을 추가하지 않는다. APP88 및 기존 APP89 산출물은 보존하며, 통합센터·배지는 **별도 신규 릴리스**(버전/빌드 미정)다.

근거·선행: [학습 배지 v1 설계](study-badge-system-v1-design.md) · [알림 로딩/통합 계획](notification-loading-fix-20261111.md#2026-11-30-학생-활성화-재진단--read-only--개선-승인-대기) · [공통 공지사항](notices-system.md) · [상위 데이터 전략](longitudinal-learning-admissions-data-strategy.md) · [디자인 시스템](design-system.md). 코드: `lib/core/theme/app_theme.dart`, `lib/features/notifications/*`, `lib/features/notices/notices.dart`, `lib/features/home/customization/home_registry.dart`.

**시각 레퍼런스(Claude·Owner 검토 / Codex 구현용):** [배지 디자인 시스템 & 화면 명세 HTML](student-activation-ui-20261130/badge-design-system.html). 이 문서는 텍스트 명세, HTML은 시각 명세다. 자산 바이트 산출물이 아니다.

## 목적과 범위

고1·고2의 학습 동기·재방문·장기 이용을 위한 (1) 통합 알림센터와 (2) 학습 배지 UI/UX. 단순 기능 추가가 아니라 성취 경험 개선이 목적이다. 배지가 리텐션을 개선했다는 효과는 아직 측정되지 않았다(기존 설계 전제 유지). 별도 경쟁·랭킹·하단 탭·과도한 게임화·연속학습 압박을 만들지 않는다.

이번 범위는 UI/UX 설계와 Wiki 기록이다. 다음은 명시적으로 **범위 밖**이다: 운영 DB 변경, 배지 지급/소급 실행, 운영 배포, 스토어 제출, APP89 출시 후보 변경, 신규 Catalog 추가, Claude 최종 아트 자산의 코드화·전송, 지급 엔진/RPC 구현.

## 보존 검토 — 7개 질문 (요약; 전문은 선행 문서)

[배지 설계](study-badge-system-v1-design.md#저장-선택-전-일곱-보존-질문)와 [알림 통합](notification-loading-fix-20261111.md)에서 이미 답한 7항을 UI 관점으로 재확인한다.

1. **사실 vs 파생**: 알림=운영 공지/개인 이벤트, 배지=완료 세션·완료 첨삭의 파생 판정. UI는 progress/진행률을 파생값으로 표시하고 성적처럼 보이게 하지 않는다. achieved_at/awarded_at를 혼동 표기하지 않는다.
2. **식별/재현**: 안정 ID(`notice:id`/`personal:id`/`badge_key`) 사용, 원본 복제 없음.
3. **UPDATE 의미**: 읽음·progress는 갱신 가능 projection, 지급/취소 사건은 append-only. UI는 "읽음"과 "획득"을 서로 다른 사건으로 표현한다.
4. **동일 주체**: 기존 auth.users UID 하나에 연결. 학교 변경이 소유자를 바꾸지 않는다.
5. **Learning vs Outcome**: 공부량·알림은 Behaviour/커뮤니케이션. 입시 Outcome·합격 예측과 섞지 않는다. 학생에게 rank·성적 예측 미표시.
6. **권한/삭제**: 본인 데이터만 조회, 공유 기본 비활성, 계정 삭제 정책 우선.
7. **파생값 표시**: unread·진행률·캐시는 파생값임을 UI에서 구분(동기화 대기/이전 내용 등).

---

## 결과물 1 — 통합 알림센터 UI/UX

### 현재와 개선

현재 `notifications_page.dart`는 상단에 "공지사항" ListTile(추가 클릭) + 그 아래 개인 알림 피드다. 개선: **최초 진입에 서비스 소식(공지)과 개인 알림을 직접 표시**한다. 공지를 보려고 한 번 더 들어가지 않는다.

### 필터

상단 세그먼트 `[전체] [서비스 소식] [나의 알림]`. 기본 `전체`. 공지=서비스 소식 채널, 개인 알림=나의 알림. 두 원천을 병렬·독립 구독(`noticeFeedProvider` + `notificationFeedProvider`)하고, 출처키 `notice:id`/`personal:id`로 합친 목록에서 중복·누락을 검사한다. 공지 본문을 개인 알림 행으로 복제하지 않는다.

### 목록 항목 표시

- **서비스 업데이트는 제목 + 핵심 변경 내용을 목록에서 바로** 2줄까지 노출(공지 본문 앞부분, 서버 승인 내용). 추가 클릭 없이 요약 확인.
- 출처 라벨 chip(서비스 소식=info 톤, 나의 알림=success 톤) + 카테고리.
- **중요 공지 상단 고정**: `is_pinned` 공지는 "고정" 뱃지와 함께 최상단, 각 필터에서도 고정 유지. 고정·일반 중복 노출 규칙은 고정 영역 1회만.
- **읽지 않음 표시**: 좌측 unread dot(danger) + 제목 w700. 읽으면 dot 제거·w500. 서버 read 상태를 신뢰(`is_read` OR `read_at`).
- **화면 이동**: 허용 target만 딥링크. 기존 개인 target 6종(`inquiry→/my/feedback`, essay/math/credit/payment/essay_lab→`/lab`)과 공지 상세(`/notices/:id`). badge/study/material/admissions 경로는 **서버·앱 양측 허용 승인 후** 추가하며 임의 URL 조립 금지. `unknown` target은 네비게이션 없음(fail-safe).
- **모두 읽음**: 현재 개인 RPC만 존재. 통합 버튼은 대상(개인/공지/전체)과 서버 cutoff·버전 보호를 정의한 뒤 추가. 화면에 보이는 건수와 서버 unread를 혼동하지 않는다(공지 모두읽음 RPC 부재 시 범위를 개인으로 한정 표기).
- **페이지네이션**: 출처별 next-page 상태를 독립 유지. 개인 최대 50/offset, 공지 20/페이지. 합친 목록에서 경계 중복은 ID dedupe/재조회. 안정 cursor 확장은 별도 후속.

### 상태별 설계 (핵심)

| 상태 | 조건 | 표시 |
|---|---|---|
| 정상 0건 | 두 원천 모두 성공 + 0건 | 전체 Empty("새로운 소식이 도착하면 이곳에서 확인할 수 있어요.") |
| 정상 | 1건 이상 | 목록·읽음·이동 |
| **부분 실패** | 한 원천만 실패 | 성공 원천은 계속 표시 + 실패 원천 배너 + **그 원천만 재시도**. 개인 알림 오류가 공지 노출을 막지 않는다 |
| 전체 실패 | 모든 원천 실패·캐시 없음 | 오류 + 다시 시도 |
| **캐시 표시** | 성공 캐시만 있음 | 계정+채널별 마지막 성공, "이전 내용"·마지막 갱신시각 표시. 최신 성공으로 표기하지 않음. logout/계정전환 시 즉시 분리·폐기 |

> 핵심 요구: **개인 알림 오류가 발생해도 정상 조회된 공지는 표시한다.** 현재 개인 알림 RPC는 운영 미설치로 실제 기대 화면이 Error다([근거](notification-loading-fix-20261111.md)); 서버 소비 계약 복구는 별도 승인(P0-B). UI는 서버 복구 여부와 독립적으로 부분 실패를 견딘다.

### 고려 콘텐츠 (출처는 기존 사실만)

서비스 업데이트·신규 학습자료·운영 공지 → 기존 공지(update/general)로 등록. 배지 획득·개인 학습 성과·논술 첨삭 완료 → 기존 완료 이벤트 기반 개인 알림. 입시 일정 → 기존 공식 일정. 이번 단계 **데이터 복제·발송 0**. 신규 자료 자동 수집·자료 deep-link는 별도 후속. "논술 첨삭 완료" 알림 문구는 지원 대학 제한 등 홍보성 제한 문구를 넣지 않는다([marketing 제한 문구 금지 메모](study-badge-system-v1-design.md) 취지 준수).

---

## 결과물 2 — 배지 디자인 시스템

### 원칙: 등급=형태, 분류=심볼 (색만 바꾸지 않는다)

동일 원형의 색만 바꾸는 방식을 지양한다. **등급 5단계는 외곽 프레임 형태**, **분류 6종은 중앙 심볼**로 구분하여 성취 의미가 시각적으로 드러나고 색각 이상·흑백에서도 식별된다.

- 등급 프레임: Bronze=원형 · Silver=둥근 사각 · Gold=방패 · Platinum=육각 · Legend=8각 성형(월계). 변 수 증가 + 금속 광택 강화 + 하단 등급 라벨.
- 분류 심볼: 시작=새싹 · 누적=쌓이는 층(산) · 연속=불꽃 · 일간=태양 · 월간=달력 · 논술=펜촉.
- 금속 팔레트는 배지 전용으로만 추가(브론즈/실버/골드/플래티넘/레전드 2색 그라데이션). 브랜드 `#FFA300`은 강조·진행률 링·대표 하이라이트에만, 과도한 오렌지 금지.

### 상태

획득 / 미획득(desaturate + 자물쇠, 카탈로그 공개) / 진행 중(브랜드 진행률 링) / 동기화 대기(기기 완료·서버 미반영) / 계산 대기 / 소급 인정 / 정정 대기 / 보류(HOLD). **진행률 100%가 서버 획득 확정을 대신하지 않는다.**

### 접근성

색+형태+텍스트 3중 구분. 터치 타깃 ≥44/48px. 큰 글자 2× 줄바꿈 허용(긴 이름 ellipsize 대신 wrap). 스크린리더 라벨(`분류 등급 배지 [미획득/보류]`). `prefers-reduced-motion` 시 축하 애니메이션 정지. 작은 화면 44px에서도 심볼 단색 실루엣 가독.

### 자산·Flutter 적용 제안

- **원본**: 분류 심볼·등급 프레임을 개별 SVG 원본(`assets/badges/source/`)으로 관리. 25개는 심볼×등급 2축 조합이므로 25개 완성 PNG가 아니라 **파라메트릭 SVG** 권장(심볼 6 + 프레임 5 + 상태 레이어).
- **Flutter**: `flutter_svg` 기반 단일 `BadgeView(category, grade, state, progress)` 위젯. 번들 자산 소수 → 앱 용량·렌더 효율 양호.
- **래스터**: 축하/공유 고정 씬만 2x/3x PNG 파생. 원본 바이트 보존·덮어쓰기 금지([brand README 규칙](../assets/brand/README.md)).

---

## 결과물 3 — Catalog 25개 배지 디자인

기존 Owner 확정 25개 ID/명칭/분류/등급을 그대로 적용(신규 추가 0). 전체 시각은 [HTML §03](student-activation-ui-20261130/badge-design-system.html) 참조.

| 분류 | 배지 (ID · 명칭 · 등급) |
|---|---|
| 시작 | `start_first` 첫걸음 · B / `start_hour` 학습의 시작 · B |
| 누적 | `total_10` 작은 성취 · B / `total_30` 꾸준한 노력 · S / `total_50` 성장하는 나 · S / `total_100` 100시간의 기록 · G / `total_300` 노력의 증명 · G / `total_500` 학습 마스터 · P / `total_1000` 레전드 스터디 · L |
| 연속 | `streak_3` 작심삼일 돌파 · B / `streak_7` 일주일의 약속 · S / `streak_14` 습관의 시작 · S / `streak_30` 한 달의 성장 · G / `streak_60` 꾸준함의 힘 · P / `streak_100` 100일의 기적 · L |
| 일간 | `day_1` 집중의 시간 · B / `day_3` 오늘도 성장 · S / `day_5` 몰입의 하루 · G / `day_8` 한계 돌파 · P |
| 월간 | `month_30` 성실한 한 달 · S / `month_60` 성장하는 한 달 · G / `month_100` 빛나는 한 달 · P |
| 논술 | `essay_first` 첫 논술 도전 · B / `essay_revision` 다시 쓰는 힘 · S / `essay_growth` 논술 성장 기록 · **HOLD** |

`essay_growth`는 비교 근거 계약 미확정 → HOLD 전용 상태로 표시하며 시간/LLM 추정으로 지급하지 않는다. 명칭·수치 조건·30분·최초1회/반복·테스트 계정 제외·정정 회수 방식은 **Owner 승인 대기 후보**(이번에 확정하지 않음). "성장하는 나"·"오늘도 성장" 명칭이 시간만으로 성적 향상을 암시하지 않는지 Owner 검토 유지.

---

## 결과물 4 — MY 배지 컬렉션 화면

대표 배지 1 + 획득 수 + 전체(25) + 진행 중 수 요약. 카테고리 필터(전체/누적/연속/일간/월간/논술). 최근 획득 섹션. 카테고리별 그리드(획득/미획득, 미획득은 카탈로그 공개로 다음 목표 가시화). 각 항목에서 상세 진입. 개인정보 공유 기본 비활성, 대표 배지는 본인 획득 ACTIVE 중에서만 선택(승인 전 임의 대표 편집 UI 추가 금지 — 11/25 provisional).

MY 레이아웃은 기존 MY 카드 밀도(space16 가로/space8 세로)와 `LsCard` major 그룹 규칙을 따른다. 배지함은 신규 메뉴가 아니라 MY 내 섹션/하위 화면으로 추가하며, 실제 Catalog+Backend 승인 이후에만 노출(빈 speculative 메뉴 금지).

## 결과물 5 — 배지 상세 및 진행률 화면

배지 대형 렌더(+진행 중이면 진행률 링) · 명칭 · 분류/등급 · **획득 조건**(예: "30일 연속 각 30분 이상") · **현재값/목표**(예: 18/30일) · 진행률 바 · 획득일(achieved_at; 소급으로 불명확하면 `historical_qualification` 표시, 날조 금지) · 상태 chip. "오늘 미달이어도 어제까지 연속기록을 즉시 실패로 처리하지 않음", "서버 동기화된 완료 기록 기준" 설명을 명시한다.

## 결과물 6 — 배지 획득 축하 UI

공부 타이머 종료·실제 학습 완료 **저장 완료 후 획득이 확정되면 한 번의 비차단 안내**(바텀시트/토스트). 구분:

- **신규 1개**: 배지 + 명칭 + 다음 목표 1줄 + [확인][배지함].
- **여러 개 동시**: "배지 N개 획득!" 1회 묶음, 개별 반복 팝업 금지.
- **소급(과거 기록 인정)**: "이전 학습 기록에서 N개" 1회 요약, 배지마다 반복 노출 금지.
- **다음 목표 안내**: 압박 없는 1개만. 8시간/100일 강요·스트릭 손실 벌칙 금지.

화면 전환·타이머 종료를 막지 않는다. 동기화 지연 시 종료 차단·반복 팝업 금지. `prefers-reduced-motion` 시 정적 표시. 첫 두 배지를 한 세션에서 얻어도 알림 1개로 묶는다.

## 결과물 7 — 홈 화면 연계

기존 홈 카드 레지스트리(`home_registry.dart`)에 **`availability:'release-hold'` 신규 카드 1장** 추가. 기존 D-Day·공부시간 구조 유지, 기본 노출은 그 아래. 카드 내용: 최근 획득 배지 1 + 다음 목표 진행률 1(접을 수 있는 작은 영역) + "전체 보기" 링크. **실제 데이터 없으면 미노출**(빈 홍보 카드 금지).

| 후보 | 권장 | 사유 |
|---|---|---|
| 최근 획득 배지 | 채택 | 성취 즉시 피드백, 데이터 1건이면 노출 |
| 다음 목표 진행률 | 채택 | 재방문 동기, 압박 없는 1개 |
| 나의 배지 바로가기 | 카드 푸터 링크 | 별도 카드 대신 |
| 학습 성취 요약(숫자) | 보류 | 홈 복잡도 증가, MY에 집중 |

홈을 불필요하게 복잡하게 만들지 않는다.

## 결과물 8 — 상태별 UI 및 접근성 명세

알림: 정상 0건/정상/부분 실패/전체 실패/캐시(결과물 1 표). 배지: 획득/미획득/진행 중/동기화 대기/계산 대기/소급 인정/정정 대기/HOLD(결과물 2). 공통 접근성: 색+형태+텍스트, ≥44/48px, 2× wrap, 스크린리더, reduce-motion, rank·성적예측 미표시.

## 결과물 9 — Codex 구현용 명세

- **화면/위젯**: 통합 알림센터(`notifications_page.dart` 확장: 세그먼트 필터, 공지 직접 표시, 부분 실패 배너, 출처별 페이지네이션), `BadgeView` 위젯, MY 배지함 섹션+하위 화면, 배지 상세, 축하 바텀시트, 홈 배지 카드(`release-hold`).
- **데이터 계약**: 알림은 기존 `noticeFeedProvider`+`notificationFeedProvider` 병렬. 배지는 서버 동기화된 완료 기록만 확정; projection 조회만, AI API 0. 진행률은 파생 cache.
- **인터랙션**: 탭 시 읽음 기록(렌더 아님), 허용 target만 이동, 축하는 저장 완료 후 1회·비차단.
- **구현 경계**: 운영 DB·지급·소급·배포·스토어 0. 신규 Catalog·배지 종류·색 추가 0. APP88/89 보존. badge/study 딥링크는 서버·앱 양측 승인 Migration 후. 공지 본문 개인 복제 금지. [P0-A/B 운영 패키지](notification-loading-fix-20261111.md#p0-ab-owner-적용-패키지--2026-11-30)와 독립.

---

## 배지 Premium Neon 재설계 — 2026-12-01 (콘셉트 3종 · OWNER 승인 대기)

> **2026-12-01 Owner 검수 결과: 아래 Neon Energy(선형 심볼+Glow) 및 25개 개별 심볼 디자인은 DESIGN_REJECTED.** 의미 전달 부족·발광 탁함·수집 욕구 부족. 전면 재설계로 **숫자 중심(30 DAYS·100 HOURS) + 프리미엄 금속 + 정밀 LED 네온**을 채택하고, 대표 배지로 **콘셉트 3종(A Precision Neon / B Black Titanium / C Future Collectible)**을 먼저 검수한다(STEP 1). 상태 **DESIGNED / OWNER_APPROVAL_PENDING**. 시각: [Premium 콘셉트 HTML](student-activation-ui-20261130/badge-premium-concepts.html).
>
> **제작 한계(정직 보고)**: 이 세션에 이미지 생성 AI 도구가 없어 AI 래스터 아트는 불가. 위 콘셉트는 고급 SVG/CSS 렌더(다층 LED·금속 그라데이션·숫자 타이포)이며 사진형 이미지로 포장하지 않는다. Owner가 포토리얼 자산을 원하면 별도 이미지 생성 도구 필요.
>
> 기존 Catalog·ID·등급·조건·정책·소급·HOLD는 변경 0. 숫자 중심이라 "모든 배지 고유 추상 심볼" 원칙은 폐기하고, 숫자화 불가 성취(첫걸음·논술)만 직관적 심볼. 승인 후 STEP 2~ 진행(대표 확장→25 전체→구현). APP89·운영 DB·지급·배포 0.
>
> 아래 Neon Energy / 개별 심볼 절은 **반려된 이전 방향의 기록**으로 보존한다.

### [REJECTED] Neon Energy 시각 리스타일 — 2026-12-01

상태 **DESIGN_REJECTED**(2026-12-01 Owner). Owner 디자인 방향(Future · Achievement · Neon Energy, 미래지향·차콜 메탈릭·외곽 네온)을 배지에 적용한 **시각 개선안**이었다. 기존 Catalog 25·ID·등급·획득 조건·**등급별 프레임 형태·분류별 심볼·데이터 계약·BadgeView 구조**를 변경하지 않는다. 렌더만 교체(차콜 fill + 네온 stroke + glow filter). 전체 25개 적용 전 **대표 5개(등급별)**로 검수한다. 시각 레퍼런스: [Neon 콘셉트 HTML](student-activation-ui-20261130/badge-neon-concept.html).

경계: Muselry 코드·자산·위키 미반입(디자인 방향만 차용, AGENTS §1 분리 유지), 테슬라 로고·고유 자산 비복제, 추가 API·유료 인프라 0, 평상시 지속 애니메이션 없음, APP89·운영 DB·지급·배포 변경 0.

### 스타일 규칙

- 내부: 짙은 차콜 메탈릭 메달(라디얼 `#232C3B→#0E131C`), 라이트/다크 어느 배경에서도 동일 다크 메달 → 작은 크기에서도 심볼 명확.
- 외곽: 등급 프레임 형태(보존)를 네온 stroke + 단일 blur glow로 점등. 과도한 Glow 금지(절제된 강도).
- 등급 구분 = **형태(보존) + 네온 색·강도 + 텍스트 라벨** 3중(색만으로 구분하지 않음). 네온: bronze 웜앰버(저강도) · silver 쿨스틸 · gold 브랜드 `#FFA300` · platinum 아이스시안 · **legend 브랜드 골드·앰버 이중 프레임(최상위)**.
- 중앙 심볼: 간결·정교, 밝은 라이트 stroke. 분류별 심볼은 기존과 동일.

### 상태 표현 (색 아닌 점등 범위·형태로 구분)

| 상태 | 표현 |
|---|---|
| 미획득 | 네온 OFF, 저채도 프레임, 자물쇠 |
| 진행 중 | 외곽 프레임을 따라 네온 라인 **부분 점등**(진행률 비례, `pathLength=100` dash) |
| 획득 완료 | 전체 외곽 프레임 점등 |
| 신규 획득 | 외곽을 따라 빛이 1바퀴 이동 후 전체 프레임·심볼 활성화(**1회성**) |
| 최상위(Legend) | 정교한 이중 프레임 + 강한 발광 |

진행률 100%가 서버 획득 확정을 대신하지 않는다(표시일 뿐 지급 아님).

### 렌더링·접근성·구현

- 파라메트릭 SVG + `BadgeView(category,grade,state,progress)` 구조 유지. Flutter 구현: CustomPainter + `Path.computeMetrics()`로 외곽 점등(dash), 발광은 `MaskFilter.blur`/그림자. 획득 연출은 1회성 트리거만, idle 루프 없음.
- 색만으로 등급·상태 구분 금지(형태+점등+라벨 병행). 작은 배지 심볼 가독, 터치 ≥44/48px, 스크린리더 라벨, `prefers-reduced-motion` 시 애니메이션 없이 최종 점등 표시.

### 검수·적용 단계

A 등급별 대표 5개 · B 미획득/진행중/획득 · C 진행률 25/50/75/100% · D MY 컬렉션 적용 · E 라이트/다크 · F 획득 애니메이션 콘셉트를 [Neon 콘셉트 HTML](student-activation-ui-20261130/badge-neon-concept.html)로 제시. **Owner 디자인 승인 후** Catalog 25개 전체에 적용하고 기존 [배지 디자인 시스템 HTML](student-activation-ui-20261130/badge-design-system.html)을 네온 버전으로 확장한다. 승인 전에는 기존 플랫 금속 버전과 네온 버전을 병존 기록한다.

### [REJECTED] Catalog 25 개별 디자인 검수판 — 2026-12-01

Owner가 배지 25개 **각각**의 명칭·조건·등급·디자인을 번호로 검토·지시할 수 있도록 개별 디자인 초안을 제작했다. 각 배지는 의미별 **고유 심볼**(동일 심볼 색만 변경 지양) + 등급별 네온 프레임, 획득(네온 ON)/미획득(네온 OFF) 쌍으로 제시한다. 기존 Catalog·ID·등급·조건·정책은 변경 0. 상태 **DESIGN 초안 / OWNER 검수 대기**(최종 확정 아님).

[Badge Design Review Board HTML](student-activation-ui-20261130/badge-review-board.html): B 전체 25개 컬렉션(번호별), A·E Catalog 번호·ID·명칭·카테고리·등급·조건·난이도·소급 표, C·D 카테고리별 검수 카드(획득/미획득·의도·심볼·프레임·네온·미확정·검수상태), F Owner 판단 미확정 사항. 번호(1~25)로 수정 지시 가능. `essay_growth`(25)는 HOLD.

## 정책 확정/미확정 정리 (재승인 불요 vs Owner 승인 대상)

### 이미 확정된 원칙 (재승인하지 않음)

[배지 설계](study-badge-system-v1-design.md#p0-개발-준비--2026-11-30-신규-릴리스-전용)에서 Owner가 확정한 사항. 이 문서는 이를 변경하지 않는다.

- 실제 행동 기반 + 확인된 성장 분리, 공부량은 Behaviour이며 성적 증거 아님.
- **로그인·광고·합격 예측 배지 금지.**
- 과거 실제 학습 기록 **소급 인정**, 중복 지급 방지, 획득 이력·시점 보존.
- 기존 ID/명칭/분류/등급 체계 재사용, 신규 Catalog·배지 종류 추가 0.

### 미확정 후보 (Owner 승인 대상 — 이번에 확정하지 않음)

| 항목 | 현재 후보값 | Claude 권장안 | 근거 |
|---|---|---|---|
| 명칭 | 기존 25개 명칭 | "성장하는 나"·"오늘도 성장"만 재검토 | 시간만으로 성적 향상 암시 우려; 나머지는 유지 |
| 등급 매핑 | B/S/G/P/L 5단계 | 유지 | 형태+금속+라벨 3중 구분으로 UI상 문제 없음 |
| 연속 임계 | 각 30분/일 | 유지 | 과도한 압박 없는 최소 유효 세션 기준 |
| 지급 방식 | 최초 1회 | v1은 최초 1회 | 알림·보관량·자격취소 복잡도 최소화 |
| 반복 획득 | daily/monthly 재획득 | **달성 이력 별도 표시**(배지 재지급 X) | period_key 반복은 복잡도↑; 이력 표기로 동기 유지 |
| 소급 범위 | 전체 동기화 기록 | dry-run 승인 후 backfill | 도달 시각 복원 가능하면 achieved_at, 불가면 `historical_qualification` |
| 테스트 계정 제외 | 미확정 | 구현 전 규칙 확정 | 관리자/검증 학습 제외 규칙 |
| 정정 회수 UI | 미확정 | RETRACTED 사건 기록, 자동 회수 금지 | 임계 상향이 기존 지급 자동 회수하지 않음 |
| `essay_growth` | HOLD | HOLD 유지 | 동일 시험·기준 비교 근거 계약 미확정 |

### Catalog별 조건·지급 요약 (분류 단위, 확정값 + 후보 표기)

per-ID 수치·명칭·등급은 위 [결과물 3 Catalog 표](#결과물-3--catalog-25개-배지-디자인) 참조. 아래는 지급 정책 차원 요약.

| 분류 (ID 범위) | 조건·수치 | 최초1회 (후보) | 반복 (후보) | 소급 | 미확정 | 권장·근거 |
|---|---|---|---|---|---|---|
| 시작 `start_first/start_hour` | 첫 유효 세션 / 누적 1h | ○ | × | 가능 | 테스트 계정 제외 규칙 | 유지. 유효 완료 세션 KST union |
| 누적 `total_10…1000` | 누적 10/30/50/100/300/500/1000h | ○ | × | 가능 | 명칭 2종 재검토 | 유지. cumulative union 집계 |
| 연속 `streak_3…100` | 3/7/14/30/60/100일 각 30분↑ | ○ | × | 가능(과거 최장 인정) | 30분 임계 | 오늘 미달이 어제까지 연속을 즉시 실패시키지 않음 |
| 일간 `day_1/3/5/8` | 한 KST일 1/3/5/8h | ○ | **이력 표기** | 가능 | 반복 지급 여부 | 재지급 대신 달성 이력. 8h 강요 메시지 금지 |
| 월간 `month_30/60/100` | KST월 30/60/100h | ○ | **이력 표기** | 가능 | 반복 지급 여부 | 재지급 대신 달성 이력 |
| 논술 `essay_first/revision` | 첫 completed / 부모 연결 재첨삭 completed | ○ | × | 가능(관계 입증시) | parent 관계 부재 추측 금지 | 실제 completed만, R은 검증된 부모관계만 |
| 논술 `essay_growth` | 동일 시험·기준 개선 판정 | — | — | HOLD | 비교 근거 계약 | **HOLD** — 시간/LLM 추정 지급 금지 |

## Codex 구현 인계 — 재설계 불요 기준

Codex가 별도 재설계 없이 구현을 시작할 수 있도록 확정한다. 브랜드 색은 실제 `lib/core/theme/app_theme.dart`의 `AppTokens` 공식 토큰 기준이다.

### 배지 자산 생성 방식

- **원본**: 심볼 6개 + 프레임 5개 + 상태 레이어(lock/ring/desaturate)를 개별 벡터로 `assets/badges/source/`에 보존. 25개 완성 래스터가 아니라 **파라메트릭 조합**. 원본 바이트 보존·덮어쓰기 금지([brand README](../assets/brand/README.md)).
- **런타임**: `flutter_svg`로 코드 내 조합. 축하/공유 고정 씬만 2x/3x PNG 파생.

### SVG 프레임·심볼 규격

레퍼런스 [HTML](student-activation-ui-20261130/badge-design-system.html) `badgeSVG()` 구현을 Flutter로 포팅.

- 캔버스 `viewBox 0 0 100 100`, 중심 (50,50).
- 프레임 경로(등급): bronze=원(r40) · silver=rect(12,12,76,76,rx22) · gold=방패 path · platinum=육각 path · legend=16점 성형 path(외 r42/내 r30).
- 금속 그라데이션: 세로 2-stop(아래 표 금속 토큰), frame stroke `#00000022` 1.5.
- 심볼(분류): stroke-width 3, round cap/join, 흰색 ink. 채움 심볼 = 시작/연속, 선형 심볼 = 누적/일간/월간/논술.
- 진행률 링: r46, track `#EDF0F3` 4px, 진행 `AppTokens.primary(#FFA300)` 4px round, -90° 회전, dashoffset = 둘레×(1−progress).
- 미획득: frame `#D7DCE3`, 심볼 `#AEB6C1`, 우하단 자물쇠. HOLD: frame `#E8ECF1`, 심볼 `#9AA3B0`.

### BadgeView 위젯 계약

```dart
enum BadgeCategory { start, total, streak, daily, monthly, essay }
enum BadgeGrade { bronze, silver, gold, platinum, legend }
enum BadgeState { earned, locked, progress, syncing, hold }

class BadgeView extends StatelessWidget {
  const BadgeView({
    required this.category,
    required this.grade,
    this.state = BadgeState.earned,
    this.progress,   // 0.0–1.0, state==progress일 때만 링 렌더
    this.size = 92,
    super.key,
  });
  // Semantics label: "<분류> <등급> 배지[ 미획득/보류]"
}
```

progress 100%가 서버 획득 확정을 대신하지 않는다(상태는 서버 데이터로 결정, 진행률은 표시만).

### 디자인 토큰 (app_theme.dart 공식값)

| 역할 | 토큰 | 값 |
|---|---|---|
| 브랜드/강조/링 | `AppTokens.primary` / `brand` | `#FFA300` |
| 소형 텍스트 오렌지 ink | `AppTokens.primaryInk` | `#A94B00` |
| 본문/제목 | `AppTokens.textPrimary` (navy) | `#1B2A4A` |
| 보조 텍스트 | `textSecondary` / `textTertiary` | `#5B6472` / `#8A93A3` |
| 페이지/카드 | `background` / `surface` | `#F4F6F8` / `#FFFFFF` |
| major 테두리/그림자 | `majorSurfaceBorder` / `majorSurfaceShadow` | `#C4CCD7` / navy 5% (0,2,4) |
| 성공/정보/위험 ink | `success`/`info`/`dangerInk` | `#1F9D57`/`#2563A8`/`#B42332` |
| 라운드/간격 | `radiusMd` / `space16` | 14 / 16 |
| 금속(배지 전용 신규) | bronze/silver/gold/plat/legend | HTML `:root` 참조 |

### 화면별 컴포넌트

- 통합 알림센터: `notifications_page.dart` 확장 — 세그먼트 필터, 공지 직접 표시 타일(제목+2줄), 고정 영역, unread dot, 부분 실패 배너, 출처별 페이지네이션, 모두 읽음.
- `BadgeView`(위), MY 배지함 섹션+하위 화면, 배지 상세(링+조건+현재값+획득일), 축하 바텀시트(1개/N개 묶음/소급 요약), 홈 배지 카드(`home_registry.dart`에 `availability:'release-hold'` 1장).

### 화면 상태·전환

- 알림: 로딩→정상0건/정상/부분실패/전체실패/캐시. 탭 시 읽음 기록(렌더 아님)→허용 target 이동.
- 배지: earned/locked/progress/syncing/계산대기/소급/정정대기/HOLD. 저장 완료 후 획득 확정 시 1회 비차단 축하(화면 전환·타이머 종료 차단 금지).

### 접근성 기준

색+형태+텍스트 3중, 터치 ≥44/48px, 큰 글자 2× wrap, 스크린리더 라벨, `prefers-reduced-motion` 시 축하 애니메이션 정지, rank·성적예측 미표시.

### API·DB 의존성

| 영역 | 상태 | 비고 |
|---|---|---|
| 공지 `notice_list/detail/mark_read` | 운영 존재 | 그대로 사용 |
| 개인 알림 `user_notifications_list` 외 3 | **미설치** | [P0-B 소비 계약 설치](notification-loading-fix-20261111.md#p0-ab-owner-적용-패키지--2026-11-30) 승인 후 |
| 배지 `my_badges`/`set_representative_badge`/`recompute_user_badges` | **미구현** | 설치 차단 설계 초안만 |
| 배지 테이블 catalog/awards/events/progress/profile/jobs | **NOT_DEPLOYED** | 운영 테이블 0 |
| badge/study 딥링크 target | 미허용 | 서버·앱 양측 승인 Migration 후 |

UI는 projection 조회만, AI API 0, 알림 발송 0.

### HOLD 상태 기능 노출 정책

`essay_growth`(논술 성장 기록)는 **카탈로그에 HOLD 상태로만** 표시하고 진행률 계산·지급을 하지 않는다. 비교 근거 계약 확정 전에는 상세에서 "준비 중" 안내만 노출하거나, Owner 선택 시 전체 미노출도 가능. 시간/LLM 추정으로 지급 상태를 만들지 않는다.

## 단계·승인 경계

- PHASE(UI): 이번 Claude 설계 완료. Flutter 구현·실기기 QA는 별도 개발일(기존 PHASE B 추정 4~6일은 정책 확정 이후 추정이며 출시 약속 아님).
- **Owner 결정 필요**(변경 없음, 기존 후보 유지): 명칭/등급, 일 30분, 최초1회 vs 반복, 소급 범위, 정정 회수 방식, 성장배지 HOLD. **Claude 결정 영역**(이 문서에서 설계): 알림 첫화면 정보량·필터·부분 실패/캐시 표현, 배지 등급 형태 체계·미획득/진행률 표현·묶음 축하·접근성·알림 피로 완화.
- 운영 DB·backfill·지급·출시는 각각 승인 전 금지.

## 검증·한계

이번 산출물은 UI/UX 설계 문서 + 시각 레퍼런스 HTML이다. Flutter 구현·단위 테스트·실기기 QA는 수행하지 않았다(NOT_IMPLEMENTED). HTML 레퍼런스는 브라우저 렌더 확인만 했고 Flutter 픽셀 일치를 보장하지 않는다. 운영 데이터·실계정·배지 지급·알림 발송은 0건.


## 2026-12-01 PR #11 공식 통합 및 A~H 렌더 검수

Owner의 PR 병합 승인은 디자인 최종 승인과 구분한다. Neon 상태는 **DESIGNED / OWNER_APPROVAL_PENDING / NOT_IMPLEMENTED**. Catalog 25개 전체 리스타일은 승인 전 진행하지 않는다.

PR #11(6544a14)은 Wiki Markdown·HTML 2파일만 변경했다. 동일 A~F 내용은 main의 9757166에 선행 반영됐고 8790a70에서 G·H가 추가됐다. add/add 충돌은 최신 main HTML을 바이트 동일하게 유지하여 해결했다. 기존 9종 설계·통합센터·ACK 운영 패키지 및 다른 작업자의 변경을 보존했다. CI check 등록 0건으로 CI PASS가 아니라 NOT_CONFIGURED다.

기존 [Neon HTML](student-activation-ui-20261130/badge-neon-concept.html)을 로컬 Chrome headless에서 실제 렌더링했다. A 등급5종, B 상태3종, C 진행률4종, D MY 컬렉션, E 라이트/다크, F 획득 연출, G 80/56/40/28px, H 플랫/Neon 비교를 각 PNG로 캡처해 Owner에게 제출했다. JavaScript 오류0, 390px viewport/document 폭 모두390(가로 넘침0). F 재생 후 최종 심볼 opacity=1, reduced-motion에서도 최종 심볼 opacity=1 확인. 작은 28px 심볼의 실제 앱 가독성 및 접근성 대비 전수 측정은 별도 검수 대상이다. Flutter·iOS·Android 실기기 NOT_TESTED.

APP 코드·APP89·운영 DB·배지 지급·배포·스토어 제출 변경0. 공식 검사 결과는 구조/Git 정합성 범위이며 디자인 승인이나 제품 구현 완료를 뜻하지 않는다.

Git 병합 SHA는 `51629f4aef17dec0a4de8eb8eb2ad6201ca9696d`이며 부모는 최신 main `a0ebf03`과 PR HEAD `6544a14`다. 원격 main 일치 및 `check_wiki_handoff.py --official` PASS 확인. 단 GitHub 이벤트상 PR은 병합 Push 전 2026-12-01 14:51:52 KST에 별도로 CLOSED됐고, API merged=false/merge_commit_sha=null이다. 재열기는 GitHub에서 거부됐다. 따라서 **Git 공식 main 통합 완료 / GitHub PR UI는 CLOSED(MERGED 아님)**으로 구분한다. CI 미구성을 PASS로 기록하지 않는다.


## 2026-12-01 Precision Neon PHASE 1 실제 구현

Owner가 우선 요청한 PHASE 1의 구현·검수 후보를 제출했다. 공식 main 4b6e8dd에서 분리한 `codex/student-activation-precision-neon` 개발 브랜치이며 APP88 소스 기준에 추가 위젯/검수만 구현했다. APP89 b894ffb 및 IPA/AAB/Archive는 변경하지 않았다. 향후 신규 릴리스 통합 시 APP89 포함 기능을 별도 대조해야 하며 현재 main 기반 샘플을 신규 출시 후보로 표시하지 않는다.

### 실제 산출물

- [기존 25개 검수판](student-activation-ui-20261130/badge-review-board.html)을 실제 Flutter PNG로 갱신. 각 번호/ID/이름/분류/등급/조건/원천/소급/미확정/구현/Owner 상태 제공. 별도 인수인계 문서 생성 없음.
- [대표7개 Native 렌더](student-activation-ui-20261130/precision-neon-flutter/representatives.png), [동일 등급 상태·28/40/56/80px·라이트](student-activation-ui-20261130/precision-neon-flutter/states-and-sizes.png). 개별 512×512 투명 PNG50장+검수판2장. 25번은 양쪽 모두 HOLD로 표시하며 획득 가능 표현 금지.
- [Owner 제공 Concept A 원본](student-activation-ui-20261130/precision-neon-reference/concept-a.png), [25개 방향 이미지](student-activation-ui-20261130/precision-neon-reference/catalog-direction.png)는 디자인 참고만. 숫자·등급·조건을 데이터로 수입하지 않음.
- 개발 코드 `lib/features/badges/badge_catalog.dart`, `badge_view.dart`, `assets/badges/metadata/catalog-review-v1.json`, `test/badge_precision_neon_test.dart`. 기존 제품 진입점/라우터/pubspec/타이머/알림 API 변경0. Native Canvas·번들 Pretendard 재사용, 이미지 API/네트워크0.
- 정적 PNG 방식과 비교해 숫자 정확성·동적 진행률·오프라인·용량을 위해 해상도 독립 Native Painter를 우선 구현했다. PNG는 동일 Flutter 위젯의 검수 출력이며 앱에 번들하지 않는다. 승인되면 같은 위젯을 실제 Native UI에서 사용 가능. **원화와 동등한 아트 품질 또는 최종 자산 승인으로 판정하지 않는다.** 필요시 승인된 고해상도 소재층으로 교체 가능한 후보이며 낮은 품질을 최종 완료 처리하지 않음.
- 원형 메달, 다크 내부, 절제된 금속 테두리, 숫자 중심 표기. grade는색 외 하단 각인1~5/월계/왕관 및 Semantics 라벨로 구분. 1회900ms 점등·reduced-motion즉시완료·진행률clamp·NaN보호. 100%progress는earned로변환하지 않음. HOLD 우선.

### Catalog 정합성 및 미확정 정책

25/25 ID·명칭·등급·조건은 [공식 Catalog 표](study-badge-system-v1-design.md#초기-catalog-25개-후보)와 테스트로 일치. 누적10/30/50/100/300/500/1000시간, 일간1/3/5/8시간, 월간30/60/100시간. 이미지의750시간·일간2시간·월간일수·논술3회는 반영하지 않음. 공식 표의100시간은Gold,첫논술은Bronze,등급을이미지에맞춰변경하지않음.

확정 원칙: 실제 학습 기반, 과거 유효 기록 소급 인정, 중복 방지·이력/시점 보존, 로그인/광고/합격예측 제외, essay_growth HOLD. 재승인 요청하지 않는다. 기존 공식 Wiki에 미확정으로 남은 아래 항목만 판단 필요:

1. Catalog25 기재 이름·등급·수치 조건의 개별 최종 승인 상태. 현재값을 임의 변경하거나 승인됐다고 소급표시하지 않음.
2. 연속일 각30분, 첫 유효 기록1초 후보. 일/월은KST시간 union 계약을 재사용하며기록의유효성·제외규칙승인필요.
3. 최초1회 vs 일간/월간 반복 지급.
4. 소급인정원칙은확정, 관리자/테스트/비정상기록 제외범위 미확정.
5. 기록수정/삭제시회수·안내와조건version변경시기존획득보존처리.
6. 실제completed·부모연결재첨삭조건최종승인. 성장판정근거는HOLD유지.

### 검증 결과와 범위

- Flutter3.47.6: 배지6검사 PASS. Catalog25, metadata매핑, HOLD강제, progress100%비승격, NaN, Semantics, 신규점등1회, reduced-motion, 25×5상태·28px·라이트/다크·2배텍스트, 실제PNG렌더. 초기테스트의Semantics해제시점/캡처runAsync 문제는테스트하네스에서수정후재실행완료.
- 변경범위 analyze: No issues found. 기존알림·학습홈·MY 회귀36검사 PASS. 전체앱테스트/실기기/iOS·Android빌드 NOT_TESTED.
- 검수HTML Chrome: 카드25/이미지52 정상로딩, JS오류0, 1100/390px가로넘침0.
- 검수PNG9,808,902bytes(약9.36MiB)는Wiki전용,앱PNG추가0bytes. 실제APP패키지증가/AOT크기/기기GPU·배터리측정 NOT_TESTED. 작은28px 단위텍스트는 확대상세·접근성라벨이필요하며실기기가독성승인미완료.
- PHASE1 코드/검수자료 IMPLEMENTED·TESTED, 개별디자인 OWNER_REVIEW_PENDING. 엔진/RPC/실제지급/소급dry-run/MY·홈진입/통합센터새UI는후속PHASE2~4 NOT_IMPLEMENTED. B소비복구는기존DONE을유지하며재적용/진단반복0. 이번운영DB조회·변경/ACK작업/배포/지급/스토어0.

보존7질문은 기존 [배지 설계](study-badge-system-v1-design.md#저장-선택-전-일곱-보존-질문) 답변을 재사용했다. 이번 코드는 표시전용 정의와 위젯이고 학생 원본·집계·지급 저장소를 새로 선택하지 않는다. 실제생산backend 계약을검증했다고확대하지않는다.


## 2026-12-01 PHASE 1 개선 및 PHASE 2~4 구현

**PARTIAL — 개발 코드·격리/Flutter 검증 완료, 디자인·정책·운영 활성화·신규 출시 승인 대기.** 소스 `8cf93f0`부터 개발 브랜치에 보존. 공식 main에는 Wiki/검수화면만 선택 게시하며 제품 코드를 병합하지 않는다.

### 실제 디자인·Native 화면

- [기존 검수판의 대표7개 전후 비교](student-activation-ui-20261130/badge-review-board.html#revision), [수정7개 실제Flutter](student-activation-ui-20261130/precision-neon-v2/representatives.png), [96/64/44/32px·상태·배경](student-activation-ui-20261130/precision-neon-v2/states-and-sizes.png). 이전 획득/수정 획득/이전 미획득/수정 미획득 순서. 기존1587f3d painter를 test-only fixture로 보존해 동일 엔진/크기로 렌더했다.
- 얇은 광원core/확산/금속반사, 선명한숫자, 깃발·펜촉·월계수 소재, Legend 이중bezel/왕관 보강. 지정7개만 수정. 기존18개·Catalog25 유지, 전체25 추가 리스타일 승인 대기. DESIGN_DIRECTION_APPROVED / INDIVIDUAL_ASSET_REVIEW_PENDING.
- [MY 컬렉션](student-activation-ui-20261130/precision-neon-v2/badge-collection.png), [상세](student-activation-ui-20261130/precision-neon-v2/badge-detail.png), [홈요약](student-activation-ui-20261130/precision-neon-v2/badge-home.png), [묶음축하](student-activation-ui-20261130/precision-neon-v2/badge-celebration.png)는 **앱테마·실제 Flutter 위젯+합성fixture 화면**, 실제학생/실기기/운영지급 증거가 아니다.
- Native 컬렉션6분류, 조건·단위·현재값·다음목표·별도 달성/등록날짜, HOLD25번 목표분모제외, 신규900ms1회점등/reduced-motion. 정확한 과거날짜 불명 안내. 본인 실제 서버값만 표시하고 null은 갱신대기. 획득·현재progress를 혼동하지 않음.
- MY 진입·기존 공부시간 카드 내부 작은 홈요약·/my/badges 추가. HomeRegistry/default/설정ID 불변. BADGES_RELEASE_ENABLED 기본false+서버APPROVED/enabled 이중gate. 비활성 시 새 메뉴/RPC요청 없음. Study 저장 완료와 Badge 조회를 결합하지 않고 synced기록 변경 후1회refresh. 중복조회·8초timeout·계정별초기화·지연응답/ACK경합 차단.
- 묶음축하는 서버ACK 성공 이후 제거. 실패·재시도 유지, 확인한ID는 늦은조회로 부활하지 않음. 소급팝업폭탄 없음. 현재cache는 계정별메모리이며 재실행오프라인에서는 서버획득이력을 만들어내지 않고 오류/재시도. Painter 자체는 offline렌더.

### 통합 알림센터

[전체](student-activation-ui-20261130/precision-neon-v2/notification-center-all.png) · [부분실패/캐시](student-activation-ui-20261130/precision-neon-v2/notification-center-partial-cache.png). 기존NoticeApi·개인NotificationApi 재사용, 공지본문 복제/신규공지DB/관리자재개발 없음. 최초진입직접공지·업데이트요약2~3줄, 전체/서비스소식/나의알림, 고정우선+날짜정렬. 공지20/개인50 pagination 및 출처별더보기. 두source 독립조회·8초timeout·각영역retry, 정상0건/부분/전체실패/cache 구분. 인증대기 중에도 공개공지 조회를 먼저 시작한다. 계정전환시캐시비움·이전응답폐기. '나의 알림 모두 읽음'은 기존 개인RPC만 적용, 공지읽음기록과 분리. 기존공지상세 진입 보존.

신규 badge_earned/badge 소비 및 /my/badges 경로 준비. 기존 APP88/89 unknown type 안전fallback을 유지하고 실제 badge 개인알림생성은 별도 DB후보승인 전0. 임의입시/학습/신규자료 알림생성기를 추가했다고 보고하지 않는다.

### 검증 및 릴리스 경계

- 배지(디자인5+Native15) **20 PASS**, 실제DB JSON→Flutter parser 포함. 별도디자인렌더6/Native렌더1 PASS(중복테스트 합산하지 않음).
- 통합센터+기존알림/공지/repository **66 PASS**. 별도렌더포함실행20 PASS. 학습core/repository/focus/home·MY회귀 **72 PASS**. 합계서로다른범위158 PASS. 신규통합코드 정적분석 No issues. 전체repository테스트 PASS 주장 아님.
- DB41격리PASS 및 승인후적용순서는 [엔진실제구현](study-badge-system-v1-design.md#2026-12-01-phase-2-구현). 미승인정책을 test fixture에서만 활성화했다.
- Android debug APK 빌드 PASS,233820775bytes(약223MiB,멀티ABI debug). PNG 배지asset0개. 변경 전 동등build를 만들지 않아 용량증가/AOT release차이/GPU·배터리실측 NOT_TESTED. 검수PNG는Wiki전용이며 앱번들아님. 기존Gradle/AGP/Kotlin의향후지원종료경고가있으나이번업그레이드범위아님.
- iOS Simulator debug 빌드 PASS(서명/설치 없음, Xcode73.2초). iPhone12ProMax unavailable, Android연결0으로 양OS 실기기·로그인/실제획득/운영알림 NOT_TESTED. 설치·APP89IPA/AAB/Archive변경0. 기존 사용자데이터·Credit/결제/ACK·Provider·운영배포/지급0.
- 신규릴리스 번호미정. 현재개발branch는출시88기반이며 APP89 b894ffb 후보포함기능을검증후선택통합해야함. 이번debug산출물은스토어후보아님. 최종25디자인·정책·운영DB·소급·APP출시는별도Owner승인.

### Owner 판단 범위

대표7개디자인→승인후전체25. 첫걸음최소시간(기존1초/권장5분),연속일30분,최초1회/반복성취노출,증거기반테스트제외,정정삭제시획득보존/부정무효화,day_8명칭후보,최종Catalog조건. 소급인정·KST union·실제학습기반·기존이력보존·성장HOLD 원칙은이미확정으로재승인요구하지않는다. 정책결정후운영dry-run·실기기·실행자활성화및신규릴리스검수로진행한다.

최종 검수 보완: `be3470e`에서 렌더fixture의 ProviderScope 재사용을 분리하고 실제 묶음축하 표시→확인→제거를 검증했다. [확인 이후 화면](student-activation-ui-20261130/precision-neon-v2/badge-celebration-acknowledged.png). 기존52PNG hash동일,검수판67PNG참조/압축데이터정합PASS. 이미지표시증거를 실제지급으로 확대하지 않는다.


## 2026-12-02 독립 배지 페이지 및 출시 준비

**PARTIAL — 제품 구현/자동 검증 완료, 디자인·정책·운영·출시 승인 대기.** 개발 소스 `5aea2f3` (브랜치 `codex/student-activation-precision-neon`). 공식 main 게시 범위는 Wiki/검수 화면뿐이다. 배지 지급과 서버/APP 게이트 OFF, 운영 DB/ACK/배포/스토어 변경0. 기존 APP88·APP89 IPA/AAB/Archive 보존.

### 실제 제품 변경

- 홈 상단 **알림 → 배지 → 홈 편집**. 좁은 화면/큰 글씨에서는 제목과 액션 행을 나눠 과도한 축소를 방지한다. Native 메달 아이콘과 접근성 라벨, 신규 점은 동일 BadgeController를 사용한다.
- 독립 `/badges` 페이지, 기존 `/my/badges`는 redirect. MY/홈/축하/알림이 같은 컬렉션을 재사용한다. 알림에서 push 후 뒤로 가면 알림 목록과 읽음 상태가 보존된다. 페이지 진입·알림 읽음·모두 읽음은 배지 ACK가 아니다. 명시 확인 및 서버 ACK 성공 이후에만 신규 표시를 제거한다.
- BadgeExperienceTheme: 배경 #141619, 본문 #F5F5F5, 보조 #90959D, 구분 #292D33. Badge 컬렉션/상세만 다크 적용. 기존 shell에 시스템 UI 영역을 명시해 pop 시 라이트 테마/상태바 복원을 검증했다. 다른 페이지 전체 테마 변경 없음.
- 6분류 단일 세로 스크롤·모바일3열·접근성2/1열·태블릿4/6열. 개별 사각 카드 제거. Catalog25 유지, 활성 상태에서 획득 가능 분모를 계산(현재24), essay_growth HOLD 유지. 상세는 실제 현재값/획득 이력/동일분류의 실제 다음 목표만 표시한다. fixture의 획득 후 현재값 감소 예시는 이력 보존을 보여주며 임의 지급을 뜻하지 않는다.
- MY는 어두운 요약에 실제 최근 획득 최대4개. 기존 HomeStudyCard 내부 작은 요약 유지, Home Registry 및 사용자 설정 불변. 추가 강제 홈 카드 없음.
- feature 비활성, 서버 미설치, timeout, 비정상 응답, 일반 요청 실패를 구분. 메모리 캐시·계정 격리·동시 요청 합치기 유지. 새로운 polling/디자인 API 없음. 첫 필요 조회를 여러 진입점이 공유하며 모든 진입을 별도 fetch로 만들지 않는다.
- 대표7개의 12/1 Native 개선을 재사용했다. 디자인 방향 승인과 개별 자산 승인은 별개. 나머지18 추가 리스타일은 승인 전 미실행. 최종25 확정 아님.

### UI01–UI25 실제 화면

[기존 검수판의 12/2 실제 Flutter 화면](student-activation-ui-20261130/badge-review-board.html#product-20261202). HTML 목업이 아니라 실제 Flutter 위젯 테스트 raster이며 **전부 합성 fixture**다. 운영 사용자·실기기·실제 지급 PASS로 확대하지 않는다. 렌더 하네스만 번들 Pretendard/테스트 글꼴을 주입했다. 대표7 전후 이미지는 기존 검증 자료를 재사용했다.

| 검수 | 화면 |
|---|---|
| UI01 대표7 전후·상태·크기 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/../precision-neon-v2/representatives.png) |
| UI02 전체 컬렉션 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/collection-full.png) |
| UI03–04 상단 알림→배지→홈 편집 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/home-header-390.png) |
| UI05–06 독립 다크 상단·3열 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/collection.png) |
| UI07 획득·미획득 비교 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/../precision-neon-v2/states-and-sizes.png) |
| UI08 상세·현재값·다음 목표 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/detail.png) |
| UI09 MY 최근 최대4개 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/my.png) |
| UI10–11 신규 점·기존 홈 내부 요약 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/home-header-390.png) |
| UI12 배지 조회 실패에도 타이머 저장 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/study-finished.png) |
| UI13 단일 신규 획득 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/single-live.png) |
| UI14 여러 신규 획득 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/multiple-live.png) |
| UI15 소급 요약 축하 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/celebration.png) |
| UI16 알림 전체 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/UI16-center-all.png) |
| UI17 서비스 소식 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/UI17-service.png) |
| UI18 나의 알림 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/UI18-personal.png) |
| UI19 알림→공통 배지 페이지 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/UI19-badge-destination.png) |
| UI20 부분 실패·캐시 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/UI20-partial-cache.png) |
| UI21 정상 0건 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/UI21-empty.png) |
| UI22 라이트→다크 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/dark-direct-390.png) |
| UI23 원래 테마 복원 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/home-restored-390.png) |
| UI24 320px·큰 글씨 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/home-header-320.png) |
| UI24 접근성 2열 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/small.png) |
| UI25 태블릿 4열 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/tablet.png) |
| UI25 태블릿 6열 | [Flutter PNG](student-activation-ui-20261130/badge-experience-20261202/tablet-wide.png) |

### 검증 결과와 실제 한계

- Flutter 관련 **187 PASS** (배지/알림/학습 타이머·저장/홈/MY/라우터 회귀 포함). `test/badge_entry_integration_test.dart`는 실제 router·홈에서 아이콘 순서, 알림/편집 동작, direct/legacy 진입, 공유 조회1회, 신규 점 보존, 라이트 복귀 및 SystemChrome style 복원, 배지 실패 시 학습 기록 저장을 검증했다.
- 렌더 검증 별도: 배지1, 알림4, 실제 router3 PASS. 스냅샷은 수동 검수 자료이며 골든 이미지 동일성 또는 실기기 성능 PASS가 아니다. 변경 범위 analyze: No issues found.
- Android debug 및 iOS Simulator debug 빌드 PASS (Flutter3.47.6, QA `BADGES_RELEASE_ENABLED=true`, 운영 서버 gate는 OFF). APK 233,820,775 bytes. 12/1 기록과 같은 크기이나 debug 압축 크기만으로 AOT/최적화 릴리스 크기 또는 성능 개선을 판정하지 않는다. 배지 PNG 앱 번들0, Wiki PNG만 추가.
- 새 DB 큐 결함6검사 + dry-run 요약2검사 PASS. 기존 DB41 시나리오는 이전 PASS 재사용, 이번 전체 재실행 아님. [정책·SQL 원문·실행자 준비](study-badge-system-v1-design.md#2026-12-02-정책-비교-및-운영-준비).
- iPhone12ProMax 연결정보는 있으나 unavailable, Android 실기기 없음/ADB 목록0. iOS/Android **실기기 NOT_TESTED**, Simulator는 빌드만 PASS(설치·실행 QA 아님). GPU·스크롤FPS·배터리·업데이트·실제계정·운영dry-run NOT_TESTED. 기존 Gradle/AGP/Kotlin·SDKXML 및 flutter_tts SPM 경고는 후속 호환성 점검 대상이며 이번 의존성 변경 없음.

### 신규 릴리스 통합 경계

개발 소스는 APP88 `08345b69` 기반이다. APP89 `b894ffb4`/빌드소스 `76cc4050`의 D-Day·무료2 안내는 아직 이 브랜치에 포함되지 않았다. APP89 후보 HEAD와 빌드소스 사이 lib/test/pubspec 변경은 없다. 선택 통합 후보10경로: `supabase_day_event_repository.dart`, `day_event_providers.dart`, `admission_day_event.dart`, `day_event.dart`, `day_event_repository.dart`, `day_target_card.dart`, `admission_day_event_test.dart`, `admission_day_event_smoke_test.dart`, `essay_beta_credit.dart`, `essay_beta_credit_test.dart`. 이번 변경과 직접 파일 충돌은 없지만 통합 후 D-Day/무료2 정책 gate 회귀가 필요하다.

APP89 소스/산출물은 변경하지 않았다. 기존 APP89 버전/pubspec·서명·Archive를 복사해 덮어쓰지 않는다. 신규 버전/빌드는 출시 범위 승인 이후 결정. 이번 결과는 IMPLEMENTED/TESTED/QA BUILT이고 UPLOADED/SUBMITTED/RELEASED가 아니다. Owner 판단: 대표7→나머지18 디자인, 미확정 지급정책, HOLD 노출/UI, DB 설치, 소급 및 활성화, APP89 독립출시/신규통합출시. 이미 확정된 KST·union·유효과거인정·이력보존 원칙은 재승인 요청하지 않는다.


## 2026-12-02 최종 디자인 UX 개선

소스 `369f573`. **IMPLEMENTED / TESTED, 최종 UI·개별 디자인 승인 대기**. Precision Neon V2 대표7과 기존18 painter/ID/등급/조건 불변. 검토의 승인 권장은 Owner 개별 승인으로 간주하지 않으며18개 추가 리스타일 미실행.

- 컬렉션은 명칭·핵심 조건만 표시하고 반복 획득/미획득 텍스트 제거. 상태는 점등과 기존 Semantics/상세에 유지. 기술용어 대신 첫 공부 완료/누적 10시간/3일 연속 학습/하루 3시간/월간 30시간/첫 논술 첨삭 완료를 표시한다. 상세는 현재 후보의 정확한 조건(첫1초,연속일30분 등)을 설명하며 실제 정책 변경0.
- 요약14/24·58%와 얇은 bar. 기존3열·크기·차콜·카테고리 유지, 행24→18dp/분류28→24dp 조정. 학생용 컬렉션에서 HOLD숨김 및 제외 안내 제거는 이번Owner 요청의 개발 UX 후보로 구현; Catalog25/HOLD/지급제외 유지, 운영 공개 정책/활성화 변경0. 최종화면 승인 대기.
- 정상 fixture는11월1–13일과24–30일에 각5시간, 합계100시간/월100시간/하루최대5시간/현재7일·최장13일,논술0건. 시작2+누적4+연속2+일간3+월간3=14/24(58%). 누적1/10/30/50/100시간은 모두 획득,300시간33.3%·500시간20%·1000시간10%. 과거 시각/현재시각도11/30로 일치시켰다. 과거 100h만획득·현재25h fixture는 정상 표본으로 사용하지 않는다.
- 정정 예외 fixture(획득100h·현재5h)는 별도 테스트 이름/코드로 분리. 정상 획득 이력 보존과 현재 진행률 감소를 혼동하지 않는다. 명시적 revoked는 earned로 표시하지 않음.
- 실제 기존 엔진을 격리DB에서 재검증: **46검사 PASS**(기존41+누적단계/진행률/재소급/정정/명시무효화5). 100h에서 모든하위획득, 재소급중복0, 기록삭제정정후획득보존/진행0, 명시무효화대상만revoked 확인. 엔진/SQL Migration 수정0, 운영조회/변경0.
- Flutter **36 PASS**(실제렌더 포함): 컬렉션 문구/HOLD숨김/Semantics/정상·예외/홈라우터/테마복원/알림연계/학습저장/기존Painter검사. analyze No issues found. 테스트 초기 실패는 기존2개획득기대값/scroll tap 위치 및 격리원복후gateOFF 하네스였고 수정후PASS. 이번 전체앱테스트·새플랫폼빌드·실기기·GPU측정 NOT_TESTED, 이전빌드결과와 구분.

[실제 Flutter A–I 검수판](student-activation-ui-20261130/badge-review-board.html#final-polish). A 전체25는 현재자산을 실제Flutter로 함께 렌더(학생수집진행이 아님). B~I는 정상 합성fixture이며운영학생이아님. I정합성은 B컬렉션/E·F상세 및 격리5검사가 근거다. 운영DB/지급/ACK/APP89/배포/스토어변경0. 별도SQL/지급엔진/알림센터를 재개발하지 않았다.


## 2026-12-02 전체 출시 준비 검증

기준 구현369f573/개발0f716b8, 공식4391beb 복원. 제품코드·디자인·정책·엔진 변경0. **전체 PARTIAL / 출시 차단 있음**. 대표7 개별승인 미수신, 나머지18 리스타일 미실행; [실제25개 최종검수판](student-activation-ui-20261130/badge-review-board.html#final-polish)은현재7V2+기존18/HOLD를정확히표시한다. 이전36PASS는변경범위검사이며이번전체와분리한다.

### 전체 QA

- `./tool/flutterw test --no-pub --reporter expanded`: **2686 PASS / 9 SKIP / 0 FAIL**. 홈/MY/타이머/알림/논술LAB 포함 repository test 전체. integration_test의실기기/스토어업데이트까지포함한결과아님.
- 전체 `./tool/flutterw analyze --no-pub`: No issues found.
- 배지DB 전체 `run_isolation.py`: **46 PASS**, 별도 `operational_readiness_test.py`: **6 PASS**. 로컬PG17의일회용DB, RLS/권한/중복/동시성/소급/정정/기록보존원복재적용/queue격리포함. 전체운영서비스모든SQL테스트를뜻하지않음. 정책은fixture에서만명시활성화.
- Android debug PASS, iOS Simulator debug PASS(31.9초). QA BADGES_RELEASE_ENABLED=true; 운영서버gate는미설치/OFF. 이번서명릴리스/IPA/AAB/Archive 생성0. 기존 Gradle/AGP/Kotlin 및 flutter_tts SPM 호환성경고유지.
- iPhone12ProMax unavailable, ADB실기기0. 실기기/88→신규앱업데이트/실제계정/로그인·논술제출·GPU성능 **NOT_TESTED**. 기존실제Flutter A–I 렌더재사용, 디자인재작성0.

### 운영 읽기 전용 확인

2026-12-02 프로젝트stlhijzpjfgwwdgunlsd 메타데이터SELECT만수행. badge_private/my_badges/badge_celebration_ack 모두없음, cron의badge작업0. pg_cron/pg_net는설치돼있지만배지실행자로연결되지않음. source study_sessions(active_segments jsonb/완료시각/포함여부),essay_exam_private.runs(계정/시험/parent/state/result/완료시각),user_notifications 컬럼이후보사용계약과일치. 알림RLS=true,anon/authenticated/service_role 직접테이블grant0, 소비4RPC authenticated만실행·빈search_path·definer유지. account_private.allowed(uuid) hash5bb28e0026f17746239e4369a772a5ce.

알림enum원문hash `01335080b5a32428709c00e2fb3e58a8`/target `a5a9e00dc2f2374a3efbb68a5874b182`로후보guard일치. 기존공지/알림함수정의조회뿐이며실제학생RPC호출/개인기록조회·수정없음. 설치후운영보존검증은아직NOT_TESTED. 적용직전다시preflight해야한다.

### SQL 적용 패키지와 차단점

[기존SQL원문7단위](https://github.com/LC3808/legendstudy-app/blob/5aea2f3/supabase/candidates/study_badges_v1/owner-package.sql) 재생성검사byte일치PASS,변경0. 승인후한단위씩: 01 preflight→02 초기Migration(OFF)→03 verify. 04 알림enum확장은독립승인/검증. 05 attach-events는별도승인시queue만연결. 장애시실행자정지→06 rollback(이력보존);재적용은07 reapply,초기CREATE반복금지. 전체패킷은주석이며설치/원복일괄실행금지.

P01–18 현재표그대로,최종승인없음. 첫1초vs권장5분/연속30분/반복성취/제외·정정·무효화/day_8명칭등을임의확정하지않았다. 현재패키지는**미승인v1후보를OFF로설치할준비**이며최종지급정책반영완료가아니다. 승인값변경시immutable정책새version/Catalog/표시/테스트동시갱신필요.

실행자미연결은출시차단사항이다. 기존pg_cron활용가능성은확인했으나권한주체/주기/배치부하최종승인전스케줄·grant원문을운영확정하지않는다. 기존ACKworker와분리한다. APP88/89의알수없는badge target은unknown→route null로안전처리(코드계약),배지화면지원은신규앱만;실제구버전기기검증아님.

### 최초5명 및 전체 dry-run

운영함수미설치라실제학생dry-run은미실행. 아래는설치검증·정책범위확인후DB운영자가실행할**읽기전용**원문예시다. cutoff와승인version은실행전확정하며아래시각/version1은후보예시다. 각페이지서로같은cutoff/version을사용한다.

```sql
begin isolation level repeatable read read only;
set local statement_timeout='30s';
set local lock_timeout='2s';
select badge_private.dry_run(
  null::uuid, 5, '2026-12-02 00:00:00+09'::timestamptz, 1
);
rollback;
```

원문응답의사용자별suggestions/이미획득/unknown시각/제외건수/비정상원천을비공개로보관하고기존summarize_dry_run.py로배지·등급·학생별개수분포집계. 5명검수후next_after를p_after로사용해다음5명,부하허용시만배치확대(최대100). 빈items시종료,중복UUID/다른cutoff·version혼합시중단. 대상은현재allowed auth계정이지검증완료학생코호트와동일하다고가정하지않는다. 전체대상명부/관리자·QA제외근거를별도확정,이메일·개별학습원문은Git에넣지않음.

누적/현재·최장연속/일간·월간값은동일사용자의 `badge_private.metrics(user_uuid, cutoff, version, false)`로5명부터대조하고누적상위충족시하위조건제안포함확인. 모든페이지에전체원천재조회부하를추가하지않고표본후필요범위확대. 실행시간/timeout/응답크기/DBCPU·I/O·tempfile가능관측을비교하고30초timeout이나부하증가시중단한다. 페이지간원천정정/삭제는고정cutoff만으로snapshot고정되지않으므로source_digest변경·코호트드리프트를재대조해결과기준시점을기록한다. 실제지급직전재검증필수.

정확한과거임계도달일을복원못하면NULL/미상유지. essay_exam_private.runs외논술저장소미연결,테스트제외정책미확정은범위제한으로명시한다. 전체학생수/예상지급량/운영부하수치는아직NOT_TESTED이며합성자료로대체보고하지않는다.

### APP89 선택 통합 및 운영 정책

APP89의10경로(D-Day8,무료안내2) patch `git diff 08345b69 76cc4050 -- lib test integration_test`를현재소스에 `git apply --check` 성공. 실제적용/브랜치병합0. 통합범위목록은기존[릴리스경계](#신규-릴리스-통합-경계)재사용. 기존IPA SHA25628bf4601491e0f5f0f35785e2240960a9fd10f970b1d643cc13e80cbe0c68e5d/AAB ec01a477de470036da208352dfd0b140b324c1d442ed6c06148bfb6a05c87567재계산일치,Archive미변경.

운영D-Day조회/액션RPC존재,authenticated실행/anon거절. auth.uid 직접문자열검사만으로판단하지않고require_owner()가auth.uid·subject lock·allowed확인함을함수원문으로검증. 조회RPC가sync_owner를호출하므로읽기검증에서실제사용자RPC는호출하지않음.

**무료2 정책불일치 차단**: 운영credit_signup_grant(uuid,text)없음; credit_profile_signup는기존credit_post_grant(...,3,...signup_bonus_v1...) 유지. 기존함수3개hash도11/25미적용기준과일치. APP89안내는2개이므로신규후보출시전별도승인된무료2정책적용/검증과문구일치가필요하다. 현재2개정책적용완료라고표시하거나이작업에서credit수정하지않는다.

통합순서: 정책/출시범위결정→보존된10경로선택통합→D-Day·무료안내+배지전체회귀→새version/build Owner결정→별도산출물경로서명빌드→88업데이트·실기기QA→승인후제출. 현재테스트/빌드는**미통합개발소스**결과이며통합후PASS로확대하지않는다.

실기기QA준비: 승인된테스트계정,별도검수설치/기존88보존,로그인·전환·재실행·offline/retry·타이머저장/복원·MY/홈·알림읽음/배지ACK·논술기존열람·D-Day숨김복원·무료정책안내확인. 실제스토어88→신규서명앱업데이트는로컬기록/PDF/타이머outbox보존을검증하며삭제재설치로대체하지않는다. 신규빌드번호/대표7·18디자인/정책/DB/실행자/소급/활성화/출시승인과실기기QA가남았다. 운영DB·지급·ACK·배포·스토어·유료인프라변경0/PITRHOLD.

## 2026-12-02 V3 및 University Collection 동시 출시 후보

Owner 최신 결정이 대학 컬렉션 후속 분리안을 대체한다. 구현 소스 **a87a8bc**, 전체 **PARTIAL / OWNER_REVIEW_PENDING / NOT_DEPLOYED**. 기존 V2·Catalog25·대표 외 나머지 디자인·APP89 산출물 보존. 이번 산출물은 실제 Flutter widget render이며 실기기·운영 배지 지급 증거가 아니다.

### 실제 서비스 대학 확인

12/2 23:04 KST Owner가 로그인한 Chrome의 학생용 [논술 LAB](https://lab.legendstudy.com/essay-lab/)에서 35개 카드 중 **16개 ‘첨삭 시작하기’**, 19개 ‘첨삭 서비스 준비 중’을 확인했다. Catalog 전체는42이며 화면에 없는7개를 서비스 가능으로 추정하지 않았다. admin 검수 계정으로 UI 조회만 수행, 일반학생 권한 전수/실제 제출·Provider 호출은 NOT_TESTED. `/api/essay/public-service-status`의 비로그인401은 정상 인증 계약이며, 로그인 UI가 반영한 상태를 확인했다. **인증 API 원문을 직접 추출했다고 보고하지 않는다.** UUID는 기존 APP Catalog와 대조했다. [기계판독 목록](student-activation-ui-20261130/v3/service-universities.json).

| 대학 | Source ID | 기존 Registry UUID |
|---|---|---|
| 서강대학교 | `sogang` | `816c1cb8-b54d-4f05-ae64-e82abfec0ada` |
| 고려대학교 | `korea` | `a93ec9df-2096-4550-801f-07a25b9a437b` |
| 건국대학교 | `konkuk` | `77fe30b2-f693-4612-a6d3-50e8be5c8f6c` |
| 경희대학교 | `kyunghee` | `b401cc24-dd17-575e-8ac6-0fd8c9c8405d` |
| 광운대학교 | `kwangwoon` | `3d35489f-2e90-47b8-af1b-48928ee2269a` |
| 동국대학교 | `dongguk` | `cd1ba908-2b5f-4063-a111-2da53d7d358b` |
| 서울여자대학교 | `swu` | `eba1d65c-5bb6-5454-afd4-82a18c57262a` |
| 성균관대학교 | `skku` | `4acee829-94d4-5f8a-b440-a72e423d439f` |
| 숙명여자대학교 | `sookmyung` | `c4fa65ac-bbc6-5897-b4d8-f12f5a8f222b` |
| 숭실대학교 | `soongsil` | `6ae1fd3f-22da-43f4-a796-1cfe960c5fcb` |
| 이화여자대학교 | `ewha` | `fdc7e693-15a2-47fc-b080-4f14e9274d95` |
| 중앙대학교 | `cau` | `ffad67a6-107f-47b7-a1cb-ab61687ffb9f` |
| 한국외국어대학교 | `hufs` | `1fd29b0d-1141-4ff0-b1b3-c4f201854476` |
| 한양대학교 | `hanyang` | `1090e1be-174e-5042-abd3-ca929c6e26f8` |
| 인하대학교 | `inha` | `e40f4b8f-8949-4726-a774-2b6f0e6d8939` |
| 한국항공대학교 | `kau` | `881976e7-8e3d-53e3-8bd8-4ebe5d3a0445` |

연세대 `9076637b-d827-5bb6-8e4e-954bd2a05805`는 서비스 준비 중. 독수리는 디자인 후보이며 획득 가능 분모에 넣지 않는다. 16개는 **서비스 대상 후보**이지 배지 운영 활성화/권리 승인 완료 목록이 아니다.

### 실제 Flutter 검수판

- [V2↔V3 대표6 비교·미획득·56px](student-activation-ui-20261130/v3/v2-v3-comparison.png): `total_10,total_100,streak_7,streak_30,streak_100,total_1000`. 10분할/100개 눈금/7노드/30주기/100점/LS 기하 구조. 원본 이미지를 잘라 쓰지 않고 Native Canvas로 구현했다. 100시간·1000시간 문양의 최종 시각 완성도는 Owner 검수 대상이다.
- [대학 상징 후보8](student-activation-ui-20261130/v3/university-design-candidates.png): 동일 프레임·동일 위계, 공식 로고 파일 복사 없음. 일반 학생 공개 자산으로 확정하지 않았다. 실제 서비스16개 중7개 대표+연세대 디자인 후보다. 나머지9개 대학의 고유 원화는 아직 미완료이며 중립 책 아이콘을 최종 대학 상징으로 승인하지 않았다.
- [학습 성취](student-activation-ui-20261130/v3/learning-collection.png), [대학 컬렉션](student-activation-ui-20261130/v3/university-collection.png): 다크3열·두 탭, 학습14/24와 대학1/7은 **합성 검수 fixture**. 실사용자 획득 수가 아니다. V3는 `SemanticGeometryPreview`/개별 flag에 한정, 기본 V2 유지.
- [기존 검수 HTML](student-activation-ui-20261130/badge-review-board.html) V3 절에 통합. Sha 재해석/LS Monument/Legend Seal은 특별 성취 **별도 디자인 후보**로 유지. 지급 Catalog에 추가하지 않았고 이번 실제 렌더에는 포함하지 않았다.

### 상징·색상 근거와 승인 상태

기존 [대학 브랜드 감사](essay-university-brand-audit-20261113.md)를 재사용했다. 아래 HEX는 공식 색상 근거와 임시 후보를 구분하며, 실제 메달의 밝은 네온 tint는 독자적인 화면용 변형이다.

| 대학 | 상징 근거 | 색상 기준 | 상태 |
|---|---|---|---|
| 연세 | [독수리](https://mirae.yonsei.ac.kr/sc/235/subview.do) | [공식 #003876](https://designcenter.yonsei.ac.kr/designcenter/design_con/signature_color.do) | 디자인 후보/서비스 준비 중 |
| 고려 | [호랑이](https://www.korea.ac.kr/ko/372/subview.do) | 공식 Crimson, #862633은 기존 임시 HEX | 디자인/권리 검수 대기 |
| 경희 | [웃는 사자](https://www.khu.ac.kr/kor/user/contents/view.do?menuNo=200028) | [공식 #A40F16](https://www.khu.ac.kr/kor/user/contents/view.do?menuNo=200033) | 동일 |
| 건국 | [황소](https://www.kku.ac.kr/cms/FR_CON/index.do?MENU_ID=570) | Green, #006239은 임시 HEX | 동일 |
| 중앙 | [청룡](https://web.cau.ac.kr/music/hakgyoso.htm) | [공식 #2155A4](https://www.cau.ac.kr/cms/FR_CON/index.do?MENU_ID=230) | 동일 |
| 동국 | [코끼리](https://www.dongguk.edu/page/102) | [Orange](https://www.dongguk.edu/page/261), #EA5514 임시 HEX | 동일 |
| 성균관 | [은행잎](https://www.skku.edu/skku_bak/about/symbol/symbol_01.do) | 공식 Blue #072A60; 메달 녹금색은 은행잎 해석 후보 | 동일 |
| 한양 | [사자](https://go.hanyang.ac.kr/resources/upload_data/pdf/20230414012824962_.pdf) | [공식 #1D2475](https://www.hanyang.ac.kr/en/web/eng/colors-fonts) | 동일 |

상징 사실 확인은 상표/마스코트/조형물 이용 허락 확인을 대신하지 않는다. 현재 자산 전부 권리 검토 미완료, 운영출시 OFF. 대학 서열·공식 인증·합격을 뜻하는 등급 없음. 경희·한양 사자는 서로 다른 갈기/표정 구성 후보로 구현했다.

### 구현 및 검증 범위

- 기존 `my_badges` 응답에 선택 필드 `university_collection`을 더하는 **클라이언트 후보 계약**. 기존 응답은 그대로 파싱되며 대학 컬렉션은 disabled. 신규 RPC/운영 테이블 없음. 실제 서버의 대학 payload 생성은 아직 미구현이다.
- 대학 ID는 Catalog UUID만 수용, 미상 ID·중복·잘못된 상태/시각 거절. earned/locked/revoked, 과거달성일 unknown 보존. 학습 획득률과 대학 획득률 독립. 정책 미승인/미설치가 허위0개 획득으로 표시되지 않는다.
- 기존 계정별 BadgeController·캐시·timeout·재시도 재사용. 이전 계정 상세 차단. 혼합 축하를 한 배너·한 기존 ACK로 처리하고 ACK 후 대학 이력을 보존한다. 알림 읽음 계약은 변경하지 않았다.
- 대학 상세는 기존 실제 서비스 provider 확인 후 `EssayBetaCreditEntry → SourceCatalogPage(initialUniversity)`를 재사용한다. API 실패 시 상태 재확인, 서비스 준비 중은 도전 버튼 비활성. 기존 전체 논술 기록 화면 연결; 대학별 기록 필터는 후속 미완료.
- 관련 Flutter **70 PASS**, 전체 analyze **PASS**, 격리 DB **51 PASS**, 큐 회귀 **6 PASS**, exact SQL packet7단위 PASS. 이번 전체Flutter/양OS새빌드/실기기/운영지급/실제Provider는 **NOT_TESTED**. 이전2686PASS/양OS빌드 이력은 이전소스 결과이며 이번 전체검증으로 확대하지 않는다.
- 테스트 명령: `./tool/flutterw test --no-pub test/university_badge_test.dart test/badge_native_test.dart test/badge_precision_neon_test.dart test/badge_entry_integration_test.dart test/notification_badge_navigation_test.dart test/source_catalog_test.dart test/source_catalog_widget_test.dart test/essay_service_preparing_test.dart --dart-define=V3_RENDER=true`.

### 동시 출시 영향 및 잔여

APP89 기존승인기능+학습배지+V3+대학컬렉션+통합알림의 동일 신규릴리스 후보로 관리한다. APP89 IPA/AAB/Archive를 덮어쓰지 않았다. 버전/빌드/출시일 미확정. 기존 무료첨삭권 운영3/안내2 불일치 해결 조건 유지.

출시 전 순서: 대표V3/대학원화 검수 → 나머지9개 대학 고유디자인 및 권리 확인 → 대학 정책 최종승인 → 공유 엔진의 대학 규칙/Math·legacy adapter와 서버 payload 구현 → 격리회귀·소급dry-run → Owner DB/활성화 승인 → 신규 통합빌드/실기기 QA. 검수 ACK·알림·기존성취와의 통합은 Native후보 수준이며 대학 지급 엔진 완성 또는 출시 READY로 보고하지 않는다. [엔진 변경 범위·원천 검증](study-badge-system-v1-design.md#2026-12-02-대학-컬렉션-확장-계약과-계정-매핑-수정).

## 2026-12-02 University Evolution 대표 4개 조형 검수

**IMPLEMENTED / TESTED / OWNER_REVIEW_PENDING / NOT_DEPLOYED**. 구현 `f03b199`. 최신 Owner 지시로 사실적인 동물 네온 원화는 최종 레퍼런스에서 제외한다. 기존 Codex 기하학·원형 프레임을 보존하면서 **연세·고려·성균관·경희만** 개선했다. 나머지 대학 확장은 대표안 승인 이후다. 학습 Catalog25/ID/지급 엔진/진화 정책 후보/DB Migration/소급/통합알림/APP89 산출물 변경0. 서울대 샤·LS Monument·Legend Seal은 별도 특별 성취 후보로 유지, 조건 미확정.

### A. 공식 자료 및 식별 특징

12/2 공식 페이지 원문·공식/기존 LAB 로고 이미지 대조. 공식 로고를 새 심볼에 삽입하거나 추적 복제하지 않았다. 아래 사실과 뒤의 독자적인 조형 해석을 구분한다.

| 대학 | 공식 참고 자료·역사/의미 | 색상 근거 | 이번에 추출한 특징 |
|---|---|---|---|
| 연세 | [독수리상](https://www.yonsei.ac.kr/sc/235/subview.do), [UI 천지인](https://www.yonsei.ac.kr/sc/236/subview.do), [UI 변천](https://mirae.yonsei.ac.kr/sc/237/subview.do). 실제 동상 날개 폭5.2m/높이2.6m, 진리·자유, ㅇ·ㅡ·ㅅ의 하늘·땅·사람 | [전용색상](https://designcenter.yonsei.ac.kr/designcenter/design_con/signature_color.do), 기존 확인 Blue #003876 | 넓은 양 날개, 중심의 원, 아래로 갈라지는 사람 축, 수평선 |
| 고려 | [공식 UI](https://www.korea.ac.kr/ko/372/subview.do). 호랑이·교육구국의 방패·Crimson. 실제 공식 마크는 측면 호랑이와 방패이며 이전 정면 고양이 얼굴은 고유성이 부족 | 공식 Crimson. 기존 #862633 임시값을 공식 HEX로 승격하지 않음 | 보호하는 외피, 이마/줄무늬의 반복, 중심축과 음각 간격 |
| 성균관 | [심볼 설명](https://www.skku.edu/skku/about/symbol/symbol_01.do): 은행잎·인의예지 네 빛·S·1398. [교목/명륜당](https://www.skku.edu/skku/about/symbol/sy_tree_song_02.do): 은행나무와 학문의 전통 | 같은 공식 페이지 RGB: Blue #072A60, Green #8DC63F, Deep Green #124532. 녹색 사용 근거를 이번에 보완 | 갈라진 부채꼴, 네 광로, 곡선 줄기, 여백의 S |
| 경희 | [공식 캐릭터](https://www.khu.ac.kr/kor/user/contents/view.do?menuNo=200032), [실제 공식 측면 사자 이미지](https://www.khu.ac.kr/upload/cross/images/000001/imgSub0415.jpg). 웃는 사자에 횃불·비둘기, 강인함·관용·평화. 목련도 별도 상징 | [공식 기타 UI/색상](https://www.khu.ac.kr/kor/user/contents/view.do?menuNo=200033), 기존 확인 #A40F16 | 측면의 열린 윤곽, 뒤로 감기는 갈기, 불꽃/날개, 부드러운 열린 아래 곡선 |

사용 범위 확인: 연세 [UI 관리규정](https://designcenter.yonsei.ac.kr/designcenter/UI_mng/ui_mng.do)과 상표 신청 경로, 고려 공식 UI의 임의 변형/무허가 상업 이용 제한, 경희의 프로모션/기념품 용도·10mm 최소 사용 규정을 확인했다. 성균관 공개 페이지는 UI·색상/홍보팀 안내이며 제3자 배지의 이용 허락 근거를 확인한 것은 아니다. 이 규정들은 **공식 자산의 규정**이며 독자적 후보의 운영 권리 승인 완료로 확대하지 않는다. 현재 작업은 검수 자산이며 대학 공식 인증·제휴·합격·서열을 표시하지 않는다. 대학별 이용 범위 확인은 기존 Owner 출시 검토 대상으로 유지한다.

### B–C. 핵심 형태 추출 및 재구성

| 대학·검수용 작품명 | Lv.1 핵심 골격 | Lv.2 구조 발전 | Lv.3 완성 원리 |
|---|---|---|---|
| 연세 · 천지의 날개 | 원+좌우 두 날개를 곡선 리본으로 추상화 | 같은 중심축 아래 대칭 날개와 ㅅ형 지지 구조를 결합 | 하늘의 호·땅의 수평선이 날개와 사람을 하나의 공간에 정착시킴 |
| 고려 · 수호의 결 | 두 반쪽 보호 곡면과 중심 각인 | 호랑이 줄무늬를 교차하지 않는 안쪽 사선 모듈로 전환 | 하부 음각이 맞물리고 바깥 보호 경계가 완결됨. 포효·눈·송곳니 없음 |
| 성균관 · 네 빛의 행단 | 은행잎의 넓은 두 부채면과 S형 줄기 | 인의예지의 네 광로를 분리된 네 면으로 연결 | 외측 두 지지 곡면이 빛을 줄기로 수렴시킴. 반복 잎맥 수만 늘리지 않음 |
| 경희 · 평화의 나선 | 측면 상징의 열린 곡선·미소의 여백 | 두 곡면이 횃불/갈기의 흐름을 뒤로 확장 | 아래 열린 날개가 흐름을 되돌려 하나의 나선을 완성. 한양 정면 구조를 재색칠하지 않음 |

위 제목/추상화는 LegendStudy의 디자인 후보이며 대학의 공식 명칭/해석이 아니다. 동일한 기본 Path 모듈을 Lv.1–3에서 보존한다. Lv.0은 Lv.1 골격의 미점등이다. 단계는 시각적 검수 enum이며 첨삭 횟수/지급 임계값을 새로 정하지 않았다.

### D–H. 실제 Flutter 검수 산출물

순서: 공식 자료 → 핵심 형태 → Path 재구성 → 흑백 렌더 검토 → 단계 연속성 → 네온 → Native 페이지 검수. 첫 흑백판에서 성균관 상단을 더 넓은 부채꼴로 다듬고, 고려 상단 접합부 겹침을 정리했다. 아래는 최종 재렌더다.

- **D/E** [흑백 심볼·Lv.1–3](student-activation-ui-20261130/evolution/01-monochrome.png): 색상/프레임/금속/Glow 모두 제외, 면과 여백으로 검수.
- **E/F** [Precision Neon·Lv.0–3](student-activation-ui-20261130/evolution/02-neon-evolution.png): 동일 Path, 튜브 중심선/절제된 Glow. 기존 frame painter 재사용, 후보에서만 외곽 선 두께/Glow를 낮춰 내부 심볼 우선.
- **G** [기존↔개선·112dp·56dp](student-activation-ui-20261130/evolution/03-before-after.png): 기존 아트 보존, 같은 렌더에서 비교.
- **H** [390dp 3열 단계 검수](student-activation-ui-20261130/evolution/04-mobile-stages.png), [기존 Native 대학 컬렉션](student-activation-ui-20261130/evolution/05-native-collection.png). 후자는 기존 1/7 합성 fixture, 미획득은 미점등. 연세는 서비스 준비 중이므로 디자인 검수판에만 포함하고 실제 획득 가능 목록에 추가하지 않음.
- [기존 HTML 통합 검수판](student-activation-ui-20261130/badge-review-board.html#university-evolution)에서 A–H를 이어서 확인. [렌더 소스/해시](student-activation-ui-20261130/evolution/render-manifest.json).

`UniversityIdentityPreview` 또는 명시적 `reviewStage`를 사용한 검수 환경에만 적용한다. 기존 기본 렌더와 대표 외 대학은 유지. 실제 서비스가 아직 제공하지 않는 진화 상태를 클라이언트에서 추정하거나 저장하지 않는다. 출시 적용과 나머지 대학 확장은 Owner 대표안 검수 이후다.

### 검증 및 미검증

- 관련 Flutter **54 PASS**(신규9 포함), 이후 최종 Path 보완의 신규9 재실행 **PASS**, 최종 전체 analyze **PASS**. 54는 전체 Flutter 테스트 수가 아니다.
- 범위: 골격 보존/Path의 실제 곡선 프레임 내부 검사, 알 수 없는 대학 차단, 단계 변경 repaint, 미획득 Semantics, 대표 외 대학 기본 렌더 보존, 48·56·112·240dp 모든 단계 렌더, 기존 계정격리/혼합ACK/배지진입/알림부분실패 회귀. 초기 테스트 보조 코드의 사각 경계 오판·Semantics 해제·검수판 높이 오류는 수정 후 통과.
- Path는 대학·단계별 캐시(4×3), 상시 애니메이션/타이머/새 네트워크 호출0. GPU 성능·저사양 실기기 프레임타임은 **NOT_TESTED**. 새 iOS/Android 빌드/실기기/전체DB·전체Flutter는 이번 시각 변경 범위에서 실행하지 않음.
- 시각 검토: 네 실루엣의 차이·색상 제거 상태·단계 연속성·소형 렌더 확인. **설명 없는 대학 인지도, 성별과 무관한 선호, 공식 제휴 오인 가능성은 사용자 검증 없이 PASS로 확정하지 않는다.** 특히 고려의 추상 방패/줄무늬가 대학 정체성을 충분히 전달하는지, 성균관의 부채꼴·S 비례와 경희 나선의 식별성을 Owner가 판단해야 한다.
- 보존 검토7항목: 시점/원본/이력/사용자 identity/학습·결정·결과 구분/권한·보존/파생값 구분 모두 데이터 저장 의미 변경 없음. 합성 디자인 레벨을 실제 학습 사실이나 지급 결과로 취급하지 않는다.
- 다음: 대표4 조형 검수 → 승인된 조형 언어만 나머지 대학 확장. 지급 엔진·정책·권리·운영 적용·무료첨삭권 정책·실기기 출시 게이트는 기존 잔여 그대로다.

재현: `./tool/flutterw test --no-pub test/university_identity_test.dart --dart-define=IDENTITY_RENDER=true` → `/private/tmp/university-evolution-renders/`. 흑백만은 `IDENTITY_BW=true`. 회귀는 university_identity/university_badge/badge_native/badge_precision_neon/badge_entry_integration/notification_badge_navigation 테스트 파일을 함께 실행.

## 2026-12-02 Owner 대학 심볼 배지 보류

**HOLD / DESIGN_REJECTED.** Owner가 실제 대표 시안을 확인한 후 “대학 심볼 뱃지는 보류. 지금 시안 나온거 보니까 영 별로다.”라고 결정했다. 이전 대표안 OWNER_REVIEW_PENDING/승인후확장 계획보다 이 결정이 우선한다. 현재 시안은 채택하지 않으며 추가 조형 수정·나머지 대학 확대·신규 릴리스 반영을 중단한다. 재개 조건은 Owner 별도 결정이다.

개발 후보 f03b199 및 개발 기록 1a645ee는 이력 보존이며 승인/출시 완료가 아니다. 신규 대표 시안·렌더의 공식 main 게시 요청은 최신 보류 지시와 충돌한다는 자동 승인 검토 거절로 실행되지 않았다. 공식 main에는 이 보류 상태만 기록한다. 기존 학습 성취 Catalog25·지급 엔진·통합알림·사용자 이력·APP89 산출물은 보존한다. 운영DB·지급·배포·스토어 변경0. 기존 학습 배지나 알림센터까지 취소하는 결정으로 확대하지 않는다.
## 2026-12-06 학습 배지·통합 알림센터 및 APP89 선택 통합

기준 공식 Wiki `ef303fdce26eadf4ee5eb65a8289a05789a4c10b`, 개발 시작 HEAD `738fe6ed56b74392cd7b7167aefc9c9f1168309d`, 작업 브랜치 `codex/mock-three-year-lab-20261206`. 해당 기능 commit `10d78f9`, 통합 개발 source `c9a1d5eef5afa526b366f5b3996cc1cca87e8b14`. APP89 원본 source `76cc405028308ceddcc76dca77285e6795346640`, APP88 source `08345b69b1d71c9038be50767bd849a7354d2b8e`를 기준으로 비교했다.

### 실제 구현

- 대학 컬렉션은 Owner HOLD/이번 출시 제외에 따라 `/badges` 학생 화면의 탭·심볼·새 획득 표시에서 제외했다. 기존 후보 코드·원본 이력은 보존한다. 학습 Catalog25와 essay_growth HOLD/활성 분모24 유지.
- 학습·대학 혼합 축하 배치의 ACK가 숨긴 대학 획득까지 확인 처리하지 않도록 혼합 배치는 보류한다. 순수 학습 축하는 기존 계약으로 표시·ACK한다. 서버 원본 배치나 획득 이력 삭제·변경 없음.
- APP89의 자동 입시 D-Day/무료2 안내 **10경로**를 `git diff 08345b69 76cc4050 -- lib test integration_test`로 선택 통합했다. 기존 APP89 브랜치·IPA/AAB/Archive·pubspec 버전은 변경하지 않았다. 이는 개발 후보 통합이며 운영·스토어 출시가 아니다.
- 10경로: `integration_test/admission_day_event_smoke_test.dart`, `lib/features/credits/essay_beta_credit.dart`, `lib/features/home/data/supabase_day_event_repository.dart`, `lib/features/home/day_event_providers.dart`, `lib/features/home/domain/admission_day_event.dart`, `lib/features/home/domain/day_event.dart`, `lib/features/home/domain/day_event_repository.dart`, `lib/features/home/presentation/day_target_card.dart`, `test/admission_day_event_test.dart`, `test/essay_beta_credit_test.dart`.
- 배지 변경: `lib/features/badges/badge_data.dart`, `lib/features/badges/badge_pages.dart`, `test/university_badge_test.dart`. 지급 엔진·Catalog 조건·배지 SQL 변경 없음.

### 검증 결과

- 배지/대학HOLD/홈MY/통합알림/알림라우팅/APP89 D-Day/무료안내 관련 Flutter7파일 **93 PASS**. 전체 Flutter 결과와 별개다.
- 기존 배지 엔진을 새 일회용 PG17 DB에서 검증: **51 PASS**, queue 회귀 **6 PASS**. 종료 후 자체 테스트 DB 삭제. 운영 연결 없음.
- 변경 범위 Analyze **PASS**, `git diff --check` **PASS**.
- 기존 배지 Owner 패키지7개 단위 SHA256 및 포함 원문 byte 일치 **PASS**, 변경0.
- 실제 Flutter 위젯 렌더 390px/320px·2x텍스트 **3 PASS**. 실기기·운영 학생 결과가 아닌 합성 fixture. 390px 화면에서 한글/다크페이지/학습분모/대학탭 미노출 시각 확인. 배지 14/24는 fixture이며 실제 운영 수치가 아니다.
- 렌더: `/private/tmp/legendstudy-release-20261206/badges/dark-direct-390.png`, `home-header-390.png`, `dark-direct-320.png`.
- 로그: `/private/tmp/release-closeout-final.log`, `/private/tmp/release-closeout-badge-db.log`, `/private/tmp/release-closeout-analyze.log`.

### 운영 읽기 — 수정·지급0

LegendStudy `stlhijzpjfgwwdgunlsd` 읽기 전용 SELECT: 개인 알림 소비 RPC4개 존재. `public.my_badges()`/`public.badge_celebration_ack(uuid)` 미설치. 배지 운영 활성화·지급 완료로 표시하지 않는다.

무료2 helper `essay_private.credit_signup_grant(uuid,text)` 미설치. 기존 실제 지급 경로 `account_benefit_claim(uuid,jsonb)`, `essay_claim_signup_credit()`, `credit_profile_signup()`는 기존3개/v1 정의 그대로다. 함수 해시 각각 `28d435421c39957e5546c9e99ee3764f`, `9e6634e02768178541e20c4b13fecbe7`, `55587b0a508e70cbc1592273c74a7762`로 검증된 기존 preimage와 일치한다.

기존 무료2 `precheck.sql` 원문을 운영 `begin read only ... rollback`으로 실행해 함수6개 정의·owner/ACL·신규helper 미설치 전제 **PASS**. 현재 DB3/APP89후보안내2의 불일치는 여전히 출시 차단이다. 기존 회원 잔액·grant·ledger 변경0.

재사용 실행 패키지: `/Users/woojinchang/development/legendstudy-service-app-20261022/supabase/candidates/signup_credit_two_20261125/{precheck,install,postcheck,rollback}.sql`; 기존 Migration `20261125125051_signup_credit_two.sql`, 준비 구현 commit `30844e7`. Owner 승인 후 precheck→install→postcheck→WEB 안내 전환, 별도 비파괴 rollback 순서. 이번에는 install/rollback/WEB 배포 미실행.

### 남은 결정·운영·출시 차단

기존 정책 비교표를 그대로 재사용한다: [P01–P18](study-badge-system-v1-design.md#2026-12-02-정책-비교-및-운영-준비). 임의 정책 확정 없음.

- P01 첫걸음1초/권장5분, P02 연속일30분 최종조건, P03–05 최초1회/일간·월간 반복, P09 명시적 제외 기준, P12–13 삭제·부정획득 무효화, P14–15 논술 소급·재첨삭 대상 범위, P17 day_8 명칭 및 개별 디자인·정책 최종 승인.
- KST·중복시간 union·과거 기록 인정·이력 보존·essay_growth HOLD는 기존 확정 원칙으로 유지한다.
- [실행자·소급 dry-run 준비](study-badge-system-v1-design.md#실행자-및-소급-dry-run-준비): trusted 실행자/주기·배치, 최초5명→전체 dry-run, 실제 지급·알림 활성화는 별도 승인. 기존 엔진/queue를 재개발하지 않았다.
- [Owner SQL 단위](study-badge-system-v1-design.md#owner-sql-원문-및-순서): 설치OFF, 알림enum, event hook, 실행자, 정책·지급·APP gate를 분리한다.
- [무료2 정책 패키지](signup-credit-policy-two-20261125.md), [APP89 출시 경계](app-release-89-preparation-20261125.md)와 함께 신규 후보 출시 전 DB/WEB/APP 정책 일치 필요.
- 최종 전체 Flutter 2,745 PASS/9 SKIP, Analyze/Android debug/iOS simulator build PASS. 서명빌드·실제 기기 및 APP88 업데이트 호환 QA·버전/빌드 결정·스토어 승인은 별도다.

### 기기 연결 읽기 확인

2026-12-06 `adb devices -l`: 연결된 Android 단말·Emulator **0개**. 실제 Android QA **NOT_TESTED**.
`xcrun devicectl list devices --timeout 15`: iPhone12ProMax **available(paired)**, iPhone17ProMax **unavailable**, 등록 Simulator는 shutdown. iPhone12ProMax는 연결 확인만 했으며 잠금해제·앱설치·실행·로그인·실제 기능 검증은 **NOT_TESTED**. 기존 앱 설치본 변경0. 처음 sandbox 제한으로 adb 조회가 실패해 승인된 host 읽기 재시도로 목록을 확인했다.

### 수능 LAB 한글 실제 Flutter 검수 보조

기존 `MockResultsPanel`/`AppTheme.light` 및 기존 테스트 fixture를 재사용한 임시 하네스 `/private/tmp/legendstudy-release-20261206/render_mock_lab_test.dart`로 390px·1x / 320px·2x **2 PASS**. Pretendard 한글 폰트를 로드했고 운영 학생 데이터가 아닌 합성 검수임을 화면에 표기했다. 시험 단위 국어/수학/한국사 묶음, 예상 등급/등급컷 미확보, 필터·페이지네이션·스크롤을 렌더링했다. 최초 원본의 `common` 내부 variant 문자열은 주 구현자가 공통/홀수형/짝수형 표시로 수정했다. 최종 재렌더 2 PASS, debug banner 제외, 한글·스크롤 시각 확인. 실기기/DB 계약 PASS와 혼동하지 않는다. 검수 화면은 `/private/tmp/legendstudy-release-20261206/mock-lab-390-1x.png`, `mock-lab-320-2x.png`, 각각 `-scrolled.png`다. 저장소 기존 Ahem golden baseline은 변경하지 않았다.

[학습 배지 실제 Flutter](assets/student-activation-20261130/learning-badges-20261206.png) · [홈 실제 Flutter](assets/student-activation-20261130/learning-home-20261206.png). 합성 검수이며 운영 획득/실기기 결과가 아니다. [성적 통합·전체 회귀·잔여](task03-result-ux-20261111.md#2026-12-06-최근-3개년-자동채점과-수능-lab-성적-통합).

## 2026-12-08 APP90 Light Refined PHASE 1 2

**IMPLEMENTED / TESTED — Owner 디자인 방향 확인 대기, 전체 UI 개편 PARTIAL.** 구현 `c9f70f01`. 최신 Owner 첨부 지시서 26항에 따라 공통 디자인 시스템과 7개 우선 화면을 실제 Flutter로 구현했다. 기존 LAB UI 종료 결정은 이번 명시적 개편 범위에서 대체되지만 서비스 설명·기능·이동 경로는 보존한다. Owner 방향 확인 전 PHASE 3/4 확대, 최종 출시 빌드 및 스토어 제출을 진행하지 않는다.

### 변경과 보존 범위

- UI primary `#2563EB`, soft `#EFF6FF`, background `#F8FAFC`, text `#17233B`, border `#E2E8F0`. 기존 브랜드 오렌지·로고 보존. AppBar/하단 내비게이션/버튼/필터의 공통 대비·크기·위계 정리.
- LAB 전체 카드 진입, 논술→수능→내신 순서, 서비스 설명·웹 이용 안내 보존. 큰 독립 논술 CTA를 다시 만들지 않았다.
- 성적 목록의 시험/점수/등급 위계, 큰 글자 시 세로 재배치, 초기 빈 목록과 필터 결과 없음 구분. 기존 응시 회차·계정별 조회·페이지네이션·재시도 보존.
- 시험 설정 순서 정리, 내부 variant `common` 노출 제거. 실제 남은 시간 기반 타이머 링, 기존 일시정지/제출/취소 유지.
- OMR은 48dp 터치 영역과 32dp 선택 표시를 분리하고 큰 글자에서는 표시를 확대한다. 답안 수 진행률·기존 Semantics·정지 상태·채점 계약 유지.
- 결과 화면은 기존 실제 score/grade/status를 표시한다. 새로운 분석·추천·가상 통계는 만들지 않았다.
- 학습 배지 원형 Precision Neon/독립 다크 페이지/24 active·25 Catalog, 모든 HOLD 유지. 신규 디자인·지급 조건·DB/API 변경 없음.

### 실제 Flutter 검수판

다음은 production widget을 테스트 Scaffold에 넣어 캡처한 실제 Flutter 렌더다. 운영 사용자 데이터·실기기 스크린샷이 아니며 동일한 합성 fixture로 전후를 비교했다. 시험명/12점·90점 fixture 등은 공식 채점 근거로 사용하지 않는다. 전체 앱 shell/하단 탭이 포함된 기기 검수와 구분한다.

| 화면 | 전후 비교 | 개선 화면 |
|---|---|---|
| LAB 메인 | [전후](assets/student-activation-20261130/app90-refined-20261208/01-lab-comparison.png) | [Flutter](assets/student-activation-20261130/app90-refined-20261208/01-lab-after.png) |
| 성적 목록 | [전후](assets/student-activation-20261130/app90-refined-20261208/02-scores-comparison.png) | [Flutter](assets/student-activation-20261130/app90-refined-20261208/02-scores-after.png) |
| 성적 빈 상태 | [전후](assets/student-activation-20261130/app90-refined-20261208/03-empty-comparison.png) | [Flutter](assets/student-activation-20261130/app90-refined-20261208/03-empty-after.png) |
| 모의고사 설정 | [전후](assets/student-activation-20261130/app90-refined-20261208/04-setup-comparison.png) | [Flutter](assets/student-activation-20261130/app90-refined-20261208/04-setup-after.png) |
| 응시 타이머 | [전후](assets/student-activation-20261130/app90-refined-20261208/05-running-comparison.png) | [Flutter](assets/student-activation-20261130/app90-refined-20261208/05-running-after.png) |
| OMR | [전후](assets/student-activation-20261130/app90-refined-20261208/06-omr-comparison.png) | [Flutter](assets/student-activation-20261130/app90-refined-20261208/06-omr-after.png) |
| 채점 결과 | [전후](assets/student-activation-20261130/app90-refined-20261208/07-result-comparison.png) | [Flutter](assets/student-activation-20261130/app90-refined-20261208/07-result-after.png) |

[LAB·성적 모음](assets/student-activation-20261130/app90-refined-20261208/lab-scores.png) · [시험 흐름 모음](assets/student-activation-20261130/app90-refined-20261208/exam-flow.png).

### 검증과 한계

- 전체 `./tool/flutterw test --no-pub`: **2,799 PASS / 9 SKIP**. 최초 회귀의 이전 색상·테두리·중복 제목 기대값 9건은 새 승인 디자인에 맞춰 수정하고 재실행 PASS. 기존 동작·저장·계정 격리 검증은 보존.
- `./tool/flutterw analyze --no-pub`: **PASS**, issue 0.
- 실제 렌더: 7화면 × 390px/1x, 320px/1x, 320px/2x = **21 PASS**. baseline 390px 7 PASS. 최신 OMR/공통 표면 회귀 포함 별도 묶음 **28 PASS**. 이 수치는 전체 테스트에 중복 포함되므로 합산하지 않는다.
- 초기 320px/2x 성적 행 overflow를 세로 배치로 수정. OMR progress Semantics의 잘못된 문자열 값을 수정 후 PASS. 48dp 답안 터치·읽기 상태 유지.
- 일반 앱은 기존 light theme만 제공한다. 전역 dark mode **NOT_TESTED / 미지원 기존 상태**이며 배지 로컬 dark를 보존했다. 이번 작업을 앱 전체 다크모드 완료로 보고하지 않는다.
- 변경 소스의 Android/iOS 새 빌드·실기기 설치·OS 스크린리더·운영 앱 업데이트 호환성은 **NOT_TESTED**. 기존 QA 기기 결과를 새 UI 결과로 확대하지 않는다. 기존 APP89/APP90 QA 산출물 덮어쓰기 없음.
- 운영 DB·Migration·Worker·배지 지급·활성화·배포·스토어 변경 **0**. P04/P05 증분 설치/실제 지급/live의 별도 승인 경계 유지. ACK 24시간 관측 예정 시각은 2026-12-09 00:06:52 KST이며 본 UI 검증으로 관측 완료를 주장하지 않는다.

### Longitudinal 보존 검토

1. 새 사실 수집 없음: 기존 시험/응시/학습 표시만 변경한다.
2. 원본·시간: 원본 답안, 점수, 획득 시각, 타이머 시간 계산을 수정하지 않는다.
3. 정정/이력: UPDATE·삭제·응시 합치기 없음. 모든 회차를 유지한다.
4. 식별자: 기존 user/exam/attempt/Registry ID와 계정별 repository를 재사용한다.
5. 집계 의미: 응시 진행률만 기존 answered/total로 계산하며 성적 예측을 새로 만들지 않는다.
6. 개인정보·권한: 새 권한·개인정보 노출 없음. 검수 이미지는 합성 데이터만 사용한다.
7. 후속 활용: 공식/예상/추정/미확보 등급 출처와 API 계약 보존, 저장소·엔진 변경 없음.

### 다음 실행 조건

Owner가 위 실제 7개 화면의 방향을 확인하면 PHASE 3(홈·자료·학습/통계·MY), PHASE 4(나머지 화면)로 확대한다. 이후 PHASE 5 전체 표면·모드·양OS 실기기·업데이트 호환 검증 및 최종 release 후보를 만든다. 디자인 방향 승인과 배지 지급/활성화·스토어 승인은 서로 다른 결정이다.

## 2026-12-08 PHASE 1 2 양OS 실기기 디자인 검수

Owner는 PHASE1/2 최종 디자인 승인을 보류하고 양OS QA 설치와 개별 화면을 요청했다. **양OS QA BUILT/INSTALLED, 실제 기기 fixture 렌더 각 7 PASS; 디자인 OWNER_REVIEW_PENDING.** PHASE3 미착수, Store HOLD 유지. 앱 구현은 `b0e70b8b`의 lib와 바이트 단위 동일하며, 추가 커밋 `aec7b97c`는 기존 검수 테스트의 기기 캡처 진입점/드라이버만 추가한다.

### QA 빌드 및 데이터 경계

- Android Galaxy S8 SM-G950N: debug APK 1.0.8(90), 기존 별도 `com.legendstudy.app.app90qa`에 `adb install -r` 성공. 운영 `com.legendstudy.app` 변경 없음.
- iPhone12ProMax: release QA 1.0.8(90), 동일 별도 bundle, 기존 개발 서명 검증 후 install PASS. 첫 실행은 잠금으로 실패했으나 이후 설치/실행 성공. 원형 배지 등 제품 소스 변경0.
- 일반 QA 앱과 별도로 테스트 진입점을 잠시 실행하여 **실제 기기의 Flutter 엔진/화면 크기/폰트로 production widget을 캡처**했다. iOS profile, Android debug; 7개의 메모리 내 합성 fixture, 서버 호출/성적 저장/학습 기록 변경0. 완료 후 양기기에 일반 QA 앱을 복원했다.
- 개별 PNG는 iOS1284×2778, Android1080×2076 Flutter surface 원본이다. 합성 점수12/90·86/88 등은 실제 공식 시험 데이터가 아니다. 앱 shell/상태바를 포함한 전체 사용자 여정 검수와 구분한다.
- Android 일반 앱 LAB은 실제 정상 진입 및 설명 노출을 추가 확인했다. 현재 일반 QA 앱은 로그아웃 상태로 성적 화면에 로그인 전 안내를 표시했다. 이번에 실제 계정의 기존6건 조회/서버저장/재실행을 다시 PASS로 보고하지 않는다. 원본 학습/성적/계정/권한 변경 명령 없음.
- 인증된 실제 사용자 흐름, 운영 앱→APP90 Store 업데이트, VoiceOver/TalkBack 전수, 전체 dark mode는 이번 범위에서 **NOT_TESTED**. 기존 검증 결과는 해당 과거 빌드 근거로 보존.
- 일반 QA 산출물은 로컬 `app90-phase12-qa-20261208` 별도 보관. APP89/기존 release archive 덮어쓰기 없음. 소수 배점 QA 플래그 true, 기존 production 공개 config 재사용. QA 번들 Google/Apple OAuth까지 검증했다는 뜻이 아니다.

### 개별 원본 이미지

각 링크는 축소 통합판이 아닌 단일 화면 원본이다. 다음 14장은 **실기기 + 합성 데이터**이며 앞 절의 데스크톱 Flutter 검수판과 구분한다.

| 화면 | iPhone12ProMax | Android Galaxy S8 | 기존 합성 검수판 |
|---|---|---|---|
| LAB 메인 | [iOS](assets/student-activation-20261130/app90-device-20261208/ios/01-lab.png) | [Android](assets/student-activation-20261130/app90-device-20261208/android/01-lab.png) | [Flutter desktop](assets/student-activation-20261130/app90-refined-20261208/01-lab-after.png) |
| 수능 LAB 성적 목록 | [iOS](assets/student-activation-20261130/app90-device-20261208/ios/02-scores.png) | [Android](assets/student-activation-20261130/app90-device-20261208/android/02-scores.png) | [Flutter desktop](assets/student-activation-20261130/app90-refined-20261208/02-scores-after.png) |
| 수능 LAB 빈 상태 | [iOS](assets/student-activation-20261130/app90-device-20261208/ios/03-empty.png) | [Android](assets/student-activation-20261130/app90-device-20261208/android/03-empty.png) | [Flutter desktop](assets/student-activation-20261130/app90-refined-20261208/03-empty-after.png) |
| 모의고사 설정 | [iOS](assets/student-activation-20261130/app90-device-20261208/ios/04-setup.png) | [Android](assets/student-activation-20261130/app90-device-20261208/android/04-setup.png) | [Flutter desktop](assets/student-activation-20261130/app90-refined-20261208/04-setup-after.png) |
| 모의고사 응시 중 | [iOS](assets/student-activation-20261130/app90-device-20261208/ios/05-running.png) | [Android](assets/student-activation-20261130/app90-device-20261208/android/05-running.png) | [Flutter desktop](assets/student-activation-20261130/app90-refined-20261208/05-running-after.png) |
| OMR 답안 입력 | [iOS](assets/student-activation-20261130/app90-device-20261208/ios/06-omr.png) | [Android](assets/student-activation-20261130/app90-device-20261208/android/06-omr.png) | [Flutter desktop](assets/student-activation-20261130/app90-refined-20261208/06-omr-after.png) |
| 자동 채점 결과 | [iOS](assets/student-activation-20261130/app90-device-20261208/ios/07-result.png) | [Android](assets/student-activation-20261130/app90-device-20261208/android/07-result.png) | [Flutter desktop](assets/student-activation-20261130/app90-refined-20261208/07-result-after.png) |

[Android 일반 앱 LAB 실제 화면](assets/student-activation-20261130/app90-device-20261208/android-live/01-lab.png) · [빌드 해시 및 검수 영수증](assets/student-activation-20261130/app90-device-20261208/receipt.json).

### 검증 결과와 다음 단계

- iPhone 실제 fixture 시나리오7 PASS, Android7 PASS. 각 로그의9는 setUpAll/tearDownAll을 포함하므로 시나리오9개로 집계하지 않는다.
- Android 캡처의 최초 실패는 surface 변환 후 pump 누락 및 테스트별 자동 surface 복원을 반영하지 않은 테스트 도구 문제였다. 각 테스트에서 변환·프레임 갱신 후 캡처하도록 수정하고 7개 모두 PASS. 제품 로직 수정0.
- iOS 테스트 종료 후 driver의 stop 경고는 정상 QA 앱 재설치/launch 성공으로 정리했다. 테스트 완료와 최종 앱 실행을 각각 확인.
- 기존 테스트 callback 변경 후21PASS, Analyze PASS. 기존 전체2799PASS/9SKIP는 앞 단계 결과로 보존하며 이번에 전체 suite를 재실행했다고 주장하지 않는다.
- 이번 기기 렌더는 디자인 검수 자료다. Owner 최종 디자인 확인 후 PHASE3 확대. 현재 신규 배지 지급/활성화·DB변경·운영배포·스토어제출0.

## 2026-12-08 Owner 실기기 피드백 경계선 보강

Owner IMG1407–1410의 테두리/항목 구분 불명확 제보에 따라 구현 `fe1f22f4`로 표시만 수정했다. 기존 배치·설명·크기·채점·저장·배지·DB 계약 보존. border #A6B4C7, divider #B8C4D3/1dp, 기본Card 외곽1.25dp/elevation1.5, 주요 카드/결과배너 약한 그림자. 성적 같은시험 내부의 응시 행 사이 구분선을 추가했다. 필터·설정·미응답 버튼은 공통 테두리 토큰을 재사용한다. PHASE3 확대나 신규 디자인 탐색 아님.

[성적 목록](assets/student-activation-20261130/app90-boundaries-20261208/scores.png) · [시험 설정](assets/student-activation-20261130/app90-boundaries-20261208/setup.png) · [결과 배너](assets/student-activation-20261130/app90-boundaries-20261208/result.png) · [LAB](assets/student-activation-20261130/app90-boundaries-20261208/lab.png). 실제 Flutter 합성 검수이며 운영 성적 데이터가 아니다.

검증: 성적16PASS, 화면21+공통표면3=24PASS, AnalyzePASS. 전체 재실행2799PASS/9SKIP. 최초 전체에서 이전 UI의 일본어·common 문자열을 기대하던4건 실패를 확인, 내부문자열을 숨기는 기존 실제 계약에 맞춰 테스트만1094cd0b로 수정했다(해당34PASS 후 전체PASS). 기능 테스트 삭제/완화 없음.

양OS 별도QA1.0.8(90) build/install PASS. Android 일반QA실행·표면 경계 확인. iPhone 설치는PASS이나 잠금으로 원격launch 거절되어 이 수정본의 실제 화면 확인은 NOT_TESTED. 이전7화면 기기fixturePASS를 이번 수정본에 확대하지 않는다. 운영앱/APP89/DB/지급/배포/스토어 변경0. Owner 디자인 검수와 PHASE3/Store HOLD 유지.


## 2026-12-08 Claude 독립 리뷰 반영 및 PHASE 3

**IMPLEMENTED / TESTED / 디자인 OWNER_REVIEW_PENDING.** 구현 `22e67a62`, 비교 기준 `0d7f4f90`. Owner가 전달한 Claude 1차 리뷰(e7ca8fdf→b0e70b8b, UI c9f70f01)는 P0/P1 0·P2 4·P3 4, PASS WITH FIXES다. 이번 Codex 작업은 전달받은 발견 사항의 반영이며 Claude 2차 리뷰를 수행했다는 뜻이 아니다. Owner가 리뷰 수정 후 PHASE3 진행을 승인했고, PHASE4는 아래 실제 화면 검수 후 진행한다. 앞 절의 PHASE3 대기는 이 범위에서 대체한다. 최신 경계선·그림자 강화는 유지한다.

### 발견 사항 처리

| 항목 | 처리 및 검증 |
|---|---|
| R1 시험 정보 | 성적 목록·상세에서 실제 시행일, 시험명에 없는 학년/학년도만 표시. NULL/빈 날짜는 생략하며 ‘시행일 미확인’ 미복원. 동일 학년/학년도·빈 metadata는 추가 영역0. 원본 제목·날짜·시험/응시 ID 변경0. 7개 metadata 조합 회귀. |
| R2 접근성 | 기존390/320px·200%21시나리오 유지. 필터 선택→repository query, OMR 9번5선택→입력수9/45, 제출 확인 dialog, 원점수·등급·답안 화면 이동을 실제 tap/scroll로 검증. Overflow 미발생만으로 PASS하지 않음. |
| R3 타이머 | 모의고사 원형 타이머·OMR 시간은 화면 초 표시와 Semantics 분리. 남은 분 단위 값, liveRegion=false, 내부 숫자/진행률 중복 낭독 제외. 1초 tick 후 시각 값 변화·낭독 분 값 유지 검증. 엔진·진행률 계산 변경0. |
| R4 다크모드 | 일반 APP light 전용, 배지 Precision Neon 독립 dark 유지. 전역 dark 신규 구현·출시 조건 추가0. 기존 badge entry/theme restoration 회귀 포함. |
| P3 날짜 문구 | R1 정책으로 대체, 미확인 문구 미복원. |
| P3 과목명 | 보존된12/6 Catalog 932조합의 시험+과목명 중복0, runtime_key_scope443행의 시험/subject/표시variant 충돌0. 기존 선택과목·홀수/짝수 표시 유지, common 미복원. 저장된 운영 근거 대조이며12/8 live DB 전수 재조회는 아님. |
| P3 하단 탐색 | 기존 경량 blue 강조 유지, 회색 타원 배경 미복원. |
| P3 CompactFilter | 320px·200% 긴 한국어 문구에서 실제 overflow 재현. 유한 가로폭·글자 측정·행 높이를 적용하여 전체 문구 줄바꿈 및 메뉴 선택 PASS. |

### PHASE 3 범위와 보존

- 홈: 브랜드명/알림·배지·홈 편집 진입과 인사 위계, 실제 공부시간 강조. HomeConfiguration/card ID/사용자 순서·숨김·저장 계약 보존. 배지 아이콘은 기존 release/계정 조건 그대로이며 이번에 운영 활성화하지 않았다.
- 자료: 검색 목적 안내·자료 유형 아이콘·결과 간격, 긴 시험명 줄바꿈. 검색/학년·연도·월·과목·유형 필터/북마크/페이지네이션 보존.
- 공부 타이머: 기존 초·분 숫자와 상태를 원형 표면에 배치. 공부 타이머 링은 상태를 구분하는 테두리이며 목표 달성률을 임의 생성하지 않는다. 시작/정지/재개/종료·복원 계산·학교/목표/학습 기록 변경0.
- 학습 통계: 실제 기존 집계·추이·목표·과목을 분리된 공통 카드에 표시하고 차트를 목표 설정보다 앞에 배치. 기간 필터·KST/union 계산·비교 문구 보존, 새 통계0.
- MY: 프로필·이용권 표면 구분, 기존 compact padding·모든 메뉴·계정 관리·배지 진입 유지. 이용권 잔액/지급·결제 계약 변경0.
- Longitudinal 7항 재확인: 신규 수집0; 발생/기록 시각 보존; 원본/정정 이력 UPDATE0; user/exam/attempt ID 보존; 기존 파생 집계만 표시; 권한/retention 변경0·합성 검수; 공식/예상/추정/미확보 구분 보존. 저장소·API·SQL 선택/변경 없음.

### 동일 합성 데이터 실제 Flutter 전후 검수

운영 사용자 기록이나 실기기 스크린샷이 아니다. 동일 production widget/fixture/폰트, 390px·1x, 원본 개별 이미지다. PHASE3에서 홈은 선택 카드3개·게스트 조건, MY는 합성 회원·이용권2개 상태다. 실제 운영 지급/활성화와 무관하다.

| 화면 | 개편 전 | 개편 후 | 320px 200% |
|---|---|---|---|
| 홈 | [전](assets/student-activation-20261130/app90-review-phase3-20261208/before/home.png) | [후](assets/student-activation-20261130/app90-review-phase3-20261208/after/home.png) | [큰 글자](assets/student-activation-20261130/app90-review-phase3-20261208/small/home-320-2x.png) |
| 자료 | [전](assets/student-activation-20261130/app90-review-phase3-20261208/before/materials.png) | [후](assets/student-activation-20261130/app90-review-phase3-20261208/after/materials.png) | [큰 글자](assets/student-activation-20261130/app90-review-phase3-20261208/small/materials-320-2x.png) |
| 공부 타이머 | [전](assets/student-activation-20261130/app90-review-phase3-20261208/before/timer.png) | [후](assets/student-activation-20261130/app90-review-phase3-20261208/after/timer.png) | [큰 글자](assets/student-activation-20261130/app90-review-phase3-20261208/small/timer-320-2x.png) |
| 학습 통계 | [전](assets/student-activation-20261130/app90-review-phase3-20261208/before/trends.png) | [후](assets/student-activation-20261130/app90-review-phase3-20261208/after/trends.png) | [큰 글자](assets/student-activation-20261130/app90-review-phase3-20261208/small/trends-320-2x.png) |
| MY | [전](assets/student-activation-20261130/app90-review-phase3-20261208/before/my.png) | [후](assets/student-activation-20261130/app90-review-phase3-20261208/after/my.png) | [큰 글자](assets/student-activation-20261130/app90-review-phase3-20261208/small/my-320-2x.png) |

PHASE1/2 리뷰 수정 후 개별 화면: [LAB](assets/student-activation-20261130/app90-review-phase3-20261208/review/01-lab.png) · [성적](assets/student-activation-20261130/app90-review-phase3-20261208/review/02-scores.png) · [빈 상태](assets/student-activation-20261130/app90-review-phase3-20261208/review/03-empty.png) · [시험 설정](assets/student-activation-20261130/app90-review-phase3-20261208/review/04-setup.png) · [응시](assets/student-activation-20261130/app90-review-phase3-20261208/review/05-running.png) · [OMR](assets/student-activation-20261130/app90-review-phase3-20261208/review/06-omr.png) · [채점 결과](assets/student-activation-20261130/app90-review-phase3-20261208/review/07-result.png)

### 검증 및 QA 경계

- 전체 Flutter **2816 PASS / 9 SKIP**, Analyze **PASS(issue0)**. 리뷰/필터23, 성적16, PHASE3 15는 전체 결과에 포함되어 합산하지 않는다. PHASE3 390/320px·200% 렌더15 PASS.
- 첫 전체 회귀에서 MY compact padding8건, 큰 글자 타이머 시작 tap1건을 발견. MY는 기존padding으로 제품 수정, 타이머는 실제 ensureVisible+hitTest 후 시작하도록 테스트 보강. 기존23시간 누적/정지/재개/저장 검증 유지. 해당64PASS 후 전체2816PASS.
- CompactFilter의 승인된 폭 변화로 기존 성적 golden0.91% 변경을 확인해 갱신했다. 계약 assertion 삭제나 실패 숨김0.
- 양OS QA **1.0.8(90), com.legendstudy.app.app90qa**, product Dart source22e67a62. 양OS BUILT 및 iOS 서명 PASS. [빌드 영수증](assets/student-activation-20261130/app90-review-phase3-20261208/receipt.json)·[release 기록](app-release-89-preparation-20261125.md#2026-12-08-app90-독립-리뷰-반영-및-phase3-qa-후보) 참조. APP89·이전QA 산출물 보존, 운영앱 패키지/스토어 변경0.
- 실기기: 최초Android/iPhone 연결을 확인했으나 설치 시 Android 미연결·iPhone개발연결 해제. Owner가 ‘지금 연결 어려움’ 응답. 이번 소스 설치·실기기/VoiceOver/TalkBack·업데이트 호환 **NOT_TESTED**. 이전 빌드의14화면 실기기 PASS를 이번에 확대하지 않는다. 실기기 fixture 진입점만 준비됨.
- 로그: `/private/tmp/app90-phase3-full-final.log`, `app90-phase3-analyze-final.log`, `app90-review-confirm.log`, `app90-phase3-render-final.log`.

### 운영 준비 및 다음 승인

공식 main 복원 기준 배지G/H OFF 설치·dry-run30명82개·P04/P05 기간48행 예상과 소급 목록을 보존한다. 이번 UI 작업으로 추가Migration/실지급/live를 실행하지 않았으며 재승인 요청도 하지 않는다. 삭제ACK v39/tokenV2 전환 및15분/1h 기록 보존;24h 예정12/9 00:06:52 KST 관측을 이번에 완료했다고 주장하지 않는다. 무료2CLOSED,45시험932조합/등급914·E18별도, 대학심볼/Evolution/essay_growthHOLD 유지.

다음 단계는 PHASE3 위 화면 Owner 방향 검수→PHASE4, 기기 재연결 후 신규소스 QA, 기존 별도 배지 지급/활성화 승인, 최종 릴리스후보의 Claude2차 전체변경 리뷰다. PHASE1리뷰와 자동테스트를 전체 출시 승인으로 확대하지 않는다. 스토어 제출HOLD.


## 2026-12-08 학습 통계 요약 가독성 보완

Owner 실제 화면 피드백: 오늘/이번 주/이번 달·평균·지난주 비교가 한 문단처럼 보여 구분되지 않았다. 공부시간 합계는 기간별 독립 행·구분선·파랑/청록/보라 수치로 표시하고, 주간 평균/지난주 합계/현재 차이는 별도 카드로 분리했다. 선택 기간은 옅은 배경으로 표시하며 작은 화면·큰 글자에서는 라벨과 수치를 세로 배치한다. 완료된 지난주와 진행 중 이번 주 비교라는 설명을 유지한다.

[390px 실제 Flutter 렌더](assets/student-activation-20261130/app90-review-phase3-20261208/trends-readable-390-1x.png) · [320px](assets/student-activation-20261130/app90-review-phase3-20261208/trends-readable-320-1x.png) · [320px 200%](assets/student-activation-20261130/app90-review-phase3-20261208/trends-readable-320-2x.png). 합성 검수 데이터이며 실기기 화면이 아니다.

변경은 presentation만 해당한다. 7가지 보존 검토: 발생/정정 시각·원본·이력·사용자 identity·학습 사실 구분·권한/보존기간 모두 변경0; 파생 집계 계산식/KST/중복시간 제외/평균 분모도 변경0. DB/Provider/운영 변경0. 집계11+PHASE3 화면15=26 PASS, Analyze PASS. PATH의 구 SDK 실행은 의존성 검사에서 중단됐으며 프로젝트 기존 Flutter3.47.7로 재실행했다. 이번 변경 양OS 재빌드/기기설치 NOT_TESTED(Owner 연결 불가), PHASE4/스토어 HOLD 유지.

## 2026-12-08 APP90 PHASE4·5 최종 통합 후보

**PHASE4 IMPLEMENTED / PHASE5 자동 검증 TESTED·양OS BUILT / 실기기 NOT_TESTED / 최종 시각 승인 OWNER_APPROVAL_PENDING.** 제품 `56348388`, 테스트 보완 포함 후보 `1b19415a12f7b2121fda8b68ddc12ef906deb320`. 기존 PHASE3/학습 통계 기간별 행 구분을 보존했다. 이번 범위에 DB·Worker·지급·스토어 변경은 없다.

### 구현 및 일관성 검수

| 범위 | 최소 변경 및 보존 |
|---|---|
| 자료 상세/PDF | 시험 정보 LsCard, PDF 제목 2줄/다운로드 영역 구분. 기존 일반 ‘자료 상세’ 헤더 생략 정책·PDF 엔진·저장·열람 동작 유지 |
| 통합 알림센터 | 읽음/미읽음 배경·점·날짜·본문 위계, 얇은 구분선. 공지/개인 독립 조회 및 읽음/배지 ACK 로직 유지 |
| 논술 LAB | 기존 승인 서비스 설명/웹 안내 유지, 목록 진입·이용권·기록 동선 유지. 첨삭 결과 UX 변경 없음 |
| 내신 LAB | 준비 상태·설명·비활성 CTA 유지. 큰 글자에서 버튼 높이 유연화 |
| 설정 | 기존 메뉴 그룹/구분선을 유지하고 중첩 카드 제거, 아이콘 정돈. 계정/학습 설정 기능 유지 |
| 공통 모달 | 공통 흰 배경·본문/제목 토큰·20px 곡률 사용. 동작 변경 없음 |
| 전체 연결 | Light & Refined 배경/Blue 조작색/Orange 브랜드 역할, 기존 경계·그림자·필터·AppBar·내비게이션 유지. Precision Neon 독립 다크 테마 유지 |

Longitudinal 보존 검토: 원본 학습/성적 데이터 변경0, 사용자·대학·시험 ID 변경0, 과거/수정 이력 변경0, 계산/집계 의미 변경0, 도메인 간 데이터 결합 추가0, 개인정보/접근권한 변경0, 파생 UI만 변경하며 저장/UPDATE 의미 추가0.

### 실제 Flutter 검수 화면

모두 **합성 검수 데이터로 production Flutter 위젯을 렌더**했다. 운영 데이터·실기기 캡처가 아니다. PDF는 합성 1페이지 문서를 실제 PDFium/PdfViewer로 열었다. 배지는 검수 Provider에서만 활성화했고 운영 지급을 켜지 않았다. 한글 호스트 렌더는 PreviewKorean/Pretendard 대체 폰트 사용으로 기기 글꼴 최종 확인이 남는다.

[통합 검수판](assets/student-activation-20261130/app90-phase45-20261208/overview.png) · [화면 인덱스](assets/student-activation-20261130/app90-phase45-20261208/render-index.json) · [빌드 증거](assets/student-activation-20261130/app90-phase45-20261208/build-receipt.json)

- [홈 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/01-home.png)
- [자료 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/02-materials.png)
- [자료 상세 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/03-detail.png)
- [PDF 열람 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/04-pdf.png)
- [공부 타이머 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/05-timer.png)
- [학습 통계 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/06-trends.png)
- [모의고사 설정 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/07-setup.png)
- [모의고사 응시 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/08-running.png)
- [OMR 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/09-omr.png)
- [채점 결과 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/10-result.png)
- [LAB 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/11-lab.png)
- [수능 LAB 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/12-scores.png)
- [논술 LAB 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/13-essay.png)
- [내신 LAB 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/14-school.png)
- [MY 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/15-my.png)
- [알림센터 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/16-notifications.png)
- [배지 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/17-badges.png)
- [설정 개별 화면](assets/student-activation-20261130/app90-phase45-20261208/18-settings.png)

320px/200% 변형과 공통 모달·PDF 오류 상태도 같은 자산 폴더에 보존한다. 배지 컬렉션은 스크롤 상단 캡처이며 전체 Catalog 재디자인 검수판이 아니다.

### 검증 및 남은 범위

- 최신 제품 전체 Flutter **2,841 PASS / 9 SKIP**, Analyze PASS. 후보1b19415a의 fixture 보완까지 포함한 최종 전체 재실행도 **2,841 PASS / 9 SKIP** (109초), Analyze **0 issues** (9.3초).
- PHASE1/2 22 + PHASE3 15 + PHASE4 24 = **61 PASS**, native PDF 1 PASS 별도. 390px/320px/320px·글자200%, 상태/클릭/스크롤 회귀 포함. OS 스크린리더/실기기 터치 전수 검수 PASS로 확대하지 않는다.
- 1.0.8(90) Android debug APK, iOS release QA app **BUILT**. 제품 lib는 56348388과 동일; 후속 후보는 test만 보완. APP89/이전 APP90 QA 빌드 산출물 보존.
- iPhone12ProMax QA 설치 PASS, 원격 실행은 Locked 거절 → 최신 실기기 화면/기능 **NOT_TESTED**. Android adb 목록0 → 설치/실기기 **NOT_TESTED**. Owner 재연결 요청 반복하지 않음.
- 실제 출시 차단: Owner 최종 시각 승인, Claude2 전체 변경 리뷰, 최신 양OS 기기/운영앱 업데이트 회귀, 기존 배지 추가OFF설치·소급·live 승인 게이트와 활성화 후 검수. E18 보완/삭제ACK24h관측은 기존 별도 후속이며 이번 UI 검증으로 완료 처리하지 않는다.
- 운영 배포·스토어 제출 HOLD, 무료2 CLOSED·대학 심볼/Evolution/essay_growth HOLD 유지.


## 2026-12-08 APP90 최종 정보 위계 폴리싱

**구현/자동검증 DONE, 시각 승인 OWNER_APPROVAL_PENDING, 출시 PARTIAL.** 시작 `6922cd5d`, 제품 후보 `e403f2cd6d9ff98bc83726013391196adf25f5ca`. 43항 통합 지시를 기존 PHASE4·5 위에 최소 변경으로 반영했다. 1차 리뷰 R1~R4, 검색 필터, 타이머 Semantics, 기존 승인 설명을 보존한다. 별도의 디자인/인수인계 문서는 생성하지 않았다.

| 화면/영역 | 실제 변경 또는 보존 |
|---|---|
| 공통 표면 | 주요 카드의 명확한 경계·약한 그림자를 보존. 일반 정보는 명시적 flat 모드(투명·무테·무그림자); 전역 테두리를 일괄 제거하지 않음 |
| 홈 | 브랜드 제목 위계와 기출→성적 관리 제품 목적을 명확화. 실제 오늘 공부시간, 홈 편집/숨김/순서/D-Day 선택 및 오류 상태 계산 보존 |
| 자료 | 검색 도구 외곽 중첩 테두리 제거, 결과는 구분선 목록. 제목/과목/첨부 종류/저장·페이지네이션·검색 debounce 유지 |
| 자료 상세/PDF | 첨부별 두꺼운 반복 프레임을 하단 구분선으로 정리. 개별 문제/정답/해설/PDF/외부 열람 및 실제 PDF 엔진 보존 |
| 통계 | 오늘을 주요 수치로, 주·월을 색상+텍스트로 분리. 좁은 폭/200%에서 세로 배치. 기존 차트를 주간 설명보다 먼저 표시. 평균/지난주/차이와 진행 기간 설명 유지 |
| LAB | 동일 카드 구조·전체 탭 영역, 논술 Indigo/수능 Blue/내신 Teal 아이콘 배경. 논술→수능→내신 순서·서비스 설명·웹 이용 안내·준비 상태 보존 |
| 논술/내신 | 기존 승인된 설명/대학 선택/기록/이용권/구매/실제 서비스 상태 및 준비 상태 유지. 새 CTA/첨삭 결과 재설계 없음 |
| MY | 프로필/이용권 중요 카드는 유지하고 학습·LAB·자료 그룹의 중복 프레임 제거. 기존 계정/학교/배지/지원/설정 메뉴 유지 |
| 알림센터 | 외곽 카드 대신 하단 구분선, 미읽음 배경·점·굵기·Semantics 유지. 공지/개인 독립조회·읽음·배지 ACK 변경0 |
| 타이머/모의고사/OMR/성적/설정/배지 | 기존 PHASE1~4 유지. 24개 배지·Catalog25·essay_growth HOLD·독립 다크 테마 및 채점/저장/라우팅 변경0 |

### 검수 이미지

모두 **실제 Flutter 위젯 + 기존 동일 합성 fixture**다. 운영 학생 데이터/인증정보가 아니며 실기기 캡처로 간주하지 않는다. PDF도 합성 문서를 PDFium으로 렌더했다. 호스트 한글 대체 폰트와 실제 기기 글꼴 차이는 기기 검수가 필요하다.

[18개 전체 검수판](assets/student-activation-20261130/app90-polish-20261208/overview.png) · [전체 인덱스](assets/student-activation-20261130/app90-polish-20261208/render-index.json) · [빌드 증거](assets/student-activation-20261130/app90-polish-20261208/build-receipt.json). 전체판은 3열, 개별 이미지는 780px 원본. 이전 검수판은 변경하지 않았다.

| 주요 화면 | 개별 이미지 | 동일 fixture 전후 비교 |
|---|---|---|
| 홈 | [현재](assets/student-activation-20261130/app90-polish-20261208/01-home.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-01-home.png) |
| 자료 | [현재](assets/student-activation-20261130/app90-polish-20261208/02-materials.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-02-materials.png) |
| 자료 상세 | [현재](assets/student-activation-20261130/app90-polish-20261208/03-detail.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-03-detail.png) |
| 학습 통계 | [현재](assets/student-activation-20261130/app90-polish-20261208/06-trends.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-06-trends.png) |
| LAB | [현재](assets/student-activation-20261130/app90-polish-20261208/11-lab.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-11-lab.png) |
| 논술 LAB | [현재](assets/student-activation-20261130/app90-polish-20261208/13-essay.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-13-essay.png) |
| MY | [현재](assets/student-activation-20261130/app90-polish-20261208/15-my.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-15-my.png) |
| 알림센터 | [현재](assets/student-activation-20261130/app90-polish-20261208/16-notifications.png) | [이전/개선](assets/student-activation-20261130/app90-polish-20261208/compare-16-notifications.png) |

### 검증과 보존 범위

- 최신 전체 Flutter **2841 PASS / 9 SKIP**, Analyze **0 issues**. 렌더/작은 화면/200% 61 + 실제 PDFium 1 = **62 PASS**. 360/428px·200% 실제 조작/메뉴/기존 카드 계약 회귀 81 PASS는 마지막 flat 배경 변경 전 별도 점검이며, 이후 전체 테스트에 포함해 재확인했다.
- 기존 9 SKIP 유지, 신규 SKIP0. 실운영 읽기 opt-in/로컬 결과 fixture 미설정(`additional_operating_result`, `approved_essay_result`, `essay_live_local`, `task03c_live_scoring`, `catalog_news_live`, `search_public_readonly`) 조건이다. 운영 테스트를 켜기 위해 인증/사용자 데이터를 추가하지 않았다.
- 첫 전체 실행에서 과거 모든 표면에 테두리를 요구하던 검사 및 200% D-Day 버튼을 스크롤 없이 탭하던 검사가 실패했다. 일반 정보 flat 정책 기대값을 명시하고 버튼을 실제로 스크롤 노출한 후 D-Day 관리→추가 동작까지 검증했다. 테스트/기능 삭제로 숨기지 않았다. 논술 추가 제목은 채택하지 않고 기존 화면 높이를 보존했다.
- 화면 폭/긴 한국어/필터·시험명/키보드/스크롤·터치 동작/선택 Semantics는 기존 전체 테스트 유지. 단순 overflow 없음만으로 접근성 전체 PASS라 하지 않는다. OS VoiceOver/TalkBack와 실기기 색상/터치 전수 검사는 **NOT_TESTED**.
- Longitudinal 7항: 원본 기록/사용자·시험ID/발생·수정시각/이력/집계·유효성/권한·보존/저장 UPDATE 의미 모두 변경0. 이번 diff는 presentation 및 검증뿐. Provider·API·타이머·폴링·백그라운드·저장·지급·ACK·결제 계약 변경0.

### 출시와 기존 운영 준비

QA 1.0.8(90), 별도 bundle `com.legendstudy.app.app90qa`; 양OS 빌드/기기 결과는 위 build-receipt의 최신 소스 기준이다. APP89 및 직전 APP90 산출물 보존. 운영 배포·업로드·스토어 제출0.

출시 차단: (1) Owner 최종 시각 승인 (2) 최신 양OS 실제 화면/주요 흐름 및 OS 접근성 QA (3) APP88→최종후보 동일 bundle 업데이트에서 세션·설정·D-Day·저장·학습·성적·잔액 보존 검증 (4) Claude2 전체 변경 READ-ONLY 리뷰/발견 결함 처리 (5) 배지 추가 Migration/소급·자동 지급 별도 승인 및 실계정 배지/묶음알림/확인ACK 검증. QA 앱 별도 설치는 운영 앱 업데이트 PASS가 아니다. 업데이트는 기존 앱 삭제/초기화 없이 승인된 서명 후보 덮어쓰기 및 전후 비교가 필요하며 이번에는 수행하지 않았다.

배지 기존 OFF 설치 상태와 후보 `badge-final-preview-20261208-v1`(1,106명 검증/30명/82개/기간48건)을 보존한다. 이번 UI 작업은 운영 DB 재검증/소급 지급/실행기·cron ON이 아니다. 실제 지급 시 원천·해시 재검사 후 사용자별 묶음 축하/알림 각1건. 추가 Migration·실제 지급·자동 지급은 별도 승인 경계 유지. 무료2 CLOSED, 대학 심볼/Evolution/샤/essay_growth HOLD. 등급914/932·E18 잔여 근거 보완 상태 보존, 이번 추가 등급 연결0. 삭제 ACK15분/1시간 기존 PASS를 보존하며 24시간은 12/9 00:06:52 KST 이후 관측해야 하므로 이번에는 NOT_TESTED.

Claude2 범위는 실제 출시 APP88 `08345b69b1d71c9038be50767bd849a7354d2b8e`부터 위 제품 후보까지 전체 변경. 기존 [영역별 리뷰 표](app-release-89-preparation-20261125.md#2026-12-08-phase45-통합-후보-및-claude-2차-리뷰-범위)를 재사용한다. APP 외 WEB/DB/Worker(710f400/v39/tokenV2) 근거를 별도 대조하고 UI만으로 축소하지 않는다. 리뷰 준비 DONE, 실제 Claude2 실행 NOT_TESTED.

최신 후보 빌드: Android debug APK / iOS release 구성 별도 QA 앱 **BUILT PASS**(1.0.8/90). iPhone12ProMax QA 설치PASS, 실행은 Locked 오류로 차단, Android adb 목록0. 실제 화면/사용자 흐름은 NOT_TESTED. 일반 본문 #17233B/배경 #F8FAFC 대비14.98:1, 보조문구 #5B6472 대비5.72:1; 변경한 Blue/Teal/Purple/Indigo와 8% 옅은 배경 대비4.63~6.94:1. 이는 지정 색상 쌍의 계산 결과이며 전체 앱 접근성 인증이 아니다.


## 2026-12-08 지급 후 QA 배지 조회 및 홈 액션 수정

Owner review@ 검수에서배지알림2개지만컬렉션준비중·홈액션왼쪽쏠림보고. 19:56스크린샷은이전QA BADGES_RELEASE_ENABLED누락상태와일치. DB재지급안함:review본인RPC earned essay_first/essay_revision2개·pending1 정상. 조회ON QA양OS설치후후속홈정렬1fdb05ed 적용. 기존Wrap의폭이내용폭으로축소되어spaceBetween이작동하지않던문제:LayoutBuilder에서가용폭에따라Row(spaceBetween)또는제목아래Align(right)액션행. 작은화면320/글자200%·기존홈18PASS,Analyze0. 버튼내부4px인셋대신실제액션그룹경계를회귀기준으로사용. 기존아이콘순서/설명/기능보존.

정식공통빌드에도BADGES_RELEASE_ENABLED=true 명시해QA와동일누락방지(서버자동지급과별개). release설정4PASS. review승인검수계정의실제운영RPC를authenticated role로호출:읽음은축하pending1유지,ACK후pending0·중복ACK성공. transaction ROLLBACK으로실제축하미소진보존. 실제기기묶음축하/ACK조작PASS와구분.

최종수정QA1.0.8(90) 양OS빌드/설치PASS, 제품Dart1fdb05ed(이후wrapper dab11b21). Android SHA256 d513b4bdfb4644bee713148c4f219734504d45caa786a7bed33ea5a6dfb3222a, iOS Runner 2d18638c8ac27262f2558b6a76df0c47446a0bcae09583241e1217ca478ef069. 별도보존 /private/tmp/app90-header-fixed-20261208. Owner실제화면최종확인은대기,Store제출0.


## 2026-12-08 Owner 실기기 시각 보완 검수 후보

제품 소스 `16690f2d`. Owner 첨부 `40b09065…` 지시에 따른 STEP1–7 구현/Flutter 비교 검수판 준비. **디자인 최종 승인 대기**이며 새 전체 UI 개편이 아니다. 다시 첨부된 19:56 준비중/왼쪽 헤더 화면은 이전 QA의 기능 플래그 누락 상태다. 이후 Owner가 배지2개 표시·우측 정렬 정상임을 확인한 결과를 보존한다. 이번 작업은 ACK를 임의 소진하지 않았다.

- 공통 `BadgeNeonIntensity`: A original / B refined / C vivid. B를 검수 기본값으로 사용한다. 획득 상태에만 선명한 외곽 코어·주변광·약한 내부광·동일 심볼의 blur layer를 추가했다. 미획득/진행/HOLD, Catalog25·활성24·등급·형태·조건 그대로다. 기존 Semantic Geometry 선택 계약도 변경하지 않았다. 상시 애니메이션 없음, 기존 RepaintBoundary 보존. GPU/배터리/24개 실기기 스크롤 성능은 **NOT_TESTED**.
- MY 검은 미리보기 컨테이너를 white surface/14dp radius/1dp 그룹 경계로 변경. 원형 메달 자체는 유지, 실제 feed 수치·최근4개·정렬·신규 표시·전체보기 경로 보존. 학습/LAB/나의 자료를 공통 group surface와 기존 내부 구분선으로 구분했다. 기존 메뉴/순서/설명 삭제0.
- 주요 공통 표면 경계 `#C2CDDB`, 그림자 alpha12/255·blur5로 완화. 입력/필터 경계 `#A6B4C7`와 내부 구분선 `#B8C4D3`는 보존했다. 홈 우측 알림→배지→편집 배치와 좁은 화면 줄바꿈 보존.
- 알림은 `#CAD3DF` 1dp/14dp radius/무그림자, 미읽음 soft blue+점+Semantics 보존. 필터 명칭·체크·조회·읽음·캐시·배지ACK 변경0.

### 실제 Flutter 개별 검수 이미지

**모두 합성 fixture 데이터이며 실제 review 계정의 획득 수/성적이 아니다.** 390 logical px 화면은 2배 해상도로 캡처했다. 새 실기기 촬영물로 취급하지 않는다.

| 검수 대상 | 이미지 |
| --- | --- |
| 5등급 A/B/C 획득·미획득 | [네온 비교](student-activation-ui-20261130/owner-visual-20261208/neon-comparison.png) |
| MY 기존 검은 영역 | [이전 실제 Flutter](student-activation-ui-20261130/final-polish-20261202/my.png) |
| MY 밝은 미리보기 | [개선 미리보기](student-activation-ui-20261130/owner-visual-20261208/my-badges.png) |
| MY 프로필·학습 / 하단 그룹 | [MY](student-activation-ui-20261130/owner-visual-20261208/my.png), [그룹](student-activation-ui-20261130/owner-visual-20261208/my-groups.png) |
| 홈·아이콘 | [홈](student-activation-ui-20261130/owner-visual-20261208/home.png) |
| 알림센터 | [센터](student-activation-ui-20261130/owner-visual-20261208/notifications.png) |
| 배지 컬렉션·전체24 | [컬렉션](student-activation-ui-20261130/owner-visual-20261208/collection.png), [24개 획득/미획득](student-activation-ui-20261130/owner-visual-20261208/active24.png) |
| 상세·묶음 축하 | [상세](student-activation-ui-20261130/owner-visual-20261208/detail.png), [축하](student-activation-ui-20261130/owner-visual-20261208/celebration.png) |

### 검증 및 다음 순서

변경 관련 Flutter **98 PASS**(badge native/precision/entry, notification navigation/center, home layout, PHASE3/4). 작은320/글자200%, 조회상태·읽음/ACK독립·격리·dark복귀 계약 포함. MY 폰트/하단 캡처 보완 후 해당3개 재실행PASS, 헤더 캡처3개 재실행PASS는 위98의 중복 부분집합이며 더해 보고하지 않는다. Analyze PASS. store-release 설정4 PASS: Android/iOS wrapper가 BADGES_RELEASE_ENABLED 및 MOCK_DECIMAL_SCORING을 true로 강제하며 기존 인증/성적/알림 경로는 보존한다. **정식 서명 산출물의 설정 인증은 아직 아니다.**

이번 소스 전체 Flutter 회귀, 양OS QA build/install, 실기기 시각/스크롤/재실행: **NOT_TESTED**. 이전 전체2841/9SKIP 또는 이전 QA 빌드 결과를 이번 소스 결과로 대체하지 않는다. 첨부 STEP8 Owner 발광 강도·MY 디자인 선택 → STEP9 최종 반영/전체회귀 → STEP10 새 양OS QA 및 실기기 → release artifact 설정 확인 순서다. 이전1.0.8(90) QA/APP89/운영88 보존. Store HOLD.

데이터 보존 7질문 검토: 새 historical fact 없음; 기존 원본/출처 복원 경로 유지; DB UPDATE/이력 손실 없음; 동일 계정 identity 유지; 기존 Learning 성취 표시만 변경; 권한/동의/retention 변경0; UI 파생표현을 DB 원본으로 저장하지 않음.

20:26:53 KST 운영 read-only:30명82개/기간48 보존, 조회ON, 신규알림전달OFF·실행기OFF·cronOFF. review 축하 acknowledged_at=NULL 유지. 사용자 재실행 보고와 서버ACK 불일치는 미해결이며 수동ACK/재지급/중복알림0. 최신 첨부23항의 OFF 조건을 이번 작업에 적용한다. 앞선 활성화 승인 이력은 보존하되 이번 UI 작업에서 자동 활성화를 수행하지 않았다. 실제 활성화 전 ACK 불일치 해결 및 실행 경계 확인 필요.


## 2026-12-08 C안 기반 다층 네온 튜브 검수

Owner 첨부a2c8f106…: 앞선C안을기준으로선택했으나최종발광은중앙심볼/숫자까지보완. Tesla첨부는광원의표현참고이며로고/고유형태/명칭/자산복제0. 제품소스 `4c15d0c7`. 이전MY밝은표면/그룹/홈/알림변경보존. **개선안최종시각승인대기**.

공통Painter의`BadgeNeonIntensity.tube`가검수기본. 기존C=`vivid`는비교용으로보존. 기존Path좌표/의미를유지하고획득상태만ambient→색상halo→tube→백색core로중첩한다. 산/깃발·시계·책/펜·월계수·왕관은기존면의윤곽과선을재사용. 숫자는등급색blur2층+선명한corefill,단위/보조문자는glow없이고정위계유지. 기존SemanticGeometry의선/arc도동일공통네온함수를선택적으로사용하며기존preview선택계약은유지한다. Legend이중링·금색,나머지등급색/형태/배열/조건보존. 25Catalog/24활성/HOLD보존.

MY `lightSurface=true`: ambient/halo 강도0.3,코어/메달은유지. 독립dark에는1.0. 기존최근4개정렬/실제feed/신규표시/라우팅보존,지속애니메이션추가0,RepaintBoundary/shouldRepaint조건유지. 새네온효과의실기기GPU/배터리·24개스크롤프레임성능은 **NOT_TESTED**. 실제측정전성능PASS를주장하지않는다.

### 실제 Flutter 검수판

모든이미지는 **합성테스트데이터**. 실제review계정의2개지급과다르다. 비교판각배지104logical px,같은배경/크기/동일배지로 A기존C vs B다층네온. 2배캡처이므로원본PNG의배지208px는앱104dp에대응한다. 실제기기촬영물아님.

- [기존C / 다층네온: 5등급·획득/미획득](student-activation-ui-20261130/neon-tube-20261208/comparison.png)
- [활성24개 전체 획득/미획득](student-activation-ui-20261130/neon-tube-20261208/active24.png)
- [모바일 컬렉션](student-activation-ui-20261130/neon-tube-20261208/collection.png)
- [밝은 MY 미리보기](student-activation-ui-20261130/neon-tube-20261208/my.png)
- [배지 상세](student-activation-ui-20261130/neon-tube-20261208/detail.png)
- [묶음 축하](student-activation-ui-20261130/neon-tube-20261208/celebration.png)

### 검증 / 유지 / 남은 순서

관련회귀 **54PASS**:badge native/precision/entry·notification navigation/center53 + 기존학습Semantic대표작은/큰크기1. 실제Flutter렌더생성2PASS는별도. Analyze PASS. MY의lightSurface선택검증포함. 작은화면/글자확대·계정격리·ACK독립·dark복귀등기존범위보존. 미획득대표7개 PNG를직전검수판과비교해 **BYTE_IDENTICAL**(start_first,total_100,total_1000,streak_3,streak_7,streak_30,essay_first). Catalog변경0.

운영DB쓰기/재지급/ACK소진/활성화/스토어제출0. 직전20:26KST읽기근거30명82개/기간48,조회ON·전달/H/cronOFF,reviewACKNULL보존;이번UI턴에서새실시간DB인증을한것은아니다. 새요청도자동활성화별도승인/OFF를명시했다.

최종시각확인후전체Flutter회귀→양OS최신QA빌드/실기기→24개렌더링성능→정식release설정확인. 이번소스의해당항목은 **NOT_TESTED**. 기존배지조회/소수채점ON releasewrapper는보존하되새서명산출물은생성하지않았다. 이전QA/APP89보존,StoreHOLD. 데이터7질문은[직전보존검토](student-activation-ui-20261130.md#2026-12-08-owner-실기기-시각-보완-검수-후보)와동일:새사실/저장/UPDATE/identity/권한/derived원본화변경0.


## 2026-12-08 Precision Neon 최종 확정 및 출시 검증

Owner 최종 디자인 승인 후 UI 제품 `4b9bcb9e4530d15e4f0d20ddf671e575da110454`, 렌더링 최적화 포함 최종 제품 `59aaab2f0810bdd531911b5ba59e27695a99383c`. 메달 geometry·미획득 디자인·24활성/25Catalog·조건·데이터 계약 변경0. MY 보조문구 bodySmall/400, 상세 등급색·날짜/보조정보 위계·6dp 둥근 진행막대·다음목표 영역, 묶음 확인 버튼 우측정렬/최소88×48dp·내부간격/하단간격만 정돈. 기존 읽음/ACK 경로·Light & Refined·그룹경계 보존.

보존7문답: 새 historical fact0, 기존 원본/시간복원근거 유지, UPDATE/삭제0, identity/소속 변경0, 기존 Learning 성취의 표시만 변경, 개인정보/권한/동의/retention 변경0, 파생 진행률의 원본 저장0. 운영 효과를 UI/합성시험으로 증명하지 않는다.

### 실제 Flutter 합성 검수

[상세](student-activation-ui-20261130/final-neon-20261208/detail.png) · [묶음 축하](student-activation-ui-20261130/final-neon-20261208/celebration.png) · [MY 밝은 미리보기](student-activation-ui-20261130/final-neon-20261208/my.png) · [컬렉션](student-activation-ui-20261130/final-neon-20261208/collection.png). 14개획득/24분모는 메모리 fixture이며 review계정의 실제2개와 구분한다. 실제 Flutter 렌더링/기기 frame 성능/운영 사용자 E2E를 구분한다.

### 전체 회귀

최종전체 Flutter **2841PASS/9SKIP/0FAIL**, Analyze **PASS**. QA SDK3.47.7와 store wrapper SDK3.47.6 각각 전체2841/9 통과. 배지 계정격리/읽음·ACK독립/실패재시도/작은화면/200%/의미정보/독립dark복원 기존검사를 보존했다. 최초실행9실패는 이전 표면 변경의 stale 기대값(MY group8/공통shadow1); 승인된 groupBorder/majorSurfaceBorder/0x0C·blur5를 정확히 검사하도록 보정, 삭제/skip추가/기능assert약화0. 합성 렌더 포함 badge_native 24PASS(기본23+export1), release config4PASS.

### 운영 경계

21:24:18 KST 읽기:30명82개/기간48, 조회ON,notifications_enabled=false,실행기false,cron3inactive. review 배지2개·알림read_at=19:56:20KST·celebration ACK=NULL. Owner의 과거확인/재실행보고와 서버ACK불일치는 미해결이며 임의ACK/소진/재지급0. 실제계정 ACK E2E는 NOT_TESTED, 자동활성화 APPROVAL_PENDING.

### 실기기 검수 도구의 설치 보존 사고 — 2026-12-08

Flutter `drive --profile`의 기본 종료 정리가 앱을 uninstall하는 동작을 사전에 차단하지 못했다. 첫 Android Profile 빌드 전에 application package가 QA applicationId 대신 namespace `com.legendstudy.app`로 캐시되었고, 빌드 후 QA를 실행했지만 종료 정리는 기존 운영 APP88을 대상으로 수행했다. 이후 QA도 기본 정리로 삭제됐다. 이는 승인된 기존 운영 앱 보존 조건을 위반한 검수 도구 사용 오류다.

21:48:29 KST Google Play 기존 배포본 `com.legendstudy.app` 1.0.6(88) 재설치 및 Activity 실행 확인. **복구는 앱 바이너리 재설치에 한정**하며, 기존 로컬 로그인/학습 기록/저장 자료/설정 보존·복원은 미확인이다. 복원 직후 홈은 D-Day 미설정/학교 미설정 상태로 표시됐다. 기존 개인 설정 복원은 확인되지 않았다. 서버 DB 변경0. 신규 설치를 업데이트 호환성 PASS로 대체하지 않는다. 기존 설치 보존은 FAILED, APP88→APP90 업데이트 호환성은 NOT_TESTED. iPhone 기존 운영 APP88 설치 유지 확인; QA는 동일한 표시명 ‘레전드스터디+’로 설치되어 있어 재실행했고, 후속 QA 표시는 ‘LS APP90 QA’로 구분한다.

재발 방지: Profile 산출물을 먼저 빌드하고 실제 package/bundle ID가 QA ID인지 검증한 뒤 `flutter drive --use-application-binary=<검증된 QA 산출물> --keep-app-running`으로만 실행한다. 테스트 헤더에 이 요구를 명시한다. 운영 앱 삭제·기존 데이터 소진을 수반하는 검수는 금지한다.

### 다층 발광 성능 보완

승인된 painter의 모양·색·레이어는 유지하고, 정지한 획득 메달만 현재 기기 DPR의 bitmap으로 한 번 렌더링해 재사용한다. 화면 이탈/조건/DPR 변경 시 폐기하며 global/user cache가 아니다. 미획득·진행 중 reveal은 기존 vector 경로를 유지한다. 캐시 재사용/DPR invalidation/disposal 회귀 추가. 최신 전체 **2842PASS/9SKIP**, Analyze PASS, 합성 Flutter 렌더24PASS. 앞선 양 SDK2841PASS와 최신 캐시 변경 결과를 구분한다.

Android Galaxy S8 실제 Profile·합성24개 모두 획득 상태 스크롤: 최초 tube raster 평균43.916ms → bitmap11.925ms, p90 17.284ms. 최신 동일 실행의 vivid는 평균17.457ms/p90 34.728ms. tube missed budget71/431으로 0-jank PASS는 아니다. 실제 GPU 전력/장시간 열부하 미측정. iPhone 12 Pro Max 캐시 전 tube198.839ms로 성능 결함 확인 후 최신 bitmap **평균1.492ms/p90 1.712ms/최악5.11ms, missed0/458**. 동일 실행 vivid 평균24.934ms/p90 28.563ms. Profile 스크롤·상세·합성축하ACK·MY밝은복귀 통과. `--keep-app-running` 종료로 앱 유지 확인. [수치 근거](student-activation-ui-20261130/final-neon-20261208/device-performance.json). 실제 운영 계정/ACK 데이터는 사용하지 않았다.

실제 기기 합성 화면: [iOS 컬렉션](student-activation-ui-20261130/final-neon-20261208/ios-collection.png) · [iOS 상세](student-activation-ui-20261130/final-neon-20261208/ios-detail.png) · [iOS MY 복귀](student-activation-ui-20261130/final-neon-20261208/ios-my-light-restored.png) · [Android 컬렉션](student-activation-ui-20261130/final-neon-20261208/android-collection.png) · [Android 상세](student-activation-ui-20261130/final-neon-20261208/android-detail.png) · [Android MY 복귀](student-activation-ui-20261130/final-neon-20261208/android-my-light-restored.png). 테스트 harness SafeArea는 밝은 바깥 여백이며 실제 독립 배지 페이지의 차콜 화면과 구분한다.
