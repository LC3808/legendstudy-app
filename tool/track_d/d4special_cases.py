"""Emit rollback-only fixtures for D4. All marks and responses are synthetic."""
import json
from d4special import build, DATA, BN, CJ, DG, DN

rules = build()
assert rules == json.loads((DATA / 'd4special.json').read_text())
print("""begin;
do $$begin
 if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
  raise exception 'local only';
 end if;
end$$;""")


def literal(x):
    return "'" + json.dumps(x, ensure_ascii=False).replace("'", "''") + "'::jsonb"


def check(row, marks, expected, omit=None):
    assert set(marks) <= {f['key'] for f in row['fields']}
    reject = '' if omit is None else f" or actual->'parts' @> '[{{\"label\":\"{omit}\"}}]'"
    print(f"""do $$declare actual jsonb;
    begin
     actual:=app96_private.d4_result({literal(row)},{literal(marks)},null,null);
     if (actual @> {literal(expected)}) is not true{reject} then
      raise exception '{row['id']} %',actual;
     end if;
    end$$;""")


def eligible(row, status, response):
    check(row, response, dict(eligibility=dict(status=status), minimum=dict(status='none')))


for r in rules:
    yes = {k: 1 for k in r['checks']}
    assert yes
    eligible(r, 'unknown', {})
    eligible(r, 'met', yes)
    last = next(reversed(yes))
    eligible(r, 'unmet', {**yes, last: 2})
    eligible(r, 'university', {**yes, last: 3})
    if r['mode'] == 'information':
        check(r, yes, dict(score=None, parts=[]))
    elif r['university'] == BN:
        values = dict(ko=120, math=130, english=2, inq1=60, inq2=65)
        check(r, values, dict(score=658.75, state='full', maximum=800))
        check(r, dict(values, ko=180, math=170, english=1, inq1=85, inq2=90), dict(score=800))
        check(r, dict(values, english=9), dict(score=468.75))
        check(r, {k: v for k, v in values.items() if k != 'inq2'}, dict(score=None, state='partial'))
    elif r['university'] == DN:
        for i, en in enumerate([150, 147, 142, 134, 124, 110, 90, 65, 0], 1):
            check(r, dict(english=i), dict(score=None, state='partial', parts=[dict(label='영어', value=en)]))
        for late, deduction in [(0, -2), (2, -2), (3, -3), (7, -4)]:
            check(r, dict(attendance=1, late=late, absences=2),
                  dict(score=None, parts=[dict(label='출결 감점', value=deduction)]))
        for values in [dict(attendance=1, absences=2), dict(attendance=2, late=2, absences=2), {}]:
            check(r, values, dict(score=None), omit='출결 감점')
    elif r['university'] == CJ:
        table = ([250, 240, 223, 193, 150, 100, 58, 28, 0] if r['id'].endswith('general')
                 else [200, 192, 178, 154, 120, 80, 46, 22, 0])
        for i, en in enumerate(table, 1):
            check(r, dict(english=i), dict(score=None, state='partial', parts=[dict(label='영어', value=en)]))
    else:
        assert r['university'] == DG
        values = dict(ko=120, math=130, english=2, history=3)
        for i, history in enumerate([5, 5, 4.5, 4, 3.5, 3, 2.5, 2, 1.5], 1):
            check(r, dict(values, history=i), dict(score=None, state='partial',
                  parts=[dict(label='한국사', value=history), dict(label='영어', value=98)]))
        for days, deduction in [(0, 0), (3, 0), (4, -1), (6, -1), (7, -2), (9, -2)]:
            check(r, dict(values, absences=days), dict(score=None, parts=[dict(label='출결 감점', value=deduction)]))
        check(r, dict(values, absences=10), dict(score=None), omit='출결 감점')
        check(r, values, dict(score=None), omit='출결 감점')
print("rollback;")
