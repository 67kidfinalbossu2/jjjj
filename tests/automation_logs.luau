local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local w=rt:Run(fs.readFile('WinterSoul.lua')):CreateWindow({Images={}})
local page=w:CreateTab({Name='Logs'});local view=page:CreateAutomationLog({Channel='tiki'})
local tiki={Config={Enabled=false},State={Phase='Idle',LastError='None',BossDefeats=0}}
tiki.SetEnabled=function(v)tiki.Config.Enabled=v end
local dstate={Running=false,Room=1,Target='None',Recovering=false}
local dungeon={SetEnabled=function(v)dstate.Running=v end,GetLogStatus=function()return dstate end}
local bounty={Start=function()end,Stop=function()end}
local runtime={Load=function(_,path)return assert(({['modules/supplied/tiki.lua']=tiki,['modules/supplied/dungeon.lua']=dungeon,['modules/supplied/bounty.lua']=bounty})[path],path)end}
local features=rt:Run(fs.readFile('FeatureRuntime.lua'))(runtime,w,{})
features:Invoke({}, {Feature='tiki',Key='enabled'},true);e.advance(1.1)
assert(#w:GetAutomationLogs('tiki')>=3 and view.Content.Text:find('Phase: Idle',1,true))
tiki.State.Phase='Fighting';tiki.State.Target={Name='Isle Outlaw'};tiki.State.LastError='Request failed https://discord.com/api/webhooks/123/private-token';e.advance(1.1)
assert(view.Content.Text:find('Phase: Fighting',1,true)and view.Content.Text:find('Target: Isle Outlaw',1,true))
assert(view.Content.Text:find('[URL]',1,true)and not view.Content.Text:find('private-token',1,true))
features:Invoke({}, {Feature='dungeon',Key='enabled'},true)
local tikiCount=#w:GetAutomationLogs('tiki');assert(not tiki.Config.Enabled and dstate.Running)
e.advance(1.1);assert(#w:GetAutomationLogs('tiki')==tikiCount,'Stopped monitors must not keep emitting')
dstate.Room=5;dstate.Target='Ancient Beast';e.advance(1.1)
local entries=w:GetAutomationLogs('dungeon');local all='';for _,entry in ipairs(entries)do all..=entry.Message..'\n'end
assert(all:find('Room: 5',1,true)and all:find('Target: Ancient Beast',1,true))
features:Invoke({}, {Feature='dungeon',Key='enabled'},false)
w:LogAutomation('tiki','INFO','Repeated');w:LogAutomation('tiki','INFO','Repeated');assert(w:GetAutomationLogs('tiki')[#w:GetAutomationLogs('tiki')].Count==2)
for i=1,110 do w:LogAutomation('tiki','INFO','Step '..i)end
assert(#w:GetAutomationLogs('tiki')==100 and w:GetAutomationLogs('tiki')[1].Message=='Step 11')
local scope=rt:Run(fs.readFile('Scope.lua')).new();scope.OnError=function(message)w:LogAutomation('dungeon','ERROR',message)end
scope.Task.spawn(function()error('Worker failed')end)
assert(w:GetAutomationLogs('dungeon')[#w:GetAutomationLogs('dungeon')].Level=='ERROR')
page.Scroll:FindFirstChild('Clear logs',true).Activated:Fire();assert(#w:GetAutomationLogs('tiki')==0 and view.Content.Text=='No activity yet.')
scope:Destroy();w:Destroy();e.advance(5);assert(rt:CountInputListeners()==0)
print('PASS native activity panels, changed-state monitoring, handoff/stop, bounded deduplication, error capture, URL redaction and clear')
