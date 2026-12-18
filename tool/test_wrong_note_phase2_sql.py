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
   create schema account_private; create table account_private.blocked(id uuid); create function account_private.allowed(p uuid) returns boolean language sql stable security definer as $$select p is not null and exists(select 1 from auth.users where id=p) and not exists(select 1 from account_private.blocked where id=p)$$; create function public.account_service_allowed() returns boolean language sql stable security definer as $$select account_private.allowed(auth.uid())$$;
   create table content_items(id uuid primary key,title text);create table exam_subjects(id uuid primary key,content_item_id uuid,raw_subject_label text);grant select on content_items,exam_subjects to authenticated;
   create table exam_questions(answer_key_version_id uuid,question_number smallint,primary key(answer_key_version_id,question_number));
   create table mock_exam_attempts(id uuid primary key,user_id uuid references auth.users on delete cascade,submitted_at timestamptz,exam_subject_id uuid,paper_variant text,raw_score numeric,grade int);
   create table mock_exam_answers(attempt_id uuid references mock_exam_attempts on delete cascade,question_number smallint,answer_key_version_id uuid,submitted_answer int,accepted_answers_snapshot int[],points_snapshot numeric,is_correct bool,primary key(attempt_id,question_number));
   create table mock_exam_result_snapshots(attempt_id uuid primary key references mock_exam_attempts on delete cascade,user_id uuid not null references auth.users on delete cascade,exam_id uuid not null,exam_title text not null,subject_label text not null);
   alter table mock_exam_attempts enable row level security;alter table mock_exam_answers enable row level security;alter table mock_exam_result_snapshots enable row level security;
   create policy own_t on mock_exam_attempts to authenticated using(user_id=auth.uid());
   create policy own_a on mock_exam_answers for select to authenticated using(exists(select 1 from mock_exam_attempts t where t.id=attempt_id and t.user_id=auth.uid()));
   create policy own_s on mock_exam_result_snapshots for select to authenticated using(user_id=auth.uid() and public.account_service_allowed());
   grant select on mock_exam_attempts,mock_exam_answers to authenticated;
   grant delete on mock_exam_attempts to authenticated;
   ''')
   preflight=(R/'supabase/candidates/wrong_note_phase2/preflight.sql').read_text()
   sql(preflight)
   sql('alter table mock_exam_result_snapshots rename to snapshot_hold;')
   sql(preflight,'WRONG_NOTE_PREREQUISITE: mock_exam_result_snapshots missing')
   sql('alter table snapshot_hold rename to mock_exam_result_snapshots;alter table mock_exam_result_snapshots rename column subject_label to label_hold;')
   sql(preflight,'WRONG_NOTE_PREREQUISITE: snapshot column subject_label')
   sql('alter table mock_exam_result_snapshots rename column label_hold to subject_label;alter table mock_exam_result_snapshots alter column exam_title type varchar;')
   sql(preflight,'WRONG_NOTE_PREREQUISITE: snapshot column exam_title')
   sql('alter table mock_exam_result_snapshots alter column exam_title type text;alter table mock_exam_result_snapshots disable row level security;')
   sql(preflight,'WRONG_NOTE_PREREQUISITE: snapshot RLS disabled')
   sql('alter table mock_exam_result_snapshots enable row level security;grant delete on mock_exam_result_snapshots to authenticated;')
   sql(preflight,'WRONG_NOTE_PREREQUISITE: snapshot unsafe client ACL')
   sql('revoke delete on mock_exam_result_snapshots from authenticated;')
   sql(preflight)
   sql((R/'supabase/candidates/wrong_note_phase2/candidate.sql').read_text())
   uid='11111111-1111-1111-1111-111111111111';other='22222222-2222-2222-2222-222222222222';key='33333333-3333-3333-3333-333333333333';a1='44444444-4444-4444-4444-444444444444';a2='55555555-5555-5555-5555-555555555555';event='66666666-6666-6666-6666-666666666666'
   sql(f"insert into content_items values('{key}','Synthetic exam');insert into exam_subjects values('{key}','{key}','Math');insert into auth.users values('{uid}'),('{other}');insert into exam_questions values('{key}',1),('{key}',2),('{key}',3);insert into mock_exam_attempts values('{a1}','{uid}',now()-interval '1 day','{key}','공통',3.5,8),('{a2}','{uid}',now(),'{key}','공통',5,7);insert into mock_exam_answers values('{a1}',1,'{key}',2,array[3],1.5,false),('{a2}',1,'{key}',null,array[3],1.5,false),('{a1}',2,'{key}',null,array[]::int[],2,true),('{a1}',3,'{key}',null,null,2,false); ")
   ctx=f"set role authenticated;set request.jwt.claim.sub='{uid}';";ctx2=f"set role authenticated;set request.jwt.claim.sub='{other}';"
   rows=json.loads(sql(ctx+"select list_own_wrong_notes('all');"));assert len(rows)==2 and rows[0]['answered_wrong_count']==1 and rows[0]['unanswered_count']==1 and rows[0]['points']==1.5
   assert len(json.loads(sql(ctx+"select list_own_wrong_notes('answered');")))==1
   assert len(json.loads(sql(ctx+"select list_own_wrong_notes('unanswered');")))==2
   assert len(json.loads(sql(ctx+f"select list_own_wrong_notes('all','{key}',1,50);")))==1
   assert sql(ctx2+"select list_own_wrong_notes('all');")=='[]'
   assert len(json.loads(sql(ctx+f"select list_own_wrong_notes('all',null,0,50,'{key}','Math','{a1}');")))==2
   assert sql(ctx2+"select wrong_note_filter_options()->'exams';")=='[]'
   assert json.loads(sql(ctx+"select wrong_note_filter_options();"))['subjects']==['Math']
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
   assert sql('select count(*) from wrong_note_review_events;')=='1'
   preserved=json.loads(sql(ctx+"select list_own_wrong_notes('all');"));assert len(preserved)==2 and preserved[0]['score_deleted'] is True
   assert sql('select count(*) from wrong_note_preserved_answers;')=='3'
   assert preserved[1]['accepted'] is None
   assert sql(ctx2+'select count(*) from wrong_note_preserved_answers;')=='0'
   assert sql(ctx+f"select set_wrong_note_review_state('{key}',1,'{a2}',1,'deleted');")=='2'
   assert len(json.loads(sql(ctx+"select list_own_wrong_notes('all');")))==1
   sql(f"insert into mock_exam_attempts values('77777777-7777-7777-7777-777777777777','{uid}',now()+interval '1 second','{key}','공통',3.5,8);insert into mock_exam_answers values('77777777-7777-7777-7777-777777777777',1,'{key}',2,array[3,4],1.5,false);")
   reborn=json.loads(sql(ctx+"select list_own_wrong_notes('all');"));assert len(reborn)==2 and reborn[0]['review_state']=='to_review' and reborn[0]['accepted']==[3,4]
   assert sql(ctx+f"select set_wrong_note_review_state('{key}',1,'88888888-8888-8888-8888-888888888888',2,'reviewed');")=='3'
   # Review event follows the previous future-dated synthetic attempt.
   sql("update wrong_note_review_events set recorded_at=now()+interval '2 second' where revision=3;")
   assert json.loads(sql(ctx+"select list_own_wrong_notes('all');"))[0]['review_state']=='reviewed'
   sql(f"insert into mock_exam_attempts values('99999999-9999-9999-9999-999999999999','{uid}',now()+interval '3 second','{key}','공통',3.5,8);insert into mock_exam_answers values('99999999-9999-9999-9999-999999999999',1,'{key}',2,array[3,4],1.5,false);")
   assert json.loads(sql(ctx+"select list_own_wrong_notes('all');"))[0]['review_state']=='to_review'
   # Owner-approved hide/restore versus irreversible notebook deletion.
   sql("select pg_sleep(3.1);")
   assert sql(ctx+f"select set_wrong_note_review_state('{key}',1,'bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',3,'hidden');")=='4'
   assert len(json.loads(sql(ctx+"select list_own_wrong_notes('all');")))==1
   hidden=json.loads(sql(ctx+"select list_own_wrong_notes('all',null,0,50,null,null,null,'hidden');"));assert len(hidden)==1 and hidden[0]['hidden'] is True
   assert sql(ctx+f"select set_wrong_note_review_state('{key}',1,'cccccccc-cccc-cccc-cccc-cccccccccccc',4,'to_review');")=='5'
   assert sql(ctx+"select list_own_wrong_notes('all',null,0,50,null,null,null,'hidden');")=='[]'
   before=sql("select md5(string_agg(row(t.*)::text,'' order by id)) from mock_exam_attempts t;")
   removal=f"select set_wrong_note_review_state('{key}',1,'dddddddd-dddd-dddd-dddd-dddddddddddd',5,'deleted');"
   assert sql(ctx+removal)=='6';assert sql(ctx+removal)=='6'
   assert sql("select md5(string_agg(row(t.*)::text,'' order by id)) from mock_exam_attempts t;")==before
   assert sql(f"select count(*) from wrong_note_review_events where answer_key_version_id='{key}' and question_number=1;")=='0'
   assert sql(f"select count(*) from wrong_note_preserved_answers where answer_key_version_id='{key}' and question_number=1;")=='0'
   assert sql(ctx2+"select count(*) from wrong_note_deletions;")=='0'
   # Replay of a formerly archived attempt cannot resurrect the note.
   sql(f"insert into mock_exam_attempts values('{a1}','{uid}',now()-interval '1 day','{key}','공통',3.5,8);insert into mock_exam_answers values('{a1}',1,'{key}',2,array[3],1.5,false);")
   assert len(json.loads(sql(ctx+"select list_own_wrong_notes('all');")))==1
   sql(ctx+f"delete from mock_exam_attempts where id='{a1}';")
   assert sql(f"select count(*) from wrong_note_preserved_answers where question_number=1;")=='0'
   sql(ctx+call,'WRONG_NOTE_NOT_FOUND')
   # A genuinely new wrong attempt creates a fresh occurrence, not old history.
   sql(f"insert into mock_exam_attempts values('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee','{uid}',now()+interval '1 second','{key}','공통',3.5,8);insert into mock_exam_answers values('eeeeeeee-eeee-eeee-eeee-eeeeeeeeeeee',1,'{key}',2,array[3],1.5,false);")
   new=json.loads(sql(ctx+"select list_own_wrong_notes('all');"))[0];assert new['answered_wrong_count']==1 and new['unanswered_count']==0 and new['review_revision']==6
   # Legacy duplicated suppression IDs are normalized on the next explicit deletion.
   sql(f"update wrong_note_deletions set blocked_attempts=blocked_attempts||blocked_attempts where user_id='{uid}';")
   deletion=f"select set_wrong_note_review_state('{key}',1,'12121212-1212-1212-1212-121212121212',6,'deleted');"
   from concurrent.futures import ThreadPoolExecutor
   with ThreadPoolExecutor(max_workers=2) as pool:
    values=list(pool.map(lambda _:sql(ctx+deletion),range(2)))
   assert values==['7','7']
   assert sql(f"select cardinality(blocked_attempts)=(select count(distinct x) from unnest(blocked_attempts)x) from wrong_note_deletions where user_id='{uid}';")=='t'
   # Key revisions and elective keys retain separate source identity and reviews.
   key2='13131313-1313-1313-1313-131313131313';key3='14141414-1414-1414-1414-141414141414'
   sql(f"insert into exam_questions values('{key2}',1),('{key3}',1);insert into mock_exam_attempts values('15151515-1515-1515-1515-151515151515','{uid}',now()+interval '5 seconds','{key}','공통',3,8),('16161616-1616-1616-1616-161616161616','{uid}',now()+interval '5 seconds','{key}','기하',3,8);insert into mock_exam_answers values('15151515-1515-1515-1515-151515151515',1,'{key2}',2,array[4],3,false),('16161616-1616-1616-1616-161616161616',1,'{key3}',2,array[5],3,false);")
   separated=json.loads(sql(ctx+"select list_own_wrong_notes('all');"));bykey={n['key_id']:n for n in separated}
   assert bykey[key2]['accepted']==[4] and bykey[key3]['accepted']==[5]
   sql(ctx+f"select set_wrong_note_review_state('{key2}',1,'17171717-1717-1717-1717-171717171717',0,'reviewed');")
   assert sql(f"select count(*) from wrong_note_review_events where answer_key_version_id='{key3}';")=='0'
   sql(f"insert into exam_questions select '{key}',n from generate_series(4,68)n;insert into mock_exam_attempts values('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa','{other}',now(),'{key}','공통',0,9);insert into mock_exam_answers select 'aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',n,'{key}',2,array[3],2,false from generate_series(4,68)n;")
   page1=json.loads(sql(ctx2+"select list_own_wrong_notes('all');"));page2=json.loads(sql(ctx2+f"select list_own_wrong_notes('all','{key}',{page1[-1]['number']},50);"))
   assert len(page1)==50 and len(page2)==15 and len({x['number'] for x in page1+page2})==65
   sql(f"insert into account_private.blocked values('{uid}');")
   sql(ctx+"select list_own_wrong_notes('all');",'AUTH_REQUIRED')
   sql(ctx+call,'AUTH_REQUIRED')
   assert sql(ctx+'select count(*) from wrong_note_preserved_answers;')=='0'
   sql(f"delete from auth.users where id='{uid}';")
   assert sql('select count(*) from wrong_note_preserved_answers;')=='0'
   assert sql('select count(*) from wrong_note_deletions;')=='0'
   # Exercise the exact packaged non-destructive stop/resume, not a paraphrase.
   package=R/'supabase/candidates/wrong_note_phase2'
   before_stop=sql("select count(*)||','||(select count(*) from wrong_note_deletions) from wrong_note_review_events;")
   sql((package/'verify.sql').read_text())
   sql((package/'stop.sql').read_text())
   sql(ctx2+"select list_own_wrong_notes('all');",'permission denied')
   assert sql("select count(*)||','||(select count(*) from wrong_note_deletions) from wrong_note_review_events;")==before_stop
   assert sql("select tgenabled from pg_trigger where tgname='wrong_note_preserve';")=='O'
   sql((package/'resume.sql').read_text())
   assert len(json.loads(sql(ctx2+"select list_own_wrong_notes('all');")))==50
   print(f'PASS {checks} SQL assertions: derivation, decimal, all-credit, replay, retry occurrence, CAS, RLS, permissions, source deletion, score preservation')
  finally:run([PG/'pg_ctl','-D',db,'-m','immediate','-w','stop'])
if __name__=='__main__':main()
