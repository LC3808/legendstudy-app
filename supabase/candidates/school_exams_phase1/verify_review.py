"""Check a local reviewed paper bundle without uploading data or running OCR."""
import json
from decimal import Decimal
from hashlib import sha256
from pathlib import Path

import pymupdf
from paper_layout import layout


def verify(root, source_hashes):
    root = Path(root)
    data = json.loads((root/'questions_v2.json').read_text())
    expected = 'local-' + sha256(''.join(source_hashes).encode()).hexdigest()
    if data['source_id'] != expected or len(source_hashes) != data['source']['pages']:
        raise ValueError('Source changed')
    questions = data['questions']
    if [q['number'] for q in questions] != list(range(1, int(data['source']['count'])+1)):
        raise ValueError('Question sequence')
    for q in questions:
        if not 1 <= q['page'] <= len(source_hashes) or q['source_sha256'] != source_hashes[q['page']-1]:
            raise ValueError('Source page mismatch')
        if q.get('graph'):
            asset = root/'assets'/f"plot{int(q['number'])}.png"
            if sha256(asset.read_bytes()).hexdigest() != q['graph']['sha256']:
                raise ValueError('Graph mismatch')
    if layout(questions) not in (root/'paper.typ').read_text():
        raise ValueError('Layout mismatch')
    for file in ('Digital_v2', 'Scanned_v2', 'Automatic_v2'):
        with pymupdf.open(root/(file+'.pdf')) as doc:
            if len(doc) != len(source_hashes) or any(abs(p.rect.width-595)>1 or abs(p.rect.height-842)>1 for p in doc):
                raise ValueError('Paper size or page count')
    return len(questions), sum(len(q['choices']) for q in questions), sum(Decimal(q['points']) for q in questions)
