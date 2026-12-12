#!/usr/bin/env python3
"""Generate review-only Owner SQL packet from exact existing source files.
Every execution unit is inside a block comment: executing the whole packet is inert.
Copy only the source between BEGIN/END SOURCE markers, one approved unit at a time.
"""
from pathlib import Path
import hashlib,json
base=Path(__file__).resolve().parent
units=[('01','preflight.sql','READ ONLY: objects absent, exact source/ACL baseline match; otherwise STOP.'),('02','20261201130901_badge_engine_candidate.sql','SEPARATE OWNER APPROVAL: initial install, disabled; Owner policy approved; no schedule.'),('03','verify.sql','READ ONLY: disabled/false/NULL; Catalog25, eligible24,HOLD1; zero awards; RLS/ACL correct.'),('04','notification-extension.sql','SEPARATE OWNER APPROVAL: additive enums only; original constraint hash mismatch => STOP.'),('05','attach-events.sql','SEPARATE OWNER APPROVAL: attaches queue hooks only while disabled; no activation.'),('06','rollback.sql','EMERGENCY ONLY: stop executor first; gate off, detach hooks, preserve all records.'),('07','reapply.sql','REAPPLY ONLY: verify retained function hashes/source manifest; no initial CREATE rerun; stays off.')]
header='''-- OWNER REVIEW PACKET — 2026-12-02 — NOT AN EXECUTABLE BATCH.
-- All SQL below is commented intentionally. Copy ONE BEGIN SOURCE / END SOURCE body.
-- Do not copy the surrounding /* */ markers. Never run install and rollback together.
-- Existing validated source SQL is included byte-for-byte; policy approval/activation,
-- scheduler, Worker deployment, backfill grants and production dry-run are NOT included.
-- Owner approval required before any mutating unit. No automatic policy promotion.
'''
chunks=[header];manifest=[]
for number,name,note in units:
 raw=(base/name).read_bytes();text=raw.decode();digest=hashlib.sha256(raw).hexdigest()
 chunks.append(f'\n/* UNIT {number}: {name}\n{note}\nSHA256 {digest}\nBEGIN SOURCE {number}\n'+text+f'END SOURCE {number}\n*/\n')
 manifest.append({'unit':number,'source':name,'sha256':digest,'bytes':len(raw)})
packet=''.join(chunks);(base/'owner-package.sql').write_text(packet)
(base/'owner-package-manifest.json').write_text(json.dumps({'status':'OWNER_APPROVED_OFF_INSTALL_20261207','execution':'copy-one-source-unit','units':manifest},indent=2)+'\n')
# Verify exact extraction, not whitespace-normalized SQL.
for unit in manifest:
 extracted=packet.split('BEGIN SOURCE '+unit['unit']+'\n',1)[1].split('END SOURCE '+unit['unit']+'\n',1)[0].encode()
 assert extracted==(base/unit['source']).read_bytes()
print('PASS exact 7 source units; whole packet contains comments only')
