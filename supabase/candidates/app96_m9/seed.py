"""Print a pinned QA-only metadata seed. No connections or changes to the QA allowlist."""
from hashlib import sha256
import json
from pathlib import Path

PILOT = Path(__file__).resolve().parents[3] / 'data/m9/verified.json'
DIGEST = '20c3e27b94ee8fe01eef0ddfb2dc13689f8be90055d760565465d1fa20428b4e'


def seed():
    raw = PILOT.read_bytes()
    if sha256(raw).hexdigest() != DIGEST:
        raise ValueError('classification revision must be reviewed')
    data = json.dumps(json.loads(raw), ensure_ascii=False).replace("'", "''")
    return f"""begin;
    insert into app96_private.m9_tags(revision,question_id,tag,active)
    select s->>'revision',(v->>'question_id')::uuid,v,true
      from (select '{data}'::jsonb s) x,jsonb_array_elements(s->'items') v;
    do $$begin
      if (select count(*) from app96_private.m9_ready where revision='m9-2015-20261223.1')<>96
         or (select count(*) from app96_private.m9_tags where active)<>96
      then raise exception 'M9_REGISTRY_MISMATCH'; end if;
    end$$;
    commit;"""


if __name__ == '__main__':
    print(seed())
