import importlib.util,sys,tempfile,shutil,json
from pathlib import Path
R=Path(__file__).resolve().parents[1]
with tempfile.TemporaryDirectory(prefix='app90-generator-regression-')as td:
 T=Path(td)
 for label,source,pkg,policy in [('46','verified_publish_subset.json','20261206','verified_key_policy_payload.json'),('86','verified_union_subset.json','final_20261206','verified_key_policy_payload_final.json')]:
  spec=importlib.util.spec_from_file_location('ans'+label,R/'tool/build_app90_answer_sql.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);out=T/('a'+label);m.build('data/mock_expansion/app90_answers_20261206/'+source,str(out))
  old=R/('supabase/candidates/app90_answers_'+pkg)
  for f in out.glob('*.sql'):assert f.read_bytes()==(old/f.name).read_bytes(),(label,f.name)
  assert json.loads((out/'payload.json').read_text())==json.loads((old/'payload.json').read_text())
  spec=importlib.util.spec_from_file_location('pol'+label,R/'tool/build_app90_new_key_policies.py');m=importlib.util.module_from_spec(spec);spec.loader.exec_module(m);m.D=T/('d'+label);shutil.copytree(R/'data/mock_expansion/app90_cutoffs_20261206',m.D);po=T/('p'+label)
  sys.argv=['regression','--input',str(R/'data/mock_expansion/app90_answers_20261206'/source),'--answer-package',str(out),'--output',str(po),'--policy-file',str(m.D/policy)];m.main()
  assert(m.D/policy).read_bytes()==(R/'data/mock_expansion/app90_cutoffs_20261206'/policy).read_bytes(),('policy',label)
  old=R/('supabase/candidates/app90_cutoffs_'+pkg)
  for f in po.glob('*.sql'):assert f.read_bytes()==(old/f.name).read_bytes(),('policy sql',label,f.name)
 print('PASS frozen46 and frozen86 answer SQL/payload and grade SQL/payload byte preservation')
