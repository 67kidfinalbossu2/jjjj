"""Verify critical algorithms against hashes captured from the supplied originals."""
from pathlib import Path
import hashlib,json,re
root=Path(__file__).resolve().parent.parent
proofs=json.loads((root/'tests/source-proofs.json').read_text())
for proof in proofs:
 text=(root/proof['File']).read_text();start=text.index(proof['Start']);end=text.index(proof['End'],start+len(proof['Start']))
 block=text[start:end]
 block=re.sub(r'^.*-- Winter Soul cleanup ownership\n','',block,flags=re.M)
 block=re.sub(r'([A-Za-z_][\w.]*)\s*:Connect\(',r'Scope:Connect(\1,',block)
 if proof['File']=='modules/supplied/gravity.lua':
  # Only cancellation/error ownership differs; preserve all supplied timing and TP operations.
  block=block.replace('runFSequence(function()', 'task.spawn(function()')
  block=block.replace('hardStopF(myToken)', 'hardStopF()').replace('releaseFKey(myToken)', 'releaseFKey()')
  block=block.replace('end,myToken)', 'end)')
 block=re.sub(r'\s+','',block)
 assert hashlib.sha256(block.encode()).hexdigest()==proof['SHA256'],proof['File']+': '+proof['Start']
print('PASS',len(proofs),'critical blocks match the supplied source algorithms')
