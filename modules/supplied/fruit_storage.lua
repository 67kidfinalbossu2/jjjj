-- Supplied original fruit tool. Only scope ownership and reopen/teardown are adapted.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local UIS = game:GetService("UserInputService")
local LP = Players.LocalPlayer

local IRS = require(RS.ItemReplicationService)
local IC = require(RS.ItemConfig)
local KEY = "Quantity"

local RARITY_ORDER = { Common = 0, Uncommon = 1, Rare = 2, Legendary = 3, Mythical = 4, Premium = 5 }
local RARITY_COLOR = {
	[0] = Color3.fromRGB(170, 170, 170),
	Color3.fromRGB(90, 170, 255),
	Color3.fromRGB(170, 90, 255),
	Color3.fromRGB(255, 70, 200),
	Color3.fromRGB(255, 60, 60),
	Color3.fromRGB(255, 200, 60),
}

local FRUITS = {}
do
	local okRar, RarityUtil = pcall(require, RS.Modules.Asset.RarityUtil)
	for id = 1, 3000 do
		local ok, r = pcall(IC.match, id)
		if ok and r and not r:isErr() then
			local v = r:unwrap()
			local idx = v.Index
			local tags = v.Inventory and v.Inventory.Tags or {}
			if idx and idx.IdType == "PhysicalMoveset" and not table.find(tags, "HasInvisibleTile") then
				local rar = 0
				pcall(function()
					local q = v.Quality and v.Quality.Rarity
					if typeof(q) == "string" then rar = RARITY_ORDER[q] or 0
					elseif typeof(q) == "number" then rar = q
					elseif typeof(q) == "table" then rar = q.Value or RARITY_ORDER[q.Name] or 0 end
				end)
				table.insert(FRUITS, {
					Id = idx.ItemId,
					Key = idx.StorageKey,
					Name = (v.Display and v.Display.Name) or idx.StorageKey,
					Sprite = v.Display and v.Display.Sprite,
					Rarity = rar,
				})
			end
		end
	end
	table.sort(FRUITS, function(a, b)
		if a.Rarity ~= b.Rarity then return a.Rarity > b.Rarity end
		return a.Name < b.Name
	end)
end

local G = getgenv and getgenv() or _G
G.FruitStorageVisual = G.FruitStorageVisual or { Overrides = {}, Real = {} }
local STATE = G.FruitStorageVisual
local OVR, REAL = STATE.Overrides, STATE.Real

local function readQty(id)
	return IRS:ReadItem(KEY, id, nil)
end

local function realQty(id)
	if REAL[id] ~= nil then return REAL[id] or 0 end
	return readQty(id) or 0
end

local function setFake(id, n)
	if REAL[id] == nil then REAL[id] = readQty(id) or false end
	n = math.max(0, math.floor(n))
	if n == 0 and not REAL[id] then
		OVR[id] = nil
		IRS:WriteTempItem(KEY, id, nil, nil)
		REAL[id] = nil
		return
	end
	OVR[id] = n
	IRS:WriteTempItem(KEY, id, nil, n > 0 and n or nil)
end

local function resetOne(id)
	if REAL[id] == nil then return end
	OVR[id] = nil
	IRS:WriteTempItem(KEY, id, nil, REAL[id] or nil)
	REAL[id] = nil
end

local function resetAll()
	for id in pairs(REAL) do resetOne(id) end
end

local function curQty(id)
	return OVR[id] or readQty(id) or 0
end

STATE.LoopId = (STATE.LoopId or 0) + 1
do
	local myId = STATE.LoopId
	task.spawn(function()
		while STATE.LoopId == myId do
			task.wait(1)
			for id, n in pairs(OVR) do
				local cur = readQty(id)
				if cur ~= n then
					if cur ~= nil then REAL[id] = cur end
					IRS:WriteTempItem(KEY, id, nil, n > 0 and n or nil)
				end
			end
		end
	end)
end

local parent = LP:WaitForChild("PlayerGui")
for _, p in ipairs({ parent, gethui and gethui() or nil }) do
	local old = p and p:FindFirstChild("FruitStorageVisual")
	if old then old:Destroy() end
end

local gui = Scope:New("ScreenGui")
gui.Name = "FruitStorageVisual"
gui.ResetOnSpawn = false
gui.DisplayOrder = 50
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
gui.Parent = parent

local W, H = 420, 470
local main = Scope:New("Frame")
main.Size = UDim2.fromOffset(W, H)
main.Position = UDim2.new(1, -W - 40, 0.5, -H / 2)
main.BackgroundColor3 = Color3.fromRGB(24, 24, 30)
main.BorderSizePixel = 0
main.Parent = gui
Scope:New("UICorner", main).CornerRadius = UDim.new(0, 10)
local stroke = Scope:New("UIStroke", main)
stroke.Color = Color3.fromRGB(90, 200, 140)
stroke.Thickness = 1.5

local function mkText(cls, props)
	local o = Scope:New(cls)
	o.BackgroundTransparency = 1
	o.Font = Enum.Font.Gotham
	o.TextColor3 = Color3.new(1, 1, 1)
	o.TextSize = 13
	for k, v in pairs(props) do o[k] = v end
	return o
end

local function mkBtn(text, color, parentObj, size, pos)
	local b = Scope:New("TextButton")
	b.Size = size
	b.Position = pos or UDim2.new()
	b.BackgroundColor3 = color
	b.Text = text
	b.Font = Enum.Font.GothamBold
	b.TextSize = 13
	b.TextColor3 = Color3.new(1, 1, 1)
	b.AutoButtonColor = true
	b.Parent = parentObj
	Scope:New("UICorner", b).CornerRadius = UDim.new(0, 6)
	return b
end

local title = mkText("TextLabel", {
	Size = UDim2.new(1, -80, 0, 34),
	Position = UDim2.fromOffset(12, 0),
	Font = Enum.Font.GothamBold,
	TextSize = 16,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(140, 240, 180),
	Text = "📦 Fruit Storage Editor (Visual Only)",
	Parent = main,
})
local closeBtn = mkBtn("X", Color3.fromRGB(200, 60, 60), main, UDim2.fromOffset(28, 24), UDim2.new(1, -36, 0, 5))
local minBtn = mkBtn("-", Color3.fromRGB(70, 70, 85), main, UDim2.fromOffset(28, 24), UDim2.new(1, -68, 0, 5))

local body = Scope:New("Frame")
body.Size = UDim2.new(1, 0, 1, -34)
body.Position = UDim2.fromOffset(0, 34)
body.BackgroundTransparency = 1
body.Parent = main

local search = Scope:New("TextBox")
search.Size = UDim2.new(1, -130, 0, 28)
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

local filterMode = 0
local FILTER_TEXT = { [0] = "Show: All", "Show: Owned", "Show: Missing" }
local filterBtn = mkBtn(FILTER_TEXT[0], Color3.fromRGB(60, 60, 80), body, UDim2.fromOffset(110, 28), UDim2.new(1, -120, 0, 4))

local bulkAmt = Scope:New("TextBox")
bulkAmt.Size = UDim2.fromOffset(50, 28)
bulkAmt.Position = UDim2.fromOffset(10, 38)
bulkAmt.BackgroundColor3 = Color3.fromRGB(40, 40, 50)
bulkAmt.Text = "1"
bulkAmt.Font = Enum.Font.GothamBold
bulkAmt.TextSize = 14
bulkAmt.TextColor3 = Color3.new(1, 1, 1)
bulkAmt.Parent = body
Scope:New("UICorner", bulkAmt).CornerRadius = UDim.new(0, 6)
local addMissingBtn = mkBtn("Add Missing", Color3.fromRGB(60, 140, 90), body, UDim2.fromOffset(104, 28), UDim2.fromOffset(66, 38))
local addAllBtn = mkBtn("All +N", Color3.fromRGB(70, 110, 180), body, UDim2.fromOffset(80, 28), UDim2.fromOffset(176, 38))
local resetBtn = mkBtn("Reset All", Color3.fromRGB(170, 80, 60), body, UDim2.fromOffset(80, 28), UDim2.fromOffset(262, 38))
local helpLbl = mkText("TextLabel", {
	Size = UDim2.fromOffset(60, 28),
	Position = UDim2.fromOffset(348, 38),
	TextSize = 11,
	TextColor3 = Color3.fromRGB(150, 150, 160),
	Text = "N = left box",
	Parent = body,
})

local status = mkText("TextLabel", {
	Size = UDim2.new(1, -20, 0, 20),
	Position = UDim2.new(0, 10, 1, -24),
	TextSize = 12,
	TextXAlignment = Enum.TextXAlignment.Left,
	TextColor3 = Color3.fromRGB(180, 180, 190),
	Text = #FRUITS .. " fruits · open the in-game Treasure tab to see changes",
	Parent = body,
})

local scroll = Scope:New("ScrollingFrame")
scroll.Size = UDim2.new(1, -20, 1, -102)
scroll.Position = UDim2.fromOffset(10, 72)
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = 5
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.CanvasSize = UDim2.new()
scroll.Parent = body
local list = Scope:New("UIListLayout", scroll)
list.Padding = UDim.new(0, 4)
list.SortOrder = Enum.SortOrder.LayoutOrder

local function bulkN()
	return math.max(0, math.floor(tonumber(bulkAmt.Text) or 1))
end

local rows = {}
local function refreshRow(row)
	local f = row.F
	local cur = curQty(f.Id)
	local real = realQty(f.Id)
	row.Qty.Text = tostring(cur)
	if OVR[f.Id] then
		row.Info.Text = "Real " .. real .. " → Shown " .. cur
		row.Info.TextColor3 = Color3.fromRGB(140, 240, 180)
	else
		row.Info.Text = real > 0 and ("Owned " .. real) or "Not owned"
		row.Info.TextColor3 = Color3.fromRGB(150, 150, 160)
	end
end

local function refreshAll()
	for _, row in ipairs(rows) do refreshRow(row) end
end

local function applyFilter()
	local q = search.Text:lower()
	for _, row in ipairs(rows) do
		local f = row.F
		local okName = q == "" or f.Name:lower():find(q, 1, true) ~= nil or f.Key:lower():find(q, 1, true) ~= nil
		local owned = realQty(f.Id) > 0
		local okMode = filterMode == 0 or (filterMode == 1 and owned) or (filterMode == 2 and not owned)
		row.Frame.Visible = okName and okMode
	end
end

for i, f in ipairs(FRUITS) do
	local fr = Scope:New("Frame")
	fr.Size = UDim2.new(1, -6, 0, 44)
	fr.BackgroundColor3 = Color3.fromRGB(36, 36, 46)
	fr.LayoutOrder = i
	fr.Parent = scroll
	Scope:New("UICorner", fr).CornerRadius = UDim.new(0, 8)
	local st = Scope:New("UIStroke", fr)
	st.Color = RARITY_COLOR[f.Rarity] or RARITY_COLOR[0]
	st.Thickness = 1

	local icon = Scope:New("ImageLabel")
	icon.Size = UDim2.fromOffset(36, 36)
	icon.Position = UDim2.fromOffset(4, 4)
	icon.BackgroundTransparency = 1
	icon.Parent = fr
	if f.Sprite then
		pcall(function()
			icon.Image = f.Sprite.Image
			icon.ImageRectOffset = f.Sprite.ImageRectOffset
			icon.ImageRectSize = f.Sprite.ImageRectSize
		end)
	end

	mkText("TextLabel", {
		Size = UDim2.new(1, -220, 0, 20),
		Position = UDim2.fromOffset(46, 3),
		Font = Enum.Font.GothamBold,
		TextSize = 14,
		TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd,
		TextColor3 = RARITY_COLOR[f.Rarity] or Color3.new(1, 1, 1),
		Text = f.Name,
		Parent = fr,
	})
	local info = mkText("TextLabel", {
		Size = UDim2.new(1, -220, 0, 16),
		Position = UDim2.fromOffset(46, 23),
		TextSize = 11,
		TextXAlignment = Enum.TextXAlignment.Left,
		Parent = fr,
	})

	local minus = mkBtn("-", Color3.fromRGB(80, 60, 60), fr, UDim2.fromOffset(28, 28), UDim2.new(1, -170, 0, 8))
	local qty = Scope:New("TextBox")
	qty.Size = UDim2.fromOffset(48, 28)
	qty.Position = UDim2.new(1, -138, 0, 8)
	qty.BackgroundColor3 = Color3.fromRGB(48, 48, 60)
	qty.Font = Enum.Font.GothamBold
	qty.TextSize = 14
	qty.TextColor3 = Color3.new(1, 1, 1)
	qty.ClearTextOnFocus = false
	qty.Parent = fr
	Scope:New("UICorner", qty).CornerRadius = UDim.new(0, 6)
	local plus = mkBtn("+", Color3.fromRGB(60, 110, 80), fr, UDim2.fromOffset(28, 28), UDim2.new(1, -86, 0, 8))
	local undo = mkBtn("R", Color3.fromRGB(70, 70, 85), fr, UDim2.fromOffset(28, 28), UDim2.new(1, -52, 0, 8))

	local row = { F = f, Frame = fr, Qty = qty, Info = info }
	table.insert(rows, row)

	Scope:Connect(minus.MouseButton1Click,function()
		setFake(f.Id, curQty(f.Id) - 1)
		refreshRow(row)
	end)
	Scope:Connect(plus.MouseButton1Click,function()
		setFake(f.Id, curQty(f.Id) + 1)
		refreshRow(row)
	end)
	Scope:Connect(undo.MouseButton1Click,function()
		resetOne(f.Id)
		refreshRow(row)
	end)
	Scope:Connect(qty.FocusLost,function()
		local n = tonumber(qty.Text)
		if n then setFake(f.Id, n) end
		refreshRow(row)
	end)
end

Scope:Connect(search:GetPropertyChangedSignal("Text"),applyFilter)
Scope:Connect(filterBtn.MouseButton1Click,function()
	filterMode = (filterMode + 1) % 3
	filterBtn.Text = FILTER_TEXT[filterMode]
	applyFilter()
end)

Scope:Connect(addMissingBtn.MouseButton1Click,function()
	local n, c = math.max(1, bulkN()), 0
	for _, f in ipairs(FRUITS) do
		if (readQty(f.Id) or 0) <= 0 then
			setFake(f.Id, n)
			c = c + 1
		end
	end
	refreshAll()
	applyFilter()
	status.Text = "Added " .. c .. " missing fruits, " .. n .. " each"
end)
Scope:Connect(addAllBtn.MouseButton1Click,function()
	local n = bulkN()
	for _, f in ipairs(FRUITS) do
		setFake(f.Id, curQty(f.Id) + n)
	end
	refreshAll()
	status.Text = "All fruits +" .. n
end)
Scope:Connect(resetBtn.MouseButton1Click,function()
	resetAll()
	refreshAll()
	applyFilter()
	status.Text = "All restored to real amounts"
end)

local minimized = false
Scope:Connect(minBtn.MouseButton1Click,function()
	minimized = not minimized
	body.Visible = not minimized
	main.Size = minimized and UDim2.fromOffset(W, 34) or UDim2.fromOffset(W, H)
	minBtn.Text = minimized and "+" or "-"
end)
Scope:Connect(closeBtn.MouseButton1Click,function()
	gui.Enabled = false
end)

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

task.spawn(function()
	while gui.Parent do
		task.wait(2)
		if gui.Parent then refreshAll() end
	end
end)

refreshAll()
applyFilter()

_G.FruitStorageSet = function(name, n)
	for _, f in ipairs(FRUITS) do
		if f.Name:lower() == tostring(name):lower() or f.Key:lower() == tostring(name):lower() then
			setFake(f.Id, n)
			refreshAll()
			return true
		end
	end
	warn("[FruitStorageVisual] Fruit not found: " .. tostring(name))
end
_G.FruitStorageReset = function()
	resetAll()
	refreshAll()
end

print("[FruitStorageVisual] Loaded, fruits: " .. #FRUITS)
local api = {}
local skin=RequireModule('modules/ui/fruit_windows.lua').Attach({Kind='storage',Gui=gui,Main=main,Body=body,Title=title,Close=closeBtn,Minimize=minBtn,Search=search,Status=status,Scroll=scroll,Filter=filterBtn,Amount=bulkAmt,Missing=addMissingBtn,All=addAllBtn,Reset=resetBtn,Help=helpLbl,List=list,Rows=rows})
function api.Snapshot()
 local values={};for id,n in pairs(OVR)do values[tostring(id)]=n end;return values
end
function api.Restore(values)
 if type(values)~='table'then return end
 api.Restoring=true
 for _,fruit in ipairs(FRUITS)do
  local n=values[tostring(fruit.Id)]or values[fruit.Id]
  if type(n)=='number'and n==n and n>=0 and n<=1000000 then setFake(fruit.Id,n)end
 end
 refreshAll();api.Restoring=false
end
local function changed()if not api.Closing and not api.Restoring and api.OnChanged then api.OnChanged(api.Snapshot())end end
local originalSetFake,originalResetOne=setFake,resetOne
setFake=function(id,n)originalSetFake(id,n);changed()end
resetOne=function(id)originalResetOne(id);changed()end
Scope:Connect(gui:GetPropertyChangedSignal('Enabled'),function()if not api.Closing and api.OnVisibilityChanged then api.OnVisibilityChanged(gui.Enabled)end end)
function api.Open() gui.Enabled = true;skin:Show() end
function api.Destroy() api.Closing=true;STATE.LoopId = STATE.LoopId + 1; resetAll(); gui:Destroy() end
Scope.Hooks[#Scope.Hooks+1] = api.Destroy
return api
