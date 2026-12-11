import json
from pathlib import Path
repo=Path(__file__).resolve().parents[3]
s=(repo/'tool/test_wrong_note_phase2_sql.py').read_text().replace("R=Path(__file__).resolve().parents[1]",'R=Path('+repr(str(repo))+')')
snapshot=json.loads(Path(__file__).with_name('production-contract-snapshot.json').read_text());x=snapshot['extra'];meta=snapshot['schema']
# Existing synthetic flow with real production answer-delete guard and exact
# read column grants. Other insert-time trigger dependencies are not cloned.
extra=next(f['definition'] for f in x['trigger_functions'] if f['name']=='scoring_answer_guard')
extra+=';\ncreate trigger scoring_answer_guard before delete or update on mock_exam_answers for each row execute function scoring_answer_guard();'
# Apply only columns present in the existing synthetic fixture; verify the
# actual source columns consumed by the candidate are in live ACL independently.
for table in ['mock_exam_attempts','mock_exam_answers']:
 cols={c['column'] for c in meta['columns'] if c['table']==table}
 # Existing test table is a subset; preserve that exact test footprint.
 used={'mock_exam_attempts':['id','user_id','submitted_at','exam_subject_id','paper_variant','raw_score','grade'],'mock_exam_answers':['attempt_id','question_number','answer_key_version_id','submitted_answer','accepted_answers_snapshot','points_snapshot','is_correct']}[table]
 granted={c['column_name'] for c in x['preflight']['column_grants'] if c['table_name']==table and c['privilege_type']=='SELECT' and c['grantee']=='authenticated'}
 assert set(used)<=cols and set(used)<=granted
 extra+='\nrevoke select on '+table+' from authenticated;grant select('+','.join(used)+') on '+table+' to authenticated;'
s=s.replace("   sql((R/'supabase/candidates/wrong_note_phase2/candidate.sql').read_text())",'   sql('+repr(extra)+')\n   sql((R/\'supabase/candidates/wrong_note_phase2/candidate.sql\').read_text())')
exec(compile(s,'contract-aware-existing-runner','exec'),{'__name__':'__main__','__file__':str(repo/'tool/test_wrong_note_phase2_sql.py')})
