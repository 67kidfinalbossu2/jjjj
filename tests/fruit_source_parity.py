"""Compare entire fruit bodies to supplied sources after ownership-only normalization."""
from pathlib import Path
import hashlib,re
EXPECTED = {'fruit_storage': '81a89dbea4007445831fded91d85e2d57861073e48681593f1e842eaaa9458d5', 'fruit_gacha': '1b86bd839384bedb671eee982b184621c8022e115f03ed476887c16f2281cec1'}
for name,digest in EXPECTED.items():
    source=Path('modules/supplied/'+name+'.lua').read_text().split('\nlocal api = {}')[0]
    source=source.split('\n',1)[1].replace('Scope:New(', 'Instance.new(')
    source=re.sub(r'Scope:Connect\(([^,\n]+),',r'\1:Connect(',source)
    source=source.replace('gui.Enabled = false','gui:Destroy()')
    assert hashlib.sha256(source.strip().encode()).hexdigest()==digest,name+' differs from the supplied original'
    assert 'Equip visual fruit'not in source and 'Eat visual fruit'not in source
print('PASS both complete original fruit script bodies match after ownership/reopen normalization')
