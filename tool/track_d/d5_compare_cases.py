"""Generate isolated SQL regression checks for the historical comparisons."""
import json
from collections import Counter
from d5_compare import comparisons, SERIES


def sql(value):
    return "'" + json.dumps(value, ensure_ascii=False).replace("'", "''") + "'::jsonb"


def check(r, v, expected=None):
    global count
    count += 1
    small = {k: r[k] for k in ('mode', 'scale', 'formula', 'fields', 'year')}
    small['fields'] = [r['fields'][0]]
    print(f"""do $$declare n numeric;
      begin
      n:=app96_private.d5compare({sql(small)}, {sql(v)});
      if n is distinct from {expected if expected is not None else 'null'} then
        raise exception 'D5 comparison {r["formula"]} case {count} got %', n;
      end if; end$$;""")


if __name__ == '__main__':
    print("""begin;
    do $$begin
     if session_user<>'localqa' or inet_server_addr() is not null or current_setting('listen_addresses')<>'' then
      raise exception 'local only';
     end if;
    end$$;""")
    count = 0
    rules = list(comparisons())
    assert len({r['id'] for r in rules}) == len(rules)
    assert len({r['supersedes'] for r in rules if 'supersedes' in r}) == 38
    stats = Counter()
    unique = set()
    for r in rules:
        for ref in r['benchmarks']:
            assert ref['revision'] == r['revision'] and ref['sha256'] == r['source']['sha256']
            assert ref['route_id'] not in unique
            unique.add(ref['route_id'])
            for m in ref['metrics']:
                stats[('supersedes' in r, m['unit'])] += 1
        f = r['formula'][6:]
        t = dict(entry_year=r['year']-3, scale=9, subject='수학', name='수학', credits=2, kind='rank', grade=2)
        ranks = [dict(t, year=i//2+1, term=i%2+1) for i in range(5)]
        elective = dict(t, year=2, term=1, category='career', name='기하', kind='career',
                        achievement='B', distribution={'A': 20, 'B': 40, 'C': 40})
        del elective['grade']
        extras = [dict(elective, name='진로'+str(i)) for i in range(3)]
        data = ranks + extras
        v = dict(exam_kind='manual', same_basis=1, department=0, courses=data)
        if f in SERIES:
            check(r, v)
            check(r, dict(v, series=0))
            v['series'] = 1
        # Independently calculated uniform 2등급 + B, three courses.
        expected = dict(five=2, all=2, hufs=2, weighted=2, pnu=79.2, sg=790, ku=697.9,
                        hy24=971.25, hy25=864, ew24=760, ew25=752, uos24=979, uos25=979,
                        kmu=988.5)[f]
        check(r, v, expected)
        check(r, dict(v, courses=[], mean=2), 2)
        check(r, dict(v, mean=2))
        check(r, dict(v, same_basis=0))
        check(r, dict(v, exam_kind='mock'))
        check(r, dict(v, courses=data[1:]))
        check(r, dict(v, courses=data+[data[0]]))
        for wrong in [dict(scale=5), dict(grade=0), dict(entry_year=r['year']-2), dict(credits=0)]:
            check(r, dict(v, courses=[dict(data[0], **wrong)]+data[1:]))
        if f=='sg':
            check(r, dict(v, courses=ranks+[dict(elective, distribution=None)]))
        if f in ('five','all','weighted','hufs'):
            more = dict(ranks[0], name='역사', subject='한국사', grade=8, credits=5)
            check(r, dict(v, courses=ranks+[more]), 3 if f=='all' else 2)
            more.update(subject='사회')
            check(r, dict(v, courses=ranks+[more]), 4 if f=='weighted' else 3)
            if f=='hufs':
                check(r, dict(v, courses=ranks+[more], series=2), 2)
        if f=='pnu':
            check(r, dict(v, courses=ranks+[dict(ranks[0], grade=1, credits=1, name='확률')]), 79.2727)
        if f=='hy24':
            check(r,dict(v, courses=data+[dict(elective, credits=3)]))
    assert stats == {(True,'점'):1134, (True,'등급'):999, (False,'등급'):372}
    print(f"select 'D5_COMPARE {count} cases checked'; rollback;")
