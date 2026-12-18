"""Offline trusted-byte inspection. This tool never uploads, publishes or calls AI."""
from pathlib import Path
import hashlib, argparse, json

def inspect(path):
 p=Path(path); size=p.stat().st_size
 if not 0<size<=20971520: raise ValueError('FILE_SIZE')
 b=p.read_bytes(); digest=hashlib.sha256(b).hexdigest()
 if b.startswith(b'%PDF-'):
  import fitz
  with fitz.open(p) as d:
   if d.needs_pass or d.is_encrypted or not 0<len(d)<=40:raise ValueError('PDF_INVALID')
   for page in d:
    if page.rect.width*page.rect.height>40000000:raise ValueError('PAGE_SIZE')
   pages=len(d); mime='application/pdf'
 elif b.startswith(b'\x89PNG\r\n\x1a\n') or b.startswith(b'\xff\xd8\xff'):
  from PIL import Image
  with Image.open(p) as image:
   if image.width*image.height>40000000:raise ValueError('PIXEL_LIMIT')
   mime='image/jpeg' if image.format=='MPO' and b.startswith(b'\xff\xd8\xff') else Image.MIME[image.format];image.verify()
  pages=1
 else: raise ValueError('UNSUPPORTED_CONTENT')
 return dict(sha256=digest,size=size,mime=mime,page_count=pages,byte_validation='PASS',privacy_review='PENDING',rights_review='PENDING',publication_allowed=False)
if __name__=='__main__':
 parser=argparse.ArgumentParser();parser.add_argument('path');args=parser.parse_args();print(json.dumps(inspect(args.path)))
