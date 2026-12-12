"""School generation adapter for the existing LAB Worker, never a new AI host.

The included store/provider are disposable, explicit isolated review fixtures.
No production transport, entitlement, public publishing, or paid adapter exists.
Production must supply fenced RPCs with the same claim/finalize semantics.
"""
from copy import deepcopy
from hashlib import sha256
from fractions import Fraction
from threading import RLock
from uuid import UUID, uuid4
import base64
import json
import time

from .live_worker import (Worker, ProviderResult, Invalid, Unknown, ProviderFailure,
                          require, shape, strict_json, digest, encoded)

BINDING = dict(policy_version='school-synthetic-v1', provider='synthetic',
               model='synthetic-linear', model_version='1',
               prompt_version='school-application-v1', contract_version='school-generation-v1')
CHECKER = 'independent-linear-exact-v1'


def pdf_bytes(lines):
    """Same bounded PDF object/xref writer as school_exam_synthetic_pdf.dart.
    Review fixture uses ASCII maths; production typography is not implied.
    """
    require(len(lines) <= 34 and all(len(x) <= 110 for x in lines), 'PDF_LAYOUT_LIMIT')
    def escape(x): return x.replace('\\', '\\\\').replace('(', '\\(').replace(')', '\\)')
    content = ('BT /F1 12 Tf 45 795 Td 21 TL ' +
               ' '.join('(' + escape(x) + ') Tj T*' for x in lines) + ' ET').encode('ascii')
    objects = [b'<< /Type /Catalog /Pages 2 0 R >>',
               b'<< /Type /Pages /Kids [3 0 R] /Count 1 >>',
               b'<< /Type /Page /Parent 2 0 R /MediaBox [0 0 595 842] /Resources << /Font << /F1 4 0 R >> >> /Contents 5 0 R >>',
               b'<< /Type /Font /Subtype /Type1 /BaseFont /Helvetica >>',
               b'<< /Length ' + str(len(content)).encode() + b' >>\nstream\n' + content + b'\nendstream']
    out = b'%PDF-1.4\n'; offsets = []
    for i, obj in enumerate(objects, 1):
        offsets.append(len(out)); out += f'{i} 0 obj\n'.encode() + obj + b'\nendobj\n'
    xref = len(out)
    out += b'xref\n0 6\n0000000000 65535 f \n'
    out += b''.join(f'{o:010} 00000 n \n'.encode() for o in offsets)
    return out + f'trailer\n<< /Size 6 /Root 1 0 R >>\nstartxref\n{xref}\n%%EOF\n'.encode()


class SyntheticSchoolProvider:
    synthetic_only = True
    binding = BINDING
    calls = 0
    def evaluate(self, value):
        self.calls += 1
        spec = value['spec']; factor = {'easy': 1, 'standard': 2, 'challenge': 4}[spec['difficulty']]
        items = []
        for n in range(1, spec['count'] + 1):
            source = spec['sources'][(n-1) % len(spec['sources'])]
            original = source['equation']
            a, b = original['a'] + factor + n - 1, original['b'] + n
            answer = (original['c'] - original['b']) // original['a'] + n
            c = a * answer + b
            items.append(dict(number=n, a=a, b=b, c=c, answer=answer,
                              after_subtraction=c-b, source_id=source['id']))
        raw = json.dumps({'items': items})
        # Synthetic execution has no provider-reported tokens/currency, not fake estimates.
        return ProviderResult(raw, 'synthetic', 'synthetic-linear', None, None, 0,
                              None, '1', None, None)


class ExactLinearReviewer:
    def verify(self, receipt, evaluation, value, out):
        require(receipt == {'job': evaluation, 'input': digest(value), 'output': digest(out), 'checker': CHECKER},
                'REVIEW_BINDING')
        require(len(out['items']) == value['spec']['count'], 'ITEM_COUNT')
        allowed = {s['id'] for s in value['spec']['sources']}
        for n, item in enumerate(out['items'], 1):
            shape(item, 'number a b c answer after_subtraction source_id')
            require(isinstance(item['source_id'], str) and item['source_id'] in allowed and type(item['number']) is int and item['number'] == n, 'SOURCE_OR_NUMBER')
            require(all(type(item[k]) is int and abs(item[k]) <= 10000
                        for k in ['a', 'b', 'c', 'answer', 'after_subtraction']), 'NUMERIC_CONTRACT')
            require(item['a'] != 0 and Fraction(item['c']-item['b'], item['a']) == item['answer'], 'ANSWER_INVALID')
            require(item['after_subtraction'] == item['c']-item['b'], 'EXPLANATION_INVALID')
        return {'checker': CHECKER, 'scope': 'exact_linear_arithmetic_only', 'status': 'passed'}


class SchoolGenerationWorker(Worker):
    """Only domain-specific policy/validation/serialization; execution is inherited."""
    def rpc_name(self, action): return 'school_generation_' + action
    def bind_claim(self, claim):
        require(claim.get('provider_binding') == BINDING == self.provider.binding,
                'ADAPTER_BINDING_MISMATCH')
        require(claim['input'].get('provider_binding') == BINDING, 'CLAIM_BINDING_MISMATCH')
        return BINDING
    def prepare_input(self, claim):
        value = deepcopy(claim['input'])
        require(value.get('domain') == 'school_exam' and value.get('synthetic') is True, 'DOMAIN')
        for source in value['spec']['sources']:
            require(source['rights']['generation'] is True and source['rights']['private_share'] is True,
                    'SOURCE_RIGHTS')
        return value
    def parse_output(self, raw, claim):
        out = strict_json(raw); shape(out, 'items')
        require(isinstance(out['items'], list) and 1 <= len(out['items']) <= 10, 'ITEMS')
        return out
    def build_output(self, out, local):
        # The reviewer checked all fields. Human-language text is rendered from
        # verified equations, never an unreviewed model-written explanation.
        return {'items': out['items'], 'validation': local}


def source_catalog():
    return [dict(id=f'synthetic-q{n}', occurrence_id='synthetic-generation-exam', revision=1,
                 content_revision=1, sha256=sha256(f'{n+1}x + {n} = {(n+1)*4+n}'.encode()).hexdigest(),
                 page=1, number=n, subject='수학', scope='일차방정식',
                 text=f'{n+1}x + {n} = {(n+1)*4+n}',
                 equation=dict(a=n+1, b=n, c=(n+1)*4+n),
                 rights=dict(revision=1, generation=True, private_share=True), synthetic=True)
            for n in range(1, 3)]


class SchoolGenerationReviewService:
    """Memory-backed test RPC adapter; no production queue/table/credentials.

    Parent loopback HTTP handler must apply Origin and X-Lab-Review gates.
    dispatch accepts POST only. owner is server configuration, never payload.
    """
    def __init__(self, *, isolated_fixture=False, owner='synthetic-owner', provider=None):
        require(isolated_fixture, 'ISOLATED_REVIEW_REQUIRED')
        self.owner = owner; self.provider = provider or SyntheticSchoolProvider()
        require(self.provider.synthetic_only, 'SYNTHETIC_ONLY')
        self.sources = {x['id']: x for x in source_catalog()}
        self.jobs = {}; self.requests = {}; self.lock = RLock()

    def dispatch(self, method, path, payload):
        require(method == 'POST' and isinstance(payload, dict), 'INVALID_REQUEST')
        if path == '/school-generation/catalog':
            shape(payload, '')
            return {'enabled': True, 'synthetic': True, 'domain': 'school_exam',
                    'production_ready': False, 'sources': deepcopy(list(self.sources.values()))}
        if path == '/school-generation/jobs':
            return self.submit(self.owner, payload)
        prefix = '/school-generation/jobs/'
        require(path.startswith(prefix), 'INVALID_REQUEST')
        parts = path[len(prefix):].split('/')
        require(len(parts) == 2 and parts[1] in ('status', 'run', 'result', 'retry'), 'INVALID_REQUEST')
        shape(payload, '')
        job_id, action = parts
        if action == 'run': return self.run(self.owner, job_id)
        if action == 'retry': return self.retry(self.owner, job_id)
        if action == 'result': return self.result(self.owner, job_id)
        return self.status(self.owner, job_id)

    def owned(self, owner, job_id):
        job = self.jobs.get(job_id)
        require(job is not None and owner == job['owner'], 'JOB_NOT_FOUND')
        return job

    def source_fence(self, job):
        for old in job['input']['spec']['sources']:
            current = self.sources.get(old['id'])
            require(current == old and current['rights']['generation'] and current['rights']['private_share'], 'SOURCE_CHANGED')

    def validate_spec(self, payload):
        shape(payload, 'request_id sources scope difficulty count')
        try: UUID(payload['request_id'])
        except (ValueError, TypeError, AttributeError): raise Invalid('REQUEST_ID') from None
        require(payload['scope'] == 'linear_equation' and payload['difficulty'] in ('easy', 'standard', 'challenge'), 'SPEC')
        require(type(payload['count']) is int and 1 <= payload['count'] <= 10, 'COUNT')
        require(isinstance(payload['sources'], list) and 1 <= len(payload['sources']) <= 2, 'SOURCES')
    def submit(self, owner, payload):
        self.validate_spec(payload)
        selected = []; ids = set()
        for ref in payload['sources']:
            shape(ref, 'id revision content_revision rights_revision sha256')
            source = self.sources.get(ref['id'])
            require(source is not None and ref['id'] not in ids, 'SOURCE_NOT_FOUND'); ids.add(ref['id'])
            require(ref == dict(id=source['id'], revision=source['revision'], content_revision=source['content_revision'],
                                rights_revision=source['rights']['revision'], sha256=source['sha256']), 'SOURCE_CHANGED')
            require(source['rights']['generation'] and source['rights']['private_share'], 'SOURCE_RIGHTS')
            selected.append(deepcopy(source))
        with self.lock:
            key = (owner, payload['request_id']); fingerprint = digest(payload)
            if key in self.requests:
                old_hash, old_id = self.requests[key]
                require(old_hash == fingerprint, 'REQUEST_REUSED')
                return self.status(owner, old_id)
            require(sum(j['owner'] == owner and j['state'] not in ('failed', 'completed', 'revoked') for j in self.jobs.values()) < 5, 'QUEUE_LIMIT')
            job_id = str(uuid4())
            self.jobs[job_id] = dict(id=job_id, owner=owner, state='queued', attempts=0, created_at=time.time(),
                                    history=['queued'], receipts=[], checkpoint=None, result=None,
                                    input=dict(domain='school_exam', synthetic=True, provider_binding=deepcopy(self.provider.binding),
                                               spec=dict(scope=payload['scope'], difficulty=payload['difficulty'], count=payload['count'], sources=selected)))
            self.requests[key] = (fingerprint, job_id)
            return self.status(owner, job_id)

    def status(self, owner, job_id):
        with self.lock:
            job = self.owned(owner, job_id)
            try: self.source_fence(job)
            except Invalid:
                if job['state'] != 'revoked': job['history'].append('revoked')
                job['state'] = 'revoked'; job['result'] = None; job['checkpoint'] = None
            return {k: deepcopy(job[k]) for k in ('id', 'state', 'attempts', 'history')} | {
                'synthetic': True, 'validation': job.get('validation'),
                'retry_allowed': job['state'] == 'failed' and job['attempts'] < 2,
                'publication': 'private_review_only', 'provider_call_state': (
                    'completed' if any('output_sha256' in r for r in job['receipts']) else
                    'possible' if any(r.get('provider_call') == 'possible' for r in job['receipts']) else 'not_started')}

    def run(self, owner, job_id):
        with self.lock:
            job = self.owned(owner, job_id)
            if self.status(owner, job_id)['state'] != 'queued': return self.status(owner, job_id)
            # In production the existing queue owns invocation; this isolated
            # test adapter synchronously drives the same Worker once.
            worker = self.make_worker(owner, job)
            worker.execute(job_id)
            return self.status(owner, job_id)

    def make_worker(self, owner, job):
        return SchoolGenerationWorker(lambda name, args: self.rpc(owner, name, args), self.provider, {},
                ExactLinearReviewer(), lambda e, v, o: {'job': e, 'input': digest(v), 'output': digest(o), 'checker': CHECKER},
                lambda receipt: job['receipts'].append(deepcopy(receipt)),
                lambda args: job.update(checkpoint=deepcopy(args)), isolated_fixture=True)

    def retry(self, owner, job_id):
        with self.lock:
            job = self.owned(owner, job_id); self.source_fence(job)
            require(job['state'] == 'failed' and job['attempts'] < 2, 'RETRY_NOT_ALLOWED')
            job['state'] = 'queued'; job['history'].append('queued'); job['checkpoint'] = None
            return self.status(owner, job_id)

    def rpc(self, owner, name, args):
        with self.lock:
            job = self.owned(owner, args['p_evaluation']); self.source_fence(job)
            action = name.removeprefix('school_generation_')
            if action == 'claim':
                require(job['state'] == 'queued' and job['attempts'] < 2, 'CLAIM_DENIED')
                job.update(state='running', run_id=str(uuid4()), lease_token=str(uuid4()), attempts=job['attempts']+1)
                job['history'].append('running')
                return dict(run_id=job['run_id'], lease_token=job['lease_token'], input=deepcopy(job['input']), provider_binding=deepcopy(job['input']['provider_binding']))
            require(args.get('p_run') == job.get('run_id') and args.get('p_token') == job.get('lease_token'), 'LEASE_FENCE')
            if action == 'finalize_success' and job['state'] == 'completed':
                require(digest(args['p_output']) == job['output_hash'], 'FINALIZE_REUSED')
                return job['id']
            require(job['state'] in ('running', 'validating'), 'STATE_FENCE')
            if action == 'record_provider_telemetry':
                job['usage'] = {k: v for k, v in args.items() if k not in ('p_evaluation', 'p_run', 'p_token')}
                job['state'] = 'validating'; job['history'].append('validating'); return job['run_id']
            if action in ('timeout', 'finalize_failure'):
                job['state'] = 'reconciling' if action == 'timeout' else 'failed'
                job['history'].append(job['state']); return job['id']
            require(action == 'finalize_success', 'RPC_UNKNOWN')
            output = args['p_output']
            # Validate again at commit boundary, even a forged worker payload.
            self.validate_output(job, output)
            try: rendered = self.render(job, output)
            except Exception:
                job['state'] = 'failed'; job['history'].append('failed'); job['result'] = None
                raise Invalid('PDF_RENDER_FAILED') from None
            job['result'] = rendered; job['output_hash'] = digest(output)
            job['validation'] = output['validation']; job['state'] = 'completed'; job['history'].append('completed')
            return job['id']

    def validate_output(self, job, output):
        ExactLinearReviewer().verify({'job': job['id'], 'input': digest(job['input']), 'output': digest({'items': output['items']}), 'checker': CHECKER},
                                     job['id'], job['input'], {'items': output['items']})
        require(output['validation'] == {'checker': CHECKER, 'scope': 'exact_linear_arithmetic_only', 'status': 'passed'}, 'VALIDATION_REQUIRED')

    def render(self, job, output):
        title = ['SYNTHETIC REVIEW ONLY - NOT A REAL SCHOOL EXAM',
                 'LegendStudy / School application questions',
                 'Check scope: exact linear equations only. Not public content.', '']
        questions = title + ['QUESTION PAPER', '']
        answers = title + ['ANSWER AND EXPLANATION', '']
        for item in output['items']:
            n, a, b, c, ans = (item[k] for k in ('number','a','b','c','answer'))
            questions += [f'{n}. Solve {a}x + {b} = {c}.', '']
            answers += [f'{n}. Answer: x = {ans}.', f'Subtract {b}: {a}x = {c-b}. Divide by {a}: x = {ans}.']
        documents = []
        for role, name, lines in [('question', '응용-문제지.pdf', questions), ('answer_explanation', '응용-정답해설.pdf', answers)]:
            raw = pdf_bytes(lines)
            documents.append(dict(role=role, name=name, sha256=sha256(raw).hexdigest(), mime='application/pdf', page_count=1,
                                  byte_size=len(raw), data_base64=base64.b64encode(raw).decode()))
        sources = {s['id']: s for s in job['input']['spec']['sources']}
        items = []
        for item in output['items']:
            source = sources[item['source_id']]
            items.append(dict(id=f"{job['id']}-{item['number']}", number=item['number'], question_page=1, answer_page=1,
                              sources=[{k: source[k] for k in ('occurrence_id','revision','sha256','page')}]))
        return dict(domain='school_exam', schema_version=1, generation_id=job['id'], engine_version='school-synthetic-linear-v1',
                    synthetic=True, review_status='private_validation_passed', validation=output['validation'],
                    publication='private_review_only', source_revisions=deepcopy(job['input']['spec']['sources']), documents=documents, items=items)

    def result(self, owner, job_id):
        with self.lock:
            job = self.owned(owner, job_id); self.source_fence(job)
            require(job['state'] == 'completed' and job['result'] is not None, 'RESULT_UNAVAILABLE')
            return deepcopy(job['result'])
