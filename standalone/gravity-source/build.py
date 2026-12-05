from pathlib import Path
import shutil
import zipfile

ROOT = Path(__file__).resolve().parent
REPO = ROOT.parents[1]
OUT = REPO/'standalone'
OUT.mkdir(parents=True,exist_ok=True)
parts=['-- Darling Gravity Bounty v0.3.1.\n-- Native Gravity protocol adapted from the user-supplied RJR source.\n']
for file, name in [('settings','makeSettings'),('native_gravity','NativeGravity'),('prepare_gravity','prepareGravity'),('controller','Controller'),('mouse_bridge','createMouseBridge'),('server_hop','ServerHop'),('roblox_adapter','Adapter'),('ui','createUI'),('tracker','createGravityTracker'),('kit_lifecycle','createKitLifecycle'),('app','createApp')]:
    source=(ROOT/'src'/f'{file}.luau').read_text()
    if file=='settings':
        parts.append(f'local function {name}()\n{source}\nend\n')
    else:parts.append(f'local {name}=(function()\n{source}\nend)()\n')
scope=(REPO/'Scope.lua').read_text()
kit=(ROOT/'gravity_hunt_core.luau').read_text()
kit=kit.removesuffix('\n').removesuffix('return createBountyEngine()')+'return createBountyEngine(driver)\n'
wrapper="""local createKitBounty=function(driver)
local Scope=driver.Scope
local private=driver.Globals
local getgenv=function()return private end
local _G=private
local tick=tick or os.clock
local function namespaced(fn)
 if type(fn)~='function'then return nil end
 return function(path,...)return fn(path:gsub('^SweetBounty','SweetGravityBounty'),...)end
end
local readfile,writefile,isfile,makefolder=namespaced(readfile),namespaced(writefile),namespaced(isfile),namespaced(makefolder)
"""+kit+'\nend\n'
parts.insert(1,'local createKitScope=(function()\n'+scope+'\nend)()\n'+wrapper)
core='\n'.join(parts)
parts.append((ROOT/'src'/'main.luau').read_text())
(OUT/'Gravity-Bounty.lua').write_text('\n'.join(parts))

footer='''
local services={}
for _,name in {'Players','RunService','Workspace','ReplicatedStorage','VirtualInputManager','UserInputService','TweenService','CoreGui','HttpService','TeleportService'}do services[name]=game:GetService(name)end
local app=createApp(services,{Persistent=false,Winter=true,KitLifecycle=true})
app.Config=app.Settings
function app.CanStart()
 local c=app.Settings.Categories
 if not(c.Sword or c.Gun or c.Melee or c.Fruit)then return false,'Enable a combat category: sword, melee, gun or fruit skills.'end
 return app.Adapter:CanPrepareStart()
end
function app.SetEnabled(value)
 if value then local ok,why=app.CanStart();assert(ok,why);app.Start()else app.Stop()end
end
function app.IsEnabled()return app.Engine.Running or app.Engine.StartPending==true end
function app.AttachControl(control,changed)
 app.OnStateChanged=function(value)
  if control and control:Get()~=value then control:Set(value,true)end
  if changed then changed(value)end
 end
end
Scope.Hooks[#Scope.Hooks+1]=app.Destroy
return app
'''
winter=REPO/'modules'/'supplied'/'gravity_bounty.lua'
winter.write_text(core+footer)
print(OUT/'Gravity-Bounty.lua')

manual="local NativeGravity=(function()\n"+(ROOT/'src/native_gravity.luau').read_text()+"\nend)()\nlocal prepareGravity=(function()\n"+(ROOT/'src/prepare_gravity.luau').read_text()+"\nend)()\n"+(ROOT/'winter_gravity_facade.luau').read_text()
(REPO/'modules/supplied/gravity.lua').write_text(manual)
