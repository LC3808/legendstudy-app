"""Offline regression check on a private run. Pass the hash-keyed working directory."""
from pathlib import Path
import json
import sys
from decimal import Decimal
from exam_auto import digest, resolve
from worker import inspect_text_layer


def verify(root):
    def read(name):
        path = root / (name+'.json')
        return json.loads(path.read_text()) if path.exists() else None
    manifest = read('manifest')
    assert not manifest['publication']
    assert all(digest(root/name)==sha for name,sha in manifest['files'].items())
    data = read('output/AI_Questions_v4')
    items = read('items')
    assert len(data['questions'])==len(items)==int(data['source']['count'])
    for q in data['questions']:
        k = str(q['number'])
        item = items[k]
        r = resolve(item,read('first'+k),read('again'+k),read('detail'+k),read('language'+k))
        for field in ('stem','choices','points','statements','conditions','history'):
            assert r[field]==q[field], (k,field)
        assert not q['official_answer'] and Decimal(q['points'])>0
        assert q['source_sha256']==manifest['original'][q['page']-1]
        if q['graph']:
            assert digest(root/'output'/q['graph']['asset_id'])==q['graph']['sha256']
    for path in (root/'output').glob('*column.pdf'):
        proof = inspect_text_layer(path)
        assert len(proof['pages'])==data['source']['pages']
        text = ''.join(p['text'] for p in proof['pages'])
        assert all(text.count(ch)==len(items) for ch in '①②③④⑤')
    return len(items)


if __name__=='__main__':
    print('verified',verify(Path(sys.argv[1])))
