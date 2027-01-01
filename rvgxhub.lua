local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local TweenService = game:GetService("TweenService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
if not player then
	repeat task.wait() until Players.LocalPlayer
	player = Players.LocalPlayer
end

-- ================= CONFIG (HEPSI KAPALI BASLAR) =================
local Config = {
	ESP = false,
	ESPColor = Color3.fromRGB(145, 90, 255),
	NoRecoil = false,
	NoSpread = false,
	MaxRange = false,
	RapidFire = false,
	FireRateMultiplier = 2,
	InfiniteAmmo = false,
	AmmoValue = 999,
	Debug = false
}
-- ================= CONFIG END =================

local state = {
	character = nil,
	humanoid = nil,
	currentTool = nil,
	ammoAttrName = nil,
	toolAmmoAttrName = nil,
	remotes = {},
	toolConns = {},
	espMap = {},
	cachedModules = {},
	originals = {},
	lastConfigSig = "",
	statusUpdater = nil,
	toastFn = nil
}

local function getConfigSig()
	return table.concat({
		tostring(Config.NoRecoil),
		tostring(Config.NoSpread),
		tostring(Config.MaxRange),
		tostring(Config.RapidFire),
		tostring(Config.InfiniteAmmo),
		tostring(Config.FireRateMultiplier),
		tostring(Config.AmmoValue)
	}, "|")
end

local function notify(msg)
	if state.toastFn then
		pcall(state.toastFn, tostring(msg))
	end
end

local function log(msg)
	if Config.Debug then
		print("[rvgx hub] " .. tostring(msg))
	end
end

local function safeCall(fn, ...)
	local ok, err = pcall(fn, ...)
	if not ok then
		log("ERR: " .. tostring(err))
	end
	return ok
end

local function clearESP()
	for plr, h in pairs(state.espMap) do
		pcall(function()
			if h then h:Destroy() end
		end)
		state.espMap[plr] = nil
	end
end

local function discoverRemotes()
	table.clear(state.remotes)
	pcall(function()
		for _, obj in ipairs(game:GetDescendants()) do
			if obj:IsA("RemoteEvent") or obj:IsA("RemoteFunction") then
				table.insert(state.remotes, obj)
			end
		end
	end)
	log("Remotes scanned: " .. tostring(#state.remotes))
end

local function discoverConfigModules()
	table.clear(state.cachedModules)

	local configs = ReplicatedStorage:FindFirstChild("Configs")
	local toolsFolder = configs and configs:FindFirstChild("Tools")
	local gunsFolder = toolsFolder and toolsFolder:FindFirstChild("Guns")
	local meleesFolder = toolsFolder and toolsFolder:FindFirstChild("Melees")

	local function collect(folder)
		if not folder then return end
		for _, obj in ipairs(folder:GetDescendants()) do
			if obj:IsA("ModuleScript") then
				table.insert(state.cachedModules, obj)
			end
		end
	end

	collect(gunsFolder)
	collect(meleesFolder)
	log("Modules collected: " .. tostring(#state.cachedModules))
end

local function discoverAmmoAttributes()
	state.ammoAttrName = nil
	state.toolAmmoAttrName = nil

	if state.character then
		pcall(function()
			for attr in pairs(state.character:GetAttributes()) do
				local lower = attr:lower()
				if lower:match("ammo") or lower:match("bullet") or lower:match("mag") or lower:match("clip") then
					state.ammoAttrName = attr
					break
				end
			end
		end)
	end

	local tool = state.currentTool
	if tool then
		pcall(function()
			for attr in pairs(tool:GetAttributes()) do
				local lower = attr:lower()
				if lower:match("ammo") or lower:match("bullet") or lower:match("mag") or lower:match("clip") then
					state.toolAmmoAttrName = attr
					break
				end
			end
		end)
	end
end

local function bindToolListeners(char)
	for _, conn in ipairs(state.toolConns) do
		pcall(function() conn:Disconnect() end)
	end
	table.clear(state.toolConns)

	local function refresh()
		local tool = char:FindFirstChildOfClass("Tool")
		if tool ~= state.currentTool then
			state.currentTool = tool
			if tool then
				log("Tool equipped: " .. tool.Name)
			end
			discoverAmmoAttributes()
			state.lastConfigSig = ""
		end
	end

	table.insert(state.toolConns, char.ChildAdded:Connect(function(child)
		if child:IsA("Tool") then refresh() end
	end))
	table.insert(state.toolConns, char.ChildRemoved:Connect(function(child)
		if child:IsA("Tool") then refresh() end
	end))

	refresh()
end

local function syncCharacter()
	local char = player.Character
	if not char then
		state.character = nil
		state.humanoid = nil
		state.currentTool = nil
		return false
	end

	state.character = char
	state.humanoid = char:FindFirstChildOfClass("Humanoid")
	bindToolListeners(char)
	return state.humanoid ~= nil
end

player.CharacterAdded:Connect(function()
	task.wait(0.5)
	syncCharacter()
	discoverRemotes()
	discoverConfigModules()
	state.lastConfigSig = ""
end)

Players.PlayerRemoving:Connect(function(plr)
	if state.espMap[plr] then
		pcall(function() state.espMap[plr]:Destroy() end)
		state.espMap[plr] = nil
	end
end)

task.spawn(function()
	syncCharacter()
	discoverRemotes()
	discoverConfigModules()
end)

local function saveOriginal(modKey, path, value)
	state.originals[modKey] = state.originals[modKey] or {}
	if state.originals[modKey][path] == nil then
		state.originals[modKey][path] = value
	end
end

local function setZeroValue(tbl, key, modKey, path)
	if type(tbl) ~= "table" or table.isfrozen(tbl) then return end
	local cur = tbl[key]
	if typeof(cur) == "Vector3" then
		saveOriginal(modKey, path, cur)
		if cur ~= Vector3.zero then
			pcall(function() tbl[key] = Vector3.zero end)
		end
	elseif type(cur) == "number" then
		saveOriginal(modKey, path, cur)
		if cur ~= 0 then
			pcall(function() tbl[key] = 0 end)
		end
	end
end

local function applyModuleTableMods(modKey, data)
	if type(data) ~= "table" then return end

	local recoilTbl = data.recoilable
	if type(recoilTbl) == "table" and not table.isfrozen(recoilTbl) then
		if Config.NoRecoil then
			setZeroValue(recoilTbl, "min", modKey, "recoilable.min")
			setZeroValue(recoilTbl, "max", modKey, "recoilable.max")
			if type(recoilTbl.value) == "number" then
				saveOriginal(modKey, "recoilable.value", recoilTbl.value)
				if recoilTbl.value ~= 0 then
					pcall(function() recoilTbl.value = 0 end)
				end
			end
		elseif state.originals[modKey] then
			for _, k in ipairs({"min", "max", "value"}) do
				local orig = state.originals[modKey]["recoilable." .. k]
				if orig ~= nil then
					pcall(function() recoilTbl[k] = orig end)
				end
			end
		end
	end

	local reloadTbl = data.reloadable
	if type(reloadTbl) == "table" and not table.isfrozen(reloadTbl) then
		if Config.InfiniteAmmo and type(reloadTbl.ammo) == "number" then
			saveOriginal(modKey, "reloadable.ammo", reloadTbl.ammo)
			if reloadTbl.ammo < Config.AmmoValue then
				pcall(function() reloadTbl.ammo = Config.AmmoValue end)
			end
		elseif not Config.InfiniteAmmo and state.originals[modKey] then
			local origAmmo = state.originals[modKey]["reloadable.ammo"]
			if origAmmo ~= nil then
				pcall(function() reloadTbl.ammo = origAmmo end)
			end
		end
	end

	local shootTbl = data.shootable
	if type(shootTbl) == "table" and not table.isfrozen(shootTbl) then
		if Config.NoSpread then
			setZeroValue(shootTbl, "spread", modKey, "shootable.spread")
		elseif state.originals[modKey] and state.originals[modKey]["shootable.spread"] ~= nil then
			pcall(function() shootTbl.spread = state.originals[modKey]["shootable.spread"] end)
		end

		if Config.MaxRange and type(shootTbl.range) == "number" then
			saveOriginal(modKey, "shootable.range", shootTbl.range)
			local targetRange = math.clamp(shootTbl.range * 2, shootTbl.range, 1500)
			if shootTbl.range < targetRange then
				pcall(function() shootTbl.range = targetRange end)
			end
		elseif not Config.MaxRange and state.originals[modKey] and state.originals[modKey]["shootable.range"] ~= nil then
			pcall(function() shootTbl.range = state.originals[modKey]["shootable.range"] end)
		end

		if Config.RapidFire and type(shootTbl.rate) == "number" then
			saveOriginal(modKey, "shootable.rate", shootTbl.rate)
			local targetRate = math.max(shootTbl.rate / Config.FireRateMultiplier, 0.04)
			if shootTbl.rate > targetRate then
				pcall(function() shootTbl.rate = targetRate end)
			end
		elseif not Config.RapidFire and state.originals[modKey] and state.originals[modKey]["shootable.rate"] ~= nil then
			pcall(function() shootTbl.rate = state.originals[modKey]["shootable.rate"] end)
		end
	end
end

local function applyAllWeaponMods(force)
	local sig = getConfigSig()
	if not force and sig == state.lastConfigSig then
		return
	end
	state.lastConfigSig = sig

	local anyBallistics = Config.NoRecoil or Config.NoSpread or Config.MaxRange or Config.RapidFire or Config.InfiniteAmmo
	local hasAnyOrig = next(state.originals) ~= nil
	if not anyBallistics and not hasAnyOrig then return end

	for _, mod in ipairs(state.cachedModules) do
		if mod and mod.Parent then
			local ok, data = pcall(require, mod)
			if ok and type(data) == "table" then
				pcall(applyModuleTableMods, mod:GetFullName(), data)
			end
		end
	end
end

local function applyAmmoMod()
	if not Config.InfiniteAmmo then return end

	if state.ammoAttrName and state.character then
		local cur = state.character:GetAttribute(state.ammoAttrName)
		if typeof(cur) == "number" and cur < 999999 then
			pcall(function() state.character:SetAttribute(state.ammoAttrName, 999999) end)
		end
	end

	if state.toolAmmoAttrName and state.currentTool then
		local cur = state.currentTool:GetAttribute(state.toolAmmoAttrName)
		if typeof(cur) == "number" and cur < 999999 then
			pcall(function() state.currentTool:SetAttribute(state.toolAmmoAttrName, 999999) end)
		end
	end
end

local function tryManualFire()
	local tool = state.currentTool
	if not tool then
		notify("Elde silah yok")
		log("Test Fire: no tool equipped")
		return
	end

	for _, remote in ipairs(state.remotes) do
		if remote and remote.Parent and remote:IsA("RemoteEvent") then
			local name = remote.Name:lower()
			if name:match("fire") or name:match("shoot") or name:match("attack") or name:match("trigger") then
				local ok = pcall(function() remote:FireServer() end)
				notify("Test Fire: " .. remote.Name)
				log("Fired remote: " .. remote:GetFullName() .. " ok=" .. tostring(ok))
				return
			end
		end
	end
	notify("Uygun RemoteEvent bulunamadi")
	log("Test Fire: no matching RemoteEvent")
end

local function updateESP()
	if not Config.ESP then
		if next(state.espMap) then clearESP() end
		return
	end

	local active = {}
	for _, other in ipairs(Players:GetPlayers()) do
		if other ~= player then
			active[other] = true
			local char = other.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if char and hum and hum.Health > 0 then
				local h = state.espMap[other]
				if not h or not h.Parent then
					h = Instance.new("Highlight")
					h.Name = "rvgx_ESP"
					h.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
					h.FillTransparency = 0.62
					h.OutlineTransparency = 0.15
					h.Parent = char
					state.espMap[other] = h
				end
				h.Adornee = char
				h.FillColor = Config.ESPColor
				h.OutlineColor = Config.ESPColor
			elseif state.espMap[other] then
				pcall(function() state.espMap[other]:Destroy() end)
				state.espMap[other] = nil
			end
		end
	end

	for cached in pairs(state.espMap) do
		if not active[cached] then
			pcall(function() state.espMap[cached]:Destroy() end)
			state.espMap[cached] = nil
		end
	end
end

local function addCorner(parent, radius)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, radius)
	c.Parent = parent
end

local function addStroke(parent, color, thickness, transparency, gradientColors)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
	if gradientColors then
		local g = Instance.new("UIGradient")
		g.Color = gradientColors
		g.Rotation = 35
		g.Parent = s
	end
	return s
end

local function mountGui()
	local parent = nil
	pcall(function() if gethui then parent = gethui() end end)
	if not parent then
		pcall(function() parent = game:GetService("CoreGui") end)
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "rvgx_hub_GUI"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 2147483647

	local ok = pcall(function() screenGui.Parent = parent end)
	if not ok or not screenGui.Parent then
		local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
		if pg then screenGui.Parent = pg end
	end
	if not screenGui.Parent then
		warn("[rvgx hub] GUI parent bulunamadi.")
		return
	end

	-- Golge katmani
	local shadow = Instance.new("ImageLabel")
	shadow.Name = "Shadow"
	shadow.BackgroundTransparency = 1
	shadow.Image = "rbxassetid://6014261993"
	shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
	shadow.ImageTransparency = 0.45
	shadow.ScaleType = Enum.ScaleType.Slice
	shadow.SliceCenter = Rect.new(49, 49, 450, 450)
	shadow.Size = UDim2.fromOffset(378, 526)
	shadow.Position = UDim2.fromOffset(22, 74)
	shadow.Parent = screenGui

	-- Ana pencere
	local frame = Instance.new("Frame")
	frame.Name = "MainFrame"
	frame.Size = UDim2.fromOffset(338, 486)
	frame.Position = UDim2.fromOffset(42, 94)
	frame.BackgroundColor3 = Color3.fromRGB(13, 12, 20)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Draggable = true
	frame.Parent = screenGui
	addCorner(frame, 16)
	addStroke(frame, Color3.new(1, 1, 1), 1.4, 0.15, ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(155, 85, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(75, 45, 160)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(65, 210, 255))
	}))

	frame:GetPropertyChangedSignal("Position"):Connect(function()
		shadow.Position = frame.Position - UDim2.fromOffset(20, 20)
	end)

	-- Ust Bar
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 56)
	header.BackgroundColor3 = Color3.fromRGB(20, 18, 31)
	header.BorderSizePixel = 0
	header.Parent = frame
	addCorner(header, 16)

	local headerFix = Instance.new("Frame")
	headerFix.Size = UDim2.new(1, 0, 0, 16)
	headerFix.Position = UDim2.new(0, 0, 1, -16)
	headerFix.BackgroundColor3 = Color3.fromRGB(20, 18, 31)
	headerFix.BorderSizePixel = 0
	headerFix.Parent = header

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(1, 0, 0, 2)
	accent.Position = UDim2.new(0, 0, 1, -2)
	accent.BorderSizePixel = 0
	accent.Parent = header
	local accGrad = Instance.new("UIGradient")
	accGrad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(155, 85, 255)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(65, 210, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(155, 85, 255))
	})
	accGrad.Parent = accent

	local badge = Instance.new("Frame")
	badge.Size = UDim2.fromOffset(30, 30)
	badge.Position = UDim2.fromOffset(14, 13)
	badge.BackgroundColor3 = Color3.fromRGB(48, 28, 96)
	badge.BorderSizePixel = 0
	badge.Parent = header
	addCorner(badge, 9)
	addStroke(badge, Color3.fromRGB(165, 105, 255), 1, 0.35)

	local badgeTxt = Instance.new("TextLabel")
	badgeTxt.Size = UDim2.fromScale(1, 1)
	badgeTxt.BackgroundTransparency = 1
	badgeTxt.Text = "R"
	badgeTxt.TextColor3 = Color3.fromRGB(240, 230, 255)
	badgeTxt.Font = Enum.Font.GothamBlack
	badgeTxt.TextSize = 15
	badgeTxt.Parent = badge

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -135, 0, 22)
	title.Position = UDim2.fromOffset(52, 10)
	title.BackgroundTransparency = 1
	title.Text = "rvgx hub"
	title.TextColor3 = Color3.fromRGB(248, 247, 255)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamBlack
	title.TextSize = 16
	title.Parent = header

	local verTag = Instance.new("TextLabel")
	verTag.Size = UDim2.fromOffset(42, 18)
	verTag.Position = UDim2.fromOffset(128, 12)
	verTag.BackgroundColor3 = Color3.fromRGB(36, 32, 56)
	verTag.Text = "v1.0"
	verTag.TextColor3 = Color3.fromRGB(175, 150, 255)
	verTag.Font = Enum.Font.GothamBold
	verTag.TextSize = 10
	verTag.Parent = header
	addCorner(verTag, 6)

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -110, 0, 14)
	sub.Position = UDim2.fromOffset(52, 32)
	sub.BackgroundTransparency = 1
	sub.Text = "RightShift: Toggle  •  Drag Header"
	sub.TextColor3 = Color3.fromRGB(132, 128, 165)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.Font = Enum.Font.Gotham
	sub.TextSize = 10
	sub.Parent = header

	local hideBtn = Instance.new("TextButton")
	hideBtn.Size = UDim2.fromOffset(30, 30)
	hideBtn.Position = UDim2.new(1, -44, 0, 13)
	hideBtn.BackgroundColor3 = Color3.fromRGB(34, 31, 50)
	hideBtn.Text = "-"
	hideBtn.TextColor3 = Color3.fromRGB(235, 233, 255)
	hideBtn.Font = Enum.Font.GothamBold
	hideBtn.TextSize = 17
	hideBtn.BorderSizePixel = 0
	hideBtn.Parent = header
	addCorner(hideBtn, 9)
	addStroke(hideBtn, Color3.fromRGB(255, 255, 255), 1, 0.86)

	-- Sekme Bar
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, -20, 0, 34)
	tabBar.Position = UDim2.fromOffset(10, 65)
	tabBar.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
	tabBar.BorderSizePixel = 0
	tabBar.Parent = frame
	addCorner(tabBar, 10)
	addStroke(tabBar, Color3.fromRGB(255, 255, 255), 1, 0.92)

	local tabLayout = Instance.new("UIListLayout")
	tabLayout.FillDirection = Enum.FillDirection.Horizontal
	tabLayout.Padding = UDim.new(0, 4)
	tabLayout.Parent = tabBar

	local tabPad = Instance.new("UIPadding")
	tabPad.PaddingLeft = UDim.new(0, 4)
	tabPad.PaddingRight = UDim.new(0, 4)
	tabPad.PaddingTop = UDim.new(0, 4)
	tabPad.PaddingBottom = UDim.new(0, 4)
	tabPad.Parent = tabBar

	local pages = {}
	local tabButtons = {}

	local function createPage(name)
		local p = Instance.new("ScrollingFrame")
		p.Name = name
		p.Size = UDim2.new(1, -20, 1, -142)
		p.Position = UDim2.fromOffset(10, 106)
		p.BackgroundTransparency = 1
		p.BorderSizePixel = 0
		p.ScrollBarThickness = 3
		p.ScrollBarImageColor3 = Color3.fromRGB(145, 90, 255)
		p.CanvasSize = UDim2.new(0, 0, 0, 0)
		p.AutomaticCanvasSize = Enum.AutomaticSize.Y
		p.Visible = false
		p.Parent = frame

		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 8)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = p

		local pad = Instance.new("UIPadding")
		pad.PaddingBottom = UDim.new(0, 8)
		pad.Parent = p

		pages[name] = p
		return p
	end

	local function switchTab(name)
		for k, p in pairs(pages) do
			p.Visible = (k == name)
		end
		for k, b in pairs(tabButtons) do
			local active = (k == name)
			b.BackgroundColor3 = active and Color3.fromRGB(98, 48, 215) or Color3.fromRGB(26, 24, 39)
			b.TextColor3 = active and Color3.new(1, 1, 1) or Color3.fromRGB(165, 160, 195)
		end
	end

	for _, tName in ipairs({"Main", "Visuals", "Config"}) do
		local tb = Instance.new("TextButton")
		tb.Size = UDim2.new(1/3, -3, 1, 0)
		tb.BackgroundColor3 = Color3.fromRGB(26, 24, 39)
		tb.Text = tName
		tb.Font = Enum.Font.GothamBold
		tb.TextSize = 11
		tb.BorderSizePixel = 0
		tb.Parent = tabBar
		addCorner(tb, 7)
		tabButtons[tName] = tb
		createPage(tName)
		tb.MouseButton1Click:Connect(function() switchTab(tName) end)
	end

	local orders = { Main = 0, Visuals = 0, Config = 0 }
	local function nextOrder(pageName)
		orders[pageName] += 1
		return orders[pageName]
	end

	local function addSection(pageName, text)
		local p = pages[pageName]
		local lbl = Instance.new("TextLabel")
		lbl.LayoutOrder = nextOrder(pageName)
		lbl.Size = UDim2.new(1, -2, 0, 18)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.upper(text)
		lbl.TextColor3 = Color3.fromRGB(150, 138, 200)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10
		lbl.Parent = p
	end

	local function addSwitch(pageName, label, desc, key, cb)
		local p = pages[pageName]
		local row = Instance.new("TextButton")
		row.LayoutOrder = nextOrder(pageName)
		row.Size = UDim2.new(1, -2, 0, 48)
		row.BackgroundColor3 = Color3.fromRGB(22, 20, 34)
		row.BorderSizePixel = 0
		row.Text = ""
		row.AutoButtonColor = false
		row.Parent = p
		addCorner(row, 11)
		local stroke = addStroke(row, Color3.fromRGB(255, 255, 255), 1, 0.92)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -78, 0, 20)
		lbl.Position = UDim2.fromOffset(14, 7)
		lbl.BackgroundTransparency = 1
		lbl.Text = label
		lbl.TextColor3 = Color3.fromRGB(242, 240, 255)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 12
		lbl.Parent = row

		local subLbl = Instance.new("TextLabel")
		subLbl.Size = UDim2.new(1, -78, 0, 15)
		subLbl.Position = UDim2.fromOffset(14, 27)
		subLbl.BackgroundTransparency = 1
		subLbl.Text = desc
		subLbl.TextColor3 = Color3.fromRGB(122, 118, 154)
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.Font = Enum.Font.Gotham
		subLbl.TextSize = 10
		subLbl.Parent = row

		local track = Instance.new("Frame")
		track.Size = UDim2.fromOffset(46, 24)
		track.Position = UDim2.new(1, -58, 0.5, -12)
		track.BorderSizePixel = 0
		track.Parent = row
		addCorner(track, 99)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(18, 18)
		knob.Position = UDim2.fromOffset(3, 3)
		knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		knob.BorderSizePixel = 0
		knob.Parent = track
		addCorner(knob, 99)

		local function refresh(instant)
			local on = Config[key]
			local targetPos = on and UDim2.fromOffset(25, 3) or UDim2.fromOffset(3, 3)
			local targetTrack = on and Color3.fromRGB(132, 68, 255) or Color3.fromRGB(45, 42, 65)
			stroke.Color = on and Color3.fromRGB(155, 95, 255) or Color3.fromRGB(255, 255, 255)
			stroke.Transparency = on and 0.35 or 0.92
			row.BackgroundColor3 = on and Color3.fromRGB(30, 24, 50) or Color3.fromRGB(22, 20, 34)

			if instant then
				knob.Position = targetPos
				track.BackgroundColor3 = targetTrack
			else
				TweenService:Create(knob, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = targetPos}):Play()
				TweenService:Create(track, TweenInfo.new(0.15), {BackgroundColor3 = targetTrack}):Play()
			end
		end

		row.MouseEnter:Connect(function()
			if not Config[key] then
				TweenService:Create(row, TweenInfo.new(0.12), {BackgroundColor3 = Color3.fromRGB(28, 25, 42)}):Play()
			end
		end)
		row.MouseLeave:Connect(function()
			refresh(false)
		end)

		row.MouseButton1Click:Connect(function()
			Config[key] = not Config[key]
			refresh(false)
			if cb then cb(Config[key]) end
		end)
		refresh(true)
	end

	local function addAction(pageName, label, accentBtn, cb)
		local p = pages[pageName]
		local btn = Instance.new("TextButton")
		btn.LayoutOrder = nextOrder(pageName)
		btn.Size = UDim2.new(1, -2, 0, 38)
		btn.BorderSizePixel = 0
		btn.BackgroundColor3 = accentBtn and Color3.fromRGB(78, 42, 165) or Color3.fromRGB(31, 29, 46)
		btn.TextColor3 = Color3.fromRGB(246, 244, 255)
		btn.Text = label
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Parent = p
		addCorner(btn, 10)
		addStroke(btn, accentBtn and Color3.fromRGB(165, 105, 255) or Color3.fromRGB(255, 255, 255), 1, accentBtn and 0.45 or 0.88)
		btn.MouseButton1Click:Connect(function() safeCall(cb) end)
	end

	local function addStepper(pageName, label, key, step, minVal, maxVal)
		local p = pages[pageName]
		local box = Instance.new("Frame")
		box.LayoutOrder = nextOrder(pageName)
		box.Size = UDim2.new(1, -2, 0, 46)
		box.BackgroundColor3 = Color3.fromRGB(22, 20, 34)
		box.BorderSizePixel = 0
		box.Parent = p
		addCorner(box, 11)
		addStroke(box, Color3.fromRGB(255, 255, 255), 1, 0.92)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -135, 1, 0)
		lbl.Position = UDim2.fromOffset(14, 0)
		lbl.BackgroundTransparency = 1
		lbl.Text = label
		lbl.TextColor3 = Color3.fromRGB(238, 236, 252)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12
		lbl.Parent = box

		local valLbl = Instance.new("TextLabel")
		valLbl.Size = UDim2.fromOffset(48, 26)
		valLbl.Position = UDim2.new(1, -116, 0.5, -13)
		valLbl.BackgroundColor3 = Color3.fromRGB(32, 30, 48)
		valLbl.TextColor3 = Color3.fromRGB(185, 160, 255)
		valLbl.Font = Enum.Font.GothamBold
		valLbl.TextSize = 11
		valLbl.Parent = box
		addCorner(valLbl, 7)

		local function makeStepBtn(txt, xOff, delta)
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(28, 26)
			b.Position = UDim2.new(1, xOff, 0.5, -13)
			b.BackgroundColor3 = Color3.fromRGB(45, 40, 68)
			b.Text = txt
			b.TextColor3 = Color3.new(1, 1, 1)
			b.Font = Enum.Font.GothamBold
			b.TextSize = 14
			b.BorderSizePixel = 0
			b.Parent = box
			addCorner(b, 7)
			b.MouseButton1Click:Connect(function()
				Config[key] = math.clamp(Config[key] + delta, minVal, maxVal)
				valLbl.Text = tostring(Config[key])
				safeCall(applyAllWeaponMods, true)
			end)
		end

		valLbl.Text = tostring(Config[key])
		makeStepBtn("-", -64, -step)
		makeStepBtn("+", -34, step)
	end

	-- MAIN TAB
	addSection("Weapons")
	addSwitch("Main", "No Recoil", "Zero kick & camera recoil", "NoRecoil", function() safeCall(applyAllWeaponMods, true) end)
	addSwitch("Main", "No Spread", "Tighten shot dispersion", "NoSpread", function() safeCall(applyAllWeaponMods, true) end)
	addSwitch("Main", "Max Range", "Tracer-safe range boost", "MaxRange", function() safeCall(applyAllWeaponMods, true) end)
	addSwitch("Main", "Rapid Fire", "Balanced fire-rate boost", "RapidFire", function() safeCall(applyAllWeaponMods, true) end)
	addSwitch("Main", "Infinite Ammo", "Config & attribute ammo", "InfiniteAmmo", function() safeCall(applyAllWeaponMods, true) end)

	addSection("Actions")
	addAction("Main", "Rescan Tool & Configs", false, function()
		syncCharacter()
		discoverRemotes()
		discoverConfigModules()
		state.lastConfigSig = ""
		notify("Tarama yenilendi")
	end)
	addAction("Main", "Test Fire (Manual)", true, tryManualFire)

	-- VISUALS TAB
	addSection("ESP")
	addSwitch("Visuals", "Player ESP", "AlwaysOnTop highlight outline", "ESP", function() safeCall(updateESP) end)

	addSection("ESP Color")
	local paletteRow = Instance.new("Frame")
	paletteRow.LayoutOrder = nextOrder("Visuals")
	paletteRow.Size = UDim2.new(1, -2, 0, 42)
	paletteRow.BackgroundColor3 = Color3.fromRGB(22, 20, 34)
	paletteRow.BorderSizePixel = 0
	paletteRow.Parent = pages.Visuals
	addCorner(paletteRow, 11)
	addStroke(paletteRow, Color3.fromRGB(255, 255, 255), 1, 0.92)

	local swatches = {
		Color3.fromRGB(145, 90, 255),
		Color3.fromRGB(65, 210, 255),
		Color3.fromRGB(0, 255, 145),
		Color3.fromRGB(255, 75, 115),
		Color3.fromRGB(255, 200, 65)
	}
	for i, col in ipairs(swatches) do
		local sb = Instance.new("TextButton")
		sb.Size = UDim2.fromOffset(48, 26)
		sb.Position = UDim2.fromOffset(12 + (i - 1) * 60, 8)
		sb.BackgroundColor3 = col
		sb.Text = ""
		sb.BorderSizePixel = 0
		sb.Parent = paletteRow
		addCorner(sb, 7)
		sb.MouseButton1Click:Connect(function()
			Config.ESPColor = col
			safeCall(updateESP)
			notify("ESP rengi guncellendi")
		end)
	end

	-- CONFIG TAB
	addSection("Tuning")
	addStepper("Config", "FireRate Multiplier", "FireRateMultiplier", 1, 1, 5)
	addStepper("Config", "Ammo Value", "AmmoValue", 250, 99, 9999)
	addSwitch("Config", "Debug Log", "Print diagnostics to F9", "Debug")

	addSection("Reset")
	addAction("Config", "Disable All Mods", true, function()
		Config.ESP = false
		Config.NoRecoil = false
		Config.NoSpread = false
		Config.MaxRange = false
		Config.RapidFire = false
		Config.InfiniteAmmo = false
		safeCall(clearESP)
		safeCall(applyAllWeaponMods, true)
		mountGui()
		screenGui:Destroy()
	end)

	-- Alt Durum Bari
	local footer = Instance.new("Frame")
	footer.Size = UDim2.new(1, -20, 0, 26)
	footer.Position = UDim2.new(0, 10, 1, -34)
	footer.BackgroundColor3 = Color3.fromRGB(19, 17, 29)
	footer.BorderSizePixel = 0
	footer.Parent = frame
	addCorner(footer, 8)

	local statusLbl = Instance.new("TextLabel")
	statusLbl.Size = UDim2.new(1, -12, 1, 0)
	statusLbl.Position = UDim2.fromOffset(6, 0)
	statusLbl.BackgroundTransparency = 1
	statusLbl.Text = "Ready"
	statusLbl.TextColor3 = Color3.fromRGB(145, 140, 178)
	statusLbl.TextXAlignment = Enum.TextXAlignment.Left
	statusLbl.Font = Enum.Font.Gotham
	statusLbl.TextSize = 10
	statusLbl.Parent = footer

	-- Toast
	local toast = Instance.new("TextLabel")
	toast.Size = UDim2.fromOffset(220, 30)
	toast.Position = UDim2.new(0.5, -110, 0, -40)
	toast.BackgroundColor3 = Color3.fromRGB(30, 22, 54)
	toast.TextColor3 = Color3.fromRGB(245, 240, 255)
	toast.Font = Enum.Font.GothamBold
	toast.TextSize = 11
	toast.Parent = screenGui
	addCorner(toast, 9)
	addStroke(toast, Color3.fromRGB(155, 95, 255), 1, 0.35)

	state.toastFn = function(msg)
		toast.Text = msg
		TweenService:Create(toast, TweenInfo.new(0.18), {Position = UDim2.new(0.5, -110, 0, 22)}):Play()
		task.delay(1.6, function()
			if toast and toast.Parent then
				TweenService:Create(toast, TweenInfo.new(0.2), {Position = UDim2.new(0.5, -110, 0, -40)}):Play()
			end
		end)
	end

	state.statusUpdater = function()
		local activeCount = 0
		for _, k in ipairs({"ESP", "NoRecoil", "NoSpread", "MaxRange", "RapidFire", "InfiniteAmmo"}) do
			if Config[k] then activeCount += 1 end
		end
		local toolName = state.currentTool and state.currentTool.Name or "None"
		statusLbl.Text = string.format("Tool: %s  •  Mods: %d  •  Mods: %d", toolName, #state.cachedModules, activeCount)
	end

	switchTab("Main")

	local minimized = false
	hideBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		tabBar.Visible = not minimized
		footer.Visible = not minimized
		headerFix.Visible = not minimized
		if minimized then
			for _, p in pairs(pages) do p.Visible = false end
			frame.Size = UDim2.fromOffset(338, 56)
			hideBtn.Text = "+"
		else
			switchTab("Main")
			frame.Size = UDim2.fromOffset(338, 486)
			hideBtn.Text = "-"
		end
	end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.RightShift then
			local nextVis = not frame.Visible
			frame.Visible = nextVis
			shadow.Visible = nextVis
		end
	end)

	print("[rvgx hub] Loaded -> " .. tostring(screenGui.Parent:GetFullName()))
end

task.spawn(mountGui)

local lastStatus = 0
RunService.Heartbeat:Connect(function()
	if not state.character or not state.humanoid or state.humanoid.Health <= 0 then
		syncCharacter()
	end

	safeCall(applyAllWeaponMods, false)
	safeCall(applyAmmoMod)
	safeCall(updateESP)

	local now = os.clock()
	if now - lastStatus >= 0.4 and state.statusUpdater then
		lastStatus = now
		safeCall(state.statusUpdater)
	end
end)
