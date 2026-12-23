"""Build a disposable test script with the shipped keys and synthetic attempts.
Pipe into a fresh PG17 socket-only localqa test cluster. Never a remote client.
"""

import sys
from uuid import UUID

from bundle import build
from catalog import HERE, eligible
from verify import fixture

sys.path.insert(0, str(HERE.parents[2] / "tool"))
from m9_expand import key_rows  # noqa: E402

OWNER = UUID(int=1)
ORIGIN = "315e1d27-46d6-5931-a8fe-fadd07c74d21"


def setup():
    for statement in fixture():
        if "create table app96_private.m9_tags" in statement:
            break
        yield statement
    yield (HERE.parent / "app96/grade_goals.sql").read_text()
    items = eligible()
    tags = {q["answer_key_version_id"]: q for q in items}
    rows = key_rows()[1]
    for k, t in tags.items():
        exam, es = t["exam_id"], t["exam_subject_id"]
        title = f"{t['year']}년 {t['month']}월 고{t['grade']} 학력평가"
        yield f"""insert into public.content_items values('{exam}','{exam}','{title}',true) on conflict do nothing;
        insert into public.exam_subjects values('{es}','{exam}',true) on conflict do nothing;
        insert into public.resources values('{t["paper_id"]}','{exam}','{es}',true,'question'),
          ('{t["solution_id"]}','{exam}','{es}',true,'answer_explanation') on conflict do nothing;
        insert into public.mock_exam_scoring_availability_v4 values('{k}','{es}','공통','scoring_available');"""
        for q in rows[k]:
            accepted = "array[" + ",".join(map(str, q["accepted_answers"])) + "]::smallint[]"
            yield f"""insert into public.exam_questions values('{q["question_id"]}','{k}',{q["question_number"]},
             {q["points"]},{accepted},'{q["answer_type"]}',{q["all_credit"]});"""
    yield "analyze;"
    yield from build()
    yield f"""insert into auth.users values('{OWNER}'),('{UUID(int=2)}');
    insert into app96_private.qa values('{OWNER}');"""
    t = next(q for q in items if q["question_id"] == ORIGIN)
    peers = [
        k
        for k, q in tags.items()
        if t["subject"] == q["subject"]
        and q["curriculum"] == t["curriculum"]
        and q["exam_id"] != t["exam_id"]
    ]
    ordered = [t["answer_key_version_id"]] * 2 + peers[:3]
    for j, k in enumerate(ordered, 6):
        a = UUID(int=j)
        es = tags[k]["exam_subject_id"]
        yield f"""insert into public.mock_exam_attempts values('{a}','{OWNER}','{es}',
        '2026-{j:02}-15','{k}',{len(rows[k])});
        insert into public.mock_exam_answers select '{a}',question_id,
        case when question_id='{ORIGIN}' then 1 when question_number=2 then null else 1 end,
        (question_number>3 and question_id<>'{ORIGIN}'),points,
        case when question_number>3 and question_id<>'{ORIGIN}' then points else 0 end from public.exam_questions
        where answer_key_version_id='{k}';"""


if __name__ == "__main__":
    print("\\set ON_ERROR_STOP on")
    for statement in setup():
        print(statement)
