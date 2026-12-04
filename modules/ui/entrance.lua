-- Supplied cinematic adapted only for branding, loading removal, skip styling and owned lifetime.
return function(window,onFinished)
local nativeTask=task
local finished=false
local timers,activeTweens={},{}
local task={delay=function(delay,callback)
    local thread
    thread=nativeTask.delay(delay,function()
        timers[thread]=nil
        if not finished then callback()end
    end)
    timers[thread]=true;return thread
end}
--[[
    ANIME CINEMATIC INTRO  |  single script, no external assets
    Client-side visuals only. Change the CONFIG table to customize.
]]

local CONFIG = {
    TITLE    = "WINTER SOUL",
    SUBTITLE = "by Darling",
    TAGLINE  = "",
    MAIN     = Color3.fromRGB(150, 80, 255),
    ACCENT   = Color3.fromRGB(60, 220, 255),
    HOT      = Color3.fromRGB(255, 70, 170),
}

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local RunService       = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local player = Players.LocalPlayer
local LOW = UserInputService.TouchEnabled      -- lighter effects on phones/tablets
local WHITE = Color3.new(1, 1, 1)
local BLACK = Color3.new(0, 0, 0)
local rng = Random.new()

-- remove a previous run
local env = {}

---------------------------------------------------------------- helpers
local function new(class, props, parent)
    local obj = Instance.new(class)
    for k, v in pairs(props) do obj[k] = v end
    if obj:IsA("GuiObject")or class=="ScreenGui"then obj.AutoLocalize=false end
    obj.Parent = parent
    return obj
end

local function frame(parent, props)
    local f = Instance.new("Frame")
    f.BorderSizePixel = 0
    f.AnchorPoint = Vector2.new(0.5, 0.5)
    f.Position = UDim2.fromScale(0.5, 0.5)
    f.BackgroundColor3 = WHITE
    for k, v in pairs(props) do f[k] = v end
    f.Parent = parent
    return f
end

local function round(obj)
    new("UICorner", { CornerRadius = UDim.new(1, 0) }, obj)
    return obj
end

local function tween(obj, time, goal, style, dir, delayTime)
    local t = TweenService:Create(obj, TweenInfo.new(time,
        style or Enum.EasingStyle.Quint, dir or Enum.EasingDirection.Out,
        0, false, delayTime or 0), goal)
    activeTweens[t]=true
    t.Completed:Once(function()activeTweens[t]=nil end)
    t:Play()
    return t
end

local function fadeEnds()
    return NumberSequence.new({
        NumberSequenceKeypoint.new(0, 1),
        NumberSequenceKeypoint.new(0.5, 0),
        NumberSequenceKeypoint.new(1, 1),
    })
end

---------------------------------------------------------------- root gui
local gui = Instance.new("ScreenGui")
gui.Name = "WinterSoulCinematic"
gui.IgnoreGuiInset = true
gui.ResetOnSpawn = false
gui.DisplayOrder = window.Gui.DisplayOrder + 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
pcall(function() gui.ScreenInsets = Enum.ScreenInsets.None end)

gui.Parent = window.Gui.Parent

local connection
local function destroyAll()
    if finished then return end
    finished = true
    for thread in pairs(timers)do if thread~=coroutine.running()then pcall(nativeTask.cancel,thread)end end
    table.clear(timers)
    for t in pairs(activeTweens)do pcall(function()t:Cancel()end)end
    table.clear(activeTweens)
    if connection then connection:Disconnect() connection = nil end
    if gui then gui:Destroy() end
    if onFinished then onFinished()end
end
env.AnimeIntroStop = destroyAll

local root = frame(gui, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Active = true })
local scene = frame(root, { Size = UDim2.fromScale(1, 1), ClipsDescendants = true, ZIndex = 1 })

local bgGradient = new("UIGradient", {
    Rotation = 90,
    Color = ColorSequence.new({
        ColorSequenceKeypoint.new(0, Color3.fromRGB(8, 4, 24)),
        ColorSequenceKeypoint.new(0.55, Color3.fromRGB(42, 14, 86)),
        ColorSequenceKeypoint.new(1, Color3.fromRGB(6, 3, 18)),
    }),
}, scene)

local function layer(z)
    return frame(scene, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = z })
end

local glowLayer     = layer(2)
local worldLayer    = layer(3)
local lineLayer     = layer(4)
local particleLayer = layer(5)
local boltLayer     = layer(6)
local cutLayer      = layer(7)
local textLayer     = layer(8)
local barLayer      = layer(9)

-- fixed 800x450 design canvas, scaled to fit any screen
local canvas = frame(textLayer, { Size = UDim2.fromOffset(800, 450), BackgroundTransparency = 1 })
local canvasScale = new("UIScale", {}, canvas)

---------------------------------------------------------------- energy glow
local glows = {}
for i = 1, 6 do
    local g = round(frame(glowLayer, {
        BackgroundColor3 = CONFIG.MAIN:Lerp(CONFIG.ACCENT, i / 6),
        BackgroundTransparency = 0.95 - i * 0.008,
        SizeConstraint = Enum.SizeConstraint.RelativeYY,
    }))
    glows[i] = { obj = g, size = 1.25 - i * 0.17 }
end

---------------------------------------------------------------- 3D scene (ViewportFrame)
local viewport = new("ViewportFrame", {
    Size = UDim2.fromScale(1, 1),
    BackgroundTransparency = 1,
    Ambient = Color3.fromRGB(190, 170, 230),
    LightColor = WHITE,
    LightDirection = Vector3.new(-1, -2, -1),
}, worldLayer)

local cam = new("Camera", { FieldOfView = 60 }, viewport)
viewport.CurrentCamera = cam

local function part(size, color, transparency)
    return new("Part", {
        Anchored = true,
        CanCollide = false,
        Size = size,
        Color = color,
        Transparency = transparency or 0,
        Material = Enum.Material.Neon,
    }, viewport)
end

local core = {
    part(Vector3.new(2.2, 2.2, 2.2), WHITE),
    part(Vector3.new(2.9, 2.9, 2.9), CONFIG.ACCENT, 0.55),
    part(Vector3.new(3.7, 3.7, 3.7), CONFIG.MAIN, 0.75),
}

local SEGMENTS = LOW and 20 or 32
local rings = {}
local ringSetup = {
    { radius = 4.4, color = CONFIG.ACCENT, tilt = CFrame.Angles(math.rad(72), 0, math.rad(15)), speed = 1.4 },
    { radius = 5.8, color = CONFIG.MAIN,   tilt = CFrame.Angles(math.rad(105), 0, math.rad(-30)), speed = -1.0 },
    { radius = 7.2, color = CONFIG.HOT,    tilt = CFrame.Angles(math.rad(88), 0, math.rad(55)), speed = 0.7 },
}
for r, info in ipairs(ringSetup) do
    local length = (2 * math.pi * info.radius / SEGMENTS) * 0.7
    info.parts = {}
    for i = 1, SEGMENTS do
        info.parts[i] = part(Vector3.new(length, 0.12, 0.12), info.color)
    end
    rings[r] = info
end

local shards = {}
for i = 1, (LOW and 18 or 32) do
    shards[i] = {
        obj = part(Vector3.new(0.18, rng:NextNumber(0.6, 1.8), 0.18),
            (i % 2 == 0) and CONFIG.ACCENT or CONFIG.MAIN, 0.15),
        angle = rng:NextNumber(0, math.pi * 2),
        radius = rng:NextNumber(8, 15),
        height = rng:NextNumber(-7, 7),
        speed = rng:NextNumber(0.2, 0.8),
    }
end

---------------------------------------------------------------- speed lines
local lines = {}
for i = 1, (LOW and 34 or 60) do
    local f = frame(lineLayer, { BackgroundTransparency = 1 })
    new("UIGradient", { Transparency = fadeEnds() }, f)
    lines[i] = { obj = f, angle = rng:NextNumber(0, math.pi * 2) }
end

---------------------------------------------------------------- particles
local particles = {}
for i = 1, (LOW and 35 or 70) do
    local color = (i % 3 == 0) and CONFIG.HOT or ((i % 2 == 0) and CONFIG.ACCENT or CONFIG.MAIN)
    local size = rng:NextInteger(3, 7)
    local dot = round(frame(particleLayer, {
        Size = UDim2.fromOffset(size, size),
        BackgroundColor3 = color:Lerp(WHITE, 0.4),
    }))
    new("UIStroke", { Color = color, Thickness = size * 0.7, Transparency = 0.7 }, dot)
    particles[i] = {
        obj = dot,
        x = rng:NextNumber(), y = rng:NextNumber(),
        speed = rng:NextNumber(0.04, 0.2),
        phase = rng:NextNumber(0, 6.28),
    }
end

---------------------------------------------------------------- lightning
local BOLT_SEGMENTS = LOW and 7 or 10
local bolts, nextBolt = {}, 1
for b = 1, (LOW and 5 or 8) do
    local bolt = { life = 0, segments = {} }
    for s = 1, BOLT_SEGMENTS do
        local seg = frame(boltLayer, { Visible = false })
        local stroke = new("UIStroke", { Thickness = 3, Transparency = 0.6 }, seg)
        bolt.segments[s] = { obj = seg, stroke = stroke }
    end
    bolts[b] = bolt
end

local function strike(from, to, color)
    local bolt = bolts[nextBolt]
    nextBolt = nextBolt % #bolts + 1
    bolt.life = 0.18
    local delta = to - from
    if delta.Magnitude < 1 then return end
    local normal = Vector2.new(-delta.Y, delta.X).Unit
    local previous = from
    for s, seg in ipairs(bolt.segments) do
        local point = from + delta * (s / BOLT_SEGMENTS)
        if s < BOLT_SEGMENTS then
            point = point + normal * rng:NextNumber(-0.09, 0.09) * delta.Magnitude
        end
        local d = point - previous
        local mid = (point + previous) / 2
        seg.obj.Position = UDim2.fromOffset(mid.X, mid.Y)
        seg.obj.Size = UDim2.fromOffset(d.Magnitude + 2, rng:NextNumber(1.5, 3.5))
        seg.obj.Rotation = math.deg(math.atan2(d.Y, d.X))
        seg.stroke.Color = color
        seg.obj.Visible = true
        previous = point
    end
end

local function burstBolts(count)
    local size = root.AbsoluteSize
    local center = size / 2
    for i = 1, count do
        local a = rng:NextNumber(0, math.pi * 2)
        local far = center + Vector2.new(math.cos(a) * size.X * 0.6, math.sin(a) * size.Y * 0.65)
        strike(center, far, (i % 2 == 0) and CONFIG.ACCENT or CONFIG.MAIN)
    end
end

---------------------------------------------------------------- shockwaves, flash, slashes
local function shockwave(color, delayTime)
    local ring = round(frame(textLayer, {
        Size = UDim2.fromOffset(20, 20), BackgroundTransparency = 1, ZIndex = 0,
    }))
    local stroke = new("UIStroke", { Color = color, Thickness = 10, Transparency = 1 }, ring)
    task.delay(delayTime or 0, function()
        if finished then return end
        stroke.Transparency = 0
        local big = math.max(root.AbsoluteSize.X, root.AbsoluteSize.Y) * 1.4
        tween(ring, 0.8, { Size = UDim2.fromOffset(big, big) })
        tween(stroke, 0.8, { Transparency = 1, Thickness = 1 }, Enum.EasingStyle.Sine)
        task.delay(0.85, function() ring:Destroy() end)
    end)
end

local flash = frame(root, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 20 })
local function doFlash(color, time)
    flash.BackgroundColor3 = color
    flash.BackgroundTransparency = 0.05
    tween(flash, time, { BackgroundTransparency = 1 }, Enum.EasingStyle.Quad)
end

local function slash(color, angle, y, delayTime)
    local s = frame(barLayer, {
        Size = UDim2.new(1.6, 0, 0.09, 0),
        Position = UDim2.fromScale(-0.9, y),
        Rotation = angle,
        BackgroundColor3 = color,
        ZIndex = 5,
    })
    new("UIGradient", { Transparency = fadeEnds() }, s)
    tween(s, 0.45, { Position = UDim2.fromScale(1.9, y) },
        Enum.EasingStyle.Quad, Enum.EasingDirection.InOut, delayTime)
    task.delay(0.5 + (delayTime or 0), function() s:Destroy() end)
end

---------------------------------------------------------------- letterbox bars
local function bar(anchorY)
    return frame(barLayer, {
        AnchorPoint = Vector2.new(0.5, anchorY),
        Position = UDim2.fromScale(0.5, anchorY),
        Size = UDim2.fromScale(1, 0),
        BackgroundColor3 = BLACK,
    })
end
local topBar, bottomBar = bar(0), bar(1)

---------------------------------------------------------------- text
local function label(parent, text, size, y, color, font)
    local l = new("TextLabel", {
        AnchorPoint = Vector2.new(0.5, 0.5),
        Position = UDim2.fromOffset(400, y),
        Size = UDim2.fromOffset(760, size + 12),
        BackgroundTransparency = 1,
        Font = font or Enum.Font.GothamBlack,
        Text = text,
        TextSize = size,
        TextColor3 = color,
        TextTransparency = 1,
        ZIndex = 3,
    }, parent)
    local stroke = new("UIStroke", { Color = CONFIG.MAIN, Thickness = 2, Transparency = 1 }, l)
    return l, stroke
end

local function showText(l, stroke, time)
    tween(l, time, { TextTransparency = 0 })
    tween(stroke, time, { Transparency = 0.2 })
end

local function hideText(l, stroke, time)
    tween(l, time, { TextTransparency = 1 })
    tween(stroke, time, { Transparency = 1 })
end



---------------------------------------------------------------- eye cut-in
local band = frame(cutLayer, {
    Size = UDim2.new(1.3, 0, 0.34, 0),
    Position = UDim2.fromScale(1.8, 0.5),
    Rotation = -6,
    BackgroundColor3 = Color3.fromRGB(12, 6, 26),
    Visible = false,
})
new("UIStroke", { Color = CONFIG.ACCENT, Thickness = 4 }, band)

local eyes = {}
for _, side in ipairs({ -1, 1 }) do
    local holder = frame(band, {
        Size = UDim2.fromScale(0.62, 0.62),
        SizeConstraint = Enum.SizeConstraint.RelativeYY,
        Position = UDim2.new(0.5, 0, 0.52, 0),
        BackgroundTransparency = 1,
    })
    -- spacing depends on band height, so it is set in layout()
    local white = round(frame(holder, { Size = UDim2.fromScale(1.7, 0.05) }))
    local iris = round(frame(holder, { Size = UDim2.fromScale(0, 0) }))
    new("UIGradient", { Rotation = 90, Color = ColorSequence.new(CONFIG.HOT, CONFIG.ACCENT) }, iris)
    new("UIStroke", { Color = CONFIG.MAIN, Thickness = 3 }, iris)
    local pupil = round(frame(iris, { Size = UDim2.fromScale(0.28, 0.65), BackgroundColor3 = BLACK }))
    round(frame(iris, { Size = UDim2.fromScale(0.24, 0.24), Position = UDim2.fromScale(0.7, 0.25), ZIndex = 2 }))
    frame(holder, {
        Size = UDim2.fromScale(1.95, 0.12),
        Position = UDim2.fromScale(0.5, 0.08),
        Rotation = -side * 12,
        BackgroundColor3 = CONFIG.MAIN,
        ZIndex = 3,
    })
    eyes[#eyes + 1] = { holder = holder, white = white, iris = iris, pupil = pupil, side = side }
end

---------------------------------------------------------------- logo
local chars = {}
local count = math.max(#CONFIG.TITLE, 1)
local spacing = math.min(104, 720 / count)
local letterSize = math.min(100, math.floor(spacing * 1.05))
for i = 1, count do
    local x = 400 + (i - (count + 1) / 2) * spacing
    local l, stroke = label(canvas, string.sub(CONFIG.TITLE, i, i), letterSize, 200, WHITE)
    l.Size = UDim2.fromOffset(spacing + 20, letterSize + 20)
    l.Position = UDim2.fromOffset(x, 130)
    stroke.Thickness = 4
    local gradient = new("UIGradient", {
        Rotation = 70,
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, WHITE),
            ColorSequenceKeypoint.new(0.5, CONFIG.ACCENT),
            ColorSequenceKeypoint.new(1, CONFIG.HOT),
        }),
    }, l)
    local scale = new("UIScale", { Scale = 3 }, l)
    chars[i] = { obj = l, stroke = stroke, scale = scale, gradient = gradient, x = x }
end

local underline = frame(canvas, {
    Size = UDim2.fromOffset(0, 4), Position = UDim2.fromOffset(400, 268), ZIndex = 3,
})
new("UIGradient", { Transparency = fadeEnds(), Color = ColorSequence.new(CONFIG.ACCENT, CONFIG.HOT) }, underline)

local sub, subStroke = label(canvas, CONFIG.SUBTITLE, 28, 300, WHITE, Enum.Font.GothamBold)
local tag, tagStroke = label(canvas, CONFIG.TAGLINE, 16, 338, CONFIG.ACCENT, Enum.Font.Code)

---------------------------------------------------------------- skip
local skip = new("TextButton", {
    AnchorPoint = Vector2.new(1, 1),
    Position = UDim2.new(1, -24, 1, -20),
    Size = UDim2.fromOffset(96, 40),
    BackgroundColor3 = BLACK,
    Name = "Skip intro",
    AutoButtonColor = false,
    BackgroundTransparency = 1,
    Font = Enum.Font.GothamMedium,
    Text = "Skip  ›",
    TextSize = 14,
    TextColor3 = WHITE,
    ZIndex = 15,
}, root)


---------------------------------------------------------------- outro
local ending = false
local function finish()
    if ending or finished then return end
    ending = true
    skip.Visible = false
    flash.BackgroundColor3 = WHITE
    tween(flash, 0.2, { BackgroundTransparency = 0 })
    task.delay(0.22, function()
        if finished then return end
        scene.Visible = false
        root.Active = false
        tween(flash, 0.55, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
        task.delay(0.6, destroyAll)
    end)
end
local skipConnection=skip.Activated:Connect(finish)
gui.Destroying:Once(function()skipConnection:Disconnect()end)

---------------------------------------------------------------- timeline
local shake = 0
local lineStrength = 0.25
local boltRate = 0

local events = {
    { 0.00, function()
        tween(topBar, 0.6, { Size = UDim2.fromScale(1, 0.1) })
        tween(bottomBar, 0.6, { Size = UDim2.fromScale(1, 0.1) })
        shockwave(CONFIG.MAIN)
    end },
    { 1.40, function() boltRate = 5 shake = 0.25 end },
    { 2.20, function() shake = 0.5 end },
    { 2.45, function()
        slash(WHITE, -18, 0.3)
        slash(CONFIG.HOT, -18, 0.55, 0.07)
        slash(CONFIG.ACCENT, -18, 0.75, 0.14)
    end },
    { 2.75, function()
        doFlash(WHITE, 0.3)
        band.Visible = true
        viewport.Visible = false
        lineStrength = 1
        boltRate = 2
        tween(band, 0.35, { Position = UDim2.fromScale(0.5, 0.5) })
    end },
    { 3.35, function()
        for _, e in ipairs(eyes) do
            tween(e.white, 0.18, { Size = UDim2.fromScale(1.7, 0.72) }, Enum.EasingStyle.Back)
            tween(e.iris, 0.22, { Size = UDim2.fromScale(0.68, 0.68) }, Enum.EasingStyle.Back)
        end
        shake = 0.7
        burstBolts(4)
        doFlash(CONFIG.ACCENT, 0.35)
    end },
    { 4.10, function()
        for _, e in ipairs(eyes) do tween(e.pupil, 0.2, { Size = UDim2.fromScale(0.1, 0.8) }) end
    end },
    { 4.45, function()
        tween(band, 0.25, { Position = UDim2.fromScale(-0.9, 0.5) },
            Enum.EasingStyle.Quad, Enum.EasingDirection.In)
    end },
    { 4.75, function()
        band.Visible = false
        viewport.Visible = true
        doFlash(WHITE, 0.6)
        shake = 1.4
        lineStrength = 0.6
        boltRate = 3
        burstBolts(8)
        shockwave(WHITE)
        shockwave(CONFIG.ACCENT, 0.12)
        shockwave(CONFIG.HOT, 0.26)
        for i, c in ipairs(chars) do
            local d = (i - 1) * 0.09
            tween(c.obj, 0.4, { TextTransparency = 0, Position = UDim2.fromOffset(c.x, 200) },
                Enum.EasingStyle.Back, Enum.EasingDirection.Out, d)
            tween(c.stroke, 0.4, { Transparency = 0 }, nil, nil, d)
            tween(c.scale, 0.45, { Scale = 1 }, Enum.EasingStyle.Back, nil, d)
        end
    end },
    { 5.60, function()
        shake = 0.8
        burstBolts(3)
        tween(underline, 0.6, { Size = UDim2.fromOffset(640, 4) })
        showText(sub, subStroke, 0.5)
        tag.Text = CONFIG.TAGLINE
        tag.MaxVisibleGraphemes = 0
        showText(tag, tagStroke, 0.2)
        tween(tag, 0.9, { MaxVisibleGraphemes = #CONFIG.TAGLINE }, Enum.EasingStyle.Linear)
    end },
    { 7.00, function() lineStrength = 0.3 boltRate = 1.5 shockwave(CONFIG.MAIN) end },
    { 8.40, function()
        shake = 1
        burstBolts(8)
        slash(WHITE, 20, 0.5)
        for _, c in ipairs(chars) do tween(c.scale, 0.6, { Scale = 1.25 }) end
    end },
    { 9.00, finish },
}
local DURATION = 9

---------------------------------------------------------------- main loop (one connection)
local lastSize = Vector2.new(0, 0)
local function layout(size)
    lastSize = size
    canvasScale.Scale = math.min(size.X / 820, size.Y / 470)
    local bandHeight = size.Y * 0.34
    local gap = math.min(bandHeight * 0.95, size.X * 0.24)
    for _, e in ipairs(eyes) do
        local h = math.min(bandHeight * 0.62, size.X * 0.2)
        e.holder.SizeConstraint = Enum.SizeConstraint.RelativeXY
        e.holder.Size = UDim2.fromOffset(h, h)
        e.holder.Position = UDim2.new(0.5, e.side * gap, 0.52, 0)
    end
end

local startTime = os.clock()
local nextEvent = 1
local boltTimer, lineTimer = 0, 0

local function update(dt)
    local t = os.clock() - startTime
    local size = root.AbsoluteSize
    if size.X < 1 then return end
    if size ~= lastSize then layout(size) end

    while events[nextEvent] and t >= events[nextEvent][1] do
        events[nextEvent][2]()
        nextEvent = nextEvent + 1
    end
    if finished or ending then return end

    bgGradient.Offset = Vector2.new(0, math.sin(t * 1.3) * 0.12)

    -- glow pulse
    for i, g in ipairs(glows) do
        local s = g.size * (1 + math.sin(t * 4 + i) * 0.06)
        g.obj.Size = UDim2.fromScale(s, s)
    end

    -- camera: dolly in, whip around on the reveal, then a slow orbit
    shake = shake * math.exp(-dt * 4)
    local reveal = math.clamp((t - 4.75) / 1.6, 0, 1)
    local eased = 1 - (1 - reveal) ^ 3
    local orbit, distance, height
    if t < 4.75 then
        local p = math.min(t / 2.75, 1)
        p = p * p * (3 - 2 * p)
        orbit, distance, height = -0.9 + p * 0.9, 30 - p * 17, 7 - p * 5
    else
        orbit = 2.4 * (1 - eased) + math.sin((t - 4.75) * 0.6) * 0.3
        distance = 9 + eased * 12
        height = -3 + eased * 5
    end
    if size.X < size.Y then distance = distance * 1.4 end
    local jitter = Vector3.new(rng:NextNumber(-1, 1), rng:NextNumber(-1, 1), 0) * shake * 0.35
    local position = Vector3.new(math.sin(orbit) * distance, height, math.cos(orbit) * distance)
    cam.CFrame = CFrame.lookAt(position + jitter, jitter * 0.5)
    canvas.Position = UDim2.new(0.5, jitter.X * 14, 0.5, jitter.Y * 14)

    -- 3D objects
    if viewport.Visible then
        local pulse = 1 + math.sin(t * 7) * 0.06
        for i, p in ipairs(core) do
            local base = 1.5 + i * 0.7
            if t > 4.75 then      -- dim the core so the title stays readable
                base = base * 0.65
                p.Transparency = 0.45 + i * 0.15
            end
            p.Size = Vector3.new(base, base, base) * pulse
            p.CFrame = CFrame.Angles(t * 0.9 * i, t * 1.3, t * 0.5 * i)
        end
        local assemble = 1 - (1 - math.clamp(t / 2, 0, 1)) ^ 4
        for _, ring in ipairs(rings) do
            local radius = ring.radius * (3 - 2 * assemble)
            for i, p in ipairs(ring.parts) do
                local a = (i / SEGMENTS) * math.pi * 2 + t * ring.speed
                p.CFrame = ring.tilt
                    * CFrame.new(math.cos(a) * radius, math.sin(a) * radius, 0)
                    * CFrame.Angles(0, 0, a + math.pi / 2)
            end
        end
        for _, s in ipairs(shards) do
            local a = s.angle + t * s.speed
            local y = s.height + math.sin(t * 2 + s.angle) * 0.6
            s.obj.CFrame = CFrame.new(math.cos(a) * s.radius, y, math.sin(a) * s.radius)
                * CFrame.Angles(a, t * 2, 0.5)
        end
    end

    -- particles
    for _, p in ipairs(particles) do
        p.y = p.y - p.speed * dt * (1 + lineStrength)
        if p.y < -0.05 then p.y = 1.05 p.x = rng:NextNumber() end
        p.obj.Position = UDim2.fromScale(p.x + math.sin(t * 2 + p.phase) * 0.012, p.y)
        p.obj.BackgroundTransparency = 0.15 + (math.sin(t * 6 + p.phase) + 1) * 0.25
    end

    -- anime speed lines (refreshed 20 times a second)
    lineTimer = lineTimer + dt
    if lineTimer >= 0.05 then
        lineTimer = 0
        local center = size / 2
        local diagonal = size.Magnitude / 2
        for _, l in ipairs(lines) do
            l.angle = l.angle + rng:NextNumber(-0.15, 0.15)
            local r = diagonal * rng:NextNumber(0.55, 1)
            local pos = center + Vector2.new(math.cos(l.angle), math.sin(l.angle)) * r
            l.obj.Position = UDim2.fromOffset(pos.X, pos.Y)
            l.obj.Size = UDim2.fromOffset(diagonal * rng:NextNumber(0.2, 0.55), rng:NextNumber(1, 3.5))
            l.obj.Rotation = math.deg(l.angle)
            l.obj.BackgroundTransparency = 1 - lineStrength * rng:NextNumber(0.3, 0.9)
        end
    end

    -- lightning
    if boltRate > 0 then
        boltTimer = boltTimer + dt
        if boltTimer >= 1 / boltRate then
            boltTimer = 0
            burstBolts(2)
        end
    end
    for _, bolt in ipairs(bolts) do
        if bolt.life > 0 then
            bolt.life = bolt.life - dt
            local alpha = 1 - math.clamp(bolt.life / 0.18, 0, 1)
            for _, seg in ipairs(bolt.segments) do
                seg.obj.BackgroundTransparency = alpha
                seg.stroke.Transparency = 0.55 + alpha * 0.45
                seg.obj.Visible = bolt.life > 0
            end
        end
    end

    -- logo shimmer and float
    if t > 5.8 then
        for i, c in ipairs(chars) do
            c.gradient.Offset = Vector2.new(0, math.sin(t * 3 - i * 0.6) * 0.35)
            c.obj.Position = UDim2.fromOffset(c.x, 200 + math.sin(t * 2.5 - i * 0.5) * 4)
        end
    end
end

connection = RunService.RenderStepped:Connect(function(dt)
    local ok, err = pcall(update, math.min(dt, 0.1))
    if not ok then
        warn("[AnimeIntro] " .. tostring(err))
        destroyAll()   -- never leave the screen blocked
    end
end)

-- safety net
task.delay(DURATION + 3, destroyAll)
return {Gui=gui,Skip=skip,Duration=DURATION,Stop=destroyAll,IsFinished=function()return finished end}
end
