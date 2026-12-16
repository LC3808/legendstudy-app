"""Trusted, single upload runner. No discovery, model access or public switch."""
from uuid import UUID
import os
import sys

PROJECT='stlhijzpjfgwwdgunlsd'


def storage_client():
    from supabase import create_client
    return create_client(f'https://{PROJECT}.supabase.co',
                         os.environ['SUPABASE_SERVICE_ROLE_KEY']).storage


def process(upload):
    import psycopg
    from worker import prepare
    with psycopg.connect(os.environ['DATABASE_URL'],sslmode='require',connect_timeout=10,
                         prepare_threshold=None) as conn:
        host=conn.info.host
        if not (host==f'db.{PROJECT}.supabase.co' or
                (host.endswith('.pooler.supabase.com') and conn.info.user=='postgres.'+PROJECT)):
            raise ValueError('WRONG_PROJECT')
        return prepare(conn,storage_client(),upload)


def publish_reviewed(conn,upload,version,hashes,*,rights,privacy,allow_ai=False):
    """Server-only release of the exact ordered set of reviewed PDF digests."""
    if not (rights is True and privacy is True and hashes):
        raise ValueError('REVIEW_REQUIRED')
    with conn.transaction():
        row=conn.execute("""select u.synthetic from public.school_exam_uploads u
            join public.school_exam_versions v on v.upload_id=u.id
            where u.id=%s and v.version=%s and u.material_role<>'lesson'
            and u.status='review_pending' and u.technical_approved for update""",
            (upload,version)).fetchone()
        if not row:
            raise ValueError('NOT_REVIEWABLE')
        assets=conn.execute("""select public_sha256,validated,public_path,public_page_count,public_mime
            from public.school_exam_assets where upload_id=%s order by ordinal for update""",
            (upload,)).fetchall()
        if [x[0] for x in assets]!=list(hashes) or not all(
                h and ok and path and pages and mime=='application/pdf'
                for h,ok,path,pages,mime in assets):
            raise ValueError('REVIEW_CHANGED')
        conn.execute("""update public.school_exam_versions set privacy_checked=true,
            ai_allowed=%s,reward=%s where upload_id=%s""",
            (allow_ai is True,'test' if row[0] else 'pending',upload))
        conn.execute("""update public.school_exam_uploads set rights_approved=true,
            status='approved' where id=%s""",(upload,))


if __name__=='__main__':
    try:
        process(UUID(sys.argv[1]))
    except Exception as exc:
        sys.exit('Scan failed: '+type(exc).__name__)
    print('review_pending')


def allow_private_analysis(conn,upload,version,*,privacy,allow_ai):
    """After source-specific review, permit only the owner's private lesson."""
    if privacy is not True or allow_ai is not True:
        raise ValueError('REVIEW_REQUIRED')
    with conn.transaction():
        if not conn.execute("""update public.school_exam_versions v
            set privacy_checked=true,ai_allowed=true
            from public.school_exam_uploads u where u.id=v.upload_id and u.id=%s
            and v.version=%s and v.registry_id is null and v.reward='void'
            and u.material_role='lesson' and u.technical_approved and u.status='review_pending'
            and jsonb_array_length(v.pages)>0 returning v.upload_id""",(upload,version)).fetchone():
            raise ValueError('NOT_REVIEWABLE')
