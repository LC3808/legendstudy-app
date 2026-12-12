# Design System

## 보편적인 사용자 경험 — 2026-12-12 Owner 결정

일반적인 사용 사례를 기본값으로 하고, 특별전형·특정 학교·연구 사례는 필요한 사용자가 선택한다. 입결 조회의 기본은 전체 전형이며 농어촌 독립 메인 필터는 제거한다. 대학별 공식 분류와 기존 데이터 경계를 유지한다.

## 결과 중심 UI — 2026-12-12 Owner 결정

설명보다 결과. 문장보다 숫자. 숫자 나열보다 그래프. 장황한 안내보다 직관적인 인터페이스. 필요한 상세 정보는 사용자가 원할 때 확인한다. Backend는 정교하게, Frontend는 단순하게.

소비자 메인 화면에는 개발자 중심의 반복적·방어적 설명을 두지 않는다. 평가체계·학년도·교과 부분점수·예상 성적·공식 입결은 짧은 라벨로 표시한다. 출처·계산 기준·평가 방식·제한은 기존 정보 아이콘 또는 상세보기에 둔다. 결과의 의미를 바꾸는 핵심 구분은 짧게 유지하며 Backend 검증을 축소하지 않는다. [내신 적용 결과](internal-lab-ui-spec.md#2026-12-12-결과-중심-문구-정리).

## APP90 Light Refined — 2026-12-08

Owner 실기기 피드백 반영: 경계가 배경에 묻히지 않도록 테두리 `#A6B4C7`, 구분선 `#B8C4D3`/1dp. 기본 Card 테두리1.25dp·elevation1.5, 주요 표면/배너 약한 공통 그림자. 성적 응시 행 사이 구분선을 제공한다. 기존 배치·설명·행동 계약은 보존한다.

Owner 최신 개편 지시에 따라 UI primary는 `#2563EB`, soft `#EFF6FF`, background `#F8FAFC`, text `#17233B`, border `#A6B4C7`로 구현했다. 아래 과거 orange/navy CTA 결정과 충돌하는 UI 색상은 이 후보가 대체한다. 브랜드 오렌지·로고 및 원형 Precision Neon 배지는 보존한다. 최소 48dp 답안 터치, 경량 테두리, 공통 AppBar/버튼/필터/내비게이션을 사용한다. 일반 앱 light 전용과 배지 로컬 dark를 구분한다. PHASE1/2 리뷰 보완·PHASE3 홈/자료/학습/통계/MY 구현·회귀 통과. PHASE4·5 및 최종 폴리싱 구현 완료, Owner 최종 시각 승인 대기. [실제 7개 화면과 검증](student-activation-ui-20261130.md#2026-12-08-app90-light-refined-phase-1-2).

## Owner UI refinement — 2026-10-10

Primary CTA: existing navy background/white text. Secondary: white background,
light-gray border/navy text, centralized48dp minimum target and16×12 padding.
Danger/provider styles and orange navigation/brand emphasis remain unchanged.
Login hero reuses sectionTitle font size/weight with two explicit centered lines;
legal links follow Guest at the bottom with SafeArea. Compact MY/LAB Credit uses
canonical credit_summary and the existing IAP route. Display names are 논술 LAB,
내신 LAB, 수능 LAB; MY rows use dividers. This supersedes conflicting CTA labels below.

## Current canonical system — v2 (Owner approved 2026-09-24)

Owner approved Palette A (brand refined below), Materials5 + existing load-more, Settings-bottom logout,
no peach strips and a visible Guest login CTA. The detailed approved design and
implementation mapping live in [v2 specification](design-system-v2-proposed.md).
This file is the canonical entry point; v2 overrides conflicting historical color,
section, D-Day and spacing paragraphs below. Original brand assets stay unchanged.

- Page #F4F6F8; grouped/content surfaces #FFFFFF; primary #FFA300; navy #1B2A4A.
- SectionHeader is a plain semantic18sp title; no emphasized variant/left rule.
- LsCard: white/radius14, majorSurfaceBorder + fixed majorSurfaceShadow; nested groups/items are flat. LsListRow:48px target/chevron.
  SettingsGroup: small neutral label + related white rows. No nested cards.
- Orange fill uses navy text. Small selected/nav text uses contrast-safe orange
  ink #A94B00; destructive text #B42332. These derived text roles pass4.5:1;
  raw tertiary/danger/orange palette values are not used as small white-bg text.
- Filled/outlined/text buttons remain Flutter components themed centrally;
  ShellPage, AppHeader, SearchEntry, QuickFilterChip, EmptyState/ErrorState retained.
  Home/full search share InputDecorationTheme; Home has compact padding.
- Settings logout follows policy/info, directly above single destructive deletion.
  Guest MY/Settings have visible Login; MY private modules are hidden for Guest.
- Existing provider-button official brand colors are intentionally independent
  (Google/Kakao/Apple guidelines), not rewritten as app accent tokens.
- Functional contracts and light-only scope unchanged. Device acceptance pending.

## Historical design evidence (superseded styling; brand provenance retained)

## Current display identity — 2026-09-20

Official display name is **레전드스터디+** (English **LegendStudy+**), separate from
unchanged technical identifiers. Native labels and in-app text are applied;
original Home artwork is preserved with a separate product-name caption.
Launcher completion now uses Owner `assets/brand/source/legendstudy_app_iocon_1024.png`
(1024×1024 PNG), preserving source bytes. Legacy reference assets are not inputs.
Android/iOS launcher, splash and Home runtime review PASS. Android circle is
verified on emulator; squircle by offline mask check. Android safe-zone padding
and iOS opaque RGB exports are documented in the
[brand asset record](../assets/brand/README.md). No design or technical ID changes.
Historical entries below are preserved.

## Brand source

LegendStudy should preserve the visual continuity of the existing `legendstudy.com` brand and the legacy logo assets supplied by the product owner.

## Primary color direction

Use the established LegendStudy orange family as the primary accent. Initial working tokens:

- Primary Orange: `#FFAC14`
- Primary Dark: `#E99500`
- Primary Soft: `#FFF3DC`
- Background: `#FFFFFF`
- Surface Warm: `#FFFDF9`
- Text Primary: `#202124`
- Text Secondary: `#666666`
- Divider: `#E5E5E5`
- Card/search border: `#DCDCDC`
- Navigation indicator: `#FFE3B0`

These values are starting tokens and may be refined after visual testing against the source logo assets.

## Usage principle

Do not flood the UI with orange. Use it primarily for:
- primary actions
- selected states
- key icons
- emphasis lines
- countdown/highlight elements
- brand moments

Content-heavy screens should remain highly readable and mostly neutral.

## Logo/icon

Use the existing LegendStudy identity as the basis for app branding. Preserve original assets; derived mobile-ready assets should be created separately rather than overwriting source files.

## Accessibility

- Maintain sufficient text/background contrast.
- Do not rely on color alone to communicate state.
- Ensure touch targets and typography are appropriate for student mobile use.

## Day 1 implementation

`lib/core/theme/app_theme.dart` implements the working tokens above in a reusable
Material 3 light theme. Orange buttons use dark text; selected navigation uses
the soft orange indicator with a dark icon and visible labels. Main backgrounds
stay white, with warm navigation surfaces. Spacing: 24 logical pixels; accent
container radius: 20. Buttons have at least 48 logical-pixel minimum dimensions.

Placeholder content scrolls and is constrained to 600 logical pixels on wide
screens. Korean Material localization is enabled with platform fonts. A widget
test checks every tab at 360 × 640 and 2× text scaling for layout exceptions.
This is baseline coverage, not a full accessibility audit. Launcher icons are
unmodified Flutter placeholders. The Day 5 brand correction below records the
subsequently supplied official sources and remaining launcher-resolution work.

## Day 2 brand asset baseline

`assets/brand/` is the canonical location for original owner-supplied brand assets.
Expected files are `legendstudy-logo.png`, `legendstudy-logo-horizontal.png`, and
`legendstudy-symbol.png`; `assets/brand/source/` preserves original design files.
These are filename conventions, not a claim that logo binaries are available.
See `assets/brand/README.md` for preservation and provenance rules.

At Day 2, no original logo files were present in the repository. No logo is
fabricated or redrawn, and generated Flutter launcher icons remain unchanged
until real source assets arrive. The existing palette and orange-accent usage
remain unchanged. Both platform app display names are `레전드스터디`.

## Day 5 UI/UX v1.1 implementation

Read ui-ux-v1.md before UI changes. Palette unchanged. AppTokens now distinguish
pagePadding 24, sectionGap 28, smallGap 8, cardRadius 16, chipRadius 24; existing
spacing/radius aliases remain compatible. Text roles: headline 24, title 22,
subtitle 17, body 16/14, meta 12; dividers use #EEEEEE.
Per-tab headers replace the generic shell AppBar. Each ShellPage owns its Material
surface/scroll scope, so ink effects remain within its navigator page. Nested
screens retain back AppBars. The brand correction below replaces the temporary
Home icon/text lockup with official artwork; no animation or fake ad slot.

Text/outlined action labels use Text Primary on white for readable contrast;
orange remains a fill/selection/accent. Day 5 visual checks cover all four tabs
and nested Saved; 2× text-scale regression passes. This is basic UI/accessibility
coverage, not a full screen-reader or WCAG certification.


## Day 5 official brand correction (2026-09-13)

Canonical owner-supplied sources (preserved byte-for-byte):

- `assets/brand/source/legendstudy_app_icon_source.png` — legacy “study” favicon,
  72×72; NOT a launcher canonical source. Historical filename retained.
- `assets/brand/source/legendstudy_square_logo_source.png` — official core symbol
  and square brand reference, 150×150. Its top orange memo/document + pencil symbol
  is the canonical design basis for future iOS/Android launcher icons.
- `assets/brand/source/legendstudy_wordmark_source.png` — official wordmark
  reference / website banner, 1100×156.

Never use a general-purpose/Material icon as the official brand. Never recreate
its wordmark with a Text widget. Derived assets must come exclusively from these
canonical sources; preserve source files and record crop/resize provenance.
Home uses `assets/brand/generated/legendstudy_wordmark_header.png`, the unchanged
Korean artwork cropped from the banner (box 718,64,934,119; 216×55). Its display
width is at most 180 logical pixels with preserved aspect ratio and an accessible
header label. The existing orange brand family and system UI typography remain.
See assets/brand/README.md for source hashes and exact reproduction instructions.

Platform launcher replacement remains deferred. Do not enlarge the low-resolution
square image into a final launcher icon. High-resolution production/restoration of
the memo/document + pencil symbol is a future brand task, not Day 5 implementation.
The legacy favicon is not the design basis. Current platform icons are placeholders.

### Provisional Home styling / later UI refinement

The current official wordmark image remains applied, but its size, spacing and
whole-screen hierarchy are not a final approved design. Later refinement should
consider reducing wordmark size, improving continuity between the header and first
section, strengthening divider/outline and text contrast, and clearer section
separation. Continue to avoid excessive orange. No UI redesign accompanies this
asset-role correction.


## Day 6 entry — shell hierarchy refinement

Current tokens supersede the historical Day 5 values: pagePadding 20, sectionGap 24,
divider #E5E5E5, distinct cardBorder #DCDCDC for cards/search surfaces. cardRadius 16,
chipRadius 24 and smallGap 8 unchanged. SectionHeader uses its own 15sp/w700 role,
top 24/bottom 8; ContentCard titles retain 17sp/w600. Home official wordmark was 210
logical pixels wide at Day 6, without the introductory subtitle. Artwork bytes unchanged.
Loading spinners are centered to avoid stretching under list width constraints.
Material NavigationBar remains: all four tabs have outlined/filled icon pairs;
Materials uses article_outlined/article. Labels use selected w700 vs normal w400,
with a restrained #FFE3B0 indicator. System body fonts remain unchanged.


## Day 7 compact NEIS attribution (superseded on Home)

Home places 출처: NEIS at the right of the existing school-setting action row,
using 12sp secondary text and no separate source block/spacer. Preserve attribution
visibility only with a selected school. School setup footer uses the short label
출처: 교육부·시도교육청 NEIS in a natural secondary position without extra padding.
Both are TextButtons with >=48×48 touch targets, system text scaling and a short
native source dialog. Longer scaled labels may wrap within the shared action row;
never shrink text scaling or clip the explanation to fit. No new card/section.


## Day 7 Home follow-up

Home now renders only the official 레전드스터디 artwork (without 닷컴), at 180px
maximum width. Source bytes are unchanged; see assets/brand/README.md provenance.
Home top inset 12px, branded header bottom 8px; utility cards use horizontal 16px /
vertical 8px padding. School name/학교 설정 and 나의 공부 시간/학습으로 이동 share
heading rows. Actions retain minimum 48px targets and wrap at large text scale.
Home has no source attribution. School setup alone retains its compact meta
attribution and native information dialog. Quick/find and study headings use
8px top / 4px bottom spacing; other screens keep existing section tokens.
D-Day settings accept one date and label (trimmed, 1–80 Unicode code points).
The editor explicitly says settings reset on app exit and are not account-saved.
Dates count Korean calendar days: future D-n, today D-DAY, past 지난 일정.
No database write/persistence is implemented pending a separate storage approval.


## D-Day information hierarchy refinement

- Schedule name and countdown now share the first row with settings at the right.
  Long names ellipsize; countdown and >=48px settings target take priority.
- Active countdown uses primarySoft pill, textPrimary 16sp/w800 with zero tracking;
  no orange-on-white small text or red warning color. Exact date is secondary on
  the second row. Expired targets use plain secondary 지난 일정, without a pill.
- 360×640 at 1×/2× verified for long labels and D-DAY/D-1/D-23/D-999/D-7300/expired;
  header alignment, full countdown, date position, targets and no increased card
  height verified. Analyze PASS, all 95 Flutter tests PASS, diff check PASS.
- UI only; session storage, calendar rules and pending DB approval remain unchanged.
  Platform builds not repeated for this typography-only change. No push/PR/merge.

## Home compact cards — 2026-09-22

DailyUtilityCard alone uses homeCardBorder #C8C3BB and shared vertical padding 4px;
Home daily-card gaps 6px. Existing neutral/warm palette, typography and >=48px
interactive targets remain. Optional header action reserves no space when absent.
Global content/search cardBorder remains #DCDCDC. Scaled content grows naturally;
inline meal expands in the Home scroll, with expanded semantics and chevron state.

## Shared section hierarchy — Owner refinement 2026-09-23

`SectionHeader(emphasized: true)` uses theme surfaceContainerLow, onSurface
heading/left rule and compact padding. `SectionDivider` uses theme outline at
1.5 logical pixels. Shape, heading and spacing supplement color. Home sections
after meals, Materials search/filter/results, Learning history/panel boundary,
MY and Settings reuse these primitives. No per-screen orange/shadow/card stack.
Auth form hierarchy remains unchanged. Widget/render matrix covers360×640 and
428×926 at1×/2×; physical acceptance remains Owner work.

## Latest device follow-up — 2026-09-24

Neutral v2 surfaces stay. Small semantic icon accents distinguish Home D-Day
orange / Study blue / Meal green, never full-card color or school red. Home uses
own nickname greeting or safe fallback, not wordmark/brand caption. Materials5
supersedes10. MY score modules are compact snapshots + LAB CTA with caller Back.
Timer recent7days reuses StudyBarChart. No new notification/badge/analytics backend.

## Owner follow-up 3 — confirmed brand

Canonical primary/brand **#FFA300**, from Owner's app-icon source confirmation.
#FB8C00 was the prior v2 working accent and is superseded, not the current brand.
PEACH_UI: PROHIBITED BY OWNER. primarySoft compatibility token is now neutral
#E6E9EE; navigation/chip/scoring selection surfaces are cool neutral. White cards
and #F4F6F8 page remain; no full peach/orange page/card, no thick semantic strip.
Buttons use #FFA300 with #1B2A4A text; contrast is tested against WCAG4.5:1.
White on brand fails4.5:1 and is not used. Small white-background active text keeps
contrast-safe ink, not raw brand orange. Brand assets/provider-brand colors remain.
Home D-Day small icon uses brand; Study blue and Meal green icons remain semantic.
Mock selectors use reduced vertical padding and content-driven height, preserving
48px interaction target and2× wrapping. No clipped fixed-height selectors.

## Owner final UI polish — 2026-09-24

Historical Home-only surface scope below is superseded by the global override.

Home D-Day, Study and Meal alone opt into `LsCard.dailySurface`: white,
1px cool-neutral dailyCardBorder #D5DBE3, navy5% shadow offset(0,2)/blur4,
radius14. Other cards retain v2 defaults; no strips/peach/elevation growth.
Brand #FFA300 with navy ink (7.10:1) and existing D-Day/blue Study/green Meal
icons remain. Meal date ChoiceChips explicitly suppress checkmarks while retaining
neutral selected fill and selected semantics. No date/provider/policy changes.
Daily Study summary uses a wrapping “이번 주 / 총 … / 일 최대 …”; the neutral
mean caption sits directly above the dashed line's left start, with white backing
for readability across bars. See [Study policy](study-v1.md#owner-final-ui-polish--2026-09-24).

## Global surface final override — 2026-09-24

Owner keeps the approved Home shadow exactly: navy #0D1B2A4A (5%), offset(0,2),
blur4, spread0. No shadow strengthening. Major white surfaces now use a slightly
stronger cool-neutral 1px #C4CCD7 border and radius14 across all six tabs/settings.
Shared `LsCard` defaults to major; a descendant LsCard automatically drops shadow.
`LsSurfaceLevel.nested` explicitly marks individual Materials/content results.

| Level | Usage | Treatment |
|---|---|---|
| Major | Home daily; Materials search/filter group; Timer/chart; LAB services; MY groups; Settings groups | White, major border, fixed approved shadow |
| Nested/item | Content/search results and cards inside major groups | Light #E6E9EE border, no shadow |
| Inline | Rows, chips, buttons, inputs, bottom navigation | Existing interaction/selection; no major shadow |

Do not wrap every row, duplicate nested shadows or invent per-screen colors.
Existing flat Mock controls remain untouched by this surface-only change. Brand
#FFA300, no peach, and small D-Day brand/Study blue/Meal green icons stay unchanged.
Daily Study header is `이번 주 · 총 … · 일 최대 …`: total bold primary ink,
maximum secondary ink, neutral separators. Natural wrapping at360px/2× is required.
Mean label/line position, bars, values, aggregation and comments are unchanged.

## UI V2 Owner device closeout — 2026-09-24

UI_V2: OWNER DEVICE PASS (Owner-reported). Home/Materials/global/Learning/LAB/MY/Settings
surfaces, Study chart/average and Meal UI accepted. Approved border/shadow are
frozen; this closeout does not change any surface token or component.
Final small corrections: Materials four metadata filters and six category chips;
Study `이번 주   총 … · 일 최대 …`, removing only the dot after 이번 주.
Total remains bold/primary, maximum secondary; mean annotation/line and chart
geometry remain Owner-approved and unchanged. Earlier surface/header evidence
above is historical; this latest copy supersedes the two-dot header.

End-of-day confirmation: global depth is accepted, without excessive floating.
Brand #FFA300; peach prohibited; Cool Gray page; white major surfaces with
1px #C4CCD7 and the already-approved shadow. Major/Nested/Inline hierarchy stays.
Future Wiki maintenance only: move historical design evidence into history while
keeping current canonical policy discoverable and links intact. No refactor or
historical deletion in this closeout. UI acceptance does not close feature/data,
Mock catalogue, analytics or Production release gates.


## Saved/recent card hierarchy — Owner override 2026-09-25

Scoped override for MY saved/recent only: shared ContentTypeBadge emphasized mode
uses existing textPrimary navy background and surface white text at the existing
small label size. Every category uses the same style. Shared personal card retains
white, radiusMd and elevation0; existing majorSurfaceBorder adds a subtle boundary
without added shadow. Date/delete are textSecondary, title textPrimary. No layout,
navigation or persistence changes; Home mode and other badge surfaces keep their
previous treatment. Responsive widget checks cover both lists360/428px at1×/2×,
text/icon non-overlap and overflow. Analyze/focused26PASS; Owner device pending.


## Saved/recent final badge polish — 2026-09-25

Latest Owner override supersedes the navy-filled badge above: background uses
AppTokens.background, 1px border/text use AppTokens.textPrimary. Existing small
padding/type size stays; title is the primary focus. White card/border/elevation
remain accepted and unchanged. Shared outlined badge applies to MY saved/recent
only, all categories equally; no per-type colors or Home/search redesign.
Owner reports all other Materials UI/PDF acceptance PASS. This last badge change
is locally validated, device recheck pending. Analyze + focused51PASS; eight
saved/recent360/428px ×1×/2× widget geometry/style checks, no overflow/collision.


## Badge centering and MY density — 2026-09-25

Owner accepts prior Materials UI/PDF and final outlined badge design. Latest tiny
polish: outlined badge typography uses TextLeadingDistribution.even to distribute
font leading above/below; no translation, new color, padding or classification.
MY-only shared padding uses existing space16 horizontal/space8 vertical (formerly
16 all sides) for profile, study, score and materials cards, including Guest profile.
Global LsCard, surfaces/borders/radii/type, divider/row layout and touch targets
unchanged. No Home/Study/LAB behavior or component change. Request body explicitly
covers all four MY cards despite the report-template 'other cards NO' line.
Analyze PASS; badge/personal19PASS; MY render12PASS at360×640/428×926 and1×/2×,
Guest/configured/unset profiles, card padding and >=48px action rows checked.
2× PNG inspected; no overflow. New centering/density Owner visual spot-check pending.
Then separate Wiki EOD closeout; not completed here.

## 2026-12-08 PHASE4·5 적용

자료 상세/PDF·알림·논술/내신·설정·공통Dialog/BottomSheet에 기존 Light & Refined 토큰을 확대했다. 신규 디자인 콘셉트/일반 다크모드 없음. [18개 실제 Flutter 렌더 및 검증](student-activation-ui-20261130.md#2026-12-08-app90-phase45-최종-통합-후보). 최종 시각 승인/실기기 확인은 아직 완료 아님.


## 2026-12-08 최종 표면 위계

Owner 통합 지시에 따라 일반 정보/목록은 `LsSurfaceLevel.flat`(투명·무테·무그림자)과 구분선으로 묶고, 주요 카드·입력 경계는 기존 값을 유지한다. 자료 결과, MY 일반 그룹, 통계 보조설명에 명시적으로 적용한다. LAB의 Indigo/Blue/Teal은 서비스 구분이며 브랜드 Orange/기능 Blue 역할을 대체하지 않는다. 통계 오늘/주/월은 색상만이 아니라 라벨·수치·위계로 구분한다. [최신 렌더 및 검증](student-activation-ui-20261130.md#2026-12-08-app90-최종-정보-위계-폴리싱). 이전 카드 일괄 프레임 정책과 충돌하는 일반 정보 표면만 이 결정으로 대체한다.


## 2026-12-08 Owner 실기기 보완 후보

주요 표면 `#C2CDDB`/약한 shadow, 그룹 `#CAD3DF`/1dp/14dp/무그림자. 입력·필터 `#A6B4C7`, 내부 divider `#B8C4D3` 유지. MY 배지 미리보기는 white, 독립 컬렉션은 기존 dark. MY 일반메뉴는 flat 대신 그룹 외곽+내부 구분선. 공통 배지 earned-only A/B/C 발광 비교, B 검수 후보이며 최종 Owner 승인 전이다. [근거와 렌더](student-activation-ui-20261130.md#2026-12-08-owner-실기기-시각-보완-검수-후보).


## 2026-12-08 C안 기반 네온 튜브 후보

Owner C선택은직전B검수기본을대체. 공통tube표현으로심볼/숫자/링의색상주변광과백색core를분리,미획득기존표현유지. MY주변광0.3·dark1.0,단위문자glow없음. [104dp 비교·검증·최종시각승인대기](student-activation-ui-20261130.md#2026-12-08-c안-기반-다층-네온-튜브-검수).


2026-12-08 Owner가 다층 Precision Neon을 최종 승인했다. 발광강도 탐색/메달 재설계 종료, 독립차콜/미획득대비/밝은MY 유지. 상세·묶음축하 주변만 최종정돈: [구현과 검증](student-activation-ui-20261130.md#2026-12-08-precision-neon-최종-확정-및-출시-검증).


## 2026-12-12 내신 LAB 소비자 화면 품질 개선

Owner UI 품질 지시를 기존 Light & Refined와 AppTokens 위에서 구현했다. 전역 테마·하단 탭·APP91 표면 정책을 교체하지 않고 내신 LAB 범위의 `LabPageTheme`, `LabSurface`, `LabSectionHeader`, `LabGradeTrend`를 공유한다. 새 독립 디자인 시스템이 아니다.

| 항목 | 내신 LAB 적용 |
|---|---|
| 화면/카드 내부 | 20dp |
| 섹션/제목-내용/카드/필드 | 32 / 16 / 16 / 16dp |
| 버튼 간격/최소/주 CTA | 12 / 48 / 54dp |
| 모서리 | 20dp |
| 제목/성적/시간/섹션/카드 제목 | 기존 토큰 파생 24 / 38 / 34 / 20 / 17sp |
| 본문/보조/버튼 | 기존 AppTokens 사용, 큰 글자 제한 없음 |

핵심 숫자와 다음 행동을 먼저 보여주며 내부 계산·추출 이슈·상세 조건은 정보 버튼/펼치기로 이동했다. 입력 경계는 유지하고 일반 결과는 과목마다 큰 카드로 쌓지 않는다. 실수치 없는 영역은 빈 상태를 표시한다. 등급 선 그래프는 작은 등급이 위로 향하고, 누락 학기는 선을 끊으며 0으로 대체하지 않는다. 교과 비교 막대는 등급 방향을 반영하고 숫자/텍스트 대안을 함께 제공한다.

[화면별 전후 비교·검수 근거](internal-lab-ui-spec.md#2026-12-12-소비자-ui-품질-개선)와 [구현·시험·검수판](internal-lab-phase0-20261212.md#ui-quality-runtime--2026-12-12)을 함께 확인한다. 합성 fixture의 숫자는 제품 기본값이 아니며 이미지 검수 통과가 Owner의 최종 시각 승인 또는 운영 배포를 의미하지 않는다.


### 2026-12-12 내신 핵심 배너 경계 보강

Owner 후속 요청으로 홈의 내신 요약과 대학 분석의 교과 환산점수 배너만 강조한다. `LabSurface.emphasized`는 기존 `AppTokens.cardBorder`(#A6B4C7) 1.4dp 테두리와 `shadowMd`(검정계열10%, y4/blur12)를 재사용한다. 배경색·모서리20dp·내부 여백·배치·나머지 카드는 유지한다. [최신 화면](internal-lab-phase0-20261212.md#banner-emphasis--2026-12-12).


### 2026-12-12 내신 홈 하단 메뉴 경계 보강

Owner 후속 요청으로 목표 대학·학교 시험 대비·학기별 성적 관리 메뉴와 성적 분석/학습 현황 버튼에 `cardBorder`1.2dp를 적용했다. 메뉴 카드는 그림자 없이, 상단 강조 배너는 기존1.4dp/그림자를 유지한다. `LabSurface.outlined`는 필요한 메뉴에서만 사용한다. [화면](internal-lab-phase0-20261212.md#home-menu-outline--2026-12-12).

### 2026-12-12 내신 그래프 증분

배너/메뉴 테두리·그림자와 기존 정보 위계를 유지한다. 같은 척도의 현재/목표 대학 교과 성분을 나란히 표시하고 실제·예상 라벨을 분리했다. 과목 개선효과는 실제 계산 delta로 가로 막대, 모의고사는 동일 평가 기준의 선, 공부시간은 최근4주 막대·과목 비중 도넛을 추가한다. 누락은 빈 상태/선 단절, 실제0은 별도 수치, 낮은 등급은 위쪽이며 텍스트 대안을 유지한다. [실행·화면 근거](internal-lab-phase0-20261212.md#follow-up-runtime--2026-12-12). 예시 학생 통계를 제품값으로 사용하거나 유사집단 비교를 켜지 않는다.

### 2026-12-12 급식 자랑 공통 규격 적용

[실제 개별15렌더](roadmap-monetization-and-in-app-learning.md#실제-flutter-검수-이미지). 내신 LAB에서 확정한 AppTokens/페이지20·섹션32/버튼12·제목24·작성자17·radius20, 은은한 groupBorder/shadowSm를 급식 화면에 적용했다. 신규 전역 테마나 Muselry 디자인 복제 없음. 관리자 raw reason을 한국어로 변경, 문의/기준/알림설정을 명확히 노출. 합성 fixture를 상단에 표시하고390dp/320dp·글자2배 검수. 사진 촬영/실기기/Owner 시각 승인과 별개.

### 2026-12-12 급식 최종 UI 보완

[최종17렌더](roadmap-monetization-and-in-app-learning.md#final-ui-closeout--20261212): 제목옆 tonal진입·선택필터 배경, 필터/정렬1줄, 사진swipe·상대시간, 사진관리1메뉴, 댓글header2dp/간격24dp·하단row·270자부터counter. Popup만 scoped 흰색/gray1px/radius16/그림자3. 전역 테마·권한 변경0. NEW는 출시일 미정으로 하드코딩하지 않는다. Flutter123+OFF4 PASS; keyboard는 합성inset 검증, 실기기와 구분.
