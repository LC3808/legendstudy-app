#!/usr/bin/env python3
"""Summarize saved dry_run JSON pages only; no DB access or writes.
Reads one JSON object or an array of paginated objects from stdin.
Unknown historical threshold dates remain unknown; never substitute award time.
"""
import json,sys,collections
pages=json.load(sys.stdin);pages=pages if isinstance(pages,list)else[pages]
if len({(p['cutoff'],p['rule_version'])for p in pages})!=1:raise SystemExit('All pages require identical cutoff and rule_version')
users={};badges=collections.Counter();grades=collections.Counter();already=unknown=0;distribution=collections.Counter()
for page in pages:
 for item in page['items']:
  if item['user_id']in users:raise SystemExit('Duplicate user page; use next_after keyset and one fixed cutoff/version')
  users[item['user_id']]=item
for item in users.values():
 if item.get('status')!='SOURCE_INVALID':distribution[str(sum(not a['already_awarded']for a in item['suggestions']))]+=1
 for award in item['suggestions']:
  already+=bool(award['already_awarded'])
  if not award['already_awarded']:
   badges[award['badge_key']]+=1;grades[award['grade']]+=1
   unknown+=award.get('achieved_at')is None
print(json.dumps({'users':len(users),'evaluated_users':sum(distribution.values()),'user_new_award_count_distribution':dict(distribution),'proposed_new_awards':sum(badges.values()),'per_badge':dict(badges),'per_grade':dict(grades),'already_awarded':already,'unknown_achieved_at':unknown,'source_invalid_users':sum(i.get('status')=='SOURCE_INVALID'for i in users.values()),'explicitly_excluded_records':sum(i.get('excluded_records',0)for i in users.values()),'incomplete_study_records':sum(i.get('incomplete_study_records',0)for i in users.values()),'invalid_study_bounds':sum(i.get('invalid_study_bounds',0)for i in users.values()),'production_applied':False},ensure_ascii=False,indent=2))
