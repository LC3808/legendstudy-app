"""Delta-only isolated PG17 test; no DSN, credentials, or production writes."""
import hashlib
import json
import unittest
from pathlib import Path
import calendar_test as base
ROOT=Path(__file__).resolve().parents[2]
OUT=ROOT/'supabase/candidates/internal_admissions_calendar_20261212'
OWNER=base.OWNER
class CalendarSync(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        base.ExistingSql.setUpClass()
        cls.db=base.ExistingSql
        old=(ROOT/'supabase/migrations/20261111103058_task04c_home_configuration.sql').read_text()
        # Existing Home table/RPC fixture only; skip old first-install lifecycle preflight.
        cls.db.sql(old[old.index('create table public.home_configuration_revisions'):])
        cls.db.sql(f"insert into auth.users(id)values('{OWNER}'),('{base.OTHER}') on conflict do nothing;")
        cls.before=cls.db.sql("select md5(string_agg(pg_get_functiondef(oid),'|' order by oid)) from pg_proc where proname in ('my_admission_day_events','my_admission_day_event_action','my_set_primary_day_target');")
        cls.db.sql((OUT/'calendar-sync-install.sql').read_text())
    @classmethod
    def tearDownClass(cls):base.ExistingSql.tearDownClass()
    def read(self,owner=OWNER):
        raw=self.db.sql('select public.my_home_configuration();',owner)
        return json.loads(raw) if raw else None
    def save(self,config,revision,owner=OWNER):
        return json.loads(self.db.sql(f"select public.save_my_home_configuration({base.literal(config)},{revision});",owner))
    def test_delta(self):
        cfg={'config_version':1,'cards':[{'card_id':'dday','visible':True,'display_order':0}]}
        r=self.save(cfg,0)
        self.assertIsNone(r['calendar_preferences'])
        def change(kind,id,value,revision=None):
            now=self.read()
            return self.save({**cfg,'calendar_change':{'kind':kind,'id':id,'value':value}},now['revision'] if revision is None else revision)
        school={'AA_YMD':'20261214','EVENT_NM':'기말고사','ATPT_OFCDC_SC_CODE':'B10','SD_SCHUL_CODE':'7010057'}
        r=change('school_pin','school:example',school)
        rev=r['revision'];self.assertEqual(self.read()['calendar_preferences']['pins']['school:example'],school)
        # Response loss retry is idempotent even with the earlier revision.
        self.assertEqual(change('school_pin','school:example',school,rev-1)['revision'],rev)
        with self.assertRaisesRegex(RuntimeError,'Configuration changed'):change('exam_pin','evaluation-2026-06-04',True,rev-1)
        r=change('exam_pin','evaluation-2026-06-04',True)
        self.assertIn('school:example',r['calendar_preferences']['pins'])
        r=change('hide','csat-2028',True)
        r=change('exam_pin','evaluation-2026-06-04',False)
        self.assertEqual(r['calendar_preferences']['examPins'],[])
        self.assertEqual(r['calendar_preferences']['hidden'],['csat-2028'])
        # Old Home client preserves calendar while changing only cards.
        newcfg={'config_version':1,'cards':[]}
        r=self.save(newcfg,r['revision'])
        self.assertEqual(r['calendar_preferences']['hidden'],['csat-2028'])
        # Calendar client stale layout cannot restore old cards.
        r=change('hide','csat-2028',False)
        self.assertEqual(r['cards'],[])
        r=change('school_pin','school:example',None)
        self.assertEqual(r['calendar_preferences']['pins'],{})
        # Old device import cannot resurrect choices already removed on server.
        r=change('import','',{'hidden':['csat-2028'],'pins':{},'examPins':[]})
        self.assertEqual(r['calendar_preferences']['hidden'],[])
        self.assertIsNone(self.read(base.OTHER))
        for kind,value in [('hide','true'),('school_pin',[])]:
            with self.assertRaises(RuntimeError):change(kind,'bad',value)
        with self.assertRaises(RuntimeError):
            self.save({**cfg,'calendar_change':{'kind':'import','value':{'pins':[]}}},0,base.OTHER)
        with self.assertRaises(RuntimeError):
            self.db.sql('set role anon;select public.my_home_configuration();')
        with self.assertRaises(RuntimeError):
            self.db.sql('select * from home_configuration_revisions;',OWNER)
        self.assertEqual(self.before,self.db.sql("select md5(string_agg(pg_get_functiondef(oid),'|' order by oid)) from pg_proc where proname in ('my_admission_day_events','my_admission_day_event_action','my_set_primary_day_target');"))
        # No school/exam choice creates a personal or admission D-Day.
        self.assertEqual(self.db.sql('select count(*) from day_targets;'),'0')
        self.db.sql(f"delete from auth.users where id='{OWNER}';")
        self.assertEqual(self.db.sql(f"select count(*) from home_configuration_revisions where user_id='{OWNER}';"),'0')
        # Rollback preserves source history/column, restores exact original RPCs.
        self.db.sql((OUT/'calendar-sync-rollback.sql').read_text())
        self.assertEqual(self.db.sql("select md5(pg_get_functiondef('public.my_home_configuration()'::regprocedure));"),'dd86b20e7ef547a061a67459f6252083')
        self.assertEqual(self.db.sql("select md5(pg_get_functiondef('public.save_my_home_configuration(jsonb,bigint)'::regprocedure));"),'12d3286751b7bc9f11bdc1c9f2e0ff9e')
if __name__=='__main__':
    result=unittest.TextTestRunner(verbosity=2).run(unittest.defaultTestLoader.loadTestsFromTestCase(CalendarSync))
    (OUT/'calendar-sync-test-result.json').write_text(json.dumps({'status':'PASS' if result.wasSuccessful() else 'FAIL','tests':result.testsRun,'production_writes':0,'scope':'delta-only isolated PG17; synthetic accounts; deployed-equivalent Home and admission RPCs','sha256':{p.name:hashlib.sha256(p.read_bytes()).hexdigest() for p in OUT.glob('calendar-sync-*.sql')}},indent=2)+'\n')
    raise SystemExit(not result.wasSuccessful())
