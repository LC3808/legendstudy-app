# APP90 등급컷 원문 대조 산출물

2026-12-06, 운영 변경 없음. 공식 상태는 저장소 Wiki에 기록한다. 이 폴더는 원문 검수·추출 근거이며 별도 운영 SQL을 만들지 않는다. 기존 `grade_policy_20261206` 후보에 병합하여 격리 검증한다.

## 범위와 집계

- 고정 기준: `baseline_coverage_6dc9c160.json`은 이전 공개된 655 등록 과목의 근거 분류다. 655는 45시험 전체 분모가 아니다.
- 41개 기존 게시글의 등급컷 이미지 523개를 대조했다. 이전 367개 수집본에 빠졌던 최근 평가원/수능 게시글 이미지를 포함한다. 이미지를 찾았다는 사실을 모든 경계 검수 완료로 해석하지 않는다.
- 기존 C155: 155/155 과목의 원본 게시글 이미지 연결 및 SHA 일치. 수집 경로는 LegendStudy → 기존 이미지 → 기존 DB/참조 패키지. 본문과 표에 기관 귀속 근거가 없어 EBS 등 특정 원출처 기관으로 추정하지 않는다.
- 기존 E407의 재분류: B234(원점수 이미지 추출·검수 대기), D106(검증 자료 존재·운영 미연결), E39(선택과목·Registry 명칭 매핑 검수), F5(원문 원점수 공란/외부 경계 일부 누락), G23(추가 정확 자료 확인). 미확인 A 및 자료 미존재 확정 H는 0이다. 이 분류는 기존 E407 추적용이며 병렬 작업에서 확보한 신규 절대평가 자료를 합산한 현재 전체 적용률이 아니다.

## 실제 연결용 자료

1. `external_policy_payload.json`: 종로학원 동일 시험 원점수 HTML의 완전한 13과목 / 기존 키 18개. 2025년 9월 국어2, 2025년 수능 국어2·수학3, 2026년 6월 국어2·수학3, 기존 2022년 6월 미적분1. 2022년 자료는 최근 3개년 신규 분모에 넣지 않고 기존 학생 기록 복구에만 사용한다. 기관이 ‘확정’이라고 표현하더라도 공식 원점수 성적이 아닌 외부 참고 C로 분류한다.
2. `external_tables.json`: 위 13개와 미완료3개를 포함한 16개 표. 원점수와 표준점수를 분리한다. 2025년 9월 수학3은 8등급 경계가 desktop/mobile 모두 `-`로 비어 있어 연결 payload에서 제외했다. 다른 기관 값이나 0으로 보충하지 않았다.
3. `official_absolute_additions.json`: 공식 KICE 2025학년도 9월(2024-09-04 시행) 영어·한국사 2키. 공식 배포 HWP의 표Ⅱ-3/Ⅱ-4를 재사용하며 exact runtime ID/시험 범위를 유지한다. 공식 근거는 `../app90_answers_20261206/kice202409_official_policy_source.json`.
4. `verified_legendstudy_curves.json`: 고1·고2 국어 22과목의 원점수 8경계를 직접 시각 검수. 전부 기존 exam_subject_id를 사용한다. 답안키는 생성하지 않았으므로 별도의 정답·배점 검수/키 연결 후 자동채점과 결합한다. 14개는 확대 OCR 8개 경계 전부 일치, 나머지8개는 OCR 누락·오인식 또는 ‘작년컷’ 추가 열을 직접 확인했다. `1711_1.png`, `1712_1.png`는 작년컷을 사용하지 않는다.

D106은 기존 D70 자료(READY E10, 수학22, 국어22, 사회·통합탐구16)에 추가 배치의 원점수 자료36개를 더한 값이다. 기존 D3→C와 3개년 밖의 2022년 자료는 E407 증가분에 중복 집계하지 않는다. 부모 통합 작업의 전체 정책 집계/DB 검증과 이 소스 검수 집계는 분리한다.

## 재현 및 검증

```sh
# BeautifulSoup 포함된 Python 환경 필요. 기존 캐시를 우선 사용한다.
python tool/fetch_app90_cutoff_images.py
python tool/audit_app90_cutoffs.py
python tool/build_app90_reviewed_curves.py
python tool/build_app90_external_cutoffs.py
python tool/build_app90_absolute_additions.py
python tool/audit_app90_cutoffs.py
python tool/test_app90_cutoff_candidates.py
```

로컬 원본/이미지 캐시는 `/private/tmp/legendstudy-mock-evidence/`다. 확대 OCR은 Apple Vision의 로컬 인식이며 Provider 호출이 아니다. 원문 SHA·URL·선택한 열을 결과에 보존한다. 만료된 CDN query는 저장하지 않고 게시글에서 다시 찾는다. 오프라인 후보 검사 **8 tests PASS**: 523개 이미지 해시, C155 출처 경로, E407 상호배타성, 정확한 기존 키 범위, 불완전 표 제외, 공식 A 조건, 22개 국어 원점수, 0.001 경계 확인.

실제 운영 적용, 학생 로그인, 실기기 검증은 이 소스 작업에서 수행하지 않았다. DB/Flutter 통합 검증은 부모 작업의 별도 결과를 사용한다.

## 검수 정답키 46개 통합

`verified_key_policy_payload.json`은 신규 검수 키 46개(A14/C32)에만 연결한다. 기존41 정책은 변경하지 않는다. 추가 사회·통합탐구16개의 원점수는 `verified_additional_raw_curves.json`에 있으며 실제 이미지의 원점수 열을 직접 검수했다. 0.5점 경계와 최대점수50을 보존한다. 신규 정답키 공개는 별도 C 패키지의 마지막 공개 단계다. D 정책 후보 경로는 `supabase/candidates/app90_cutoffs_20261206/`이며 설치·검증·이력보존 중단·동일ID 재적용을 분리한다.

## 추가40 통합 최종 후보

최초46 정책은 불변으로 보존했다. `verified_key_policy_payload_final.json`은 첫46+추가40의 최종86키(A18/C68/E0)이며 두 입력 파일 hash와 key ID 목록을 별도 source_batches로 보존한다. `verified_additional_raw_curves_final.json`은 추가 이미지 검수 및 외부 원점수 근거다. 2026년5월 과학8개는 기존 LegendStudy 기사에 표가 없어 원출처 종로학원 동일시험의 실제 원점수 표를 두 방식으로 추출했다(`may_science_external_curves.json`). 기관별 원점수 값을 한 곡선에 섞지 않는다.

최종 별도 SQL은 `supabase/candidates/app90_cutoffs_final_20261206/`이다. 최초46 SQL과 722 PASS 영수증은 보존하며 최종86 통합 1322 PASS, DB경계2224개 +기존1138 =Native3362개 경계 일치, Flutter11 PASS를 별도 기록한다. 운영 변경 및 Provider 호출은 계속0이다.
