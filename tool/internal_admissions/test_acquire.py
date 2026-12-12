import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch
from acquire import acquire
class Response:
 url='https://official.example/doc'
 def __init__(self,data):self.data=data
 def __enter__(self):return self
 def __exit__(self,*args):pass
 def read(self,n):return self.data[:n]
class Acquisition(unittest.TestCase):
 def fetch(self,data,stage='attachment',**kwargs):
  with tempfile.TemporaryDirectory() as d, patch('acquire.urlopen',return_value=Response(data)):
   return acquire(dict(id='fixture',url='https://official.example/doc',source_stage=stage,revision='1',**kwargs),Path(d))
 def test_pdf_hash(self):
  r=self.fetch(b'%PDF-1.7 test','final_pdf');self.assertEqual(r['status'],'PDF_ACQUIRED');self.assertEqual(r['bytes'],13)
 def test_html_not_pdf(self):self.assertEqual(self.fetch(b'<!doctype html><html>error</html>','final_pdf')['status'],'ACQUISITION_FAILED')
 def test_hwp_not_html(self):self.assertEqual(self.fetch(bytes.fromhex('d0cf11e0a1b11ae1'))['status'],'OLE_CONTAINER_ACQUIRED')
 def test_revision_preserved(self):
  r=self.fetch(b'%PDF-1.7',source_sha256='previous',archive_relative='old.pdf',bytes=4)
  self.assertEqual(r['prior_observations'][0]['source_sha256'],'previous')
 def test_bounded(self):self.assertEqual(self.fetch(b'x'*(32*1024*1024+1))['status'],'ACQUISITION_FAILED')

 def test_cache_hash_reuse_and_refresh(self):
  import hashlib
  with tempfile.TemporaryDirectory() as d:
   root=Path(d);(root/'cached.pdf').write_bytes(b'%PDF-1.7 old')
   row=dict(id='fixture',url='https://official.example/doc',source_stage='plan_pdf',source_sha256=hashlib.sha256(b'%PDF-1.7 old').hexdigest(),archive_relative='cached.pdf')
   with patch('acquire.urlopen') as network:
    self.assertEqual(acquire(row,root)['acquisition'],'REUSED_HASH_VERIFIED');network.assert_not_called()
   with patch('acquire.urlopen',return_value=Response(b'%PDF-1.7 new')):
    r=acquire(row,root,refresh=True);self.assertNotEqual(r['source_sha256'],row['source_sha256']);self.assertEqual(len(r['prior_observations']),1)
 def test_hwp_html_error_rejected(self):
  self.assertEqual(self.fetch(b'<html>blocked</html>','attachment_hwp')['status'],'ACQUISITION_FAILED')
