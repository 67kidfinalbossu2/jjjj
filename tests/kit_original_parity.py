"""Original Kit hunt/attack behavior is protected independently of Gravity."""
from pathlib import Path
import hashlib,json,runpy,re
root=Path(__file__).resolve().parent.parent
original=(root/'standalone/kit-source/OriginalCore.luau').read_text()
proof=json.loads((root/'tests/kit-original-proofs.json').read_text())
assert hashlib.sha256(original.encode()).hexdigest()==proof['OriginalCoreSHA256']
production=(root/'modules/supplied/bounty.lua').read_text()
# The complete generated module must equal the documented integration of the archived original.
assert runpy.run_path(str(root/'standalone/kit-source/build.py'))['build']()==production
# The requested ten-second post-kill policy wraps original functions, without rewriting them.
comparison=re.sub(r'-- Winter Soul Kit post-kill policy BEGIN.*?-- Winter Soul Kit post-kill policy END\n', '', production, flags=re.S)
comparison=re.sub(r'-- Winter Soul target recovery BEGIN.*?-- Winter Soul target recovery END\n', '', comparison, flags=re.S)
comparison=re.sub(r'-- Winter Soul water guard BEGIN.*?-- Winter Soul water guard END\n', '', comparison, flags=re.S)
comparison=re.sub(r'-- Winter Soul optional target policy BEGIN.*?-- Winter Soul optional target policy END\n', '', comparison, flags=re.S)
spans=[
 ('local function getPlayerBounty(', 'local function inCombat('),
 ('local function inCombat(', 'local function cleanupMovement('),
 ('local function cleanupMovement(', 'local v4Last ='),
 ('local function enablePvP(', 'local teleportBootstrapQueued=false'),
 ('local function cancelServerHop(', 'local function stopAutoBounty('),
 ('getgenv().AB_Start =', 'local sessionTracker='),
 ('local kitOneShot=(function()', 'local controller='),
]
for start,end in spans:
 def block(source):
  a=source.index(start);b=source.index(end,a)
  # A forward declaration lets Stop release passive Anti Seat ownership.
  return source[a:b].removesuffix('local antiSeat\n')
 assert block(original).rstrip()==block(comparison).rstrip(),start
assert 'driver' not in production
def between(source,start,end):
 a=source.index(start);return source[a:source.index(end,a)].rstrip()
assert between(original,'local v4Last =','local instLast =')==between(production,'local v4Last =','local instLast =')
assert between(original,'local previousV4Activation=','local function refreshSkillKeepers()')==between(production,'local previousV4Activation=','local originalV4Request=')
print('PASS archived original digest, deterministic integration, original target/range checks, hunt/scan/hop/retreat/tween and both attack modes')
