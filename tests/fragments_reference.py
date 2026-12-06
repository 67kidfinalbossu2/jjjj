"""The requested Fragments URL retains its supplied farming algorithms under Winter's UI."""
from pathlib import Path
import re,json,hashlib
root=Path(__file__).resolve().parent.parent
proof=json.loads((root/'tests/fragments-reference.json').read_text())
reference=(root/'references/tiki-kaitun-v3.luau').read_text()
production=(root/'modules/supplied/tiki.lua').read_text()
assert hashlib.sha256(reference.encode()).hexdigest()==proof['referenceSHA256']
for item in proof['blocks']:
    def block(source):
        match=re.search(r'local function '+item['function']+r'\(',source)
        assert match,item['function']
        rest=source[match.start():]
        end=re.search(r'\nlocal (?:function |[A-Za-z_]\w*\s*=)',rest[1:])
        return rest[:end.start()+1] if end else rest
    supplied,adapted=block(reference),block(production)
    assert supplied==adapted,item['function']
    assert hashlib.sha256(adapted.encode()).hexdigest()==item['sha256']
assert len(proof['blocks'])==8
print('PASS eight Fragments farming/attack/protection/maintenance algorithms match the requested ProjectSpooky source')
