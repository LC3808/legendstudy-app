"""Run on an authorized private Registry export. Never dispatch to a provider."""
import json
from pathlib import Path
from digital_content import selection
from tool.essay_lab.school_generation_v2 import SchoolContentWorker


def verify(document, number, subject, scope):
    args = (document, [number], subject, scope)
    for invalid in (args, (document, [number, number], subject, scope),
                    (document, [number], 'science', scope)):
        try:
            selection(*invalid, permits=lambda *_: False)
        except (PermissionError, ValueError):
            continue
        raise AssertionError('scope')
    def local(registry, source, revision, selected):
        return (registry, source, revision, selected) == (
            document['registry_id'], document['source_id'], document['revision'], (number,))
    src = selection(*args, permits=local)
    claim = dict(input=dict(domain='school_exam', spec=dict(sources=[src], count=1)))
    worker = SchoolContentWorker(*[None]*7)
    parsed = worker.prepare_input(claim)['sources'][0]
    item, = json.loads(parsed['text'])['questions']
    assert item['number'] == number and 'official_answer' not in item and 'ai_answer' not in item
    assert not parsed['rights']['public_release']


if __name__ == '__main__':
    import sys
    path, number, subject, scope = sys.argv[1:]
    verify(json.loads(Path(path).read_text()), int(number), subject, scope)
