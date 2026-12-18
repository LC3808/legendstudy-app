# 내신 LAB API·RPC 상세 계약

**현재 연결 계약:** [통합 M1–2](internal-lab-phase0-20261212.md#integrated-milestone-12--2026-12-12)의 실제8RPC를 사용한다. 기존4RPC에 atomic save_batch와 draft get/save/remove가 추가됐다. 파라미터·오류·nullable·CAS·RLS는 후보 OpenAPI/SQL을 함께 검증했다. 아래42 API는 목표 명세이며 전체 구현 완료가 아니다.

**DESIGN ONLY / NOT_DEPLOYED / Owner 검토 후 구현.** [전체 아키텍처](internal-lab-system-spec.md) · [Dictionary](internal-lab-data-dictionary.md) · [화면](internal-lab-ui-spec.md). [OpenAPI3.1 JSON](design/internal-lab-openapi.json)의42 operation·125 component schema가 요청/응답 필드·필수값·nullable·enum의 기계 판독 원본이다. `servers: []`이며 배포된 endpoint를 주장하지 않는다. 기존 격리 `internal_grade_*`/`school_exam_*` RPC를 지금 교체하거나 호출하지 않는다.

## Transport·인증·직렬화

APP/WEB은 같은 `/v1/internal-lab/{operation}` POST JSON 계약을 사용한다. 조회도 이 버전에서는 일관된 JSON 요청으로 정의하며 HTTP method가쓰기권한을뜻하지 않는다. 서버 adapter의 SQL signature는 `il_{operation}_v1(p_request jsonb) returns jsonb`. DB function 본문·Edge route는 후속 구현이다. 새 schema를 Data API에 직접 expose하지 않는다. PostgreSQL 오류원문/SQL/학생값을 응답하지 않고 표준 Error로 매핑한다.

- `additionalProperties:false`로알수없는필드를거부한다. numeric는decimal로해석; 숫자문자열/NaN/Infinity/빈문자열대입거부. 선택nullable필드도Schema에required로명시된경우키는전송하고값을null로보낸다. 부분PATCH를추정하지 않으며변경은전체snapshot이다.
- UUID는정확형식, 날짜는ISO8601/UTC offset필수, timestamp서버기록·클라이언트발생일별도. coordinate는유한0..1·left<right/top<bottom·동일page와transform검증. 체크조건은JSONschema와DB/RPCsemantic검증둘다적용.
- actor는검증된JWT의auth.uid()로파생하고bodyuser_id는허용하지 않는다. active account/service_allowed·tenant소유권을모든private object와nestedmanifest에검사한다. user_metadata·client entitlement flag는권한근거아니다. 단기URL발급/worker완료시에도재확인한다.
- guest는verified catalog·공식전형/입결·공개무료기출만. exam_content는게스트무료원문 또는entitled 생성물/학습모드로분기한다. public content권리와premium권한은모두필요하다. 연구/scoped review/worker/billing 요청은일반JWT로그인만으로허용되지않는다.
- worker/billing endpoints는내부네트워크/서버자격+scope검증대상이며공개라우팅에서차단한다. role별EXECUTE allowlist, PUBLIC/anon grant0, empty search_path. 연구역할은별도dataset grant와governance 상태가필수다.

## 멱등성·동시성·페이지네이션

Mutation은 request_id(UUID) 필수. `actor_scope + operation_version + request_id`가키다. 입력은canonical JSON(normalized decimal/정렬, semantic order보존)hash. 같은 key+같은hash는기존result ref; 다르면409 IDEMPOTENCY_CONFLICT. 삭제된result는410 RECORD_DELETED이며복원/재지급0. receipt에는학생원문·OCRtext·rawreceipt없음. 네트워크실패는같은request_id로재시도, 실제입력 수정은새request_id. 버튼중복/WEB·APP동시에도동일규약이다.

정정/상태변경은expected_revision 정수필수·NULL거부, 최초create는0. `UPDATE ... WHERE revision=expected`/rowlock로단일승자. 동일학생의여러학기batch는stableUUID순으로잠금해교착을피한다. lock경쟁은bounded timeout후retryable오류. 존재하지만타인인객체는NOT_FOUND로통일하여열거를막는다. transaction범위밖파일/provider작업은outbox/검수checkpoint로진행하고DB결과와한 트랜잭션인것처럼표시하지 않는다.

목록은30기본/max100 keyset. cursor는서버서명payload(resource/filter hash/tenant/sort tuple/expiry), 다른필터·tenant재사용은CURSOR_INVALID. sort는created_at,id 고정(desc), 학교검색은우선학교bucket과동일tie-breaker를cursor에고정한다. 사용자식별자/학생값을가독성cursor로노출0. total_count전수계산을필수응답으로두지않는다. cursor없는첫요청은새querysnapshot; 삭제/철회된자료는다음page에서제외하고복원하지 않는다.

## Operation 매핑

아래 response type은 OpenAPI components의 동일이름이다. 공통401/403/404/409/410/422/429/503오류는모든해당operation에적용한다. 지정된오류목록은추가domain오류다.

| Operation / RPC suffix | 권한 | Mutation | Request → Response schema | 추가 오류 | 원자 경계/조회 의미 |
|---|---|---|---|---|---|
| `catalog_list` | guest | read | `catalog_listRequest` → `catalog_listResponse` | 공통 | tenant/filter-bound keyset |
| `transcript_save` | owner | request_id | `transcript_saveRequest` → `transcript_saveResponse` | SCHEME_CONTEXT, UNRESOLVED_CELLS, CONTEXT_CONFLICT | lock transcript; owner+revision; validate all rows; append context/snapshot/courses; advance head; receipt atomically; no partial rows |
| `transcript_list` | owner | read | `transcript_listRequest` → `transcript_listResponse` | 공통 | tenant/filter-bound keyset |
| `transcript_delete` | owner | request_id | `transcript_deleteRequest` → `transcript_deleteResponse` | 공통 | lock container; erase course/revisions/scenarios/derived refs; tombstone; file erase outbox; receipt |
| `grade_analysis` | owner | read | `grade_analysisRequest` → `grade_analysisResponse` | 공통 | 권한·정확 revision 검증 후 typed projection |
| `scenario_save` | owner | request_id | `scenario_saveRequest` → `scenario_saveResponse` | 공통 | owner base check; immutable scenario revision; exclude actual projections |
| `admission_routes` | guest | read | `admission_routesRequest` → `admission_routesResponse` | 공통 | tenant/filter-bound keyset |
| `official_outcomes` | guest | read | `official_outcomesRequest` → `official_outcomesResponse` | 공통 | tenant/filter-bound keyset |
| `admission_convert` | owner | request_id | `admission_convertRequest` → `admission_convertResponse` | RULE_UNVERIFIED, SOURCE_WITHDRAWN, INCOMPLETE_INPUT, SCHEME_NOT_SUPPORTED | read immutable input+rule; deterministic calculation; append derived result+receipt; insufficient input returns score null, no invented result |
| `admission_predict` | owner | request_id | `admission_predictRequest` → `admission_predictResponse` | MODEL_NOT_APPROVED, COHORT_NOT_SUPPORTED, INSUFFICIENT_EVIDENCE | default OFF; verify cohort/scheme/track/validation/privacy; never infer from formula or official cutoff alone |
| `upload_begin` | owner | request_id | `upload_beginRequest` → `upload_beginResponse` | FILE_LIMIT, UNSUPPORTED_MIME | private session+assets+items+receipt; 20MB each/80MB total/40pages exams, transcript20; provider signed URL after commit renewed safely |
| `upload_finish` | owner | request_id | `upload_finishRequest` → `upload_finishResponse` | HASH_MISMATCH, FILE_INCOMPLETE | verify actual object bytes/mime/hash/pagecount; quarantine then enqueue extractor; no public state |
| `upload_list` | owner | read | `upload_listRequest` → `upload_listResponse` | 공통 | tenant/filter-bound keyset |
| `upload_status` | owner | read | `upload_statusRequest` → `upload_statusResponse` | 공통 | 권한·정확 revision 검증 후 typed projection |
| `upload_withdraw` | owner | request_id | `upload_withdrawRequest` → `upload_withdrawResponse` | 공통 | freeze access; invalidate publication/derived; reward review; outbox object/cache cleanup |
| `source_review` | scoped_reviewer | request_id | `source_reviewRequest` → `source_reviewResponse` | SELF_REVIEW_FORBIDDEN, ROLE_SCOPE | scoped current grant; contributor != reviewer; evidence same source; append event + source version CAS |
| `source_publish` | publisher | request_id | `source_publishRequest` → `source_publishResponse` | REVIEW_INCOMPLETE, RIGHTS_REVOKED | all required reviews incl technical/answer; redacted derivative; append publication; outbox search/reward delta |
| `exam_search` | guest | read | `exam_searchRequest` → `exam_searchResponse` | 공통 | tenant/filter-bound keyset |
| `exam_content` | guest_or_entitled | read | `exam_contentRequest` → `exam_contentResponse` | CONTENT_NOT_VERIFIED, CONTENT_WITHDRAWN, ENTITLEMENT_REQUIRED | 권한·정확 revision 검증 후 typed projection |
| `exam_download` | guest | read | `exam_downloadRequest` → `exam_downloadResponse` | PUBLICATION_WITHDRAWN | 권한·정확 revision 검증 후 typed projection |
| `usage_quote` | owner | read | `usage_quoteRequest` → `usage_quoteResponse` | POLICY_UNCONFIGURED, NOT_ELIGIBLE, BALANCE_LOW | 권한·정확 revision 검증 후 typed projection |
| `generation_request` | owner | request_id | `generation_requestRequest` → `generation_requestResponse` | QUOTE_EXPIRED, BUDGET_EXCEEDED, TRIAL_USED, ENTITLEMENT_EXPIRED, SOURCE_NOT_ALLOWED | lock trial/account/grant; recheck rights+policy+quote; reserve usage/points/budget and create job+inputs+outbox+receipt atomically |
| `job_status` | owner | read | `job_statusRequest` → `job_statusResponse` | 공통 | 권한·정확 revision 검증 후 typed projection |
| `job_cancel` | owner | request_id | `job_cancelRequest` → `job_cancelResponse` | ALREADY_FINALIZED | lock state; cancel/fence; release reservation once; provider unknown reconciliation separate |
| `practice_start` | owner | request_id | `practice_startRequest` → `practice_startResponse` | ENTITLEMENT_REQUIRED | verify accessible exact content+answer; pin both; return question only, no answer |
| `practice_submit` | owner | request_id | `practice_submitRequest` → `practice_submitResponse` | 공통 | owner+started; server answer validation; submit once; outbox learning event; never UPDATE mock exam results |
| `points_balance` | owner | read | `points_balanceRequest` → `points_balanceResponse` | 공통 | 권한·정확 revision 검증 후 typed projection |
| `points_ledger` | owner | read | `points_ledgerRequest` → `points_ledgerResponse` | 공통 | tenant/filter-bound keyset |
| `points_redeem` | owner | request_id | `points_redeemRequest` → `points_redeemResponse` | QUOTE_EXPIRED, BALANCE_LOW, POLICY_UNCONFIGURED | lock account+lots; signed quote; append debit allocations+grant+receipt atomic |
| `trial_claim` | owner | request_id | `trial_claimRequest` → `trial_claimResponse` | TRIAL_USED, POLICY_UNCONFIGURED | same generation_request transaction with funding=trial; no isolated claim without job; unique user+trial_subject |
| `entitlements` | owner | read | `entitlementsRequest` → `entitlementsResponse` | 공통 | 권한·정확 revision 검증 후 typed projection |
| `subscription_event` | billing_worker | request_id | `subscription_eventRequest` → `subscription_eventResponse` | UNVERIFIED_PROVIDER_EVENT | trusted adapter revalidates signed receipt server-side; unique provider event; append event+grant/revoke+outbox; public client cannot call |
| `research_stage` | research_importer | request_id | `research_stageRequest` → `research_stageResponse` | DATASET_HOLD, CONSENT_NOT_APPROVED, IDENTITY_CONFLICT | default HOLD; accepted only after governance gate; source and every participant/term scoped; staged rows never student DB |
| `research_validate` | research_importer | request_id | `research_validateRequest` → `research_validateResponse` | 공통 | deterministic schema/identity/coverage/source/weighted checks; no OCR reprocessing in current phase |
| `research_promote` | research_importer | request_id | `research_promoteRequest` → `research_promoteResponse` | DATASET_HOLD, UNRESOLVED_CELLS, IDENTITY_CONFLICT | lock dataset+participant-term in stable order; entire batch atomic; append immutable terms/courses; manifest receipt; no auth mapping |
| `research_history` | research_reader | read | `research_historyRequest` → `research_historyResponse` | 공통 | tenant/filter-bound keyset |
| `research_erase` | research_importer | request_id | `research_eraseRequest` → `research_eraseResponse` | 공통 | dataset rights+deletionauthority; block first; delete outcomes/transcripts/private raw; propagate training manifest invalidation |
| `worker_claim` | worker | request_id | `worker_claimRequest` → `worker_claimResponse` | 공통 | FOR UPDATE SKIP LOCKED ready job; new fencing token/lease; pin provider adapter; no auth user role |
| `worker_complete` | worker | request_id | `worker_completeRequest` → `worker_completeResponse` | STALE_LEASE, ACCOUNT_PENDING, RIGHTS_REVOKED | lock job+reservation; token/state/account/rights/version; validate output; commit verified result+usage or release; unknown hold/reconcile; late completion no double charge |
| `upload_map` | scoped_reviewer | request_id | `upload_mapRequest` → `upload_mapResponse` | IDENTITY_CONFLICT ROLE_SCOPE | Lock upload; require verified Catalog mapping and same-owner assets; exact occurrence key match or explicit new occurrence; append source/item links; set mapped atomically. |
| `research_applications_list` | research_reader | read | `research_applications_listRequest` → `research_applications_listResponse` | ROLE_SCOPE | Dataset purpose/retention/access scope and participant ownership; no auth-user linkage. |
| `research_outcomes_list` | research_reader | read | `research_outcomes_listRequest` → `research_outcomes_listResponse` | ROLE_SCOPE | Same subject/application event history with corrections and actual registration distinct. |

## 오류·복구 표

| HTTP | code | 의미·클라이언트 행동 |
|---|---|---|
| 400 | INVALID_REQUEST, CURSOR_INVALID | schema/알수없는필드/잘못된cursor; 입력 수정 후 새요청 |
| 401 | AUTH_REQUIRED, SESSION_EXPIRED | 재인증; 이전owner초안·cache 자동적용0 |
| 403 | ACCOUNT_PENDING, ROLE_SCOPE, DATASET_HOLD, RIGHTS_REVOKED | 계정/연구목적/권리/역할차단; 자동우회·자동과금0 |
| 404 | NOT_FOUND | 존재하지 않음 또는타인 자료; 소유권추론0 |
| 409 | REVISION_CONFLICT, IDEMPOTENCY_CONFLICT, IDENTITY_CONFLICT, STALE_LEASE | 최신revision재조회/원본비교; 자동덮어쓰기0. worker stale결과 폐기/격리 |
| 410 | RECORD_DELETED, PUBLICATION_WITHDRAWN, CONTENT_WITHDRAWN | 원천/권리삭제; 캐시invalidate·원본fallback도권리재확인 |
| 422 | SCHEME_CONTEXT, COHORT_REVIEW_REQUIRED, UNRESOLVED_CELLS, INCOMPLETE_INPUT, HASH_MISMATCH, FILE_LIMIT | 오류field path/reason, 숫자·자료보정추측0; draft보존 |
| 429 | RATE_LIMIT, BUDGET_EXCEEDED | Retry-After, 비용상한·동시작업제한; 새요청남발0 |
| 503 | POLICY_UNCONFIGURED, RULE_UNVERIFIED, MODEL_NOT_APPROVED, INSUFFICIENT_EVIDENCE | 기능준비/근거 부족; 가짜점수·확률·금액표시0 |
| 503 | TRANSIENT_UNAVAILABLE | retryable=true인known DB/네트워크실패만동일 요청재시도; provider_unknown은Job상태로보존 |

Error는 code,message_key,field_errors[{path,code}],retryable,correlation_id,current_revision?만포함한다. 다른owner행내용/currentrevision은반환하지 않는다. 발생시각/작업ID는민감본문없이서버관측에연결한다.

## JSON 의미와 API별 추가 invariant

1. Transcript save: 한snapshot에는한학생/학기만,source 사진이면all_cells_compared·same_student_term true와미해결cell0. correction은입력context/current필드로과거snapshot을덮어쓰지않음. context curriculum과모든scheme/subject일치·복합FK소유권·500course상한검사. manual은사진대조가없는self_reported이며 externally_verified는scoped검수없이지정불가. raw OCR text는CourseFacts에필드자체가없다.
2. CourseFacts: weight_kind↔weight NULL쌍, rank5≤5/rank9≤9/achievement rankNULL, 원점수≤알려진만점, scheme별허용field와분포검증. completion=not_taken 성적값NULL. 명칭중복course_key는거부하되서로다른검수occurrence의동일명칭은합치지않는다.
3. Admission: as_of시점에알수있던입력과공식revision만. conversion은score와eligibility/CSAT를독립반환. 충분조건 없으면score null+missing. prediction gate실패는확률null을정상추천처럼반환하지 않고정형오류. official cutmetric의population·단위·scheme이일치하지 않으면단순차이/백분위생성0.
4. Upload: begin은unresolved metadata를private session에저장한다. 원본의subject_revision_id미정은NULL+subject_label로유지; finish파일검증이성공해도quarantined다. 검수자가명시mapping해확정시험occurrence/source revision에연결하기전mapped0. signed uploadURL은clienthash를검증증거로간주하지 않으며서버가실제바이트재검사한다. 업로드재시도는같은slot/newshortURL, 기존파일overwrite0. transcript20page와exam40page제한구별.
5. Content manifest: Block은one kind only. text/latex는text필수, image/graph는승인asset/page+region+alt_text, table은row/col/span양수·중복셀/겹침검사; 그래프수치/수식/공통지문이없으면verified0. `content_links` targetscope와owner는부모와같거나검수된공개원천이어야하며private→다른owner/공용공개방향누출0. public_pool 생성은scoped curator/worker만요청가능; 일반사용자 generation_request는private scope만허용한다.
6. 무료문제 read는원본추출콘텐츠, premium_generated는별도feature. API가허용본문만구성하고정답/해설을practice_start에함께보낸뒤UI로가리는구현금지. source_review는공식source검수command; 생성물의사람검수는같은review_events를쓰는내부quality adapter계약(아래)으로행한다.
7. quote: 서버저장/서명quote_id/hash는user/feature/scope/source/input/policy/funding/amount/expiry에묶인다. consent_to_charge=false이면points실행0. trial_claim은generation_request의funding=trial원자alias이며아무job없는단독예약0. entitlement scopeUUID는policy definition의명시scope registry key이며서버resolver가과목/수능분류를검증; UUID값만으로권한부여0.
8. research: staged와promoted를DB별테이블로무조건복제하지 않고batchstate+불변원본/확인행snapshot으로분리한다. row누락/0/미이수/학기미확보를구별. dataset 승인·수집근거·retention·역할없으면HOLD. 동일학기충돌을last-write-wins로처리하지 않음. identity matching은명시participant key만. batch≤1,000rows/body≤1MB를넘으면서명된분할manifest;전체publish는reviewedbatch단위.
9. usage/job: result/success는server검사만확정. client가point delta·policy금액·claim consumed·provider cost를보내어직접ledger변경0. worker cost는검증된provider binding+보고basis로만기록. 늦은토큰/다른job/source hash/만료권리결과는정상완료거부.

## 내부 adapter 계약

- `ContentQuality.review(content_revision_id, expected_revision, kind, verdict, evidence_refs, actor_scope, request_id)` → review event ID. owner/contributor 자기승인0, exact manifest hash·checker revision고정, public publication과구분. 출력accepted면worker_complete가최신권리/검수를재검사한다. 기존논술HumanQuality의다른rubric/학생답안에저장하지 않는다.
- `CatalogResolver.resolve(kind, source_scope, raw_label, revision)` → verified match 1개 / ambiguous candidates / unknown. fuzzy매칭자동병합0.
- `Extractor.extract(source revision, adapter kind, config revision)` → content candidate+page regions+issues+source identity. 수능/내신/논술input구조를adapter밖에서강제로통합하지 않는다.
- `RuleEngine.compile/evaluate` → AST validation 또는typed Conversion. 모든연산·반올림stage·select_top tie_policy와최대complexity는[아키텍처I](internal-lab-system-spec.md#i-admission-rule-engine과-예측-gate)를따른다.
- `BillingVerifier.verify(provider_event_reference)` → 검증된event/SKU/기간/원거래key. 기존billing provideradapter를확장하되rawreceipt는private검증경로에서만처리,새subscription_event에저장하지 않는다. restore는기존provider복원조회→verify→subscription_event→entitlements순서;point/논술credit로대체지급0.
- `Lifecycle.freeze/erase(scope, aggregate, request_id)` → 접근차단→업무fence→위상순삭제→object/outbox확인. 실패한파일삭제를성공ACK하지 않는다. 연구dataset과authaccount 삭제정책을혼동하지 않는다.

## 단일 transaction 및 이벤트 계약

이벤트 envelope v1: event_id UUID, event_key string UNIQUE, kind allowlist, aggregate_type,aggregate_id,aggregate_revision,occurred_at,recorded_at,actor_scope,correlation_id,payload_schema_version, minimal payload. RAW 성적·학생명·답안·prompt·secret없음. 소비자는event_key별멱등처리, 순서뒤바뀜은aggregate revision/effective time로해결한다. retry는bounded backoff; dead-letter는새businessevent를발급하지 않고같은 key로복구한다.

주요event: TranscriptConfirmed/Corrected/Erased, SourceReviewCompleted, PublicationChanged/Withdrawn, ContributionValueApproved, JobVerified/Failed, UsageCommitted/Released, EntitlementChanged, ResearchBatchPromoted/Erased, PracticeSubmitted. 배지/알림은기존서버정책이소비여부를결정하고이번spec이새지급승인을대신하지 않는다.

데이터삭제·권리회수와AI완료의경쟁에서는같은account/source aggregate를잠그고삭제차단상태를먼저검사한다. DBtransaction성공→outbox전달→외부ACK의각단계를구분한다. exactly-once외부전송을약속하지 않고at-least-once+idempotent consumer로정확한business effect를만든다.

연구 stage의 participants/cohort_definition, terms, applications, outcomes는 별도 배열이며 비어 있는 배열은 미확보를 뜻하고 불합격/미등록을 생성하지 않는다. 모든 participant/application_key/source_asset은 같은 dataset으로 검증한다. cohort 정의는 dataset 단위로 고정하고 혼합 반입을 거부한다. 네 section 전체를 같은 manifest/검수/promote transaction으로 묶는다. research history와 applications/outcomes 조회는 각각 독립 keyset이며 이를 한 cursor로 임의 병합하지 않는다.


## Rule AST 기계 계약

[DSL v1 JSON Schema](design/internal-lab-rule-v1.schema.json)와 [합성 규칙/입력/기댓값](design/internal-lab-rule-synthetic.json)을 제공한다. 각 node는 고유 id/op/정확한 개수의 args/해당 op에만 허용한 params/source_locator다. 21개 연산 variant 이외는 거부한다. compile은 참조된 node 존재·DAG·깊이32·타입·허용 field·official tie-break·source locator를 검사한다. `ref/filter/select_top`은 course set, `weighted_mean/sum/lookup/arithmetic/round`는 exact decimal 또는 unknown, `compare/and/or`은 tri-state, `if`는 조건이unknown이면출력도unknown이다. division0·빈대상·알수없는lookup은unknown이며0을생성하지않는다. `min/max/and/or`의다항목은명시binary tree로표현한다. missing 검사를 unknown node/compile field validation으로 처리하고 arbitrary 코드 실행 node는없다. 합성1.90은공식대학환산값이아니다.

CourseFacts의 subject_group_label/category_label은 공식 과목 매핑 전에도 원문 의미를 보존한다. 공식 group/category는 verified subject revision으로만 판정하며, 문자열만 보고 자동 합산/과목 통합하지 않는다. 연구 entry_year는 미확보 시 NULL이고 대입 cohort에서 역산하지 않는다.

## 2028 추가 API 계약과 DSL v2

[독립 설계](internal-lab-2028-design.md)의 4개 분석 경계와 부분 결과를 적용한다. 총42개 operation을 유지하고 schema는125개다. 기존 Rule v1은 보존하며 새28연산 [v2](design/internal-lab-rule-v2.schema.json)의 `scope`와 행 변환을 별도로 검증한다. all/any는 행의 calc_selected tri-state를 집계한다. empty set은 자동 충족이 아니라 unknown, all은 false 우선·나머지 unknown 전파, any는 true 우선·나머지 unknown 전파, not(unknown)=unknown이다. 필수 응시영역은 선택영역 집계 전에 검사한다.

DB JSON 계약 매핑: assessment_scheme_revisions.definition→RecordingDefinition, credit_policy→CreditPolicy, course_results/research_course_results.recording_context→RecordingContext, admission_rule_revisions.applicant_scope→ApplicantScope, coverage→RuleCoverage, official_outcome_statistics.comparison_contract→OutcomeComparisonContract. 모든값은 서버 source/권한/적용범위를 추가 확인한다. reference로 연결된 실제 input snapshot의 학교 유형·추천·농어촌 판정 등은 verified/self_reported/unknown을 구별하고 자료 없는 자격을 추측하지 않는다.

Csat2028Snapshot은 기존 수능 adapter의 내부 DTO다. 별도 수능 사용자 DB를 만들지 않는다. source_kind=actual/mock는 같은 소유자의 검증된 occurrence/revision 필수, scenario만 occurrence NULL 가능하다. 중복 area·필수응시 누락·영역별 허용 score type은 adapter semantic 검사에서 거부/unknown 처리한다. 한국사·영어 등 절대평가 영역의 표준점수/백분위를 임의 생성하지 않는다.

Conversion.score는 complete에서만 전체 정의된 점수다. 부분 계산은 components로 제공하고 전체 score=NULL. 상태·근거·입력 revision·source stage는 APP/WEB 동일하다. 이 응답 확장은 아직 미배포 설계이며 기존 운영 RPC를 교체하지 않았다.

RecordingDefinition.applies_to의 필드끼리는 AND, 같은 배열의 값끼리는 OR, 빈 배열은 그 축 제한 없음이다. curriculum·효력·실제 편제 및 모든 필수 context가 확인되어 정확히 하나의 프로필로 판정돼야 한다. 복수 일치는 정렬 우선승리가 아니라 SCHEME_CONTEXT, 미상은 확인필요다. 학기 중 규정 변경의 적용례가 불명하면 오늘 날짜로 대입하지 않는다. 검수자는 소인수/공동교육과정 같은 예외가 일반 프로필과 중복되지 않도록 범위를 구성한다.

v2 outputs.components는 공개 가능한 부분 계산 node를 명시적으로 export한다. coverage의 rule_output은 score/eligibility/csat_minimum 또는 이 components의 export key로만 해석하며 내부 임의 node 접근은 금지한다. 최종총점이 미정이면 outputs.score는 unknown, parts만 값이 있다. reference validator는 schema/DAG/scope 일부를 확인하며 실제 compiler의 타입·필드 가용성·출처 검수는 후속 구현 조건이다.

## 특별전형 조건 결과의 해석

[2028 자격 clause 상세](internal-lab-2028-design.md#농어촌특별전형-조건-분기)를 기존 조건 평가와 input manifest 계약에 적용한다. 조건별 3값(true/false/unknown), 증거 신뢰도(verified/self_reported/unknown), 평가기간/기준일·미래 유지 의무를 구별한다. 경로 OR와 공통/제외조건 AND, 세칙 미공개는 지원조건 결과에 드러나야 하며 환산점수에 섞지 않는다. 이번 보완은 HTTP operation/물리 Schema 변경이나 런타임 구현을 뜻하지 않는다. source revision 불명확·신뢰도 소실은 X05 교차검증 차단 항목이다.

## Follow-up executable contracts — 2026-12-12

이번 증분의 실행 기준은 `supabase/candidates/internal_admissions_phase1/scenario.sql`과 실제 Dart repository다. 과거 설계용 OpenAPI 전체가 운영에 설치되었다는 뜻이 아니다.

| RPC | 정확 요청 | 응답 |
|---|---|---|
| `internal_admissions_scenario_list` | `p_catalog_id:uuid` | 본인 계획 DTO 배열 |
| `internal_admissions_scenario_save` | `p_id:uuid, p_expected:int, p_request:uuid, p_catalog_id:uuid, p_payload:object` | 저장 revision DTO |
| `internal_admissions_scenario_remove` | `p_id:uuid, p_expected:int, p_request:uuid` | void |

`p_payload`의 정확한 키는 `title`(trim 후1–60자), `scenario`, `csat`다. 뒤의 두 값 중 적어도 하나는 있어야 하며 기존 typed 시뮬레이션 입력을 재사용한다. 사진·raw OCR·임의 metadata를 넣지 않는다. DTO는 `id, revision, catalog_id, catalog, payload, baseline_revisions, created_at, recorded_at`이고 기준 실제 성적은 서버가 읽은 `{id,revision}` 목록만 참조한다. 실제 성적 수정 RPC를 호출하지 않는다. catalog별 본인 활성 계획은 하나이며 수정은 CAS, 네트워크 결과 불명은 같은 request/payload 재시도, 충돌은 재조회 후 사용자 수정이다. 삭제된 계획의 이전 저장 응답은 부활하지 않는다. Catalog/규칙 변경·기준 성적 변경은 복원 후 재계산·확인 대상으로 표시한다.

권한은 기존 JWT 사용자·`account_service_allowed() IS TRUE`와 본인 RLS다. NULL lifecycle은 거부한다. catalog/goal 기존 RPC도 동일한 NULL 경계를 보강했다. 알려진 오류는 `REVISION_CONFLICT`, `REQUEST_REUSED`, `RECORD_DELETED`, `CATALOG_NOT_FOUND`, `SCENARIO_ALREADY_EXISTS`, typed payload 오류이며 다른 사용자 행을 반환하지 않는다.

기존 Python 환산 service의 HTTPS proxy 뒤 loopback listener는 APP bearer와 WEB bearer에 동일 dispatch를 사용한다. `--web-origin`으로 승인된 정확 HTTPS Origin만 허용하며 기본은 WEB 허용0이다. OPTIONS는 Auth/DB를 읽지 않고 POST만 허용한다. Host·JSON·100KB·bearer·중복헤더/JSON키를 검사하며 응답은 no-store다. 로컬 검증은 실제 운영 TLS/proxy/Auth/탈퇴 검증을 대체하지 않는다.

학교 응용문제의 `/school-generation/catalog`, `/jobs`, `/jobs/{id}/{status|run|result|retry}`는 **격리 합성 검수 어댑터의 POST 경로**다. 실제 서비스 API 공개·프리미엄 권한 활성화가 아니다. 기존 LAB Worker를 재사용하고 결과 manifest에 원본/content/rights revision, 검증기 버전, 각 PDF role/hash/page/size를 고정한다. `question`과 `answer_explanation`은 별도 PDF이며 공유 직전에 최신 원본 권리를 다시 확인한다. production queue/RPC·승인된 provider 연결은 별도 미완료 범위다.


## 2026-12-12 실제 공개 입결·운영 capability delta

기존 `internal_admissions_analyze` 응답에 `public_history` v2를 추가했다. `routes`와 `sources`(공식URL/SHA)를 공통 사전으로 보내고 `metric_rows`는 `[routeIndex, metricKey, value|null, valueStatus, sourceIndex, section, tableIndex, rowIndex, columnIndex]`, `metric_units`는 지표 단위 사전이다. Flutter에서 원문 전형·모집단위·연도·locator를 복원한다. 실제 같은 대학ID+캠퍼스만 반환, 현재 학생 성적은 history화면에 전달하지 않는다. 2028 성적과 과거9등급 입결의 직접 비교·확률은 unavailable. 별도 DB/RPC를 만들지 않았다. 서울3788지표의 응답545122bytes 검증; 전 대학 무제한 응답을 허용한다는 뜻은 아니다.

운영 후보의 `internal_lab_capabilities()`는 인자없음·개인정보없는 JSON, revision20261212.1과 grades/targets/school_exams/personal_insights/admissions_analysis/peer_comparison/ai_generation이다. 기본false, peer/AI상수false. production 환산 Gateway는 호출자JWT로 매요청 확인하며 `admissions_analysis is true`만 통과한다. 미설치/실패/누락/문자열true/숫자1은 HTTP503 FEATURE_DISABLED, preflight는Auth호출없음. 기존 RLS/회원탈퇴검증은 별도로 유지한다.

5과목 격리 검수는 기존 `/school-generation/*`을 유지하면서 `/school-generation/v2/*`를 사용한다. 동일 owner/job/content/PDF계약, `scope=authored_subject`, 난도standard·1~2문항, production_ready=false와 model_semantic=not_run을 반환한다. 이는 실제 유료/운영 route가 아니다. [실제 코드·검증·미완료](internal-lab-phase0-20261212.md#official-public-data--2026-12-12).


## 2026-12-12 입시 확대 연결

schema3 public_history는metric_rows[9] comparison_contracts, [10] nullablePDFpage를전송한다. 가천nullcampus는history자동연결금지. catalog.scope_level/campus_display_label/next_semester_supported를APPWEB공유,단국rank9미지원future는명시차단한다. [구현·검증·미완료](internal-lab-phase0-20261212.md#admissions-expansion--2026-12-12).

## APP94 수업 자료 20261216

기존 school_exam_begin_upload/finish_upload와 private Storage를 사용한다. lesson은 교과와 파일 순서별 kinds만 필요하며 학교·시험 정보를 요구하지 않는다. 비공개 원본은 계정 및 등록 시점과 연결한다. 파일·유형·순서별 불변 버전, 수정 시 신규 묶음, 과거 소속 변경 영향 없음. 학습 자료이며 성적·입시 이력이 아니다. 공개 Registry 연결·기여 이벤트·공개용 복사 없음. 철회 시 기존 정리 큐를 사용하며 결합 작업도 제거한다. OCR과 분석은 파생 데이터다.

school_exam_request는 p_id 또는 p_lesson 중 하나 이상 필요하다. 기존 기출 단독 호출과 호환한다. 수업 자료 권한·기술 검증·개인정보 확인·AI 동의는 실행 전에 다시 점검한다. 최초 접수는 hold. 분석 캐시 저장 훅은 검증된 단일 자료 전체 범위만 대상으로 한다. 같은 버전·해시·정책에서만 참조하고 결합 분석은 공용 캐시에서 제외한다. 실운영 실행기와 후처리 훅 배선은 미완료.

## APP94 비공개 검수 20261216

[검수 패키지와 복구 절차](https://github.com/LC3808/legendstudy-app/tree/f0820a9a/supabase/candidates/school_exams_phase1). private_pilot.py는 두 검수 계정용 SQL만 생성한다. process_scan.py는 비공개 원본을 읽어 review_pending까지 처리한다. 공개 권한·개인정보 확인과 정리본 버전 및 SHA256 일치 후 publish_reviewed를 사용한다. 개인 자료는 allow_private_analysis로 별도 처리한다. worker.deliver는 허가된 출처와 실행 범위, 이용권을 검사한다. fixture는 모의 전송만 사용한다. 운영 적용 대기.

## APP94 운영 적용 20261216

[member_release.py](https://github.com/LC3808/legendstudy-app/blob/932ce62d/supabase/candidates/school_exams_phase1/member_release.py) 출력으로 app94_school_exam_members 적용 완료. 재적용 금지. RLS 테이블 7개, 비공개 버킷 3개, 익명 검색 불가, 별도 pilot 함수 없음. 기존 회원 접근 정책을 사용한다. 합성 자료 공개를 차단한다. [검증과 한계](internal-lab-phase0-20261212.md#app94-회원-연결-20261216).

process_scan.py --check에서 현재 로컬 PDF와 Worker 로딩은 PASS. DATABASE_URL, SUPABASE_SERVICE_ROLE_KEY, INTERNAL_LAB_OPENAI_API_KEY는 해당 프로세스에 미주입. 기존 키 변경 없음. 서버 전용 generate는 기존 권한과 승인된 비용·기간·자료 해시, 대기열을 확인한다. 상시 Worker DEPLOYMENT_PENDING. 사용 중단 시 [패키지 안내](https://github.com/LC3808/legendstudy-app/tree/932ce62d/supabase/candidates/school_exams_phase1)를 따른다.

## 전 과목 20261218

운영 읽기 확인. 학교 시험지 전용 테이블 7개, 비공개 버킷 3개, Registry 1건, 승인·생성 작업 0건. 기존 subjects v1 활성 23개는 curriculum_version이 모두 비어 있어 공통 추천으로 활용한다. 기존 자료명 그대로 저장하고 비교할 때 공백·가운뎃점·Ⅰ/Ⅱ 표기를 정규화한다. 학년도·학교·교육과정 등 Registry 문맥과 원본 fingerprint 중복 방지 유지. 누락 페이지는 question과 contribution=missing_page로 기존 eligible_question 이력을 사용한다. 별도 지급 없음.

[서버 소스](https://github.com/LC3808/legendstudy-app/tree/68ce71893f93295c4dd49ff2c7e20dc3d4779063/supabase/candidates/school_exams_phase1). 해당 폴더에서 python3 subject_upgrade.py 출력이 운영 승인 후 적용할 증분 SQL이다. 기존 member_release 전체 재실행 금지. 비교 함수는 앱 호출 불가. 검색·Registry·생성 요청 함수 3개 기존 본문 해시 확인, 별칭 충돌 검토 및 권한 검사 실패 시 중단. 932ce62d 회원 스키마에서 로컬 증분 적용과 인증 검색 PASS. 적용 전 세 함수 정의를 보관하고 적용 후 test_isolated.py --journey와 회원 검색·권한을 대조한다. 회수 시 기능을 닫고 원본 정의 3개 복원 후 비교 함수를 제거한다. 신규 Registry 문맥은 삭제하지 않고 별칭 일치 여부를 재검토한다. 운영 적용 전이다.

## 시험지 인식 20261218

[전 과목](#전-과목-20261218) 기존 school_exam_begin_upload의 metadata 사용. subject_original은 확인·수정 가능한 인쇄 과목명, subject_ocr는 최초 인식 후보, subject는 최종 확인명이다. 원본 파일은 별도 보존한다. standard_subject_id는 교육과정과 이름·표기 변형으로 한 과목만 일치할 때 저장하는 클라이언트 매핑이며 미분류는 null이다. 공식 검증된 분류로 간주하지 않는다. subject_group, curriculum, office_code와 school_code, execution_year와 academic_year, grade, semester, exam_name, exam_type, page_count를 구분한다. 시행 연도와 학년도를 서로 추정하지 않는다.

보존 검토. 등록·정정·철회 시점과 원본 해시, 요청·버전 보존. 기존 이력 덮어쓰기 없음. 동일 회원과 당시 학교 문맥 유지. 학업 성과와 분리된 자료 기여다. 전체 인식 텍스트·학생 식별 행을 새 메타데이터에 저장하지 않는다. 공개 검색에는 기존 허용 필드만 반환한다. OCR은 원본에서 재산출 가능한 후보이며 Registry 중복 판정은 기존 최종 과목명 기준을 유지한다. 신규 테이블·RPC·권한 변경 없음.

## 보정본 보존 20261218

기존 업로드 시각·소유자·학교 식별·원본 해시와 확인 메타데이터를 유지한다. 시험 자료 기여 이력은 성적·진학 기록과 구분한다. remove_ink 옵션은 시험지만 기본 true다. 기존 버전 pages에 보정본 경로와 해시, 쪽별 정제 상태를 담고 개인 수업 자료는 제외한다. 원본은 그대로 두고 검수 전 서비스 작업으로 보정본의 해시를 대조한 뒤 공개 후보를 교체한다. 승인 후 정정은 기존 버전 교체 정책을 따른다. 개인정보·권리 검수와 AI 동의는 각각 별도다. 철회·탈퇴 시 기존 삭제 대기열에 비공개 보정본도 포함한다. 신규 테이블 없음. scan_upgrade.sql은 운영 미적용. 적용 전에는 새 Worker를 운영하지 않는다.

## APP94 비공개 파생본 v5

[격리 검증과 남은 조건](internal-lab-phase0-20261212.md#실물-서비스-v5-20261218). 기존 begin_upload → Storage → finish_upload 이후 Worker가 기존 업로드를 소비한다. 원본은 school_exam_files를 유지한다. 후보 school_exam_private_versions(p_id uuid)는 인증된 소유자가 이용 가능한 질문지의 실제 객체만 반환한다. kind, bucket, path, sha256, page_count 및 개별 파일 ordinal을 사용한다. scanned는 전체본이 없으면 파일별로 표시한다. clean은 실제 변경 파일만, digital1·digital2는 각각 학습용·시험용이다. 그림과 내부 문항 JSON은 이 RPC에서 제외한다. 앱은 열기·저장 시 권한과 해시, PDF 형식과 면 수를 재확인한다.

보존 검토 7항목. ① 처리 시각과 시험 시행 시점을 분리한다. ② Registry와 원본 버전, 면 해시와 좌표를 유지한다. ③ 업로드·엔진 단위 파생본을 추가하며 재실행은 기존 결과를 사용한다. ④ 계정은 기존 소유자 관계를 참조한다. ⑤ 생성·열람 기록으로 개인 성적이나 학습 결과를 갱신하지 않는다. ⑥ 철회 시 접근을 차단하고 문항을 지우며 파생 파일 삭제를 예약한다. 캐시와 중단 시 고아 파일 파기는 운영 전 과제다. ⑦ 허용된 원본과 버전별 응답으로만 다시 구성한다. 철회한 원본을 재사용하지 않는다. 별도 기관이나 학습 데이터 수집 없음.
