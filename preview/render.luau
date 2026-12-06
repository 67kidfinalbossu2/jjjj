local Runtime = require('../tests/runtime')
local fs,serde,process=require('@lune/fs'),require('@lune/serde'),require('@lune/process')
local request=serde.decode('json',process.args[1] or '{}')
local rt=Runtime.new()
rt.Services.Workspace.CurrentCamera.ViewportSize=rt.Env.Vector2.new(request.width or 1440,request.height or 960)
local player=rt.Services.Players.LocalPlayer
local function stat(parent,name,n)
    local o=rt.Env.Instance.new('NumberValue',parent);o.Name=name;o.Value=n;return o
end
local data=rt.Env.Instance.new('Folder',player);data.Name='Data'
stat(data,'Level',2450);stat(data,'Beli',18400000);stat(data,'Fragments',25600)
local leader=rt.Env.Instance.new('Folder',player);leader.Name='leaderstats';stat(leader,'Bounty/Honor',2500000)
local Soul=rt:Run(fs.readFile('WinterSoul.lua'),'WinterSoul')
local create=rt:Run(fs.readFile('Monody.lua'),'WinterSoulMonody')
local catalog=rt:Run(fs.readFile('MonodyCatalog.lua'),'MonodyCatalog')
local modes=rt:Run(fs.readFile('Modes.lua'));local launcher=rt:Run(fs.readFile('Launcher.lua'))
local images={Snowflake='/assets/snowflake-icon.png',Rain='/assets/rain.png',Room='/assets/room.png',Night='/assets/night.png',HomePortrait='/assets/home-portrait.png',Avatar=fs.isFile('assets/avatar.png')and'/assets/avatar.png'or'/assets/room.png'}
local window;local showPicker,openMode;local introPlayed=false;local primary,secondary
openMode=function(id,extra,seed)
 local mode=modes.ById[id];assert(mode and not mode.Soon);primary,secondary=id,extra
 local other=extra and modes.ById[extra];local name=mode.Name..(other and(' + '..other.Name)or'')
 local sourceCatalog=(id=='farm'or extra=='farm')and rt:Run(fs.readFile('FarmCatalog.lua'))(catalog)or catalog
 window=create(Soul,images,modes.Catalog(sourceCatalog,id,extra),nil,{Preview=true,ModeId=id,ModeName=name,Title='Winter Soul ('..name..')',ProfileKey=id..(extra and('-'..extra)or''),ConfigSeed=seed,SuppressInitialIntro=introPlayed,SecondaryMode=extra,AvailableModes=modes.List,OnCombine=function(value)
  if value=='None'then value=nil end;window:SaveConfig();local saved=window:ReadSavedConfig();window:Destroy();openMode(primary,value,saved)
 end,OnChangeMode=function()showPicker()end,ScriptCatalog=rt:Run(fs.readFile('ScriptCatalog.lua'))})
 introPlayed=true;rt.Env.advance(3.2)
end
showPicker=function()window=launcher(Soul,images,modes,function(id)openMode(id)end)end
showPicker()
rt.Env.advance(3.2)
for _,a in ipairs(request.actions or {}) do
    local target=a.id and rt.Instances[tonumber(a.id)]
    if a.name then
        target=nil
        local root=a.flag and window.FlagMap[a.flag] and window.FlagMap[a.flag].Root
        local candidates=root and root:GetDescendants() or rt.Instances
        for _,candidate in ipairs(candidates) do
            if candidate._destroyed or candidate.Name~=a.name then continue end
            if a.type=='click' and not candidate:IsA('GuiButton') then continue end
            if a.type=='text' and candidate.ClassName~='TextBox' then continue end
            if a.type=='scroll' and candidate.ClassName~='ScrollingFrame' then continue end
            local parent=candidate;local page
            while parent do page=parent:GetAttribute('SoulPage');if page then break end;parent=parent.Parent end
            if page==a.page then target=candidate;break end
        end
    end
    if a.type=='click' and target and not target._destroyed then target.Activated:Fire()
    elseif a.type=='text' and target and not target._destroyed then
        target.Text=tostring(a.value or '');if a.commit then target.FocusLost:Fire(a.enter==true) end
    elseif a.type=='slider' and target then
        local control=window.FlagMap[a.flag]
        if control and control.FromRatio then control.FromRatio(a.ratio) end
    elseif a.type=='key' then rt.Services.UserInputService.InputBegan:Fire({KeyCode=rt.Env.Enum.KeyCode[a.key],UserInputType=rt.Env.Enum.UserInputType.Keyboard},false)
    elseif a.type=='scroll' and target then target.CanvasPosition=rt.Env.Vector2.new(a.x or 0,a.y or 0) end
    rt.Env.advance(.5)
end
local props={'Name','ClassName','Text','TextSize','TextWrapped','TextTruncate','TextXAlignment','TextYAlignment','TextTransparency','TextColor3','Visible','BackgroundColor3','BackgroundTransparency','Size','Position','AnchorPoint','Rotation','ZIndex','CanvasSize','CanvasPosition','ScrollBarThickness','ScrollingDirection','Scale','CornerRadius','Color','Thickness','Transparency','PlaceholderText','PlaceholderColor3','Interactable','Active','Selectable','Image','ImageTransparency','ImageRectOffset','ImageRectSize','ImageColor3','ScaleType','FontFace','ClipsDescendants','GroupTransparency','GroupColor3','Enabled'}
local function value(v)
    local t=typeof(v)
    if t=='Color3' then return {r=v.R,g=v.G,b=v.B}
    elseif t=='UDim2' then return {x={scale=v.X.Scale,offset=v.X.Offset},y={scale=v.Y.Scale,offset=v.Y.Offset}}
    elseif t=='UDim' then return {scale=v.Scale,offset=v.Offset}
    elseif t=='Vector2' then return {x=v.X,y=v.Y}
    elseif t=='EnumItem' then return v.Name
    elseif t=='Font' then return tostring(v.Weight)
    elseif t=='ColorSequence' or t=='NumberSequence' then
        local keys={};for _,p in ipairs(v.Keypoints) do keys[#keys+1]={time=p.Time,value=value(p.Value)} end;return keys
    elseif t=='string' or t=='number' or t=='boolean' then return v end
    return nil
end
local rootFlags={}
for flag,control in pairs(window.FlagMap) do rootFlags[control.Root]=flag end
local function snapshot(o,inheritedFlag)
    local node={id=o.PreviewId,props={},children={},events={},attributes={}}
    for _,property in ipairs(props) do node.props[property]=value(o[property]) end
    for key,event in pairs(o._events) do for _,listener in ipairs(event.Listeners) do if listener[1].Connected then node.events[key]=true end end end
    for _,key in ipairs({'SoulIcon','SoulSlider','SoulPage','ChoiceIndex','WinterSnowflake','SnowflakeDuration'}) do node.attributes[key]=o:GetAttribute(key) end
    local flag=rootFlags[o] or inheritedFlag;node.attributes.flag=flag
    for _,child in ipairs(o:GetChildren()) do if not child._destroyed then node.children[#node.children+1]=snapshot(child,flag) end end
    return node
end
print('WINTER_SNAPSHOT:'..serde.encode('json',{tree=snapshot(window.Gui),theme=window.Theme,page=window.ActivePage.Name,minimized=window.Minimized==true,flags=window.Flags,mobile=window.Mobile,nodes=#rt.Instances,diagnostics=window:GetDiagnostics()}))
