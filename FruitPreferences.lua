-- Only visual overrides are persisted. Real quantities are reread by the original tool.
return function(scope,window,services,env,load)
 local user=services.Players.LocalPlayer.UserId
 local path='WinterSoul/fruits-'..user..'.json'
 local data={Version=1,UserId=user,Remember=true,Overrides={},StorageOpen=false,GachaOpen=false}
 if type(env.readfile)=='function'then
  local ok,saved=pcall(function()local raw=env.readfile(path);assert(#raw<=262144);return services.HttpService:JSONDecode(raw)end)
  if ok and type(saved)=='table'and saved.Version==1 and saved.UserId==user then
   data.Remember=saved.Remember~=false;data.StorageOpen=saved.StorageOpen==true;data.GachaOpen=saved.GachaOpen==true
   if type(saved.Overrides)=='table'then for id,n in pairs(saved.Overrides)do
    if tonumber(id)and type(n)=='number'and n==n and n>=0 and n<=1000000 then data.Overrides[tostring(id)]=math.floor(n)end
   end end
  end
 end
 local api={Data=data};local pending,closed
 function api.Flush()
  if pending then pcall(scope.Task.cancel,pending);pending=nil end
  if type(env.writefile)~='function'then return false end
  local ok=pcall(function()if env.makefolder then pcall(env.makefolder,'WinterSoul')end;env.writefile(path,services.HttpService:JSONEncode(data))end)
  return ok
 end
 local function save()
  if closed then return end
  if pending then pcall(scope.Task.cancel,pending)end
  pending=scope.Task.delay(.4,function()pending=nil;api.Flush()end)
 end
 function api.Attach(kind,module)
  if kind=='storage'then module.OnChanged=function(values)data.Overrides=values;save()end end
  module.OnVisibilityChanged=function(on)data[kind=='storage'and'StorageOpen'or'GachaOpen']=on==true;save()end
 end
 function api.SetRemember(value)data.Remember=value==true;save()end
 function api.Restore()
  if not data.Remember then return end
  if next(data.Overrides)or data.StorageOpen then
   local m=load('storage');m.Restore(data.Overrides)
  end
  local function show()
   if closed or window.Destroyed then return end
   if window.EntrancePending then scope.Task.delay(.1,show);return end
   if data.StorageOpen then load('storage').Open()end
   if data.GachaOpen then load('gacha').Open()end
  end
  show()
 end
 function api.Reset()
  data.Overrides={};data.StorageOpen=false;data.GachaOpen=false
  api.Flush()
 end
 function api.Destroy()if closed then return end;api.Flush();closed=true end
 scope.Hooks[#scope.Hooks+1]=api.Destroy
 return api
end
