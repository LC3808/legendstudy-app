"""Trusted scan worker. DB and private Storage supplied by the caller.
No credentials, public ACL changes, point grants or model calls here.
"""
import json
from tempfile import TemporaryDirectory
from pathlib import Path
from uuid import uuid4
from scan import scan,vision


def prepare(conn,storage,upload,ocr=vision):
    """psycopg transaction plus Supabase storage client. Never approve a scan."""
    with conn.transaction(), TemporaryDirectory() as tmp:
        row=conn.execute("""select u.status,v.version,u.material_role,u.metadata->'remove_ink' from public.school_exam_uploads u
            join public.school_exam_versions v on v.upload_id=u.id
            where u.id=%s for update""",(upload,)).fetchone()
        if not row or row[0]!='quarantined':
            raise ValueError('NOT_QUARANTINED')
        assets=conn.execute("""select id,private_path,source_sha256,byte_size,mime,page_count
            from public.school_exam_assets where upload_id=%s order by ordinal""",(upload,)).fetchall()
        if not assets: raise ValueError('EMPTY')
        page_map=[]
        uploaded=[]
        try:
            for i,(asset,key,digest,size,mime,count) in enumerate(assets):
                src=Path(tmp)/f'{i}.bin'
                src.write_bytes(storage.from_('school-exam-private').download(key))
                out=Path(tmp)/str(i)
                result=scan(src,dict(sha256=digest,size=size,mime=mime,page_count=count),out,ocr,remove_ink=row[2]!='lesson' and row[3] is not False)
                if row[2]!='lesson':
                    # Only the service can read these private rollback objects.
                    backup=f'scanned/{uuid4()}.pdf'
                    storage.from_('school-exam-private').upload(backup,(out/'scanned.pdf').read_bytes(),
                        file_options={'content-type':'application/pdf','upsert':'false'})
                    uploaded.append(('school-exam-private',backup))
                    result['scanned']['path']=backup
                    target=f'{uuid4()}.pdf'
                    pdf=result['derivative']
                    storage.from_('school-exam-public').upload(target,(out/'clean.pdf').read_bytes(),
                        file_options={'content-type':'application/pdf','upsert':'false'})
                    uploaded.append(('school-exam-public',target))
                    conn.execute("""update public.school_exam_assets set validated=true,
                        public_path=%s,public_sha256=%s,public_page_count=%s,public_mime='application/pdf'
                        where id=%s""",(target,pdf['sha256'],pdf['page_count'],asset))
                page_map.append(dict(ordinal=i,**result))
            conn.execute('update public.school_exam_versions set pages=%s::jsonb where upload_id=%s',
                         (json.dumps(page_map),upload))
            conn.execute("""update public.school_exam_uploads set technical_approved=true,
                status='review_pending' where id=%s""",(upload,))
        except Exception:
            for bucket,key in uploaded: storage.from_(bucket).remove([key])
            raise
        return row[1]

# Build an input for SchoolContentWorker.prepare_input. No provider call here.
def prepare_generation(conn,job):
    from hashlib import sha256
    import re
    from tool.essay_lab.school_content_v2 import SUBJECTS
    with conn.transaction():
        record=conn.execute("""select upload_id,lesson_id,student,options from public.school_exam_jobs
                               where id=%s for share""",(job,)).fetchone()
        if not record: raise ValueError('JOB_UNAVAILABLE')
        anchor,lesson,student,options=record
        sources=[]
        ids=[anchor]+([lesson] if lesson and lesson!=anchor else [])
        for upload in ids:
            row=conn.execute("""select u.metadata,v.pages,v.version,v.analysis
                from public.school_exam_uploads u join public.school_exam_versions v on v.upload_id=u.id
                where u.id=%s and u.technical_approved and v.privacy_checked and v.ai_allowed
                and ((u.material_role='question' and u.status='approved' and u.rights_approved)
                or (u.material_role='lesson' and u.status='review_pending' and u.owner_id=%s))
                for share""",(upload,student)).fetchone()
            if not row: raise ValueError('SOURCE_NOT_READY')
            meta,assets,version,analysis=row
            name=''.join(meta['subject'].split())
            subject=next((code for code in ('korean','english','math')
                         if re.fullmatch(r'(공통)?'+SUBJECTS[code]+r'[ⅠⅡ12]?',name)),None)
            if subject is None: raise ValueError('SUBJECT_NOT_ENABLED')
            role='lesson' if upload==lesson else 'exam'
            chunks=[]
            for asset in assets or []:
                kind=meta['kinds'][asset['ordinal']] if role=='lesson' else 'exam'
                for page in asset['pages']:
                    value=(page.get('ocr') or '').strip()
                    if not value: raise ValueError('OCR_REQUIRED')
                    chunks.append(f"[{kind} {asset['ordinal']+1}/{page['page']}]\n{value}")
            if not chunks: raise ValueError('OCR_REQUIRED')
            body='\n'.join(chunks)
            digest=sha256(body.encode()).hexdigest()
            # No account ID, school name, filenames or storage keys in model input.
            source=dict(id=role,source_role=role,revision=version,subject_code=subject,
                        subject=SUBJECTS[subject],scope=options['scope'],text=body,sha256=digest,segments=question_segments(body),
                        asset_ids=[],rights=dict(generation=True,public_release=False))
            if isinstance(analysis,dict) and analysis.get('digest')==digest and analysis.get('policy')=='lesson-v1':
                source['analysis']=analysis['value']
            sources.append(source)
        return dict(domain='school_exam',spec=dict(sources=sources,mode=options['mode'],
                    scope=options['scope'],count=options['count'],difficulty=options['level']))


def cache_verified_analysis(conn,job,claim,verified_paper):
    """Trusted post-review hook. Cache only the analysis for a single input.
    Combined analysis can contain private data and must never flow into an exam cache.
    """
    from tool.essay_lab.school_content_v2 import validate_paper
    with conn.transaction():
        fresh=prepare_generation(conn,job)
        if fresh!=claim: raise ValueError('STALE_SOURCE')
        sources=fresh['spec']['sources']
        validate_paper(verified_paper,sources)
        if len(sources)!=1 or fresh['spec']['scope']!='전체': return
        source=sources[0]
        data=dict(policy='lesson-v1',digest=source['sha256'],value=verified_paper['analyses'][0])
        conn.execute("""update public.school_exam_versions set analysis=%s::jsonb
            where version=%s and analysis is null""",(json.dumps(data),source['revision']))

def question_segments(text):
    """Retain the full OCR text. Offsets are tentative boundaries, never answer keys."""
    import re
    starts=list(re.finditer(r'(?m)^\s*(?:문항\s*)?(\d{1,3})[.)번]\s+',text))
    return [dict(number=int(m[1]),start=m.start(),end=starts[i+1].start() if i+1<len(starts) else len(text))
            for i,m in enumerate(starts)]


def deliver(conn,storage,job,*,permit,audit,transport=None):
    """Run one pre-authorized queue item. Never retry unknown provider responses."""
    import secrets
    from tool.essay_lab.school_model_v2 import (
        SchoolModelProvider,SchoolSemanticReview,SchoolBlindSolver,GENERATOR,REVIEWER)
    from tool.essay_lab.school_quality_run import internal_lab_key
    from tool.essay_lab.school_generation_v2 import SchoolContentWorker
    from tool.essay_lab.school_pdf_v2 import ready,render_paper
    if not ready() or not permit.approved: raise ValueError('NOT_AUTHORIZED')
    with conn.transaction():
        row=conn.execute("""select status,entitlement from public.school_exam_jobs
            where id=%s for update""",(job,)).fetchone()
        if not row: raise ValueError('NO_JOB')
        if row[0]=='ready': return 'ready'
        if row[0]!='queued' or row[1] not in ('fixture','subscription','points'):
            raise ValueError('NO_ENTITLEMENT')
        if (row[1]=='fixture')!=(transport is not None): raise ValueError('INVALID_TRANSPORT')
        claim=prepare_generation(conn,job)
        if {s['sha256'] for s in claim['spec']['sources']}!=set(permit.source_hashes):
            raise ValueError('SOURCE_CHANGED')
        args=dict(api_key=internal_lab_key() if transport is None else 'SYNTHETIC',permit=permit,transport=transport)
        generator=SchoolModelProvider(model=GENERATOR,model_version=GENERATOR,**args)
        blind=SchoolBlindSolver(SchoolModelProvider(model=REVIEWER,model_version=REVIEWER,review=True,blind=True,**args),audit)
        reviewer=SchoolSemanticReview(SchoolModelProvider(model=REVIEWER,model_version=REVIEWER,review=True,**args),
            generation_model=GENERATOR,signing_key=secrets.token_bytes(32),audit=audit,blind_solver=blind)
        conn.execute("update public.school_exam_jobs set status='running' where id=%s",(job,))
    bucket=storage.from_('school-exam-results')
    written=[]
    try:
        envelope=dict(input=claim)
        value=SchoolContentWorker.prepare_input(None,envelope)
        paper=SchoolContentWorker.parse_output(None,generator.evaluate(value).raw,envelope)
        receipt=reviewer(str(job),value,paper)
        reviewer.verify(receipt,str(job),value,paper)
        documents=[render_paper(paper,value['sources'],answers=a,validation_mode='model_reviewed') for a in (False,True)]
        with conn.transaction():
            if prepare_generation(conn,job)!=claim: raise ValueError('STALE_SOURCE')
            cache_verified_analysis(conn,job,claim,paper)
            for doc in documents:
                name=f'{uuid4()}.pdf'
                bucket.upload(name,doc['bytes'],file_options={'content-type':'application/pdf','upsert':'false'})
                written.append(name)
            saved=conn.execute("""update public.school_exam_jobs set questions=%s,solutions=%s,
                status='ready' where id=%s and status='running' returning id""",(*written,job)).fetchone()
            if not saved: raise ValueError('JOB_CANCELLED')
        return 'ready'
    except Exception:
        with conn.transaction():
            conn.execute("update public.school_exam_jobs set status='failed' where id=%s and status='running'",(job,))
            for path in written:
                conn.execute("""insert into public.school_exam_erasure_jobs(bucket,path)
                    values ('school-exam-results',%s) on conflict do nothing""",(path,))
        raise


def restore_scanned(conn,storage,upload,version):
    """Replace only an unpublished candidate. Recheck private scans before review."""
    from hashlib import sha256
    created=[]
    try:
        with conn.transaction():
            row=conn.execute("""select v.pages from public.school_exam_versions v
                join public.school_exam_uploads u on u.id=v.upload_id
                where u.id=%s and v.version=%s and u.status='review_pending'
                and u.material_role<>'lesson' and not v.privacy_checked for update""",(upload,version)).fetchone()
            if not row or not row[0]: raise ValueError('NOT_REVIEWABLE')
            assets=conn.execute('select ordinal,public_path from public.school_exam_assets where upload_id=%s order by ordinal for update',(upload,)).fetchall()
            if len(assets)!=len(row[0]): raise ValueError('MISSING_SCAN')
            for (i,old),asset in zip(assets,row[0]):
                scan=asset['scanned']
                if i!=asset['ordinal'] or not scan['path'].startswith('scanned/'): raise ValueError('INVALID_SCAN')
                data=storage.from_('school-exam-private').download(scan['path'])
                if sha256(data).hexdigest()!=scan['sha256']: raise ValueError('SCAN_CHANGED')
                target=f'{uuid4()}.pdf'
                storage.from_('school-exam-public').upload(target,data,file_options={'content-type':'application/pdf','upsert':'false'})
                created.append(target)
                conn.execute('update public.school_exam_assets set public_path=%s,public_sha256=%s where upload_id=%s and ordinal=%s',
                             (target,scan['sha256'],upload,i))
                conn.execute("insert into public.school_exam_erasure_jobs(bucket,path) values('school-exam-public',%s) on conflict do nothing",(old,))
                asset['derivative']={**scan,'restored':True}
                del asset['derivative']['path']
                for page in asset['pages']:
                    page.update(hash=page['scan_hash'],cleanup=dict(state='restored',changed=0))
            conn.execute('update public.school_exam_versions set pages=%s::jsonb where upload_id=%s',(json.dumps(row[0]),upload))
    except Exception:
        if created: storage.from_('school-exam-public').remove(created)
        raise


def private_review_items(page, transform, image, recognize, ocr):
    """Offline candidate. Caller supplies scoped cache reader and existing OCR.
    Yield failures separately so a retry can address just one crop.
    """
    import cv2
    from exam_read import crops
    from exam_structure import structure
    for number, box, crop in crops(page, transform, image):
        try:
            ok, encoded = cv2.imencode(".png", crop)
            if not ok:
                raise ValueError("crop encoding")
            response = recognize(encoded.tobytes())
            if response.get("status") != "received":
                raise ValueError("unconfirmed request")
            item = structure(response, ocr(number))
            if item["number"] != number or len(item["choices"]) != 5:
                raise ValueError("unexpected item layout")
            item.update(page=page["page"], box=box, source_sha256=page["key"],
                        verification="pending", history=[response["hash"]])
            yield number, item
        except (ValueError, KeyError):
            yield number, None


def private_review_manifest(root, original_hashes, registry_id=None):
    """Bind private review artifacts to one source. Does not publish or write DB."""
    from hashlib import sha256
    import re
    import fitz
    root = Path(root)
    if not original_hashes or any(not re.fullmatch("[0-9a-f]{64}", h) for h in original_hashes):
        raise ValueError("missing source")
    source = "local-" + sha256("".join(original_hashes).encode()).hexdigest()
    data = json.loads((root / "AI_Questions.json").read_text())
    if (data["source_id"] != source or data["registry_id"] != registry_id
            or data["rights"] != "private_only" or len(original_hashes) != data["source"]["pages"]):
        raise ValueError("source mismatch")
    items = data["questions"]
    if [q["number"] for q in items] != list(range(1, int(data["source"]["count"]) + 1)):
        raise ValueError("item order")
    for q in items:
        if (not 1 <= q["page"] <= len(original_hashes)
                or q["source_sha256"] != original_hashes[q["page"]-1]
                or q["source_id"] != source or q["registry_id"] != registry_id
                or len(q["choices"]) != 5 or q["revision"] != 3):
            raise ValueError("item mismatch")
        if q.get("graph"):
            graph = q["graph"]
            name = f"assets/plot{q['number']}.png"
            if graph["asset_id"] != name or sha256((root/name).read_bytes()).hexdigest() != graph["sha256"]:
                raise ValueError("diagram mismatch")
    files = {}
    for role, name in (("Scanned","Scanned_v3.pdf"), ("Clean","Automatic_v3.pdf"),
                       ("Digital","AI_Digital.pdf"), ("Hybrid","Hybrid_Clean.pdf"),
                       ("Questions","AI_Questions.json")):
        path = root / name
        if name.endswith(".pdf"):
            with fitz.open(str(path)) as doc:
                if len(doc) != len(original_hashes):
                    raise ValueError("page mismatch")
        files[role] = dict(path=name, sha256=sha256(path.read_bytes()).hexdigest())
    return dict(source_id=source, registry_id=registry_id, revision=3, Original=original_hashes,
                files=files, publishable=False, status="review_required")


def digital_review_upload(conn, storage, upload, work, ocr, provider, detail, stage):
    """Private follow-up after prepare commits. Never block intake or modify pages.
    stage must atomically verify the active version and store only private artifacts.
    """
    from hashlib import sha256
    from exam_auto import process_upload
    with conn.transaction():
        row = conn.execute("""select v.registry_id,v.version from public.school_exam_versions v
            join public.school_exam_uploads u on v.upload_id=u.id
            where u.id=%s and u.status='review_pending' and u.material_role='question'
            and u.technical_approved and v.pages is not null""",(upload,)).fetchone()
        if not row or not row[0]:
            raise ValueError('NO_REVIEW_UPLOAD')
        assets = conn.execute("""select private_path,source_sha256,byte_size,mime
            from public.school_exam_assets where upload_id=%s and validated order by ordinal""",
            (upload,)).fetchall()
    if not assets:
        raise ValueError('EMPTY')
    with TemporaryDirectory() as tmp:
        paths = []
        for i,(path,expected,size,mime) in enumerate(assets):
            data = storage.from_('school-exam-private').download(path)
            if len(data)!=size or sha256(data).hexdigest()!=expected:
                raise ValueError('SOURCE_CHANGED')
            src = Path(tmp)/str(i)
            src.write_bytes(data)
            paths.append(src)
        if len(paths)==1 and assets[0][3]=='application/pdf':
            return inspect_text_layer(paths[0])
        root,record = process_upload(paths,work,ocr,provider,detail,str(row[0]))
        return stage(upload,row[1],root,record)


def inspect_text_layer(path):
    """Retain the PDF as vector authority. Text offsets are not verified formulas."""
    import fitz
    from validate_source import inspect
    info = inspect(path)
    if info['mime']!='application/pdf':
        raise ValueError('PDF_REQUIRED')
    pages = []
    with fitz.open(str(path)) as doc:
        for page in doc:
            text = page.get_text('text',sort=True)
            pages.append(dict(page=page.number+1, text=text,items=question_segments(text),
                              drawings=len(page.get_drawings()),images=len(page.get_images()),
                              source_sha256=info['sha256'],verification='review_required'))
    return dict(pages=pages,publication=False,status='review_pending')
