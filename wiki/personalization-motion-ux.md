# Personalization Motion UX — "Living Personalization" (Phase 1.2 design)

## APP92 출시 후 학교 및 관심 대학 선택

**APP93 eccf2830 선택 화면.** 학교 검색 예시 전환·선택 강조, 관심·목표 대학 ID에 맞는 기존 42개 로고 재사용과 이름 대체, 선택 영역 크기 전환, 동작 줄이기 대응. 학교는 공식 자산이 없어 이름만 사용한다. 학교명은 하나씩 바뀌고 대학은 빈 상태에서 두 개 예시가 천천히 이동한다. 키보드·큰 글씨에서는 대학 예시를 숨긴다. 추가 변경 후 18건 통과. 학교·관심 대학·목표 UI 관련 31건 통과. 아래는 전체 목표다.

2026-12-15 Owner 결정으로 2026-09-27 기획을 재개한다. APP92 정식 출시 이후 [내신 LAB 통합 및 UI 개선](internal-lab-ui-spec.md)과 함께 진행한다. APP92 빌드·제출 조건에서 제외한다.

- 신규 회원 [온보딩](personalization-onboarding.md), 재학생 학교 검색·선택, MY 학교 변경, 관심 대학 검색·선택, 내신 LAB 목표 대학 설정에 적용한다.
- 학교명과 확보된 공식 로고를 옅게 배치하고 천천히 움직인다. 사용 가능한 공식 로고가 없으면 학교명만 쓴다. 가상 로고는 만들지 않는다. 선택하면 해당 이름과 로고가 선명해지며 전경으로 이동한다. 선택한 관심 대학은 상단 중앙에 모으고 추가·제거 시 부드럽게 재배치한다.
- Flutter 네이티브 애니메이션을 사용하고 기존 온보딩 배경과 모션 감소 처리, 학교·대학 검색 및 저장 경로를 재사용한다. 배경은 터치와 화면 읽기 대상에서 제외한다. 검색 입력·키보드·목록 스크롤을 우선하고 저사양 기기에서는 움직임을 줄인다. 모션을 꺼도 모든 선택과 해제가 가능해야 한다.
- 재학생 학교와 관심·목표 대학은 독립적으로 유지한다. 관심 대학을 추가·삭제하거나 모두 지운 후 저장하고 다시 열어도 기존 학교 코드와 이름이 유지되는지 확인한다. 배경에 표시할 학교 목록으로 검색 범위를 제한하지 않는다.
- 기존 계정과 원본 기록·시점·권한·동의·보존 정책을 유지한다. 관심과 목표를 실제 지원·결과로 처리하지 않는다. 애니메이션 상태는 화면에서만 사용한다. 신규 수집·저장소·인프라를 추가하지 않는다.

아래는 기존 디자인 기획이다. 적용 범위와 착수 시점은 위 결정을 따른다.

## The core metaphor

Onboarding should feel less like "filling a form" and more like "the app is
getting to know me, one piece at a time." A single spatial language expresses
that across every personalization screen (school, then interested universities,
and later majors / subjects / goals):

- **BACKGROUND** = information not yet related to me (many school/university
  names drifting faintly).
- **SELECTION** = my action (I tap one).
- **FOREGROUND** = it has become *my* information (the chosen item rises out of
  the field, slows, grows, gains opacity, and settles into a foreground
  confirmation).

This is why the motion is meaning, not decoration: choosing my school out of
hundreds is personalization made visible.

## School screen (Phase 1.2)

- Background: many high-school names drift very slowly (loose word-cloud or gentle
  left↔right drift with subtle floating/breathing). Very low opacity; never
  competes with the foreground question or the search field; must not impede
  typing.
- On selection: the chosen name separates from the field → motion slows → scale
  up → opacity up → lifts to the foreground layer → connects to the selected-
  school confirmation card that Phase 1.1 already renders (`_SelectedSchoolCard`).

## Interested-university screen (Phase 1.2)

Same language with university names and/or marks.

- **visual pool ≠ the universe of supported universities.** The background shows a
  *representative* set (~30–50) purely to signal "this is an admissions product"
  and spark discovery — not the full DB.
- Selection reaction: the chosen university's background visual reacts — moves
  toward foreground slightly faster than ambient motion, opacity ↑, scale ↑,
  rises to the foreground selection layer, then stabilizes as selected. The felt
  meaning: "out of many universities, I chose the one I care about."

### Multi-selection layout (future)

Interested universities may be multiple. Owner's spatial rule: selected items sit
top-center, responsive to phone width.

```
1: [A]      2: [A][B]      3: [A][B][C]
```

Foreground selections are clearly above the background. As count grows, item size
adjusts down naturally. Don't stack too many in the foreground early; when many:
**~3 representative in foreground + the rest as a compact indicator.**

## Motion architecture (proposed component tree)

Foreground form/question and background motion are **loosely** coupled; the
background is a **reusable** component reused by school / university / major /
subject / goal screens.

```
PersonalizationBackground        (reusable; decorative; ExcludeSemantics)
 ├─ BackgroundField
 │   ├─ MovingWord
 │   ├─ MovingMark
 │   └─ AmbientParticle (optional)
 ├─ SelectionReactionLayer
 │   └─ SelectedIdentity
 └─ ForegroundQuestionLayer       (the existing onboarding step content)
```

Phase 1.1 already reserves the slot: `OnboardingPage` renders a `Stack` whose
first child is `_OnboardingBackdrop` (currently a subtle gradient). Phase 1.2
swaps that for `PersonalizationBackground` without touching the foreground.

## Performance principles (hard constraints for Phase 1.2)

Onboarding must stay light on low-end devices; target stable 60fps on ordinary
iPhone/Android.

- Do **not** spawn dozens of `AnimationController`s. Prefer one (or a few)
  controllers driving many elements' position/opacity/scale via computation.
- No per-frame full-screen rebuilds; no unnecessary rebuilds.
- No blur/filter or GPU-heavy shader abuse.
- Cap background object count; minimize off-screen objects.

## Accessibility / Reduce Motion (required)

- When Reduce Motion is on: minimize or stop continuous movement; shrink the
  selection reaction to a fade/scale. Information delivery is unaffected — the
  whole flow works with no motion at all.
- Background visuals are decorative: exclude from the semantics tree so a screen
  reader never reads every school/university name. Phase 1.1's backdrop already
  uses `ExcludeSemantics`.

## University logo / mark asset strategy (before any logo use)

Owner prefers real university marks, but we will **not** scrape or commit logo
files. Before Phase 1.2 logo work, review: official identity-asset acquisition
path, usage terms, file formats, light/dark handling, naming convention, and
caching/bundle strategy. The architecture must **not depend on logos** — the same
UX must work with name typography alone, so logo delay never blocks it.

## Product-philosophy tie-in

Personalization is for user value (more fitting materials, schedules, records,
score trends, goal universities, later essay-feedback history all connecting into
one continuous "my admissions journey"), never a conversion trick. No monetization
UI here. If the accumulated continuity delivers enough value, any future paid
features stay opt-in, not a forced paywall.
