"""Check the complete original Gravity core, with signal ownership and token-safe stop callbacks normalized."""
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
    block = block.replace('    local stopToken = fSequenceToken\n', '')
    for delay in ('0.02', '0.06'):
        block = block.replace('task.delay('+delay+', function() if fSequenceToken == stopToken then releaseFKey() end end)', 'task.delay('+delay+', releaseFKey)')
    block = block.replace('CFrame.lookAt(dest, targetPos, Vector3.new(0, 0, -1))', 'CFrame.lookAt(dest, targetPos)')
    block = re.sub(r'\s+', '', block)
    assert hashlib.sha256(block.encode()).hexdigest() == proof['SHA256'], proof['Start']
assert 'runFSequence' not in source
assert source.index('local destination=') > source.index('getgenv().GravityTpLoopConn = mainLoopConn')
assert 'PostTpLockDuration = 0.08' in source
assert 'CFrame.lookAt(dest, targetPos, Vector3.new(0, 0, -1))' in source
assert source.count('if fSequenceToken == stopToken then releaseFKey() end')==2
print('PASS original Gravity F sequence and loop; ownership, token-safe stop cleanup and vertical up-vector correction normalized')
