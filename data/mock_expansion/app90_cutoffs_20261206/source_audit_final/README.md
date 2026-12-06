# 등급표 원문 검증 증거

기존 exact EBS irecord/subject ID와 종로 exact 시험 일자를 사용. 표준점수/백분위/작년컷 배제. 두 파서가 1–8등급 원점수 열에 일치할 때만 C 후보로 사용. 공개 API의 confirmed flag도 대학/교육청 공식 등급과 동일시하지 않는다. 원문 SHA와 URL·POST 인자는 manifest에 보존. 임시 원문 캐시 경로는 조사 당시 경로이며 Git에는 비밀키나 개인 성적을 포함하지 않는다.

잔여15는 원문 빈 경계로 C 검증 불가. 기존 D 엔진의 같은 교육과정·학년·시험·월·과목 cohort 및 독립 백테스트를 통과한 모델 없음. 과거 값을 보간하지 않고 `gradepending15_unavailable.json`의 E로 분리. 원점수 채점은 제공한다.
