"""Official schedule adapter for the existing, deployed D-Day RPC contract.

No network/DB credentials or automatic publication CLI. Planning is pure; an
explicitly supplied admin backend executes the reviewed plan through existing
RPCs. Per-item receipts support retry after partial failure, not batch atomicity.
"""
from copy import deepcopy
from datetime import date, time
import hashlib
import json
import re
from urllib.parse import urlsplit
from uuid import UUID, uuid5

NAMESPACE=UUID('f8ba5279-531b-4b19-9f8e-f1c6e209de5f')
EVENT_TYPES={'ESSAY','INTERVIEW','PRACTICAL','STAGE_RESULT','INITIAL_RESULT','REGISTRATION_DEADLINE','OTHER'}
MILESTONE_TYPES={'application_open':'OTHER','application_deadline':'OTHER','document_deadline':'OTHER','registration_open':'OTHER','additional_result_deadline':'OTHER','registration_deadline':'REGISTRATION_DEADLINE','initial_result':'INITIAL_RESULT'}
SCHEDULE_KEYS=('university_id','academic_year','campus','title','event_type','event_date','event_time','admission_names','division_names','source_url','source_sha256','source_page','source_note','verification_status','is_published')
class CalendarError(ValueError):pass

def canonical(value):return json.dumps(value,ensure_ascii=False,sort_keys=True,separators=(',',':'),allow_nan=False)
def digest(value):return hashlib.sha256(canonical(value).encode()).hexdigest()
def normalized(value):return re.sub(r'\s+','',value.strip()).lower()
def _text(value,limit,code):
    if not isinstance(value,str) or not 1<=len(value.strip())<=limit:raise CalendarError(code)
    return value.strip()
def _uuid(value):
    try:return str(UUID(value))
    except (ValueError,TypeError,AttributeError):raise CalendarError('UUID_REQUIRED') from None

def _scope(values,limit):
    if not isinstance(values,list) or not 1<=len(values)<=limit:raise CalendarError('EXACT_SCOPE_REQUIRED')
    values=[_text(x,120,'EXACT_SCOPE_REQUIRED') for x in values]
    if any(normalized(x) in {'*','전체','all','공통'} for x in values):raise CalendarError('EXACT_SCOPE_REQUIRED')
    if len(set(map(normalized,values)))!=len(values):raise CalendarError('DUPLICATE_SCOPE')
    return sorted(values,key=normalized)

def schedule_payload(record):
    """Retain certainty separately from source verification; planned != confirmed."""
    if not isinstance(record,dict):raise CalendarError('INVALID_RECORD')
    allowed={'key','scope_kind','university_id','academic_year','campus','title','event_type','event_date','event_time','admission_type','admission_names','division_names','source','date_status','reviewed','publish','event_id','supersedes_revision','source_conflicts','scope_sources','milestone','stage'}
    if set(record)-allowed:raise CalendarError('UNSUPPORTED_RECORD_FIELD')
    key=_text(record.get('key'),150,'SOURCE_KEY_REQUIRED')
    if not re.fullmatch(r'[a-z0-9][a-z0-9._:-]{0,149}',key):raise CalendarError('SOURCE_KEY_REQUIRED')
    if record.get('scope_kind')!='university':raise CalendarError('NATIONAL_NOT_UNIVERSITY')
    if record.get('admission_type')!='수시':raise CalendarError('CURRENT_DDAY_SUSI_ONLY')
    if type(record.get('academic_year')) is not int or not 1900<=record['academic_year']<=2200:raise CalendarError('ACADEMIC_YEAR')
    status=record.get('date_status')
    if status not in {'confirmed','planned','unresolved','cancelled'}:raise CalendarError('DATE_STATUS')
    if type(record.get('reviewed')) is not bool or type(record.get('publish')) is not bool:raise CalendarError('EXPLICIT_REVIEW_REQUIRED')
    if record['publish'] and (status!='confirmed' or not record['reviewed'] or record.get('source_conflicts')):raise CalendarError('UNCONFIRMED_PUBLICATION')
    event_date=record.get('event_date')
    if event_date is not None:
        try:
            if not isinstance(event_date,str) or date.fromisoformat(event_date).isoformat()!=event_date:raise ValueError()
        except (ValueError,TypeError):raise CalendarError('CALENDAR_DATE') from None
    event_time=record.get('event_time')
    if event_time is not None:
        try:
            if not isinstance(event_time,str) or not re.fullmatch(r'\d{2}:\d{2}(:\d{2})?',event_time):raise ValueError()
            time.fromisoformat(event_time)
        except (ValueError,TypeError):raise CalendarError('CALENDAR_TIME') from None
        if event_date is None:raise CalendarError('TIME_REQUIRES_DATE')
    if status=='confirmed' and event_date is None:raise CalendarError('CONFIRMED_DATE_REQUIRED')
    source=record.get('source')
    if not isinstance(source,dict):raise CalendarError('OFFICIAL_SOURCE_REQUIRED')
    url=_text(source.get('url'),2000,'SOURCE_URL');parsed=urlsplit(url)
    if parsed.scheme!='https' or not parsed.hostname or parsed.username or parsed.password or any(c.isspace() for c in url):raise CalendarError('SOURCE_URL')
    sha=_text(source.get('sha256'),64,'SOURCE_HASH').lower()
    if not re.fullmatch('[a-f0-9]{64}',sha):raise CalendarError('SOURCE_HASH')
    page=source.get('page')
    if page is not None and (type(page)is not int or page<1):raise CalendarError('SOURCE_PAGE')
    revision=_text(source.get('revision'),120,'SOURCE_REVISION')
    checked=_text(source.get('checked_on'),10,'SOURCE_CHECKED_ON')
    try:date.fromisoformat(checked)
    except ValueError:raise CalendarError('SOURCE_CHECKED_ON') from None
    note=_text(source.get('note'),3000,'SOURCE_NOTE')
    # Existing immutable revision snapshots preserve this explicit source revision
    # and certainty even though the legacy current table has no separate columns.
    note=f'[import_key={key}; {status}; source_revision={revision}; checked={checked}] '+note
    if record.get('source_conflicts'):note+=' [공식 근거 충돌: 공개 보류]'
    verification='CANCELLED' if status=='cancelled' else 'VERIFIED' if status=='confirmed' and record['reviewed'] and not record.get('source_conflicts') else 'PENDING'
    event_type=record.get('event_type')
    milestone=record.get('milestone')
    if milestone is not None:
        mapped=MILESTONE_TYPES.get(milestone)
        if milestone=='stage_result':
            stage=record.get('stage')
            if type(stage)is not int or not 1<=stage<=20:raise CalendarError('EVENT_STAGE')
            mapped='STAGE_RESULT' if stage==1 else 'OTHER'
        if mapped is None or event_type!=mapped:raise CalendarError('MILESTONE_EVENT_TYPE')
    if event_type not in EVENT_TYPES:raise CalendarError('EVENT_TYPE')
    return dict(university_id=_uuid(record.get('university_id')),academic_year=record['academic_year'],campus=_text(record.get('campus'),120,'CAMPUS'),title=_text(record.get('title'),15,'TITLE'),event_type=event_type,event_date=event_date,event_time=event_time,admission_names=_scope(record.get('admission_names'),100),division_names=_scope(record.get('division_names'),500),source_url=url,source_sha256=sha,source_page=page,source_note=note,verification_status=verification,is_published=record['publish'])

def identity(s):return (s['university_id'],s['academic_year'],s['campus'],s['event_type'],s['title'] if s['event_type']=='OTHER' else '')
def imported_key(s):
    m=re.search(r'\[import_key=([a-z0-9._:-]+);',s.get('source_note',''))
    return m.group(1) if m else None
def base_scope(s):return (s['university_id'],s['academic_year'],s['campus'],s['event_type'],tuple(sorted(map(normalized,s['admission_names']))),tuple(sorted(map(normalized,s['division_names']))))
def scope_key(s):return identity(s)+(tuple(sorted(map(normalized,s['admission_names']))),tuple(sorted(map(normalized,s['division_names']))))
def overlaps(a,b):return bool(set(map(normalized,a['admission_names']))&set(map(normalized,b['admission_names']))) and bool(set(map(normalized,a['division_names']))&set(map(normalized,b['division_names'])))
def _same_payload(a,b):
    def cleaned(v):
        v={k:v.get(k) for k in SCHEDULE_KEYS}
        v['admission_names']=sorted(v['admission_names'],key=normalized);v['division_names']=sorted(v['division_names'],key=normalized)
        if v['event_time'] and len(v['event_time'])==5:v['event_time']+=':00'
        return v
    return cleaned(a)==cleaned(b)

def plan_import(records,existing_schedules,*,request_namespace):
    """Map corrections to existing IDs; refuse overlapping/ambiguous new identity."""
    nonce=UUID(_uuid(request_namespace))
    if not isinstance(records,list) or not 1<=len(records)<=100:raise CalendarError('IMPORT_SIZE')
    if not isinstance(existing_schedules,list):raise CalendarError('CATALOG_REQUIRED')
    seen=set();items=[]
    for record in records:
        payload=schedule_payload(record);key=record['key']
        if key in seen:raise CalendarError('DUPLICATE_SOURCE_KEY')
        seen.add(key)
        keyed=[x for x in existing_schedules if imported_key(x)==key]
        candidates=keyed or [x for x in existing_schedules if scope_key(x)==scope_key(payload)]
        explicit=record.get('event_id')
        if explicit:
            explicit=_uuid(explicit);candidates=[x for x in existing_schedules if x.get('id')==explicit]
            if not candidates or base_scope(candidates[0])!=base_scope(payload):raise CalendarError('EXPLICIT_MAPPING_MISMATCH')
        if len(candidates)>1:raise CalendarError('AMBIGUOUS_EXISTING_EVENT')
        current=candidates[0] if candidates else None
        if current and (base_scope(current)!=base_scope(payload) or imported_key(current) not in (None,key)):raise CalendarError('SOURCE_KEY_IDENTITY_CHANGED')
        for other in existing_schedules+[x['params']['p_schedule'] for x in items]:
            if current and other.get('id')==current['id']:continue
            if other['university_id']==payload['university_id'] and other['academic_year']==payload['academic_year'] and overlaps(other,payload):
                if other['campus']!=payload['campus']:raise CalendarError('AMBIGUOUS_CAMPUS_SCOPE')
                if identity(other)==identity(payload):raise CalendarError('OVERLAPPING_SCOPE_USE_EXISTING')
        if current:
            expected=current['revision']
            if type(expected)is not int or expected<1:raise CalendarError('EXISTING_REVISION')
            if current['verification_status']=='VERIFIED' and payload['verification_status']=='PENDING':raise CalendarError('SOURCE_DOWNGRADE_REQUIRES_REVIEW')
            if record.get('supersedes_revision') is not None and record['supersedes_revision']!=expected:raise CalendarError('SOURCE_REVISION_CONFLICT')
            if _same_payload(current,payload):continue
            if not explicit:raise CalendarError('CORRECTION_EVENT_ID_REQUIRED')
        else:
            if record.get('supersedes_revision') is not None:raise CalendarError('SOURCE_REVISION_CONFLICT')
            expected=0
        params=dict(p_id=current['id'] if current else None,p_expected_revision=expected,p_request_key=str(uuid5(nonce,key)),p_schedule=payload)
        items.append(dict(source_key=key,source_record=deepcopy(record),params=params))
    plan=dict(version=1,request_namespace=str(nonce),items=items)
    return dict(plan,sha256=digest(plan))

def apply_plan(plan,backend):
    """Caller owns authorization. Existing admin RPC checks admin/lifecycle/CAS.

    Reuse the exact persisted plan on timeout. Already successful items replay
    their immutable receipts; failure leaves later items unattempted. No student
    visibility action is ever invoked by an import.
    """
    unsigned={k:v for k,v in plan.items() if k!='sha256'}
    if plan.get('version')!=1 or digest(unsigned)!=plan.get('sha256'):raise CalendarError('PLAN_CHANGED')
    result=[]
    for item in plan['items']:
        if schedule_payload(item['source_record'])!=item['params']['p_schedule']:raise CalendarError('PLAN_SOURCE_MISMATCH')
        row=backend.rpc('admin_admission_schedule_save',deepcopy(item['params']))
        if not isinstance(row,dict) or not isinstance(row.get('id'),str) or row.get('revision')!=item['params']['p_expected_revision']+1:raise CalendarError('INVALID_SERVER_RECEIPT')
        result.append(dict(source_key=item['source_key'],event_id=_uuid(row['id']),revision=row['revision']))
    return result

if __name__=='__main__':
    import argparse
    from pathlib import Path
    parser=argparse.ArgumentParser(description='Build a reviewed plan only; never writes to a backend')
    parser.add_argument('--records',required=True,type=Path)
    parser.add_argument('--catalog',required=True,type=Path,help='Existing admin_admission_schedules schedules JSON snapshot')
    parser.add_argument('--request-namespace',required=True)
    parser.add_argument('--output',required=True,type=Path)
    args=parser.parse_args()
    records=json.loads(args.records.read_text());catalog=json.loads(args.catalog.read_text())
    plan=plan_import(records['records'],catalog['schedules'],request_namespace=args.request_namespace)
    args.output.write_text(json.dumps(plan,ensure_ascii=False,indent=2)+'\n')
    print(json.dumps({'planned_items':len(plan['items']),'sha256':plan['sha256'],'backend_writes':0}))
