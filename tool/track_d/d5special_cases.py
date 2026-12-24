"""Emit isolated D5 regression and official workbook comparisons."""
from decimal import Decimal, ROUND_HALF_UP
import json

from d5special import DEST, cells

print("""begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
  raise exception 'local only';
 end if;
end$$;""")


def literal(x):
    return "'" + json.dumps(x, ensure_ascii=False).replace("'", "''") + "'::jsonb"


def check(marks, points=None, **extra):
    assert set(marks) <= {f['key'] for f in row['fields']}
    if points is not None and row['complete']:
        extra['state'] = 'full'
    print(f"""do $$declare actual jsonb;
    begin
     actual:=app96_private.d5_result({literal(row)},{literal(marks)},null,null);
     if (actual @> {literal(dict(score=points, **extra))}) is not true then
      raise exception '{prior} %',actual;
     end if;
    end$$;""")


workbook = cells(1)
for row in json.loads(DEST.read_text()):
    prior = row.get('supersedes',row['id'])
    t = row['formula']
    check({})
    if t == 'ku':
        marks = dict(ko=139, math=135, english=2, history=1, inq1=83, inq2=96, inq1_kind=2, inq2_kind=2)
        assert list(marks.values())[:6] == [workbook[k] for k in ('D6', 'E6', 'F8', 'C8', 'G7', 'H7')]
        n = {'academic': 17, 'special': 18, 'vocational': 19}.get(prior.split('-')[-1], 16)
        for i in range(1, len(row['ratio'])):
            check(dict(marks, stream=i), workbook[f'{chr(66+i)}{n}'])
        check(marks)
        check(dict(marks, stream=1, inq1_kind=0))
        check(dict(marks, stream=3, inq1_kind=1, inq2_kind=1), workbook[f'E{n}'])
        if prior.endswith('general'):
            check(dict(marks, stream=2, inq1_kind=1), 671.1531)
            check(dict(marks, stream=5, math=0), workbook['G16'])
            check(dict(marks, stream=5), workbook['G16'])
        if prior.endswith('vocational'):
            check(dict(marks, stream=2, inq1_kind=3))
            table = cells(2)
            for i in range(101):
                for kind, col in [(1, 'B'), (3, 'C')]:
                    before = Decimal(str(table[col+str(102-i)]))
                    expected = ((274+before*Decimal('1.6'))*1000/560-3).quantize(Decimal('.0001'), ROUND_HALF_UP)
                    check(dict(marks, stream=3, inq1=i, inq2=i, inq1_kind=kind, inq2_kind=kind), float(expected))
    elif t == 'snu':
        marks = dict(ko=140, math=140, english=1, history=1, inq1=60, inq2=55)
        for s, add, delta in [(1, dict(language=1), 0), (1, dict(language=9), -3.5),
                              (2, dict(science=2), 3), (2, dict(science=3), 5)]:
            check(dict(marks, stream=s, **add), parts=[dict(label='환산 전 수능 합계', value=400+delta)])
        cap = row['maximum']
        for low, high, expected in [(400,400,cap), (399,401,cap-1), (380,420,cap*.875),
                                    (400,400+cap//4,cap*.75), (401,410,None)]:
            check(dict(marks, stream=1, language=2, cohort_min=low, cohort_max=high), expected)
        check(dict(marks, stream=2))
        check(dict(marks, stream=1))
    elif t == 'gj':
        marks = dict(ko=100, math=100, inq1=100, inq2=100, csat=1)
        for i in range(1,10):
            check(dict(marks, english=i, history=i), 1010-10*i+2-(i-1)//2*.5)
        check(dict(marks, english=2, history=5, inq1=73), 957.25)
        check(dict(marks, english=2, history=5, csat=2))
        check(dict(marks, english=2))
    elif t == 'cc':
        for i in range(1,10):
            check(dict(g_en=i, history=i, g_ko=5, g_math=5, g_inq1=5, g_inq2=5),
                  minimum=dict(status='met' if i<=4 else 'unmet'),
                  parts=[dict(label='영어',value=[100,95,88,76,59,39,22,10,0][i-1]),
                         dict(label='한국사 가산점',value=[10,9.8,9.6,9.4,0,0,0,0,0][i-1])])
    elif t == 'jj':
        i = int(prior[-1])
        marks = {f['key']: {'csat':1, 'english':2, 'history':5, 'ko':80, 'math':90, 'inq1':85, 'inq2':70}[f['key']]
                 for f in row['fields'] if f['key'] != 'voc'}
        check(marks, [874.8, 884.8, 839.8, 884.8, 528.8, 530.3, 359.8][i-1])
        check(dict(marks, csat=0))
        if 'inq' in row['weights']:
            check(dict(marks, voc=100), [919.8, 929.8, None, 922.3, 555.8, 557.3][i-1])
            check({k:v for k,v in marks.items() if k!='inq1'})
        check({k:(1 if k in ('csat', 'english', 'history') else 100) for k in marks}, row['maximum'])
    elif t == 'cb':
        marks = {f['key']: 1 if f['key'] in ('domestic','csat','english') else f['max'] for f in row['fields']}
        check(marks, row['maximum'])
        check(dict(marks, ko_max=1))
        check(dict(marks, csat=2))
        check(dict(marks, ko=60, ko_max=125, english=2), [966.8, 977.2, 456.4, 602.04][int(prior[-1])-1])
    elif t == 'percentile':
        marks = dict(ko=90, math=80, english=2, sat=1, inq2=60)
        if row['stem']:
            check(marks, 80.5)
        else:
            check(marks)
            check(dict(marks, inq1=50), 82)
            check(dict(marks, inq1=50, voc=90), 89.5)
    else:
        marks = dict(ko=140, math=130, inq1=70, inq2=60, english=1, history=1, sat=1, subjects_ok=1)
        if prior == 'sp-kent28-sat':
            check(marks, parts=[dict(label='수능 반영분',value=360)])
            for i in range(1,6):
                check(dict(marks, engineering=i), 385-i*5)
        else:
            check(marks, 508)
            check(dict(marks, subjects_ok=2), 0)
            check(dict(marks, subjects_ok=0))
print('rollback;')
