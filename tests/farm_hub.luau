local Runtime=require('./runtime');local fs,luau=require('@lune/fs'),require('@lune/luau')
local rt=Runtime.new();local e=rt.Env;local S=rt.Services;local p=S.Players.LocalPlayer
local function obj(k,n,parent)local v=e.Instance.new(k,parent);v.Name=n;return v end
local c=obj('Model','Character',S.Workspace);p.Character=c
local h=obj('Humanoid','Humanoid',c);h.Health=100;h.EquipTool=function(_,t)for _,old in ipairs(c:GetChildren())do if old:IsA('Tool')then old.Parent=p:FindFirstChildOfClass('Backpack')end end;t.Parent=c end
local root=obj('Part','HumanoidRootPart',c);root.CFrame=e.CFrame.new(0,30,0);root.CanCollide=true
local bag=obj('Backpack','Backpack',p);local melee=obj('Tool','Melee',bag);melee.ToolTip='Melee';melee.Activate=function()end
local fruit=obj('Tool','Dragon-Dragon',bag);fruit.ToolTip='Blox Fruit';fruit.Activate=function()end
local gun=obj('Tool','Soul Guitar',bag);gun.ToolTip='Gun';gun.Activate=function()end
local d=obj('Folder','Data',p);local pts=obj('IntValue','Points',d);pts.Value=10
local enemies=obj('Folder','Enemies',S.Workspace);local target=obj('Model','Demonic Soul [Lv. 2025]',enemies)
local th=obj('Humanoid','Humanoid',target);th.Health=100;th.MaxHealth=100
local tr=obj('Part','HumanoidRootPart',target);tr.CFrame=e.CFrame.new(15,30,0)
S.Players.GetPlayerFromCharacter=function()end
local rem=obj('Folder','Remotes',S.ReplicatedStorage);local rf=obj('RemoteFunction','CommF_',rem);local packets={}
rf.InvokeServer=function(_,...)local args=table.pack(...);packets[#packets+1]=args;if args[1]=='AddPoint'then pts.Value-=args[3]end;return{}end
local summons=0;e.fireclickdetector=function()summons+=1 end
local scope=rt:Run(fs.readFile('Scope.lua'));local Soul=rt:Run(fs.readFile('WinterSoul.lua'));local catalog=rt:Run(fs.readFile('FarmCatalog.lua'))(rt:Run(fs.readFile('MonodyCatalog.lua')))
local modes=rt:Run(fs.readFile('Modes.lua'));catalog=modes.Catalog(catalog,'farm')
local w=rt:Run(fs.readFile('Monody.lua'))(Soul,{},catalog,function(window)
 return rt:Run(fs.readFile('MonodyRuntime.lua'))(window,{Folder='.',Read=fs.readFile,BaseEnvironment=e,Scope=scope,Capture=rt:Run(fs.readFile('Capture.lua')),ModuleInfo=rt:Run(fs.readFile('ModuleInfo.lua')),Compile=function(source,name,env)local all=table.clone(e);for k,v in pairs(env)do all[k]=v end;return luau.load(source,{debugName=name,environment=all})end})
end,{})
e.advance(3.2)
assert(#w.Pages==21 and w.Pages[2].Name=='Level Farm','Farm must be a full multi-page hub')
assert(w.Pages[18].Name=='Tiki Kaitun'and w.Pages[19].Name=='Dungeons','Tiki and Dungeons must be placed near the end')
for _,page in ipairs(w.Pages)do w:EnsurePage(page.Name)end
local control=w:ResolveControl('Auto farm');w:ResolveControl('Farm method'):Set('Nearest NPCs')
local farm=w.MonodyRuntime:Load('modules/farm/farm_controller.lua')
for _=1,3 do control:Set(true);assert(control:Get()and farm.Enabled,'Starting Farm must not reset its own switch');control:Set(false);assert(not control:Get()and not farm.Enabled,'Off must stop the worker')end
local widget=w:CreateWidget({Id='FarmTest',Label='Farm',Type='Toggle',Control=control})
widget:Set(true);assert(control:Get()and farm.Enabled);widget:Set(false);assert(not control:Get()and not farm.Enabled,'Floating Off must also stop Farm')
w:ResolveControl('Farm fruit fast attack'):Set(true)
assert(w:ResolveControl('Farm weapon'):Get()=='Blox Fruit','Fruit support must select its native weapon')
w:ResolveControl('Farm gun aura'):Set(true)
assert(w:ResolveControl('Farm weapon'):Get()=='Gun'and not w:ResolveControl('Farm fruit fast attack'):Get())
w:ResolveControl('Farm gun aura'):Set(false)
local material=w:ResolveControl('Farm material');w:ResolveControl('Material'):Set('Demonic Wisp');material:Set(true)
assert(farm.Enabled and farm.Method=='Materials'and farm.TargetNames[1]=='Demonic Soul')
local function step(n)for _=1,n do e.advance(.1);S.RunService.Heartbeat:Fire(.1)end end
step(3);assert(farm.State.Target==target,'The material page must actually choose its mapped NPC')
material:Set(false);assert(not farm.Enabled and not material:Get())
w:ResolveControl('Farm weapon'):Set('Melee');local mastery=w:ResolveControl('Farm mastery');mastery:Set(true);step(3)
assert(c:FindFirstChildOfClass('Tool')==melee);th.Health=20;step(3);assert(c:FindFirstChildOfClass('Tool')==fruit,'Mastery must switch to its finisher only below the chosen threshold');mastery:Set(false)
local boss=obj('Model','Stone [Boss]',enemies);local bossHum=obj('Humanoid','Humanoid',boss);bossHum.Health=100;bossHum.MaxHealth=100
local bossRoot=obj('Part','HumanoidRootPart',boss);bossRoot.CFrame=e.CFrame.new(55,30,0)
w:ResolveControl('Refresh bosses').Options.Callback();w:ResolveControl('Boss'):Set('Stone');local bossControl=w:ResolveControl('Farm bosses');bossControl:Set(true);step(3);assert(farm.State.Target==boss);bossControl:Set(false)
local raids=w:ResolveControl('Clear raid islands');raids:Set(true);step(3);assert(not farm.State.Target,'Inactive raids must not attack ordinary world NPCs');raids:Set(false)
local physical=obj('Tool','Bomb Fruit',bag);physical.ToolTip='Blox Fruit';local store=w:ResolveControl('Auto store physical fruits');store:Set(true);step(12);assert(packets[#packets][1]=='StoreFruit'and packets[#packets][2]=='Bomb-Bomb');store:Set(false)
local stored=#packets;e.advance(31);S.RunService.Heartbeat:Fire(1);assert(#packets==stored,'Physical fruit storing must stop when disabled')
local map=obj('Folder','Map',S.Workspace);local summon=obj('Model','RaidSummon2',map);local button=obj('Part','Button',summon);button.CFrame=e.CFrame.new(100,30,0);obj('ClickDetector','ClickDetector',button)
w:ResolveControl('Summon raid').Options.Callback();step(4);assert(summons==1 and not farm.Enabled,'Raid summon must travel, send one click and release movement')
w:ResolveControl('Fighting style'):Set('Electric');w:ResolveControl('Buy or equip style').Options.Callback();assert(packets[#packets][1]=='BuyElectro')
w:ResolveControl('Raid'):Set('Ice');w:ResolveControl('Buy raid chip').Options.Callback();assert(packets[#packets][1]=='RaidsNpc'and packets[#packets][3]=='Ice')
w:ResolveControl('Allocate once').Options.Callback();assert(pts.Value==7)
local stat=w:ResolveControl('Auto allocate stats');stat:Set(true);e.advance(2);S.RunService.Heartbeat:Fire(2);assert(pts.Value<7)
stat:Set(false);local before=#packets;e.advance(5);S.RunService.Heartbeat:Fire(5);assert(#packets==before,'Auto stats must respect Off')
w:ResetConfiguration();assert(not farm.Enabled)
local legacy={Version=1,UserId=p.UserId,GameId=e.game.GameId,EffectsVersion=1,Flags={['Farm/Farm travel speed']=300},Pages={['Farm/Farm travel speed']='Farm'}}
e.writefile('WinterSoul/config-123-2.json',S.HttpService:JSONEncode(legacy));assert(w:LoadConfig());assert(w:ResolveControl('Farm travel speed'):Get()==300,'The old single-tab Farm profile must migrate to Level Farm')
w:Destroy();e.advance(5);assert(rt:CountInputListeners()==0)
print('PASS 21 functional Farm pages, late Tiki/Dungeons, repeated main/floating On-Off, automatic weapon selection, material groups, raid/style/stat packets and teardown')
