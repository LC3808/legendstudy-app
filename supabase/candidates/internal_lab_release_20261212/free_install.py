"""Derive the free APP93 transaction without school materials or Storage changes."""
from pathlib import Path

root = Path(__file__).resolve().parent
sql, school = (root/'install.sql').read_text().split('-- SOURCE: supabase/candidates/school_exams_phase1/candidate.sql')
controls = (root/'runtime_controls.sql').read_text()
assert controls in school
first, rest = controls.split('-- A helper appearing in Storage')
controls = first + '-- Capture only allowlisted' + rest.split('-- Capture only allowlisted')[1]
controls = controls.replace("when n like 'school_exam_%' then 'school_exams'", "").replace(",'school_exam_begin_upload','school_exam_finish_upload','school_exam_withdraw'", "").replace('patched<>12','patched<>9')
controls = controls.replace(" ('school_exams',array", " ('school_exams',array['phase2_not_released']::text[] || array")
post = (root/'20-postflight.sql').read_text()
post = '\n'.join(s for s in post.splitlines() if 'storage.buckets' not in s and 'storage.objects' not in s)
result = sql + controls + '\n' + post + "\nnotify pgrst, 'reload schema';\ncommit;\n"
assert 'patched<>9' in result and 'create table public.school_' not in result and 'on storage.objects' not in result
print(result)
