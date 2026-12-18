"""Private selection adapter for SchoolContentWorker. No dispatch or release."""
from hashlib import sha256
import json


def selection(document, numbers, subject, scope, *, permits):
    if (document['publication'] is not False or document['rights'] != 'private_only'
            or document['failures'] or subject not in ('math', 'english', 'korean')
            or not scope.strip() or not 1 <= len(numbers) <= 20 or len(set(numbers)) != len(numbers)):
        raise ValueError('SELECTION')
    if not permits(document['registry_id'], document['source_id'], document['revision'], tuple(numbers)):
        raise PermissionError('PRIVATE_REVIEW_ONLY')
    questions = {q['number']: q for q in document['questions']}
    linked = set()
    items = []
    for number in numbers:
        q = questions[number]
        if q['registry_id'] != document['registry_id'] or q['source_id'] != document['source_id']:
            raise ValueError('STALE')
        if q['graph'] or q['uncertainty'] or q['revision'] != document['revision']:
            raise ValueError('REVIEW_REQUIRED')
        linked.update(q['shared_ids'])
        items.append({k: q[k] for k in (
            'id', 'number', 'page', 'source_sha256', 'shared_ids', 'continuations',
            'stem', 'choices', 'conditions', 'statements', 'tables', 'points')})
    passages = [p for p in document['shared_passages'] if p['id'] in linked]
    if len(passages) != len(linked) or {p['id'] for p in passages} != linked or any(
            not p.get('blocks') for p in passages):
        raise ValueError('PASSAGE_REVIEW')
    body = json.dumps(dict(passages=passages, questions=items), sort_keys=True, ensure_ascii=False)
    digest = sha256(body.encode()).hexdigest()
    return dict(id='selection-'+digest[:24], sha256=digest, subject_code=subject,
                scope=scope, text=body, asset_ids=[], synthetic=False,
                rights=dict(generation=True, public_release=False, private_review_only=True),
                provenance=dict(source_type='school_exam', registry_id=document['registry_id'],
                                revision=document['revision'], source_id=document['source_id']))
