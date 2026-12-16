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
        row=conn.execute("""select u.status,v.version,u.material_role from public.school_exam_uploads u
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
                result=scan(src,dict(sha256=digest,size=size,mime=mime,page_count=count),out,ocr)
                if row[2]!='lesson':
                    target=f'{uuid4()}.pdf'
                    pdf=result['derivative']
                    storage.from_('school-exam-public').upload(target,(out/'clean.pdf').read_bytes(),
                        file_options={'content-type':'application/pdf','upsert':'false'})
                    uploaded.append(target)
                    conn.execute("""update public.school_exam_assets set validated=true,
                        public_path=%s,public_sha256=%s,public_page_count=%s,public_mime='application/pdf'
                        where id=%s""",(target,pdf['sha256'],pdf['page_count'],asset))
                page_map.append(dict(ordinal=i,**result))
            conn.execute('update public.school_exam_versions set pages=%s::jsonb where upload_id=%s',
                         (json.dumps(page_map),upload))
            conn.execute("""update public.school_exam_uploads set technical_approved=true,
                status='review_pending' where id=%s""",(upload,))
        except Exception:
            if uploaded: storage.from_('school-exam-public').remove(uploaded)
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
            name=meta['subject'].replace(' ','')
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
                        subject=SUBJECTS[subject],scope=options['scope'],text=body,sha256=digest,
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
