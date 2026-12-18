"""Private follow-up. No scheduler or production credentials. Dedicated DB session required."""
from hashlib import sha256
from pathlib import Path
from uuid import uuid4
import json

from worker import prepare, digital_review_upload
from validate_source import inspect


def persist(conn, storage, upload, version, root, record):
    out = root/'output'
    document = json.loads((out/'AI_Questions_v4.json').read_text())
    if sha256((out/'AI_Questions_v4.json').read_bytes()).hexdigest() != record['files']['output/AI_Questions_v4.json']:
        raise ValueError('DOCUMENT_CHANGED')
    if document['publication'] or document['failures'] or document['registry_id'] != record['registry_id']:
        raise ValueError('NOT_PRIVATE')
    bucket = storage.from_('school-exam-private')
    files = []
    with conn.transaction():
        row = conn.execute("""select v.registry_id,v.version from public.school_exam_versions v
           join public.school_exam_uploads u on v.upload_id=u.id where v.upload_id=%s
           and u.status='review_pending' and u.technical_approved and v.pages is not null
           for update of u,v""",(upload,)).fetchone()
        if not row or (str(row[0]),row[1])!=(record['registry_id'],version):
            raise ValueError('STALE')
        expected = conn.execute("""select source_sha256 from public.school_exam_assets
                                where upload_id=%s""",(upload,)).fetchall()
        if sorted(r[0] for r in expected)!=sorted(record['original']):
            raise ValueError('STALE_ASSETS')
        if conn.execute("select 1 from public.school_exam_digital where upload_id=%s and engine=4",(upload,)).fetchone():
            return 'reused'
        def put(kind,relative):
            src = out/relative
            data = src.read_bytes()
            digest = sha256(data).hexdigest()
            if record['files']['output/'+relative]!=digest:
                raise ValueError('DERIVATIVE_CHANGED')
            meta = inspect(src)
            key = f'digital/{upload}/{uuid4()}{src.suffix}'
            bucket.upload(key,data,file_options={'content-type':meta['mime'],'upsert':'false'})
            files.append(dict(kind=kind,path=key,bucket='school-exam-private',
                              sha256=digest,page_count=meta['page_count'],asset=relative))
        try:
            put('scanned','Scanned_v4.pdf')
            for col in (1,2):
                put(f'digital{col}',f'AI_Digital_v4_{col}column.pdf')
            for q in document['questions']:
                if q['source_sha256']!=record['original'][q['page']-1]:
                    raise ValueError('ITEM_SOURCE')
                if q['graph']:
                    put('figure',f"assets/plot{int(q['number'])}.png")
            conn.execute("""insert into public.school_exam_digital(upload_id,engine,document,files)
                            values(%s,4,%s::jsonb,%s::jsonb)""",
                         (upload,json.dumps(document),json.dumps(files)))
        except Exception:
            if files:
                bucket.remove([f['path'] for f in files])
            raise
    return 'staged'


def consume(conn, storage, upload, work, ocr, authorize):
    """Resume one existing upload. authorize must bind paid permission to source hashes."""
    if not conn.autocommit:
        raise ValueError('DEDICATED_AUTOCOMMIT_REQUIRED')
    token = str(upload)
    if not conn.execute("select pg_try_advisory_lock(hashtextextended(%s,0))",(token,)).fetchone()[0]:
        return 'busy'
    try:
        row = conn.execute("""select status,material_role from public.school_exam_uploads
                              where id=%s""",(upload,)).fetchone()
        if not row or row[0] not in ('quarantined','review_pending'):
            return 'inactive'
        if row[0]=='quarantined':
            prepare(conn,storage,upload,ocr)
        if row[1]!='question':
            return 'scan_only'
        if conn.execute("select 1 from public.school_exam_digital where upload_id=%s and engine=4",(upload,)).fetchone():
            return 'reused'
        hashes = conn.execute("""select source_sha256 from public.school_exam_assets
                                 where upload_id=%s order by ordinal""",(upload,)).fetchall()
        readers = authorize(upload,tuple(r[0] for r in hashes))
        if not readers:
            return 'scan_only'
        return digital_review_upload(conn,storage,upload,Path(work)/token,ocr,*readers,
            lambda *args:persist(conn,storage,*args))
    finally:
        conn.execute("select pg_advisory_unlock(hashtextextended(%s,0))",(token,))


def pending(conn,limit=10,exclude=()):
    if not 1 <= limit <= 100:
        raise ValueError('BATCH')

    return conn.execute("""select u.id from public.school_exam_uploads u
        where not (u.id=any(%s::uuid[])) and (u.status='quarantined' or (u.status='review_pending' and u.material_role='question'
        and u.technical_approved and not exists(select 1 from public.school_exam_digital d
           where d.upload_id=u.id and d.engine=4)))
        order by (u.status='quarantined') desc,u.created_at,u.id limit %s""",(list(exclude),limit)).fetchall()


def serve(connect, storage, work, ocr, authorize, stop, report, interval=60):
    """One supervised process. Callbacks provide scoped clients, stop Event and audit sink.
    Cool down scans without permission and failures. Re-read durable state on restart.
    """
    from time import monotonic
    if interval < 1:
        raise ValueError('INTERVAL')
    cooldown = {}
    while not stop.is_set():
        cooldown = {k:v for k,v in cooldown.items() if v > monotonic()}
        with connect() as db:
            batch = pending(db, exclude=cooldown)
            for (upload,) in batch:
                if stop.is_set():
                    return
                try:
                    result = consume(db, storage, upload, work, ocr, authorize)
                except Exception as exc:
                    result = 'error/' + type(exc).__name__
                if result not in ('staged', 'reused'):
                    cooldown[upload] = monotonic() + 10 * interval
                report(upload, result)
        if len(batch) < 10:
            stop.wait(interval)
