"""Loopback HTTP transport for the existing admissions service behind HTTPS.

Browser origins are explicit HTTPS origins; no wildcard, cookies, proxy-header
trust, or privileged Supabase credentials. Deployment is separate from this code.
"""
from decimal import Decimal
from http.server import BaseHTTPRequestHandler
import json
import re
from urllib.parse import urlsplit


def origins(value):
    result = set()
    for origin in value:
        parsed = urlsplit(origin)
        if (parsed.scheme != 'https' or not parsed.hostname or parsed.username
                or parsed.password or parsed.path or parsed.query or parsed.fragment
                or parsed.port not in (None, 443) or any(c.isspace() for c in origin)):
            raise ValueError('EXACT_HTTPS_WEB_ORIGIN_REQUIRED')
        result.add(origin)
    return frozenset(result)


def handler(backend_factory, dispatch, request_error, *, allowed_origins=()):
    allowed = origins(allowed_origins)

    class Handler(BaseHTTPRequestHandler):
        def setup(self):
            super().setup()
            self.connection.settimeout(20)

        def log_message(self, *_):
            pass  # Never emit request bodies, bearer tokens, or student data.

        def fail(self, code):
            raise request_error(code)

        def boundary(self):
            port = self.server.server_port
            if self.headers.get_all('Host') is None or len(self.headers.get_all('Host')) != 1:
                self.fail('HOST_FORBIDDEN')
            if self.headers['Host'] not in {f'127.0.0.1:{port}', f'localhost:{port}'}:
                self.fail('HOST_FORBIDDEN')
            values = self.headers.get_all('Origin', [])
            if len(values) > 1 or (values and values[0] not in allowed):
                self.fail('ORIGIN_FORBIDDEN')
            if not re.fullmatch(r'/rpc/[a-z][a-z0-9_]*', self.path):
                self.fail('INVALID_REQUEST')

        def reply(self, status, result=None):
            raw = b'' if result is None else json.dumps(
                result, ensure_ascii=False, allow_nan=False, default=str).encode()
            self.send_response(status)
            self.send_header('Content-Type', 'application/json; charset=utf-8')
            self.send_header('Cache-Control', 'no-store')
            self.send_header('X-Content-Type-Options', 'nosniff')
            self.send_header('Vary', 'Origin')
            self.send_header('Content-Length', str(len(raw)))
            self.send_header('Connection', 'close')
            values = self.headers.get_all('Origin', [])
            if len(values) == 1 and values[0] in allowed:
                self.send_header('Access-Control-Allow-Origin', values[0])
                if self.command == 'OPTIONS' and status == 204:
                    self.send_header('Access-Control-Allow-Methods', 'POST')
                    self.send_header('Access-Control-Allow-Headers', 'authorization, content-type')
            self.end_headers()
            self.close_connection = True
            if raw:
                self.wfile.write(raw)

        def reject(self, error):
            code = str(error)
            if not re.fullmatch('[A-Z0-9_]{1,100}', code):
                code = 'REQUEST_REJECTED'
            if code.startswith('AUTH_') or code in {'HOST_FORBIDDEN', 'ORIGIN_FORBIDDEN'}:
                status = 403
            elif code in {'REVISION_CONFLICT', 'REQUEST_REUSED', 'RECORD_DELETED', 'GRADE_SNAPSHOT_CHANGED_RETRY'}:
                status = 409
            elif code in {'BACKEND_UNAVAILABLE', 'BACKEND_RESPONSE_BUDGET', 'FEATURE_DISABLED'}:
                status = 503
            else:
                status = 400
            self.reply(status, {'error': code})

        def do_OPTIONS(self):
            try:
                self.boundary()
                if (self.headers.get('Origin') is None
                        or self.headers.get('Access-Control-Request-Method') != 'POST'):
                    self.fail('INVALID_PREFLIGHT')
                requested = {h.strip().lower() for h in self.headers.get(
                    'Access-Control-Request-Headers', '').split(',') if h.strip()}
                if not requested <= {'authorization', 'content-type'}:
                    self.fail('INVALID_PREFLIGHT')
                self.reply(204)
            except request_error as error:
                self.reject(error)

        def do_POST(self):
            try:
                self.boundary()
                if self.headers.get('Transfer-Encoding') is not None:
                    self.fail('TRANSFER_ENCODING_FORBIDDEN')
                lengths = self.headers.get_all('Content-Length', [])
                if len(lengths) != 1 or not re.fullmatch('[0-9]+', lengths[0]):
                    self.fail('INVALID_CONTENT_LENGTH')
                length = int(lengths[0])
                if not 0 < length <= 100000:
                    self.fail('INPUT_TOO_LARGE')
                if (len(self.headers.get_all('Content-Type', [])) != 1 or
                        self.headers.get_content_type() != 'application/json'):
                    self.fail('JSON_REQUIRED')
                auth = self.headers.get_all('Authorization', [])
                if len(auth) != 1 or not auth[0].startswith('Bearer ') or not auth[0][7:].strip():
                    self.fail('AUTH_REQUIRED')
                bearer = auth[0][7:]
                if len(bearer) > 8192 or any(c.isspace() for c in bearer):
                    self.fail('AUTH_REQUIRED')
                raw = self.rfile.read(length)
                if len(raw) != length:
                    self.fail('INVALID_REQUEST')
                def invalid_constant(_):
                    raise ValueError('NON_JSON_NUMBER')
                def unique_object(pairs):
                    value = {}
                    for key, item in pairs:
                        if key in value:
                            raise ValueError('DUPLICATE_JSON_KEY')
                        value[key] = item
                    return value
                params = json.loads(raw, parse_float=Decimal,
                                    parse_constant=invalid_constant, object_pairs_hook=unique_object)
                if not isinstance(params, dict):
                    self.fail('INVALID_REQUEST')
                backend = backend_factory(bearer)
                # Fail closed on an absent deployment, malformed capability, or OFF.
                # Use the caller's JWT; never cache availability across requests.
                try:
                    capabilities = backend.rpc('internal_lab_capabilities', {})
                except (request_error, OSError, ValueError, TypeError, KeyError):
                    self.fail('FEATURE_DISABLED')
                if (not isinstance(capabilities, dict)
                        or capabilities.get('admissions_analysis') is not True):
                    self.fail('FEATURE_DISABLED')
                result = dispatch(self.path[5:], params, backend)
                self.reply(200, result)
            except request_error as error:
                self.reject(error)
            except (ValueError, TypeError, KeyError, UnicodeError):
                self.reply(400, {'error': 'REQUEST_REJECTED'})
            except (TimeoutError, OSError):
                self.reply(503, {'error': 'BACKEND_UNAVAILABLE'})
    return Handler
