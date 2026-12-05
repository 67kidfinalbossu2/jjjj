"""Validate every supplied JPEG/audio byte and the complete original display-frame map."""
from pathlib import Path
import hashlib,json,re,struct
root=Path(__file__).resolve().parent.parent
proof=json.loads((root/'tests/intro-proofs.json').read_text())
pack=(root/'assets/intro/winter-intro.bin').read_bytes()
assert len(pack)==proof['PackBytes'] and hashlib.sha256(pack).hexdigest()==proof['PackSha256']
count=struct.unpack_from('<H',pack,4)[0];assert pack[:4]==b'WSI1'and count==89
sizes=struct.unpack_from('<'+'I'*count,pack,6);position=6+4*count
for size,expected in zip(sizes,proof['Chunks']):
 data=pack[position:position+size];position+=size
 assert size==expected['Bytes']and hashlib.sha256(data).hexdigest()==expected['SHA256']
assert position==len(pack)
source=(root/'modules/ui/entrance.lua').read_text()
frames=[int(x)for x in re.search(r'local FRAME_MAP=\{(.*?)\}',source,re.S)[1].split(',')]
assert frames==proof['FrameMap']and len(frames)==638 and max(frames)==524
assert 'LOADING INTRO'not in source and 'barBg'not in source and 'decodeBase64'not in source
assert "BackgroundTransparency=1,BorderSizePixel=0,Text='Skip',TextColor3=Color3.new(1,1,1)"in source
assert 'UIStroke'not in source
print('PASS all 88 supplied JPEG sheets, audio, 638-slot frame map, removed loading and transparent white Skip')
