local Runtime=require('./runtime');local fs=require('@lune/fs')
local soulSource=fs.readFile('WinterSoul.lua');local startupSource=fs.readFile('Startup.lua');local scopeSource=fs.readFile('Scope.lua')
for _,kind in ipairs({'Kit','Gravity'})do
 local rt=Runtime.new();local e=rt.Env;local p=rt.Services.Players.LocalPlayer
 local nativeWrite=e.writefile
 e.isfile=function()return false end;e.isfolder=function()return false end
 e.makefolder=function()error('Directory already exists')end
 e.writefile=function(path,value)assert(not path:find('/',1,true),'Nested paths unavailable');nativeWrite(path,value)end
 local char=e.Instance.new('Model',rt.Services.Workspace);p.Character=char
 local root=e.Instance.new('Part',char);root.Name='HumanoidRootPart'
 local hum=e.Instance.new('Humanoid',char);hum.Health=100
 local Soul=rt:Run(soulSource);local starts=0;local toggle
 local flag=kind=='Kit'and'AutoBounty/Auto bounty'or'AutoBountyGravity/Gravity bounty'
 local teamFlag=kind=='Kit'and'AutoBounty/Join team'or'AutoBountyGravity/Gravity join team'
 local function create()
  local w=Soul:CreateWindow({Images={}});local page=w:CreateTab({Name=kind=='Kit'and'Auto Bounty kit'or'Auto Bounty Gravity'})
  page:CreateDropdown({Name='Team',Flag=teamFlag,Options={'Pirates','Marines'},CurrentOption='Marines'})
  toggle=page:CreateToggle({Name='Run',Flag=flag,Callback=function(on)if on then starts+=1 end end})
  return w
 end
 local w=create();w:EnableAutoConfig();toggle:Set(true)
 local path='WinterSoul-config-'..p.UserId..'-'..e.game.GameId..'.json'
 assert(rt.Files[path]and rt.Services.HttpService:JSONDecode(rt.Files[path]).Flags[flag]==true,'The active flag must flush immediately, using the flat file fallback')
 -- A stale canonical profile must not overwrite the newer fallback file.
 rt.Files['WinterSoul/config-'..p.UserId..'-'..e.game.GameId..'.json']=rt.Services.HttpService:JSONEncode({Version=1,UserId=p.UserId,GameId=e.game.GameId,Flags={[flag]=false},Pages={}})
 local nextWindow=create();local remotes=e.Instance.new('Folder',rt.Services.ReplicatedStorage);remotes.Name='Remotes'
 local comm=e.Instance.new('RemoteFunction',remotes);comm.Name='CommF_';local teams=0
 comm.InvokeServer=function(_,name,team)assert(name=='SetTeam'and team=='Marines');teams+=1;p.Team={Name=team}end
 local scope=rt:Run(scopeSource).new();local session={};local startup=rt:Run(startupSource)(scope,nextWindow,rt.Services,session,e)
 e.advance(.2);assert(startup.Mode==kind and startup.Done and teams==1,'Startup must read the fallback profile before team selection')
 nextWindow:EnableAutoConfig();e.advance(.2);assert(toggle:Get()and starts==2 and not nextWindow.ConfigError,'Readfile must restore the latest active state even when isfile returns false')
 nextWindow:Destroy();scope:Destroy();assert(rt:CountInputListeners()==0)
end
print('PASS PC stale file checks, folder errors, flat profile fallback, immediate active-state save and Kit/Gravity saved-team resume')
