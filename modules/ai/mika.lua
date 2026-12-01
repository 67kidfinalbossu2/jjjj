-- Winter Soul migration: owned signals/Instances; original feature logic below.
-- ============================================================
-- MONODY UI: MIKA ANIME AI COMPANION
-- Dynamic Anime Companion with Combat Reactions, Multilingual Dialogue,
-- Theme Reactive Tint, Responsive Mobile Scaling & Draggable Physics
-- ============================================================

local MikaModule = {}
local activeInstance = nil

function MikaModule.GetActive()
    return activeInstance
end

function MikaModule.Destroy()
    if activeInstance and type(activeInstance.Destroy) == "function" then
        pcall(function() activeInstance:Destroy() end)
    end
    if _G.MikaCompanion and type(_G.MikaCompanion.Destroy) == "function" then
        pcall(function() _G.MikaCompanion:Destroy() end)
    end
    activeInstance = nil
    _G.MikaCompanion = nil
end

function MikaModule.Spawn(opts)
    opts = type(opts) == "table" and opts or {}
    MikaModule.Destroy()

    local Players = game:GetService("Players")
    local Input = game:GetService("UserInputService")
    local RunService = game:GetService("RunService")
    local TweenService = Scope.TweenService
    local GuiService = game:GetService("GuiService")
    local TextService = game:GetService("TextService")
    local player = Players.LocalPlayer
    if not player then return nil end

    if opts.Parent then
        pcall(function()
            for _, child in ipairs(opts.Parent:GetChildren()) do
                if child.Name == "MikaCompanion" then
                    child:Destroy()
                end
            end
        end)
    end
    if player:FindFirstChild("PlayerGui") then
        pcall(function()
            local oldGui = player.PlayerGui:FindFirstChild("MikaCompanionGui")
            if oldGui then oldGui:Destroy() end
        end)
    end

    local isMobile = Input.TouchEnabled and not Input.KeyboardEnabled
    local defaultSize = isMobile and 88 or 115

    local pet = {
        alive = true,
        connections = {},
        tweens = {},
        name = tostring(opts.Name or "Mika"):sub(1, 32),
        follow = opts.FollowMouse ~= false,
        autoTalk = opts.AutoTalk ~= false,
        autoGestures = opts.AutoGestures ~= false,
        combatReactions = opts.CombatReactions ~= false,
        tintReactive = opts.TintReactive ~= false,
        themeColor = opts.ThemeColor or Color3.fromRGB(255, 255, 255),
        size = math.clamp(tonumber(opts.Size) or defaultSize, 50, 240),
        emotion = "idle",
        emotionUntil = 0,
        minTalk = math.max(5, tonumber(opts.MinTalkDelay) or 18),
        maxTalk = math.max(5, tonumber(opts.MaxTalkDelay) or 32),
        bubbleDuration = math.clamp(tonumber(opts.BubbleDuration) or 5.0, 2, 15),
        lastPhrase = 0,
        speechToken = 0,
    }
    pet.maxTalk = math.max(pet.minTalk, pet.maxTalk)
    activeInstance = pet
    _G.MikaCompanion = pet

    local PHRASES_BY_LANG = {
        en = {
            idle = {
                {Text = "What are we doing today?", Emotion = "wave"},
                {Text = "I am right here by your side.", Emotion = "happy"},
                {Text = "Keeping an eye on that cursor...", Emotion = "think"},
                {Text = "A little rhythm and let us go!", Emotion = "dance"},
                {Text = "Hey again! Just wanted to say hi.", Emotion = "wave"},
                {Text = "Quick pause: relax your shoulders.", Emotion = "happy"},
                {Text = "I look like I am thinking, right?", Emotion = "think"},
                {Text = "I promise not to touch your buttons... maybe.", Emotion = "surprised"},
                {Text = "I love watching you play!", Emotion = "love"},
                {Text = "Pocket hug incoming for you!", Emotion = "love"},
                {Text = "Focus mode: activated...", Emotion = "think"},
                {Text = "Did you see? I can dance in place!", Emotion = "dance"},
                {Text = "Sending you some good luck!", Emotion = "wave"},
            },
            kill = {
                "Good job! Target eliminated!",
                "Nice kill! You are unstoppable!",
                "That was clean! Keep it up!",
                "Dominating the arena! Let us go!",
                "Boom! Nobody can stop you!"
            },
            death = {
                "Better luck next time! You got this!",
                "Do not worry, we will get them next round!",
                "Take a breath, ready for rematch!",
                "Almost had them! Let us get revenge!",
                "I am still right here, do not give up!"
            },
            lowHp = {
                "Watch out! Your health is low!",
                "Back off and heal up quick!",
                "Danger! Dodge or use Ken Haki!"
            },
            click = {
                "Hey! That tickles!",
                "Hi there! Need something?",
                "Ready to help whenever you need!"
            },
            hover = {
                "Looking for me? I am right here!",
                "Cheering you on!"
            }
        },
        pt = {
            idle = {
                {Text = "O que vamos fazer hoje?", Emotion = "wave"},
                {Text = "Estou aqui do seu ladinho.", Emotion = "happy"},
                {Text = "De olho no cursor...", Emotion = "think"},
                {Text = "Um pouco de ritmo e vamos la!", Emotion = "dance"},
                {Text = "Ola de novo! So queria te dar um oi.", Emotion = "wave"},
                {Text = "Pausa rapida: relaxe os ombros.", Emotion = "happy"},
                {Text = "Adoro te acompanhar nas partidas!", Emotion = "love"},
            },
            kill = {
                "Bom trabalho! Inimigo derrotado!",
                "Boa jogada! Voce e imparavel!",
                "Essa foi limpa! Continua assim!",
                "Dominando tudo! Vamos nessa!"
            },
            death = {
                "Mais sorte na proxima! Voce consegue!",
                "Nao esquenta, na proxima a gente vence!",
                "Respira fundo e volta pro combate!",
                "Estou aqui com voce, nao desista!"
            },
            lowHp = {
                "Cuidado! Sua vida esta muito baixa!",
                "Recua um pouco e recupera a vida!"
            },
            click = {
                "Ei! Fez cosquinhas!",
                "Opa! Precisa de algo?"
            },
            hover = {
                "Me procurando? Estou aqui!"
            }
        }
    }

    local function getLang() return "en" end

    local function bind(signal, callback)
        local connection = Scope:Connect(signal,callback)
        pet.connections[#pet.connections + 1] = connection
        return connection
    end

    local function new(class, properties, parent)
        local object = Scope:New(class)
        for property, value in pairs(properties or {}) do object[property] = value end
        object.Parent = parent
        return object
    end

    local function corner(object, radius)
        new("UICorner", {CornerRadius = UDim.new(0, radius or 12)}, object)
    end

    local function text(parent, value, size, color, properties)
        local defaults = {BackgroundTransparency = 1, BorderSizePixel = 0, Text = value, TextSize = size, Font = Enum.Font.GothamMedium, TextColor3 = color, RichText = false, TextXAlignment = Enum.TextXAlignment.Left}
        for key, value in pairs(properties or {}) do defaults[key] = value end
        return new("TextLabel", defaults, parent)
    end

    local demoGui
    local parent = opts.Parent
    if not parent then
        demoGui = new("ScreenGui", {
            Name = "MikaCompanionGui",
            ResetOnSpawn = false,
            IgnoreGuiInset = true,
            DisplayOrder = 600,
            ZIndexBehavior = Enum.ZIndexBehavior.Sibling
        }, player:WaitForChild("PlayerGui"))
        parent = demoGui
    end
    pet.DemoGui = demoGui
    pcall(function() parent.ClipsDescendants = false end)

    local basePosition = opts.Position or UDim2.new(0.85, 0, 0.85, 0)
    local actor = new("TextButton", {
        Name = "MikaCompanion",
        Text = "",
        BackgroundTransparency = 1,
        BorderSizePixel = 0,
        AutoButtonColor = false,
        Size = UDim2.fromOffset(pet.size, pet.size),
        AnchorPoint = Vector2.new(0.5, 1),
        Position = basePosition,
        ZIndex = tonumber(opts.ZIndex) or 50,
        ClipsDescendants = false
    }, parent)
    pet.Avatar = actor
    local z = actor.ZIndex

    -- Aura removed for clean borderless sprite rendering

    local ATLAS_NAME = "companion-winter.png"

    local rig = new("CanvasGroup", {Name = "CompanionFrame", Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, BorderSizePixel = 0, GroupTransparency = 0, GroupColor3 = Color3.new(1,1,1), ClipsDescendants = true, ZIndex = z + 1}, actor)
    local sprite = new("ImageLabel", {Name = "CompanionArtwork", Size = UDim2.fromScale(4, 4), Position = UDim2.fromScale(0,-1), ScaleType = Enum.ScaleType.Stretch, BackgroundTransparency = 1, BorderSizePixel = 0, ImageColor3 = Color3.fromRGB(255, 255, 255), ImageRectSize = Vector2.zero, ImageRectOffset = Vector2.zero, ZIndex = z + 2}, rig)
    pet.Rig = rig
    pet.Sprite = sprite
    pet.Renderer = "NormalizedSpriteGrid"
    pet.Status = "loading"

    local function imageFailure(reason)
        if not pet.alive or pet.Status == "error" then return end
        pet.Status = "error"
        pet.RenderError = tostring(reason)
        warn("[Mika] " .. pet.RenderError)
    end

    local ok, result = pcall(function()
        if type(opts.Image)=='string' and opts.Image~='' then return opts.Image end
        assert(type(WinterSoulAsset)=='function','Companion image support is unavailable.')
        return WinterSoulAsset('companion-winter.png')
    end)

    if ok and type(result) == "string" and result ~= "" then
        sprite.Image = result
        pet.Status = "ready"
    else
        imageFailure(result)
    end

    local poseFrames = {wave = 12, happy = 11, think = 13, sleep = 14, angry = 15, surprised = 16, love = 11}
    local lastFrame, lastChange = 5, -1
    -- Proportional frame selection survives texture downsampling by the runtime.
    sprite.Position = UDim2.fromScale(0,-1)
    pet.CurrentFrame = 5

    local function renderArtwork(emotion, dx, dy, blink, t)
        local frame = poseFrames[emotion] or 5
        if emotion == "idle" then
            local col = dx < -0.22 and 0 or (dx > 0.22 and 2 or 1)
            local row = dy < -0.22 and 0 or (dy > 0.22 and 2 or 1)
            frame = blink and 10 or row * 3 + col + 1
        elseif emotion == "dance" then
            frame = math.floor(t * 4) % 2 == 0 and 11 or 12
        end
        if frame == lastFrame then return end
        if emotion == "idle" and not blink and os.clock() - lastChange < 0.1 then return end
        local index = frame - 1
        local column,row=index%4,math.floor(index/4)
        sprite.Position=UDim2.fromScale(-column,-row)
        lastFrame = frame
        lastChange = os.clock()
        pet.CurrentFrame = frame
    end

    -- Speech Bubble Structure (Kawaii Borderless Floating Cloud)
    local bubbleRoot = new("Frame", {Name = "Burbuja", BackgroundTransparency = 1, Size = UDim2.fromOffset(190, 72), Position = UDim2.new(0.78, 0, 0.05, 0), Visible = false, ZIndex = z + 40}, actor)
    pet.Bubble = bubbleRoot
    local popScale = new("UIScale", {Scale = 1}, bubbleRoot)
    local shadow = new("Frame", {Size = UDim2.new(1, 0, 1, 0), Position = UDim2.fromOffset(0, 4), BackgroundColor3 = Color3.fromRGB(15, 10, 25), BackgroundTransparency = 0.65, BorderSizePixel = 0, ZIndex = z + 40}, bubbleRoot)
    corner(shadow, 22)
    local tail = new("Frame", {Size = UDim2.fromOffset(12, 12), Position = UDim2.new(0, 22, 1, -6), Rotation = 45, BackgroundColor3 = Color3.fromRGB(28, 22, 40), BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = z + 41}, bubbleRoot)
    corner(tail, 4)
    local bubbleBody = new("Frame", {Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.fromRGB(28, 22, 40), BackgroundTransparency = 0.12, BorderSizePixel = 0, ZIndex = z + 42}, bubbleRoot)
    corner(bubbleBody, 22)
    local bubbleGrad = new("UIGradient", {
        Color = ColorSequence.new({
            ColorSequenceKeypoint.new(0, Color3.fromRGB(42, 28, 56)),
            ColorSequenceKeypoint.new(1, Color3.fromRGB(25, 20, 38))
        }),
        Rotation = 45
    }, bubbleBody)
    local nameLabel = text(bubbleBody, "♡ " .. pet.name .. " ♡", 9.0, Color3.fromRGB(255, 140, 190), {Position = UDim2.fromOffset(14, 7), Size = UDim2.new(1, -28, 0, 13), Font = Enum.Font.GothamBold, ZIndex = z + 43})
    local speech = text(bubbleBody, "", 10.5, Color3.fromRGB(255, 245, 252), {Position = UDim2.fromOffset(14, 22), Size = UDim2.new(1, -28, 1, -28), Font = Enum.Font.GothamMedium, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, LineHeight = 1.18, MaxVisibleGraphemes = -1, ZIndex = z + 43})
    local heart = text(actor, "♡", 20, Color3.fromRGB(255, 130, 180), {Position = UDim2.fromScale(0.02, 0.24), Size = UDim2.fromOffset(25, 25), Visible = false, ZIndex = z + 30})
    local sleepy = text(actor, "z Z", 15, Color3.fromRGB(180, 200, 255), {Position = UDim2.fromScale(0.79, 0.12), Size = UDim2.fromOffset(37, 25), Visible = false, ZIndex = z + 30})

    local validEmotions = {idle = true, wave = true, happy = true, dance = true, think = true, sleep = true, angry = true, surprised = true, love = true}
    local now = os.clock
    local function randomDelay(low, high) return low + math.random() * (high - low) end
    local nextTalk = now() + randomDelay(4, 7)
    local nextGesture = now() + randomDelay(8, 14)
    local nextBlink, blinkUntil = now() + 3, 0
    local lastActivity, lastHover = now(), -100
    local speechStarted, speechUntil = 0, 0
    local hiding, touchPointer = false, nil

    local function animate(object, properties, duration)
        local tween = TweenService:Create(object, TweenInfo.new(duration or 0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), properties)
        pet.tweens[#pet.tweens + 1] = tween
        tween:Play()
        return tween
    end

    local function stopTweens()
        for _, tween in ipairs(pet.tweens) do pcall(function() tween:Cancel() end) end
        pet.tweens = {}
    end

    local function isVisible()
        local node = actor
        while node do
            if node:IsA("GuiObject") and not node.Visible then return false end
            if node:IsA("ScreenGui") and not node.Enabled then return false end
            node = node.Parent
        end
        return true
    end

    function pet:SetThemeColor(color)
        self.themeColor = color or Color3.fromRGB(255, 255, 255)
        if self.tintReactive ~= false then
            if self.themeColor == Color3.fromRGB(255, 255, 255) then
                sprite.ImageColor3 = Color3.fromRGB(255, 255, 255)
            else
                local tc = self.themeColor
                local r = tc.R * 0.65 + 0.35
                local g = tc.G * 0.65 + 0.35
                local b = tc.B * 0.65 + 0.35
                sprite.ImageColor3 = Color3.new(r, g, b)
            end
        else
            sprite.ImageColor3 = Color3.fromRGB(255, 255, 255)
        end
        nameLabel.TextColor3 = self.themeColor
        heart.TextColor3 = self.themeColor
    end

    function pet:SetSize(newSize)
        self.size = math.clamp(tonumber(newSize) or defaultSize, 50, 240)
        actor.Size = UDim2.fromOffset(self.size, self.size)
    end

    function pet:Express(emotion, duration)
        if not self.alive or not validEmotions[emotion] then return false end
        self.emotion = emotion
        if emotion == "idle" or emotion == "sleep" then
            self.emotionUntil = 0
        else
            self.emotionUntil = now() + (tonumber(duration) or 3.4)
        end
        heart.Visible = emotion == "love"
        sleepy.Visible = emotion == "sleep"
        return true
    end

    function pet:HideBubble()
        if not self.alive or not bubbleRoot.Visible or hiding then return end
        hiding = true
        stopTweens()
        self.speechToken = self.speechToken + 1
        local token = self.speechToken
        animate(bubbleBody, {BackgroundTransparency = 1}, 0.18)
        animate(tail, {BackgroundTransparency = 1}, 0.18)
        animate(shadow, {BackgroundTransparency = 1}, 0.18)
        animate(nameLabel, {TextTransparency = 1}, 0.18)
        animate(speech, {TextTransparency = 1}, 0.18)
        animate(popScale, {Scale = 0.93}, 0.18)
        task.delay(0.2, function()
            if self.alive and token == self.speechToken then
                bubbleRoot.Visible = false
                hiding = false
            end
        end)
    end

    function pet:Speak(message, emotion, duration)
        if not self.alive or type(message) ~= "string" or message == "" then return end
        message = message:sub(1, 360)
        stopTweens()
        self.speechToken = self.speechToken + 1
        hiding = false
        speech.Text = message
        speech.MaxVisibleGraphemes = 0

        local width = math.clamp(tonumber(opts.BubbleWidth) or (isMobile and 150 or 180), 120, 240)
        local measuredOk, measured = pcall(function()
            return TextService:GetTextSize(message, 10.5, Enum.Font.GothamMedium, Vector2.new(width - 20, 400))
        end)
        if not measuredOk then measured = Vector2.new(width - 20, 32) end

        bubbleRoot.Size = UDim2.fromOffset(width, math.clamp(measured.Y * 1.1 + 34, 52, 130))
        bubbleRoot.Visible = true
        bubbleBody.BackgroundTransparency = 1
        tail.BackgroundTransparency = 1
        shadow.BackgroundTransparency = 1
        nameLabel.TextTransparency = 1
        speech.TextTransparency = 1
        popScale.Scale = 0.86

        animate(popScale, {Scale = 1}, 0.24)
        animate(bubbleBody, {BackgroundTransparency = 0.05}, 0.18)
        animate(tail, {BackgroundTransparency = 0.05}, 0.18)
        animate(shadow, {BackgroundTransparency = 0.65}, 0.18)
        animate(nameLabel, {TextTransparency = 0}, 0.18)
        animate(speech, {TextTransparency = 0}, 0.18)

        speechStarted = now()
        speechUntil = speechStarted + (tonumber(duration) or self.bubbleDuration)
        if emotion then self:Express(emotion, math.min(4, self.bubbleDuration)) end
        nextTalk = speechUntil + randomDelay(self.minTalk, self.maxTalk)
    end

    function pet:RandomPhrase()
        local lang = getLang()
        local list = PHRASES_BY_LANG[lang] and PHRASES_BY_LANG[lang].idle or PHRASES_BY_LANG.en.idle
        local index = math.random(1, #list)
        if #list > 1 and index == self.lastPhrase then index = index % #list + 1 end
        self.lastPhrase = index
        local p = list[index]
        self:Speak(p.Text, p.Emotion or "idle")
    end

    function pet:ReactToKill()
        local lang = getLang()
        local list = PHRASES_BY_LANG[lang] and PHRASES_BY_LANG[lang].kill or PHRASES_BY_LANG.en.kill
        local msg = list[math.random(1, #list)]
        self:Speak(msg, "happy", 4.0)
    end

    function pet:ReactToDeath()
        local lang = getLang()
        local list = PHRASES_BY_LANG[lang] and PHRASES_BY_LANG[lang].death or PHRASES_BY_LANG.en.death
        local msg = list[math.random(1, #list)]
        self:Speak(msg, "surprised", 4.5)
    end

    function pet:ReactToLowHp()
        local lang = getLang()
        local list = PHRASES_BY_LANG[lang] and PHRASES_BY_LANG[lang].lowHp or PHRASES_BY_LANG.en.lowHp
        local msg = list[math.random(1, #list)]
        self:Speak(msg, "think", 3.8)
    end

    function pet:SetFollow(enabled) self.follow = enabled ~= false end
    function pet:SetAutoTalk(enabled) self.autoTalk = enabled ~= false; nextTalk = now() + randomDelay(self.minTalk, self.maxTalk) end
    function pet:SetVisible(enabled) actor.Visible = enabled ~= false end

    function pet:Destroy()
        if not self.alive then return end
        self.alive = false
        self.speechToken = self.speechToken + 1
        stopTweens()
        for _, connection in ipairs(self.connections) do pcall(function() connection:Disconnect() end) end
        self.connections = {}
        pcall(function() actor:Destroy() end)
        if demoGui then pcall(function() demoGui:Destroy() end) end
        if activeInstance == self then activeInstance = nil end
        if _G.MikaCompanion == self then _G.MikaCompanion = nil end
    end

    -- Hook Interactive Events
    bind(actor.Activated, function()
        if now() < (pet._IgnoreClickUntil or 0) then return end
        lastActivity = now()
        local lang = getLang()
        local list = PHRASES_BY_LANG[lang] and PHRASES_BY_LANG[lang].click or PHRASES_BY_LANG.en.click
        pet:Speak(list[math.random(1, #list)], "love", 4.0)
    end)

    bind(actor.MouseEnter, function()
        if not pet.alive or not isVisible() then return end
        lastActivity = now()
        if now() - lastHover > 16 and not bubbleRoot.Visible then
            lastHover = now()
            local lang = getLang()
            local list = PHRASES_BY_LANG[lang] and PHRASES_BY_LANG[lang].hover or PHRASES_BY_LANG.en.hover
            pet:Speak(list[math.random(1, #list)], "wave", 3.8)
        end
    end)

    local function onUserActivity()
        lastActivity = now()
        if pet.emotion == "sleep" and isVisible() then
            if pet.autoTalk then
                pet:Speak(getLang() == "es" and "Ya desperte! Seguimos jugando!" or "I am awake! Let us keep going!", "wave", 4.0)
            else
                pet:Express("wave", 2.5)
            end
        end
    end

    bind(Input.InputChanged, function(event)
        if event.UserInputType == Enum.UserInputType.Touch then
            touchPointer = Vector2.new(event.Position.X, event.Position.Y)
            onUserActivity()
        elseif event.UserInputType == Enum.UserInputType.MouseMovement then
            touchPointer = nil
            onUserActivity()
        end
    end)

    bind(Input.InputBegan, function(event)
        if event.UserInputType == Enum.UserInputType.Touch then
            touchPointer = Vector2.new(event.Position.X, event.Position.Y)
        end
        onUserActivity()
    end)

    -- Draggable Physics
    local drag
    local function point(event) return Vector2.new(event.Position.X, event.Position.Y) end
    local function endDrag()
        if drag and drag.moved then pet._IgnoreClickUntil = now() + 0.25 end
        drag = nil
    end

    if opts.Draggable ~= false then
        bind(actor.InputBegan, function(event)
            if event.UserInputType ~= Enum.UserInputType.MouseButton1 and event.UserInputType ~= Enum.UserInputType.Touch then return end
            local scale = math.max(0.1, actor.AbsoluteSize.X / pet.size)
            drag = {input = event, start = point(event), position = actor.Position, target = actor, scale = scale, moved = false}
        end)
        bind(Input.InputChanged, function(event)
            if not drag then return end
            local mouse = drag.input.UserInputType == Enum.UserInputType.MouseButton1 and event.UserInputType == Enum.UserInputType.MouseMovement
            local touch = drag.input.UserInputType == Enum.UserInputType.Touch and event == drag.input
            if not mouse and not touch then return end
            local current = point(event)
            local dx, dy = current.X - drag.start.X, current.Y - drag.start.Y
            if dx * dx + dy * dy < 25 and not drag.moved then return end
            drag.moved = true
            pet._IgnoreClickUntil = now() + 0.25
            local orig = drag.position
            basePosition = UDim2.new(orig.X.Scale, orig.X.Offset + dx / drag.scale, orig.Y.Scale, orig.Y.Offset + dy / drag.scale)
            actor.Position = basePosition
        end)
        bind(Input.InputEnded, function(event)
            if drag and (event == drag.input or event.UserInputType == Enum.UserInputType.MouseButton1) then endDrag() end
        end)
        bind(Input.WindowFocusReleased, endDrag)
    end

    -- Combat Events Hook
    local function hookPlayerCombat()
        local isDead = false
        local lastHp = 100

        local function attachHumanoid(char)
            if not char then return end
            local hum = char:WaitForChild("Humanoid", 4)
            if not hum then return end
            isDead = false
            lastHp = hum.Health

            bind(hum.Died, function()
                if not pet.alive or not pet.combatReactions then return end
                if not isDead then
                    isDead = true
                    pet:ReactToDeath()
                end
            end)

            bind(hum.HealthChanged, function(hp)
                if not pet.alive or not pet.combatReactions then return end
                if hp <= 0 and not isDead then
                    isDead = true
                    pet:ReactToDeath()
                elseif hp > 0 and hp < hum.MaxHealth * 0.25 and lastHp >= hum.MaxHealth * 0.25 and not isDead then
                    pet:ReactToLowHp()
                end
                lastHp = hp
            end)
        end

        if player.Character then attachHumanoid(player.Character) end
        bind(player.CharacterAdded, attachHumanoid)

        -- Bounty / Kill observer
        task.spawn(function()
            local ls = player:WaitForChild("leaderstats", 8)
            if ls then
                local bounty = ls:FindFirstChild("Bounty") or ls:FindFirstChild("Bounty / Honor") or ls:FindFirstChild("Bounty/Honor")
                if bounty then
                    local lastVal = bounty.Value
                    bind(bounty:GetPropertyChangedSignal("Value"), function()
                        if not pet.alive or not pet.combatReactions then return end
                        if bounty.Value > lastVal then
                            pet:ReactToKill()
                        end
                        lastVal = bounty.Value
                    end)
                end
            end
        end)
    end
    hookPlayerCombat()

    -- Render Loop
    local frameInterval = 1 / math.clamp(tonumber(opts.FPS) or 20, 10, 30)
    local accumulator, started = 0, now()

    bind(RunService.RenderStepped, function(dt)
        if not pet.alive or not actor.Parent then return end
        accumulator = accumulator + dt
        if accumulator < frameInterval then return end
        accumulator = accumulator % frameInterval
        if not isVisible() then return end

        local current, elapsed = now(), now() - started
        local mouse = touchPointer or Input:GetMouseLocation()
        local screen = actor:FindFirstAncestorOfClass("ScreenGui")
        if screen and not screen.IgnoreGuiInset then
            local inset = GuiService:GetGuiInset()
            mouse = mouse - inset
        end

        local center = actor.AbsolutePosition + Vector2.new(actor.AbsoluteSize.X * 0.5, actor.AbsoluteSize.Y * 0.49)
        local dx = pet.follow and math.clamp((mouse.X - center.X) / 225, -1, 1) or 0
        local dy = pet.follow and math.clamp((mouse.Y - center.Y) / 160, -1, 1) or 0

        if pet.emotionUntil > 0 and current >= pet.emotionUntil then pet:Express("idle") end
        if current - lastActivity > 95 and pet.emotion ~= "sleep" then
            if pet.autoTalk then
                pet:Speak(getLang() == "es" and "Me dio un poquito de sueno... zzz" or "Getting a little sleepy... zzz", "sleep", 4.5)
            else
                pet:Express("sleep")
            end
        end
        if pet.autoTalk and current >= nextTalk and pet.emotion ~= "sleep" then pet:RandomPhrase() end
        if pet.autoGestures and current >= nextGesture and pet.emotion == "idle" and not bubbleRoot.Visible then
            local moods = {"happy", "wave", "think", "surprised", "love", "dance"}
            pet:Express(moods[math.random(1, #moods)], 2.6)
            nextGesture = current + randomDelay(10, 19)
        end

        actor.Position = basePosition + UDim2.fromOffset(0, math.sin(elapsed * 1.7) * 1.2)
        if pet.emotion == "idle" then
            if current >= nextBlink then blinkUntil = current + 0.13; nextBlink = current + randomDelay(3, 6.5) end
            actor.Rotation = dx * 2.4
        elseif pet.emotion == "dance" then
            actor.Rotation = math.sin(elapsed * 8) * 6
            actor.Position = actor.Position + UDim2.fromOffset(0, -math.abs(math.sin(elapsed * 8)) * 5)
        elseif pet.emotion == "wave" then
            actor.Rotation = math.sin(elapsed * 5) * 1.8
        elseif pet.emotion == "sleep" then
            actor.Rotation = 5
        else
            actor.Rotation = 0
        end

        renderArtwork(pet.emotion, dx, dy, current < blinkUntil, elapsed)

        if heart.Visible then
            heart.Rotation = math.sin(elapsed * 3) * 12
            heart.TextTransparency = 0.15 + math.sin(elapsed * 3) * 0.15
        end
        if sleepy.Visible then
            sleepy.Position = UDim2.fromScale(0.79, 0.12) + UDim2.fromOffset(0, math.sin(elapsed * 2) * 3)
        end

        if bubbleRoot.Visible and not hiding then
            speech.MaxVisibleGraphemes = math.floor((current - speechStarted) * 35)
            if current >= speechUntil then pet:HideBubble() end
            local camera = workspace.CurrentCamera
            local viewport = camera and camera.ViewportSize or Vector2.new(1280, 720)
            local relativeScale = math.max(0.1, actor.AbsoluteSize.X / pet.size)
            local width = bubbleRoot.Size.X.Offset
            local rightEdge = actor.AbsolutePosition.X + actor.AbsoluteSize.X * 0.78 + width * relativeScale
            local flip = rightEdge > viewport.X - 10
            bubbleRoot.AnchorPoint = Vector2.new(0, 0)
            local desiredX = actor.AbsolutePosition.X + actor.AbsoluteSize.X * (flip and 0.22 or 0.78) - (flip and width * relativeScale or 0)
            local screenX = math.clamp(desiredX, 8, math.max(8, viewport.X - width * relativeScale - 8))
            local localX = (screenX - actor.AbsolutePosition.X) / relativeScale
            local y = math.max(pet.size * 0.05, (8 - actor.AbsolutePosition.Y) / relativeScale)
            local maxY = (viewport.Y - 8 - actor.AbsolutePosition.Y) / relativeScale - bubbleRoot.Size.Y.Offset
            y = math.max((8 - actor.AbsolutePosition.Y) / relativeScale, math.min(y, maxY))
            bubbleRoot.Position = UDim2.fromOffset(localX, y)
            tail.Position = UDim2.new(0, flip and width - 26 or 14, 1, -7)
        end
    end)

    bind(actor.Destroying, function() if pet.alive then pet:Destroy() end end)
    if demoGui then bind(demoGui.Destroying, function() if pet.alive then pet:Destroy() end end) end

    -- Initial Welcome
    pet:SetThemeColor(pet.themeColor)
    pet:Express("wave", 2.7)
    if pet.autoTalk then
        local lang = getLang()
        pet:Speak(lang == "es" and "Holii! Me quedo aqui contigo." or "Hii! I will stay right here with you!", "wave", 4.2)
    end

    return pet
end

return MikaModule
