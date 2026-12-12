"""Real loopback HTTP tests; no production Auth, DB, or paid services."""
import http.client
import json
import threading
import unittest
from http.server import ThreadingHTTPServer
try:
    from .http_gateway import handler, origins
    from .adapter import RequestError
except ImportError:
    from http_gateway import handler, origins
    from adapter import RequestError


class GatewayTest(unittest.TestCase):
    def setUp(self):
        self.calls = []
        self.capability_calls = []
        self.capabilities = {'admissions_analysis': True}
        self.dispatched = []
        def backend(token):
            self.calls.append(token)
            if token == 'expired':
                raise RequestError('AUTH_REQUIRED')
            test = self
            class Backend:
                owner = token
                def rpc(self, name, params):
                    test.capability_calls.append((name, params, self.owner))
                    if isinstance(test.capabilities, Exception):
                        raise test.capabilities
                    return test.capabilities
            return Backend()
        def dispatch(name, params, owner):
            self.dispatched.append(name)
            if params.get('error'):
                raise RequestError(params['error'])
            return {'rpc': name, 'owner': owner.owner, 'params': params}
        self.server = ThreadingHTTPServer(('127.0.0.1', 0), handler(
            backend, dispatch, RequestError, allowed_origins=['https://lab.example.test']))
        self.thread = threading.Thread(target=self.server.serve_forever, daemon=True)
        self.thread.start()

    def tearDown(self):
        self.server.shutdown(); self.server.server_close(); self.thread.join()

    def call(self, method='POST', body='{}', headers=None, path='/rpc/internal_admissions_analyze'):
        values = {'Content-Type': 'application/json', 'Authorization': 'Bearer synthetic-owner'}
        values.update(headers or {})
        connection = http.client.HTTPConnection('127.0.0.1', self.server.server_port, timeout=3)
        connection.request(method, path, body=body, headers=values)
        response = connection.getresponse()
        raw = response.read()
        result = response.status, dict(response.getheaders()), json.loads(raw) if raw else None
        connection.close()
        return result

    def test_native_and_explicit_web_use_same_contract(self):
        app = self.call(body='{"p_scenario":null}')
        web = self.call(body='{"p_scenario":null}', headers={'Origin': 'https://lab.example.test'})
        self.assertEqual(app[0], 200); self.assertEqual(app[2], web[2])
        self.assertNotIn('Access-Control-Allow-Origin', app[1])
        self.assertEqual(web[1]['Access-Control-Allow-Origin'], 'https://lab.example.test')
        self.assertEqual(web[1]['Cache-Control'], 'no-store')
        self.assertNotIn('Access-Control-Allow-Credentials', web[1])
        self.assertEqual(self.calls, ['synthetic-owner', 'synthetic-owner'])

    def test_preflight_does_not_access_auth_or_db(self):
        result = self.call('OPTIONS', headers={'Origin': 'https://lab.example.test',
            'Access-Control-Request-Method': 'POST', 'Access-Control-Request-Headers': 'authorization, content-type'})
        self.assertEqual(result[0], 204); self.assertEqual(self.calls, [])
        self.assertEqual(result[1]['Access-Control-Allow-Methods'], 'POST')

    def test_unconfigured_and_spoofed_origins_rejected_before_auth(self):
        for origin in ['null', 'https://lab.example.test.evil.test', 'http://lab.example.test', 'https://other.test']:
            result = self.call(headers={'Origin': origin})
            self.assertEqual(result[0], 403)
            self.assertNotIn('Access-Control-Allow-Origin', result[1])
        self.assertEqual(self.calls, [])

    def test_unexpected_host_rejected_even_with_forwarded_headers(self):
        self.assertEqual(self.call(headers={'Host': 'evil.test', 'X-Forwarded-Host': 'localhost'})[0], 403)
        self.assertEqual(self.calls, [])

    def test_preflight_unsupported_headers_or_method_rejected(self):
        for extra in [{'Access-Control-Request-Headers': 'x-admin'}, {'Access-Control-Request-Method': 'DELETE'}]:
            headers = {'Origin': 'https://lab.example.test', 'Access-Control-Request-Method': 'POST', **extra}
            self.assertEqual(self.call('OPTIONS', headers=headers)[0], 400)
        self.assertEqual(self.calls, [])

    def test_bearer_required_and_owner_isolated_per_request(self):
        self.assertEqual(self.call(headers={'Authorization': ''})[0], 403)
        self.assertEqual(self.call(headers={'Authorization': 'Bearer expired'})[0], 403)
        self.assertEqual(self.call(headers={'Authorization': 'Bearer owner2'})[2]['owner'], 'owner2')
        self.assertEqual(self.call()[2]['owner'], 'synthetic-owner')

    def test_json_and_size_boundary_before_auth(self):
        for body in ['{"x":NaN}', '{"x":1,"x":2}', '[]', '{', ' ' * 100001]:
            self.assertEqual(self.call(body=body)[0], 400)
        self.assertEqual(self.call(headers={'Content-Type': 'text/plain'})[0], 400)
        self.assertEqual(self.call(headers={'Transfer-Encoding': 'chunked'})[0], 400)
        self.assertEqual(self.calls, [])

    def test_path_query_injection_rejected(self):
        for path in ['/rpc/internal_admissions_analyze?a=1', '/api/internal_admissions_analyze', '/rpc/../delete']:
            self.assertEqual(self.call(path=path)[0], 400)
        self.assertEqual(self.calls, [])

    def test_safe_errors_and_conflict_retry(self):
        for code, status in [('REVISION_CONFLICT', 409), ('GRADE_SNAPSHOT_CHANGED_RETRY', 409),
                             ('BACKEND_UNAVAILABLE', 503), ('secret student payload', 400)]:
            response = self.call(body=json.dumps({'error': code}))
            self.assertEqual(response[0], status)
            self.assertEqual(response[2]['error'], code if ' ' not in code else 'REQUEST_REJECTED')

    def test_capability_unavailable_or_not_literal_true_blocks_dispatch(self):
        for value in [None, [], {}, {'admissions_analysis': False},
                      {'admissions_analysis': 1}, {'admissions_analysis': 'true'},
                      RequestError('BACKEND_UNAVAILABLE'), OSError('offline')]:
            self.capabilities = value
            status, headers, body = self.call()
            self.assertEqual(status, 503)
            self.assertEqual(body, {'error': 'FEATURE_DISABLED'})
            self.assertEqual(headers['Cache-Control'], 'no-store')
        self.assertEqual(self.dispatched, [])

    def test_capability_is_rechecked_for_off_restore_and_history(self):
        self.assertEqual(self.call()[0], 200)
        self.capabilities = {'admissions_analysis': False}
        self.assertEqual(self.call(path='/rpc/internal_admissions_history')[0], 503)
        self.capabilities = {'admissions_analysis': True}
        self.assertEqual(self.call(headers={'Authorization': 'Bearer owner2'})[0], 200)
        self.assertEqual(self.capability_calls, [
            ('internal_lab_capabilities', {}, 'synthetic-owner'),
            ('internal_lab_capabilities', {}, 'synthetic-owner'),
            ('internal_lab_capabilities', {}, 'owner2')])
        self.assertEqual(len(self.dispatched), 2)

    def test_origin_configuration_requires_exact_https(self):
        for value in ['*', 'https://site.test/', 'http://site.test', 'https://user@site.test', 'https://site.test?x=1']:
            with self.assertRaises(ValueError): origins([value])
        self.assertEqual(origins([]), frozenset())


if __name__ == '__main__': unittest.main()
