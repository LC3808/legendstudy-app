"""Read public LegendStudy evidence only; no database writes or publication.
Caches original bytes outside Git. Never writes expiring URL queries to manifests.
Run with --cache DIR and optional --limit. Existing files are reused.
"""
from __future__ import annotations
import argparse, hashlib, json, time, urllib.request, urllib.parse
from pathlib import Path
from dataclasses import asdict
from ingestion.parser import parse_html

ROOT=Path(__file__).resolve().parents[1]
DATA=ROOT/'data/mock_expansion/three_year_20261206'

def fetch(url, referer=None):
    parts=urllib.parse.urlsplit(url)
    url=urllib.parse.urlunsplit(parts._replace(path=urllib.parse.quote(parts.path,safe='/%:@'),query=urllib.parse.quote(parts.query,safe='=&%;:+,/?@')))
    headers={'User-Agent':'LegendStudyIngest/0.1 (+https://legendstudy.com)'}
    if referer: headers['Referer']=referer
    return urllib.request.urlopen(urllib.request.Request(url,headers=headers),timeout=25).read()

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--cache',required=True);ap.add_argument('--limit',type=int);ap.add_argument('--pdf',action='store_true');args=ap.parse_args()
    cache=Path(args.cache);cache.mkdir(parents=True,exist_ok=True)
    old=json.loads((DATA/'source_inventory.json').read_text()) if (DATA/'source_inventory.json').exists() else {'posts':[],'errors':[]}
    by_id={p['exam_id']:p for p in old['posts']};errors=[]
    exams=json.loads((DATA/'registry_snapshot.json').read_text())['exams']
    exams=sorted(exams,key=lambda e:(e['year'],e['grade'],e['month']))
    if args.limit:exams=exams[:args.limit]
    for e in exams:
        postid=e['url'].rsplit('/',1)[-1];htmlpath=cache/(postid+'.html')
        try:
            if not htmlpath.exists():htmlpath.write_bytes(fetch(e['url']));time.sleep(1.5)
            html=htmlpath.read_text();post=parse_html(postid,html)
            row={'exam_id':e['id'],'year':e['year'],'grade':e['grade'],'month':e['month'],'post':asdict(post),'html_sha256':hashlib.sha256(htmlpath.read_bytes()).hexdigest(),'pdfs':[]}
            if args.pdf and e['type']=='national_mock':
                from bs4 import BeautifulSoup
                soup=BeautifulSoup(html,'html.parser')
                for i,a in enumerate(soup.select('figure.fileblock a')):
                    title=a.get_text(' ',strip=True);url=a.get('href','')
                    if '.pdf' not in title.lower() or not any(w in title for w in ['문제','정답','해설']):continue
                    if '대본' in title:continue
                    dest=cache/f'{postid}_{i}.pdf'
                    try:
                        if not dest.exists():
                            b=fetch(url,e['url']);assert b.startswith(b'%PDF-'),'NOT_PDF';dest.write_bytes(b);time.sleep(.25)
                        b=dest.read_bytes();assert b.startswith(b'%PDF-'),'NOT_PDF'
                        row['pdfs'].append({'title':title,'file':dest.name,'url':urllib.parse.urlunsplit(urllib.parse.urlsplit(url)._replace(query='',fragment='')),'sha256':hashlib.sha256(b).hexdigest(),'bytes':len(b)})
                    except Exception as ex:errors.append({'exam_id':e['id'],'title':title,'error':type(ex).__name__+': '+str(ex)[:80]})
            by_id[e['id']]=row
            print(e['year'],e['grade'],e['month'],len(row['post']['attachments']),len(row['pdfs']),flush=True)
        except Exception as ex:errors.append({'exam_id':e['id'],'error':type(ex).__name__+': '+str(ex)[:80]})
        (DATA/'source_inventory.json').write_text(json.dumps({'checked_on':'2026-12-06','posts':list(by_id.values()),'errors':errors},ensure_ascii=False,indent=2))
    print('DONE',len(by_id),'posts',len(errors),'errors',flush=True)
if __name__=='__main__':main()
