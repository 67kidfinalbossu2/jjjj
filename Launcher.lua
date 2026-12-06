-- The launcher uses the same surfaces, typography, motion and responsive layout as Winter Soul.
return function(Soul,images,modes,onSelect)
 local w=Soul:CreateWindow({Name=game:GetService('Players').LocalPlayer.DisplayName,Images=images,Theme='Dark',StartupAnimationEnabled=false})
 w.IsLauncher=true;w.Title='Winter Soul';w.Brand:FindFirstChild('Byline').Text='by Darling · Launcher'
 w.ModeCards={};local busy=false
 local function choose(mode)
  if busy or mode.Soon then return end
  busy=true
  local ok,why=pcall(onSelect,mode.Id)
  busy=false
  if not ok and not w.Destroyed then w:Notify('Could not open mode',tostring(why):sub(1,180))end
 end
 w:Batch(function()
  w:CreateTab({Name='Winter Soul',Content=function(page)
   page:CreateSection({Name='Choose your mode',Description='Your selection will open automatically next time.'})
   for _,mode in ipairs(modes.List)do
    local row=page:_row('Mode_'..mode.Id,126)
    local art=Instance.new('ImageLabel');art.Name='Artwork';art.BackgroundTransparency=1;art.Image=images[mode.Image]or'';art.ImageTransparency=.5;art.ScaleType=Enum.ScaleType.Crop;art.Size=UDim2.fromScale(1,1);art.Parent=row.Root
    row.Root.ClipsDescendants=true
    local corner=Instance.new('UICorner');corner.CornerRadius=UDim.new(0,22);corner.Parent=art
    local shade=w:_surface(row.Root,'Shade',0,0,100,126,22,'shell',.2);shade.Size=UDim2.fromScale(1,1)
    local hit=w:_button(row.Root,'Choose '..mode.Name,0,0,100,126,function()choose(mode)end,'clear');hit.Size=UDim2.fromScale(1,1);hit.BackgroundTransparency=1
    hit:SetAttribute('WinterSoulMode',mode.Id);hit.Active=not mode.Soon
    local icon=w:_icon(hit,mode.Icon,16,15,20)
    local title=w:_text(hit,'ModeTitle',mode.Name,16,44,210,26,19,nil)
    local description=w:_text(hit,'ModeDescription',mode.Description,16,76,220,38,12,nil,'muted');description.TextWrapped=true;description.TextYAlignment=Enum.TextYAlignment.Top
    local state=w:_text(hit,'Availability',mode.Soon and'SOON'or'OPEN',0,17,56,18,10,nil,'muted');state.TextXAlignment=Enum.TextXAlignment.Right
    row.Layout=function(width)
     title.Size=UDim2.fromOffset(width-32,26);description.Size=UDim2.fromOffset(width-32,38);state.Position=UDim2.fromOffset(width-72,17)
    end
    w.ModeCards[mode.Id]={Root=row.Root,Button=hit,Select=function()choose(mode)end,Disabled=mode.Soon==true}
   end
  end})
 end)
 return w
end
