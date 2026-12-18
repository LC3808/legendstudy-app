# 내신 LAB Phase 1C 전체 UI·사용자 흐름

**현재:** [통합 홈·다중 과목·OCR 검수·학습 연결](internal-lab-phase0-20261212.md#integrated-milestone-12--2026-12-12). Claude 작업은 종료됐고 c211e9a0 화면 패턴을 현 Backend에 선택 통합했다. 기본 제품 노출 flag는 OFF, 검수판은 명시적으로 분리한다. 아래13화면 전체 구현 완료가 아니다.

**설계 명세 / 전체 제품 UI 구현 완료 아님.** [기존 Phase0의13화면](internal-lab-phase0-20261212.md#web-및-app-화면라우팅-계획)을 계승한다. [시스템](internal-lab-system-spec.md) · [API](internal-lab-api-spec.md) · [디자인 시스템](design-system.md). 이번에는 Flutter/WEB 라우터·화면 코드를 변경하지 않는다.

**APP92 출시 후** 목표 대학 설정에 [학교·관심 대학 선택 UI Phase 1.2](personalization-motion-ux.md)를 함께 적용한다.

## 공통 정보 구조와 상태

기존 하단 탭과 LAB의 논술/수능/내신 위치를 유지한다. `/lab/school-record`가 내신 홈, `/lab/school-scores`는 성적 분석의 호환 진입이다. 아래 상세 경로는 확정할 후속 라우터 명세이며 현재 모든 경로가 배포됐다는 뜻이 아니다. APP은 Flutter Native 촬영·폼·리스트·PDF/이미지뷰어, WEB은 동일 Backend를 사용하는 표 입력·병렬 원본 검수 표현이다. WebView wrapper0.

Light & Refined의 정보 위계·중요 CTA·원본 대조 강조를 유지한다. 신규 독립 색상체계·하단 탭·과금 유도 팝업을 만들지 않는다. 터치48dp 이상, 색상 외 상태 문구/아이콘, keyboard traversal·screen reader field label/error, 논리 읽기순서, 표의 행/열 의미를 제공한다. 360px/200%에서는 가로 고정표 대신 과목 카드/수직 폼, 긴 수식·표는 별도확대. 그래프에 같은 수치의 텍스트 대안. 입력오류 위치로초점이동하고입력값을보존한다.

| 공통 상태 | 화면 계약 |
|---|---|
| loading | 영역별 진행, 중복 submit 잠금; 가짜수치 skeleton사용0 |
| empty | 무엇이없는지+직접입력/무료검색 행동. 사용자성적·기여·확률샘플을실제값처럼넣지않음 |
| partial | 보유학기/대상과목/누락·분모·확인필요 표시. 미확보를0으로표시0 |
| offline | 캐시/수정초안임을표시; 서버저장성공으로표시0. 유료본문offline권한미정이면신규접근차단 |
| retryable error | 읽기재시도 또는같은request_id 쓰기재시도; 다른 payload는새키 |
| conflict | 기존/내수정 비교, 새revision 확인후명시재저장. 자동latest덮어쓰기0 |
| account change | private본문/초안/cache/진행중callback차단; 이전계정복귀해도재진입필요 |
| expired/revoked | 신규premium 접근차단·기존학습기록/무료원본유지; 삭제/권리 철회된본문fallback금지 |
| 정책·근거미확정 | 준비/검토중 + 이용불가이유. 가짜가격/포인트/합격구간/성공화면0 |

## 1. 내신 LAB 홈

경로 `/lab/school-record`. 로그인 전 무료기출 검색·자료안내, 개인성적 영역만 로그인 CTA. 로그인 후 학기별 성적 coverage·최근 입력/정정·분석 가능범위, 우리학교 공개자료, 진행중 업로드/생성만 표시한다. profile학교는 검색 기본값이며 과거성적학교를 바꾸지 않는다.

주행동: 성적입력/사진입력/성적분석/우리학교기출. 보조: 대학분석·업로드상태·개인자료·포인트/혜택. 사용불가 기능은 실제정책상태에맞춰설명. API transcript_list/exam_search/job_status/entitlements를각영역별로호출해하나실패가전체홈을막지않는다. source상태가바뀌면조회갱신하되완료하지 않은작업을다시생성하지 않는다.

## 2. 성적 입력·정정

경로 `/lab/school-record/grades/edit`. 처음에당시학교/입학연도/학년도/학년/학기/교육과정. 그다음과목·scheme·학점또는단위·등급/성취도. 상세펼침은원점수/만점/평균/stddev/수강자수/분포. scheme별미적용필드는숨기거나이유와함께비활성화하고입력값을몰래변환하지 않는다.

저장/저장후다음과목/취소. 학기snapshot단위검증·저장이며몇과목이누락됐는지표시. 수정은원revision을표시하고변경사유/새revision. 삭제는해당성적·정정/파생분석 영향설명후명시확인. 다른학기는삭제하지 않는다. transcript_save/delete와context validation을사용하며current profile overwrite0. 실패시초안유지, CAS충돌은서버최신값과비교후새request_id. WEB paste/import도같은CourseFacts로검증,복붙열자동추정미확정표시.

## 3. 성적표 사진·PDF 확인

경로 `/lab/school-record/transcripts/new`. 같은 학생/학기선택→촬영/선택→정렬·삭제·회전→원본페이지확인→셀인식후행별대조. 사진/원문을확정DB에자동저장하지 않는다. APP은원본확대+선택행셀강조+수직폼, WEB은원본과표를병렬배치한다.

과목명/학점·단위/원점수/등급/성취도/교과평균·빈셀·미이수를구분한다. 여러페이지반복header·header없는연속표·분할행·미지열을확인대상으로표시하고자동합치기로사실을확정하지 않는다. 숫자O/대시를0으로교정0. 셀수정은그행의확인상태를해제한다. 원문보고평균과재계산가중평균/대상수/분모/범위를대조하고미해결오류가있으면확정불가.

주행동은`확인한 성적 입력`이며학교/학기context확인→transcript_save. 외부검증인증badge사용0. 소스보관정책미확정이면세션memory초안만,닫기시초안소멸명시; gallery원본/picker임시파일삭제를보장하지 않음. 이번연구진접고OCR 재작업은HOLD이며이화면의일반학생후속기능과구분한다.

## 4. 성적 분석

경로 `/lab/school-record/analysis` 및기존 `/lab/school-scores`. 학기/학년/누적선택, scheme별분리탭 또는group. 전체·교과조합·과목추이·대상수/가중치합/누락·미이수표시. 평균의산식·최종half-up2·미수강제외를펼쳐확인한다. 평균학기수를보유학기와구분하고미확보 학기값보간0.

주행동은입력보완/정정/대학분석. 목표시뮬레이션은`가정`label과별도scenario_save, actual차트에조용히병합0. grade_analysis 응답만canonical수치로표시, APP/WEB별산식0. 전체/부분 결과·입력revision이달라졌으면재계산안내. 계정변경시차트/성적cache제거.

## 5. 대학 분석·합격 가능성

경로 `/lab/school-record/admissions`. 대학→캠퍼스→입학학년도→모집단위→전형/일반·농어촌·기회균형→공식revision을선택한다. 공식환산점수, 지원자격, 수능최저, 공식입결(분모/연도/단위), 근거자료를별도영역으로배치한다. 내신평균과환산점수레이블·단위분리.

admission_convert에서unknown이면필요한필드만요청하며모의성적사용은가정시뮬레이션표시. 전형revision변경은기존결과근거보존+재계산선택. 예측은승인된모델/모집단근거가있을때별도카드, interval/N/검증범위·한계표시. 현재predict OFF인상태를합격구간으로대체하지 않는다. 공식입결단순차이로확률/안정권을만들지않는다.

## 6. 우리 학교 기출 검색·열람

경로 `/lab/school-record/exams`. 게스트무료. 학교NEIS선택→학년도/학년/학기/시험유형/과목필터→시험occurrence카드→문제지/정답/해설tab→미리보기/다운로드. 우리학교우선이지만다른학교검색을막지않는다. 자료 없음은업로드기여안내와다른조건검색을제공한다.

exam_search/content/download는published+권리유효정확revision만. 원본과redacted파생의관계를표시하고페이지누락이면자료상태안내. 다운로드시로그인/구독을강제하지 않는다. premium응용문제로이동하는CTA는무료본문행동을가리지않는다. 권리 철회는신규URL차단, 다운로드파일완전회수를약속하지 않는다.

## 7. 시험지 업로드

경로 `/lab/school-record/uploads/new`. 로그인→학교/학년도/학기/실제시험명·유형/회차/과목→문제/정답/해설역할→촬영/사진/PDF→정렬/미리보기→개인정보·권리확인→private업로드. 미확정과목은raw label+미매핑상태로접수하며같은이름기존시험에자동병합0.

upload_begin→slot전송→upload_finish. 파일별진행/실패재시도·실제검사결과. finish는검수대기이며공개/포인트지급완료가아니다. 학생이름/학번/답안흔적포함시private격리와보완안내. 원본을공용CDN/다른학생에게노출0. 업로드소유자 확인만으로재배포권리승인0. 페이지수/크기제한을선택전에알리고초과시임의절단하지 않는다.

## 8. 업로드·검수·기여 상태

경로 `/lab/school-record/uploads`. 업로드목록→파일검사/문항검수/개인정보/권리/공개/기여보상을별도단계로표시한다. 승인진행률을하나의가짜퍼센트로합치지않는다. 보완·반려의이유와다음행동, 제출revision·정정이력을확인한다.

주행동: 보완새revision/원본확인/철회/문의. 검수자는소유자화면과분리된scoped관리자console에서source_review,source_publish를수행한다. reward대기는금액정책미확정일수있으며예상포인트를가짜확정잔액으로표시0. 철회는이미지/생성파생/지급정정영향설명,규정확정전부족포인트자동차감0.

## 9. 기출 응용 문제·학습

경로 `/lab/school-record/practice`. 원기출/과목/범위와검수된응용문제목록, 난도표시는검증범위를표시한다. 공개기출은무료,응용이용권만entitlements/usage_quote. 과목1회체험잔여가있으면선택가능,구독/point사용은명시선택.

기존검수poolreuse우선. 새생성은견적/사용조건확인→generation_request→job_status→검수된결과. practice_start는문제/공통지문만,답입력→practice_submit→정답·해설/근거→다시학습/복습. 수능원점수나기존오답상태를자동 변경하지 않는다. 실패시체험/예약해제와실제상태를안내하고결과 없음에정상차감을표시0.

## 10. 개인 자료 추가

경로 `/lab/school-record/materials/new`. owner-only교과서/프린트/수업자료/필기·시험범위→과목/교육과정/범위→페이지미리보기·인식확인. 파일별출처와개인이용범위를확인하고공용기출/모델학습자료자동등록0.

개인정보 최소수집·허용파일·임시보관/삭제안내,입력품질/충돌을표시한다. 추가자료가많다고정확도상승보장0. upload_begin purpose=personal_material와같은privateasset계층, public publish/기여보상경로로보내지않는다. 철회/삭제시개인생성결과의출처연계영향을표시한다.

## 11. 맞춤형 문제 생성·복습

경로 `/lab/school-record/custom`. 개인자료/기출source revision선택→범위/유형/난도/문항수→누락자료안내→견적/권한확인→비동기작업→검수결과→학습/복습. 개인자료가없으면가능범위를설명하고임의로교재본문을가져오지않는다.

생성중페이지이탈후jobID로복원,재진입이재생성이아님. provider_unknown은확인중,실패/반려는이유+동일 요청복구/새견적경로. 원문조건/정답검증미완료문항은학습용확정으로표시하지 않는다. 최종사용권한만료와성적/개인복습기록보존을분리한다.

## 12. 기여 포인트

경로 `/lab/school-record/points`. 총잔액·예약·사용가능·만료예정·적립근거/반대거래를구분한다. 원장목록은기간필터+cursor,각entry의기여/정책·사용처·정정사유를표시한다. 논술첨삭권잔액을섞지않는다.

기간권/프리미엄사용은usage_quote→금액/기간/범위/만료/취소조건확인→명시 동의→points_redeem. 자동전환/음수잔액/현금출금/양도0. 정책미설정은구매버튼비활성화와설명,가짜금액0. 실패/응답유실은동일request_id재조회, 새결제중복실행0.

## 13. 프리미엄 혜택·권한

경로 `/lab/school-record/premium`. 무료기출과프리미엄응용/맞춤범위를먼저명확히표시한다. 과목별체험·구독·point기간권의적용feature/과목/기간/quota와중복관계를설명한다. 수능·내신 통합 원칙은 반영하되 세부 상품범위/가격 확정 전 현재 상품이 있는 것처럼 표시하지 않는다.

가격/상품미확정은알림·정책검토안내수준이며실결제없음. 후속검증된스토어구매/restore는기존provider UI패턴을사용하고server verification후entitlement갱신. 만료/환불/회수이유,갱신관리·문의동선을제공한다. 학교기출무료접근·기존 성적·기존학습사실은구독종료로삭제하지 않는다.

## A–F 사용자 흐름과 분기

```mermaid
flowchart TD
  A2[2 성적 입력 / 3 사진 확인] --> A4[4 분석: 누락과 척도]
  A4 --> A5[5 전형 선택·공식 환산]
  A5 -->|근거 부족| A2
  B6[6 학교 선택·무료 검색] --> B7[원본/정답/해설 무료 열람]
  C7[7 촬영·private 업로드] --> C8[8 검수·권리·공개 분리]
  C8 -->|보완| C7
  C8 -->|승인된 가치 delta| F12[12 포인트 원장]
  B7 --> D9[9 응용 선택·권한/견적]
  D9 --> D11[검증된 문제·학습]
  E10[10 개인 자료·범위 확인] --> E11[11 맞춤 생성·검수]
  E11 --> D11
  F12 -->|명시 견적 동의| F13[13 프리미엄 권리]
  F13 --> D9
```

| 흐름 | 성공 조건 | 실패·취소·권한 변동 |
|---|---|---|
| A 입력→분석→대학 | 저장revision·동일scheme분모·공식rule와source고정 | 누락unknown/정정CAS비교·예측미검증은차단 |
| B 학교→검색→열람 | 올바른학교pair·occurrence·published exactrevision·무료다운로드 | 자료 없음/철회는정확한안내,유료대체강제0 |
| C 촬영→업로드→검수→보상 | private파일검사·기술/권리/개인정보·가치delta확인 | 제출성공≠공개/보상,보완revision·철회·분쟁 |
| D 기출→응용→학습 | premium또는trial/point동의·검증된문제/정답·제출receipt | 실패해제·latecallback차단·정답사전노출0 |
| E 개인자료→맞춤→복습 | owner/source허용·범위확인·검증결과·독립학습이력 | 계정전환/자료삭제/privatecache·기존 성적불변 |
| F 적립→프리미엄 | award멱등·가용잔액·명시quote·debit+grant원자확정 | 정책미정/잔액부족/만료는차단·논술Credit대체0 |

## UI 검증 계획·완료 정의

13화면 각각 loading/empty/partial/error/offline/권한만료/계정전환을prototype QA표로검증한다. 성적입력은소수점·키보드·학교검색·연속과목·뒤로가기초안확인,OCR는원본확대/페이지순서/셀누락/확인해제,분석은숫자읽기대안,생성은이탈/복원/재시도,points는이중탭/응답유실/영수증restore를검증한다. WEB키보드·APPscreenreader/200%에서행동이 동일해야한다.

Claude UI/UX 검토와 Owner 방향 검토는 후속 구현의 명시적 단계다. 이 문서와 기존 합성 APK 스크린샷만으로 13화면이 구현·실기기검수 완료됐다고 표시하지 않는다. 화면의 기술 ID·원장코드·DDL 구조는 사용자에게 의미있는 근거/오류복구 외에는 노출하지 않는다.

## 2028 대입 중심 화면 보완

[2028 독립 설계의 화면 계약](internal-lab-2028-design.md#6-기존-13화면에-적용할-uiux)을 기존13화면에 적용한다. 핵심은 대입연도/교육과정/내신척도를 분리한 context 확인, P·미수강·미이수·재이수 대조, 공식환산/지원조건/입결/예측 네 영역, 부분점수와 총점의 구분이다. 실제2028 입결·검증모델이 없으면 예측은 미제공 상태이며 유료혜택으로 해제된다고 표현하지 않는다. 과거9등급 입결은 별도 역사 자료다. Claude의 독립 UI/UX 결과 수령 후 실제 비교·통합하며 현재 교차 검증은 NOT_STARTED다.

## 대학 분석 화면의 특별전형 조건 표시

기존 대학 분석 화면에 [조건 분기와 수용 사례](internal-lab-2028-design.md#농어촌특별전형-조건-분기)를 연결한다. 일반/농어촌/기타 기회균형 선택 후 적용 revision·조건별 충족/불충족/추가 확인 필요·자가신고 여부를 표시한다. 농어촌 두 경로는 별도 카드로, 미래 졸업일까지의 유지 조건은 미완료 안내로 표현한다. 입력하지 않은 증빙을 불충족으로 표시하지 않는다. 원문 조건 펼치기와 누락 사실 수정 후 재평가 동선을 기존 화면 안에 두며 새 개인정보 증빙 수집 화면은 추가하지 않는다. Claude 독립 UX와 대조 전 최종 UI 구현 완료로 처리하지 않는다.


## 2026-12-12 소비자 UI 품질 개선

Owner는 Track A/B/C `04b98ff1`의 기능을 보존하고 소비자 화면 가독성 개선을 우선하도록 지시했다. 기존 13화면 설계를 다시 만들지 않고 실제 Flutter 페이지를 수정했다. 이 절은 과거 설계 단계 상태와 구분되는 구현 기록이다. [공통 규격](design-system.md#2026-12-12-내신-lab-소비자-화면-품질-개선), [실행 검증](internal-lab-phase0-20261212.md#ui-quality-runtime--2026-12-12).

### 화면별 개선 전후

모든 링크는 읽을 수 있는 독립 PNG다. before는 기존 커밋의 이미지 원본을 보존했고 after는 실제 Flutter 렌더다. 합성 데이터이며 대학/학과/점수는 검수 입력에 따른다. 시안의 예시 수치를 제품 데이터로 복제하지 않았다. 과거와 현재 fixture/스크롤 위치가 다른 경우 값 자체의 성능 비교로 해석하지 않는다. 등록 방식 선택은 기존 하단 선택창을 독립 페이지로 바꾼 것으로, 이전 독립 페이지 이미지가 없어 등록 진입 화면을 비교 근거로 제시한다.

| 화면 | 개선 전 | 개선 후 | 실제 변경 |
|---|---|---|---|
| 내신 홈 | [전](assets/internal-lab-ui-quality/before/integrated-home.png) | [후](assets/internal-lab-ui-quality/after/integrated-home-390.png) | 38sp 평균, 촬영 CTA, 대학·학교·인사이트 3영역 |
| 성적 등록 | [기존 등록 진입](assets/internal-lab-ui-quality/before/transcript-capture.png) | [후](assets/internal-lab-ui-quality/after/integrated-registration-390.png) | 촬영/사진/PDF/직접 입력을 독립 선택 페이지로 제공 |
| 다중 과목 입력 | [전](assets/internal-lab-ui-quality/before/integrated-batch.png) | [후](assets/internal-lab-ui-quality/after/integrated-batch.png) | 학기 1회 설정, 기본 입력·상세 펼치기, 필드16dp |
| 성적표 인식 결과 | [전](assets/internal-lab-ui-quality/before/integrated-ocr.png) | [후](assets/internal-lab-ui-quality/after/transcript-result-390.png) | 인식 과목 우선, 원본/설정 접기, 대조·확인 저장 게이트 유지 |
| 성적 분석 | [전](assets/internal-lab-ui-quality/before/integrated-analysis.png) | [후](assets/internal-lab-ui-quality/after/integrated-analysis.png) | 핵심 평균·학기 선 그래프·교과 비교 |
| 목표 대학 선택 | [전](assets/internal-lab-ui-quality/before/admissions-catalog.png) | [후](assets/internal-lab-ui-quality/after/admissions-catalog-390.png) | 검색 우선, 상세 조건 접기, 대학·학과·전형 위계 |
| 대학 환산 분석 | [전](assets/internal-lab-ui-quality/before/admissions-analysis.png) | [후](assets/internal-lab-ui-quality/after/admissions-analysis-390.png) | 교과 환산점수, 총점 아님 짧은 안내·근거 상세 |
| 시뮬레이션 | [전](assets/internal-lab-ui-quality/before/admissions-scenario.png) | [후](assets/internal-lab-ui-quality/after/admissions-scenario-result-390.png) | 결과 우선, 여백 있는 목표 입력·세부 항목 접기 |
| 취약점·개선순위 | [전 분석 내 목록](assets/internal-lab-ui-quality/before/admissions-analysis.png) | [후 목록](assets/internal-lab-ui-quality/after/admissions-priorities-390.png) | 실제 개선 효과 순위·등급 변화·점수 차이, 학습 연결 |
| 학교 기출 검색 | [전](assets/internal-lab-ui-quality/before/school-trackb-search.png) | [후](assets/internal-lab-ui-quality/after/school-search-390.png) | 간결한 필터·시험 행·무료 배지 |
| 기출 상세 | [전](assets/internal-lab-ui-quality/before/school-trackb-pdf-files.png) | [후](assets/internal-lab-ui-quality/after/school-detail-390.png) | 문제지/정답·해설 카드 분리·미리보기/다운로드 |
| 학습 인사이트 | [전](assets/internal-lab-ui-quality/before/learning-overview-360.png) | [후](assets/internal-lab-ui-quality/after/insight-390.png) | 오늘 시간·주간 실제 막대·목표·연속일·성적·학습 행동 |

추가 독립 화면: [교과 비교](assets/internal-lab-ui-quality/after/integrated-subjects.png), [인사이트 성적 변화](assets/internal-lab-ui-quality/after/insight-grade-390.png), [학교 공유](assets/internal-lab-ui-quality/after/school-upload-390.png), [검수 상태](assets/internal-lab-ui-quality/after/school-status-390.png).

### 접근성과 데이터 의미

360dp/390dp와 글자200%를 렌더했다. [홈200%](assets/internal-lab-ui-quality/after/integrated-home-200.png), [등록200%](assets/internal-lab-ui-quality/after/integrated-registration-200.png), [입력200%](assets/internal-lab-ui-quality/after/integrated-batch-200.png), [환산200%](assets/internal-lab-ui-quality/after/admissions-analysis-200.png), [PDF200%](assets/internal-lab-ui-quality/after/school-detail-360-200.png), [인사이트200%](assets/internal-lab-ui-quality/after/insight-200pct.png). 자동 키보드 viewport 검증: [성적 입력](assets/internal-lab-ui-quality/after/integrated-batch-keyboard.png), [시뮬레이션](assets/internal-lab-ui-quality/after/admissions-scenario-keyboard.png), [공유](assets/internal-lab-ui-quality/after/school-upload-360-keyboard.png). 물리 키보드/카메라 검증으로 간주하지 않는다.

200%에서 제목이 잘리거나 글꼴 상속이 빠지는 실제 렌더 문제를 수정했다. 큰 글자는 스크롤·줄바꿈을 허용하며 크기를 강제로 줄이지 않는다. 누적 평균과 최근 두 학기 변화의 범위를 문구로 구분했다. 누락 학기/학습 미기록은 0이 아니며, 교과 환산 성분은 전형 총점/합격 확률이 아니다. 공식 데이터 부족은 기존 차단/unknown 계약을 유지한다.

기존 성적 저장·정정·삭제·임시저장·계정 격리·OCR 대조/확인·가정의 원본 불변·기출 무료 PDF·학습 타이머 연결은 유지한다. 자료 공유의 권리·개인정보 동의는 숨기지 않았다. 비교 통계 공개 조건·결제 HOLD도 유지한다. 미완료 기능을 활성 버튼으로 추가하지 않았다. 실기기·Hosted·Owner 최종 시각 검수는 별도 범위다.


## 2026-12-12 기존 UI 위 공개 입결·5과목 검수 연결

기존 카드·테두리·그림자·하단탭을 유지했다. 대학분석 하단 ‘공개 입결 보기’에서 입학연도→농어촌 필터→당시 모집단위→지표/출처로 이동한다. 과거9등급/현재5등급 비교 불가와 충원순위 의미는 짧게 표시하고 상세 source·산출 한계는 펼침으로 둔다. 가천의 캠퍼스를 임의 연결하거나 2028가상합격선을 보여주지 않는다.

5과목 생성 검수 화면은 원본1개·1~2문항→준비완료→문제지/해설 각각 미리보기·다운로드·공유를 제공한다. 고정 fixture 난도·모델 의미검증 미실행·공개 게시 안 함을 표시한다. 실제 제품 기본 경로는 비활성, 리뷰 앱에서만 명시주입한다. [실제 화면·렌더·자료](internal-lab-phase0-20261212.md#official-public-data--2026-12-12).


## 2026-12-12 입시 확대 연결

실제공개모집/경쟁률막대·동일명칭연도추이와source상세를추가했다. 다른등급/환산산식비교는차단한다. 관심·지원·둘다·연결해제일정을구분하고숨김복원계약을유지했다. [구현·검증·미완료](internal-lab-phase0-20261212.md#admissions-expansion--2026-12-12).


## 2026-12-12 결과 중심 문구 정리

제품 `2d2b646d`. 공개 입결의 반복 안내 문단을 기존 ⓘ 상세보기로 이동하고, 공식 입결/9등급제 라벨과 농어촌 스위치를 사용했다. 모집인원·경쟁률·50%/70% 값을 두 열로 강조하고 글자200%에서는 한 열로 배치한다. 모집단위 선택은 굵게 유지하며 카드 경계·그림자와 숫자→그래프 순서를 적용했다. [390px 실제 화면](assets/lab-result-first-20261212/results-390-1x.png), [200%](assets/lab-result-first-20261212/results-360-2x.png).

환산/시뮬레이션은 교과 부분점수·예상 성적 라벨, 성적 입력은 짧은 입력 안내, 학습 추이는 척도·결측 라벨로 정리했다. 홈·성적 분석·학교 기출·학습 인사이트도 확인했으며 이미 접힌 기준/출처는 유지했다. 합성 검수자료 식별과 입력 검증·삭제 확인은 보존한다. Backend/SQL/원본/계산/그래프 비교 gate 변경0, 새 설명 시스템0.

기존 변경분 suite28 PASS, 성적/인사이트/기출 포함 suite29 PASS, 최종 입결 렌더6 PASS(겹치는 시험이며 합산하지 않음), 전체 Analyze PASS. 360/390px·글자200% 실제 Flutter 렌더9개 확인. WEB 검수판 갱신, 운영/Store 배포0. 전체 앱 공통 원칙은 [디자인 시스템](design-system.md#결과-중심-ui--2026-12-12-owner-결정)에 기록했다.


## 2026-12-12 일반 수험생 중심 입결 조회

제품 `b887aed3`. 앞 절의 농어촌 스위치는 후속 Owner 결정으로 제거했다. 기존 대학·캠퍼스 선택 경계를 계승하고 입결 화면에서 학년도→모집시기→전형 유형→세부 전형→모집단위를 선택한다. 기본 전체 전형, 전형 조건은 접힌 영역에 두며 상위 조건 변경 시 하위 선택을 초기화한다. 농어촌/기회균형은 공식 전형명 목록의 선택 항목이다. 데이터·환산 엔진·Backend 변경0. 모집단위·숫자 카드, 전형별/학과별 비교와 연도 추이 및 출처 상세를 보존한다.

분류 한계: 현 공식 추출 자료 중 `not_explicitly_resolved`, `교과/기타(원문전형명)`, `수능/실기(원문 미분리)`는 수시/교과/수능으로 추정하지 않는다. 화면은 모집시기/유형 미확인으로 표시하고 원본 분류를 상세에 보존한다. 확인된 종합은 학생부종합으로 표시한다. 완전한 유형별 조회 범위 확대는 기존 원문 분류 확인 작업에 남는다. 5/9등급 배지는 실제 comparison contract가 있을 때만 표시한다.

Flutter 변경분11 PASS(전체 기본값·농어촌 선택/전체 복원·출처·비교 gate·360/390px·200% 포함), Analyze PASS. 실제 공식 데이터 Flutter 렌더9개. [기본 화면](assets/lab-general-admissions-20261212/results-390-1x.png), [확대 글자](assets/lab-general-admissions-20261212/results-360-2x.png). WEB 검수판 갱신; 운영 배포0. 기존 LAB 다른 화면의 농어촌 기본 필터 없음 확인.

## APP94 수업 자료 20261216

기존 AI 응용 문제 설정에서 기준 시험지 바로 아래 ‘수업 자료 추가 (선택)’을 표시한다. 안내 문구는 “수업 프린트나 교과서 자료를 추가하면 시험 범위에 더 맞는 문제를 만들 수 있어요.”이다. 내신 LAB에서 수업 자료만으로도 진입한다. 유인물·프린트, 교과서, 학습 활동지, 부교재, 시험 범위 안내, 정답지를 사진 촬영·이미지·PDF로 첨부하고 저장 전 확인·삭제한다. 기본 실전 10문항, 범위 전체. 개인 업로드는 비공개이며 지급 안내가 없다. [검증 기록](internal-lab-phase0-20261212.md#app94-수업-자료-20261216).

## APP94 PDF 20261216

APP은 PDF 첫 장을 축소 렌더링한다. WEB은 여러 PDF 간 전환과 문제지·정답 해설 미리보기에 기존 뷰어를 사용한다. [검증 범위](internal-lab-phase0-20261212.md#app94-비공개-연결-20261216).

## 전 과목 20261218

[학교 기출 정책](decisions.md#app94-전-과목-기출-20261218). 활성 과목과 교육과정별 추천, APP 최근 성적 과목, 직접 입력을 병행한다. 과목명 필터와 시험지 보기·다운로드는 모든 교과 공통이다. APP 여러 파일은 상세에서 파일별 저장한다. 문제지·누락 페이지·정답지를 구분한다. AI 사용이 허용된 1단계 지원 문제지에만 응용 문제 만들기를 표시한다. 현재 판정은 국어·영어·수학, 공통 접두 및 Ⅰ·Ⅱ·1·2 표기까지다. 임의 학교 과목의 교과를 추측하지 않는다.

## 촬영 우선 20261218

APP94 기존 시험지 등록 화면의 촬영·사진·PDF 아래 실제 썸네일, 총 쪽수, 시험 정보를 표시한다. “시험지의 과목명과 시험 정보를 자동으로 인식해 드려요.” 등록 전 사진은 방향·밝기·대비 보정, 원근 보정 및 정리본은 기존 서버 검수 과정이다. PDF 첫 장 문자 위치를 우선하고 필요하면 성적표 기기 OCR을 사용한다. 상단 32% 내 15줄의 확인된 항목만 사용한다. 학교명은 NEIS 정확 일치 단일 결과일 때만 자동 연결한다. 프로필·선입력 우선, 다른 값은 선택 후보로 제공한다. 재촬영·재정렬 시 자동값만 초기화한다. 직접 입력 및 기존 확인 단계 유지. 본인 프로필 변경 없음.

## 문서 비교 20261218

촬영·추가 후 같은 등록 화면에서 원본, 스캔 보정, 필기 제거를 확대 비교한다. 기기 미리보기는 밝기·대비와 붉은색 완화 예시다. Worker 최종 출력과 다를 수 있다. 전체 등록 단위 스위치, 사진 재촬영, PDF 쪽 이동 및 제출 전 쪽 삭제를 지원한다. 동일 시험의 인쇄 하단 정보와 연속 쪽수가 모두 맞을 때 사진 순서를 제안해 적용한다. 수동 순서 수정과 직접 입력을 유지한다.

## 학원 교재 편집 20261218

[공통 엔진](internal-lab-system-spec.md#학원-교재-확장-20261218)을 사용하는 향후 학원·공부방·교육기관 WEB 설계다. 현재 구현은 보류한다.

1. 개인 또는 소속 기관과 사용 가능량을 확인한다. 학교·회차별 기출과 자체 수업 자료를 선택하고 수업용 허용 여부를 표시한다.
2. 시험 범위, 난이도별 비율과 객관식·서술형 수를 설정한다. 생성 전 총 문항 수와 예상 차감량을 확인한다.
3. 문항을 검색·선택해 수정, 교체, 순서 변경, 추가 생성한다. 확정한 문항은 유지한다. 기관 전용 문제은행에 판을 저장한다.
4. 제목·학원명·로고를 설정한다. A4 미리보기에서 지문·선지 분리, 수식·그래프 잘림, 문항과 정답 번호를 확인한다. 권한과 검증을 통과한 판에서 학생 문제지, 정답·해설지, 강사용 자료를 분리 출력한다.
