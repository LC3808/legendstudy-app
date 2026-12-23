"""Opt-in Flutter integration adapter for the synthetic M9 Unix socket fixture."""

import json
import os
from pathlib import Path
import subprocess
import sys
from uuid import UUID

ROOT = Path("/private/tmp/m9plus")
TYPES = dict(
    p_owner="uuid",
    p_attempt="uuid",
    p_origin="uuid",
    p_question="uuid",
    p_request="uuid",
    p_set="uuid",
    p_revision="text",
    p_action="text",
    p_size="int",
    p_answer="int",
    p_resource="uuid",
)


def rpc(args, db):
    if db not in ("m9app", "m9web", "m9check"):
        raise ValueError("unknown fixture")
    params = []
    values = []
    for k, v in args.items():
        t = TYPES[k]
        if v is None:
            params.append(f"{k}=>null::{t}")
            continue
        if t == "uuid":
            v = UUID(v)
        values += ["-v", f"{k}={v}"]
        params.append(f"{k}=>:'{k}'::{t}")
    name = "app96_m9_session" if "p_action" in args else "app96_m9"
    if "p_resource" in args:
        name = "app96_m9_pdf_allowed"
    binary = Path("/opt/homebrew/opt/postgresql@17/bin/psql")
    cmd = [
        str(binary) if binary.is_file() else "psql",
        "-XAtq",
        "-h",
        str(ROOT / "socket"),
        "-U",
        "localqa",
        "-d",
        db,
        "-v",
        "ON_ERROR_STOP=1",
        *values,
    ]
    sql = f"""do $$begin
    if session_user<>'localqa' or current_setting('listen_addresses')<>'' then raise exception 'not a fixture'; end if;
    end$$;
    set role authenticated;
    set qa.owner='00000000-0000-0000-0000-000000000001';
    set qa.allowed='true';
    select to_json(public.{name}({",".join(params)}));"""
    return json.loads(
        subprocess.check_output(cmd, input=sql, text=True, env={"PATH": os.environ["PATH"]})
    )


if __name__ == "__main__":
    print(
        json.dumps(
            rpc(json.loads(sys.argv[2] if len(sys.argv) > 2 else sys.stdin.read()), sys.argv[1])
        )
    )
