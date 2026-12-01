-- Supplied Race V4 visual sequence, with owned assets and native Winter Soul controls.
local owned,activeTweens,activeTracks={},{},{}
local accessoryTween,hudTween
local generation=0;local savedCamera,savedFOV;local MoveWithSkills=false
local threadGeneration=setmetatable({},{__mode='k'})
local nativeTask=task
local function currentThread()return threadGeneration[coroutine.running()]==generation end
local function new(class,parent)
 local o=Scope:New(class,parent);owned[o]=true;o.Destroying:Once(function()owned[o]=nil end);return o
end
local V4Tweens={Create=function(_,o,info,props)
 local tween=Scope.TweenService:Create(o,info,props);activeTweens[tween]=true;tween.Completed:Once(function()activeTweens[tween]=nil end);return tween
end}
local task={wait=nativeTask.wait}
function task.spawn(fn,...)local args=table.pack(...);local token=generation;return nativeTask.spawn(function()if token~=generation then return end;threadGeneration[coroutine.running()]=token;fn(table.unpack(args,1,args.n))end)end
function task.delay(n,fn,...)local args=table.pack(...);local token=generation;return nativeTask.delay(n,function()if token~=generation then return end;threadGeneration[coroutine.running()]=token;fn(table.unpack(args,1,args.n))end)end
local function isCurrent()return currentThread()end
--[[
    ========================================================================
    Blox Fruits - Race V4 Ultimate Visual Hub (Client-Side) v2.0
    Hecho para: Antho
    Basado en los módulos oficiales del Tercer Mar (RaceTransformation.Main & RaceAwakenings)
    Librería UI: Rayfield
    ========================================================================
]]

local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local TweenService = V4Tweens
local RunService = game:GetService("RunService")
local Lighting = game:GetService("Lighting")
local Debris = game:GetService("Debris")

local LocalPlayer = Players.LocalPlayer
local Camera = workspace.CurrentCamera

-- Módulos del Juego
local EffectModule
pcall(function()
    EffectModule = require(RS:WaitForChild("Effect", 3))
end)

local UtilModule
pcall(function()
    UtilModule = require(RS:WaitForChild("Util", 3))
end)

-- Configuración exhaustiva de cada Raza V4
local RaceConfig = {
    ["Human"] = {
        DisplayName = "Humano V4 (Psycho Berserker)",
        RaceName = "Human",
        Color1 = Color3.fromRGB(255, 30, 30),
        Color2 = Color3.fromRGB(110, 5, 5),
        Color3 = Color3.fromRGB(255, 140, 140),
        AuraSound = "RaceAura5",
        EyeColor = Color3.fromRGB(255, 0, 0),
        Description = "Aura berserker roja, ojos brillantes carmesí y estelas de velocidad psycho."
    },
    ["Mink"] = {
        DisplayName = "Mink V4 (Torbellino Eléctrico)",
        RaceName = "Mink",
        Color1 = Color3.fromRGB(255, 230, 20),
        Color2 = Color3.fromRGB(190, 140, 0),
        Color3 = Color3.fromRGB(255, 255, 210),
        AuraSound = "RaceAura2",
        EyeColor = Color3.fromRGB(255, 240, 50),
        Description = "Orejas de conejo, relámpagos constantes, chispas doradas y anillo en los pies."
    },
    ["Fishman"] = {
        DisplayName = "Fishman / Shark V4 (Cuerpo de Agua)",
        RaceName = "Fishman",
        Color1 = Color3.fromRGB(0, 200, 255),
        Color2 = Color3.fromRGB(0, 45, 150),
        Color3 = Color3.fromRGB(190, 245, 255),
        AuraSound = "RaceAura6",
        EyeColor = Color3.fromRGB(0, 220, 255),
        Description = "Aletas de tiburón en espalda y brazos, cola marina, remolino y anillo de agua."
    },
    ["Skypiea"] = {
        DisplayName = "Skypiea / Angel V4 (Soberanía Divina)",
        RaceName = "Skypiea",
        Color1 = Color3.fromRGB(255, 255, 230),
        Color2 = Color3.fromRGB(230, 185, 35),
        Color3 = Color3.fromRGB(255, 255, 255),
        AuraSound = "RaceAura3",
        EyeColor = Color3.fromRGB(255, 255, 180),
        Description = "Alas celestiales animadas, halo dorado resplandeciente y juicio celestial."
    },
    ["Ghoul"] = {
        DisplayName = "Ghoul V4 (Expansión de Dominio)",
        RaceName = "Ghoul",
        Color1 = Color3.fromRGB(180, 20, 255),
        Color2 = Color3.fromRGB(60, 0, 95),
        Color3 = Color3.fromRGB(235, 150, 255),
        AuraSound = "RaceAura1",
        EyeColor = Color3.fromRGB(255, 0, 80),
        Description = "Cuernos demoníacos, tentáculos Kagune, niebla de sangre y enjambre de cuervos."
    },
    ["Cyborg"] = {
        DisplayName = "Cyborg V4 (Sobrecarga de Energía)",
        RaceName = "Cyborg",
        Color1 = Color3.fromRGB(0, 245, 255),
        Color2 = Color3.fromRGB(0, 90, 160),
        Color3 = Color3.fromRGB(200, 255, 255),
        AuraSound = "RaceAura4",
        EyeColor = Color3.fromRGB(0, 255, 255),
        Description = "Alas tecnológicas neón, núcleo de reactor en pecho y descargas de dron."
    },
    ["Draco"] = {
        DisplayName = "Draco V4 (Furia Volcánica)",
        RaceName = "Draco",
        Color1 = Color3.fromRGB(255, 85, 0),
        Color2 = Color3.fromRGB(140, 15, 0),
        Color3 = Color3.fromRGB(255, 220, 60),
        AuraSound = "RaceAura7",
        EyeColor = Color3.fromRGB(255, 100, 0),
        Description = "Alas de dragón en llamas, cuernos de dragón, estelas de magma y rugido de fuego."
    }
}

-- Variables de Estado
local CurrentSelectedRace = "Human"
local IsV4Active = false
local PermanentAura = false
local Enable3DModels = true
local EnableScreenHUD = true
local EnableSound = true
local UseCustomColor = false
local CustomColor = Color3.fromRGB(255, 255, 255)
local WingsScale = 1.0

local ActiveAccessories = {}
local ActiveEmitters = {}
local ActiveSounds = {}

local function getCharacter()
    return LocalPlayer.Character or LocalPlayer.CharacterAdded:Wait()
end

local function getRoot()
    local char = getCharacter()
    return char:WaitForChild("HumanoidRootPart", 5)
end

-- ========================================================================
-- SISTEMA DE ACCESORIOS 3D REALES
-- ========================================================================

local function clearAccessories()
    if accessoryTween then accessoryTween:Cancel();accessoryTween=nil end
    for _, obj in pairs(ActiveAccessories) do
        if obj and obj.Parent then
            pcall(function() obj:Destroy() end)
        end
    end
    ActiveAccessories = {}
end

local function createAccessoryPart(name, meshId, textureId, size, offset, rotation, weldToPart, color, material)
    local part=new("Part");part.Name=name;part.Size=size*WingsScale;part.CanCollide=false;part.CanTouch=false;part.CanQuery=false;part.Massless=true
    part.Color=color or Color3.new(1,1,1);part.Material=material or Enum.Material.Neon
    local mesh=new("SpecialMesh",part);mesh.MeshType=Enum.MeshType.FileMesh;mesh.MeshId=meshId;mesh.TextureId=textureId or "";mesh.Scale=Vector3.new(1,1,1)*WingsScale
    local weld=new("Weld",part);weld.Name="VisualWeld";weld.Part0=weldToPart;weld.Part1=part;weld.C0=offset*rotation
    part.CFrame=weldToPart.CFrame*weld.C0;part.Parent=weldToPart.Parent;table.insert(ActiveAccessories,part);return part
end

local function spawnRaceAccessories(raceKey)
    if not Enable3DModels then return end
    local char = getCharacter()
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    local head = char:FindFirstChild("Head")
    local rightArm = char:FindFirstChild("RightUpperArm") or char:FindFirstChild("Right Arm")
    local leftArm = char:FindFirstChild("LeftUpperArm") or char:FindFirstChild("Left Arm")
    if not torso or not head then return end

    clearAccessories()
    local info = RaceConfig[raceKey]
    local primaryColor = UseCustomColor and CustomColor or info.Color1

    if raceKey == "Skypiea" then
        -- Alas Celestiales
        local wings = createAccessoryPart(
            "AngelWingsV4",
            "rbxassetid://10470900574",
            "",
            Vector3.new(2.2, 3.8, 6.0),
            CFrame.new(0, 0.5, 0.7),
            CFrame.Angles(0, math.rad(180), 0),
            torso,
            primaryColor,
            Enum.Material.Neon
        )
        
        local flapTween=TweenService:Create(wings.VisualWeld,TweenInfo.new(1.2,Enum.EasingStyle.Sine,Enum.EasingDirection.InOut,-1,true),{C0=CFrame.new(0,.6,.65)*CFrame.Angles(math.rad(8),math.rad(180),math.rad(12))})
        accessoryTween=flapTween;flapTween:Play()

        -- Halo Sagrado Flotante
        local halo = new("Part")
        halo.Name = "AngelHalo"
        halo.Shape = Enum.PartType.Cylinder
        halo.Size = Vector3.new(0.15, 2.2, 2.2) * WingsScale
        halo.Color = Color3.fromRGB(255, 235, 120)
        halo.Material = Enum.Material.Neon
        halo.CanCollide = false
        halo.Massless = true
        halo.CFrame = head.CFrame * CFrame.new(0, 1.6, 0) * CFrame.Angles(math.rad(90), 0, 0)

        local haloWeld = new("WeldConstraint")
        haloWeld.Part0 = head
        haloWeld.Part1 = halo
        haloWeld.Parent = halo
        halo.Parent = char
        table.insert(ActiveAccessories, halo)

    elseif raceKey == "Cyborg" then
        createAccessoryPart(
            "CyborgWingsV4",
            "rbxassetid://10430660325",
            "",
            Vector3.new(1.6, 3.5, 2.6),
            CFrame.new(0, 0.3, 0.65),
            CFrame.Angles(0, math.rad(180), 0),
            torso,
            primaryColor,
            Enum.Material.Neon
        )

        local core = new("Part")
        core.Name = "CyborgCore"
        core.Shape = Enum.PartType.Ball
        core.Size = Vector3.new(0.7, 0.7, 0.7) * WingsScale
        core.Color = Color3.fromRGB(0, 240, 255)
        core.Material = Enum.Material.Neon
        core.CanCollide = false
        core.Massless = true
        core.CFrame = torso.CFrame * CFrame.new(0, 0.3, -0.6)

        local coreWeld = new("WeldConstraint")
        coreWeld.Part0 = torso
        coreWeld.Part1 = core
        coreWeld.Parent = core
        core.Parent = char
        table.insert(ActiveAccessories, core)

    elseif raceKey == "Fishman" then
        createAccessoryPart(
            "SharkFinBack",
            "rbxassetid://113668647992739",
            "rbxassetid://94213816729974",
            Vector3.new(1.5, 2.5, 2.2),
            CFrame.new(0, 0.2, 0.65),
            CFrame.Angles(0, math.rad(180), 0),
            torso,
            primaryColor,
            Enum.Material.SmoothPlastic
        )

        if leftArm then
            createAccessoryPart("SharkFinL", "rbxassetid://84360153678346", "rbxassetid://140447138573990", Vector3.new(0.8, 1.4, 0.8), CFrame.new(-0.2, 0, 0.1), CFrame.Angles(0, 0, 0), leftArm, primaryColor, Enum.Material.SmoothPlastic)
        end
        if rightArm then
            createAccessoryPart("SharkFinR", "rbxassetid://100600122168173", "rbxassetid://140447138573990", Vector3.new(0.8, 1.4, 0.8), CFrame.new(0.2, 0, 0.1), CFrame.Angles(0, 0, 0), rightArm, primaryColor, Enum.Material.SmoothPlastic)
        end

    elseif raceKey == "Mink" then
        createAccessoryPart(
            "MinkBunnyEars",
            "rbxassetid://227430350",
            "",
            Vector3.new(1.4, 1.8, 1.2),
            CFrame.new(0, 1.1, 0),
            CFrame.Angles(0, math.rad(180), 0),
            head,
            Color3.fromRGB(250, 250, 245),
            Enum.Material.SmoothPlastic
        )

    elseif raceKey == "Ghoul" then
        local function makeHorn(offsetX, rotZ)
            local horn = new("Part")
            horn.Size = Vector3.new(0.3, 1.1, 0.3) * WingsScale
            horn.Color = Color3.fromRGB(30, 0, 40)
            horn.Material = Enum.Material.Neon
            horn.CanCollide = false
            horn.Massless = true
            horn.CFrame = head.CFrame * CFrame.new(offsetX, 0.9, -0.2) * CFrame.Angles(math.rad(25), 0, math.rad(rotZ))
            local w = new("WeldConstraint")
            w.Part0 = head
            w.Part1 = horn
            w.Parent = horn
            horn.Parent = char
            table.insert(ActiveAccessories, horn)
        end
        makeHorn(-0.5, -25)
        makeHorn(0.5, 25)

    elseif raceKey == "Draco" then
        createAccessoryPart(
            "DragonWings",
            "rbxassetid://10470900574",
            "",
            Vector3.new(2.5, 3.8, 6.2),
            CFrame.new(0, 0.4, 0.7),
            CFrame.Angles(0, math.rad(180), 0),
            torso,
            Color3.fromRGB(255, 60, 0),
            Enum.Material.Neon
        )
    end
end

-- ========================================================================
-- SISTEMA DE AURA DE CUERPO COMPLETO & OJOS BRILLANTES
-- ========================================================================

local function clearAuras()
    for _, emit in pairs(ActiveEmitters) do
        if emit and emit.Parent then
            pcall(function() emit:Destroy() end)
        end
    end
    ActiveEmitters = {}

    for _, snd in pairs(ActiveSounds) do
        if snd and snd.Parent then
            pcall(function()
                snd:Stop()
                snd:Destroy()
            end)
        end
    end
    ActiveSounds = {}
end

local function attachBodyAura(raceKey)
    local char = getCharacter()
    local root = char:FindFirstChild("HumanoidRootPart")
    local torso = char:FindFirstChild("UpperTorso") or char:FindFirstChild("Torso")
    local head = char:FindFirstChild("Head")
    if not root or not torso then return end

    clearAuras()
    local info = RaceConfig[raceKey] or RaceConfig["Human"]
    local col1 = UseCustomColor and CustomColor or info.Color1
    local col2 = info.Color2

    -- Llamas de Energía V4
    local attachment = new("Attachment")
    attachment.Name = "V4AuraAttachment"
    attachment.Parent = torso
    table.insert(ActiveEmitters, attachment)

    local fire = new("ParticleEmitter")
    fire.Texture = "rbxassetid://2917185051"
    fire.Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, col1),
        ColorSequenceKeypoint.new(0.7, col2),
        ColorSequenceKeypoint.new(1, Color3.new(0, 0, 0))
    })
    fire.LightEmission = 0.85
    fire.LightInfluence = 0
    fire.Size = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1.2),
        NumberSequenceKeypoint.new(0.6, 2.5),
        NumberSequenceKeypoint.new(1, 0)
    })
    fire.Transparency = NumberSequence.new({
        NumberSequenceKeypoint.new(0, 0.2),
        NumberSequenceKeypoint.new(0.8, 0.4),
        NumberSequenceKeypoint.new(1, 1)
    })
    fire.Lifetime = NumberRange.new(0.6, 1.2)
    fire.Rate = 45
    fire.Speed = NumberRange.new(2, 5)
    fire.SpreadAngle = Vector2.new(45, 45)
    fire.EmissionDirection = Enum.NormalId.Top
    fire.LockedToPart = true
    fire.Parent = attachment
    table.insert(ActiveEmitters, fire)

    -- Chispas / Relámpagos de Poder
    local sparks = new("ParticleEmitter")
    sparks.Texture = "rbxassetid://258129523"
    sparks.Color = ColorSequence.new(col1)
    sparks.LightEmission = 1
    sparks.Size = NumberSequence.new(0.6, 0.1)
    sparks.Lifetime = NumberRange.new(0.3, 0.7)
    sparks.Rate = 35
    sparks.Speed = NumberRange.new(4, 9)
    sparks.SpreadAngle = Vector2.new(180, 180)
    sparks.Parent = attachment
    table.insert(ActiveEmitters, sparks)

    -- Luz Dinámica
    local light = new("PointLight")
    light.Color = col1
    light.Range = 18
    light.Brightness = 2.5
    light.Shadows = false
    light.Parent = torso
    table.insert(ActiveEmitters, light)

    -- Brillo en los Ojos
    if head then
        local eyeAttach = new("Attachment")
        eyeAttach.Position = Vector3.new(0, 0.2, -0.6)
        eyeAttach.Parent = head
        table.insert(ActiveEmitters, eyeAttach)

        local eyeGlow = new("ParticleEmitter")
        eyeGlow.Texture = "rbxassetid://258129523"
        eyeGlow.Color = ColorSequence.new(info.EyeColor)
        eyeGlow.LightEmission = 1
        eyeGlow.Size = NumberSequence.new(0.4, 0.1)
        eyeGlow.Lifetime = NumberRange.new(0.15, 0.3)
        eyeGlow.Rate = 20
        eyeGlow.Speed = NumberRange.new(0.5, 1)
        eyeGlow.LockedToPart = true
        eyeGlow.Parent = eyeAttach
        table.insert(ActiveEmitters, eyeGlow)
    end

    -- Sonido en Bucle
    if EnableSound then
        local sound = new("Sound")
        sound.SoundId = "rbxassetid://18605584930"
        sound.Volume = 1.2
        sound.Looped = true
        sound.RollOffMaxDistance = 100
        sound.RollOffMinDistance = 15
        sound.Parent = root
        sound:Play()
        table.insert(ActiveSounds, sound)
    end
end

-- ========================================================================
-- HUD / MEDIDOR DE DESPERTAR V4 EN PANTALLA
-- ========================================================================

local ScreenGuiHUD = nil

local function toggleScreenHUD(enabled, raceKey)
    if hudTween then hudTween:Cancel();hudTween=nil end
    if not enabled then
        if ScreenGuiHUD then
            pcall(function() ScreenGuiHUD:Destroy() end)
            ScreenGuiHUD = nil
        end
        return
    end

    local playerGui = LocalPlayer:WaitForChild("PlayerGui", 5)
    if not playerGui then return end

    if ScreenGuiHUD then
        ScreenGuiHUD:Destroy()
    end

    local info = RaceConfig[raceKey] or RaceConfig["Human"]
    local col = UseCustomColor and CustomColor or info.Color1

    ScreenGuiHUD = new("ScreenGui")
    ScreenGuiHUD.Name = "ClientV4_AwakeningHUD"
    ScreenGuiHUD.ResetOnSpawn = false
    ScreenGuiHUD.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

    local vignette = new("ImageLabel")
    vignette.BackgroundTransparency = 1
    vignette.Size = UDim2.new(1, 0, 1, 0)
    vignette.Image = "http://www.roblox.com/asset/?id=7299611278"
    vignette.ImageColor3 = col
    vignette.ImageTransparency = 0.55
    vignette.ScaleType = Enum.ScaleType.Stretch
    vignette.Parent = ScreenGuiHUD

    local pulseTween = TweenService:Create(vignette, TweenInfo.new(1.5, Enum.EasingStyle.Sine, Enum.EasingDirection.InOut, -1, true), {
        ImageTransparency = 0.8
    })
    hudTween=pulseTween;pulseTween:Play()

    local indicator = new("Frame")
    indicator.AnchorPoint = Vector2.new(0.5, 1)
    indicator.Position = UDim2.new(0.5, 0, 1, -85)
    indicator.Size = UDim2.new(0, 220, 0, 28)
    indicator.BackgroundColor3 = Color3.fromRGB(15, 15, 20)
    indicator.BackgroundTransparency = 0.3
    indicator.BorderSizePixel = 0

    local uiCorner = new("UICorner")
    uiCorner.CornerRadius = UDim.new(0, 8)
    uiCorner.Parent = indicator

    local uiStroke = new("UIStroke")
    uiStroke.Color = col
    uiStroke.Thickness = 2
    uiStroke.Parent = indicator

    local label = new("TextLabel")
    label.Size = UDim2.new(1, 0, 1, 0)
    label.BackgroundTransparency = 1
    label.Text = "⚡ " .. string.upper(info.RaceName) .. " V4 PREVIEW"
    label.TextColor3 = col
    label.Font = Enum.Font.GothamBold
    label.TextSize = 13
    label.Parent = indicator

    indicator.Parent = ScreenGuiHUD
    ScreenGuiHUD.Parent = playerGui
end

-- ========================================================================
-- FUNCIONES DE TRANSFORMACIÓN Y REINICIO
-- ========================================================================

local function setRaceValues(active,raceKey)
    local char=LocalPlayer.Character;if char then char:SetAttribute("WinterSoulV4Preview",active and raceKey or nil)end
end
local function cleanupAll()
    generation+=1;IsV4Active=false;PermanentAura=false
    for tween in pairs(table.clone(activeTweens))do pcall(function()tween:Cancel()end)end;table.clear(activeTweens)
    for _,track in ipairs(activeTracks)do pcall(function()track:Stop(.15)end)end;table.clear(activeTracks)
    clearAccessories();clearAuras();toggleScreenHUD(false);setRaceValues(false)
    for object in pairs(table.clone(owned))do pcall(function()object:Destroy()end)end;table.clear(owned)
    if savedCamera and savedFOV then pcall(function()savedCamera.FieldOfView=savedFOV end)end;savedCamera=nil;savedFOV=nil
end

local function playAwakeningAnimation()
    local char = getCharacter()
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not hum then return end

    local anim = new("Animation")
    anim.AnimationId = "rbxassetid://10122845177"
    local animator=hum:FindFirstChildOfClass("Animator")or new("Animator",hum)
    local track = animator:LoadAnimation(anim)
    activeTracks[#activeTracks+1]=track
    track.Priority = Enum.AnimationPriority.Action4
    track:Play()
end

local function triggerFullV4Transformation(raceKey, isFast)
    local char = getCharacter()
    local root = getRoot()
    local hum = char:WaitForChild("Humanoid", 5)
    if not root or not hum then return end

    cleanupAll()
    IsV4Active = true
    savedCamera=workspace.CurrentCamera;savedFOV=savedCamera.FieldOfView;Camera=savedCamera
    local info = RaceConfig[raceKey] or RaceConfig["Human"]
    local col1 = UseCustomColor and CustomColor or info.Color1
    local col2 = info.Color2
    local col3 = info.Color3

    pcall(playAwakeningAnimation)
    setRaceValues(true, raceKey)
    spawnRaceAccessories(raceKey)

    local successEffect = false
    if EffectModule then
        local success, _ = pcall(function()
            EffectModule.new("RaceTransformation.Main"):play({
                Character = char,
                player = LocalPlayer,
                Race = info.RaceName,
                Color1 = col1,
                Color2 = col2,
                Color3 = col3,
                Mastery = isFast or false
            })
        end)
        successEffect = success
    end

    -- Fallback Automático si el módulo no responde
    if not successEffect then
        task.spawn(function()
            local sStart = new("Sound")
            sStart.SoundId = "rbxassetid://9114223175"
            sStart.Volume = 2
            sStart.Parent = root
            sStart:Play()
            Debris:AddItem(sStart, 4)

            local tweenFOV1 = TweenService:Create(Camera, TweenInfo.new(isFast and 0.8 or 1.5, Enum.EasingStyle.Sine), {FieldOfView = 58})
            tweenFOV1:Play()

            local chargeAttach = new("Attachment")
            chargeAttach.CFrame = CFrame.new(0, -2.5, 0)
            chargeAttach.Parent = root
            Debris:AddItem(chargeAttach, isFast and 1.6 or 3.2)

            local chargeEmitter = new("ParticleEmitter")
            chargeEmitter.Texture = "rbxassetid://2917185051"
            chargeEmitter.Color = ColorSequence.new(col1, col2)
            chargeEmitter.Size = NumberSequence.new(1, 4)
            chargeEmitter.Speed = NumberRange.new(10, 25)
            chargeEmitter.EmissionDirection = Enum.NormalId.Top
            chargeEmitter.Lifetime = NumberRange.new(0.4, 0.8)
            chargeEmitter.Rate = 80
            chargeEmitter.Parent = chargeAttach

            task.wait(isFast and 1.5 or 3.0)
            if not isCurrent() then return end

            local sExplode = new("Sound")
            sExplode.SoundId = "rbxassetid://9114223594"
            sExplode.Volume = 3
            sExplode.Parent = root
            sExplode:Play()
            Debris:AddItem(sExplode, 5)

            Camera.FieldOfView = 105
            TweenService:Create(Camera, TweenInfo.new(0.6, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), {FieldOfView = 70}):Play()

            local cc = new("ColorCorrectionEffect")
            cc.TintColor = col3
            cc.Brightness = 0.2
            cc.Parent = Lighting
            TweenService:Create(cc, TweenInfo.new(0.5), {Brightness = 0, TintColor = Color3.fromRGB(255, 255, 255)}):Play()
            Debris:AddItem(cc, 0.6)
        end)
    end

    task.delay(isFast and 1.6 or 3.2, function()
        if not isCurrent() then return end
        attachBodyAura(raceKey)
        toggleScreenHUD(EnableScreenHUD, raceKey)

        if raceKey == "Mink" and EffectModule then
            pcall(function() EffectModule.new("RaceAwakenings.LightningRing"):play({ Character = char }) end)
        elseif raceKey == "Fishman" and EffectModule then
            pcall(function() EffectModule.new("RaceAwakenings.SplashRing"):play({ Character = char }) end)
        end
    end)
end

local function setPermanentV4Mode(active, raceKey)
    if active then
        cleanupAll()
        IsV4Active = true
        PermanentAura = true
        setRaceValues(true, raceKey)
        spawnRaceAccessories(raceKey)
        attachBodyAura(raceKey)
        toggleScreenHUD(EnableScreenHUD, raceKey)

        local char = getCharacter()
        if raceKey == "Mink" and EffectModule then
            pcall(function() EffectModule.new("RaceAwakenings.LightningRing"):play({ Character = char }) end)
        elseif raceKey == "Fishman" and EffectModule then
            pcall(function() EffectModule.new("RaceAwakenings.SplashRing"):play({ Character = char }) end)
        end
    else
        cleanupAll()
    end
end

-- ========================================================================
-- HABILIDADES VISUALES POR RAZA (VFX)
-- ========================================================================

local function executeV4Skill(skillId)
    local char = getCharacter()
    local root = getRoot()
    local hum = char:FindFirstChildOfClass("Humanoid")
    if not root then return end

    if skillId == "Human_Flash" then
        local goal = root.CFrame * CFrame.new(0, 0, -45)
        if EffectModule then
            pcall(function()
                EffectModule.new("RaceAwakenings.Human"):play({
                    Root = root,
                    originPos = root.CFrame,
                    goalPos = goal.Position,
                    level = 3
                })
            end)
        end
        local part = new("Part")
        part.Size = Vector3.new(3, 5, 3)
        part.CFrame = root.CFrame
        part.Color = Color3.fromRGB(255, 20, 20)
        part.Material = Enum.Material.Neon
        part.CanCollide = false
        part.Anchored = true
        part.Parent = workspace
        TweenService:Create(part, TweenInfo.new(0.4), {Transparency = 1, Size = Vector3.new(0, 0, 0)}):Play()
        Debris:AddItem(part, 0.4)
        if MoveWithSkills then root.CFrame = goal end

    elseif skillId == "Mink_Dash" then
        if EffectModule then
            pcall(function()
                EffectModule.new("RaceAwakenings.Mink"):play({
                    Root = root,
                    CFrame = root.CFrame,
                    position = root.Position
                })
            end)
        end
        local s = new("Sound")
        s.SoundId = "rbxassetid://9114223380"
        s.Volume = 2
        s.Parent = root
        s:Play()
        Debris:AddItem(s, 2)
        if MoveWithSkills then root.CFrame = root.CFrame * CFrame.new(0, 0, -55)end

    elseif skillId == "Cyborg_Jump" then
        if EffectModule then
            pcall(function()
                EffectModule.new("RaceAwakenings.CyborgJump"):play({
                    CFrame = root.CFrame,
                    RootPart = root,
                    Strong = true,
                    Replicated = false
                })
            end)
        end
        if MoveWithSkills then root.AssemblyLinearVelocity = Vector3.new(0, 95, 0)end

    elseif skillId == "Cyborg_Drone" then
        if EffectModule then
            pcall(function()
                EffectModule.new("RaceAwakenings.CyborgDrone"):play({
                    Character = char,
                    Root = root,
                    TargetPosition = root.Position + Camera.CFrame.LookVector * 120,
                    Origin = root.Position + Vector3.new(0, 5, 0)
                })
            end)
        end

    elseif skillId == "Skypiea_Heaven" then
        if EffectModule then
            pcall(function()
                EffectModule.new("RaceAwakenings.Skypiean"):play({
                    Index = 3,
                    Operation = 0,
                    Root = root,
                    Humanoid = hum,
                    ID = math.random(1000, 9999)
                })
            end)
        end

    elseif skillId == "Ghoul_Crow" then
        if EffectModule then
            pcall(function()
                EffectModule.new("RaceAwakenings.Ghoul"):play({
                    Character = char,
                    Root = root,
                    Origin = root.Position,
                    Target = root.CFrame * CFrame.new(0, 0, -35)
                })
            end)
        end

    elseif skillId == "Fishman_WaterBody" then
        if EffectModule then
            pcall(function()
                EffectModule.new("RaceAwakenings.SplashRing"):play({
                    Character = char
                })
            end)
        end
    end
end

-- ========================================================================
-- INTERFAZ DE USUARIO CON RAYFIELD
-- ========================================================================


local API={}
function API.Select(race)assert(RaceConfig[race],"Unknown visual race");CurrentSelectedRace=race;if IsV4Active then setPermanentV4Mode(true,race)end end
function API.Play(fast)triggerFullV4Transformation(CurrentSelectedRace,fast==true)end
function API.SetPermanent(value)setPermanentV4Mode(value,CurrentSelectedRace)end
function API.SetModels(value)Enable3DModels=value;if IsV4Active then if value then spawnRaceAccessories(CurrentSelectedRace)else clearAccessories()end end end
function API.SetHUD(value)EnableScreenHUD=value;if IsV4Active then toggleScreenHUD(value,CurrentSelectedRace)end end
function API.SetSound(value)EnableSound=value;for _,sound in ipairs(ActiveSounds)do sound.Volume=value and 1.2 or 0 end end
function API.SetScale(value)WingsScale=math.clamp(tonumber(value)or 1,.5,2);if IsV4Active then spawnRaceAccessories(CurrentSelectedRace)end end
function API.SetColor(hex)
 hex=tostring(hex):gsub('#','');assert(hex:match('^%x%x%x%x%x%x$'),"Use a six-digit color.")
 CustomColor=Color3.fromRGB(tonumber(hex:sub(1,2),16),tonumber(hex:sub(3,4),16),tonumber(hex:sub(5,6),16))
 if IsV4Active and UseCustomColor then attachBodyAura(CurrentSelectedRace);spawnRaceAccessories(CurrentSelectedRace);toggleScreenHUD(EnableScreenHUD,CurrentSelectedRace)end
end
function API.SetCustom(value)UseCustomColor=value;if IsV4Active then attachBodyAura(CurrentSelectedRace);spawnRaceAccessories(CurrentSelectedRace)end end
function API.SetMovement(value)MoveWithSkills=value==true end
function API.Skill(skill)executeV4Skill(skill)end
function API.Reset()cleanupAll()end
API.Destroy=API.Reset
Scope:Connect(LocalPlayer.CharacterRemoving,API.Reset)
Scope.Hooks[#Scope.Hooks+1]=API.Reset
return API
