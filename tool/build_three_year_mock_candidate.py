"""Build an Owner-review seed package for verified existing Registry IDs.
Never connects to a database. It contains no schema, permission or user edits.
"""
from __future__ import annotations
import argparse,hashlib,json,re,uuid,csv
from pathlib import Path
import pdfplumber
ROOT=Path(__file__).resolve().parents[1];D=ROOT/'data/mock_expansion/three_year_20261206'
def q(s):return "'"+str(s).replace("'","''")+"'"
def uid(s):return str(uuid.uuid5(uuid.NAMESPACE_URL,'https://legendstudy.com/scoring/three-year-v1/'+s))
def second_points(path):
    with pdfplumber.open(path) as doc:
        text='\n'.join(page.crop(box).extract_text() or '' for page in doc.pages for box in [(0,0,page.width/2,page.height),(page.width/2,0,page.width,page.height)])
    starts=list(re.finditer(r'(?m)^\s*(\d{1,2})\.',text));out={}
    for i,m in enumerate(starts):
        stem=text[m.end():starts[i+1].start() if i+1<len(starts) else len(text)].split('①',1)[0]
        marks=re.findall(r'\[\s*([1-9])\s*점\s*\]',stem)
        if len(marks)==1:
            n=int(m.group(1));assert n not in out,'DUPLICATE_SECOND_POINT_NUMBER';out[n]=int(marks[0])
    return out

def main():
    ap=argparse.ArgumentParser();ap.add_argument('--cache',required=True);args=ap.parse_args();cache=Path(args.cache)
    papers=json.loads((D/'extracted_candidates.json').read_text())['packages'];reviews={p['exam_subject_id']:p for p in json.loads((D/'math_visual_review.json').read_text())['papers']};cuts={p['exam_id']:p for p in json.loads((D/'reviewed_math_cutoffs.json').read_text())['rows']}
    registry={e['id']:e for e in json.loads((D/'registry_snapshot.json').read_text())['exams']}
    verified=[];failures=[]
    for p in papers:
        try:
            review=reviews[p['exam_subject_id']];cut=cuts[p['exam_id']]
            assert review['answer_digest']==p['answer_evidence']['sha256']
            assert review['points_digest']==p['points_evidence']['sha256']
            for source in [p['answer_evidence'],p['points_evidence']]:assert hashlib.sha256((cache/source['file']).read_bytes()).hexdigest()==source['sha256']
            assert second_points(cache/p['points_evidence']['file'])=={x['number']:x['points'] for x in p['questions']},'SECOND_POINT_READER_MISMATCH'
            assert [x['answer_type'] for x in p['questions']]==['multiple_choice']*21+['numeric']*9
            assert [x['accepted_answers'][0] for x in p['questions'][21:]]==review['numeric_answers_22_to_30']
            assert sum(x['points'] for x in p['questions'])==100
            assert len(cut['minimum_scores'])==9 and cut['minimum_scores'][-1]==0
            assert all(a>b for a,b in zip(cut['minimum_scores'],cut['minimum_scores'][1:]))
            p['answer_key_version_id']=uid(p['exam_subject_id']+':answer:1');p['grade_cutoff_version_id']=uid(p['exam_subject_id']+':cutoff:1');p['cutoff']=cut;p['source_landing_url']=registry[p['exam_id']]['url']
            p['review_status']='VERIFIED_CANDIDATE';p['checks']+=['rendered_answer_table_review','numeric_glyph_visual_transcription_match','second_point_reader_exact_match','same_exam_raw_cutoff_image_review']
            verified.append(p);print('PASS',p['year'],p['grade'],p['month'],flush=True)
        except (AssertionError,KeyError) as ex:failures.append({'exam_subject_id':p['exam_subject_id'],'reason':str(ex)})
    assert verified and len({p['exam_subject_id'] for p in verified})==len(verified)
    (D/'verified_math_packages.json').write_text(json.dumps({'scope':'Technical candidate; operational migration and publication NOT APPLIED; correction authority reconciliation pending separate review.','papers':verified,'failures':failures},ensure_ascii=False,indent=2))
    out=D/'owner_sql';out.mkdir(exist_ok=True)
    keys=','.join(q(p['answer_key_version_id']) for p in verified);sids=','.join(q(p['exam_subject_id']) for p in verified);cutids=','.join(q(p['grade_cutoff_version_id']) for p in verified)
    targets=','.join('('+','.join([q(p['exam_subject_id'])+'::uuid',q(p['exam_id'])+'::uuid',str(p['year']),str(p['month']),str(p['grade']),"'national_mock'"])+')' for p in verified)
    relation=f"(values {targets}) as expected(subject_id,exam_id,year,month,grade,kind)"
    matches=f"select count(*) from {relation} join public.exam_subjects s on s.id=expected.subject_id and s.content_item_id=expected.exam_id and s.is_active join public.exams e on e.content_item_id=expected.exam_id and e.year=expected.year and e.exam_month=expected.month and e.grade_level=expected.grade and e.exam_type=expected.kind"
    guard="do $$ begin raise exception 'FINAL_CORRECTION_REVIEW_PENDING'; end $$;"
    pre=f"""-- Read-only. Require {len(verified)} exact Registry pairs, zero scoring conflicts.
select expected.*,s.content_item_id actual_exam_id,s.is_active,e.year actual_year,e.exam_month actual_month,e.grade_level actual_grade,e.exam_type actual_type,
(s.content_item_id=expected.exam_id and s.is_active and e.year=expected.year and e.exam_month=expected.month and e.grade_level=expected.grade and e.exam_type=expected.kind) exact_match
from {relation} left join public.exam_subjects s on s.id=expected.subject_id left join public.exams e on e.content_item_id=s.content_item_id order by expected.subject_id;
select id,exam_subject_id,paper_variant,version,status from public.answer_key_versions where exam_subject_id in ({sids});
select id,exam_subject_id,paper_variant,version,status from public.grade_cutoff_versions where exam_subject_id in ({sids});
-- Compare these non-personal aggregate fingerprints before/after; no raw user rows.
select p.oid::regprocedure::text signature,md5(pg_get_functiondef(p.oid)) definition_hash,p.proacl from pg_proc p join pg_namespace n on n.oid=p.pronamespace where n.nspname='public' and p.proname in ('submit_mock_attempt','fetch_own_mock_attempt') order by signature;
select count(*) existing_attempt_count,md5(coalesce(string_agg(to_jsonb(a)::text,'|' order by a.id),'')) existing_attempt_digest from public.mock_exam_attempts a;
"""
    statements=["-- BLOCKED: final issuing-authority corrections have not been reconciled.","-- This unconditional guard intentionally prevents any operational execution.","-- Isolated tests explicitly remove only this guard in memory to test the downstream candidate.","-- Uses existing mixed-v2 engine; no schema, ACL, user-answer or Credit edits.","begin;",guard,"set local lock_timeout='5s';", "set local statement_timeout='60s';", f"do $$ begin if ({matches})<>{len(verified)} then raise exception 'REGISTRY_CHANGED'; end if; if exists(select 1 from public.answer_key_versions where exam_subject_id in ({sids})) or exists(select 1 from public.grade_cutoff_versions where exam_subject_id in ({sids})) then raise exception 'SCORING_CONFLICT'; end if; end $$;"]
    for p in verified:
        k=p['answer_key_version_id'];c=p['grade_cutoff_version_id'];a=p['answer_evidence'];b=p['points_evidence'];g=p['cutoff']
        statements.append(f"insert into public.answer_key_versions(id,exam_subject_id,content_item_id,paper_variant,version,question_count,max_score,source_name,source_url,source_digest,points_source_name,points_source_url,points_source_digest,fetched_at,scoring_version,verification_status) values ({q(k)},{q(p['exam_subject_id'])},{q(p['exam_id'])},'공통',1,30,100,'LegendStudy 보관 공식 정답·해설',{q(p['source_landing_url'])},{q(a['sha256'])},'공식 문제지 문항별 명시 배점',{q(p['source_landing_url'])},{q(b['sha256'])},now(),'mixed-v2','READY');")
        for x in p['questions']:
            statements.append(f"insert into public.exam_questions(answer_key_version_id,question_number,answer_type,correct_answer,points,accepted_answers,all_credit,question_id) values ({q(k)},{x['number']},{q(x['answer_type'])},null,{x['points']},array{x['accepted_answers']}::smallint[],false,{q(uid(k+':q:'+str(x['number'])))});")
        statements.append(f"insert into public.grade_cutoff_versions(id,exam_subject_id,content_item_id,paper_variant,version,basis,certainty,max_score,minimum_scores,source_name,source_url,source_digest,fetched_at) values ({q(c)},{q(p['exam_subject_id'])},{q(p['exam_id'])},'공통',1,'raw_estimate','estimated',100,array{g['minimum_scores']}::smallint[],{q(g['source_name'])},{q(g['source_url'])},{q(g['source_digest'])},now());")
    statements.append(f"update public.grade_cutoff_versions set status='published',is_current=true,verified_at=now() where id in ({cutids});")
    statements.append(f"update public.answer_key_versions set status='published',is_current=true,verified_at=now() where id in ({keys});")
    statements.append('commit;')
    post=f"""-- Require {len(verified)} READY keys, {len(verified)*30} questions, {len(verified)} linked cutoffs.
select count(*) ready_keys from public.answer_key_versions where id in ({keys}) and status='published' and is_current and verification_status='READY';
select count(*) questions,sum(points) total_points from public.exam_questions where answer_key_version_id in ({keys});
select * from public.mock_exam_scoring_availability where answer_key_version_id in ({keys});
"""
    rollback=f"""-- Non-destructive rollback: existing attempts, keys and source evidence remain.
begin;
set local lock_timeout='5s';
update public.answer_key_versions set is_current=false,status='withdrawn' where id in ({keys});
update public.grade_cutoff_versions set is_current=false,status='withdrawn' where id in ({cutids});
commit;
-- Expect zero visible new keys; retain any submitted records and snapshots.
select count(*) from public.mock_exam_scoring_availability where answer_key_version_id in ({keys}) and availability='scoring_available';
"""
    for name,body in [('01_preflight.sql',pre),('02_seed_publish_candidate.sql','\n'.join(statements)),('03_postflight.sql',post),('04_rollback_visibility.sql',rollback)]: (out/name).write_text(body)
    cov=json.loads((D/'coverage.json').read_text());byid={p['exam_subject_id']:p for p in verified}
    for row in cov['subjects']:
        if row['exam_subject_id'] in byid:row.update(candidate_status='VERIFIED_CANDIDATE',visual_review_status='PASS',final_correction_status='PENDING',cutoff_status='SAME_EXAM_RAW_REVIEWED',reason='FINAL_CORRECTION_AUTHORITY_REVIEW_AND_OWNER_OPERATIONAL_APPROVAL_PENDING')
    (D/'coverage.json').write_text(json.dumps(cov,ensure_ascii=False,indent=2))
    fields=['year','academic_year','month','grade','exam_type','exam_title','exam_id','exam_subject_id','subject_id','subject_label','existing_ready_keys','answer_status','points_status','candidate_status','visual_review_status','final_correction_status','cutoff_status','reason']
    with (D/'coverage.csv').open('w',newline='',encoding='utf-8-sig') as f:
        w=csv.DictWriter(f,fieldnames=fields,extrasaction='ignore');w.writeheader();w.writerows(cov['subjects'])
    print('VERIFIED',len(verified),'FAILURES',len(failures),flush=True)
if __name__=='__main__':main()
