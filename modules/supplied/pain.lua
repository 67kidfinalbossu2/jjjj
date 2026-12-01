-- Supplied pain core; original UI replaced by Winter Soul controls.
-- ========================================================
-- Sweet Exploit - Pain Fruit Fast M1 / One-Shot (Standalone)
-- Auto-apunta al enemigo/jugador más cercano dentro del rango
-- y ejecuta la secuencia bypass de 4 golpes de Pain-Pain.
-- ========================================================

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local LocalPlayer = Players.LocalPlayer

local PainOneShot = {
    Enabled = false,
    MaxDistance = 60, -- Distancia máxima en studs para atacar
    MaxCombo = 4,     -- Límite del combo de Pain Fruit
    TargetPlayers = true,
    TargetNPCs = false,
}

local maxVector = Vector3.new(9e30, 9e30, 9e30)
local combo = 1
local nextAt = 0
local lastAt = -math.huge
local connection = nil

-- 1. Buscar la Pain Fruit en el personaje o mochila y auto-equiparla
local function getPainFruit()
    local char = LocalPlayer.Character
    if not char then return nil end
    local hum = char:FindFirstChildOfClass("Humanoid")
    
    -- En mano (Character)
    for _, tool in pairs(char:GetChildren()) do
        if tool:IsA("Tool") then
            local name = tool.Name:lower()
            if name:find("pain", 1, true) or name:find("paw", 1, true) or tool:FindFirstChild("LeftClickRemote") then
                return tool
            end
        end
    end
    
    -- En mochila (Backpack) -> Auto-equipar
    local bp = LocalPlayer:FindFirstChild("Backpack")
    if bp then
        for _, tool in pairs(bp:GetChildren()) do
            if tool:IsA("Tool") then
                local name = tool.Name:lower()
                if name:find("pain", 1, true) or name:find("paw", 1, true) or tool:FindFirstChild("LeftClickRemote") then
                    if hum then pcall(function() hum:EquipTool(tool) end) end
                    return tool
                end
            end
        end
    end
    return nil
end

-- 2. Localizar el objetivo válido más cercano (Jugador o NPC)
local function getNearestTarget()
    local char = LocalPlayer.Character
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not myRoot then return nil end

    local bestTarget = nil
    local shortestDist = PainOneShot.MaxDistance

    -- Jugadores
    if PainOneShot.TargetPlayers then
        for _, player in ipairs(Players:GetPlayers()) do
            if player ~= LocalPlayer and player.Character then
                local tChar = player.Character
                local tHum = tChar:FindFirstChildOfClass("Humanoid")
                local tRoot = tChar:FindFirstChild("HumanoidRootPart")
                if tHum and tHum.Health > 0 and tRoot then
                    if not tChar:FindFirstChildOfClass("ForceField") then
                        local dist = (tRoot.Position - myRoot.Position).Magnitude
                        if dist < shortestDist then
                            shortestDist = dist
                            bestTarget = tRoot
                        end
                    end
                end
            end
        end
    end

    -- NPCs (si no hay jugador cerca y está habilitado)
    if not bestTarget and PainOneShot.TargetNPCs then
        local enemies = workspace:FindFirstChild("Enemies")
        if enemies then
            for _, npc in ipairs(enemies:GetChildren()) do
                local nHum = npc:FindFirstChildOfClass("Humanoid")
                local nRoot = npc:FindFirstChild("HumanoidRootPart")
                if nHum and nHum.Health > 0 and nRoot then
                    local dist = (nRoot.Position - myRoot.Position).Magnitude
                    if dist < shortestDist then
                        shortestDist = dist
                        bestTarget = nRoot
                    end
                end
            end
        end
    end

    return bestTarget
end

-- 3. Bucle de ataque rápido por frame
local function step()
    if not PainOneShot.Enabled then return end
    
    local char = LocalPlayer.Character
    local hum = char and char:FindFirstChildOfClass("Humanoid")
    local myRoot = char and char:FindFirstChild("HumanoidRootPart")
    if not char or not hum or hum.Health <= 0 or not myRoot then return end

    -- Evitar disparar si el jugador está congelado o en stun
    local stun = char:FindFirstChild("Stun")
    local busy = char:FindFirstChild("Busy")
    if (stun and (tonumber(stun.Value) or 0) > 0) or (busy and busy.Value == true) or char:GetAttribute("Busy") == true then
        return
    end

    local fruit = getPainFruit()
    if not fruit then return end

    local remote = fruit:FindFirstChild("LeftClickRemote") or fruit:FindFirstChild("ClickRemote")
    if not remote then return end

    local targetRoot = getNearestTarget()
    if not targetRoot then return end

    local now = tick()
    if now < nextAt then return end
    if now - lastAt > 1 then combo = 1 end
    if combo > PainOneShot.MaxCombo then combo = 1 end

    -- Dirección horizontal hacia el objetivo
    local dx = targetRoot.Position.X - myRoot.Position.X
    local dz = targetRoot.Position.Z - myRoot.Position.Z
    local length = math.sqrt(dx * dx + dz * dz)
    local direction = length > 0.001 and Vector3.new(dx / length, 0, dz / length) or Vector3.new(0, 0, -1)

    local firedCombo = combo
    local fireDirection = (firedCombo >= PainOneShot.MaxCombo) and maxVector or direction
    local cd = tonumber(char:GetAttribute("FruitTAPCooldown")) or 0
    local interval = (firedCombo >= PainOneShot.MaxCombo) and 0.45 or math.max(0.05, 0.18 - cd)

    lastAt = now
    nextAt = now + interval

    -- Paquete 1: Registro garantizado al vacío
    pcall(function()
        remote:FireServer(maxVector, PainOneShot.MaxCombo, false)
    end)

    -- Paquete 2: Golpe direccional al objetivo con el estado del combo
    pcall(function()
        remote:FireServer(fireDirection, firedCombo, true)
    end)

    combo = (firedCombo < PainOneShot.MaxCombo) and (firedCombo + 1) or 1
end

function PainOneShot.Start()
    PainOneShot.Stop()
    PainOneShot.Enabled = true
    combo = 1
    nextAt = 0
    lastAt = -math.huge
    connection = Scope:Connect(RunService.Heartbeat,function()
        pcall(step)
    end)
end

function PainOneShot.Stop()
    PainOneShot.Enabled = false
    if connection then
        connection:Disconnect()
        connection = nil
    end
end

-- Starts only from its Winter Soul control.
return PainOneShot