-- Supplied buddha core; original UI replaced by Winter Soul controls.
local API={}
function API.Start()
-- Buddha rainbow circle. Cosmetic and visible on your client only.
-- Run before or after transforming. Run again to stop and restore the colors.
local CYCLE_SECONDS = 5
local ONLY_MY_CIRCLE = true -- false recolors all Buddha circles on your screen.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")
local player = Players.LocalPlayer
local env = (getgenv and getgenv()) or _G
local KEY = "DarlingBuddhaRainbowCircle"
if env[KEY] and env[KEY].Stop then
    env[KEY].Stop()
    return
end

local state = { Enabled = true }
env[KEY] = state
local candidates = {}
local active = {}
local connections = {}
local hue = 0
local elapsed = 0
local reported = false
local circleAsset = "6960307279"

local function billboardOf(image)
    return image:FindFirstAncestorWhichIsA("BillboardGui")
end

local function isCircle(image)
    if not (image:IsA("ImageLabel") or image:IsA("ImageButton")) then
        return false
    end
    local billboard = billboardOf(image)
    return billboard ~= nil and (billboard.Name == "BuddhaBillboard"
        or tostring(image.Image):match("%d+") == circleAsset)
end

local function belongsToMe(image)
    if not ONLY_MY_CIRCLE then return true end
    local billboard = billboardOf(image)
    if not billboard then return false end
    local character = player.Character
    if billboard:IsDescendantOf(player) then return true end
    if character and billboard:IsDescendantOf(character) then return true end
    local adornee = billboard.Adornee
    if not adornee then return false end
    return character ~= nil and (adornee == character
        or adornee:IsDescendantOf(character))
end

local function restore(image)
    local entry = active[image]
    if not entry then return end
    entry.Gradient:Destroy()
    if image.Parent then
        image.ImageColor3 = entry.OriginalColor
        for gradient, enabled in pairs(entry.OtherGradients) do
            if gradient.Parent == image then gradient.Enabled = enabled end
        end
    end
    active[image] = nil
end

local function apply(image, sequence)
    local entry = active[image]
    if not entry then
        entry = { OriginalColor = image.ImageColor3, OtherGradients = {} }
        for _, child in ipairs(image:GetChildren()) do
            if child:IsA("UIGradient") then
                entry.OtherGradients[child] = child.Enabled
                child.Enabled = false
            end
        end
        local gradient = Instance.new("UIGradient")
        gradient.Name = "DarlingBuddhaRainbow"
        gradient.Color = sequence
        gradient.Parent = image
        entry.Gradient = gradient
        active[image] = entry
    end
    image.ImageColor3 = Color3.new(1, 1, 1)
    entry.Gradient.Color = sequence
    entry.Gradient.Rotation = (hue * 360) % 360
    if not reported then
        reported = true
        print("Buddha rainbow: circle found and recolored.")
    end
end

local function consider(instance)
    if isCircle(instance) then candidates[instance] = true end
end

local function watch(root)
    connections[#connections + 1] = Scope:Connect(root.DescendantAdded,function(instance)
        -- Allow scripts that parent an image before assigning its Image property.
        task.defer(function()
            if not state.Enabled or not instance.Parent then return end
            consider(instance)
            if instance:IsA("BillboardGui") then
                for _, child in ipairs(instance:GetDescendants()) do consider(child) end
            end
        end)
    end)
    for _, instance in ipairs(root:GetDescendants()) do consider(instance) end
end

function state.Stop()
    state.Enabled = false
    for _, connection in ipairs(connections) do connection:Disconnect() end
    local images = {}
    for image in pairs(active) do images[#images + 1] = image end
    for _, image in ipairs(images) do restore(image) end
    if env[KEY] == state then env[KEY] = nil end
    print("Buddha rainbow: stopped; original colors restored.")
end

watch(Workspace)
watch(player)
connections[#connections + 1] = Scope:Connect(RunService.Heartbeat,function(dt)
    hue = (hue + dt / math.max(CYCLE_SECONDS, 0.1)) % 1
    elapsed = elapsed + dt
    if elapsed < 1 / 20 then return end
    elapsed = 0
    local points = {}
    for index = 0, 6 do
        points[#points + 1] = ColorSequenceKeypoint.new(index / 6,
            Color3.fromHSV((hue + index / 6) % 1, 1, 1))
    end
    local sequence = ColorSequence.new(points)
    for image in pairs(candidates) do
        if not image.Parent then
            restore(image)
            candidates[image] = nil
        elseif not isCircle(image) then
            restore(image)
            candidates[image] = nil
        elseif belongsToMe(image) then
            apply(image, sequence)
        else
            restore(image)
        end
    end
end)
print("Buddha rainbow: enabled. Transform into Buddha to see the circle."
    .. " Run again to stop. This is a local visual effect.")
return state
end
function API.Stop()local e=getgenv();local s=e.DarlingBuddhaRainbowCircle;if s and s.Stop then s.Stop()end end
API.Destroy=API.Stop
return API
