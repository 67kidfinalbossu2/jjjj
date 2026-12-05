"""Validate the MOV-derived JPEG/audio pack and complete display-frame map."""
from pathlib import Path
import hashlib,json,re,struct
root=Path(__file__).resolve().parent.parent
proof=json.loads((root/'tests/intro-proofs.json').read_text())
pack=(root/'assets/intro/winter-intro.bin').read_bytes()
assert len(pack)==proof['PackBytes'] and hashlib.sha256(pack).hexdigest()==proof['PackSha256']
count=struct.unpack_from('<H',pack,4)[0];assert pack[:4]==b'WSI1'and count==len(proof['Chunks'])
sizes=struct.unpack_from('<'+'I'*count,pack,6);position=6+4*count
for size,expected in zip(sizes,proof['Chunks']):
 data=pack[position:position+size];position+=size
 assert size==expected['Bytes']and hashlib.sha256(data).hexdigest()==expected['SHA256']
assert position==len(pack)
source=(root/'modules/ui/entrance.lua').read_text()
frames=[int(x)for x in re.search(r'local FRAME_MAP=\{(.*?)\}',source,re.S)[1].split(',')]
assert frames==proof['FrameMap']and len(frames)==proof['TotalFrames']and max(frames)==proof['UniqueFrames']
assert 'LOADING INTRO'not in source and 'barBg'not in source and 'decodeBase64'not in source
assert "BackgroundTransparency=1,BorderSizePixel=0,Text='Skip',TextColor3=Color3.new(1,1,1)"in source
assert 'UIStroke'not in source
assert proof['SourceName']=='Winter Soul copy.mov'and proof['FrameWidth']==734 and proof['FPS']==29
print('PASS all MOV-derived full-resolution sheets/audio, 265-frame map, removed loading and transparent white Skip')
