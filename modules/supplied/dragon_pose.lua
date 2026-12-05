-- Supplied dragon_pose core; original UI replaced by Winter Soul controls.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local TweenService = Scope.TweenService
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer
local IS_MOBILE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled

local g = getgenv()

if type(g.__DPoseCleanup) == "function" then
    pcall(g.__DPoseCleanup)
end
g.__DPoseCleanup = nil
g.__DPoseBones = nil

local NUM_BONES = 30
local FLOAT16_MAX = 65000


local function installPoseOverride()
    local ok, M = pcall(function()
        return require(game.ReplicatedStorage.EffectContainer.Dragon2.TransformedEastern.DragonMoverClass)
    end)
    if not ok or type(M) ~= "table" then return false end
    if not g.__DPoseTrailOrig then
        local cur = rawget(M, "getTrailingBonePositions")
        if type(cur) ~= "function" then return false end
        g.__DPoseTrailOrig = cur
    end
    if not g.__DPoseTrailOv then
        M.getTrailingBonePositions = function(self, ...)
            local G = getgenv()
            local orig = rawget(G, "__DPoseTrailOrig")
            local pose = rawget(G, "__DPoseBones")
            if pose and self.player == Players.LocalPlayer and self.dragonPart then
                local n = self.NUM_BONES or NUM_BONES
                local out = {}
                for i = 1, n do
                    out[i] = pose[i] or pose[#pose]
                end
                return out
            end
            return orig(self, ...)
        end
        g.__DPoseTrailOv = true
    end
    return true
end
local _ = FLOAT16_MAX

local TAU = math.pi * 2
local function v3(x, y, z) return Vector3.new(x, y, z) end

local Poses = {}
local function pose(name, fn) Poses[#Poses + 1] = { name = name, fn = fn } end

pose("Pillar", function(o, S, t)
    local p = {}
    for i = 1, NUM_BONES do
        p[i] = o + v3(0, (i - 1) * S * 0.12, 0)
    end
    return p
end)

pose("Ring", function(o, S, t)
    local p, R = {}, S * 1.4
    for i = 1, NUM_BONES do
        local a = (i - 1) / NUM_BONES * TAU + t
        p[i] = o + v3(math.cos(a) * R, 0, math.sin(a) * R)
    end
    return p
end)

pose("Spiral", function(o, S, t)
    local p, R = {}, S * 1.1
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        local a = f * TAU * 3 + t
        p[i] = o + v3(math.cos(a) * R, f * S * 3, math.sin(a) * R)
    end
    return p
end)

pose("Helix DNA", function(o, S, t)
    local p, R = {}, S
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        local a = f * TAU * 4 + t
        local side = (i % 2 == 0) and 1 or -1
        p[i] = o + v3(math.cos(a) * R * side, f * S * 4, math.sin(a) * R * side)
    end
    return p
end)

pose("Heart", function(o, S, t)
    local p, k = {}, S * 0.09
    local ca, sa = math.cos(t), math.sin(t)
    for i = 1, NUM_BONES do
        local u = (i - 1) / (NUM_BONES - 1) * TAU
        local x = 16 * math.sin(u) ^ 3
        local y = 13 * math.cos(u) - 5 * math.cos(2 * u) - 2 * math.cos(3 * u) - math.cos(4 * u)
        p[i] = o + v3((x * ca) * k, y * k + S, (x * sa) * k)
    end
    return p
end)

pose("Star", function(o, S, t)
    local p, R, r = {}, S * 1.6, S * 0.64
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        local a = f * TAU * 5 + t
        local rad = (math.floor(f * 10) % 2 == 0) and R or r
        p[i] = o + v3(math.cos(a) * rad, 0, math.sin(a) * rad)
    end
    return p
end)

pose("Wave", function(o, S, t)
    local p = {}
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        p[i] = o + v3((f - 0.5) * S * 4, math.sin(f * TAU * 2 + t) * S, 0)
    end
    return p
end)

pose("Ball", function(o, S, t)
    local p, R = {}, S * 1.3
    for i = 1, NUM_BONES do
        local f = (i - 0.5) / NUM_BONES
        local y = 1 - 2 * f
        local r = math.sqrt(math.max(0, 1 - y * y))
        local a = i * 2.399963 + t
        p[i] = o + v3(math.cos(a) * r * R, y * R + S, math.sin(a) * r * R)
    end
    return p
end)

pose("Dot", function(o, S, t)
    local p = {}
    for i = 1, NUM_BONES do
        p[i] = o
    end
    return p
end)

pose("Tornado", function(o, S, t)
    local p = {}
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        local a = f * TAU * 4 + t * 2
        local r = (0.15 + f) * S * 0.9
        p[i] = o + v3(math.cos(a) * r, f * S * 3.5, math.sin(a) * r)
    end
    return p
end)

pose("Infinity", function(o, S, t)
    local p, R = {}, S * 1.5
    local ca, sa = math.cos(t), math.sin(t)
    for i = 1, NUM_BONES do
        local u = (i - 1) / (NUM_BONES - 1) * TAU
        local d = 1 + math.sin(u) ^ 2
        local x = R * math.cos(u) / d
        local y = R * math.sin(u) * math.cos(u) / d
        p[i] = o + v3(x * ca, y + S, x * sa)
    end
    return p
end)

pose("Flower", function(o, S, t)
    local p, petals = {}, 6
    for i = 1, NUM_BONES do
        local u = (i - 1) / (NUM_BONES - 1) * TAU
        local r = (math.abs(math.cos(petals / 2 * u)) * 0.7 + 0.3) * S * 1.6
        local a = u + t
        p[i] = o + v3(math.cos(a) * r, 0, math.sin(a) * r)
    end
    return p
end)

pose("Cone", function(o, S, t)
    local p = {}
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        local a = f * TAU * 3 + t
        local r = (1 - f) * S * 1.4
        p[i] = o + v3(math.cos(a) * r, f * S * 2.5, math.sin(a) * r)
    end
    return p
end)

pose("Cube", function(o, S, t)
    local R = S
    local ca, sa = math.cos(t), math.sin(t)
    local corners = {
        v3(-1, -1, -1), v3(1, -1, -1), v3(1, -1, 1), v3(-1, -1, 1),
        v3(-1, 1, -1), v3(1, 1, -1), v3(1, 1, 1), v3(-1, 1, 1),
    }
    local order = { 1, 2, 3, 4, 1, 5, 6, 7, 8, 5, 6, 2, 3, 7, 8, 4 }
    local path = {}
    for _, idx in ipairs(order) do path[#path + 1] = corners[idx] end
    local p = {}
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1) * (#path - 1)
        local a = math.floor(f) + 1
        local b = math.min(a + 1, #path)
        local lerp = path[a]:Lerp(path[b], f - (a - 1))
        local x, z = lerp.X * ca - lerp.Z * sa, lerp.X * sa + lerp.Z * ca
        p[i] = o + v3(x * R, lerp.Y * R + S, z * R)
    end
    return p
end)

pose("Zigzag", function(o, S, t)
    local p = {}
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        local zz = (i % 2 == 0) and 1 or -1
        p[i] = o + v3(zz * S * 0.7, f * S * 3, math.sin(f * TAU + t) * S * 0.3)
    end
    return p
end)

pose("Halo", function(o, S, t)
    local p, R = {}, S * 1.3
    for i = 1, NUM_BONES do
        local a = (i - 1) / NUM_BONES * TAU + t
        p[i] = o + v3(math.cos(a) * R, S * 2.2, math.sin(a) * R)
    end
    return p
end)

local function resample(path, n)
    if #path == 0 then return {} end
    local seg, total = {}, 0
    for i = 2, #path do
        local d = (path[i] - path[i - 1]).Magnitude
        seg[i - 1] = d
        total = total + d
    end
    local out = { path[1] }
    if total <= 0 then
        for i = 1, n do out[i] = path[1] end
        return out
    end
    local step = total / (n - 1)
    for k = 1, n - 1 do
        local target = k * step
        local acc, idx = 0, 1
        while idx < #path - 0 and seg[idx] and acc + seg[idx] < target do
            acc = acc + seg[idx]
            idx = idx + 1
        end
        local segLen = seg[idx] or 0
        local f = segLen > 0 and (target - acc) / segLen or 0
        local a = path[idx]
        local b = path[idx + 1] or path[idx]
        out[k + 1] = a:Lerp(b, math.clamp(f, 0, 1))
    end
    return out
end

local LETTERS = {
    G = { {1,0.78},{0.78,1},{0.22,1},{0,0.78},{0,0.22},{0.22,0},{0.78,0},{1,0.22},{1,0.5},{0.55,0.5} },
    E = { {1,1},{0,1},{0,0.5},{0.78,0.5},{0,0.5},{0,0},{1,0} },
    Z = { {0,1},{1,1},{0,0},{1,0} },
    ["6"] = { {0.9,1},{0.35,1},{0.05,0.75},{0,0.4},{0,0.2},{0.2,0},{0.8,0},{1,0.2},{1,0.4},{0.8,0.58},{0.2,0.58},{0,0.4} },
    ["7"] = { {0,1},{1,1},{0.35,0} },
}

local function buildText(o, S, t, text)
    local cellW, gap = 1.0, 0.6
    local raw, x = {}, 0
    for _, ch in ipairs(text) do
        local strokes = LETTERS[ch]
        if strokes then
            for _, pt in ipairs(strokes) do
                raw[#raw + 1] = Vector3.new(x + pt[1], pt[2], 0)
            end
        end
        x = x + cellW + gap
    end
    local pts = resample(raw, NUM_BONES)
    local unit = S * 0.8
    local cx = (x - gap) * 0.5
    local ca, sa = math.cos(t), math.sin(t)
    local out = {}
    for i = 1, NUM_BONES do
        local p = pts[i] or pts[#pts]
        local lx = (p.X - cx) * unit
        local ly = (p.Y - 0.5) * unit * 1.4
        out[i] = o + Vector3.new(lx * ca, ly + S * 1.4, lx * sa)
    end
    return out
end

pose("EZ", function(o, S, t)
    return buildText(o, S, t, { "E", "Z" })
end)

pose("GG EZ", function(o, S, t)
    return buildText(o, S, t, { "G", "G", "E", "Z" })
end)

pose("67", function(o, S, t)
    return buildText(o, S, t, { "6", "7" })
end)

pose("Crown", function(o, S, t)
    local p, R = {}, S * 1.2
    local peaks = 5
    local base = S * 1.6
    local spike = S * 0.9
    for i = 1, NUM_BONES do
        local f = (i - 1) / NUM_BONES
        local a = f * TAU + t
        local u = (f * peaks) % 1
        local tri = 1 - math.abs(2 * u - 1)
        p[i] = o + v3(math.cos(a) * R, base + tri * spike, math.sin(a) * R)
    end
    return p
end)

pose("Chaos plane", function(o, S, t)
    local spread = math.min(S * 18, 26000)
    local p = {}
    for i = 1, NUM_BONES do
        local a = i * 12.9898
        local x = math.sin(a + t * 2.1) * math.cos(a * 0.7 - t * 1.3)
        local z = math.sin(a * 1.7 - t * 1.9) * math.cos(a * 0.3 + t * 2.7)
        p[i] = o + v3(x * spread, S * 1.4, z * spread)
    end
    return p
end)

pose("Chaos 3D", function(o, S, t)
    local spread = math.min(S * 14, 20000)
    local p = {}
    for i = 1, NUM_BONES do
        local a = i * 12.9898
        local x = math.sin(a + t * 2.1) * math.cos(a * 0.7 - t * 1.3)
        local y = math.sin(a * 1.3 + t * 2.5) * math.cos(a * 1.1 - t * 0.9)
        local z = math.sin(a * 1.7 - t * 1.9) * math.cos(a * 0.3 + t * 2.7)
        p[i] = o + v3(x * spread, y * spread + S * 1.4, z * spread)
    end
    return p
end)

pose("Solid cube", function(o, S, t)
    local gap = S * 0.3
    local ca, sa = math.cos(t), math.sin(t)
    local pts = {}
    for y = 0, 2 do
        for zi = 0, 2 do
            local z = (y % 2 == 0) and zi or (2 - zi)
            for xi = 0, 2 do
                local row = y * 3 + zi
                local x = (row % 2 == 0) and xi or (2 - xi)
                pts[#pts + 1] = Vector3.new(x - 1, y, z - 1)
            end
        end
    end
    local out = {}
    for i = 1, NUM_BONES do
        local d = pts[i] or pts[#pts]
        local lx, lz = d.X * gap, d.Z * gap
        out[i] = o + v3(lx * ca - lz * sa, d.Y * gap + S * 1.2, lx * sa + lz * ca)
    end
    return out
end)

pose("Arrow", function(o, S, t)
    local raw = {
        Vector3.new(-1, 0, 0),
        Vector3.new(1, 0, 0),
        Vector3.new(0.45, 0.55, 0),
        Vector3.new(1, 0, 0),
        Vector3.new(0.45, -0.55, 0),
    }
    local pts = resample(raw, NUM_BONES)
    local unit = S * 1.6
    local ca, sa = math.cos(t), math.sin(t)
    local out = {}
    for i = 1, NUM_BONES do
        local d = pts[i] or pts[#pts]
        local lx, ly = d.X * unit, d.Y * unit
        out[i] = o + v3(lx * ca, ly + S * 1.4, lx * sa)
    end
    return out
end)

local function placeDrawing(o, S, t, pts2d, unit, lift)
    local ca, sa = math.cos(t), math.sin(t)
    local out = {}
    for i = 1, NUM_BONES do
        local d = pts2d[i] or pts2d[#pts2d]
        local lx, ly = d[1] * unit, d[2] * unit
        out[i] = o + v3(lx * ca, ly + lift, lx * sa)
    end
    return out
end

pose("Stick man", function(o, S, t)
    local p = {
        { -0.4, 0 }, { 0, 0.7 }, { 0.4, 0 }, { 0, 0.7 },
        { 0, 1.0 }, { 0, 1.3 },
        { -0.55, 0.9 }, { 0, 1.3 }, { 0.55, 0.9 }, { 0, 1.3 },
    }
    local cx, cy, r = 0, 1.65, 0.35
    for k = 1, 20 do
        local a = -math.pi / 2 + k / 20 * TAU
        p[#p + 1] = { cx + math.cos(a) * r, cy + math.sin(a) * r }
    end
    return placeDrawing(o, S, t, p, S * 0.9, S * 0.5)
end)

pose("Sphere coil", function(o, S, t)
    local p, R = {}, S * 1.4
    for i = 1, NUM_BONES do
        local f = (i - 1) / (NUM_BONES - 1)
        local phi = f * math.pi
        local a = f * TAU * 5 + t
        p[i] = o + v3(math.sin(phi) * math.cos(a) * R, (0.5 - math.cos(phi) * 0.5) * S * 2.6, math.sin(phi) * math.sin(a) * R)
    end
    return p
end)

local alive = true
local enabled = false
local poseIdx = 1
local scale = 45
local speed = 1.5
local conns = {}
local function track(c)
    table.insert(conns, c)
    return c
end

local C={close=Color3.fromRGB(235,120,120),text=Color3.new(1,1,1),accent=Color3.fromRGB(216,223,203),stroke=Color3.fromRGB(90,97,86),strokeSoft=Color3.fromRGB(60,67,56)}
local EnText,Switch,Knob,enStroke={},{},{},{}
local function tween(o,_,props) for k,v in pairs(props) do o[k]=v end end
local function selectPose(i) poseIdx=math.clamp(math.floor(tonumber(i) or 1),1,#Poses) end
local function log(msg) print("[DragonPose] " .. msg) end

local function anchorPos()
    local char = LocalPlayer.Character
    local hrp = char and char:FindFirstChild("HumanoidRootPart")
    return hrp and hrp.Position
end

local function setEnabled(on)
    if on and not installPoseOverride() then
        EnText.Text = "Show pose · no Eastern dragon module"
        EnText.TextColor3 = C.close
        task.delay(1.6, function()
            if alive then EnText.Text = "Show pose"; EnText.TextColor3 = C.text end
        end)
        return
    end
    enabled = on
    if not on then g.__DPoseBones = nil end
    tween(Switch, 0.2, { BackgroundColor3 = on and C.accent or C.stroke })
    tween(Knob, 0.2, { Position = on and UDim2.new(1, -19, 0.5, -8) or UDim2.new(0, 3, 0.5, -8) })
    tween(enStroke, 0.2, { Color = on and C.accent or C.strokeSoft })
    log(on and ("Pose on: " .. Poses[poseIdx].name) or "Pose off")
end


selectPose(1)

local function cleanup()
    if not alive then return end
    alive = false
    enabled = false
    g.__DPoseBones = nil
    for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
    conns = {}
    if ScreenGui then ScreenGui:Destroy() end
    if g.__DPoseCleanup == cleanup then g.__DPoseCleanup = nil end
end
g.__DPoseCleanup = cleanup
g.__DPoseSetEnabled = setEnabled
g.__DPoseSelect = selectPose
g.__DPoseSetSize = function(v) scale = v end




track(Scope:Connect(RunService.Heartbeat,function()
    if not (alive and enabled) then return end
    local o = anchorPos()
    local ps = Poses[poseIdx]
    if not (o and ps) then g.__DPoseBones = nil return end
    local t = os.clock() * speed
    local okp, bones = pcall(ps.fn, o, scale, t)
    if okp and type(bones) == "table" and #bones >= NUM_BONES then
        g.__DPoseBones = bones
    end
end))

log("GUI loaded")
local names={} for _,p in ipairs(Poses)do names[#names+1]=p.name end
local api={Names=names}
function api.SetEnabled(value)
 setEnabled(value==true)
 assert(not value or enabled,'Dragon poses require the Eastern Dragon module to be available.')
end
function api.Select(name)
 for i,p in ipairs(Poses)do if p.name==name then selectPose(i);return end end
 error('Unknown dragon pose: '..tostring(name),0)
end
function api.SetSize(value)scale=math.clamp(tonumber(value)or 45,10,500)end
function api.SetSpeed(value)speed=math.clamp(tonumber(value)or 1.5,0,5)end
function api.GetState()return {Pose=Poses[poseIdx].name,Size=scale,Speed=speed,Enabled=enabled}end
api.Destroy=cleanup;api.IsEnabled=function()return enabled end
return api
