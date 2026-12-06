# 2024–2026 모의고사 채점 자료 후보

확인일: 2026-12-06. 운영 DB 변경·공개·Provider 호출 없음. **전체 적용은 PARTIAL이며, 이 후보 SQL의 운영 실행은 BLOCKED**다.

## 분모와 실제 상태

- 공식 EBS 시험 목록: **45시험**(연도별 15). 운영 Registry: **41시험·활성 655과목**.
- 누락 4시험: 2026-10 고1·고2·고3 전국연합, 2026-11 시행 2027학년도 수능. EBS 목록뿐 아니라 교육청 정답 PDF 및 교육부 최종 정답 발표로 실제 공개를 확인했다. 이 4시험의 과목 수는 아직 확정하지 않았으므로 **655는 전체 45시험의 과목 분모가 아니다**.
- 기존 운영 READY: **186과목·206 answer key version (12/6 후속 재집계: 종전254는 보고 오류)**. 한 과목의 여러 선택형/버전이 존재하므로 키 수와 과목 수를 더하지 않는다.
- 기존 미준비 469과목 중 **22개 고1·고2 수학, 660문항, 같은 시험 원점수 추정 등급컷 22세트**를 기술 검수했다. 실제 PDF 렌더, 두 정답 추출기, 두 배점 추출기, 문항 번호·답안 유형·100점 합계가 일치한다.
- 22개는 **VERIFIED_CANDIDATE / 시각 검수 PASS / 출제기관 최종 정정 대조 PENDING**이다. 신규 운영 READY·공개는 **0**. 원문 확보와 최종 정정본 확인을 구분한다.
- 나머지 447과목은 아래와 같다. 상세한 시험·과목 UUID는 `coverage.csv`와 `coverage.json`에 있다.

| 사유 | 과목 수 | 다음 조건 |
|---|---:|---|
| 정답 추출 일치, 문제지에 일부 배점만 명시 | 331 | 해당 회차 공식 표지·시행요강의 기본 배점 규칙 또는 전수 문항 배점표 검증. 합계 역산·일괄 2점 추정 금지 |
| 정답표 파서가 유일한 표를 찾지 못함 | 48 | 원문 표 구조에 맞는 파서 및 독립 원문 대조 |
| 정답표 후보가 2개/3개로 중복 | 20 | 과목·선택형·페이지에 따른 유일한 표 선택 검증 |
| Registry 자료 ID로 문제/정답 쌍을 유일하게 연결하지 못함 | 18 | 기존 resource 계약 및 실제 원문 링크 보완. 이름 유사도 매핑 금지 |
| 공식 PDF에 1.5/2.5점 등이 실제 명시됨 | 18 | 기존 smallint 채점 계약의 소수 배점 지원 설계·회귀 검증. 반올림 금지 |
| 기존 평가원·수능 과목의 미준비 연결 | 11 | 기존 KICE 자료 및 package 재사용 검토. 중복 수집·생성 금지 |
| 두 정답 추출기 결과 불일치 | 1 | 실제 표 셀과 추출 결과 직접 대조 |

331건의 분류는 텍스트 추출에서 기본 규칙을 확인하지 못했다는 뜻이며, 공식 문서에 규칙이 절대로 없다는 결론이 아니다. 이미지·벡터 표지 검토가 필요하다. 소수 배점은 2025 고1 6/9/10월과 2026 고1·2 3/6/9월 통합탐구 18과목에서 실제 확인했다.

## 원본과 등급컷

`source_inventory.json`은 기존 LegendStudy 41게시물과 다운로드한 PDF 896개의 SHA256을 기록한다. PDF 원본은 `/private/tmp/legendstudy-mock-evidence`에 캐시하며 Git에 중복 저장하지 않는다. 실패 4개는 2026 고1 6/9월 영어 정답 링크의 비-PDF 응답, 2026 고3 3월 국어 정답·수학 확통 문제 링크의 HTTP404다. 오류가 다른 정상 과목을 막지 않는다.

`cutoff_image_inventory.json`의 367개 이미지는 확보 목록이지 전체 검수 완료 수가 아니다. `reviewed_math_cutoffs.json`의 22개만 같은 시험의 원점수 열을 실제 렌더로 확인했다. 작년 컷 열을 사용하지 않았고, 다른 시험이나 기관의 컷을 섞지 않았다. 해당 컷은 **raw_estimate / estimated**이며 공식 확정 등급으로 표시하지 않는다. 국어·수학 표준점수 컷을 원점수로 변환하지 않는다. 컷이 없어도 정확한 정답·배점으로 채점할 수 있다는 기존 계약은 유지한다.

다운로드 캐시에는 원문 응답을 보존하고, Git manifest에는 만료성 서명 쿼리를 기록하지 않는다. unsigned PDF URL은 원본 식별용이며 전부 직접 다운로드 가능한 공개 URL이라고 보장하지 않는다. 후보 DB 키의 `source_url`은 실제 확인한 안정적인 게시물 URL이고 `source_digest`는 해당 PDF SHA256이다.

`official_exam_inventory.json`은 공식 목록과 누락 4시험의 사후 공개 근거를 담는다. `source_verification_notes.json`은 범위와 한계를 정리한다.

## 시행일

기존 등록 41시험의 exam_date가 NULL인 상태를 보존한다. 22개 PDF 헤더에서 확인한 것은 시행 연도·월·학년이며, 정확한 일자를 확인한 것으로 확대하지 않는다. 2025년 6월 예정 달력과 실제 게시글, 2026년 6월 달력과 게시글의 충돌을 확인했다. EBS irecord 일부도 실제 월과 다르므로 문자열을 날짜로 해석하지 않는다. 게시일을 시행일로 사용하지 않으며 **날짜 보완 SQL은 0건**이다. 신규 성적 snapshot의 미확인 시행일은 NULL을 유지하고 UI에서 미확인으로 표시한다.

## Owner SQL 후보와 실행 차단

1. `owner_sql/01_preflight.sql`: 읽기 전용. 대상 subject UUID·exam UUID·시행 연도·월·학년·시험 종류·활성 여부를 일치 확인한다. 기존 키/컷 충돌 및 submit/fetch 함수 정의·ACL, 원점수 기록 개수·digest를 확인한다. 개인정보 원문을 출력하지 않는다.
2. `owner_sql/02_seed_publish_candidate.sql`: **운영 실행 금지**. 최종 정정본 확인 전 `FINAL_CORRECTION_REVIEW_PENDING`을 무조건 발생시킨다. 가드를 수동 삭제하여 운영 실행하는 절차가 아니다. 출제기관 최종본과 현재 PDF 해시의 대조를 완료한 뒤 새 검증된 후보와 Owner 승인이 필요하다. downstream SQL은 기존 Registry를 유지한 22키·660문항·22컷만 대상으로 하며 스키마/RPC/권한/사용자 기록/Credit을 수정하지 않는다. Registry 의미가 변경되면 `REGISTRY_CHANGED`, 기존 키가 있으면 `SCORING_CONFLICT`로 중단한다.
3. `owner_sql/03_postflight.sql`: 로컬 적용 결과의 개수·READY·availability를 확인한다. 운영 적용 시에는 전후 함수·ACL·기존 데이터 digest도 01과 비교해야 한다.
4. `owner_sql/04_rollback_visibility.sql`: 이 후보의 결정적 UUID에 해당하는 키/컷만 비공개로 전환한다. 키·문항·시도·결과는 삭제하지 않는다. 원복 후 후보 SQL을 다시 실행하면 기존 키 충돌로 중단한다. 기록 보존 재적용은 별도 검증된 활성화 절차가 필요하다.

## 실제 검증

`isolated_test_results.json`: **539 PASS**, 로컬 socket-only PostgreSQL, 22과목·660문항. 운영 차단 가드가 실제 거부되는지 먼저 검사한 뒤, 격리 테스트 프로세스의 메모리에서만 정확한 가드 1개를 제거해 downstream SQL을 검증한다. 디스크의 SQL 가드는 보존한다.

검증: Registry drift 차단, 정상·오답·빈·부분 답안, 동일 요청 멱등성, 8개 등급 경계의 정확한 점수 및 -1점, 사용자별 결과 격리, anon 차단, 함수/RLS 보존, 비파괴 비공개 원복, 기존 결과·재조회·재제출 보존, 중복 재적용 차단. 기존 서비스 실제 RPC를 사용하되 사용자/Registry fixture는 로컬 합성 데이터다.

실제 운영 적용, 실계정 제출, 실기기 UI 및 출제기관 최종 정정 대조는 **NOT TESTED/PENDING**. 학습자료 검수 후보 수를 실제 공개 완료로 보고하지 않는다.

## 재현

```sh
python tool/fetch_three_year_mock_sources.py --cache /private/tmp/legendstudy-mock-evidence --pdf
python tool/extract_three_year_mock_sources.py --cache /private/tmp/legendstudy-mock-evidence
python tool/build_three_year_mock_candidate.py --cache /private/tmp/legendstudy-mock-evidence
python tool/test_three_year_mock_candidate.py
```

PDF 도구 의존성은 PyMuPDF·pdfplumber·BeautifulSoup이며, 검수 시 사용한 임시 환경은 `/private/tmp/legendstudy-mock-data-venv`다. 추출기는 후보 상태를 새로 만들므로 실제 시각 검수 결과를 적용하는 builder를 뒤이어 실행한다. 운영 DB 접속 기능은 이 도구들에 없다. 공식 장기 상태와 후속 결정은 기존 Wiki에서 관리한다.
