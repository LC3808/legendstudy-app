# APP90 공식 정답·배점 후보 검수 (2026-12-06)

기존 자료·Registry ID를 재사용한 데이터 후보입니다. 운영 DB·Provider 호출은 0건입니다. 이 폴더는 공식 Wiki를 대체하지 않는 재현 가능한 원문·검증 산출물입니다.


## 최종 후속 검수: 86과목 / 2,210문항 (운영 미적용)

- 기존46개 파일과 SQL 검증 입력은 변경하지 않았습니다. 추가40개는 `verified_incremental_subset.json`, 중복 없는 전체86개는 `verified_union_subset.json`입니다.
- 추가40개: 2024년6월 고1 2개·고2 5개, 2026년5월 고3 19개·7월 고3 14개. EBS canonical/Registry 계보로 과학Ⅰ 명칭을 연결했고 사회·문화의 유니코드 가운뎃점 변형도 처리했습니다. 이름 유사도로 UUID를 추정하지 않았습니다.
- 2026년5월 HWP19개는 공식 HWP 바이너리 문단과 pyhwp HTML 셀의 전체 정답을 독립 비교했습니다. `render_evidence`는 추출 셀을 실제 렌더한 **파생 검수 PDF**이며 공식 원본 PDF 또는 원래 HWP 페이지 배치를 의미하지 않습니다. 원래 HWP 페이지 배치의 네이티브 시각 검수는 NOT_TESTED입니다. 원본 HWP URL/hash를 그대로 보존했습니다.
- 신규 실제 검수판10장을 확인했습니다. `incremental_visual_review_manifest.json`의 해시가 달라지면 finalizer가 중단합니다. 자동 PASS 갱신은 하지 않습니다.
- 전체 후보 파서 재현에서 기존92개 정답·배점은 모두 동일했고, 정확한 열 경계 보완으로 2026년3월 고2 영어1개가 추가 추출됐습니다. 이1개는 현재 공식 정답 대조 미완료로 **검수86개에 포함하지 않았습니다**.
- Registry655의 최종 상호 배타적 분류는 **기존 운영186 / 검수후보86 / 추출후보 검수대기45 / 미추출338**입니다. 실제 선택단위 분모는45시험932개이며 검수86개는 정확 canonical86단위와 대응합니다. 운영 READY 증가로 보고하지 않습니다.
- 우선 A75는 검수18 / 추출후보8 / 미추출49입니다. `incremental_coverage.json`이 최신이며 기존 `coverage.json`은 첫46개 동결 시점입니다.
- 배점 유일해 증명에 사용한71개 후보의 공식요강7원본/8표를 추가 독립 파서로 대조해 과목별 문항 수·배점집합·만점 행이 정확히 일치함을 확인했습니다(`guide_domain_independent_review.json`). 숫자만 추측한 기본2점 처리가 아닙니다. 파생 표8장을 한국어 폰트로 렌더해 검수했고 원래HWP 페이지 배치 검수와 구분했습니다.
- 추가 검증 **8,144 데이터/계약 assertions PASS**(`incremental_test_results.json`). 기존46개 검사14,211도 그대로 PASS. SQL/Flutter 테스트와 분리합니다.

현재 캐시로 해결되지 않은 추출후보45개:

| 시행연도·월 | 학년별 후보 수 | 정확한 남은 차단 사항 |
|---|---|---|
| 2024년10월 | 고1 1, 고2 1 | 기존 원문 기반 정답·배점은 확보. 현재 교육청 합본 캐시에 이 회차의 정확한 공식 정답 표가 없어 현행 정답/정정 대조 미완료 |
| 2025년3월 | 고1 1, 고2 1 | 동일: 현재 공식 게시처 정답표 대조 미완료 |
| 2025년6월 | 고1 6, 고2 1 | 실시요강과 기존 정답 후보는 있으나 현재 공식 정답 합본 미확보. 요강을 정답 근거로 대체하지 않음 |
| 2025년9월 | 고1 2, 고2 1 | 소수배점 등 원문 후보 확보, 현행 공식 정답표 대조 미완료 |
| 2025년10월 | 고1 3, 고2 1 | 동일. 기존 후보를 삭제하거나 자료 자체 미존재로 판정하지 않음 |
| 2026년3월 | 고1 6, 고2 6, 고3 15 | 정확 회차 공식 배점요강 확보. 캐시의 교육청3월 합본은2024년이므로 전용하지 않음. 현재2026년3월 공식 정답 대조 미완료 |

개별 시험/과목 ID와 기술적 사유는 `incremental_coverage.json.remaining_candidates`에 있습니다. 정정 공지 확인은 지정 게시처·조회시점 범위에 한정됩니다.

후속 재현(고정46개를 덮어쓰지 않음):

```sh
/private/tmp/legendstudy-mock-data-venv/bin/python tool/index_app90_official_answers.py --incremental
# 최초 한 번: pyhwp로 원본 HWP를 HTML에 변환. 시스템/운영 파일은 수정하지 않음.
/private/tmp/legendstudy-mock-data-venv/bin/hwp5html --output /private/tmp/app90-answers/may2026-hwp-html /private/tmp/app90-answers/official-1572293-884650e5cc.hwp
/private/tmp/legendstudy-mock-data-venv/bin/python tool/index_app90_hwp_answers.py
/private/tmp/legendstudy-mock-data-venv/bin/python tool/review_app90_incremental_answers.py
# 변경된 원문/렌더는 실제 확인 후 별도 manifest 갱신이 필요.
/private/tmp/legendstudy-mock-data-venv/bin/python tool/finalize_app90_incremental_answers.py
/private/tmp/legendstudy-mock-data-venv/bin/python tool/test_app90_incremental_answers.py
```

## 1차 고정 패키지 (후속 결과는 아래 참고)

- 기존 추출 후보 38개를 보존하고 **92 Registry 과목 행 / 2,310문항**을 추가 추출했습니다.
- 후보 총 **130개** 중 **46개 / 1,385문항**은 현재 교육청 공식 정답 전체 값 대조, 게시처 정정·정오 공지 확인 및 실제 원문 표 렌더 검수를 통과했습니다. 기존 38개 중 15개, 신규 92개 중 31개입니다.
- `verified_publish_subset.json`은 첫 번째 고정 원문 검수 subset입니다. 후속40개는 별도 파일로 유지합니다. 10개 수학 후보의 기존 key UUID를 보존했습니다. 나머지 ID도 고정되어 있습니다.
- subset에는 소수배점 8개가 포함됩니다. 소수배점 지원 Migration의 격리 검증·운영 설치가 선행되어야 하며 정수로 반올림하면 안 됩니다.
- 운영 적용·공개는 **미실행**입니다. SQL 격리 적용/원복, Owner 승인 및 운영 사전 조회는 별도 단계입니다. 이 파일의 `production_ready=false`는 운영 승인·반영 완료를 뜻하지 않도록 유지한 것입니다.

## 1차 시점 분모와 잔여 항목

**655는 기존 Registry 과목 행 수**이며 전체 실제 시험·선택과목 분모가 아닙니다. root의 공식 EBS 45시험 목록은 실제 선택 가능 **932단위**입니다. 정확 ID 연결 기준 이 폴더의 후보130개·검수46개는 각각 canonical130·46단위이며 기존 공개 READY 단위와 겹치지 않습니다.

기존 Registry 655행의 상호 배타적 상태:

| 상태 | 행 수 |
|---|---:|
| 기존 운영 READY | 186 |
| 이번 공식 원문 검수 완료, 운영 미적용 | 46 |
| 추출 후보이나 현재 공식 정답·정정 검수 미완료 | 84 |
| 아직 채점 후보 미완성 | 339 |

공식 절대평가 근거가 있으나 키가 없었던 **75개** 중 25개에 정답·배점 후보를 확보했습니다. 14개는 이번 원문 검수 완료 subset, 11개는 공식 정답 검수 대기, 50개는 아직 정답·배점 후보 미완성입니다. 세부 ID와 사유는 `coverage.json`의 `absolute_priority_rows`에 있습니다.

미후보339개 사유는 원문 부재와 추출·연결 문제를 구분합니다:

- 해당 시험의 미표시 문항 배점 규칙이 아직 검증되지 않음: 240
- 답안 표 인식 0개: 49. 자료 미확보가 아니라 표/합본의 과목 구획 처리 미완료를 포함합니다.
- 답안 표 2개/3개로 선택형·공통 구별 필요: 20
- 기존 Registry PDF 쌍 모호/누락: 8
- KICE 기존 자료 재사용·연결 보완: 11
- 원문 두 추출기 불일치: 1
- 문항 번호 순서 인식 실패(2025년9월 고1 과학): 1
- 정확 Registry 문제 PDF 누락: 3 / 정답 PDF 누락: 4
- 수학 다중 배점·선택형 계약 별도 검수: 1
- 공식 허용 배점과 명시 배점/만점으로 유일해를 증명하지 못함(2026년7월 고3 화학Ⅱ): 1

기존38 중 남은23개 및 신규92 중 남은61개는 `current_official_comparison.json`에 현재 공식 원문 검수 미완료로 기록되어 있습니다. 현재 게시처 검색에서 정정 공지가 없었다는 결과를 전 세계 모든 정오표 부재나 향후 정정 불가로 확대하지 않습니다.

## 실제로 해결한 문제

1. 2024년6월 고1·2 공식 실시요강 HTML, 2026년 전국연합 12개 정확 시험 실시요강 HWP를 확보했습니다. 같은 회차의 문항 수·허용 배점·만점만 사용합니다.
2. 예를 들어 공식 허용 배점이 {2,3}이고, 모든 인쇄된 배점을 독립 추출기 두 개로 확인한 뒤 미표시 문항의 잔여 합이 `문항 수 × 공식 최소값`과 일치할 때에만 해당 값이 유일하다고 증명합니다. 다른 연도 규칙 전용이나 단순 만점 역산 추정이 아닙니다. 중간값이라 복수해가 가능하면 거부합니다.
3. 2026년6·9월 고1 영어의 기존 잘못된 Box 답안 링크를 공식 교육청 합본의 정확 과목 표로 대체했습니다.
4. 합본 답안의 첫 2쪽만 검색하던 제약을 별도 공식 색인에서 전체 페이지/명시 과목 제목 기준으로 보완했습니다. 2026년9월 통합사회·과학 답안은 실제 존재했습니다.
5. 20번 문항 안의 내부 목록 `4.`를 시험 문항4로 오인하던 문제를 연속 문항 번호 검사로 구분했습니다. 비대칭 PDF 여백은 실제 문항 시작 좌표를 사용하여 독립 추출기의 열 잘림을 방지했습니다.
6. 2024년9월 고3 영어·한국사 공식 절대평가 원문도 확보해 등급 정책 담당자에게 전달했습니다. `kice202409_official_policy_source.json`의 표Ⅱ-3/4 근거이며 이 작업에서 기존 정책 파일을 수정하지 않았습니다.

## 원문·검증 파일

- `point_domain_packages.json`: 신규92개 및 개별 실패21개. 동일시험 배점 범위와 유일해 증명 포함.
- `current_official_answers.json` / `official_answer_tables.json`: 현재 교육청 원본 URL·SHA256·페이지와 독립 정답 표 추출 결과.
- `official_guide_sources.json` / `exact_exam_guide_scopes.json`: 공식 시행요강과 실제 과목·문항·배점 표. HWP 파일의 부분 오래된 머리글은 표지·본문의 정확 시행연도와 구분했습니다.
- `correction_notice_checks.json`: 2026-12-06 충북교육청 현행 게시처 제목 검색(정정/정오/전국연합)의 조회 범위와 반환 목록. 관련 정정 게시물 없음.
- `visual_review_manifest.json`: 실제 12개 원문 답안 표 검수판의 파일 해시, 정확 문항 ID, 확인 범위. 검수판은 `/private/tmp/app90-answers/answer-review-01.png`~`12.png`에 재생성 가능합니다. 글리프 렌더 차이는 전체 페이지 Poppler 렌더로 교차 확인했습니다.
- `verified_publish_subset.json`: 최종46개 원문 검수 subset. 정답·문항별 정확 배점·원본 근거·기존 Registry/key ID·운영 적용 제한 포함.
- `coverage.json` / `coverage.csv`: 모든 기존655행 상태, 미완료 사유, A 우선75개 세부 목록.
- `test_results.json`: **14,211개 데이터/계약 assertion PASS**. SQL·Flutter 전체 테스트 수를 의미하지 않습니다.

## 재현 순서

공식 원본 PDF/HWP는 Git에 복제하지 않고 기존 캐시(`/private/tmp/legendstudy-mock-evidence`, `/private/tmp/app90-answers`)를 재사용합니다. 원문 SHA256가 달라지면 검수 결과를 재사용하지 않습니다.

```sh
/private/tmp/legendstudy-mock-data-venv/bin/python tool/fetch_app90_official_guides.py
/private/tmp/legendstudy-mock-data-venv/bin/python tool/fetch_app90_current_official_answers.py
/private/tmp/legendstudy-mock-data-venv/bin/python tool/index_app90_official_answers.py
/private/tmp/legendstudy-mock-data-venv/bin/python tool/build_app90_answer_candidates.py --output-dir /private/tmp/app90-answer-reproduction
/private/tmp/legendstudy-mock-data-venv/bin/python tool/check_app90_correction_notices.py
/private/tmp/legendstudy-mock-data-venv/bin/python tool/review_app90_answer_packages.py
# 새로운/변경된 원문 검수판은 실제 확인 후 visual_review_manifest.json에 별도로 기록.
/private/tmp/legendstudy-mock-data-venv/bin/python tool/finalize_app90_answer_candidates.py
/private/tmp/legendstudy-mock-data-venv/bin/python tool/test_app90_answer_candidates.py
```

검수46개가 고정된 뒤 파서 기본 출력은 `/private/tmp/app90-answer-reproduction`이며 고정 입력을 덮어쓰지 않습니다. `--retry`는 이미 통과한 해시 고정 후보를 보존하고 이전 개별 실패만 다시 추출합니다. 실제 운영 DB 읽기/쓰기, SQL 배포, APP 배포, 사용자 성적 수정은 이 도구들에 포함되어 있지 않습니다. 별도 SQL 설치/원복 패키지와 격리 테스트 결과는 담당 에이전트가 통합합니다.
