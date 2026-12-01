-- Winter Soul target thread. One lightweight 2D thread and optional soft 3D beam.
local Players=game:GetService('Players');local Workspace=game:GetService('Workspace');local RunService=game:GetService('RunService');local UserInputService=game:GetService('UserInputService')
local LocalPlayer=Players.LocalPlayer
local M={};local enabled=false;local connection;local currentOrigin='Bottom';local currentType='2D Line';local color=Color3.fromRGB(219,229,206);local thickness=1;local rainbow=false
local gui,line,endpoint,holder,a0,a1,beam
local function make(class,parent,props)local o=Scope:New(class,parent);for k,v in pairs(props or {})do o[k]=v end;return o end
local function build()
 if gui then return end
 gui=make('ScreenGui',LocalPlayer:WaitForChild('PlayerGui'),{Name='WinterSoulThread',IgnoreGuiInset=true,ResetOnSpawn=false,DisplayOrder=64})
 line=make('Frame',gui,{Name='TargetThread',AnchorPoint=Vector2.new(.5,.5),BorderSizePixel=0,BackgroundColor3=color,BackgroundTransparency=.2,Visible=false})
 make('UICorner',line,{CornerRadius=UDim.new(1,0)})
 endpoint=make('Frame',gui,{Name='TargetDot',AnchorPoint=Vector2.new(.5,.5),BorderSizePixel=0,Size=UDim2.fromOffset(5,5),BackgroundColor3=color,BackgroundTransparency=.1,Visible=false});make('UICorner',endpoint,{CornerRadius=UDim.new(1,0)})
 holder=make('Part',Workspace,{Name='WinterSoulThreadAnchor',Anchored=true,CanCollide=false,CanQuery=false,CanTouch=false,Transparency=1,Size=Vector3.new(.1,.1,.1)})
 a0=make('Attachment',holder);a1=make('Attachment',holder)
 beam=make('Beam',holder,{Attachment0=a0,Attachment1=a1,FaceCamera=true,Width0=.035,Width1=.015,LightEmission=.3,Segments=1,Transparency=NumberSequence.new(.55),Color=ColorSequence.new(color),Enabled=false})
end
local function isAlive(char)
    if not char then return false end
    local hum = char:FindFirstChildOfClass("Humanoid")
    return hum ~= nil and hum.Health > 0
end

local function resolveTargetPart()
    local env = (getgenv and getgenv()) or _G
    local core = env.DarlingCombatCore or _G.DarlingCombatCore

    -- 1. Shared Aimbot or Core Target Part (NPC or Player)
    if core and core.CurrentTargetPart and core.CurrentTargetPart.Parent then
        if isAlive(core.CurrentTargetPart.Parent) then
            return core.CurrentTargetPart
        end
    end

    if _G.currentSilentAimTarget and _G.currentSilentAimTarget.Parent then
        local parentChar = _G.currentSilentAimTarget.Parent
        if isAlive(parentChar) then
            return _G.currentSilentAimTarget
        end
    end

    if _G.DarlingSilentAimTarget and _G.DarlingSilentAimTarget.Parent then
        local parentChar = _G.DarlingSilentAimTarget.Parent
        if isAlive(parentChar) then
            return _G.DarlingSilentAimTarget
        end
    end

    -- 2. AutoBounty Target
    local abTarget = _G.DarlingAutoBountyTarget or _G.DarlingTarget
    if abTarget then
        local char = abTarget.Character or (abTarget:IsA("Model") and abTarget)
        if isAlive(char) then
            local p = char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head") or char:FindFirstChild("Torso")
            if p then return p end
        end
    end

    -- 3. Closest enemy player on screen (authentic Darling Hub fallback)
    local camera = Workspace.CurrentCamera
    if not camera then return nil end
    local viewport = camera.ViewportSize
    local screenCenter = Vector2.new(viewport.X / 2, viewport.Y / 2)
    local closestPart = nil
    local shortestDist = math.huge

    local lp = Players.LocalPlayer or LocalPlayer
    for _, p in ipairs(Players:GetPlayers()) do
        if p ~= lp and p.Character and isAlive(p.Character) then
            local hrp = p.Character:FindFirstChild("HumanoidRootPart") or p.Character:FindFirstChild("Head")
            if hrp then
                local sPos, onScreen = camera:WorldToViewportPoint(hrp.Position)
                if onScreen and sPos.Z > 0 then
                    local d = (Vector2.new(sPos.X, sPos.Y) - screenCenter).Magnitude
                    if d < shortestDist then
                        shortestDist = d
                        closestPart = hrp
                    end
                end
            end
        end
    end

    return closestPart
end

local function getOriginPosition(lpHRP)
    local camera = Workspace.CurrentCamera
    local viewport = camera and camera.ViewportSize or Vector2.new(800, 600)

    if currentOrigin == "Mouse" and not UserInputService.TouchEnabled then
        local m = UserInputService:GetMouseLocation()
        if m.X > 0 and m.Y > 0 then return m end
    elseif currentOrigin == "Bottom" then
        return Vector2.new(viewport.X / 2, viewport.Y - 10)
    elseif currentOrigin == "Player" and lpHRP and camera then
        local sPos, onScreen = camera:WorldToViewportPoint(lpHRP.Position)
        if onScreen and sPos.Z > 0 then
            return Vector2.new(sPos.X, sPos.Y)
        end
    end
    return Vector2.new(viewport.X / 2, viewport.Y / 2)
end

local function render()
 local camera=Workspace.CurrentCamera;local target=resolveTargetPart()
 local char=LocalPlayer.Character;local root=char and char:FindFirstChild('HumanoidRootPart')
 if not camera or not target or not target.Parent then line.Visible=false;endpoint.Visible=false;beam.Enabled=false;return end
 local projected,onScreen=camera:WorldToViewportPoint(target.Position)
 local c=rainbow and Color3.fromHSV((os.clock()/8)%1,.32,1)or color
 local two=currentType~='3D Beam' and onScreen and projected.Z>0
 line.Visible=two;endpoint.Visible=two
 if two then
  local first=getOriginPosition(root);local last=Vector2.new(projected.X,projected.Y);local delta=last-first
  line.Position=UDim2.fromOffset((first.X+last.X)/2,(first.Y+last.Y)/2);line.Size=UDim2.fromOffset(delta.Magnitude,thickness);line.Rotation=math.deg(math.atan2(delta.Y,delta.X));line.BackgroundColor3=c
  endpoint.Position=UDim2.fromOffset(last.X,last.Y);endpoint.BackgroundColor3=c
 end
 beam.Enabled=currentType~='2D Line' and root~=nil
 if beam.Enabled then a0.WorldPosition=root.Position;a1.WorldPosition=target.Position;beam.Color=ColorSequence.new(c)end
end
function M.enable()if enabled then return end;enabled=true;build();gui.Enabled=true;connection=Scope:Connect(RunService.RenderStepped,render);_G.G_SilentAimShowLine=true;_G.DarlingTracersVisible=true end
function M.disable()enabled=false;if connection then connection:Disconnect();connection=nil end;if gui then gui.Enabled=false;beam.Enabled=false end;_G.G_SilentAimShowLine=false;_G.DarlingTracersVisible=false end
function M.setVisible(v)if v then M.enable()else M.disable()end end
function M.setColor(v)if v=='Rainbow'then rainbow=true elseif typeof(v)=='Color3'then color=v;rainbow=false end end
function M.setRainbow(v)rainbow=v==true end
function M.setThickness(v)thickness=math.clamp(tonumber(v)or 1,1,6)end
function M.setType(v)if v=='Both'or v=='2D Line'or v=='3D Beam'then currentType=v end end
function M.setOrigin(v)if v=='Player'or v=='Center'or v=='Bottom'or v=='Mouse'then currentOrigin=v end end
function M.destroy()M.disable();if gui then gui:Destroy();gui=nil end;if holder then holder:Destroy();holder=nil end end
return M
