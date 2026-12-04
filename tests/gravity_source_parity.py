"""Check the current native protocol against the subsequently supplied RJR source."""
from pathlib import Path
root=Path(__file__).resolve().parent.parent
source=(root/'modules/supplied/gravity.lua').read_text()
assert "table.pack('F', true, goal, aim or goal.Position, true)" in source
assert "table.pack('F', session.Root.CFrame)" in source
assert "remote.Name == ''" in source and "not session.Pending[remote]" in source
assert "flight:IsA('BoolValue')" in source and "s.Flight.Value" in source
assert "FCooldown = 4" in source
assert 'SendKeyEvent' not in source and 'PostTpHoldTime' not in source
assert 'root.CFrame =' not in source, 'Position must come from the native cast, not a bare client jump'
assert "widget:Destroy(); widget = nil" in source
print('PASS supplied RJR native Gravity activation/exit protocol, InFlight, coalescing, recovery and UI lifecycle')
