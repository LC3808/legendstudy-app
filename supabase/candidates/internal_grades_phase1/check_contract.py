"""Check executable route/argument/ref parity without claiming full OpenAPI schema validation."""
import importlib.util
import json
from pathlib import Path
HERE=Path(__file__).resolve().parent
ROOT=HERE.parents[2]
spec=importlib.util.spec_from_file_location('review_server',ROOT/'tool/internal_lab_review/server.py')
server=importlib.util.module_from_spec(spec);spec.loader.exec_module(server)
api=json.loads((HERE/'openapi.json').read_text())
assert api['openapi']=='3.1.0' and api['servers']==[]
assert set(api['paths'])=={'/rpc/'+name for name in server.RPCS}
for name,args in server.RPCS.items():
 operation=api['paths']['/rpc/'+name]['post']
 body=operation['requestBody']['content']['application/json']['schema']
 assert set(body['required'])==set(body['properties'])==set(args),name
 assert 'create function public.'+name+'(' in (HERE/'candidate.sql').read_text(),name
refs=[]
def visit(value):
 if isinstance(value,dict):
  if '$ref' in value:
   path=value['$ref'].split('/');node=api
   assert path.pop(0)=='#'
   for key in path: node=node[key]
   refs.append(value['$ref'])
  for child in value.values():visit(child)
 elif isinstance(value,list):
  for child in value:visit(child)
visit(api)
print(json.dumps({'status':'PASS','rpc_routes':len(server.RPCS),'resolved_refs':len(refs),'scope':'JSON parse, internal refs, executable RPC/HTTP argument parity; not full external OpenAPI certification'}))
