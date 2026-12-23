"""Compare the official member roster with the active registry plus approved batch."""
from hashlib import sha256
import json
from pathlib import Path
import re
import sys
import uuid


def reconcile(private, snapshot):
    active = {r['id']:r['name'].split('(')[0] for r in snapshot if r['is_active']}
    known = {r['name'].split('(')[0]:r['id'] for r in snapshot}
    sql = Path('supabase/candidates/track_c/registry.sql').read_text()
    for uid,name,new in re.findall(r"\('([0-9a-f-]{36})','([^']+)'.*?,(true|false)\)",sql):
        if new=='true' or uid in active:
            active[uid]=name
    names = {n:u for u,n in active.items()}
    assert len(active)==len(names)
    roster, hashes = {}, {}
    portal = (private/'univ.html').read_text()
    labels = re.findall(r'<label for="UNI_(\d+)">\s*([^<\s]+)',portal)
    for page in range(1,21):
        path = private/('members'+(str(page) if page>1 else '')+'.html')
        hashes[page] = sha256(path.read_bytes()).hexdigest()
        for url,name,kind,region in re.findall(r'<th><span class="title"><a href="([^"]*)">([^<]+)</a></span></th>\s*<td>([^<]+)</td>\s*<td>([^<]+)</td>',path.read_text()):
            if name in roster:
                raise ValueError('Duplicate member')
            state = 'active' if name in names else 'inactive' if name in known else 'review'
            uid = names.get(name) or known.get(name)
            if not uid:
                uid = str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/universities/kr/'+name))
                if uid in active or uid in known.values():
                    raise ValueError('Requires identity review')
            portal_codes = {c:n for c,n in labels if re.split(r'[\[(]',n)[0]==name}
            roster[name] = dict(id=uid, status=state, page=page, website_as_listed=url,
                                kind=kind,region=region,portal_labels=portal_codes)
    if len(roster)!=197:
        raise ValueError('Review population change')
    return dict(source='https://www.kcue.or.kr/about/sub02/tab/sub07.php',page_sha256=hashes,
                portal_url='https://www.adiga.kr/ucp/uvt/uni/univView.do?menuId=PCUVTINF2000',
                portal_sha256=sha256((private/'univ.html').read_bytes()).hexdigest(),
                checked_on='2026-12-23',public=False, members=roster,
                outside_roster={name:uid for name,uid in names.items() if name not in roster})


if __name__=='__main__':
    data = reconcile(Path(sys.argv[1]),json.loads(Path(sys.argv[2]).read_text()))
    Path('data/track_c/members_pending.json').write_text(json.dumps(data,ensure_ascii=False,indent=2)+'\n')
