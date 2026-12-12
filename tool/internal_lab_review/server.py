"""Disposable synthetic SQL review server. Loopback only; never connects remotely.

python3 tool/internal_lab_review/server.py --port 8765
SQL data persists between Flutter sessions until this process exits. No real data.
"""
from contextlib import contextmanager
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlsplit
import argparse
import json
import os
import socket
import subprocess
import tempfile
import uuid
import sys

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT))
from tool.internal_admissions.service import dispatch as admission_dispatch
from tool.internal_admissions.adapter import RequestError
from tool.essay_lab.school_generation import SchoolGenerationReviewService
from tool.essay_lab.school_generation_v2 import SchoolGenerationMultiReviewService

BIN = Path('/opt/homebrew/opt/postgresql@17/bin')
OWNER = '00000000-0000-0000-0000-000000000001'
TOKEN = 'synthetic-review-only'  # Public fixture marker, never a production credential.
RPCS = {
    'internal_admissions_catalog': (), 'internal_admissions_goal_list': (),
    'internal_admissions_goal_save': ('p_id', 'p_expected', 'p_request', 'p_catalog_id'),
    'internal_admissions_goal_remove': ('p_id', 'p_expected', 'p_request'),
    'internal_admissions_scenario_list': ('p_catalog_id',),
    'internal_admissions_scenario_save': ('p_id', 'p_expected', 'p_request', 'p_catalog_id', 'p_payload'),
    'internal_admissions_scenario_remove': ('p_id', 'p_expected', 'p_request'),
    'internal_admissions_analyze': ('p_catalog_id', 'p_scenario', 'p_csat'),
    'internal_grade_list': (), 'internal_grade_metrics': (),
    'internal_grade_save': ('p_id', 'p_expected', 'p_request', 'p_context', 'p_values'),
    'internal_grade_remove': ('p_id', 'p_expected', 'p_request'),
    'internal_grade_save_batch': ('p_request', 'p_items'),
    'internal_grade_draft_get': (),
    'internal_grade_draft_save': ('p_request', 'p_expected', 'p_payload'),
    'internal_grade_draft_remove': ('p_request', 'p_expected'),
}
ERRORS = ('REVISION_CONFLICT', 'REQUEST_REUSED', 'RECORD_DELETED', 'AUTH_REQUIRED',
          'ACADEMIC_CONTEXT', 'GRADE_RANGE', 'SCHEME_CONTEXT', 'FIELD_NOT_APPLICABLE',
          'NUMERIC_RANGE', 'WEIGHT_AMBIGUOUS', 'DISTRIBUTION', 'DISTRIBUTION_TOTAL',
          'COHORT_REVIEW_REQUIRED', 'COURSE_PROFILE', 'COMPLETION', 'ACHIEVEMENT',
          'TERM_IDENTITY_IMMUTABLE', 'REPLACEMENT_KEY', 'REPLACEMENT_REQUIRED', 'REPLACEMENT_STATUS',
          'REPLACEMENT_SCOPE', 'REPLACEMENT_CYCLE', 'REPLACEMENT_CONFLICT',
          'REPLACEMENT_REFERENCED', 'EXCEPTION_EVIDENCE_REQUIRED', 'COMPLETION_FIELDS_NOT_RECORDED',
          'RECORDING_YEAR_UNSUPPORTED', 'RECORDING_CONTEXT', 'DELIVERY_RANK_NOT_RECORDED',
          'EARNED_CREDITS_RANGE', 'INPUT_TOO_LARGE', 'BATCH_ITEMS', 'BATCH_SIZE', 'BATCH_ITEM',
          'BATCH_DUPLICATE_ID', 'DRAFT_PAYLOAD', 'DRAFT_SIZE', 'DRAFT_CHANGED', 'INVALID_REQUEST', 'OCR_PROVENANCE', 'OCR_SOURCE_DUPLICATE', 'CATALOG_NOT_FOUND', 'GOAL_ALREADY_EXISTS', 'GOAL_LIMIT', 'SCENARIO_ALREADY_EXISTS', 'SCENARIO_PAYLOAD', 'SCENARIO_TITLE',
          'SCENARIO_EMPTY', 'SCENARIO_COURSE_IDS', 'SCENARIO_COURSE_NOT_FOUND', 'SCENARIO_CONTEXT',
          'SCENARIO_COURSES', 'SCENARIO_COURSE_FIELDS', 'CSAT_SCENARIO_ONLY')


def clean_env():
    return {k: v for k, v in os.environ.items() if not k.startswith('PG')}


def command(args, **kwargs):
    return subprocess.run([str(x) for x in args], text=True, capture_output=True,
                          check=True, timeout=30, env=clean_env(), **kwargs)


@contextmanager
def synthetic_database():
    with tempfile.TemporaryDirectory(prefix='legendstudy-lab-review-') as name:
        base = Path(name)
        with socket.socket() as sock:
            sock.bind(('127.0.0.1', 0))
            port = sock.getsockname()[1]
        command([BIN/'initdb', '-D', base/'pg', '-A', 'trust', '-U', 'postgres', '--no-locale', '-E', 'UTF8'])
        command([BIN/'pg_ctl', '-D', base/'pg', '-l', base/'postgres.log', '-o',
                 f'-p {port} -h 127.0.0.1 -k {name}', 'start'])
        try:
            def sql(query):
                result = command([BIN/'psql', '-X', '-qAt', '-h', '127.0.0.1', '-p', port,
                                  '-U', 'postgres', '-d', 'postgres', '-v', 'ON_ERROR_STOP=1'], input=query)
                return result.stdout.strip()
            sql((ROOT/'supabase/candidates/internal_grades_phase1/fixture.sql').read_text())
            sql("set legendstudy.isolated='yes';\n" +
                (ROOT/'supabase/candidates/internal_grades_phase1/candidate.sql').read_text())
            admissions = ROOT/'supabase/candidates/internal_admissions_phase1'
            sql((admissions/'fixture.sql').read_text())
            sql((admissions/'candidate.sql').read_text())
            sql((admissions/'catalog_seed.sql').read_text())
            sql((admissions/'scenario.sql').read_text())
            yield sql
        finally:
            command([BIN/'pg_ctl', '-D', base/'pg', '-m', 'fast', 'stop'])


def rpc(sql, name, params):
    if name not in RPCS or not isinstance(params, dict) or set(params) != set(RPCS[name]):
        raise ValueError('INVALID_REQUEST')
    if name == 'internal_admissions_analyze':
        class Backend:
            def rpc(self, n, p): return rpc(sql, n, p)
        return admission_dispatch(name, params, Backend())
    args = []
    for key in RPCS[name]:
        value = params[key]
        if key in ('p_id', 'p_request', 'p_catalog_id'):
            args.append("'" + str(uuid.UUID(value)) + "'::uuid")
        elif key == 'p_expected':
            if type(value) is not int or not 0 <= value <= 2147483647:
                raise ValueError('INVALID_REQUEST')
            args.append(str(value))
        else:
            if key == 'p_items':
                if not isinstance(value, list):
                    raise ValueError('INVALID_REQUEST')
            elif not isinstance(value, dict):
                raise ValueError('INVALID_REQUEST')
            encoded = json.dumps(value, ensure_ascii=False, allow_nan=False).replace("'", "''")
            args.append("'" + encoded + "'::jsonb")
    result = sql("begin; set local role authenticated; "
                 f"set local test.uid='{OWNER}'; set local test.allowed='true'; "
                 f"select public.{name}({','.join(args)}); commit;")
    return None if name in ('internal_grade_remove', 'internal_admissions_goal_remove', 'internal_admissions_scenario_remove') else json.loads(result)


def handler(sql):
    generation = SchoolGenerationReviewService(isolated_fixture=True, owner=OWNER)
    generation_v2 = SchoolGenerationMultiReviewService(isolated_fixture=True, owner=OWNER)
    class Handler(BaseHTTPRequestHandler):
        def log_message(self, *_):
            pass  # Never log grade values or payloads.

        def origin_allowed(self):
            origin = self.headers.get('Origin')
            if origin is None:
                return True
            try:
                parsed = urlsplit(origin)
                return (parsed.scheme == 'http' and parsed.hostname in ('127.0.0.1', 'localhost')
                        and parsed.username is None and not parsed.path and not parsed.query)
            except ValueError:
                return False

        def reply(self, status, value):
            data = json.dumps(value, ensure_ascii=False, allow_nan=False).encode()
            self.send_response(status)
            self.send_header('Content-Type', 'application/json; charset=utf-8')
            self.send_header('Cache-Control', 'no-store')
            self.send_header('Content-Length', str(len(data)))
            if self.origin_allowed() and self.headers.get('Origin'):
                self.send_header('Access-Control-Allow-Origin', self.headers['Origin'])
                self.send_header('Vary', 'Origin')
                self.send_header('Access-Control-Allow-Headers', 'Content-Type, X-Lab-Review')
                self.send_header('Access-Control-Allow-Methods', 'POST, OPTIONS')
            self.end_headers()
            self.wfile.write(data)

        def do_OPTIONS(self):
            self.reply(200 if self.origin_allowed() else 403, {})

        def do_POST(self):
            if not self.origin_allowed() or self.headers.get('X-Lab-Review') != TOKEN:
                self.reply(403, {'error': 'REVIEW_ONLY'})
                return
            name = self.path.removeprefix('/rpc/') if self.path.startswith('/rpc/') else ''
            try:
                length = int(self.headers.get('Content-Length', '0'))
                if not 0 < length <= 1200000 or (name not in RPCS and not self.path.startswith('/school-generation/')):
                    raise ValueError('INVALID_REQUEST')
                params = json.loads(self.rfile.read(length), parse_constant=lambda _: (_ for _ in ()).throw(ValueError()))
                if self.path.startswith('/school-generation/'):
                    service = generation_v2 if self.path.startswith('/school-generation/v2/') else generation
                    self.reply(200, service.dispatch('POST', self.path, params))
                else:
                    self.reply(200, rpc(sql, name, params))
            except RequestError as error:
                self.reply(422, {'error': str(error)})
            except (ValueError, TypeError, AttributeError):
                self.reply(400, {'error': 'INVALID_REQUEST'})
            except subprocess.CalledProcessError as error:
                code = next((c for c in sorted(ERRORS, key=len, reverse=True) if c in error.stderr), 'VALIDATION_FAILED')
                self.reply(409 if code in (*ERRORS[:3], 'DRAFT_CHANGED', 'OCR_SOURCE_DUPLICATE') else 422, {'error': code})
            except subprocess.TimeoutExpired:
                self.reply(503, {'error': 'DATABASE_TIMEOUT'})
    return Handler


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument('--port', type=int, default=8765)
    args = parser.parse_args()
    with synthetic_database() as sql:
        server = ThreadingHTTPServer(('127.0.0.1', args.port), handler(sql))
        print(f'SYNTHETIC ONLY: http://127.0.0.1:{server.server_port}; stop erases review data', flush=True)
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
        finally:
            server.server_close()


if __name__ == '__main__':
    main()
