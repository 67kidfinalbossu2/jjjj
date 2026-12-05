local Runtime=require('./runtime');local fs=require('@lune/fs')
local rt=Runtime.new();local e=rt.Env;local factory=rt:Run(fs.readFile('FruitPreferences.lua'));local Scope=rt:Run(fs.readFile('Scope.lua'))
local source=fs.readFile('FruitPreferences.lua');local path='WinterSoul/fruits-123.json'
local function fixture(window)
 local scope=Scope.new();local prefs;local modules={};local counts={storage=0,gacha=0}
 local function load(kind)
  if not modules[kind]then
   local m={};function m.Restore(values)m.Values=table.clone(values)end
   function m.Open()counts[kind]+=1;m.OnVisibilityChanged(true)end
   modules[kind]=m;prefs.Attach(kind,m)
  end
  return modules[kind]
 end
 prefs=factory(scope,window,rt.Services,e,load)
 return prefs,scope,load,counts
end
local p,s,load=fixture({});local m=load('storage')
for i=1,20 do m.OnChanged({['1']=i})end
assert(not rt.Writes[path]);e.advance(.41);assert(rt.Writes[path]==1)
m.OnVisibilityChanged(true);load('gacha').OnVisibilityChanged(true);p.Flush();s:Destroy()
local window={EntrancePending=true};local restored,scope,read,counts=fixture(window)
restored.Restore();assert(read('storage').Values['1']==20 and counts.storage==0 and counts.gacha==0)
e.advance(.2);assert(counts.storage==0);window.EntrancePending=false;e.advance(.11)
assert(counts.storage==1 and counts.gacha==1,'Remembered panels open only after the entrance')
restored.SetRemember(false);restored.Flush();scope:Destroy()
local off,offScope,_,offCounts=fixture({});off.Restore();assert(offCounts.storage==0 and offCounts.gacha==0)
off.Reset();local saved=rt.Services.HttpService:JSONDecode(rt.Files[path]);assert(not next(saved.Overrides)and not saved.StorageOpen and not saved.GachaOpen)
offScope:Destroy()
print('PASS debounced per-user visual fruit persistence, intro ordering, remember Off and reset')
