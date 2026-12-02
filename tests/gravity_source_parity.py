"""Check the complete original Gravity core, with only signal ownership normalized."""
from pathlib import Path
import hashlib, json, re

root = Path(__file__).resolve().parent.parent
source = (root / 'modules/supplied/gravity.lua').read_text()
for proof in json.loads((root / 'tests/gravity-original-proofs.json').read_text()):
    start = source.index(proof['Start'])
    end = source.index(proof['End'], start)
    if proof['IncludeEnd']:
        end += len(proof['End'])
    block = re.sub(r'Scope:Connect\(([^,\n]+),', r'\1:Connect(', source[start:end])
    block = re.sub(r'\s+', '', block)
    assert hashlib.sha256(block.encode()).hexdigest() == proof['SHA256'], proof['Start']
assert 'runFSequence' not in source
assert source.index('local destination=') > source.index('getgenv().GravityTpLoopConn = mainLoopConn')
assert 'PostTpLockDuration = 0.08' in source
print('PASS complete original Gravity helpers, F sequence, target/hop logic and Heartbeat loop')
