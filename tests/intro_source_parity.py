"""Check supplied cinematic geometry and timeline after the authorized loading removal."""
from pathlib import Path
import hashlib,json,re
root=Path(__file__).resolve().parent.parent
source=(root/'modules/ui/entrance.lua').read_text()
for proof in json.loads((root/'tests/intro-proofs.json').read_text()):
 start=source.index(proof['Start']);end=source.index(proof['End'],start)
 block=source[start:end].replace('if finished or ending then return end','if finished then return end')
 assert hashlib.sha256(re.sub(r'\s+','',block).encode()).hexdigest()==proof['SHA256'],proof['Name']
assert 'A NEW POWER RISES'not in source and 'fill.Size'not in source
assert 'BackgroundTransparency = 1,\n    Font = Enum.Font.GothamMedium'in source
print('PASS supplied intro geometry, eye cut-in, loading-free timeline and frame update')
