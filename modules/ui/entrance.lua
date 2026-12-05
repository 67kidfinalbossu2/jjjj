-- Supplied clip: unchanged sprite frames, frame map and soundtrack; no loading UI.
local PACK_BYTES=4607910
local CACHE_KEY="bc6820ec28a6"
local SIZES={4936,11991,31589,49049,61881,67742,68686,71650,60245,50695,66054,87611,89173,93764,59384,53984,88490,95653,95734,95180,93725,79906,35957,15207,11294,21813,37294,56994,67107,58006,49294,46520,42408,34920,32728,31237,30505,18931,23189,53359,63116,65163,67351,67643,66870,66964,68840,65754,67334,67010,63551,59157,54441,59094,68291,57922,59095,72380,83924,71250,42640,8290,16470,35912,39725,37828,32838,27753,22447,22523,34326,51534,63676,68172,69503,72106,51359,42173,55962,57986,45966,34941,13554,8871,6116,4753,4738,4738,171613}
local FRAME_MAP={1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20,21,22,23,24,25,26,27,28,29,30,31,32,33,34,35,36,37,38,39,40,41,42,43,44,45,46,47,48,49,50,51,52,53,54,55,56,57,58,59,60,61,62,63,64,65,66,67,68,69,70,71,72,73,74,75,76,77,78,79,80,81,82,83,84,85,86,87,88,89,90,91,92,93,94,95,96,97,98,99,100,101,102,103,104,105,106,107,108,109,110,111,112,113,114,115,116,117,118,119,120,121,122,123,124,125,126,127,128,129,130,131,132,133,134,135,136,137,138,139,140,141,142,143,144,145,146,147,148,149,150,151,152,153,154,155,156,157,158,159,160,161,162,163,164,165,166,167,168,169,170,171,172,173,174,175,176,177,178,179,180,181,182,183,184,185,186,187,188,189,190,191,192,193,194,195,196,197,198,199,200,201,202,203,204,205,206,207,208,209,210,211,212,213,214,215,216,217,218,219,220,221,222,223,224,225,226,227,228,229,230,231,232,233,234,235,236,237,238,239,240,241,242,243,244,245,246,247,248,249,250,251,252,253,254,255,256,257,258,259,260,261,262,263,264,265,266,267,268,269,270,271,272,273,274,275,276,277,278,279,280,281,282,283,284,285,286,287,288,289,290,291,292,293,294,295,296,297,298,299,300,301,302,303,304,305,306,307,308,309,310,311,312,313,314,315,316,317,318,319,320,321,322,323,324,325,326,327,328,329,330,331,332,333,334,335,336,337,338,339,340,341,342,343,344,345,346,347,348,349,350,351,352,353,354,355,356,357,358,359,360,361,362,363,364,365,366,367,368,369,370,371,372,373,374,375,376,377,378,379,380,381,382,383,384,385,386,387,388,389,390,391,392,393,394,395,396,397,398,399,400,401,402,403,404,405,406,407,408,409,410,411,412,413,414,415,416,417,418,419,420,421,422,423,424,425,426,427,428,429,430,431,432,433,434,435,436,437,438,439,440,441,442,443,444,445,446,447,448,449,450,451,452,453,454,455,456,457,458,459,460,461,462,463,464,465,466,467,468,469,470,471,472,473,474,475,476,477,478,479,480,481,482,483,484,485,486,487,488,489,490,491,492,493,494,495,496,497,498,499,500,501,502,503,504,505,506,507,508,509,510,511,512,513,513,513,513,513,513,513,513,513,513,513,513,514,514,514,514,514,514,514,514,515,515,515,515,515,515,515,515,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,516,517,517,517,517,518,518,518,518,519,519,519,519,520,520,520,520,521,521,521,521,522,522,522,522,523,524,524,524,524,524,524,524,524,524,524,524,524,524,524,524}

local registered
local FPS,FW,FH,PER_SHEET,PREFETCH=60,440,288,6,6
return function(window,onFinished)
 local RS,TS,CP=game:GetService('RunService'),game:GetService('TweenService'),game:GetService('ContentProvider')
 local api={Duration=#FRAME_MAP/FPS,Stage='Preparing',CurrentFrame=0,SheetCount=0,PeakSheetCount=0}
 local finished,ending,notified=false,false,false
 local tasks,links,tweens,objects={},{},{},{}
 local labels,assets={},nil
 local started,sound
 local function make(class,parent,props)
  local o=Instance.new(class);objects[o]=true
  for k,v in pairs(props or{})do o[k]=v end
  if o:IsA('GuiObject')or class=='ScreenGui'then o.AutoLocalize=false end
  o.Parent=parent;return o
 end
 local gui=make('ScreenGui',window.Gui.Parent,{Name='WinterSoulCinematic',ResetOnSpawn=false,IgnoreGuiInset=true,DisplayOrder=window.Gui.DisplayOrder+50,ZIndexBehavior=Enum.ZIndexBehavior.Sibling})
 api.Gui=gui
 local bg=make('Frame',gui,{Name='Backdrop',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=1})
 local holder=make('Frame',gui,{Name='Clip',AnchorPoint=Vector2.new(.5,.5),Position=UDim2.fromScale(.5,.5),Size=UDim2.fromScale(1,1),BackgroundTransparency=1,ClipsDescendants=true,Visible=false,ZIndex=2})
 make('UIAspectRatioConstraint',holder,{AspectRatio=FW/FH,DominantAxis=Enum.DominantAxis.Width,AspectType=Enum.AspectType.FitWithinMaxSize})
 local fade=make('Frame',gui,{Name='Fade',Size=UDim2.fromScale(1,1),BackgroundColor3=Color3.new(),BackgroundTransparency=1,BorderSizePixel=0,ZIndex=20})
 local skip=make('TextButton',gui,{Name='Skip',Size=UDim2.fromOffset(72,44),Position=UDim2.new(1,-88,0,14),BackgroundTransparency=1,BorderSizePixel=0,Text='Skip',TextColor3=Color3.new(1,1,1),Font=Enum.Font.GothamMedium,TextSize=14,AutoButtonColor=false,Visible=false,ZIndex=50})
 api.Skip=skip
 local function connect(signal,fn)local c=signal:Connect(fn);links[#links+1]=c;return c end
 local function later(delay,fn)
  local token={};tasks[token]=true
  local function run()if not finished then fn()end;tasks[token]=nil end
  token.Thread=delay and task.delay(delay,run)or task.defer(run)
 end
 local function tween(o,goal,duration)
  local t=TS:Create(o,TweenInfo.new(duration or .2,Enum.EasingStyle.Quad,Enum.EasingDirection.Out),goal)
  tweens[t]=true;connect(t.Completed,function()tweens[t]=nil end);t:Play()
 end
 local function cleanup()
  if finished then return end;finished=true;api.Stage='Finished'
  for _,c in ipairs(links)do c:Disconnect()end;table.clear(links)
  for t in pairs(tweens)do pcall(function()t:Cancel()end)end;table.clear(tweens)
  for token in pairs(tasks)do if token.Thread and token.Thread~=coroutine.running()then pcall(task.cancel,token.Thread)end end;table.clear(tasks)
  for o in pairs(objects)do pcall(function()o:Destroy()end)end;table.clear(objects)
  table.clear(labels);assets=nil;sound=nil;api.Sound=nil;api.SheetCount=0
  if not notified then notified=true;if onFinished then task.defer(onFinished)end end
 end
 local function finish()
  if finished or ending then return end;ending=true;api.Stage='Ending'
  if api.Connection then api.Connection:Disconnect()end
  if sound then tween(sound,{Volume=0},.2)end
  if started then tween(fade,{BackgroundTransparency=0},.2);later(.22,cleanup)else cleanup()end
 end
 api.Stop=cleanup;api.IsFinished=function()return finished end
 connect(skip.Activated,finish)
 connect(skip.MouseEnter,function()if not ending then tween(skip,{TextTransparency=.3},.12)end end)
 connect(skip.MouseLeave,function()if not ending then tween(skip,{TextTransparency=0},.12)end end)
 local function alive()return not finished and not ending and not window.Destroyed and not window.Minimized end
 local function inGame()
  local ok,loaded=pcall(function()return game:IsLoaded()end)
  if not ok or not loaded then return false end
  local player=game:GetService('Players').LocalPlayer
  local character=player and player.Character
  local root=character and character:FindFirstChild('HumanoidRootPart')
  local humanoid=character and character:FindFirstChildOfClass('Humanoid')
  if not player.Team or(player.Team.Name~='Pirates'and player.Team.Name~='Marines')or not character or not character:IsDescendantOf(workspace)or not root or not humanoid or humanoid.Health<=0 then return false end
  local pg=player:FindFirstChildOfClass('PlayerGui');local main=pg and pg:FindFirstChild('Main')
  local choose=main and main:FindFirstChild('ChooseTeam')
  if choose and choose.Visible==true and main.Enabled~=false then return false end
  return true
 end
 local function nonce()
  local n=math.floor(os.clock()*1000)%16777216
  return string.char(n%256,math.floor(n/256)%256,math.floor(n/65536)%256,math.random(0,255),math.random(0,255),math.random(0,255),math.random(0,255))
 end
 local function registerAssets()
  if registered then return registered end
  local getAsset=getcustomasset or getsynasset
  assert(type(getAsset)=='function'and type(writefile)=='function','Intro needs local image/audio support')
  local raw,offsets
  local function pack()
   if raw then return end
   assert(type(window.Options.IntroPack)=='function','Intro asset pack unavailable')
   raw=window.Options.IntroPack();if not alive()then return end
   assert(type(raw)=='string'and #raw==PACK_BYTES and raw:sub(1,4)=='WSI1','Invalid intro asset pack')
   assert(raw:byte(5)==#SIZES and raw:byte(6)==0,'Invalid intro chunk count')
   offsets={};local pos=7+4*#SIZES
   for i,size in ipairs(SIZES)do
    local a,b,c,d=raw:byte(7+(i-1)*4,10+(i-1)*4)
    assert(a+b*256+c*65536+d*16777216==size,'Invalid intro chunk length')
    offsets[i]=pos;pos+=size
   end
  end
  local result={Sheets={}}
  for i,size in ipairs(SIZES)do
   if not alive()then return end
   local audio=i==#SIZES;local path='WinterSoulIntro_'..CACHE_KEY..'_'..i..(audio and'.mp3'or'.jpg')
   local valid=false
   if type(isfile)=='function'and type(readfile)=='function'then
    local ok,bytes=pcall(function()return isfile(path)and readfile(path)end)
    valid=ok and type(bytes)=='string'and #bytes==size+(audio and 7 or 11)
   end
   if not valid then
    pack();if not alive()then return end
    local bytes=raw:sub(offsets[i],offsets[i]+size-1);local nb=nonce()
    if audio then bytes..=nb else bytes=bytes:sub(1,2)..string.char(255,234,0,9)..nb..bytes:sub(3)end
    writefile(path,bytes)
   end
   if not alive()then return end
   local uri=getAsset(path);assert(type(uri)=='string'and uri~='','Intro asset registration failed')
   if audio then result.Audio=uri else result.Sheets[i]=uri end
   if i%8==0 then task.wait()end
  end
  raw,offsets=nil,nil
  if alive()then registered=result;return result end
 end
 local warming,warmRequested=false,nil
 local function warm(first)
  warmRequested=first;if warming then return end;warming=true
  later(nil,function()
   while alive()and warmRequested do
    local from=warmRequested;warmRequested=nil;local batch={}
    for i=from,math.min(#assets.Sheets,from+PREFETCH)do batch[#batch+1]=assets.Sheets[i]end
    pcall(function()CP:PreloadAsync(batch)end)
   end
   warming=false
  end)
 end
 local currentSheet=0
 local function activate(sheet)
  if sheet==currentSheet then return end
  for i,lab in pairs(labels)do if i<sheet or i>sheet+PREFETCH then lab:Destroy();objects[lab]=nil;labels[i]=nil;api.SheetCount-=1 end end
  for i=sheet,math.min(#assets.Sheets,sheet+PREFETCH)do
   local lab=labels[i]
   if not lab then
    lab=make('ImageLabel',holder,{Name='Sheet'..i,Size=UDim2.fromScale(1,1),BackgroundTransparency=1,BorderSizePixel=0,ScaleType=Enum.ScaleType.Stretch,ImageRectSize=Vector2.new(FW,FH),ImageRectOffset=Vector2.zero,Image=assets.Sheets[i]})
    labels[i]=lab;api.SheetCount+=1;api.PeakSheetCount=math.max(api.PeakSheetCount,api.SheetCount)
   end
   lab.ZIndex=i==sheet and 10 or 3
  end
  currentSheet=sheet;warm(sheet)
 end
 local function update()
  if not alive()then cleanup();return end
  local index=math.floor((os.clock()-started)*FPS)+1
  if index>#FRAME_MAP then finish();return end
  api.CurrentFrame=index
  local unique=FRAME_MAP[index];if unique==api.UniqueFrame then return end;api.UniqueFrame=unique
  local sheet=math.floor((unique-1)/PER_SHEET)+1;local frame=(unique-1)%PER_SHEET
  activate(sheet);labels[sheet].ImageRectOffset=Vector2.new(frame%2*FW,math.floor(frame/2)*FH)
 end
 later(nil,function()
  local ok,why=pcall(function()
   assets=registerAssets();if not alive()or not assets then return end
   api.Prepared=true;api.Stage='WaitingGame'
   local readySince
   while alive()do
    if inGame()then readySince=readySince or os.clock();if os.clock()-readySince>=.3 then break end else readySince=nil end
    task.wait(.1)
   end
   if not alive()then return end
   activate(1)
   later(nil,function()
    sound=make('Sound',game:GetService('SoundService'),{Name='WinterSoulIntroAudio',SoundId=assets.Audio,Volume=.65});api.Sound=sound
    pcall(function()CP:PreloadAsync({sound})end)
    local deadline=os.clock()+2
    while alive()and not sound.IsLoaded and os.clock()<deadline do task.wait(.05)end
    if alive()and sound.IsLoaded and started then sound.TimePosition=os.clock()-started;sound:Play()end
   end)
   task.wait(.1);if not alive()then return end
   started=os.clock();api.StartedAt=started;api.Stage='Playing';window.Main.GroupTransparency=1;skip.Visible=true
   bg.BackgroundTransparency=0;holder.Visible=true;fade.BackgroundTransparency=0;tween(fade,{BackgroundTransparency=1},.25)
   if sound and sound.IsLoaded then sound:Play()end
   update()
   api.Connection=connect(RS.RenderStepped,function()local good,message=pcall(update);if not good then api.Error=tostring(message);cleanup()end end)
   later(api.Duration+.5,finish)
  end)
  if not ok and not finished then api.Error=tostring(why);cleanup()end
 end)
 later(12,function()if not api.Prepared then api.Error='Intro preparation timed out';cleanup()end end)
 return api
end
