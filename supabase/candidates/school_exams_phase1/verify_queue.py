"""Exercise polling with the existing isolated harness (no provider or scan)."""
from threading import Event
import psycopg
from digital_queue import pending, serve


def check(folder, port):
    def connect():
        return psycopg.connect(host=folder,port=port,user='postgres',dbname='postgres',autocommit=True)
    with connect() as db:
        assert not pending(db)
        db.execute("set role authenticated")
        db.execute("select set_config('request.uid','00000000-0000-0000-0000-000000000001',false)")
        assert db.execute('select school_exam_private_versions(gen_random_uuid())').fetchone()[0] == []
    class Stop(Event):
        def wait(self, interval):
            self.set()
    stop = Stop()
    serve(connect, None, None, None, None, stop, None)
    assert stop.is_set()
