"""Controlled concepts for new official intents. No source text or answer data."""

import re

if __package__:
    from . import m9_expand as base
else:
    import m9_expand as base


def uniq(values):
    return list(dict.fromkeys(values))


def clean(t):
    return re.sub(r"\s+", "", t).replace("ㆍ", "·").replace("․", "·")


def selected(mapping, t):
    return [name for name, expr in mapping.items() if re.search(expr, t)]


# More specific expressions consume their substrings first.
MATH = {
    "다항식": "다항식의 나눗셈|다항식의 연산|다항식의 곱셈|곱셈 공식|다항식|항등식|나머지정리|인수정리|인수분해",
    "방정식과 부등식": "복소수의 연산|복소수|연립이차방정식|연립일차방정식|이차방정식의 근과 계수의 관계|이차방정식의 판별식|이차방정식|삼차방정식|사차방정식|연립방정식|이차함수의 최대, 최소|이차함수의 그래프|이차함수|음수의 제곱근|연립부등식|연립이차부등식|연립일차부등식|이차부등식|절댓값을 포함한 일차부등식",
    "집합과 명제": "필요조건|충분조건|집합의 연산|집합|명제|절대부등식",
    "도형의 방정식": "원과 직선의 위치 관계|점과 직선 사이의 거리|두 직선의 위치 관계|두 직선의 수직 조건|선분의 내분|선분의 외분|원의 방정식|직선의 방정식|도형의 이동|평행이동|대칭이동|내분점|외분점|두 점 사이의 거리",
    "함수와 그래프": "역함수|합성함수|유리함수|무리함수|일대일대응|일대일함수",
    "행렬": "행렬의 곱셈|행렬의 연산|행렬",
    "지수함수와 로그함수": "지수함수의 그래프|로그함수의 그래프|지수함수|로그함수|로그의 성질|지수법칙|거듭제곱근|거듭제곱|상용로그|지수|로그",
    "삼각함수": "삼각함수의 그래프|삼각함수의 성질|삼각함수|코사인법칙|사인법칙|일반각|호도법",
    "수열": "등차수열의 합|등비수열의 합|여러 가지 수열의 합|수열의 합|등차수열|등비수열|수열의 귀납적 정의|수학적 귀납법|Σ의 성질|수열",
    "수열의 극한": "수열의 극한|등비급수|급수",
    "함수의 극한과 연속": "함수의 극한|함수의 연속|연속함수|중간값 정리|사잇값 정리",
    "미분": "평균변화율|미분계수|미분가능성|미분가능|곱의 미분법|합성함수의 미분법|역함수의 미분법|미분법|도함수|접선의 방정식|극대와 극소|평균값 정리|함수의 증가와 감소|미분",
    "적분": "부정적분|정적분의 성질|정적분|치환적분법|부분적분법|치환적분|부분적분|적분법|적분|넓이의 계산",
    "경우의 수": "중복순열|같은 것이 있는 순열|순열|중복조합|조합|경우의 수|합의 법칙|곱의 법칙|이항정리",
    "확률": "조건부확률|확률의 덧셈정리|확률의 곱셈정리|독립시행의 확률|사건의 독립|여사건|확률",
    "통계": "표본평균|표준정규분포|정규분포|확률분포|이항분포|통계적 추정|모평균|확률변수",
    "이차곡선": "포물선|타원|쌍곡선|이차곡선",
    "벡터": "벡터의 내적|벡터의 합|위치벡터|평면벡터|벡터",
    "공간도형과 공간좌표": "공간좌표|공간도형|정사영|삼수선의 정리|구의 방정식|이면각",
}
TERMS = {clean(c): (unit, c) for unit, concepts in MATH.items() for c in concepts.split("|")}
PATTERN = re.compile("|".join(map(re.escape, sorted(TERMS, key=len, reverse=True))))


def math_subunits(terms):
    return selected(
        {
            "다항식의 연산": "다항식|곱셈공식",
            "나머지정리와 인수분해": "나머지정리|인수분해|인수정리|항등식",
            "복소수와 이차방정식": "복소수|이차방정식|음수의제곱근",
            "이차함수": "이차함수",
            "여러 가지 방정식": "삼차방정식|사차방정식|연립방정식",
            "여러 가지 부등식": "부등식",
            "평면좌표": "내분|외분|두점사이",
            "직선의 방정식": "직선",
            "원의 방정식": "원의방정식|원과직선",
            "함수": "합성함수|역함수|일대일",
            "유리함수와 무리함수": "유리함수|무리함수",
            "지수와 로그": "지수법칙|거듭제곱|로그의성질|상용로그|^(지수|로그)$",
            "지수함수와 로그함수의 그래프": "지수함수의그래프|로그함수의그래프",
            "삼각함수의 활용": "사인법칙",
            "등차수열과 등비수열": "등차수열|등비수열",
            "수열의 합": "수열의합|Σ",
            "수학적 귀납법": "귀납",
            "함수의 극한": "함수의극한",
            "함수의 연속": "함수의연속|연속함수|사잇값",
            "미분계수와 도함수": "미분계수|평균변화율|도함수|미분가능",
            "도함수의 활용": "접선의방정식|극대와극소|평균값정리|증가와감소",
            "부정적분": "부정적분",
            "정적분": "(?<!부)정적분",
            "순열과 조합": "순열|조합",
            "확률분포": "확률분포|확률변수|이항분포|정규분포",
            "통계적 추정": "표본평균|모평균",
        },
        clean(" ".join(terms)),
    )


def math_axes(t):
    pairs = uniq(TERMS[m[0]] for m in PATTERN.finditer(clean(t)))
    return uniq(u for u, _ in pairs), [c for _, c in pairs]


HISTORY = {
    "선사 시대": "구석기|신석기|청동기",
    "고조선": "고조선",
    "여러 나라의 성장": "부여의|옥저|동예|삼한",
    "남북국 시대": "통일신라|발해|신문왕|장보고|신라말",
    "삼국 시대": "삼국의항쟁|진흥왕|신라의삼국통일|고구려|백제|가야|진흥왕|광개토|장수왕",
    "고려": "서희|서경천도|고려|공민왕|무신정권|대몽|삼별초|왕건|의천|지눌|광종|원간섭기|전시과|묘청|최승로",
    "조선": "(?<!고)조선(?!책략|정부의개화|의개항|의용|총독|건국준비|어학|형평|혁명|물산|공산|민족|교육령)|임진왜란|병자호란|대동법|조광조|서원|훈민정음|연행사|세종|성리학|영조|정조의|탕평|세도정치|흥선대원군|병인양요|신미양요|제너럴셔먼호",
    "개항기": "조선책략|개화정책|개항과|을미사변|아관파천|대한자강회|조미수호통상조약|화폐정리사업|강화도조약|임오군란|갑신정변|동학농민|갑오개혁|독립협회|대한제국|을사늑약|국채보상|헤이그특사|정미의병|대한매일신보|광무개혁|신민회|한성순보|위정척사|개항이후",
    "일제강점기": "일제|3·1운동|임시정부|조선총독|한국광복군|조선의용대|신간회|민족말살|의열단|형평운동|물산장려|봉오동|청산리|한인애국단|광주학생항일|6·10만세|산미증식|회사령|민립대학|조선어학회|원산총파업|브나로드",
    "현대": "대한민국정부|대한민국의경제|제주4·3|제헌국회|6·25|4·19|5·18|6월민주|이승만|장면내각|박정희|전두환|노태우|김영삼|김대중|노무현|유신헌법|새마을운동|남북|모스크바3국|반민족행위|미군정|좌우합작|5·10총선거",
}
THEMES = {
    "정치": "정치|집권|통치|집권|개혁|헌법|정부|국회|제도|정변|선거|대원군|왕의|조광조|광종",
    "경제": "경제|수취|산업|무역|전시과|대동법|농업|물산장려|국채보상|회사령|산미증식",
    "문화": "문화|불교|예술|훈민정음|학문|언론|교육|의천|지눌|서원|신문|한글",
    "전쟁": "전쟁|대몽|왜란|호란|6·25|침략|전투|양요",
    "사회": "사회|형평|신분|생활|농민|노동|총파업",
    "외교": "외교|조약|대외|늑약|특사|연행사",
    "독립운동": "의열단|독립운동|항일|만세|봉오동|청산리|광복군|의용대|임시정부|3·1운동|신간회|한인애국단",
    "민주화": "민주|4·19|5·18",
    "통일": "남북|통일정책",
}
UNITS = {
    "물리학": {
        "역학": "운동량|에너지보존|뉴턴|가속도|충격량|작용반작용|등속|마찰력|포물선|등속원|힘의|중력|평형",
        "전자기": "전기력|전류|자기장|유도전류|전자기유도|자성|축전기|다이오드|반도체|전기장|전위|저항",
        "파동": "파동|굴절|간섭|전반사|전자기파|회절|도플러",
        "열역학": "열역학|열기관|열효율|내부에너지",
        "현대 물리": "광전|이중성|상대성|핵반응|에너지띠|불확정성",
    },
    "생명과학": {
        "유전": "유전|염색체|가계도|돌연변이|감수분열",
        "항상성": "항상성|호르몬|신경|방어작용|면역|흥분의",
        "생태계": "생태계|군집|개체군|천이|생물다양성",
        "물질대사": "대사|세포호흡|광합성|효소",
    },
    "지구과학": {
        "지권": "지층|판구조|지질|암석|지진|퇴적|마그마|대륙|판의|화성암",
        "대기": "기상|기단|대기|전선|기압|기후|태풍",
        "해양": "해양|해수|해류|엘니뇨",
        "천체": "별의|항성|은하|우주|행성|태양계|천체",
    },
    "화학": {
        "원자": "원자|전자배치|오비탈|주기율",
        "화학 결합": "이온결합|공유결합|분자의구조|결합의|분자의극성|분자구조",
        "산과 염기": "산염기|중화반응|수소이온|산과염기",
        "산화와 환원": "산화|환원",
        "화학 평형": "평형",
        "반응 속도": "반응속도",
        "화학 반응의 양적 관계": "양적관계|질량|몰농도|화학반응식|물질량",
    },
    "한국지리": {
        "지형": "지형|해안|하천|산지",
        "기후": "기후|강수|기온|기상",
        "인구": "인구|인구이동",
        "산업": "농업|공업|산업|서비스업|자원|에너지",
        "도시": "도시|촌락|교통",
    },
    "경제": {
        "시장": "수요|공급|시장가격|시장실패|시장균형|외부효과",
        "국민경제": "물가|실업|국내총생산|인플레이션|경제성장",
        "국제경제": "환율|무역|국제수지|관세",
        "금융": "금융|자산|투자|채권",
    },
    "사회·문화": {
        "사회 연구 방법": "연구방법|연구윤리|자료수집|양적연구|질적연구",
        "사회화": "사회화",
        "사회 불평등": "불평등|계층|빈곤|복지",
        "문화": "문화변동|하위문화|대중문화|문화이해|문화의속성",
    },
    "정치와 법": {
        "민주주의": "민주",
        "헌법": "헌법|기본권",
        "정치 과정": "선거|정당|정치참여",
        "민법": "민법|친족|상속|채무|불법행위|계약",
        "형법": "형법|범죄|형사",
    },
    "생활과윤리": {
        "환경 윤리": "자연관|환경|생태|동물",
        "생명 윤리": "생명윤리|죽음|안락사|낙태",
        "사회 윤리": "정의|시민불복종|형벌|분배",
        "국제 윤리": "평화|해외원조|전쟁",
    },
    "윤리와사상": {
        "동양 사상": "유교|불교|도가|공자|맹자|순자|노자|장자|이황|이이|정약용|원효",
        "서양 사상": "칸트|벤담|밀의|아리스토텔레스|소크라테스|플라톤|공리주의|의무론",
    },
    "세계사": {
        "유럽사": "유럽|로마|프랑스|영국|독일",
        "동아시아사": "일본|중국|청나라|명나라",
        "근현대 국제 관계": "세계대전|냉전|국제연맹",
    },
    "동아시아사": {
        "교류와 관계": "교류|교역|조공|조약|무역",
        "사회와 문화": "문화|종교|불교|유학",
        "갈등과 전쟁": "전쟁|사변|침략|분쟁",
    },
}
UNITS["세계지리"] = UNITS["한국지리"]
UNITS["통합과학"] = {
    u: v for sub in ["물리학", "화학", "생명과학", "지구과학"] for u, v in UNITS[sub].items()
}
UNITS["통합사회"] = {
    "환경": "환경|생태|자연관",
    "인권": "인권|차별|소수자",
    "문화": "문화|종교",
    "사회 정의": "정의|불평등",
    "경제": "시장|자본주의|무역|금융",
    "통합적 관점": "통합적관점",
    **UNITS["한국지리"],
}
ACTION = re.compile(
    r"(자료\s*분석\s*및\s*해석|문제\s*인식\s*및\s*가설\s*설정|탐구\s*설계\s*및\s*수행|결론\s*도출\s*및\s*평가|결론\s*도출|문제\s*인식|탐구\s*설계|탐구\s*수행|자료\s*분석|문제\s*해결|계산|이해|파악|분석|비교|해석|추론|적용|분류|구분|판단|활용|탐구|설명|평가|구)\s*(?:하기|한다\.)$"
)


def classify(sub, phrase, long=False):
    t = clean(phrase)
    if sub == "영어":
        if re.search("어법|문법성", t):
            phrase = "어법"
        elif "도표" in t:
            phrase = "도표"
        elif "낱말" in t:
            phrase = "어휘"
        elif "가리키는대상" in t:
            phrase = "지칭"
        elif "문장이들어갈" in t:
            phrase = "문장삽입"
        return base.classify(sub, phrase, "", long)
    if sub == "수학":
        phrase = t.replace("문제를해결", "문제해결")
    m = ACTION.search(phrase)
    if not m:
        return
    action = clean(m[1])
    kind = {
        "문제해결": "문제 해결",
        "구": "계산",
        "이해": "개념 이해",
        "자료분석및해석": "자료 분석",
        "자료분석": "자료 분석",
        "문제인식및가설설정": "문제 인식 및 가설 설정",
        "탐구설계및수행": "탐구 설계 및 수행",
        "결론도출및평가": "결론 도출 및 평가",
        "결론도출": "결론 도출",
        "문제인식": "문제 인식",
        "탐구수행": "탐구 수행",
        "탐구설계": "탐구 설계",
    }.get(action, action)
    if sub == "수학":
        units, terms = math_axes(t)
        if not terms:
            return
        return dict(
            domain=sub,
            unit=units[0],
            concepts=terms,
            subunits=math_subunits(terms) or units,
            skills=[kind],
            item_type=kind,
        )
    name = re.sub(r"\s*(?:에\s*대해|[을를])$", "", phrase[: m.start()].strip()).strip()
    name = re.sub(r" ([들의를]|[을를])(?= |$)", r"\1", name)
    name = re.sub(r"\s*\(\s*m\s*o\s*l\s*\)", "(mol)", name)
    if (
        not re.fullmatch(r"[가-힣A-Za-z0-9·ⅠⅡ ,()‘’\-]{2,42}", name)
        or name.count("(") != name.count(")")
        or name.endswith(
            (
                "에",
                " 관한",
                " 및",
                "하여",
                "대한",
                "통해",
                "관련된",
                "주어진",
                " 따른",
                " 에서",
                " 위한",
                " 와",
                " 과",
                " 의",
                " 에",
                "을",
                "를",
            )
        )
    ):
        return
    if re.search(r"이다|오답|출제|하기 |한다|해설|[가-힣]다\.", name):
        return
    info = {}
    if sub == "한국사":
        periods = selected(HISTORY, clean(name))
        if not periods:
            return
        info.update(periods=periods, themes=selected(THEMES, clean(name)))
        units = periods
    else:
        units = selected(UNITS.get(sub.rstrip("ⅠⅡ"), {}), clean(name))
        if units:
            info["subunits"] = units
    unit = units[0] if len(units) == 1 else name
    basic = base.classify(sub, phrase)
    concepts = basic["concepts"] if basic and len(basic["concepts"]) > 1 else [name]
    skills = [kind]
    if "그래프" in name and kind in ["분석", "해석", "자료 분석"]:
        skills.append("그래프 해석")
    if "실험" in name and kind in ["분석", "해석", "자료 분석"]:
        skills.append("실험 분석")
    if "사례" in name and kind == "적용":
        skills.append("사례 적용")
    return dict(
        domain=sub,
        unit=unit,
        unit_is_concept=unit == name or sub == "한국사",
        concepts=concepts,
        item_type=kind,
        skills=skills,
        **info,
    )


SUBFIELDS = {
    "인문": {
        "철학": "철학|인식론|형이상학|실존주의",
        "윤리": "윤리학|도덕법칙|의무론",
        "역사": "역사학|역사서술|역사적사건",
        "심리": "심리학|인지심리|심리실험",
    },
    "사회": {
        "경제": "가격|시장가격|수요|공급|금리|주식|경제학|소득|물가|금융|환율|보험료",
        "법": "법률|법인|법적|손해배상|채권자|계약|소송|민법|형법|재판|소유권|의사표시",
        "정치": "선거|민주주의|정당정치|정치학",
        "사회학": "사회학|산업사회|위험사회",
        "행정": "행정법|행정기관|행정처분",
    },
    "과학": {
        "물리학": "전자기파|열역학|파동|운동량|광자|물리학|전기장|자기장",
        "화학": "화학반응|분자|이온|용액|화합물",
        "생명과학": "세포|생명체|효소|유전자|단백질|호르몬|면역|미생물",
        "지구과학": "지진파|지각변동|지층|천체|기압|태풍|해류|지진",
    },
    "기술": {
        "정보기술": "컴퓨터|알고리즘|프로그래밍|데이터베이스|딥러닝|인공지능|데이터압축",
        "공학": "공학|센서|반도체|전기회로|신호처리|자동차|트랜지스터",
        "산업기술": "제조공정|가공기술|생산공정",
    },
    "예술": {
        "미술": "미술|미술사조|아방가르드|회화작품",
        "음악": "음악|화성학|교향곡",
        "건축": "건축물|건축양식",
        "미학": "미학|예술가|예술철학|예술작품",
        "영화": "영화감독|영화이론",
    },
    "언어": {
        "언어학": "언어학|음운론|언어이론|언어기호|통사론",
        "언어철학": "언어의의미|의미내재주의|의미외재주의",
    },
}
GRAMMAR = {
    "음운론": "음운 변동|음운 체계|음절|자음|모음|음운|구개음화|음운의 변동",
    "형태론": "형태소|품사|단어 형성|단어의 형성|단어의 구성|합성어|파생어|접사|어근|조사|어미|용언|체언|동사|형용사",
    "통사론": "문장 성분|문장 구조|문장의 짜임|문장의 구조|안은문장|안긴문장|이어진문장|서술어의 자릿수|서술어의 문형",
    "의미론": "의미 관계|의미의 관계|중의성|동음이의어|다의어|유의어|반의어|단어의 의미",
    "문법 요소": "피동|사동|높임|부정 표현|시간 표현|시제|문장 종결|종결 표현",
    "국어 규범": "한글 맞춤법|맞춤법|띄어쓰기|표준 발음|표준어 규정",
    "담화": "담화의 맥락|담화 표지|지시 표현",
    "어휘 체계": "어휘 체계|고유어|외래어|한자어",
}


def grammar(t):
    middle = "중세국어" in t
    units, concepts = [], []
    for unit, options in GRAMMAR.items():
        hits = [x for x in options.split("|") if clean(x) in t]
        if hits:
            units.append(unit)
            concepts.extend(x for x in hits if not any(x != y and x in y for y in hits))
    if middle:
        units += ["국어사"]
        concepts += selected({"표기": "표기|이어적기|연철|분철", "현대 국어와 비교": "현대국어"}, t)
    if not concepts and not middle:
        return
    period = "중세 국어" if middle else "현대 국어"
    return dict(
        domain="문법",
        unit=period,
        subunits=units,
        concepts=uniq(concepts) or [period],
        item_type="문법 탐구",
        grammar_periods=[period],
    )


GENRES = "현대시 고전시가 현대소설 고전소설 희곡 시나리오 수필".split()
KIND = {
    "작품 비교": "작품간|공통점|차이점|작품비교",
    "외적 준거 적용": "외적준거",
    "보기 적용": "<보기>",
    "사례 적용": "사례|구체적상황",
    "추론적 이해": "추론|추리",
    "비판적 이해": "비판",
    "자료 해석": "자료해석|자료의해석|자료분석",
    "구조적 이해": "전개|글의구조|문단|구성방식",
    "어휘 이해": "어휘|문맥상|단어의|단어사용",
    "표현상 특징": "표현|서술상|서술방식",
    "화자와 서술자": "화자|서술자",
    "인물 심리": "인물의심리|심리상태",
    "인물 분석": "인물",
    "사건과 갈등": "사건|갈등",
    "배경 및 구성": "배경|구성",
    "소재와 상징": "소재|상징",
    "갈래 특성": "갈래",
    "작품 이해": "작품|시어|구절|시구|맥락|감상",
    "개념 이해": "개념|원리",
    "비교·통합": "비교|대조|통합",
    "내용 이해": "내용|정보|핵심|세부|사실|이해|의미",
}


def passage(group, pages, solution):
    lo, hi, page = group
    src = "\n".join(pages[page - 1 :])
    m = next((m for m in base.RANGE.finditer(src) if (int(m[1]), int(m[2])) == (lo, hi)), None)
    if not m:
        return "", [], {}
    raw = base.RANGE.split(src[m.end() :], 1)[0]
    # Scan the passage itself, excluding subsequent questions and answer options.
    passage = clean(re.split(r"(?<!\d)" + str(lo) + r"\.\s", raw, maxsplit=1)[0])
    name, works = base.passage_evidence(solution, pages, group)
    start = next((m for m in base.RANGE.finditer(solution) if (int(m[1]), int(m[2])) == (lo, hi)), None)
    if not name and start:
        header = re.search(
            r"\[([가-힣 ·]{2,18})\]\s*$", solution[max(0, start.start() - 40) : start.start()]
        )
        if header:
            name = header[1]
    name = clean(name)
    fields = [
        u
        for u in SUBFIELDS
        if u in name and not (u == "언어" and ("화법" in name or "매체" in name or name == "언어"))
    ]
    if "독서이론" in name:
        fields.append("독서 이론")
    genres = [g for g in GENRES if g in name]
    if ("갈래복합" in name or "갈래" in name and "복합" in name) and not genres:
        genres = ["복합 갈래"]
    if genres:
        if "복합" in name and len(genres) == 1 and genres != ["복합 갈래"]:
            genres = ["복합 갈래"]
        return "문학", genres, dict(works=works) if works else {}
    if re.search("문법|화법|작문|매체", name):
        return name, [], {}
    if not fields and name != "주제통합" and (name or not start):
        return name, [], {}
    details = []
    for u, options in SUBFIELDS.items():
        for concept, expr in options.items():
            hits = re.findall(expr, passage)
            if len(hits) >= 2 and (u in fields or len(set(hits)) > 1 or len(hits) >= 4):
                if (
                    u in fields
                    or u in ("예술", "언어")
                    or (not name and start or name == "주제통합")
                    and not fields
                ):
                    details.append(concept)
                    if u not in fields:
                        fields.append(u)
    if not fields:
        return name, [], {}
    return "독서", fields, dict(subfields=details) if details else {}


def korean(phrase, context):
    t = clean(phrase)
    domain, units, extra = context
    if domain in ("독서", "문학"):
        skills = selected(KIND, t)
        if domain == "독서":
            skills = [
                {
                    "작품 비교": "비교·통합",
                    "작품 이해": "내용 이해",
                    "인물 분석": "내용 이해",
                    "표현상 특징": "구조적 이해",
                }.get(s, s)
                for s in skills
            ]
        if not skills:
            return
        if len(skills) > 1 and "내용 이해" in skills:
            skills.remove("내용 이해")
        kind = skills[0]
        unit = "복합 갈래" if domain == "문학" and len(units) > 1 else "·".join(units)
        field = "genres" if domain == "문학" else "fields"
        return dict(
            domain=domain,
            unit=unit,
            unit_is_concept=True,
            concepts=[kind],
            item_type=kind,
            skills=uniq(skills),
            **{field: units},
            **extra,
        )
    if not domain and "단어의의미" in t:
        return
    if not domain or domain in ("문법", "언어", "화법·언어"):
        info = grammar(t)
        if info:
            return info
    types = selected(
        {
            "발표": "발표",
            "토의": "토의",
            "토론": "토론",
            "협상": "협상",
            "대화": "대화",
            "작문": "작문|글쓰기|고쳐쓰기|초고",
            "매체": "매체",
        },
        t,
    )
    if len(types) != 1:
        return
    unit = types[0]
    abilities = selected(
        {
            "말하기 방식": "말하기|의사소통",
            "계획 반영": "계획",
            "자료 활용": "자료",
            "표현 전략": "표현|전략",
            "내용 생성": "생성",
            "내용 수정": "수정|고쳐쓰기",
            "내용 이해": "내용|특징|역할",
            "정보 전달": "정보전달|정보구성",
        },
        t,
    )
    if not abilities:
        return
    return dict(
        domain=unit if unit in ("작문", "매체") else "화법",
        unit=unit,
        concepts=abilities,
        item_type=abilities[0],
        skills=abilities,
    )
