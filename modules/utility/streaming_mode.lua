-- Privacy covers based on the supplied self/all-player streamer scripts.
-- Event driven: no Heartbeat GUI scans. Original UI text and images remain untouched.
local Players=game:GetService('Players');local StarterGui=game:GetService('StarterGui')
local api={Enabled=false,Config={AllPlayers=true,Names=true,Avatars=true,Overheads=true,PlayerList=false,Chat=false,Resume=true}}
local connections,watched,covers,properties,nodeLinks={},{},{},{},{}
local names,ids={},{};local generation=0;local denied=0
local function connect(signal,fn)local c=Scope:Connect(signal,fn);connections[#connections+1]=c;return c end
local function hasName(value)
 local s=tostring(value or ''):lower()
 for _,name in ipairs(names)do if s:find(name,1,true)then return true end end
 local prefix=s:gsub('^@',''):match('^(.-)%.%.%.$')or s:gsub('^@',''):match('^(.-)…$')
 if prefix and #prefix>=3 then for _,name in ipairs(names)do if name:sub(1,#prefix)==prefix then return true end end end
 return false
end
local function identify()
 table.clear(names);table.clear(ids)
 for _,p in ipairs(Players:GetPlayers())do if api.Config.AllPlayers or p==Players.LocalPlayer then
  ids[tostring(p.UserId)]=true
  for _,s in ipairs({p.Name,p.DisplayName})do if type(s)=='string'and #s>=3 then names[#names+1]=s:lower()end end
 end end
end
local function imageMatches(o)
 local identity=o:GetAttribute('WinterSoulIdentityUserId');if identity and ids[tostring(identity)]then return true end
 if o:IsA('ViewportFrame')then return false end
 local image=tostring(o.Image or '')
 for id in pairs(ids)do if image:find('[=/]'..id..'%f[%D]')then return true end end
 return false
end
local function setProperty(o,key,value)
 properties[o]=properties[o]or {};local state=properties[o][key]
 if not state then
  state={Before=o[key]};properties[o][key]=state
  local c=connect(o:GetPropertyChangedSignal(key),function()
   if api.Enabled and state.Active and not state.Writing and o[key]~=state.Last then
    state.Before=o[key];state.Writing=true;o[key]=state.Last;state.Writing=false
   end
  end)
  nodeLinks[o]=nodeLinks[o]or {};nodeLinks[o][#nodeLinks[o]+1]=c
 elseif not state.Active then state.Before=o[key]end
 state.Active=true;state.Last=value;state.Writing=true;o[key]=value;state.Writing=false
end
local function restoreProperty(o,key)
 local state=properties[o]and properties[o][key]
 if state then state.Active=false;pcall(function()if o[key]==state.Last then o[key]=state.Before end end)end
end
local function billboard(o)
 if not api.Config.Overheads then return end
 local match=false
 for _,d in ipairs(o:GetDescendants())do if(d:IsA('TextLabel')or d:IsA('TextButton')or d:IsA('TextBox'))and hasName(d.Text)then match=true;break end end
 if match then setProperty(o,'Enabled',false)else restoreProperty(o,'Enabled')end
end
local function update(o,kind)
 if not o.Parent or not api.Enabled then return end
 local show=kind=='text'and api.Config.Names and hasName(o.ContentText or o.Text)or kind=='image'and api.Config.Avatars and imageMatches(o)
 if kind=='text'and o.ContentText==''then show=api.Config.Names and hasName(o.Text)end
 local alpha
 if not o:IsA('ViewportFrame')then alpha=kind=='text'and o.TextTransparency or o.ImageTransparency end
 if type(alpha)=='number'and alpha>=.95 then show=false end
 local cover=covers[o]
 if show and not cover then
  cover=Instance.new('Frame');cover.Name='WinterSoulPrivacyCover';cover.BackgroundColor3=WinterSoulWindow and WinterSoulWindow.Palette.shade or Color3.fromRGB(28,28,32)
  cover.BorderSizePixel=0;cover.BackgroundTransparency=0;cover.Size=UDim2.fromScale(1,1);cover.Position=UDim2.fromScale(0,0);cover.ZIndex=1000;cover.Active=false;cover.Selectable=false;cover.Parent=o;covers[o]=cover
 end
 if cover then cover.Visible=show==true end
 local board=o:FindFirstAncestorWhichIsA('BillboardGui');if board then billboard(board)end
end
local function register(o)
 if watched[o]or o.Name=='WinterSoulPrivacyCover'then return end
 if o:IsA('BillboardGui')then billboard(o);return end
 if o:IsA('Humanoid')then
  local char=o.Parent;local selected=false
  for _,p in ipairs(Players:GetPlayers())do if p.Character==char and(api.Config.AllPlayers or p==Players.LocalPlayer)then selected=true;break end end
  if selected and api.Config.Overheads then
   setProperty(o,'DisplayDistanceType',Enum.HumanoidDisplayDistanceType.None)
  end
  watched[o]=true;return
 end
 local kind=(o:IsA('TextLabel')or o:IsA('TextButton')or o:IsA('TextBox'))and'text'or(o:IsA('ImageLabel')or o:IsA('ImageButton')or o:IsA('ViewportFrame'))and'image'
 if not kind then return end
 watched[o]=kind
 local function nodeConnect(signal,fn)local c=connect(signal,fn);nodeLinks[o]=nodeLinks[o]or {};nodeLinks[o][#nodeLinks[o]+1]=c end
 if not o:IsA('ViewportFrame')then nodeConnect(o:GetPropertyChangedSignal(kind=='text'and'Text'or'Image'),function()update(o,kind)end)end
 if not o:IsA('ViewportFrame')then nodeConnect(o:GetPropertyChangedSignal(kind=='text'and'TextTransparency'or'ImageTransparency'),function()update(o,kind)end)end
 if o.GetAttributeChangedSignal then nodeConnect(o:GetAttributeChangedSignal('WinterSoulIdentityUserId'),function()update(o,kind)end)end
 update(o,kind)
end
local coreBefore={}
local function core(kind,hide)
 if not hide then return end
 local ok,before=pcall(function()return StarterGui:GetCoreGuiEnabled(kind)end)
 if ok then
  local changed=pcall(function()StarterGui:SetCoreGuiEnabled(kind,false)end)
  if changed then coreBefore[kind]=before else denied+=1 end
 else denied+=1 end
end
function api.SetEnabled(value)
 if StreamingIntent then pcall(StreamingIntent,value==true and api.Config.Resume==true)end
 if value~=true and StreamingStop then pcall(StreamingStop)end
 generation+=1;local token=generation
 for _,c in ipairs(connections)do c:Disconnect()end;table.clear(connections)
 for _,cover in pairs(covers)do cover:Destroy()end;table.clear(covers);table.clear(watched);table.clear(nodeLinks)
 for o,fields in pairs(properties)do for key,state in pairs(fields)do pcall(function()if o[key]==state.Last then o[key]=state.Before end end)end end;table.clear(properties)
 for kind,before in pairs(coreBefore)do pcall(function()if not StarterGui:GetCoreGuiEnabled(kind)then StarterGui:SetCoreGuiEnabled(kind,before)end end)end;table.clear(coreBefore)
 api.Enabled=value==true;if not api.Enabled then return end
 identify();denied=0
 local roots={};local function root(o)
  if not o then return end
  for _,existing in ipairs(roots)do if existing==o or o:IsDescendantOf(existing)then return end end
  roots[#roots+1]=o
 end
 root(game:GetService('CoreGui'));root(Players.LocalPlayer:FindFirstChild('PlayerGui'))
 if type(gethui)=='function'then local ok,o=pcall(gethui);if ok then root(o)end end
 local function removed(o)
  local cover=covers[o];if cover then cover:Destroy();covers[o]=nil end
  for _,c in ipairs(nodeLinks[o]or {})do c:Disconnect()end
  for key,state in pairs(properties[o]or {})do state.Active=false;pcall(function()if o[key]==state.Last then o[key]=state.Before end end)end
  nodeLinks[o]=nil;watched[o]=nil;properties[o]=nil
 end
 local function added(o)if api.Enabled and token==generation then pcall(register,o)end end
 for _,r in ipairs(roots)do
  local ok=pcall(function()
   connect(r.DescendantAdded,added)
   connect(r.DescendantRemoving,removed)
   for _,o in ipairs(r:GetDescendants())do added(o)end
  end)
  if not ok then denied+=1 end
 end
 connect(workspace.DescendantAdded,added);connect(workspace.DescendantRemoving,removed)
 task.spawn(function()
  for i,o in ipairs(workspace:GetDescendants())do
   if not api.Enabled or token~=generation then return end
   if o:IsA('BillboardGui')or o:IsA('Humanoid')or o:FindFirstAncestorWhichIsA('BillboardGui')then added(o)end
   if i%500==0 then task.wait()end
  end
 end)
 local function rebuild(excluded)
  task.defer(function()
   if not api.Enabled or token~=generation then return end
   identify()
   for o,kind in pairs(watched)do if kind=='text'or kind=='image'then pcall(update,o,kind)end end
   for _,r in ipairs(roots)do for _,o in ipairs(r:GetDescendants())do if o:IsA('BillboardGui')then pcall(billboard,o)end end end
  end)
 end
 connect(Players.PlayerAdded,rebuild);connect(Players.PlayerRemoving,rebuild)
 core(Enum.CoreGuiType.PlayerList,api.Config.PlayerList);core(Enum.CoreGuiType.Chat,api.Config.Chat)
 if api.Config.Resume and StreamingQueue then pcall(StreamingQueue,table.clone(api.Config))end
end
function api.SetOption(key,value)
 assert(api.Config[key]~=nil and type(value)=='boolean','Invalid streaming setting');api.Config[key]=value
 if api.Enabled then api.SetEnabled(true)end
end
function api.GetStatus()
 if not api.Enabled then return 'OFF · original UI restored'end
 local count=0;for _,cover in pairs(covers)do if cover.Parent and cover.Visible then count+=1 end end
 return string.format('%d identity covers · %d unavailable UI surfaces',count,denied)
end
api.Destroy=function()api.SetEnabled(false)end
Scope.Hooks[#Scope.Hooks+1]=api.Destroy
return api
