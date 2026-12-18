"""Run only via test_isolated.py, in its private temp directory."""
import json
from pathlib import Path
from hashlib import sha256
import cv2 as cv
import numpy as np
import fitz
from scan import scan, vision
from validate_source import inspect
from tool.essay_lab.school_content_v2 import fixture_sources,validate_fixture_reference

from tool.essay_lab.school_pdf_v2 import render_paper


def journey(root,sql,a,b,check,denied,meta,port):
    def one(query):
        return sql(query).strip().splitlines()[-1]
    def quote(obj):
        return "'"+json.dumps(obj,ensure_ascii=False).replace("'","''")+"'::jsonb"
    sources=fixture_sources()
    source=root/'exam.pdf'
    with fitz.open() as pdf:
        page=pdf.new_page()
        for i,item in enumerate(sources):
            page.insert_textbox((30,50+i*140,560,180+i*140),item['text'],fontname='korea',fontsize=13)
        pdf.save(source)
    from scan import redact
    example=np.zeros((100,100,3),np.uint8)
    text,n=redact(example,[dict(text='성명: 검수',bounds=[0,.2,.6,.3]),dict(text='문제 1',bounds=[0,.7,.3,.8])])
    check('identity strip removed, question intact',n==1 and text=='문제 1' and example[25].min()==255 and example[75].max()==0)
    photo=root/'photo.png'
    img=np.zeros((1260,900,3),np.uint8)
    cv.fillConvexPoly(img,np.array([[65,65],[867,33],[835,1205],[45,1198]]),(215,215,215))
    cv.putText(img,'APP94   x + 3 = 8',(130,300),cv.FONT_HERSHEY_SIMPLEX,1.9,(0,0,0),3)
    cv.imwrite(str(photo),img)
    photographed=scan(photo,inspect(photo),root/'photo',vision)
    check('perspective and Vision',photographed['pages'][0]['warp'] and 'APP94' in photographed['pages'][0]['ocr'])
    actual=inspect(source)
    files=[dict(hash=actual['sha256'],size=actual['size'],page_count=1,mime='application/pdf',ordinal=0)]
    metadata=dict(meta,subject='수학',exam_name='APP94 QA')
    def begin(request):
        return json.loads(one(a+f"select school_exam_begin_upload('{request}',{quote(metadata)},'question',{quote(files)});"))
    rid='30000000-0000-0000-0000-000000000001'
    item=begin(rid)
    uid=item['id']
    path=item['paths'][0]
    objects={path:source.read_bytes()}
    sql(a+f"insert into storage.objects(bucket_id,name)values('school-exam-private','{path}');select school_exam_finish_upload('{rid}');")
    duplicate=rid[:-1]+'2'
    dup=begin(duplicate)
    sql(a+f"insert into storage.objects(bucket_id,name)values('school-exam-private','{dup['paths'][0]}');")
    denied('second request duplicate',a+f"select school_exam_finish_upload('{duplicate}');")
    check('B cannot read private object',one(b+f"select count(*) from storage.objects where name='{path}'")=='0')
    from worker import prepare,restore_scanned
    import psycopg
    class LocalStore:
        def from_(self,bucket):
            assert bucket in ('school-exam-public','school-exam-private')
            return self
        def download(self,key): return objects[key]
        def upload(self,key,data,file_options):
            assert key not in objects
            objects[key]=data
        def remove(self,keys):
            for key in keys: objects.pop(key)
    with psycopg.connect(host='127.0.0.1',port=port,user='postgres',dbname='postgres') as db:
        version=prepare(db,LocalStore(),uid)
        backup=json.loads(one(f"select pages from school_exam_versions where upload_id='{uid}'"))[0]['scanned']
        key=backup['path']
        sql(f"insert into storage.objects(bucket_id,name)values('school-exam-private','{key}');")
        check('rollback scan private',one(b+f"select count(*) from storage.objects where name='{key}'")=='0')
        original=objects[key]
        objects[key]=b'corrupted'
        try: restore_scanned(db,LocalStore(),uid,version)
        except ValueError as e: check('reject altered scan',str(e)=='SCAN_CHANGED')
        else: raise AssertionError('accepted altered scan')
        objects[key]=original
        restore_scanned(db,LocalStore(),uid,version)
        db.commit()
    clean=one(f"select public_path from school_exam_assets where upload_id='{uid}'")
    check('restore scanned copy',objects[clean]==original and backup['sha256']==sha256(original).hexdigest())
    check('scan not yet published',one(b+"select school_exam_search('{}',false)")=='[]')
    check('original preserved',objects[path]==source.read_bytes() and objects[clean]!=objects[path])
    # Explicit test-only rights and privacy attestation for this authored corpus.
    from process_scan import publish_reviewed
    sql(f"""insert into storage.objects(bucket_id,name)values('school-exam-public','{clean}');
    update school_exam_uploads set synthetic=true where id='{uid}';""")
    with psycopg.connect(host='127.0.0.1',port=port,user='postgres',dbname='postgres') as db:
        try:
            publish_reviewed(db,uid,version,['0'*64],rights=True,privacy=True)
        except ValueError as err:
            check('changed derivative denied',str(err)=='REVIEW_CHANGED')
        else: raise AssertionError('unreviewed digest')
        publish_reviewed(db,uid,version,[sha256(objects[clean]).hexdigest()],rights=True,privacy=True,allow_ai=True)
    check('synthetic test reward only',one(f"select reward from school_exam_versions where upload_id='{uid}'")=='test')
    check('one eligible contribution',one(f"select count(*) from school_exam_contribution_events where upload_id='{uid}' and event_type='eligible_question'")=='1')
    rows=json.loads(one(b+"select school_exam_search('{\"subject\":\"수학\"}',false)"))
    check('B finds A',rows[0]['id']==uid)
    f=json.loads(one(b+f"select school_exam_files('{uid}')"))[0]
    check('B downloads verified PDF',one(b+f"select count(*) from storage.objects where name='{clean}'")=='1' and sha256(objects[f['path']]).hexdigest()==f['sha256'])
    request=b+f"select school_exam_request('{uid}',10,'standard','')"
    job=one(request)
    # Same registration and approval path without OCR or generation rights.
    from uuid import uuid4
    def unavailable(_):
        raise NotImplementedError('OCR unsupported')
    for label,query,role in [('일본어Ⅰ','일본어 1','question'),('정보','정보','answer'),
                             ('기술·가정','기술가정','question'),('로봇 설계 실습','로봇설계','question')]:
        rid=str(uuid4())
        metadata=dict(meta,remove_ink=label!='일본어Ⅰ',subject=label,subject_original=label,subject_ocr='기술 가정' if label=='기술·가정' else None,
                      standard_subject_id=None,subject_group='기술·가정' if label=='기술·가정' else '',execution_year='2026',page_count=1)
        if label=='로봇 설계 실습':
            metadata['contribution']='missing_page'
        item=json.loads(one(a+f"select school_exam_begin_upload('{rid}',{quote(metadata)},'{role}',{quote(files)})"))
        key=item['paths'][0]
        objects[key]=source.read_bytes()
        tid=item['id']
        sql(a+f"insert into storage.objects(bucket_id,name)values('school-exam-private','{key}');select school_exam_finish_upload('{rid}');")
        with psycopg.connect(host='127.0.0.1',port=port,user='postgres',dbname='postgres') as db:
            version=prepare(db,LocalStore(),tid,ocr=unavailable)
            if label=='일본어Ⅰ':
                check('cleanup off',json.loads(one(f"select pages from school_exam_versions where upload_id='{tid}'"))[0]['pages'][0]['cleanup']['state']=='off')
            clean=one(f"select public_path from school_exam_assets where upload_id='{tid}'")
            sql(f"insert into storage.objects(bucket_id,name)values('school-exam-public','{clean}');update school_exam_uploads set synthetic=true where id='{tid}'")
            publish_reviewed(db,tid,version,[sha256(objects[clean]).hexdigest()],rights=True,privacy=True)
        result=json.loads(one(b+f"select school_exam_search({quote(dict(subject=query))},false)"))
        captured=json.loads(one(f"select metadata from school_exam_uploads where id='{tid}'"))
        check(label+' private header preserved',captured==metadata and
              not {'subject_original','subject_ocr','standard_subject_id'}.intersection(result[0]))
        check(label+' searchable',len(result)==1 and result[0]['id']==tid and not result[0]['ai_allowed'])
        if label=='로봇 설계 실습':
            check('missing page retained on question contribution',result[0]['missing_page'] is True)
        file=json.loads(one(b+f"select school_exam_files('{tid}')"))[0]
        check(label+' PDF download',one(b+f"select count(*) from storage.objects where name='{clean}'")=='1'
              and objects[key]==source.read_bytes() and objects[file['path']].startswith(b'%PDF')
              and sha256(objects[file['path']]).hexdigest()==file['sha256'])
        check(label+' eligible once',one(f"select count(*) from school_exam_contribution_events where upload_id='{tid}' and event_type='eligible_{role}'")=='1')
        if role=='question':
            sql(f"update school_exam_versions set ai_allowed=true where upload_id='{tid}'")
            denied(label+' no generation even with rights',b+f"select school_exam_request('{tid}',10,'standard','')")
        if label=='기술·가정':
            metadata=dict(meta,subject='기술 가정')
            retry=str(uuid4())
            alt=begin(retry)
            sql(a+f"insert into storage.objects(bucket_id,name)values('school-exam-private','{alt['paths'][0]}');")
            denied('alternate spelling duplicate',a+f"select school_exam_finish_upload('{retry}')")
    # Only a known source digest can resolve the synthetic reference texts.
    known={actual['sha256']:sources}
    digest=one(f"select source_sha256 from school_exam_assets where upload_id='{uid}'")
    sources=known[digest]
    from tool.essay_lab.school_content_v2 import authored_paper
    paper=authored_paper(sources,count=10)
    validate_fixture_reference(paper,sources)
    check('10 verified fixture items',len(paper['items'])==10)
    sql(f"update school_exam_versions set analysis={quote(paper['analyses'])} where upload_id='{uid}'")
    for key in ['questions','solutions']:
        data=render_paper(paper,sources,answers=key=='solutions')['bytes']
        objects[key]=data
        with fitz.open(stream=data,filetype='pdf') as doc:
            check(key+' A4',all(abs(p.rect.width-595)<1 and abs(p.rect.height-842)<1 and p.get_text().strip() for p in doc))
        sql(f"insert into storage.objects(bucket_id,name)values('school-exam-results','{key}')")
    sql(f"update school_exam_jobs set entitlement='fixture',status='ready',questions='questions',solutions='solutions' where id='{job}'")
    check('redownload no new job',one(request)==job and objects['questions']!=objects['solutions'])
    for who,count in [(a,'0'),(b,'2')]:
        check('result access '+count,one(who+"select count(*) from storage.objects where bucket_id='school-exam-results'")==count)
    sql(a+f"select school_exam_withdraw('{uid}',1)")
    check('rollback copy queued for erasure',one(f"select count(*) from school_exam_erasure_jobs where path='{backup['path']}'")=='1')
    check('withdraw revokes generated files',one(b+"select count(*) from storage.objects where bucket_id='school-exam-results'")=='0')
