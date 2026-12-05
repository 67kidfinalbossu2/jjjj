-- Supplied original fruit tool. Only scope ownership and reopen/teardown are adapted.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local BOX = "ZiolesGacha"
local RARITY_NAME = { [0] = "Common", "Uncommon", "Rare", "Legendary", "Mythical", "Premium" }
local RARITY_COLOR = {
	[0] = Color3.fromRGB(170, 170, 170),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(170, 90, 255),
	Color3.fromRGB(255, 70, 200),
	Color3.fromRGB(255, 60, 60),
	Color3.fromRGB(255, 200, 60),
}

local FALLBACK = {
	{"Rocket",0},{"Spin",0},{"Blade",0},{"Spring",0},{"Bomb",0},{"Smoke",0},{"Spike",0},
	{"Flame",1},{"Ice",1},{"Sand",1},{"Dark",1},{"Eagle",1},{"Diamond",1},
	{"Light",2},{"Rubber",2},{"Ghost",2},{"Magma",2},
	{"Quake",3},{"Buddha",3},{"Love",3},{"Creation",3},{"Spider",3},{"Sound",3},{"Phoenix",3},
	{"Portal",3},{"Lightning",3},{"Pain",3},{"Blizzard",3},
	{"Gravity",4},{"Mammoth",4},{"T-Rex",4},{"Dough",4},{"Shadow",4},{"Venom",4},{"Gas",4},
	{"Spirit",4},{"Tiger",4},{"Yeti",4},{"Magnet",4},{"Kitsune",4},{"Control",4},{"Dragon",4},
}

local function shortName(full)
	local half = (#full - 1) / 2
	if half == math.floor(half) and full:sub(1, half) == full:sub(half + 2) then
		return full:sub(1, half)
	end
	return (full:match("^(.-)%-") or full)
end

local FRUITS = {}
do
	local ok, list = pcall(function()
		return RS.Remotes.CommF_:InvokeServer("GetFruits", false)
	end)
	if ok and type(list) == "table" and #list > 0 then
		for _, v in ipairs(list) do
			if type(v.Name) == "string" then
				table.insert(FRUITS, { Full = v.Name, Short = shortName(v.Name), Rarity = tonumber(v.Rarity) or 0 })
			end
		end
	else
		for _, v in ipairs(FALLBACK) do
			table.insert(FRUITS, { Full = v[1] .. "-" .. v[1], Short = v[1], Rarity = v[2] })
		end
	end
end

local HOLDER_NAME = "__ReplicatedSpinnerInstances"
local ITEM = {}
pcall(function()
	local IC = require(RS.ItemConfig)
	local want = {}
	for _, f in ipairs(FRUITS) do want[f.Full] = true end
	for id = 1, 3000 do
		local r = IC.match(id)
		if r and not r:isErr() then
			local idx = r:unwrap().Index
			if idx and idx.IdType == "PhysicalMoveset" and want[idx.StorageKey] then
				ITEM[idx.StorageKey] = { Id = idx.ItemId, Label = idx.DebugLabel }
			end
		end
	end
end)

local G = getgenv and getgenv() or _G
G.GachaVisualModels = G.GachaVisualModels or {}
local MODELS = G.GachaVisualModels

local function sanitize(inst)
	for _, d in ipairs(inst:GetDescendants()) do
		if d:IsA("LuaSourceContainer") or d:IsA("RemoteFunction") or d:IsA("RemoteEvent") or d:IsA("Sound") then
			d:Destroy()
		end
	end
	return inst
end

local function remember(full, src)
	if MODELS[full] or not src then return end
	local ok, c = pcall(function()
		src.Archivable = true
		return src:Clone()
	end)
	if ok and c then
		MODELS[full] = sanitize(c)
	end
end

local fullByTool = {}
for _, f in ipairs(FRUITS) do fullByTool[f.Short .. " Fruit"] = f.Full end

local function originalOf(inst)
	local o = inst:GetAttribute("OriginalName")
	if o then return o end
	if inst:IsA("Tool") then return fullByTool[inst.Name] end
end

local function scanModels()
	for _, p in ipairs(Players:GetPlayers()) do
		for _, cont in ipairs({ p:FindFirstChild("Backpack"), p.Character }) do
			if cont then
				for _, t in ipairs(cont:GetChildren()) do
					if t:IsA("Tool") then
						local o = originalOf(t)
						if o then remember(o, t) end
					end
				end
			end
		end
	end
	for _, c in ipairs(workspace:GetChildren()) do
		if c:IsA("Tool") or c:IsA("Model") then
			local o = c:GetAttribute("OriginalName")
			if o and c:FindFirstChild("Fruit", true) then remember(o, c) end
		end
	end
	local pg = LP:FindFirstChild("PlayerGui")
	local h = pg and pg:FindFirstChild(HOLDER_NAME)
	if h then
		for _, c in ipairs(h:GetChildren()) do
			local o = c:GetAttribute("OriginalName") or (c.Name:match("^(.-) %[") )
			if o and not c:GetAttribute("GachaVisualFake") then remember(o, c) end
		end
	end
	pcall(function()
		for _, m in ipairs(RS.EffectContainer.Meme.Z.MemeFakeFruits:GetChildren()) do
			remember(m.Name .. "-" .. m.Name, m)
		end
	end)
end
scanModels()
G.GachaVisualScanId = (G.GachaVisualScanId or 0) + 1
do
	local myId = G.GachaVisualScanId
	task.spawn(function()
		while G.GachaVisualScanId == myId do
			task.wait(10)
			pcall(scanModels)
		end
	end)
end

local function stageModel(f)
	local it, model = ITEM[f.Full], MODELS[f.Full]
	if not (it and model) then return nil end
	local pg = LP:WaitForChild("PlayerGui")
	local h = pg:FindFirstChild(HOLDER_NAME)
	if not h then
		h = Scope:New("Folder")
		h.Name = HOLDER_NAME
		h.Parent = pg
	end
	local old = h:FindFirstChild(it.Label)
	if old and old:GetAttribute("GachaVisualFake") then old:Destroy() old = nil end
	if old then return function() end end
	local c = model:Clone()
	c.Name = it.Label
	c:SetAttribute("ItemId", it.Id)
	local core = c:FindFirstChild("Fruit", true)
	if core and core:IsA("Model") then core = core:FindFirstChild("Fruit") or core:FindFirstChildWhichIsA("BasePart") end
	if core and core:IsA("BasePart") then
		local mn, mx
		for _, p in ipairs(c:GetDescendants()) do
			if p:IsA("BasePart") then
				if p ~= core and p.Name ~= "Handle" and (p.Position - core.Position).Magnitude > 6 then
					p:Destroy()
				else
					p.Anchored = true
					p.CanCollide = false
					if p:IsA("MeshPart") then
						local half = p.Size / 2
						local a, b = p.Position - half, p.Position + half
						mn = mn and Vector3.new(math.min(mn.X, a.X), math.min(mn.Y, a.Y), math.min(mn.Z, a.Z)) or a
						mx = mx and Vector3.new(math.max(mx.X, b.X), math.max(mx.Y, b.Y), math.max(mx.Z, b.Z)) or b
					end
				end
			end
		end
		if c:IsA("Model") and not c.PrimaryPart then pcall(function() c.PrimaryPart = core end) end
		c:SetAttribute("__Size", mn and (mx - mn) or Vector3.new(2.5, 2.5, 2.5))
	else
		c:SetAttribute("__Size", Vector3.new(2.5, 2.5, 2.5))
	end
	c:SetAttribute("GachaVisualFake", true)
	c.Parent = h
	return function()
		if c.Parent then c:Destroy() end
	end
end

local function makeItem(f, isWinner)
	local attrs = {}
	if isWinner and f.Rarity >= 3 then
		attrs["Particles.Celebration"] = true
	end
	local it = ITEM[f.Full]
	return {
		StorageName = f.Full,
		ImageName = f.Full .. "1",
		DisplayName = f.Short,
		Rarity = RARITY_NAME[f.Rarity] or "Common",
		ItemType = "PhysicalMoveset",
		ItemId = it and it.Id or nil,
		Attributes = attrs,
	}
end

local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local function getDisplay(f)
	local info = { Name = f.Short, Desc = "", Sprite = nil }
	pcall(function()
		local IC = require(RS.ItemConfig)
		for id = 1, 3000 do
			local r = IC.match(id)
			if r and not r:isErr() then
				local v = r:unwrap()
				if v.Index and v.Index.StorageKey == f.Full and v.Index.IdType == "PhysicalMoveset" then
					info.Name = v.Display.Name or info.Name
					info.Desc = v.Display.Description or ""
					info.Sprite = v.Display.Sprite
					break
				end
			end
		end
	end)
	return info
end

local displayCache = {}
local function playSfx(name)
	pcall(function()
		require(RS.Controllers.UI.Spinner.SpinnerUtil).playSound(name)
	end)
end

local function tw(obj, t, props, style, dir)
	local x = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quad, dir or Enum.EasingDirection.Out), props)
	x:Play()
	return x
end

local function showReveal(f)
	local d = displayCache[f.Full] or getDisplay(f)
	displayCache[f.Full] = d
	local color = RARITY_COLOR[f.Rarity]
	local pg = LP:WaitForChild("PlayerGui")
	local old = pg:FindFirstChild("GachaVisualReveal")
	if old then old:Destroy() end

	local sg = Scope:New("ScreenGui")
	sg.Name = "GachaVisualReveal"
	sg.IgnoreGuiInset = true
	sg.ResetOnSpawn = false
	sg.DisplayOrder = 100
	sg.Parent = pg

	local blur = Scope:New("BlurEffect")
	blur.Size = 0
	blur.Parent = Lighting
	tw(blur, 0.4, { Size = 18 })

	local bg = Scope:New("TextButton")
	bg.Text = ""
	bg.AutoButtonColor = false
	bg.Size = UDim2.fromScale(1, 1)
	bg.BackgroundColor3 = Color3.new(0, 0, 0)
	bg.BackgroundTransparency = 1
	bg.Parent = sg
	tw(bg, 0.4, { BackgroundTransparency = 0.35 })

	local center = Scope:New("Frame")
	center.AnchorPoint = Vector2.new(0.5, 0.5)
	center.Position = UDim2.fromScale(0.5, 0.42)
	center.Size = UDim2.fromOffset(0, 0)
	center.BackgroundTransparency = 1
	center.Parent = bg

	local rays = Scope:New("Frame")
	rays.AnchorPoint = Vector2.new(0.5, 0.5)
	rays.Position = UDim2.fromScale(0.5, 0.5)
	rays.Size = UDim2.fromOffset(900, 900)
	rays.BackgroundTransparency = 1
	rays.Parent = center
	for i = 0, 11 do
		local r = Scope:New("Frame")
		r.AnchorPoint = Vector2.new(0.5, 0.5)
		r.Position = UDim2.fromScale(0.5, 0.5)
		r.Size = UDim2.new(1, 0, 0, i % 2 == 0 and 46 or 26)
		r.Rotation = i * 15
		r.BorderSizePixel = 0
		r.BackgroundColor3 = Color3.new(1, 1, 1)
		r.BackgroundTransparency = 1
		r.Parent = rays
		local g = Scope:New("UIGradient", r)
		g.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.5, 0.45),
			NumberSequenceKeypoint.new(1, 1),
		})
		tw(r, 0.6, { BackgroundTransparency = 0 })
	end

	local glow = Scope:New("Frame")
	glow.AnchorPoint = Vector2.new(0.5, 0.5)
	glow.Position = UDim2.fromScale(0.5, 0.5)
	glow.Size = UDim2.fromOffset(0, 0)
	glow.BackgroundColor3 = color
	glow.BackgroundTransparency = 0.25
	glow.Parent = center
	Scope:New("UICorner", glow).CornerRadius = UDim.new(1, 0)
	local gg = Scope:New("UIGradient", glow)
	gg.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.2),
		NumberSequenceKeypoint.new(1, 1),
	})
	gg.Rotation = 90

	local flash = Scope:New("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0.1
	flash.ZIndex = 20
	flash.Parent = sg
	tw(flash, 0.5, { BackgroundTransparency = 1 })

	local icon = Scope:New("ImageLabel")
	icon.AnchorPoint = Vector2.new(0.5, 0.5)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromOffset(0, 0)
	icon.Rotation = -25
	icon.BackgroundTransparency = 1
	icon.ScaleType = Enum.ScaleType.Fit
	icon.ZIndex = 5
	icon.Parent = center
	if d.Sprite then
		icon.Image = d.Sprite.Image
		icon.ImageRectOffset = d.Sprite.ImageRectOffset
		icon.ImageRectSize = d.Sprite.ImageRectSize
	else
		pcall(function()
			local s = require(RS.Spritesheets).match(f.Full .. "1"):asNullable()
			local IU = require(RS.Modules.Asset.ImageUtil)
			if s then IU.applySprite(IU.getImageFromSprite(s), { Icon = icon }) end
		end)
	end

	local function label(text, y, size, col, font)
		local t = Scope:New("TextLabel")
		t.AnchorPoint = Vector2.new(0.5, 0)
		t.Position = UDim2.new(0.5, 0, 0.42, y)
		t.Size = UDim2.new(0.8, 0, 0, size + 8)
		t.BackgroundTransparency = 1
		t.Font = font or Enum.Font.FredokaOne
		t.TextSize = size
		t.TextColor3 = col
		t.TextStrokeTransparency = 0.2
		t.TextTransparency = 1
		t.TextStrokeTransparency = 1
		t.TextWrapped = true
		t.Text = text
		t.ZIndex = 10
		t.Parent = bg
		return t
	end
	local tTop = label("You got", 150, 26, Color3.new(1, 1, 1))
	local tName = label(d.Name .. " Fruit", 180, 54, color)
	local tRar = label("★ " .. RARITY_NAME[f.Rarity] .. " ★", 242, 26, color)
	local tDesc = label(d.Desc, 280, 18, Color3.fromRGB(220, 220, 230), Enum.Font.Gotham)
	local tHint = label("Click anywhere to close", 340, 16, Color3.fromRGB(160, 160, 170), Enum.Font.Gotham)
	tName.Font = Enum.Font.FredokaOne

	playSfx("Blox_UnboxingReveal_01")
	tw(glow, 0.6, { Size = UDim2.fromOffset(420, 420) }, Enum.EasingStyle.Back)
	tw(icon, 0.7, { Size = UDim2.fromOffset(280, 280), Rotation = 0 }, Enum.EasingStyle.Back)

	if f.Rarity >= 3 then
		pcall(function()
			local vs = workspace.CurrentCamera.ViewportSize
			require(RS.Controllers.UI.Spinner.Components.Confetti)().spawnAt(Vector2.new(vs.X / 2, vs.Y / 2), {
				CONFETTI_COUNT = f.Rarity >= 4 and 60 or 30,
				CONFETTI_LIFETIME = 10,
				CONFETTI_AIR_DRAG = 0.7,
				CONFETTI_GRAVITY = Vector2.new(0, 600),
			})
		end)
	end

	task.delay(0.35, function()
		for i, t in ipairs({ tTop, tName, tRar, tDesc, tHint }) do
			task.delay((i - 1) * 0.12, function()
				if t.Parent then
					tw(t, 0.35, { TextTransparency = 0, TextStrokeTransparency = 0.3 })
				end
			end)
		end
	end)

	local alive = true
	local t0 = os.clock()
	task.spawn(function()
		while alive and sg.Parent do
			local t = os.clock() - t0
			rays.Rotation = t * 25
			if t > 0.7 then
				icon.Position = UDim2.new(0.5, 0, 0.5, math.sin(t * 2.2) * 10)
				icon.Rotation = math.sin(t * 1.4) * 4
				local s = 420 + math.sin(t * 3) * 25
				glow.Size = UDim2.fromOffset(s, s)
			end
			task.wait()
		end
	end)

	local closing = false
	local function close()
		if closing then return end
		closing = true
		tw(bg, 0.3, { BackgroundTransparency = 1 })
		tw(blur, 0.3, { Size = 0 })
		tw(icon, 0.3, { Size = UDim2.fromOffset(0, 0) }, Enum.EasingStyle.Back, Enum.EasingDirection.In)
		tw(glow, 0.3, { Size = UDim2.fromOffset(0, 0) })
		for _, c in ipairs(bg:GetDescendants()) do
			if c:IsA("TextLabel") then tw(c, 0.2, { TextTransparency = 1, TextStrokeTransparency = 1 }) end
			if c:IsA("Frame") and c.Parent == rays then tw(c, 0.2, { BackgroundTransparency = 1 }) end
		end
		task.wait(0.35)
		alive = false
		blur:Destroy()
		sg:Destroy()
	end
	task.delay(0.8, function()
		Scope:Connect(bg.MouseButton1Click,close)
	end)
	task.delay(12, close)
end

local function getSpinHandler()
	local re = require(RS.Modules.Net):RemoteEvent("SpinGacha")
	for _, c in ipairs(getconnections(re.OnClientEvent)) do
		if c.Function then
			return c.Function, re
		end
	end
	return nil, re
end

local function fakeSpin(fruit)
	local Spinner = require(RS.Controllers.UI.Spinner)
	if Spinner:IsOpen() then
		Spinner:Close()
		local t = os.clock()
		while Spinner:IsOpen() and os.clock() - t < 2 do task.wait() end
		task.wait(0.3)
	end
	local raffle = {}
	for _, f in ipairs(FRUITS) do
		table.insert(raffle, makeItem(f))
	end
	local winner = makeItem(fruit, true)
	local data = { BoxName = BOX, Winners = { winner }, RaffleData = raffle }

	local cleanup = stageModel(fruit)
	local conn
	conn = Spinner.OnClose(function()
		if conn then conn:Disconnect() conn = nil end
		if cleanup then
			task.delay(0.5, cleanup)
		else
			task.spawn(showReveal, fruit)
		end
	end)
	task.delay(30, function()
		if conn then conn:Disconnect() conn = nil end
	end)

	local fn, re = getSpinHandler()
	if fn then
		task.spawn(function()
			local setId = setthreadidentity or set_thread_identity or setidentity
			if setId then pcall(setId, 2) end
			fn(data)
		end)
		return true
	elseif firesignal then
		firesignal(re.OnClientEvent, data)
		return true
	end
	return false, "SpinGacha listener not found"
end

local parent = LP:WaitForChild("PlayerGui")
for _, p in ipairs({ parent, gethui and gethui() or nil }) do
	local old = p and p:FindFirstChild("GachaVisual")
	if old then old:Destroy() end
end

local gui = Scope:New("ScreenGui")
gui.Name = "GachaVisual"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parent

local main = Scope:New("Frame")
main.Size = UDim2.fromOffset(360, 430)
main.Position = UDim2.new(0, 40, 0.5, -215)
main.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
main.BorderSizePixel = 0
main.Parent = gui
Scope:New("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Scope:New("UIStroke", main)
stroke.Color = Color3.fromRGB(255, 200, 60)
stroke.Thickness = 1.5

local title = Scope:New("TextLabel")
title.Size = UDim2.new(1, -80, 0, 34)
title.Position = UDim2.fromOffset(12, 0)
title.BackgroundTransparency = 1
title.Font = Enum.Font.GothamBold
title.TextSize = 16
title.TextXAlignment = Enum.TextXAlignment.Left
title.TextColor3 = Color3.fromRGB(255, 220, 120)
title.Text = "🎰 Gacha Simulator"
title.Parent = main

local function topBtn(txt, x, color)
	local b = Scope:New("TextButton")
	b.Size = UDim2.fromOffset(28, 24)
	b.Position = UDim2.new(1, x, 0, 5)
	b.BackgroundColor3 = color
	b.Text = txt
	b.Font = Enum.Font.GothamBold
	b.TextSize = 14
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Parent = main
	Scope:New("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end
local closeBtn = topBtn("X", -36, Color3.fromRGB(200, 60, 60))
local minBtn = topBtn("-", -68, Color3.fromRGB(70, 70, 85))

local body = Scope:New("Frame")
body.Size = UDim2.new(1, 0, 1, -34)
body.Position = UDim2.fromOffset(0, 34)
body.BackgroundTransparency = 1
body.Parent = main

local search = Scope:New("TextBox")
search.Size = UDim2.new(1, -110, 0, 30)
search.Position = UDim2.fromOffset(10, 4)
search.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
search.PlaceholderText = "Search fruits..."
search.Text = ""
search.ClearTextOnFocus = false
search.Font = Enum.Font.Gotham
search.TextSize = 14
search.TextColor3 = Color3.new(1, 1, 1)
search.PlaceholderColor3 = Color3.fromRGB(140, 140, 150)
search.Parent = body
Scope:New("UICorner", search).CornerRadius = UDim.new(0, 6)

local randBtn = Scope:New("TextButton")
randBtn.Size = UDim2.fromOffset(90, 30)
randBtn.Position = UDim2.new(1, -100, 0, 4)
randBtn.BackgroundColor3 = Color3.fromRGB(80, 60, 160)
randBtn.Text = "🎲 Random"
randBtn.Font = Enum.Font.GothamBold
randBtn.TextSize = 14
randBtn.TextColor3 = Color3.new(1, 1, 1)
randBtn.Parent = body
Scope:New("UICorner", randBtn).CornerRadius = UDim.new(0, 6)

local status = Scope:New("TextLabel")
status.Size = UDim2.new(1, -20, 0, 20)
status.Position = UDim2.new(0, 10, 1, -24)
status.BackgroundTransparency = 1
status.Font = Enum.Font.Gotham
status.TextSize = 13
status.TextXAlignment = Enum.TextXAlignment.Left
status.TextColor3 = Color3.fromRGB(180, 180, 190)
status.Text = "Click a fruit to spin · " .. #FRUITS .. " fruits"
status.Parent = body

local scroll = Scope:New("ScrollingFrame")
scroll.Size = UDim2.new(1, -20, 1, -70)
scroll.Position = UDim2.fromOffset(10, 40)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = body
local grid = Scope:New("UIGridLayout", scroll)
grid.CellSize = UDim2.fromOffset(78, 92)
grid.CellPadding = UDim2.fromOffset(6, 6)
grid.SortOrder = Enum.SortOrder.LayoutOrder

local ImageUtil, Spritesheets
pcall(function()
	ImageUtil = require(RS.Modules.Asset.ImageUtil)
	Spritesheets = require(RS.Spritesheets)
end)

local function setIcon(img, spriteName)
	pcall(function()
		local s = Spritesheets.match(spriteName):asNullable()
		if s then
			ImageUtil.applySprite(ImageUtil.getImageFromSprite(s), { Icon = img })
		end
	end)
end

local function play(f)
	local ok, err = fakeSpin(f)
	if ok then
		local mode = (MODELS[f.Full] and ITEM[f.Full]) and "3D original reveal" or "2D reveal"
		status.Text = "▶ Spinning: " .. f.Short .. " (" .. RARITY_NAME[f.Rarity] .. ") · " .. mode
		status.TextColor3 = RARITY_COLOR[f.Rarity]
	else
		status.Text = "✖ " .. tostring(err)
		status.TextColor3 = Color3.fromRGB(255, 90, 90)
	end
end

local cards = {}
for i, f in ipairs(FRUITS) do
	local b = Scope:New("TextButton")
	b.LayoutOrder = -f.Rarity * 1000 + i
	b.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
	b.Text = ""
	b.AutoButtonColor = true
	b.Parent = scroll
	Scope:New("UICorner", b).CornerRadius = UDim.new(0, 8)
	local st = Scope:New("UIStroke", b)
	st.Color = RARITY_COLOR[f.Rarity]
	st.Thickness = 1.5

	local img = Scope:New("ImageLabel")
	img.Size = UDim2.fromOffset(52, 52)
	img.Position = UDim2.new(0.5, -26, 0, 6)
	img.BackgroundTransparency = 1
	img.Parent = b
	setIcon(img, f.Full .. "1")

	local name = Scope:New("TextLabel")
	name.Size = UDim2.new(1, -4, 0, 16)
	name.Position = UDim2.new(0, 2, 0, 58)
	name.BackgroundTransparency = 1
	name.Font = Enum.Font.GothamBold
	name.TextScaled = true
	name.TextColor3 = Color3.new(1, 1, 1)
	name.Text = f.Short
	name.Parent = b

	local rar = Scope:New("TextLabel")
	rar.Size = UDim2.new(1, -4, 0, 14)
	rar.Position = UDim2.new(0, 2, 0, 74)
	rar.BackgroundTransparency = 1
	rar.Font = Enum.Font.Gotham
	rar.TextSize = 11
	rar.TextColor3 = RARITY_COLOR[f.Rarity]
	rar.Text = RARITY_NAME[f.Rarity]
	rar.Parent = b

	local badge = Scope:New("TextLabel")
	badge.Name = "Badge3D"
	badge.Size = UDim2.fromOffset(22, 14)
	badge.Position = UDim2.new(1, -24, 0, 2)
	badge.BackgroundColor3 = Color3.fromRGB(60, 200, 120)
	badge.Font = Enum.Font.GothamBold
	badge.TextSize = 10
	badge.TextColor3 = Color3.new(1, 1, 1)
	badge.Text = "3D"
	badge.Visible = MODELS[f.Full] ~= nil and ITEM[f.Full] ~= nil
	badge.Parent = b
	Scope:New("UICorner", badge).CornerRadius = UDim.new(0, 4)

	Scope:Connect(b.MouseButton1Click,function() play(f) end)
	cards[b] = f
end

Scope:Connect(search:GetPropertyChangedSignal("Text"),function()
	local q = search.Text:lower()
	for b, f in pairs(cards) do
		b.Visible = q == "" or f.Short:lower():find(q, 1, true) ~= nil
	end
end)

task.spawn(function()
	while gui.Parent do
		task.wait(10)
		if not gui.Parent then break end
		for b, f in pairs(cards) do
			local bd = b:FindFirstChild("Badge3D")
			if bd then bd.Visible = MODELS[f.Full] ~= nil and ITEM[f.Full] ~= nil end
		end
	end
end)

Scope:Connect(randBtn.MouseButton1Click,function()
	play(FRUITS[math.random(1, #FRUITS)])
end)

local minimized = false
Scope:Connect(minBtn.MouseButton1Click,function()
	minimized = not minimized
	body.Visible = not minimized
	main.Size = minimized and UDim2.fromOffset(360, 34) or UDim2.fromOffset(360, 430)
	minBtn.Text = minimized and "+" or "-"
end)
Scope:Connect(closeBtn.MouseButton1Click,function() gui.Enabled = false end)

do
	local dragging, startPos, startMouse
	Scope:Connect(title.InputBegan,function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging, startPos, startMouse = true, main.Position, i.Position
		end
	end)
	Scope:Connect(UIS.InputChanged,function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			local d = i.Position - startMouse
			main.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + d.X, startPos.Y.Scale, startPos.Y.Offset + d.Y)
		end
	end)
	Scope:Connect(UIS.InputEnded,function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = false
		end
	end)
end

_G.GachaVisualSpin = function(name)
	for _, f in ipairs(FRUITS) do
		if f.Short:lower() == tostring(name):lower() then
			return play(f)
		end
	end
	warn("[GachaVisual] Fruit not found: " .. tostring(name))
end

print("[GachaVisual] Loaded, fruits: " .. #FRUITS)
local api = {}
local skin=RequireModule('modules/ui/fruit_windows.lua').Attach({Kind='gacha',Gui=gui,Main=main,Body=body,Title=title,Close=closeBtn,Minimize=minBtn,Search=search,Status=status,Scroll=scroll,Random=randBtn,Grid=grid,Cards=cards,RarityColors=RARITY_COLOR})
Scope:Connect(gui:GetPropertyChangedSignal('Enabled'),function()if not api.Closing and api.OnVisibilityChanged then api.OnVisibilityChanged(gui.Enabled)end end)
function api.Open() gui.Enabled = true;skin:Show() end
function api.Destroy() api.Closing=true;G.GachaVisualScanId = (G.GachaVisualScanId or 0) + 1; gui:Destroy() end
Scope.Hooks[#Scope.Hooks+1] = api.Destroy
return api
