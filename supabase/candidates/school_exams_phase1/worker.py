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
        row=conn.execute("""select u.status,v.version from public.school_exam_uploads u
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
