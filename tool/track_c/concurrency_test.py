"""Run on disposable Unix-socket fixture DB only. Verify owner locking across two connections."""
import os
import subprocess
import uuid
from concurrent.futures import ThreadPoolExecutor

if not (os.environ.get("PGDATABASE", "").startswith("tc_verify_") and os.environ.get("PGHOST","").startswith("/")):
    raise SystemExit("isolated tc_verify_* database required")


def query(statement):
    return subprocess.run(["psql", "-XAtq", "-v", "ON_ERROR_STOP=1", "-c", statement],
                          text=True, capture_output=True, timeout=20)


owner = str(uuid.uuid4())
assert query(f"insert into auth.users(id) values('{owner}')").returncode == 0
try:
    sql = f"""begin;
    set local request.jwt.claim.sub='{owner}';
    set local role authenticated;
    select public.admissions_goal_save(gen_random_uuid(),0,
    (public.admissions_search('연대 미래',2028,false)->0->>'university_id')::uuid,
    2028,null,null,'동시 등록','{{}}');
    select pg_sleep(0.3);commit;"""
    with ThreadPoolExecutor(2) as pool:
        results = list(pool.map(query, [sql, sql]))
    assert sum(r.returncode == 0 for r in results) == 1, results
    assert any("GOAL_DUPLICATE" in r.stderr for r in results), results
    assert query(f"select count(*) from public.admissions_goals where user_id='{owner}'").stdout.strip() == "1"
finally:
    assert query(f"delete from auth.users where id='{owner}'").returncode == 0
assert query(f"select count(*) from public.admissions_goals where user_id='{owner}'").stdout.strip() == "0"
print("concurrent duplicate and account cascade PASS")
