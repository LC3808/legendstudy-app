# APP90 최종 86키 등급 연결 — 운영 미적용 후보

기존 정책41개와 원본 성적·답안·실제 성적표 등급을 변경하지 않는다. 신규 키86개에 공식 절대평가 A18, 동일 시험 원점수 참고 C68를 연결한다. 등급 근거 E는 0이다. 원자료·정확한 key UUID·버전·범위는 `data/mock_expansion/app90_cutoffs_20261206/verified_key_policy_payload_final.json`을 단일 입력으로 사용한다.

## 순서

1. 기존 성적 저장 및 등급 정책/소수 배점 스키마를 별도 Owner 승인으로 설치한다.
2. `app90_answers_final_20261206` C00/C01/C02로 키86개와 문항2210개를 **draft/noncurrent** 설치·검증한다.
3. 이 폴더 D00 → D01 → D02를 실행한다. 정확한 키86개가 없거나 버전·문항 수·선택과목·점수·시험 Registry 범위가 다르면 중단한다.
4. 전역 등급/소수 배점 활성화는 기존 `grade_policy_20261206/06_enable_after_approval.sql`의 **별도 Owner 승인** 대상이다. 이 D 패키지는 플래그를 자동 변경하지 않는다.
5. C03/C04 공개·검증을 수행한다. C03은 정확한86 정책 연결을 확인한 후 키를 공개한다. D만 적용해서는 학생에게 신규 정답키가 노출되지 않는다.

`00_preflight.sql`은 읽기 전용이다. `01_seed_after_answer_keys.sql`은 정책 행만 추가하며 동일 내용 재실행은 무변경이다. source·scope·경계가 기존 동일 ID와 다르면 중단한다. `02_validate.sql`은86행의 전체 계약·활성 상태를 확인한다. 기존 함수/RPC/권한/RLS 및 기존 cutoff/binding은 수정하지 않는다.

## 중단 및 재적용

`03_withdraw_preserve.sql`은 이 패키지의86 정책만 withdrawn/noncurrent로 전환한다. 정책/전환/산출 이력은 삭제하지 않는다. 기존 학생 성적은 재계산하지 않는다. 신규 정답키 공개를 함께 중단해야 하면 C05를 별도로 사용한다. 둘 중 하나의 중단이 다른 패키지의 데이터 삭제로 이어지지 않는다.

같은 자료를 다시 적용할 때는 D00 → D01 → D02로 기존 ID와 이력을 보존하여 복구할 수 있다. 다른 새 정책·버전과 충돌하면 자동 교체하지 않는다. 변경 이력 없이 source나 배점을 수정하는 재적용은 금지한다.

## 검증 산출물

- `tool/test_app90_new_key_grade_sql.py`: 기존 답안86 격리 runner와 결합, 실제 설치 순서·공개 gate·제출·조회·계정 격리·멱등성·키 범위·경계·원복·이력 보존 검사.
- `../app90_answers_final_20261206/isolated_integrated_results.json`: **1322 PASS**. 별도 answer-only1055와 합산하지 않는다.
- `flutter_parity_fixture.json`: 신규86키 **2224개** 실제 로컬 PostgreSQL projection 결과. 0/만점/모든 경계±0.001 포함. 가상 경계 점수는 원본 사용자 attempt에 쓰지 않는다.
- 기존41정책1138 사례와 합쳐 Native Flutter **3362개 경계** 비교. `test/practice_grade_test.dart` **11 PASS**.
- `flutter_result_fixture.json`: 합성 테스트 계정의 실제 submit/list/detail 결과2건. 운영 학생 자료 아님.

운영 DB 적용, 실제 계정 및 실기기 사용, 스토어 배포는 이 검증에 포함되지 않는다. 기존 APP88/89 API 반환과 실제 grade 필드는 유지한다.

최초46 패키지는 변경하지 않았다. 최종 패키지의 중단 범위는 합집합86개이며 기존46 정책도 포함한다. 최초46만 이미 승인 적용한 상태에서 추가40만 철회하려는 경우 이 전수 중단 SQL을 임의 실행하지 말고 변경된 승인 범위에 맞춘40개 한정 절차를 별도로 검토한다. 현재 운영 적용은0이다.
