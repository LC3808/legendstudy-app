"""Disposable synthetic Postgres only. No production endpoint or student data."""
import json,os,subprocess,tempfile
from pathlib import Path
R=Path(__file__).resolve().parents[1];PG=Path('/opt/homebrew/opt/postgresql@17/bin')
def main():
 env={k:v for k,v in os.environ.items() if not k.startswith('PG')};env['LC_ALL']='C';checks=0
 def run(args,**kw):return subprocess.run(list(map(str,args)),text=True,capture_output=True,env=env,**kw)
 with tempfile.TemporaryDirectory(prefix='wrong-note-pg-') as td:
  d=Path(td);sock=d/'s';sock.mkdir();db=d/'db'
  r=run([PG/'initdb','-D',db,'-U','postgres','--auth=trust','--encoding=UTF8']);assert not r.returncode,r.stderr
  r=run([PG/'pg_ctl','-D',db,'-l',d/'log','-o',f"-k {sock} -c listen_addresses=''",'-w','start']);assert not r.returncode,r.stderr
  def sql(s,error=None):
   nonlocal checks
   r=run([PG/'psql','-XqAt','-v','ON_ERROR_STOP=1','-h',sock,'-U','postgres'],input=s);checks+=1
   if error:assert r.returncode and error in r.stderr,r.stderr;return
   assert r.returncode==0,r.stderr
   return r.stdout.strip()
  try:
   sql('''create role anon;create role authenticated;create schema auth;
   create table auth.users(id uuid primary key);
   create function auth.uid() returns uuid language sql stable as $$select nullif(current_setting('request.jwt.claim.sub',true),'')::uuid$$;
   grant usage on schema auth to authenticated,anon;grant execute on function auth.uid() to authenticated,anon;
   create table exam_questions(answer_key_version_id uuid,question_number smallint,primary key(answer_key_version_id,question_number));
   create table mock_exam_attempts(id uuid primary key,user_id uuid references auth.users on delete cascade,submitted_at timestamptz,exam_subject_id uuid,paper_variant text,raw_score numeric,grade int);
   create table mock_exam_answers(attempt_id uuid references mock_exam_attempts on delete cascade,question_number smallint,answer_key_version_id uuid,submitted_answer int,accepted_answers_snapshot int[],points_snapshot numeric,is_correct bool,primary key(attempt_id,question_number));
   create table mock_exam_result_snapshots(attempt_id uuid references mock_exam_attempts on delete cascade,user_id uuid,exam_id uuid,exam_title text,subject_label text);
   alter table mock_exam_attempts enable row level security;alter table mock_exam_answers enable row level security;alter table mock_exam_result_snapshots enable row level security;
   create policy own_t on mock_exam_attempts to authenticated using(user_id=auth.uid());
   create policy own_a on mock_exam_answers for select to authenticated using(exists(select 1 from mock_exam_attempts t where t.id=attempt_id and t.user_id=auth.uid()));
   create policy own_s on mock_exam_result_snapshots for select to authenticated using(user_id=auth.uid());
   grant select on mock_exam_attempts,mock_exam_answers,mock_exam_result_snapshots to authenticated;
   grant delete on mock_exam_attempts to authenticated;
   ''')
   sql((R/'supabase/candidates/wrong_note_phase2/candidate.sql').read_text())
   uid='11111111-1111-1111-1111-111111111111';other='22222222-2222-2222-2222-222222222222';key='33333333-3333-3333-3333-333333333333';a1='44444444-4444-4444-4444-444444444444';a2='55555555-5555-5555-5555-555555555555';event='66666666-6666-6666-6666-666666666666'
   sql(f"insert into auth.users values('{uid}'),('{other}');insert into exam_questions values('{key}',1),('{key}',2),('{key}',3);insert into mock_exam_attempts values('{a1}','{uid}',now()-interval '1 day','{key}','공통',3.5,8),('{a2}','{uid}',now(),'{key}','공통',5,7);insert into mock_exam_answers values('{a1}',1,'{key}',2,array[3],1.5,false),('{a2}',1,'{key}',null,array[3],1.5,false),('{a1}',2,'{key}',null,array[]::int[],2,true),('{a1}',3,'{key}',null,array[4],2,false); ")
   ctx=f"set role authenticated;set request.jwt.claim.sub='{uid}';";ctx2=f"set role authenticated;set request.jwt.claim.sub='{other}';"
   rows=json.loads(sql(ctx+"select list_own_wrong_notes('all');"));assert len(rows)==2 and rows[0]['answered_wrong_count']==1 and rows[0]['unanswered_count']==1 and rows[0]['points']==1.5
   assert len(json.loads(sql(ctx+"select list_own_wrong_notes('answered');")))==1
   assert len(json.loads(sql(ctx+"select list_own_wrong_notes('unanswered');")))==2
   assert len(json.loads(sql(ctx+f"select list_own_wrong_notes('all','{key}',1,50);")))==1
   assert sql(ctx2+"select list_own_wrong_notes('all');")=='[]'
   sql('set role anon;select list_own_wrong_notes();','permission denied')
   sql('set role authenticated;select list_own_wrong_notes();','AUTH_REQUIRED')
   sql(ctx+"select list_own_wrong_notes('all',null,0,101);",'INVALID_FILTER')
   call=f"select set_wrong_note_review_state('{key}',1,'{event}',0,'reviewed');"
   sql(ctx2+call,'WRONG_NOTE_NOT_FOUND');assert sql(ctx+call)=='1';assert sql(ctx+call)=='1'
   sql(ctx+call.replace("'reviewed'","'to_review'"),'IDEMPOTENCY_CONFLICT')
   sql(ctx+call.replace(event,a1),'REVIEW_CONFLICT')
   sql(ctx+f"insert into wrong_note_review_events values('{uid}','{key}',1,2,'{a1}','reviewed',now());",'permission denied')
   assert sql(ctx2+'select count(*) from wrong_note_review_events;')=='0'
   assert sql('select count(*) from wrong_note_review_events;')=='1'
   assert sql('select sum(raw_score)||\',\'||sum(grade) from mock_exam_attempts;')=='8.5,15'
   sql(ctx+f"delete from mock_exam_attempts where id='{a1}';")
   assert sql('select count(*) from wrong_note_review_events;')=='1'
   sql(ctx+f"delete from mock_exam_attempts where id='{a2}';")
   assert sql('select count(*) from wrong_note_review_events;')=='0'
   print(f'PASS {checks} SQL assertions: derivation, decimal, all-credit, replay, retry occurrence, CAS, RLS, permissions, source deletion, score preservation')
  finally:run([PG/'pg_ctl','-D',db,'-m','immediate','-w','stop'])
if __name__=='__main__':main()
