# 학습 배지 v1 — PHASE A 설계, 2026-11-25

최신 상태는 하단 [2026-12-06 APP90 실행자 및 운영 준비](#2026-12-06-app90-실행자-및-운영-준비)를 참조한다. 다음은 보존한 초기 설계 이력이다. 상태 **DONE(설계 초안) / PLANNED(당시 구현)**. Catalog·조건·등급은 Owner 검토 전 후보다. 운영 DB 설치·지급·이미지 제작 없음. 기존 [Achievement 결정](roadmap-academic-analytics.md#9-achievement--badge-engine), [상위 데이터 전략](longitudinal-learning-admissions-data-strategy.md), [Study 계약](study-v1.md)을 재사용한다. 로그인/광고/합격 예측 배지는 금지한다. 공부량은 Behaviour이며 성적 성장의 증거가 아니다.

## 목적과 기존 구조

자료 이용 후 자신의 학습 기록을 이어 갈 이유를 제공한다. 배지가 리텐션을 개선했다는 효과는 아직 측정되지 않았다. 별도 경쟁·랭킹·하단 탭을 만들지 않는다.

기존 Flutter StudyController는 기기별 활성 타이머와 immutable 완료 세션/outbox를 분리한다. 서버 `public.study_sessions`는 id/user_id/mode/started_at/ended_at/active_segments/duration_seconds/include_in_study_total을 보유한다. 게스트 기록은 계정에 자동 귀속하지 않는다. active_segments의 일자별 교집합을 KST로 분할하고 기기 간 겹친 시간을 union한다. 세션 duration의 단순 합은 사용하지 않는다. 공부·모의고사 중 include_in_study_total=false는 시간 배지 제외. 현재 Home/Study는 진행 중·미동기화 기여도 표시하지만 **배지 확정은 서버에 동기화된 완료 기록만** 사용한다. UI에 동기화 대기를 구분한다. 학교 순위 참여 동의/학교 소속은 개인 배지 자격으로 복제하지 않는다.

2026-11-25 읽기 전용 확인: 서버 Study102세션/40사용자. 최초 기록2026-09-23, 최근11-23. 기존 별도 배지 저장소·지급 엔진은 확인되지 않았다. 자료 유형 ContentTypeBadge와 구분한다.

## 저장 선택 전 일곱 보존 질문

1. 사실은 완료 학습 세션과 평가 완료이며 배지는 그 파생 판정이다. achieved_at(조건 도달), evaluated_at(평가), recorded_at(지급)을 분리한다.
2. 원본 세션 UUID/정의 버전/관측 cutoff/입력 digest로 재현한다. 삭제 권리를 이유로 원본을 영구 복사하지 않는다.
3. 현재 progress는 갱신 가능하지만 award의 지급·취소·복구 사건은 append-only. 정정 전후 이유를 남긴다. 기존 Study 원본을 배지를 위해 수정하지 않는다.
4. 기존 auth.users.id 한 명에 연결한다. 학교 변경이 과거 주체나 배지 소유자를 바꾸지 않는다.
5. Study는 Learning, 완료 첨삭도 학습 행동이다. 입시 Outcome이나 미래 합격 예측과 혼합하지 않는다.
6. 자신의 배지만 조회; 관리자 정정은 서버 권한+감사. 미성년자·보관/계정삭제 정책은 기존 계약에 연결하고 학교/외부 공개·광고 전송은 별도 승인 전 금지.
7. progress/award는 versioned derived data다. 삭제·누락·늦은 동기화로 재계산 가능하며 사실 성적처럼 표현하지 않는다.

## 초기 Catalog 25개 후보

공통: 유효 완료 세션, KST 달력, union milliseconds를 먼저 집계하고 마지막에 초로 내림. 초기 시간 조건은 아래와 같으며 별도 초과 보상 없음.

| 기존 ID | 명칭 | 분류/기존 등급 후보 | 획득 조건 후보 | 데이터 원천 | 소급 인정 | 진행률 | 지급 시점 | Owner 승인 | 구현 상태 |
|---|---|---|---|---|---|---|---|---|---|
| `start_first` | 첫걸음 | 시작/행동 / Bronze | 첫 공부 5분 이상 완료 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 유효 완료 기록 0/1 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `start_hour` | 학습의 시작 | 시작/행동 / Bronze | 누적1시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `total_10` | 작은 성취 | 누적/행동 / Bronze | 누적10시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `total_30` | 꾸준한 노력 | 누적/행동 / Silver | 누적30시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `total_50` | 성장하는 나 | 누적/행동 / Silver | 누적50시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `total_100` | 100시간의 기록 | 누적/행동 / Gold | 누적100시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `total_300` | 노력의 증명 | 누적/행동 / Gold | 누적300시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `total_500` | 학습 마스터 | 누적/행동 / Platinum | 누적500시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `total_1000` | 레전드 스터디 | 누적/행동 / Legend | 누적1,000시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | min(누적초/목표초,1) | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `streak_3` | 작심삼일 돌파 | 연속/행동 / Bronze | 3일 연속 각30분 이상 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 유효 연속일/목표일; 지급은 과거최장도 인정 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `streak_7` | 일주일의 약속 | 연속/행동 / Silver | 7일 연속 각30분 이상 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 유효 연속일/목표일; 지급은 과거최장도 인정 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `streak_14` | 습관의 시작 | 연속/행동 / Silver | 14일 연속 각30분 이상 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 유효 연속일/목표일; 지급은 과거최장도 인정 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `streak_30` | 한 달의 성장 | 연속/행동 / Gold | 30일 연속 각30분 이상 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 유효 연속일/목표일; 지급은 과거최장도 인정 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `streak_60` | 꾸준함의 힘 | 연속/행동 / Platinum | 60일 연속 각30분 이상 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 유효 연속일/목표일; 지급은 과거최장도 인정 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `streak_100` | 100일의 기적 | 연속/행동 / Legend | 100일 연속 각30분 이상 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 유효 연속일/목표일; 지급은 과거최장도 인정 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `day_1` | 집중의 시간 | 일간/행동 / Bronze | 한 KST일1시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 오늘 KST union초/목표초; 과거달성 별도 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `day_3` | 오늘도 성장 | 일간/행동 / Silver | 한 KST일3시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 오늘 KST union초/목표초; 과거달성 별도 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `day_5` | 몰입의 하루 | 일간/행동 / Gold | 한 KST일5시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 오늘 KST union초/목표초; 과거달성 별도 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `day_8` | 한계 돌파 | 일간/행동 / Platinum | 한 KST일8시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 오늘 KST union초/목표초; 과거달성 별도 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `month_30` | 성실한 한 달 | 월간/행동 / Silver | KST달력월30시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 KST월 union초/목표초; 과거달성 별도 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `month_60` | 성장하는 한 달 | 월간/행동 / Gold | KST달력월60시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 KST월 union초/목표초; 과거달성 별도 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `month_100` | 빛나는 한 달 | 월간/행동 / Platinum | KST달력월100시간 | S: 서버 완료 study_sessions·KST union | 가능: 유효 원본 존재시 | 현재 KST월 union초/목표초; 과거달성 별도 | 동기화 완료 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `essay_first` | 첫 논술 도전 | 논술/행동 / Bronze | 실제 첫 첨삭 completed | E: 기존 실제 completed 첨삭 | 가능: 유효 원본 존재시 | 유효 completed 0/1 | 완료 사건 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `essay_revision` | 다시 쓰는 힘 | 논술/행동 / Silver | 부모 결과와 연결된 실제 재첨삭 completed | R: 부모 결과와 연결된 completed 재첨삭 | 조건부: 기존 부모관계 입증 | 검증된 재첨삭 0/1 | 완료 사건 후 job 확정 | 조건후보·Owner 미승인 | DESIGNED / 미구현 |
| `essay_growth` | 논술 성장 기록 | 논술/성장 / HOLD | 동일 시험·기준의 신뢰할 수 있는 개선 판정 | G: 동일시험·기준의 검증된 성적변화 | HOLD: 비교 근거 계약 미확정 | 미확정, 시간/LLM추정으로 대체금지 | HOLD | 조건후보·Owner 미승인 | DESIGNED / 미구현 |

성장하는 나/오늘도 성장이라는 후보 이름도 시간만으로 성적 향상을 암시하지 않는지 Claude·Owner 검토. 8시간·100일을 강요하는 메시지/스트릭 손실 벌칙 금지. 첫 두 배지를 한 세션에서 얻어도 알림은 하나로 묶는다. 현재 과거 기록을 인정하는 방향을 권장하되 관리자/검증 테스트 학습을 제외하는 규칙은 구현 전에 확정한다.

## 지급·정정 정책 제안

- 초기 v1은 모든 배지 **최초1회** 권장. daily/monthly의 재획득은 배지 대신 해당 기간 달성 이력으로 별도 표시할 수 있다. 대안은 period_key=KST일/월의 반복 award이나 알림·보관량·자격취소 복잡도가 증가한다. Owner가 결정한다.
- 소급 인정: 동기화된 과거 기록을 사용자별 페이지 처리, dry-run 비교 후 승인된 backfill. 정확한 조건 최초 충족 시각을 복원할 수 있으면 achieved_at, 불가능하면 null과 `historical_qualification` 표시; 지급일을 과거로 날조하지 않는다.
- 오프라인: 세션 UUID 멱등 삽입 성공 후 해당 날짜와 양옆 스트릭 연결 구간 재계산. 동기화 전 서버 획득 확정/클라이언트 단독 지급 금지.
- 삭제·정정: eligibility 재계산으로 근거가 사라지면 award RETRACTED 사건+이유; 다른 유효 근거가 있으면 유지. 대표 배지가 취소되면 선택 해제. 단순 조건 상향은 기존 award를 자동 회수하지 않고 rule version migration 정책 별도 결정.
- 비정상: 기존24시간 span/256segments/음수·겹침 검증 재사용, 미래시간/일자 역전은 검토 대기. 자기보고라는 한계를 유지하고 장시간만으로 부정행위를 확정하지 않는다. 계정 탈퇴 시 개인정보 삭제 정책을 우선하며 감사기록도 보관 근거 없이 영구 유지하지 않는다.

## Backend 모델·RPC 초안 (설치 SQL 아님)

기존 Study 저장소를 source of truth로 둔다. 아래 신규 구조는 승인 후 Migration으로 작성한다. [설치 차단된 SQL 구조 초안](https://github.com/LC3808/legendstudy-app/blob/fee6af5237dfcf5a8ff05aceea6ed69feaeb4f9c/supabase/candidates/study_badges_v1/design.sql)을 제공한다. 무조건 예외 guard와 rollback이 있으며 적용용 Migration이 아니다. RPC·trigger·seed·backfill·활성화 코드는 없다.

|후보 테이블|키/필드|권한/보존|
|---|---|---|
|badge_catalog|badge_key,rule_version,kind,threshold,periodicity,title,grade,enabled,definition_json|학생 공개된 정의 조회만; 서버 관리자 변경·버전추가|
|badge_awards|id,user_id,badge_key,award_key,rule_version,achieved_at,awarded_at,state,evidence_digest,cutoff|unique(user_id,badge_key,award_key), 본인SELECT; 직접INSERT/UPDATE 금지|
|badge_award_events|event_id,award_id,event_type,reason,actor,recorded_at,source_revision|서버append-only, 공개 응답에 내부 정보 제외|
|badge_progress|user_id,metric_key,period_key,metric_version,value_ms,source_revision,computed_at|파생cache, 서버쓰기; 오래됐으면 갱신중 표시|
|badge_profile|user_id,representative_award_id|본인 RPC로 자기ACTIVE award만 선택|
|badge_recompute_jobs|user_id,dirty_from,dirty_to,source_revision,status|서버전용; 같은 사용자 작업 병합|

award_key는 최초1회 정책 `lifetime`으로 고정하며 rule_version을 unique에 포함하지 않아 버전업 중복 지급 방지. 반복정책 도입 시 명시 period_key 전환 검증. 원천 이벤트ID를 이용해 INSERT ON CONFLICT DO NOTHING 및 사용자별 트랜잭션 잠금으로 concurrent timer+backfill 중복 방지. 이벤트와 award를 한 트랜잭션에 기록한다. 공식 조정은 service/admin검증 RPC만, admin JWT client버튼 유무와 무관하게 검사한다.

후보 RPC `my_badges`, `set_representative_badge`, 서버전용 `recompute_user_badges`. 일반 사용자 supplied user_id로 타인 조회/지급 불가. 익명은 기기-local 학습만, 서버 badge 없음. WEB/APP은 같은 RPC 결과 사용. Study 세션 저장 후 안전한 dirty-job만 추가하고 학습 저장 성공을 배지 계산 실패와 결합하지 않는다. 재시도 상한·실패 큐·운영 알림은 구현 단계에서 확정.

성능: 사용자/날짜 기준 집계cache 및 dirty 범위 재계산. 최근 날짜 overlap과 역순 offline입력 때문에 단순 +duration 증분은 금지. 일별 union을 갱신하고 cumulative/month/streak 파생을 갱신한다. 화면진입은 projection조회, 전체 원본 재계산 아님. source_revision/완료revision 비교로 stale job publish 방지. backfill cursor+batch와 실행시간 상한, EXPLAIN·동시성·lock테스트가 출시 gate다.

## 화면 및 Claude 검토 명세

- 홈: 기존 D-Day 대표1+가까운2 구조 유지. 배지는 최근획득1+다음목표1의 접을 수 있는 작은 영역, 실제 데이터 없으면 홍보용 빈 카드 미노출.
- 학습 관리: 기존 누적시간/추이 아래 현재연속일·다음배지 진행률. 오늘30분미달도 어제까지 연속기록을 즉시실패 처리하지 않는다. 시간집계와 동기화대기를 설명한다.
- 타이머 종료: 저장완료 뒤 획득이 확정되면 한 번의 비차단 안내; 여러개는 “배지2개” 묶음. 동기화지연 시 종료를 막거나 반복팝업하지 않는다.
- MY: 대표1개, 획득수, 배지함. 본인 획득ACTIVE 중 선택; 개인정보 공유 기본비활성.
- 컬렉션: 카테고리, 획득/미획득, 조건·현재값·획득일. 미획득의 카탈로그 공개는 이번 Owner 요청의 설계 방향이며 과거 ‘빈 speculative 메뉴 미노출’과 구분: 승인된 실제Catalog+Backend 이후에만 노출. 아직 기능 메뉴 추가 없음.
- 메달/엠블럼, 브랜드#FFAC14 강조, 등급은 색뿐 아니라 텍스트/형태로 구분. 텍스트 대비·큰글자·스크린리더·reduce motion·44/48px 터치 검증. 학생에게 rank/성적예측 표시 금지.

## 단계·검증·승인

PHASE A 이번 설계 완료. B 시작/누적/연속+컬렉션 4~6개발일, C 일/월·대표·안내·목표 2~4일, D 논술 행동배지 2~3일. 추정치는 개발자1명 기준이며 디자인검토·Owner결정·실기기QA 대기는 별도. 성장배지는 근거계약 확정 전 일정 미정.

필수 tests: 23:50~00:20·pause·월/연도경계·윤년, 겹친두기기union, 중복UUID·동시job, 제외mock, offline역순, 계정전환, 삭제후자격재계산, ruleversion변경중복방지, 타인RPC차단, 소급날짜unknown, 대표취소, 계산실패에도세션보존, 1/30/1000시간 경계와 전체재계산대조. 운영 데이터 테스트 금지.

Owner 결정 필요: 후보25개/이름/등급, 일30분, 최초1회vs반복, 소급범위, 잘못된기록취소안내, 성장배지HOLD. Claude: 홈정보량·미획득표현·배지5등급·긴이름·접근성·알림피로. 운영 DB·backfill·출시는 각각 승인 전 금지.


## 2026-11-30 Owner 우선순위 상향 및 현황 재검증

고1·고2 장기학습·재방문을 위한 배지/통합알림 우선순위를 상향했다. 이번범위는조사·계획이며 지급/DB설치0. **과거실제학습기록소급인정, 중복지급방지, 획득이력·시점보존은이번Owner요구로확정**. 위25개이름/등급/30분·최초1회·테스트계정제외·정정회수방식은여전히후보이며새로확정하지않았다. 대표배지선택은11/25후보,9/23최신획득표시정책은provisional: 승인전임의대표편집UI추가금지.

|항목|확인 상태|
|---|---|
|실제행동/확인된성장분리·로그인/광고/합격예측배지금지|DESIGNED, 기존Owner확정|
|25개Catalog·조건·등급·미획득/진행률·비차단묶음안내|DESIGNED, 조건승인대기|
|배지디자인·Native UI명세|DESIGNED; 최종아트/Claude검수 NOT_IMPLEMENTED|
|서버Study완료원본·기존타이머/outbox·KST집계|IMPLEMENTED/TESTED/DEPLOYED/ACTIVE; 11/30 저장111세션44명 확인, 이번학생기기재현NT|
|배지용연속일/일별union cache·누적판정·dirty job|DESIGNED, NOT_IMPLEMENTED|
|badge Catalog/awards/events/progress/profile/jobs DB|설치차단설계초안만; 운영테이블0, NOT_IMPLEMENTED/NOT_DEPLOYED|
|지급·중복방지·소급·정정엔진|DESIGNED, NOT_IMPLEMENTED; 기존획득이력확인0|
|my_badges/대표선택/재계산RPC|운영0, NOT_IMPLEMENTED|
|MY배지함·홈최근획득·다음목표|DESIGNED, NOT_IMPLEMENTED|
|관리자배지조회·정정감사·알림연계|DESIGNED 수준, NOT_IMPLEMENTED|
|배지실제활성화|BLOCKED: Catalog조건승인+구현+DB/소급승인+QA필요|

앱 ContentTypeBadge, 미읽음숫자, D-Day자동일정표식, 첨삭상태chip은 Achievement 지급구현이아니다. 기존자료확보와실제지급을혼동하지않는다. 신규조건제안은위25개를재사용하고이번에새종류추가0.

이벤트기반 사용자/일자 dirty범위 집계·기존과거원본페이지backfill을재사용할계획. 출석성로그인/AI API/화면진입전체재계산/추가유료인프라 금지. 합성데이터로KST·overlap·늦은동기화·동시backfill·규칙version·삭제정정검증후Owner dry-run목록검토→별도지급승인. 정확히복원되지않는과거도달시각은null/소급표시, 지급시각을과거로날조하지않는다.

[알림오류·통합계획/출시판단](notification-loading-fix-20261111.md#2026-11-30-학생-활성화-재진단--read-only--개선-승인-대기). 기존PHASE B추정4~6개발일은정책확정이후추정이며출시약속아님.


### P0 재개 범위 확인 — 2026-11-30

Owner가배지/통합알림을신규기능최우선으로확정했다. 기존25개후보/공식Wiki/미구현표를그대로재사용하며새Catalog·지급·자산을만들지않음. reward/학습성취/공부시간/연속학습관련기존결정은실제행동기반과과거기록인정방향이고,30분threshold·반복지급·관리자테스트제외·정정회수방식은별도승인후보다. Claude최종배지아트·획득축하컴포넌트의구현/운영근거는확보되지않았으므로DESIGNED방향과IMPLEMENTED를구분한다. 관련과거소스검토로색/등급/빈카드규칙을재설계하지않는다.


## P0 개발 준비 — 2026-11-30, 신규 릴리스 전용

위25행은기존ID/명칭/조건/등급을그대로확장한표다. ID가생산DB에등록됐다는뜻이아니다. 실제활동/과거기록인정/중복방지/이력보존/로그인·광고·합격예측제외는확정, 각threshold·명칭·등급·연속일30분·최초1회/기간반복·테스트계정제외·정정회수UI는미확정이다. 이항목만Owner판단대상이며확정원칙을다시승인요청하지않는다.

### 기존 엔진 구조의 구체화 (설계, 지급 구현/운영 아님)

1. Source: 기존유효완료 Study 원본과 실제completed 첨삭만사용. 기기active/미동기화/게스트를임의계정에귀속하지않음. Study include_in_study_total=false 제외,기기겹침은interval union. 논술재첨삭은기존parent관계가확인된경우만R이며관계부재를추측하지않음.
2. Trigger/event adapter는학습저장성공후사용자+변경일자dirty 범위만합친다. 계산실패가Study 저장을rollback시키지않도록durable수집과계산분리. DB트랜잭션outbox를채택할경우짧은삽입만허용하며전체집계trigger금지. 구체adapter는기존저장RPC/원본경로확인후구현한다.
3. 사용자별job 잠금+일별 union projection→누적/달력월/연속일파생. 오프라인역순입력은변경일·연결된streak양옆구간재계산. 단순duration누산금지. source_revision/cutoff 비교후현재job만publish. UI는projection조회만,AI API0.
4. 최초1회후보시unique(user_id,badge_key,award_key=lifetime),rule_version은unique에넣지않아version업중복지급방지. 사용자advisory lock/행잠금순서고정,INSERT ON CONFLICT DO NOTHING. award와award_event·알림outbox는한트랜잭션;개인알림은award UUID로멱등. 기존consumer의type/target에는badge가없으므로별도승인Migration·신규APP target 허용이필요하며이번P0-B에몰래추가하지않는다.
5. 정의는version별불변,기존award의rule/evidence/achieved_at/awarded_at는보존. 임계변경으로기존지급자동회수금지. 원본정정/삭제후유효근거유무계산→별도정정사건기록. RETRACTED/복구정책은Owner판단까지자동실행하지않는다. 개인정보삭제는기존retention우선.
6. 재처리: source revision과같은실패job만재시도,지수backoff·상한·운영확인큐. 다른사용자진행차단금지. 재실행해도기존award/알림중복0. 실제배지재시도값은구현승인시확정(ACK운영8회정책을배지정책으로복사하지않음).
7. 소급dry-run: 안정user cursor+cutoff로배치,서버원본만읽고예상award/조건version/증거충족/도달시각확실성/기존award중복/제외사유를산출. 학생별상세는Owner권한영역,공식Wiki는집계만. 지급RPC/개인알림emit 호출0. 같은cutoff두번계산동일·일반실시간계산과합의검증후승인된commit 단계에만동일멱등키적용. 최신source_revision달라지면재평가.
8. 정확한최초도달시각을원본segment로입증가능하면achieved_at,불가능하면null+historical_qualification. awarded_at는실제지급시각. 과거기록을인정하되획득날짜를날조하지않는다.

보존7질문답변은문서앞기존절을유지한다. 검증행렬: KST자정/월말/윤년,두기기중복/중복UUID,오프라인역순,제외mock,원본삭제/정정,동시실시간+backfill,version상향,학생간격리,지급실패재처리,알림중복,소급시각unknown. 지금운영dry-run/지급은실행하지않았다.

### Claude 자료와 출시 경계

기존25Catalog표·본원천/진행률계약·홈/학습/MY 명세를사용한다. 필수검토상태:획득/미획득/계산대기/동기화대기/오류/소급인정/정정대기,진행률100%가서버획득확정을대신하지않음. 획득여러개는한번묶어서안내하고화면전환/타이머종료차단금지. 성장명칭·8시간/100일압박,긴텍스트·큰글자·스크린리더·reduce-motion 검토. 최종디자인자산/화면코드개발·Claude전송은이번단계수행하지않음.
APP88/기존89는보존. 통합센터/배지는별도신규릴리스이며버전/빌드번호미정. [P0-A/B 운영 패키지](notification-loading-fix-20261111.md#p0-ab-owner-적용-패키지--2026-11-30)와독립적이다.

### Claude UI/UX 설계 산출물 — 2026-11-30

위 25개 Catalog·조건·등급·원천·진행률 계약을 재사용하여 Claude가 배지 디자인 시스템과 화면 UI/UX를 설계했다. 등급=프레임 형태·분류=심볼 체계(색만 바꾸지 않음), 획득/미획득/진행/동기화대기/소급/정정/HOLD 상태, MY 컬렉션·상세·진행률·비차단 묶음 축하·홈 release-hold 카드, 접근성(색+형태+텍스트·44/48px·2×·스크린리더·reduce-motion)을 포함한다. 배지 정책·수치 조건·명칭·등급은 변경하지 않았고 운영 DB·지급·소급·배포·신규 Catalog는 0이다. [학생 활성화 UI/UX 명세](student-activation-ui-20261130.md) · [시각 레퍼런스 HTML](student-activation-ui-20261130/badge-design-system.html). DESIGNED / NOT_IMPLEMENTED, 최종 아트 자산 코드화·전송은 미수행.


## 2026-12-01 PHASE 1 구현 및 최신 디자인 결정

Owner는 Concept A Precision Neon 방향만 승인했고 기존 선형 아이콘안은 DESIGN_REJECTED다. 원형 메달·숫자 중심의 실제 Flutter BadgeView 후보와25개 검수판을 구현했다. Catalog ID/명칭/등급/조건은 위 표 그대로 유지. 배지 조건 미확정 항목을 자동 승인하지 않는다. 지급엔진/운영설치/소급지급은 아직 미실행. [실제 렌더·정책 판단 목록·검증](student-activation-ui-20261130.md#2026-12-01-precision-neon-phase-1-실제-구현). 개별 아트 승인과 방향 승인은 분리한다.


## 2026-12-01 PHASE 2 구현

**IMPLEMENTED / TESTED(격리) / POLICY_APPROVAL_PENDING / NOT_DEPLOYED / NOT_ACTIVE**. 소스 `8cf93f0`. 상단 초기 설계의 미구현 표시는 당시 이력이며 현재 구현은 이 절을 기준으로 한다. 기존 일곱 보존 질문의 답변을 재사용한다: 원본 Study/Essay 불변, 파생 daily/progress만 갱신, award 및 별도 무효화 사건 보존, 사용자 UUID 유지, 학습행동과 성적성장 구분, 본인 접근·탈퇴차단, 버전·cutoff·digest 재현.

### 실제 구현 및 정책 경계

- [검증한 후보 패키지](https://github.com/LC3808/legendstudy-app/tree/8cf93f0/supabase/candidates/study_badges_v1): `20261201130901_badge_engine_candidate.sql`은 별도 Owner 승인 후 설치할 SQL이며 이번 운영 실행0. 예전 `design.sql`은 실행 차단된 설계 이력이다.
- `badge_private`: Catalog25, 정책버전, 명시적 제외근거, source event, 사용자별 job, 일별 union 집계, progress, award/event, celebration, notification outbox. 일반 사용자·anon·service_role 직접 접근 차단/RLS. 공개 소비RPC는 본인 `my_badges()` 및 `badge_celebration_ack(uuid)` 두 개뿐. SECURITY DEFINER+빈 search_path+기존 account_private.allowed 재사용.
- Catalog ID·이름·등급 유지. essay_growth 지급 제외. 설치 시 enabled/notifications_enabled=false, 정책 approved=false. Flutter `BADGES_RELEASE_ENABLED=false`와 서버 enabled+APPROVED 이중 게이트. 설치만으로 지급·메뉴 노출·스케줄이 활성화되지 않음.
- KST·완료된 서버 active_segments(milliseconds)·기기간 중복 range union. 첫 사용자만 유효 과거 범위 집계, 다음 job은 변경 날짜만 재집계. 현재/과거 최장 연속·일/월 최대 달성 구분. 연속 중단으로 기존 award 회수하지 않음.
- 별도 attach-events 후보가 기존 source insert/update/delete를 짧은 dirty queue 쓰기로 연결. 계산 실패는 원본 학습 저장을 롤백하지 않고 서버로그/재처리 대상으로 남김. 사용자별 잠금·event/award unique·bounded retry(5회). `process_ready`는 bounded executor 함수이고 실제 신뢰된 실행자·스케줄은 미배포다.
- immutable 조건 정의는 신규 버전으로만 추가. v1 테스트 후보는 첫 유효1초·연속일30분·최초1회·정정후획득보존이다. **Owner의 최종 승인이 아니며 5분 권장값을 몰래 채택하지 않았다.** day_8 한계 돌파 유지. 반복 일/월 달성은 daily projection에서 계산 가능하나 별도 저장·노출은 정책 승인 전 미구현.
- 탈퇴 접근차단, 사용자 인자 없는 본인 조회, 알림·획득 소유자검사. 정확한 역사적 threshold crossing을 입증하지 못하면 achieved_at=null, 실제 등록시각 awarded_at 구분. 과거 지급시각을 날조하지 않음.
- 알림은 여러 획득을 celebration 1건으로 묶고 기존 user_notifications에 outbox/dedupe 연계. 알림 실패가 award를 중복 생성하지 않음. 기존 enum에는 badge_earned/badge가 없어 별도 원본 constraint hash guard가 있는 `notification-extension.sql`을 준비했다. 이번 미적용. 강제 push 없음.

### 격리 검증 및 dry-run

PostgreSQL17 로컬 일회용 fixture **41 시나리오 PASS**. [실행 결과·필수25개 매핑](https://github.com/LC3808/legendstudy-app/tree/8cf93f0/supabase/candidates/study_badges_v1/isolation-results.json), `run_isolation.py --port 55453`이 생성한 자체 DB만 삭제한다. 원본 fixture/B 소비계약+candidate를 설치해 정상획득·반복/동시event·다중획득·시간union·자정월경계·현재/최장연속·소급중복·명시QA제외·정정삭제·버전·무효화·retry·타인차단·HOLD·부모연결essay·실패취소제외·알림실패를 검증했다. 별도 원복/재적용 시 award hash 동일·gate OFF 검증. 운영 함수·데이터 보존을 실제 운영 적용 후 검증했다는 뜻이 아니다.

`dry_run`은 고정 cutoff/version+UUID keyset 최대100명씩 읽기 전용. `summarize_dry_run.py`로 예상사용자·배지/등급분포·기지급·시점미상·제외·미완료·비정상 source를 합산한다. 격리9사용자 표본: 신규예상2, 기존12, 시점미상1, malformed1. 이는 **실제 학생 수/운영 예상 지급량이 아니다**. 운영 dry-run NOT_TESTED, 운영 소급지급0.

### Owner 적용 후보 순서 및 원복

1. 정책/명칭/제외·정정·반복 저장 방식 확정. 원본과 UUID·권한·기존함수/공지 계약 baseline 보관.
2. `preflight.sql`로 source columns·기존RPC 정의/권한/constraint hashes·신규객체 부재 확인. 달라지면 중단.
3. 초기 Migration 설치(gate OFF) 후 `verify.sql`로Catalog25/RLS/ACL/소비계약확인. 명시승인 없이는 실행하지 않음.
4. 알림 enum 확장은 독립검토/별도 `notification-extension.sql`; 기존타입 유지. 승인된 version에만 정책 true 설정하고 production dry-run을 먼저 검수.
5. 신규 APP 코드 검수·출시 승인 및 APP89 기능 포함 대조. 그 후 별도 승인된 trusted executor/원천event attach/활성화. 기존 APP88/89는 알 수 없는 badge target을 안전하게 처리하지만 배지 UI는 없음.
6. 소급 지급은 고정 cutoff·작은 batch·사용자별 요약으로 별도 승인 후 수행. 실패 job/outbox를 점검하고 원인 해소 후 해당 event만 재처리. 일괄 강제 지급 금지.
7. 장애시 실행자/스케줄을 먼저 정지하고 `rollback.sql`로 gate OFF·원천trigger분리·private권한회수. award/history/알림행 삭제 없음, my_badges는 disabled 응답 유지.
8. `reapply.sql`은 보존schema에서 계약/Catalog확인 후 소비권한만 복원. 초기 CREATE Migration을 재실행하지 않는다. 정책·event·실행자·활성화는 독립 승인·검증한다. 알림enum 축소는 기존행을 깨뜨릴 수 있어 원복에서 삭제/축소하지 않음.

### 남은 범위와 비용

- 운영 설치/권한·실제 사용자계정·운영분포/EXPLAIN 부하·실제 전달·trusted executor 연결 NOT_TESTED. 정책·운영DB·소급·출시 승인 대기.
- Essay는 검증한 essay_exam_private.runs completed/result/동일시험·동일계정 parent만 연결. 다른 과거 논술 저장소 어댑터는 미연결이며 소급 전 대상범위 확정 필요.
- 날짜가 바뀌고 아직 job 갱신 전인 일/월/연속 progress는 null/갱신대기로 표시. 화면진입 때 source 전체 재계산하지 않는다. 실제 운영 executor 주기/latency는 미측정.
- AI/추가유료인프라/polling0. source_events 및 projection의 실제 성장량·보관기간/성능은 운영 dry-run 검수 항목. PITR HOLD 유지. 과도한 보관을 줄이는 정리 정책은 학생 원본을 삭제하는 작업으로 대체하지 않는다.


## 2026-12-02 정책 비교 및 운영 준비

구현 소스 `5aea2f3`, 운영 설치/지급/알림 생성/스케줄 변경0. 기존 보존7질문과 engine 구조를 재사용한다. 정책 승인을 자동 추정하지 않는다.

| 정책 | 권장안 | 현재 후보/차이 | 판단 상태 |
|---|---|---|---|
| P01 첫걸음 | 유효 완료5분 | v1 1초 유지, 변경 미적용 | 최소시간 승인 필요 |
| P02 연속일 | KST일 누적30분 | union30분 후보 동일 | 최종 조건 승인 필요 |
| P03 최초 획득 | 종류별 최초1회 | unique(user,badge), 이력 보존 | 최초/반복 최종 승인 필요 |
| P04 일간 반복 | 날짜·횟수 | daily projection 재사용 가능, 반복조회/노출 미구현 | 정책 승인 후 구현 |
| P05 월간 반복 | 월·횟수 | 월집계 가능, 반복조회/노출 미구현 | 정책 승인 후 구현 |
| P06 날짜 | KST | 동일 | 기존 확정 유지 |
| P07 중복시간 | 겹친 구간1회 | range union | 기존 확정 유지 |
| P08 과거 기록 | 유효과거 전체 인정 | source 기반 소급 및 cutoff dry-run | 원칙 확정, 실제 운영 지급 별도 승인 |
| P09 제외 | 명확한 증거 기반 | source ID/사유/승인참조 explicit exclusion | 최종 제외 기준 승인 필요 |
| P10 관리자 | 정상기록 제외하지 않음 | 관리자 일괄 제외 없음 | 권장안과 일치, 새 제외 미적용 |
| P11 정정/삭제 | 현재 통계 재계산 | dirty 날짜 재집계 구현, 운영 event/executor 미연결 | 실제 연결 별도 승인 |
| P12 정상획득 | 이력 보존 | 일반 정정으로 자동회수 안 함 | 보존 원칙 유지, 삭제 세부 승인 필요 |
| P13 부정획득 | 명시무효화·이력 | reason/event 및 멱등 계약 | 정책·실행 승인 필요 |
| P14 첫 논술 | 실제 첫 첨삭완료 | essay_exam_private.runs completed/result | 다른 논술 저장소 미연결 |
| P15 재첨삭 | 부모 결과 연결 | 동일사용자/시험 parent completed, 실패취소 제외 | 최종 대상 범위 확인 |
| P16 성장 | HOLD | 동일 | 기존 결정 유지 |
| P17 day_8 | 집중의 정점 | 한계 돌파 유지 | 명칭 승인 필요 |
| P18 Catalog | 나머지 ID/명칭/등급/수치 유지 | 25개 유지 | 임의 변경0, 개별 최종승인 별도 |

### 수정한 결함과 검증

bounded queue에서 account_blocked를 반환하고 pending으로 남기던 job은 앞순위 차단계정 때문에 다음 정상계정 처리를 막을 수 있었다. 해당 job을 failed/ACCOUNT_BLOCKED로 격리하고 attempts/source_events를 보존한다. 계정 복구 뒤 새로운 유효 event를 받아야 재처리하며 강제 지급·횟수 일괄 초기화 없음. 격리6검사로 기존 결함 재현→정상계정 진행→차단계정 지급0→이력 보존→복구 처리 확인. dry-run 사용자별 예상 획득 개수 분포를 추가하고 invalid 사용자를 허위0건 bucket에 넣지 않음(2검사 PASS). 기존41검사는 재사용, 전체 재실행 아님.

### Owner SQL 원문 및 순서

[SQL 원문 전체 7단위](https://github.com/LC3808/legendstudy-app/blob/5aea2f3/supabase/candidates/study_badges_v1/owner-package.sql) · [SHA256 manifest](https://github.com/LC3808/legendstudy-app/blob/5aea2f3/supabase/candidates/study_badges_v1/owner-package-manifest.json). 각 기존 SQL을 byte-for-byte 포함한다. **패키지 전체는 사고 방지를 위해 주석 처리되어 있으며 일괄 실행 파일이 아니다.** 승인된 단위의 BEGIN SOURCE/END SOURCE 사이 원문만 복사하고 바깥 주석은 제외한다. 설치와 원복을 연속 실행하지 않는다. 승인/활성화/스케줄 SQL은 포함하지 않았다.

| 순서 | 원문 | 정상/중단 조건 |
|---|---|---|
| 01 | preflight.sql | source/함수/ACL/constraint 기준 대조, 신규schema/RPC NULL. 충돌·기준불일치면 중단 |
| 02 | 20261201130901_badge_engine_candidate.sql | 별도 승인 초기설치, enabled=false/notifications=false/approved=false, 자동실행자 없음 |
| 03 | verify.sql | Catalog25/eligible24/HOLD1, RLS/권한, award0, OFF 확인. 불일치면 활성화 금지 |
| 04 | notification-extension.sql | 별도 승인. 기존 constraint hash 일치 후 additive enum만. 기존 APP88/89 계약 보존 |
| 05 | attach-events.sql | 별도 승인. 지급OFF에서 원천 queue 연결만; trusted 실행자/스케줄은 별도 |
| 06 비상 | rollback.sql | 실행자 먼저 정지→gate OFF·원천hook분리·권한회수. award/history/기존 알림 삭제 없음 |
| 07 재적용 | reapply.sql | 보존 정의/hash 확인 후 소비권한 복원, 여전히OFF. 초기 CREATE 재실행 금지 |

7원문 일치 및 패키지 전체가 격리PG17에서 inert 주석인 점 확인. 현재 운영 상태 preflight는 **미실행**이며 적용 시 재확인해야 한다. 수정 후보를 운영 적용 완료로 보고하지 않는다.

### 실행자 및 소급 dry-run 준비

`process_ready(20)`과 outbox 처리 함수는 구현돼 있으나 신뢰된 실행자/스케줄은 운영 미연결이다. 기존 무료 DB cron을 활용할 수 있는지 실제 확장·역할을 먼저 확인하고 별도 승인된 최소권한 실행자에만 연결한다. 삭제 ACK Worker와 혼합하거나 service_role에 private 전체권한을 주지 않는다. 설치, source hook, 실행자, 정책승인, 지급enabled, 알림enabled, APPrelease gate를 분리한다. 실제 운영 활성화 원문은 승인된 정책/실행자 계약이 정해진 뒤 확정해야 하므로 현재 실행 준비는 PARTIAL이다.

운영 dry-run 제안: 대상/제외근거·version·cutoff 고정→UUID keyset **최초5명** 읽기검수→실행시간/읽은행수/tempfile/timeout 관측→예산 안에서만 확대(함수상 최대100명이 곧 저부하 증거는 아님). 전체 대상수, 배지·등급별 예상량, 사용자별 분포, 기지급중복, invalid/exclusion, 시점미상, 논술 범위를 집계한다. 실행자는 statement_timeout을 설정하고 느린 사용자/오류를 분리하며 원본/award를 변경하지 않는다. 운영 표본·실행시간·비용은 NOT_TESTED다.

essay_exam_private.runs 외 레거시 논술 저장소는 완료/소유자/parent·중복정합 계약을 아직 연결하지 않았다. 이 범위를 전체 논술 소급완료로 표시하지 않는다. 과거 threshold crossing의 정확한 시점은 입증되지 않으면 achieved_at=NULL; 이번 실행시각을 과거 획득일로 만들지 않는다. AI/API·추가유료인프라·PITR·화면진입 전체 재계산·polling 추가0.


### 2026-12-02 누적 단계 재검증

기존 엔진/정책 수정 없이 isolation_test.py B42–46 추가. 전체46 PASS: 100h 하위누적단계 전부획득·progress일치·반복소급중복0·정정시이력보존·명시무효화대상격리. 정상Flutter fixture14/24와정정예외분리. [최종 UX 근거](student-activation-ui-20261130.md#2026-12-02-최종-디자인-ux-개선). 운영검증/정책승인으로 확대하지 않는다.


### 2026-12-02 운영 계약 및 전체 출시검증

운영read-only: badge schema/RPC/cron미설치,원천컬럼/알림enumhash후보일치,개인알림RLS/ACL보존. 후보7SQL원문재검증변경0. 전체격리46+queue6PASS. 최종정책승인/실행자/운영dry-run미완료. [정확한순서·5명/전체계획·차단사항](student-activation-ui-20261130.md#2026-12-02-전체-출시-준비-검증).

## 2026-12-02 대학 컬렉션 확장 계약과 계정 매핑 수정

최신 Owner 결정으로 대학 컬렉션은 이번 신규릴리스 범위에 포함된다. **별도 중복 지급 엔진 금지 / 정책 승인 후보 / 운영 OFF**. [Native후보·16대학·렌더](student-activation-ui-20261130.md#2026-12-02-v3-및-university-collection-동시-출시-후보). 구현 소스 a87a8bc.

### 운영 원천 읽기 및 실제 결함 수정

12/2 read-only FK/column/집계 확인: `essay_exam_private.runs.account_id → credit_accounts.id`, 학생은 `credit_accounts.user_id`다. 기존 미배포 badge 후보는 account_id를 auth UID로 비교/queue했고, fixture도 잘못 auth.users FK를 사용했다. 운영 completed60건 모두 두 ID가 달랐다. 단순 잠재 위험이 아니라 **기존 소급 판정 누락/이벤트 큐 실패 결함**이므로 미배포 후보의 metrics JOIN·essay_event owner resolve를 수정했다. 삭제된credit소유자 NULL은 지급 대상에서 제외한다. Credit 원장/계정/원본run은 UPDATE하지 않았다.

fixture를 실제 FK형태로 수정하고 서로 다른 account/user ID로 B21–23·B47–51 검사. 전체 B01–51 PASS, queue R01–06 PASS. 원복·기록보존재적용 기존B27 포함 PASS. 원본7SQL packet/hash 재생성 PASS. [검토용 패키지](https://github.com/LC3808/legendstudy-app/blob/a87a8bc/supabase/candidates/study_badges_v1/owner-package.sql)는 여전히 실행배치가 아닌 원문별 복사 패키지이며 운영적용 승인 아님. preflight에credit_accounts컬럼 확인 추가.

| 원천 | 소유자·대학 연결 | 확인 결과 | 추가 자격 검증 |
|---|---|---|---|
| 현재 Essay 세션 | runs.account_id→credit_accounts.user_id, runs.exam_id→essay_exams.university_id | 완료60/실패10/예약2; 완료60은 사용자·시각·result 존재 | 명시QA 제외·유효결과·중복 계보·계정 허용 |
| 현재 Math 세션 | math_private.session_runs.student_id, exam_id→essay_exams | 완료2/예약1; 완료2 시각·ID 존재 | member/evaluation 최신 generation 전부COMPLETED·무효화/환불 정책 정합성 |
| public legacy Essay | evaluations→practice_sessions.user_id, question→essay_exams | 연결 집계0행 | 실제 별도 저장소 확인 시 원천 UUID/사용자/완료 근거 필요 |
| 별도 과거 저장소 | 아직 검증하지 않은 저장소의 이름/이메일 추측 연결 금지 | NOT_TESTED | 식별·완료·대학·중복 계보 근거 확보 후 명시 adapter |

**62완료 원천행 ≠62배지 또는62학생**. 실제 대학별·학생별 예상 지급수 dry-run은 미수행. [개인정보 없는 읽기 SQL](https://github.com/LC3808/legendstudy-app/blob/a87a8bc/supabase/candidates/study_badges_v1/university-source-audit.sql)과 운영 집계 증거를 구분한다. 원문답안/토큰/개인식별자 추출·Provider 호출0.

### 기존 보존7질문 확장 답변

1. 원본 completed Study/Essay/Math는 사실, 대학배지는 파생성취다. 원본 변경 없음.
2. auth UUID + 기존 대학UUID + canonical run/evaluationID + 정책버전으로 재현; source별 provenance 보존.
3. progress만 projection 갱신, award/명시무효화/재처리 사건 append-only. UUID·획득시각 덮어쓰기 금지.
4. Credit계정과학생ID는 검증된 FK JOIN만. WEB/APP 동일학생·대학을 같은키로 통합.
5. 대학배지는 활동 성취이며 입시결과/합격/서열/공식인증과 무관.
6. auth.uid 본인조회·계정탈퇴차단·private테이블권한 유지, 클라이언트직접지급 금지.
7. 두컬렉션 분모 독립, 원천기록수와획득수 구분, 최초시각불명은NULL표시; 발급일로 대체 금지.

### 구현할 서버 확장 범위

현재 상태: Native파서/화면/혼합축하 IMPLEMENTED·TESTED, **대학 규칙 실행·서버 payload·Math/legacy 소급 adapter NOT_IMPLEMENTED**. 기존 학습 엔진 설치 SQL을 대학 엔진 완성 SQL로 제출하지 않는다.

- `badge_private` 내부에 대학 UUID↔`university:<uuid>` 매핑 및 공개/정책/자산승인 gate(기본OFF)를 추가하는 후보. 기존25 Catalog ID·버전·조건은 변경하지 않는다. 실제 서비스 검증+정책/자산승인이 있어야 eligible; 등록만 된42개 전부를 자동생성하지 않는다.
- 기존 jobs/source_events/process_one/awards/award_events 재사용. 대학별최초1회 unique(user,badge_key), 동일 user job lock, 정규화된 소스이벤트키로 WEB·APP·legacy중복 방지. 정책version은불변 신규행; 완료 source adapter는 기존sharedhistory 계약에서 복원하되 불명자료제외.
- 대학 rule은 completed이며 결과 유효·실제사용자·대학UUID확인된 첫 기록 후보. 무료/유료 동일, 결제·제출만으로지급0, 실패/취소제외. 소급 제외기록은 기존 exclusions에근거·승인참조로분리. 최종정책승인전 실제 적용0.
- 기존 my_badges의 학습 items는 기존25형태 유지, 대학은 선택적 `university_collection:{version,enabled,policy_status,items}`. 기존클라이언트가 모르는대학키를 학습items에 넣지 않는다. Native가 추가필드부재를 disabled로처리. 지급이력(state/award_id/achieved_at/completed_count) 검증, revoked미집계.
- 동일job에서신규학습+대학keys묶어 기존celebrations/outbox로1건, 기존UUID ACK 재사용. 기존BadgeController가두종류keys를보존; 학생알림본문복제·새ACK RPC불필요.
- 완료hook은기존처럼queue enqueue만; 예외는기록하고원천첨삭완료transaction을롤백하지 않는다. 실패job은기존bounded retry/operator절차. 화면진입전체역사재계산/polling/AI/추가유료인프라 없음.
- Migration은 대학mapping/원천adapter/processor/소비함수의별도diff로 Owner검토. 설치즉시OFF, RLS/private권한유지,신규RPC기본불필요. 원복은gateOFF+신규hook분리+소비계약복원, awards/이력/mapping삭제없음. **이 대학 확장 Migration·격리적용/원복은 아직 미완료**.

### 소급 dry-run 계획 및 승인

기존학습5명 계획을 유지하고 대학용을 별도 결과셋으로 준비한다. 정책버전·cutoff·source digest·canonical사용자/대학·최초달성시각/unknown·제외근거·기존award와차집합을 반환한다. 페이지단위학생batch로 전체계산하며 화면요청과 분리한다. 한 학생여러완료/동일대학WEBAPP/다른대학/실패·취소/명시QA/계정삭제/기록정정/동시live+backfill/이전정책획득/소급알림묶음이 필수검증이다. 운영학생별dry-run과실제지급은 각각별도승인.

최종승인필요: 대학첫유효완료정의·소급범위·무효화/환불시획득보존세부·자산권리/디자인·운영Migration/실행자/지급·버전/빌드/스토어. 대학서열등급은추가하지않는다. 이번 단계 운영DB/지급/활성화/ACK/배포/APP89변경0.


## 2026-12-06 APP90 실행자 및 운영 준비

**IMPLEMENTED / TESTED_ISOLATED / 운영 APPROVAL_PENDING**. 학습 Catalog **25개·획득 가능24개**, `essay_growth` HOLD와 기존 ID·등급·획득 이력을 보존한다. 후속 Owner 결정에 따라 **대학 심볼·University Evolution은 HOLD, 이번 학생용 출시 UI에서 제외**한다. 위 12/2 동시 출시·대학 확장 내용은 당시 이력이며 현재 승인으로 사용하지 않는다. 후보 디자인 자료는 삭제하지 않았다.

### H 실행기 — G 엔진 재사용, 설치 OFF

기존 G 엔진의 `process_ready`·`deliver_notifications`를 호출하는 [H 후보 패키지](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/study_badge_executor_20261206/package.json)를 구현했다. G의 7개 SQL 및 정책은 변경하지 않았다. NOLOGIN `legend_badge_executor`에는 private 무인자 `executor_tick()` 호출만 허용하고 원천·획득 테이블 및 직접 지급 함수 권한을 부여하지 않는다. 설치 직후 H gate=false와 cron inactive이며, 이미 승인된 G 정책·활성화와 별도 Owner 승인 참조가 없으면 H 활성화가 차단된다.

| 실행 단계 | 기존 파일/새 H 파일 | 보호 조건 |
|---|---|---|
| G | 위 7단위 패키지 재사용 | 설치 OFF, 최종 정책·source hook·알림 enum 승인 분리 |
| H 사전·설치 | `00_preflight.sql` → `01_install_off.sql` → `02_verify.sql` | 기존 pg_cron·G 계약 확인, role/job/object 충돌 시 중단, OFF 유지 |
| 읽기 검수 | `06_dry_run_five.sql` → `07_dry_run_page.sql` | 최초5명, 전체는 고정 cutoff/version·UUID cursor로20명씩; 실제 지급 아님 |
| 별도 활성화 | `03_enable_after_approval.sql` | G의 최종 승인 정책과 활성화가 선행되어야 함. 정책을 자동 확정하지 않음 |
| 중지·원복 | `04_disable_preserve.sql` | bounded tick 종료 대기→cron OFF→역할 EXECUTE 회수. source/award/history/outbox 보존 |
| 보존 재적용 | `05_reapply_off.sql` | 초기 CREATE 반복 없이 권한만 복원, 계속 OFF |
| 운영 수동 점검 | `08_monitor_readonly.sql` | 실패·소진 queue/cron 로그 확인; 일괄 시도횟수 초기화·강제 지급 없음 |

H 중지 후 필요한 경우에만 G 원복을 수행한다. 삭제 알림 ACK Worker와 연결하지 않는다. 후보 주기는 **2분, 사용자10명·알림10건, statement timeout45초**이며 전역 advisory lock으로 겹친 실행을 건너뛴다. 빈 작업은 H 실행 이력 행을 생성하지 않는다. 최대720회의 내부 cron 조회/일이 추가될 수 있으며 pg_cron 자체 실행 로그는 남는다. 실제 운영 부하·로그 보관 및 주기 승인은 미완료이고, 비용 절감 완료로 판정하지 않는다. REST polling·AI·추가 유료 인프라는 추가하지 않았다.

### 이번 소스의 실제 검증

- **G 전체 B01–B51 51 PASS**, 이번 12/6에 다시 실행. [격리 결과](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/study_badges_v1/isolation-results.json). 과거 결과를 복사한 수치가 아니다.
- G queue starvation 회귀 **6 PASS**. 기존7원문 packet/manifest **7개 일치**.
- H **26개 고유 시나리오 PASS**. 공통25개를 실제 pg_cron libpq 및 background-worker 양쪽에서 실행하고, 읽기 점검 SQL1개를 background 모드에서 추가 확인했다. **51개 독립 테스트로 합산하지 않는다.** [libpq25](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/study_badge_executor_20261206/isolation-results-off.json) · [background26](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/supabase/candidates/study_badge_executor_20261206/isolation-results-on.json).
- H 검증: OFF·권한 차단·동시 tick·10명 배치·중복 지급 방지·원천 오류 격리·알림 실패 후 재시도·비파괴 원복·기록 보존 재적용. 실제 cron에서 발견한 명시적 BEGIN/서브트랜잭션 충돌을 제거하고 재검증했다. 임시 PG17 외 운영 실행은 없다.
- Flutter 배지 진입·통합 알림·배지 알림 이동·대학 컬렉션 숨김 관련 **4파일38 PASS**. 이 수치를 전체 Flutter 또는 실기기 결과로 확대하지 않는다.

### 승인과 미완료 범위

[P01–P18 기존 비교](#2026-12-02-정책-비교-및-운영-준비)를 재사용한다. 확정된 KST(P06), 구간 union(P07), 유효 과거 기록 인정 원칙(P08), 관리자 일괄 제외 금지(P10), `essay_growth` HOLD(P16)는 다시 결정하지 않는다. 실제 승인 대상은 다음으로 한정한다.

| 대상 | 보존한 현재 후보 | 남은 Owner 결정/구현 경계 |
|---|---|---|
| P01·P02 | 첫 유효 완료1초, 연속일30분 후보 | 첫걸음5분 변경 여부 및 최종 유효시간 |
| P03–P05 | 배지 종류별 평생 최초1회 | 일간·월간 반복 표시를 선택하면 해당 조회/UI는 별도 구현 필요 |
| P09·P12·P13 | 근거 기반 제외, 일반 정정 시 획득 이력 보존 | 테스트 기록 증거·명시 무효화·삭제 세부 정책 |
| P14·P15 | `essay_exam_private.runs` 완료/result·동일사용자/시험 parent | 다른 Math/legacy 저장소 소급 adapter는 연결 완료가 아님 |
| P17·P18 | `day_8` 한계 돌파와 기존 Catalog 유지 | 명칭을 바꿀 경우 승인 및 학습 배지 최종 아트 승인 |
| 운영 | G/H 후보 OFF | 최종 정책 버전·설치·주기·활성화·실제 소급 지급을 각각 승인 |

전체 dry-run은 읽기 전용 페이지로 수행하며 늦은 원천 정정 때문에 페이지 간 동일 snapshot을 보장하지 않는다. cutoff/version/source digest를 고정·비교하고 변화한 원천은 실제 지급 전에 재검수한다. 정확한 과거 누적 threshold 도달 시각을 입증하지 못하면 `achieved_at=NULL`을 유지한다. 실행 시각을 과거 달성일로 만들지 않는다.

12/6 18:31–18:34 KST 운영 SELECT에서 **badge schema·소비 RPC·실행자는 미설치**, 기존 pg_cron1.6.4 존재를 확인했다. 운영 5명/전체 dry-run·지급·활성화는 **NOT_TESTED**. 무료 첨삭권은 별도 I 패키지로 실제3/후보안내2 불일치가 남아 있으며 배지 정책 변경으로 해결하지 않는다. [출시 영수증·A–J 의존성](https://github.com/LC3808/legendstudy-app/blob/c8987580ef1a7e6af47b416aecfec985a8d2b405/data/mock_expansion/app90_release_20261206/release_readiness.json). 운영 DB 변경·배지 지급·삭제 ACK 전환·배포·APP89 산출물 변경0.

## 2026-12-07 — 최종 검수 A/B 및 운영 승인 패키지 C

**제출 준비 DONE / 운영 설치·지급 미실행.** 무료2 CLOSED를 재개하지 않는다. 기존 V2 Native BadgeView/Catalog 그대로 활성24개의 획득/미획득을 나란히 실제 Flutter로 렌더했다. [24개 양상태 검수판](assets/student-activation-20261130/active24-states-20261207.png) · [실제 컬렉션](assets/student-activation-20261130/collection-final-20261207.png). 합성 검수이며 운영획득이나 기기 캡처가 아니다. 렌더 test1 PASS, 변경 테스트 파일 Analyze PASS. 디자인/ID/지급조건 변경0. Catalog25·essay_growth HOLD 유지.

### B. Owner 미확정 항목만

| 정책 ID | 현재 구현 기준 | 권장 최종 기준 | 근거 | 승인 이후 변경 범위 |
|---|---|---|---|---|
| P01 | 첫 유효 완료1초 | 첫 공부 완료5분 | 실수로 시작·종료한 기록과 성취 구분; 기존 권장안 재사용 | 정책버전의 최소시간·상세문구·경계테스트, 소급 예상건수 재계산 |
| P02 | KST일 union30분 연속일 | 현재30분 유지 | 단순 로그인 대신 실제학습; 기존 계산 재사용 | 정책 승인값 고정, 엔진 재개발 없음 |
| P03–P05 | 종류별 평생 최초1회 | 현재 최초1회 유지, 반복 지급/횟수 UI 출시 제외 | 중복방지·기존 이력 유지, 신규 기능 금지 | 승인 기록만; 반복 설계 미실행 |
| P09 | source ID별 근거 기반 exclusion | 명시적으로 확인한 QA/무효 기록만 제외 | 관리자라는 이유만으로 정상 학습 제외 금지 | 근거·Owner 참조가 있는 제외목록만 입력, 원천삭제 없음 |
| P12–P13 | 일반 정정은 획득 보존, 명시 무효화는 감사이력 | 현행 유지; 오류·부정은 사유 확인 후 개별 무효화 | 과거 정상성취 보존·일괄회수 방지 | 운영 절차 승인, 무효화/재처리 실제 실행 별도 |
| P14–P15 | essay_exam_private.runs completed/result 및 동일사용자·시험 parent | 검증된 현재 소스만 첫첨삭·재첨삭 인정; 미연결 Math/legacy 소급은 보류 | 출처 불명 완료를 지급 사실로 만들지 않음 | 소스 범위 확정, 기존 adapter 유지·미연결 범위 명시 |
| P17–P18 | day_8 ‘한계 돌파’, 기존 Catalog25/등급/명칭 | 현재 명칭·등급 및 제출한24 아트 유지 | 추가 디자인/명칭 탐색 없이 출시 완성 | Owner 최종 확인 기록만 |

P06 KST/P07 겹친시간 union/P08 유효 과거기록 인정/P10 관리자 일괄제외 금지/P16 HOLD는 이미 확정되어 재승인 대상 아님. P11 dirty 집계는 기존 구현·운영 hook 연결 검증 대상이며 신규 정책결정 아님.

### C. 현재 상태와 정확한 승인 단위

2026-12-07 22:26 KST SELECT: badge schema/my_badges/celebration ACK/executor **모두 미설치**. 설치·활성화·지급0. 학습 원천 **47명·124건**은 참고 집계이며 지급 대상/건수가 아니다. 엔진 dry_run 함수가 존재하지 않아 기존5명·전체 dry-run SQL을 실행할 수 없다. 무단 설치나 별도 계산엔진으로 우회하지 않았다. **예상 지급건수 NOT_COMPUTED**(0건 아님). 미확정 P01·제외범위·논술소스에 따라 결과가 달라진다.

승인/실행 순서(기존 파일 원문 재사용):
1. **정책·아트 선택**: 위 표 확정. P01 변경이면 policy version/문구/경계검증 후 적용 SQL diff 확인. 아직 정책값을 임의 변경하지 않음.
2. **설치 OFF 승인**: G preflight → `20261201130901_badge_engine_candidate.sql` → verify. [7단위 원문](https://github.com/LC3808/legendstudy-app/blob/62ed171a/supabase/candidates/study_badges_v1/owner-package.sql)은 주석 묶음으로 일괄실행 금지. notifications/awards/approved OFF 확인.
3. **읽기 dry-run**: [5명](https://github.com/LC3808/legendstudy-app/blob/62ed171a/supabase/candidates/study_badge_executor_20261206/06_dry_run_five.sql) → 고정 cutoff/정책version/UUID cursor [전체20명 페이지](https://github.com/LC3808/legendstudy-app/blob/62ed171a/supabase/candidates/study_badge_executor_20261206/07_dry_run_page.sql). 최초5명은 bounded 첫 eligible IDs이며 대표성은 별도 확인. 실제 지급 없음. 학생별 원자료는 비공개, 합계/배지별 건수만 Wiki. 원천변경 digest가 다르면 지급전 재검수.
4. **알림·event·실행기 OFF 설치 승인**: G notification-extension → attach-events → H00/01/02. 현재 개인알림 enum에 badge_earned/target badge가 없어 연결 전 추가 필요. 공지복제/기존 알림 재설치 없음.
5. **dry-run 승인 후 live 활성화 승인**: 최종 G policy approved/control.enabled 및 알림 gate 승인 참조 확정 → H [03 활성화](https://github.com/LC3808/legendstudy-app/blob/62ed171a/supabase/candidates/study_badge_executor_20261206/03_enable_after_approval.sql). H는 G승인/활성 없으면 차단. 기존G활성화 실행문은 정책선택 후 확정할 부분이며 이번에 미확정 값을 담은 실행가능 SQL로 위장하지 않음.
6. **과거 소급 실제 지급**은 별도 승인된 대상/건수/cutoff로 큐에 넣는다. 신규live와 backfill을 구분하고 최초달성시각 불명은NULL, 실행시각으로 조작 금지.

부하: 기존 후보2분cron, tick당 사용자10명/알림10건,45초 timeout·전역잠금. 최대720회 tick/일, 빈 작업의 앱 이력행 생성0(기존cron로그는 발생). 원천124건이라는 수치만으로 전체사용자/논술 부하나 비용을 단정하지 않음. 최초5명 dry-run 시간·행수를 측정 후 전체페이지 진행. AI/추가유료인프라 없음.

비파괴 원복: H [04_disable_preserve](https://github.com/LC3808/legendstudy-app/blob/62ed171a/supabase/candidates/study_badge_executor_20261206/04_disable_preserve.sql)로실행중지→tick종료확인→G [rollback](https://github.com/LC3808/legendstudy-app/blob/62ed171a/supabase/candidates/study_badges_v1/rollback.sql) OFF/hook분리. award/history/outbox/학습원본보존. 재적용은 H05+G reapply OFF로복구, CREATE초기설치 반복금지. 기존G51/H26/회귀 근거를 재사용하며 이번실행으로 재시험했다고 보고하지 않는다.


### 2026-12-07 출시 준비 — 최종 승인 단위 통합

Owner가 LAB UI를 CLOSED로 확정했다(구현 f08517a8/공식5818d218). 배지 UI/정책을 새로 설계하지 않고 위 활성24개 실제 Flutter 검수판과 P01–P18 비교를 최종 제출한다. 이번 재확인은 G 원문7개+H 실행기9개 **16/16 manifest SHA 일치**이며 격리 테스트를 새로 실행했다는 뜻이 아니다. 기존G51/H26 근거를 유지한다.

Owner 결정은 다음 세 단위로 구분한다.

1. **정책·아트**: 위 미확정 표의 권장안(첫걸음5분/P02 일30분/평생최초1회/증거기반QA제외/정상획득보존·개별무효화/검증된Essay소스/현재24아트·명칭)을 승인하거나 변경할 항목만 지정. 첫걸음5분을 승인하면 현재1초 구현의 policy·표시·경계테스트를 먼저 반영한 뒤 설치한다. 현재값을 이미5분이라고 보고하지 않는다.
2. **배지 운영 준비 설치**: G 설치·알림확장·event hook 및 H 실행기를 OFF로 설치하고,5명/전체페이지 dry-run을 수행하는 범위. 실제지급·알림생성·live cron 활성·과거소급지급은 포함하지 않는다. 설치 직전 DB 정의/권한/이름 충돌 확인 후 적용, H02/Gverify로 OFF 확인. dry-run은 고정cutoff·정책version·원천digest와 함께 집계한다. 첫5 eligible IDs가 대표성 있는지 별도 확인한다.
3. **실제지급 활성**: dry-run의 대상/배지별수/학생별수/경과시간 및 제외근거를 본 뒤 별도 승인. live와 과거backfill을 분리한다. 현재 예상건수 NOT_COMPUTED. 신규배지획득·축하·홈/MY·알림·확인ACK·중복방지는 활성후 실계정 검수 대상이다.

통합센터의 기존공지·개인알림 조회와 배지 생성/축하ACK를 구분한다. 일반 개인알림 읽음이 배지축하ACK를 대신하지 않으며, 반대도 동일하다. 알림실패가 award를 취소하지 않는 기존outbox 계약을 재사용한다. 운영 badge enum/engine/ACK 미설치(최근확인12/7 22:26)이므로 실제 배지알림 연동은 NOT_TESTED. 이번 운영쓰기·배지지급0.

실행 순서·원복은 위 C의 기존 정확한 파일을 사용한다. 설치OFF 승인만으로03_enable_after_approval 또는 과거 소급을 실행하지 않는다. 삭제ACK 운영전환은 별도 [D 패키지](notification-loading-fix-20261111.md#2026-12-07--통합센터-확인-및-삭제-ack-승인-패키지-d)이며 배지 승인과 합쳐 해석하지 않는다.


## 2026-12-08 — Owner 정책 확정 및 운영 OFF 설치

2026-12-07 Owner는 P01 5분, P02 KST 일30분, P03 평생최초1회, P04/P05 반복 달성 날짜·월·횟수 기록, P06–P11 기존 원칙, P12 정당한 획득 보존/P13 명시적 무효화 감사, P14/P15 검증된 Essay 완료·재첨삭, P16 essay_growth HOLD, P17 명칭/P18 디자인체계를 확정했다. P18 실제 Flutter 최종 아트 확인은 별도이며 신규 디자인을 만들지 않는다. 앞선 미승인 표는 이 결정으로 대체한다.

G 정책v1은 운영 최초 설치 전 first_session_ms=300000·approved=true로 반영했다. 지급 control은 enabled=false/notifications_enabled=false/policy_version=NULL. dry-run 정책 승인과 지급 활성화를 구분한다. Catalog ID25/활성24/HOLD1 유지. APP 상세 5분 안내와 Catalog 문구 일치. 초기 Wiki 문구 정합성 실패를 수정한 뒤 변경범위 Flutter50 PASS, Analyze PASS. 전체 앱/실기기 재검증으로 확대하지 않는다. G 기존51+5분경계4+제외계정매핑1=56 PASS, H26 PASS.

**P04/P05 GAP:** daily는 현재 원천에서 재산출하는 projection이고 awards는 평생최초만 보존한다. 반복 달성 날짜·월·누적 횟수를 감사 가능한 이력으로 보존하는 계약은 없다. 최소 후속 변경은 private period-achievement `(user_id,badge_key,period_kind,period_start)` 유일키, 정책버전·근거·최초판정시각 및 정정 감사, 해당 이력에서 횟수 집계이다. awards/celebration/outbox 재발급 없이 기존 엔진에 연결한다. 이번에는 사용자 지시대로 범위만 보고하며 해당 이력/새UI를 임의 설치하지 않았다. 실제 활성화 전 보완 범위를 확정해야 한다.

운영 설치: G 2026-12-07 23:55:27 KST, H 설치 후 2026-12-08 00:00:58 KST 검증. H job3 `*/2 * * * *` **active=false**, executor/control 모두OFF. G알림 타입 확장·소스 이벤트 연결 포함, 실제 awards/outbox0. H 처음 설치는 cron 명시 username에 요구되는 superuser 제한으로 전체ROLLBACK; 현재 사용자 선택 NULL로 최소 수정하고 H26 격리PASS 후 재적용. 역할 확대 없음. NOLOGIN executor는 tick만 허용, 직접grant/award INSERT 불가. RLS 미설정0, 공개 badge RPC authenticated만 허용, anon/service_role 불가.

보존7항: 원본 발생시각 유지, 원천학습/첨삭 사실 무수정, policyversion·파생집계 분리, user/account 연결 유지, 성취를 점수/합격 예측으로 전환하지 않음, 기존권한/보존정책 유지, 획득시각 불명확은NULL로 표시한다. dry-run 제외 집계는 Essay account_id와 authuser를 혼동하지 않도록 기존 credit_accounts 매핑을 사용한다.

적용 전후 기존public/account_private 함수322·RLS122 동일, study131행·credits1076행·공지0행 digest 동일. 변경된 기존 constraint는 승인된 user_notifications_type/target_type 두 개뿐이다. 소급 지급·live·알림 활성화0. H04 disable→G rollback은 원본/획득이력을 삭제하지 않으며 재적용도OFF다. 실제 운영 원복은 실행하지 않았고 격리 원복·재적용을 검증했다.

### 운영 dry-run 결과 — 지급 아님

고정 cutoff `2026-12-07T14:57:46.010001Z`, 정책1. 첫5명 미달성0개; 이어 전체1,106명, 20명씩56개 데이터페이지+종료확인1페이지. 근거별 대표5명(연속4일/논술완료/누적56,973초/첫공부787초/미달성)을 실제 전체결과에서 재선정하여 metrics와 비교했다. 오류·SOURCE_INVALID0. 실제 지급0.

| 항목 | 결과 |
|---|---:|
| 예상 획득 사용자 | 30 / 1,106 |
| 예상 지급 | 82 |
| 학습 / 논술 | 65 / 17 |
| Bronze / Silver / Gold / Platinum / Legend | 60 / 14 / 5 / 3 / 0 |
| 정확한 과거 획득시점 미복원 | 47(NULL 유지) |
| 기존 지급/중복 제안 | 0 / 0 |
| 명시적 제외 / 미완료 / 역전·24h초과 원천 | 0 / 0 / 0 |
| 실제 알림 | 0 |

배지별: start_first18, start_hour12, total_10 4, streak_3 2, day_1 11, day_3 10, day_5 5, day_8 3, essay_first13, essay_revision4; 나머지0. 사용자별0개1,076명/1개14명/2개4명/3개2명/4개4명/5개2명/7개4명. 단계별 하위 목표 누락0. 학습131건 중 합산OFF10건은 기존 명시적 플래그에 따라 제외하고 포함121건의 유효구간을 사용했다. 이 플래그만으로 QA라고 단정하지 않는다. 별도 명시적 QA 제외 evidence가 아직 등록되지 않아 임의 계정명으로 제외하지 않았다. 이82개는 현재 유효 원천 기준 예상이며 실제 지급 전 QA 근거와 원천 변경을 재확인한다.

성공 페이지 CLI 경과 합202.34초, 최대4.28초(네트워크·인증 포함, DB CPU시간 아님), 동시실행1·페이지30초 timeout. 중간CLI대기1회는 DB실행중 쿼리0 확인 후 중단하고 완료cursor부터 재개; 중복페이지0. DB CPU/메모리 실측 NOT_TESTED. 소스별 고정cutoff 및 digest를 보존하되 여러페이지는 동일 snapshot이 아니므로 실제 지급 직전 재평가한다.

활성화 승인은 아직 요청 가능한 최종 완료 상태가 아니다: P04/P05 최소 이력보완과 QA 근거 확인을 먼저 닫고, 소급 지급은 사용자별 묶음 축하 최대30건 또는 무알림 방식 중 확정된 방식으로 별도 승인한다. 82건의 개별 팝업/알림을 임의 발송하지 않는다. 설치·dry-run과 지급·활성화를 구분한다.

구현 및 적용 SQL 근거: [9690b527](https://github.com/LC3808/legendstudy-app/commit/9690b527). 운영 설치는 검증된 후보 원문을 CLI `db query`로 실행한 실제 결과이며, 파일 존재나 Git만으로 설치를 판정하지 않았다.

대표5명 EXPLAIN ANALYZE(read-only) 추가측정: DB실행16.21ms, shared hit2058/read0/write0/temp0. CPU/메모리 전체시계열 측정은 아니며 전체1,106명처리시간으로외삽하지않는다.


### 2026-12-08 00:38 KST 운영 재확인 및 실제 지급 결정표

Owner의12/7 승인은 정책 확정·G/H OFF설치·대표5명/전체dry-run까지이며 모두 수행했다. 00:37–00:38 읽기재확인: Catalog25/eligible24, control.enabled=false/notifications_enabled=false, executor.enabled=false/cron.active=false(2분주기·postgres), awards/outbox/jobs/executor_runs 모두0, private RLS 미설정0. 재설치·실제지급·활성화는 실행하지 않았다. 기존전체dry-run1,106명/30명/82개 결과를 재사용하며 이번에 전체재계산한 것으로 표시하지 않는다.

| 실제 지급 전 결정/조치 | 권장안 및 정확한 범위 | 구분 |
|---|---|---|
| P04/P05 반복 성취 이력 | 승인된 일간 날짜·월간 월·횟수 보존을 위해 기존 엔진에 private 기간성취 유일키·근거/정정감사를 최소 추가. 배지·축하·알림은 반복 지급하지 않음. 구현·격리검증 후 해당 운영증분만 적용 검토 | 정책 재승인 아님. 현재 계약 미지원; 최소 운영변경 범위 확인 필요 |
| 최종24아트 | [기존 실제Flutter 획득/미획득 검수판](assets/student-activation-20261130/active24-states-20261207.png)을 최종 확인. 새 탐색0 | Owner 시각확인 |
| 소급 알림 방식 | 기존 엔진의 사용자별 묶음 축하1건+개인알림1건 권장. 현재 예상 최대30명/30묶음,82개 개별알림 금지. 지급직전 원천 재검증으로 숫자 확정 | Owner 지급 승인에 포함할 선택 |
| 실제 소급 지급 | QA/무효 근거 확인·변경원천 재평가 및 위 이력보완 후 확정한 사용자/배지 목록만 페이지 단위 지급. 현재82개는 승인 전 예상값 | 별도 지급 승인 필요 |
| 이후 자동 지급 | 소급 결과·중복0·실계정배지/알림/읽음/축하ACK 확인 후 live/실행기/알림 활성화. 신규 지급 정책 변경 없음 | 별도 활성화 승인 필요 |

QA 제외 근거 수집과 미연결Math/legacy 보류는 기존 승인 원칙의 검증 업무이지 P01–P18 재논의가 아니다. 과거 획득시점47개 불명확은NULL 유지하며 실제 지급일로 과거 성취일을 꾸미지 않는다. 승인 요청은 보완 SQL·테스트·최종 지급목록을 갖춘 범위로 제한한다. 현재결과만으로 즉시 live를 켜지 않는다.


## 2026-12-08 P04/P05 최소 보완 및 최종 소급 승인 패키지

Owner 최신 지시: 반복 성취 정책은재승인하지않고최소구현, 소급은사용자별묶음축하최대1회/통합알림최대1건. 실제지급·자동활성화금지유지. **증분구현/격리검증 DONE, 추가운영Migration APPROVAL_PENDING**. 기존G/H설치·dry-run을다시구축하지않았다. 기존24아트최종기준유지·새디자인0.

보존7항: (1) KST달성날짜/월과최초관측시각·원천cutoff를분리, 정확한과거시각불명NULL유지. (2) Study/Essay원본무수정. (3) 최초성취행보존+정정/명시무효화감사append,현재유효충족만projection갱신. (4) auth.users UUID/FK재사용. (5) 학습성취이며성적/입시결과로변환하지않음. (6) private RLS·클라이언트/service_role직접접근차단·기존탈퇴cascade유지. (7) 원천구간union기반파생이력과원본사실구분.

[증분Migration](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/20261207155103_badge_period_history_bundle_candidate.sql): private기간성취/감사2테이블+원복함수정의보존1테이블,기간별후보/동기화/개별무효화함수3개,횟수private view1개,기존process_one에일별캐시동기화호출및소급묶음가드추가. 기존Catalog/정책/실행기/RPC응답/Flutter변경0. 같은user/badge/day또는month유일키,월첫날고정. `period_totals`에서ACTIVE날짜·월·횟수조회. 일반정정·삭제는source_qualifies=false와감사기록으로남기고기존성취를자동회수하지않음. 명시무효화는사유·승인참조·실행자를보존하며재처리로자동복원하지않음. 평생배지무효화와기간성취무효화는별도명시절차.

기존사용자별묶음엔진재사용+`source=backfill` 사용자유일index. 같은소급재시도는추가지급0, 이미확정된묶음후새배지를다시backfill하려는분할실행은전체사용자처리를실패시켜조용한추가지급/두번째알림을막는다. live는기존계약. 읽음과축하ACK분리·ACK멱등/계정소유유지. 별도기기에서도동일축하ID의확인상태를공유하며미확인축하는보존한다.

검증: 신규반복/권한/경계/동시성/원복28PASS + 기존G회귀56PASS + 실제생성지급후보승인/원천변경/정확한대상/알림/재실행검사10PASS = **격리94PASS**. 최초회귀B25는알림enum을미리설치한테스트설정오류였고,기존스위트의의도적실패조건을복원후56PASS. 모든PASS는로컬PostgreSQL이며운영실제지급PASS가아니다. [신규](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/isolation-results.json) · [회귀](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/regression-results.json) · [지급후보](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/payout-packet-test-results.json).

### 고정된 최종 승인 후보 목록

**snapshot 2026-12-08 00:57:49.340964 KST**, 전체1,106명동일read-only repeatable-read snapshot 재대조. 기존예상목록의단순복사가아님. [집계/해시](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/final-preview-summary.json).

- 30명/82개(학습65·논술17), Bronze60/Silver14/Gold5/Platinum3/Legend0. 배지별start_first18/start_hour12/total_10 4/streak_3 2/day_1 11/day_3 10/day_5 5/day_8 3/essay_first13/essay_revision4,나머지0.
- 반복성취48행: day_1 19/day_3 16/day_5 9/day_8 4,월간0. 이는서로다른48날짜가아니라사용자·배지·기간조합48개. 월간2개월/경계는격리PASS.
- 묶음축하최대30회/개인알림최대30건,82건개별알림금지. 정확한과거획득시각미복원47개NULL.
- Study131/합산포함121/명시합산OFF10,Essay완료result존재60. 명시QA/무효exclusion0, SOURCE_INVALID0. 합산OFF를모두QA라고단정하거나테스트이메일만으로제외하지않음. 미연결Math/legacy소급보류유지.
- 버전 `badge-final-preview-20261208-v1`, SHA256 `73560a6c61e65102730d31a88db35f4971a67f08f3a09fe6fbf132bf469ee0c6`. 사용자UUID별목록은비공개로보관하고Git에는집계/해시만게시.
- 원천fingerprint `4238b2250260391b26a6757e1037b642`는사용자적격성/학습/첨삭/계정매핑/제외/기존획득을포함. 실제지급직전다르면실행중단→새목록검증. 따라서승인대상은위버전이며미래변동까지무조건82개로확정하지않음.

### 정확한 적용·지급·중단 순서

1. **추가Migration 별도승인** → [preflight](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/preflight.sql) 모든boolean true/기존awards·celebrations·outbox0 확인. 운영engine MD5 a45a29db452aca46704a18054d24e20a 불일치시중단.
2. 위증분Migration → [verify](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/verify.sql). G/H/cron OFF,신규이력0·기존획득/알림0·RLS/권한유지. 기존G/H초기Migration재실행금지.
3. [preview](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/preview.sql)로최신원천대조. 변경시목록재발행;동일이면위대상목록+원천hash를승인범위로고정.
4. **실제소급/묶음알림 별도승인** → [생성기](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/build_approval_packet.py)로비공개목록과원자적SQL생성. 명시적승인설정 `badge.owner_payout_approval=APPROVED:<manifest SHA256>` 없으면중단. 생성기는DB에접속하거나실행하지않음.
5. 생성SQL은serializable1transaction·원천hash/모든gateOFF/기존지급0/미처리job0 검사→기존엔진수동처리→사용자별badge ID/수량·총82/기간48/묶음30검증→개인알림30검증→G enabled=true(학생조회·원천queue),notifications_enabled=false로종료. H/cron은계속OFF여서자동지급/자동전달0. 하나라도실패하면COMMIT하지않고전체ROLLBACK. 새로운자동지급을켠상태로끝내지않음.
6. **소급commit후에는이력을삭제해원복하지않음.** 원본/획득/감사/알림보존,모든gateOFF·추가전달중단. 잘못된개별지급은기존명시무효화승인절차. 승인된원천이바뀐경우재실행하지말고재검토.
7. 소급알림의배지링크가빈화면이되지않도록, 일회성소급승인범위에G학생조회·원천queue ON을명시적으로포함한다. H실행기/cron OFF·자동알림전달OFF이므로새이벤트는대기만하고자동지급하지않는다. 사용자조회는기존본인RPC/RLS를사용한다. 현재운영은여전히G/H모두OFF이며이후Owner승인없이는변경하지않는다. 자동지급은소급결과·실계정배지/읽음/축하ACK검증후별도승인.

증분비파괴[rollback](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/rollback.sql)은H/G/cron OFF·실행종료후기존process_one정의복원,기간이력/감사/묶음유일제약보존. 적용후다른함수변경이있으면hash검사로중단. [reapply](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/reapply.sql)는기록을지우지않고함수만재연결,OFF유지. [패키지해시](https://github.com/LC3808/legendstudy-app/blob/af572be4/supabase/candidates/study_badge_periods_20261208/package.json). 신규운영Migration·실제소급·알림발송·활성화는이번턴0.

최종후보af572be4는소급후학생조회ON/자동실행OFF 분리를격리추가검증했다. 현재운영G/H/cron변경0. 추가관측이나실제지급까지PASS로확대하지않는다.

### 2026-12-08 소급 목록 v2 보존

UI QA와 독립적으로 준비한 기존 읽기 dry-run의 09:56:20.409726 KST snapshot은 1,107명 검증/30명/82개/기간48행으로, v1보다 대상 검사 사용자1명 증가했지만 지급 집계는 동일하다. 버전 `badge-final-preview-20261208-v2`, manifest SHA256 `244791fe4ff7a56cb03aeff6baab0f36c4da16c88eca07c6175bccf1df5a18c7`, source fingerprint `a1db2390775122463d41641326d461c1`. 학습65/논술17·묶음축하/알림각최대30 유지. 사용자별 목록은 비공개 로컬 보존, Git에 개인ID 미게시. 이 날짜/시각 이후 실시간 상태 보증 아님. v1승인을 v2에 임의 승계하지 않으며 실제 적용 직전 재조회·hash대조 및 추가Migration/소급/live 별도 승인이 필요하다. 이번 기기 QA에서 운영 재설치·실제 지급·활성화0. 기존94PASS 검증을 다시 개발하지 않았다.


## 2026-12-08 P04/P05 운영 OFF 설치 및 v3

Owner가 추가Migration OFF설치만 명시승인. 기존package8파일SHA256전부일치, SQL4aaf972c9d263074994a3d2edccf9269a37d6bdf11c2e71c6c7d3c675e8d9f0a 원문적용. preflight engine/gates/executor/cron/initial 모두true·기존지급/축하/outbox0. Supabase migration20261208103238 badge_period_history_bundle_owner_approved_off 성공. verify: engine_connected/RLS/일반사용자무효화차단/private조회차단 모두true, 지급·알림·실행기·cron OFF, period/awards/outbox0. 기본G/H재설치없음. 기존원본학습/첨삭/잔액UPDATE없음. 비파괴rollback/reapply 기존패키지유지, 운영원복실행안함.

원천hash가v2와변경되어 기존읽기preview/생성기를재사용해 v3작성(19:33:26KST). 1109명/30명82개(학습65·논술17),기간48,묶음각최대30,과거시각불명47NULL. Bronze60/Silver14/Gold5/Platinum3. 배지별집계는기존v2동일. source84e8ae5ca74041fd5bb19937e141ef9b, manifest SHA256441fd895d90686fad88d78d0fa042b22ee8032022ab8b1366c52db74fe4de257. 버전badge-final-preview-20261208-v3. 비공개목록/SQL /private/tmp/app90-final-badge-v3, Git개인ID미게시. 실제소급미실행/알림0/liveOFF. 지급직전원천변경시중단후새목록확정.

실제지급승인범위: v3명시대상·최초1회82개·기간48·사용자묶음축하/개인알림각최대30·학생조회/원천queue ON. 실행기/cron/자동알림OFF유지. 현재이범위는승인대기이며 OFF설치승인을지급승인으로확대하지않음. 기존94격리PASS·Claude정적리뷰보존; 이번별도독립Postgres실행NOT_TESTED.


## 2026-12-08 v3 승인 소급 지급 완료

Owner가 v3 실제소급·사용자별묶음축하/알림각1건·학생조회ON을명시승인, H실행기/cron/자동전달은OFF. 직전 manifest SHA256441fd895d90686fad88d78d0fa042b22ee8032022ab8b1366c52db74fe4de257 및 원천84e8ae5ca74041fd5bb19937e141ef9b 일치,30대상82badge/48period,기존지급0·모든gateOFF확인. 기존생성기로재생성한SQL과승인후보byte동일. 승인참조를transaction-local로설정하고기존serializable SQL1회실행·COMMIT성공.

실제:30명82개(학습65/논술17),Bronze60/Silver14/Gold5/Platinum3,기간48. manifest별사용자/배지키 대조 누락0/추가0/중복0. 기간키도누락0/추가0. 묶음축하30/개인알림30/outbox전달30/미전달0/전달오류0/중복묶음0/중복알림0. 과거시각NULL47보존. 지급후신규awards만제외해재계산한원천hash는지급전과동일(사용자/학습/첨삭/계정매핑/제외원천보존). 이용권·결제원장변경SQL없음.

최종G enabled=true/notifications_enabled=false, H enabled=false/cron.active=false. 조회/원천queue만ON,자동지급/자동전달OFF. 축하ACK초기0이며알림생성만으로ACK하지않음. 최초소급SQL 재실행금지; 승인목록보존,향후원복은gate정지/감사보존이며지급이력삭제금지.

APP88출시소스08345b69의 알림model은badge를unknown/null route로파싱,탭은읽음RPC후이동안함. badge ACK호출없으므로APP90용축하보존. 운영readRPC는user_notifications.read_at만,배지ACK는본인celebrations.acknowledged_at만변경. 코드/운영정의호환확인PASS,APP88실기기알림탭NOT_TESTED.

검수계정legendstudy1/2는승인목록대상아님/실제획득각0. legendstudy1권한의read-only RPC검사: enabled=true,Catalog25,본인earned0/pending0;다른30명배지미노출. 이는관리DB에서JWT sub+authenticated role 계약검사이며앱로그인E2E아님. 실제대상중검수권한확보계정로그인을요청함. 권한없는학생대상대리로그인/ACK0,검수위한추가지급0. 읽음/신규ACK/묶음축하/재실행 양OS실계정은NOT_TESTED.

### 자동 활성화 준비 및 남은 조건

실제대상계정의조회·읽음·ACK·재실행검증후별도승인. 기존H 03_enable_after_approval.sql 재사용:2분cron,NOLOGIN최소권한,advisory lock중복방지,1tick최대10처리/10알림·45초timeout,개별재시도상한5/지수backoff최대1시간. G notifications_enabled를켜는범위는자동알림승인에명시해야하며H활성화만으로켜지지않음. 기존08_monitor_readonly로queue/failed/outbox/실행오류15분·1시간·24시간점검. 04_disable_preserve로H/cron정지하고G알림OFF;원천/획득/감사보존. 추가인프라0,최대720tick/일이며실제CPU/비용은활성후관측전확정불가. 이번H활성화실행0.


## 2026-12-08 review 최종 실계정 검수 및 자동 활성화 승인 범위

Owner:배지2개정상표시/홈아이콘오른쪽정렬PASS. 운영확인:review 묶음1건(배지2개),개인알림read_at저장됨,celebration acknowledged_at NULL. 실제알림읽음이신규축하ACK를소진하지않았음. 묶음의확인버튼→앱완전종료/재실행→배지2개유지/축하재표시없음은Owner검수요청중이며완료로기록하지않음. 앞서운영RPC transaction rollback검증과실기기영구ACK검증을구분.

활성화직전상태20:11KST:awards82/기간48,H실행기false/cron3 inactive/2분주기,알림자동전달false,queue complete30·미처리0/outbox미전달0/executor_runs0. NOLOGIN실행역할tick권한true,authenticated권한false. 기존소급재실행금지.

최종Owner승인범위(아직미실행): (1) 승인정책v1의기존유효학습·검증된논술완료이벤트자동처리, (2) 기존H실행기ON 및cron3의동일2분주기복원, (3) G notifications_enabled=true로신규획득묶음알림자동전달ON. 기존G학생조회/원천queue ON유지. 기존03_enable_after_approval.sql의승인참조만명시하고알림ON을같은승인범위에포함;기존SQL은알림gate를켜지않으므로해당명시UPDATE를별도누락하지않음. 신규정책/소급추가지급/스토어제출승인아님. 실계정ACK/재실행확인후실행한다.

실행전:기존기준/정책/권한/cron명령·주기/대기열재확인→명시승인참조로H및자동알림ON→정상유효이벤트1건관측(검수목적실사용자기록임의생성금지)→15분/1h/24h기존08_monitor_readonly로처리·오류·재시도·중복관측. cap10건/tick·45초timeout·advisory/row lock·평생1회유일키유지,최대5회재시도후원인점검. 기존소급82/기간48보존. 처리없을때audit누적없음;720tick/일상한,추가유료인프라0,실제운영비는관측전확정하지않음.

중단:기존04_disable_preserve.sql로실행종료lock확인후H/cronOFF·tick권한회수,자동알림OFF. G조회/기존학습/배지/원장/알림/감사보존. 재개시05_reapply_off.sql의권한복원계약을점검,실패횟수일괄초기화/강제ACK금지. 알림읽음과배지ACK는계속독립이다.


### 2026-12-08 자동 활성화 승인 및 사전검사 불일치

Owner가review 확인/재실행후2개유지·축하재표시없음을보고하고H실행기/2분cron/신규알림자동전달ON 및15분/1h/24h관측을명시승인했다. 승인유효/재승인불필요. 그러나20:15:58KST 운영사전조회와재조회에서review celebration acknowledged_at=NULL,개인알림read_at만저장되어Owner기기보고와불일치. 서버ACK완료PASS로판정하지않고실행보류. 실제운영H/cron/자동알림은OFF,지급82/기간48보존·pending0. 앱현재코드의확인→badge_celebration_ack 경로와QA소스동일확인,근본원인은아직미확정. Owner에게정확한묶음문구/확인버튼표시여부확인요청. 임의대리ACK·기록초기화0. 불일치해소후기존승인범위로적용하고실제활성시각부터관측예약;미활성상태의15분관측을활성후PASS로표기하지않음. Store0.


### 2026-12-08 최신 UI 지시 및 운영 보존 확인

Owner 첨부40b09065…는네온/MY시각보완과실행기·cronOFF유지를명시. 앞선활성화승인이력은보존하되이번UI범위에서ON변경0. 20:26:53 KST read-only:30명82개/기간48,조회ON·신규알림전달OFF·H OFF·cron3inactive. review acknowledged_at=NULL 유지(사용자확인/재실행보고와서버불일치미해결). 강제ACK/재지급/중복알림0. [시각후보·검증·다음순서](student-activation-ui-20261130.md#2026-12-08-owner-실기기-시각-보완-검수-후보).


### 2026-12-08 최종 디자인 확정 후 자동 활성화 패키지 보존

Owner 최신 지시에 따라 실행기/cron OFF 및 별도활성화승인 유지. 21:24:18KST 읽기: recipients30/awards82/periods48, G조회true/G알림false/Hfalse/job3false, review 배지2·알림읽음19:56:20·acknowledged_atNULL. 실제클라이언트 확인 뒤 서버 ACK/재실행 일치가 선행 조건이며 임의RPC ACK 금지.

기존 v3 지급/03 enable/04 disable/08 monitor 패키지를 재사용한다. 최종 승인대상은 **H실행기ON + 기존2분cron3 ON + G 신규획득알림 자동전달ON** 세 항목이며 추가소급/정책변경/스토어제출은 제외. 적용직전 소스·함수해시·cron정의·권한·미처리/오류·원천/지급수와 실제 review ACK를 재확인한다. 승인참조를 기록한 기존03 트랜잭션에 G notifications_enabled=true를 명시해야 한다(03 단독은 알림을 켜지 않음). 적용후 동일정의로 15분·1시간·24시간 queue/outbox/retry/error/중복/부하 관측, 오류 시 04로H/cron중지·G알림OFF·원천/획득/감사보존. **이번 활성화 실행0**, 관측 시작시각 미생성; 삭제ACK24h와 별개다.

### 2026-12-08 실제 ACK 계정 구분 및 자동 활성화 준비

22:29–22:34 KST 읽기: 소급30명82개/기간48 유지, 중복0, job complete30/attempt0/pending0, outbox pending0/exhausted0. G조회ON/G알림OFF/H OFF/job3inactive, `*/2 * * * *`/45초statement timeout/role command 일치·executor execute권한 있음. 기존 전체dry-run 반복0.

Owner “이미 확인했어” 이후 서버와 요청로그를 대조: **admin 계정의 3개 묶음 ACK가21:43:34.262563KST 저장**, 동일사용자 RPC POST21:43:34.243KST HTTP200. 19:45–22:32 조회창에 ACK요청1건. review 계정은2개·ACKNULL·알림읽음19:56:20, admin은ACK저장·알림read_atNULL. 따라서 기존 review ACK불일치는 계정분리로 설명되며 review를강제확인하지 않는다. **실제인증사용자 ACK 저장PASS(admin)**, 읽음과ACK독립성 서버근거PASS. Owner재실행보고는 보존하되 플랫폼/계정이특정되지않은 보고를 review최신iPhone전수PASS로 확대하지 않는다. 추가ACK/축하소진0.

활성화 패키지는 기존03/04/08 재사용, 별도승인대상 H ON+cron3 ON+G신규알림전달ON. 승인전 실제계정/UI 검수 범위와 남은 부분을 Owner에게 명시한다. 2분/틱10사용자+알림10건/45초한도, advisory transaction lock으로 중첩tick은busy 반환, 작업은FOR UPDATE SKIP LOCKED. 지급 unique(user,badge,award_key), 반복기간 primary(user,badge,period_kind,period_start), outbox celebration ID로 중복방지. 기존재시도 최대5회·지수backoff(60초 시작/최대3600초), 소진시자동일괄초기화 금지. 지급과알림전달재시도분리. 기존기간48행보존.

실행직전 소스/정책/함수해시/cron정의/권한/실제ACK/대기열/원천변화 재확인. 현재함수MD5: executor_tick `f805f422c2d12a32bdebac1474b946c0`, process_one `b6353d0c98eb6df54b78c99377cdf192`, process_ready `234b5ea94265a7c9151b87159a23fbaa`, deliver_notifications `b4ddd87d28429c5fdc488b21eecff862`. 현재값을 기록한 것이며 다음 실행 때 동일성을 다시 검증한다.

03은G알림을켜지않으므로 승인참조 포함 트랜잭션에 명시해야함. 중단은04로H/cron정지·권한회수 및 G알림OFF, 기존원천/획득/기간/감사/미전달보존. 재가동은권한상태까지재확인. 적용후15분/1h/24h에처리수·대기시간·오류·재시도소진·중복·알림지연·DB/Worker부하를동일기준관측하고 이상시중단. 현재0대기/기존dry-run은ON운영부하검증을대체하지않는다. **승인대기/OFF 유지**, 관측시작시각미생성.


## 2026-12-08 자동 지급 및 신규 알림 운영 활성화

Owner가 최신 UI 검수 기간의 OFF 유지 지시를 해제하고 H 실행기·기존 2분 cron·G 신규 획득 알림 자동 전달 ON을 명시 승인했다. admin 실제 ACK PASS가 근거이며 review ACK NULL은 정상 미확인 상태로 보존한다. 위 과거 승인대기/OFF 기록은 당시 이력이다. 제품59aaab2f와 정책P01~P18은 변경하지 않았다.

### 적용 전후 검증

22:45:48 KST 사전검증: 기존 executor 패키지 SQL 9개 SHA256 일치, 위 4개 운영 함수 MD5 일치, cron 단일 job3/정의/최소권한 일치. executor NOLOGIN·비superuser·비BYPASSRLS, tick만 실행 가능하고 anon/authenticated의 tick 및 직접 지급 권한 없음. 30명82개·반복48, queue complete30/attempt0, pending·failed·미전달·중복0. 승인 패키지와 일치하여 기존03을 재사용하고 G notifications_enabled=true를 동일 트랜잭션에 명시했다. 기존04/08 중단·관측 계약을 유지한다.

**실제 적용 2026-12-08 22:48:13.508754 KST**: H ON, cron3 ON(`*/2 * * * *`), G 신규알림전달 ON. G 학생조회/원천queue ON 유지. 승인 참조 `OWNER_APP90_AUTO_BADGES_20261208_59aaab2f_1a5d0867`. 실행 SQL `/private/tmp/app90-enable-approved-20261208.sql` SHA256 `8e9de9232ed414a483df1b1f43f63681f1dff2853de53bdf476e4f43f54542db`. 함수·정책·권한 변경, 소급 재실행, 강제 ACK, 제품 코드 변경 없음.

실제 cron 첫 실행22:50:00 KST(run209391) succeeded/19.558ms, 두 번째22:52:00(run209396) succeeded/39.651ms. 기존 명령의45초timeout/10사용자·10알림한도 유지, 실제2분 간격 PASS. 22:52:35 조회에서도30명82개/기간48, complete30/attempt0, pending·failed·미전달·중복0, review ACK NULL. executor_runs는 idle tick에서 생성하지 않으므로0이 정상이며 cron 이력과 구분한다. 활성화 후 처리·신규지급·반복추가·신규알림전달은0: 아직 신규 유효조건 발생이 관측되지 않아 실제 신규 지급 E2E는 NOT_TESTED. 임의 원천/지급으로 성공을 만들지 않는다. 첫2회 DB 실행시간은 확인했으나 장기 DB/Worker 부하 PASS로 확대하지 않는다.

### 초기 운영 관측 예약

현재 채팅의 1회 heartbeat 예약 ACTIVE 및 target_thread_id 확인. 실제 관측 전 결과는 NOT_TESTED이며 예정시간은 모두 KST다.

| 관측 | 기준 경과 시각 | 예약 시각 | 예약 ID |
| --- | --- | --- | --- |
| 15분 | 12/8 23:03:13 | 12/8 23:04 | 80493d61-5c57-4ba5-879a-20cd32334f33 |
| 1시간 | 12/8 23:48:13 | 12/8 23:49 | 6cb0598d-b704-4831-9008-cc872d234306 |
| 24시간 | 12/9 22:48:13 | 12/9 22:49 | 808b9e92-d6e9-43f1-8ef9-a978402d5d4d |

기존08 기준 실행횟수/시간·처리·지급·기간·중복·실패/재시도·queue·outbox·알림생성/전달·부하를 관측한다. 중대한 지급/중복/권한/부하 오류가 검증되면 기존04로H/cron 비파괴 중단 및G알림OFF, 정상 지급/원천/감사/미전달 보존. 관측을 위한 재지급·강제ACK·실패횟수 초기화 금지. 삭제ACK의12/9 00:10 예약은 별개로 유지한다.


### 2026-12-08 자동 지급 15분 관측

23:04:54 KST 읽기 관측 완료. 고정창은22:48:13.508754~23:03:13.508754 KST(15분), 현재 snapshot과 구분한다. 고정창 cron3 실행7회(22:50~23:02), succeeded7/failed0, 평균18.478ms/최대39.651ms. 경계 이후23:04 실행1회도 succeeded/11.572ms로 총8회이며15분 집계에는 포함하지 않는다. H/G알림ON·단일cron3/2분 유지.

현재30명82개/기간48 보존, complete30/attempt0/last_errorNULL, 대기·실패·중복·미전달·재시도소진0. 활성화 이후 신규award/period/celebration/전달 모두0, executor_runs0(idle 무감사 계약). 따라서15분 신규증가도0이며 실제 신규 유효조건→지급/알림 E2E는 NOT_TESTED. review ACK NULL 유지, 운영 쓰기/소급/강제ACK0. 현재 DB Lock대기0/active1(관측 쿼리 포함). 고정창 Supabase edge_logs198건·function_edge_logs53건, response.status_code 기준HTTP5xx0. 이는 Supabase 로그 범위이며 별도 Cloudflare Worker CPU/메모리 및 장기부하 검증은 NOT_TESTED; 무부하 tick 성공을 유효이벤트 부하PASS로 확대하지 않는다.

**15분 무처리 운영 안정성 PASS**, 실제 신규지급 E2E NOT_TESTED. 중단 조건 미발견으로ON 유지. 15분1회예약은 관측완료 후 종료하며1h/24h·삭제ACK24h 예약은 유지한다.


### 2026-12-08 자동 지급 1시간 관측

23:49:49 KST 읽기 관측 완료. 고정창22:48:13.508754~23:48:13.508754 KST에서 cron3 총30회(22:50~23:48), succeeded30/failed0, 평균17.026ms/최대39.651ms. 조회시점의 경계 이후 실행0으로 고정창과 현재를 구분했다. H/G알림ON·단일cron3/2분 유지.

현재30명82개/기간48 보존, complete30/attempt0/last_errorNULL, 대기·실패·중복·미전달·재시도소진0. 활성화 이후 신규award/period/celebration/전달0, executor_runs0(idle 무감사). 실제 신규조건 처리·지급·반복성취·알림 E2E는 NOT_TESTED이며 임의원천생성/소급/강제ACK0. reviewACKNULL 보존. DB현재Lock대기0/active1(관측포함). 고정창 Supabase edge_logs1010건·function_edge_logs216건, response.status_code 기준HTTP5xx0. 별도Cloudflare Worker CPU/메모리·유효이벤트 처리부하·장기부하는 NOT_TESTED.

**1시간 무처리 운영 안정성 PASS**, 중단 조건 미발견으로ON 유지. 1시간1회예약은 완료 후 삭제, 배지24h12/9 22:49 및 삭제ACK24h12/9 00:10 예약 유지. 제품/서명산출물/운영설정 변경 없음.


### 2026-12-10 배지 24시간 고정창 및 지연 관측 완료

예약시각12/9 22:49 KST이나 실제 heartbeat는12/10 17:24:42 KST에 도착했다. 정시실행으로 기록하지 않는다. DB조회17:25:23 KST. **고정24시간창12/8 22:48:13.508754~12/9 22:48:13.508754 KST**를 이력으로집계: cron3 720/720성공·실패0, 평균16.984ms/최대59.439ms. 고정창이후현재까지558회·실패0·최대80.043ms는 별도집계다.

고정창의실제live queue 처리1건:12/9 12:20KST executor processed1/delivered0/errorNULL. 원천학습2세션(1초/14초), job revision2/complete/attempt0·배지0. 경계이후12/10 10:12KST live처리1건추가:학습1세션5초,revision1/complete/attempt0,processed1/delivered0/errorNULL. 두원천모두 첫학습300초정책에못미치는짧은기록이며신규지급조건충족근거없음. 원천→queue→자동처리실행은관측됐으나 **실제신규배지지급/반복성취/신규알림 E2E는 NOT_TESTED**로유지한다. 임의원천생성/강제지급/소급재실행0.

현재30명82개·기간48보존, jobs complete32/attempt0/last_errorNULL, 대기·실패·중복·미전달·소진0. 활성화부터현재신규award/period/celebration/전달0. reviewACKNULL 유지. 현재H/G조회/G알림ON·단일cron3/2분, DB Lock대기0/active1(관측쿼리포함). 현시점queue0을과거모든순간queue0으로확대하지않는다. 고정창Supabase edge19286건/function_edge4746건·HTTP5xx0. 별도Cloudflare Worker CPU/메모리·장기/고부하검증은 NOT_TESTED.

**24시간 cron/실행오류·기록보존 관측PASS**,실제조건충족지급E2E는미검증. 중대한중단조건미발견으로운영ON유지,추가운영쓰기0. 기존15분/1h/삭제ACK24h결과보존. 24h1회예약808b9e92-d6e9-43f1-8ef9-a978402d5d4d는완료후삭제하며자동재예약하지않는다. 제품/빌드/배포/Store변경0.


## 1.0.12 후보 20261218

홈 인사 바로 뒤에 획득한 배지를 awarded_at 내림차순으로 최대 3개 표시한다. 크기 24dp, 간격 4dp. 공간이 부족하면 개수를 줄인다. 전체 조회는 기존 상단 아이콘을 사용한다. 지급·달성 기록은 변경하지 않는다. [검증 범위](app-release-89-preparation-20261125.md#1012-94-20261218).
