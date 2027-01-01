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
	ESPColor = Color3.fromRGB(138, 79, 255),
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
	lastConfigSig = ""
}

local function getConfigSig()
	return table.concat({
		tostring(Config.NoRecoil),
		tostring(Config.NoSpread),
		tostring(Config.MaxRange),
		tostring(Config.RapidFire),
		tostring(Config.InfiniteAmmo),
		tostring(Config.FireRateMultiplier)
	}, "|")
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
		log("Test Fire: no tool equipped")
		return
	end

	for _, remote in ipairs(state.remotes) do
		if remote and remote.Parent and remote:IsA("RemoteEvent") then
			local name = remote.Name:lower()
			if name:match("fire") or name:match("shoot") or name:match("attack") or name:match("trigger") then
				local ok = pcall(function() remote:FireServer() end)
				log("Fired remote: " .. remote:GetFullName() .. " ok=" .. tostring(ok))
				return
			end
		end
	end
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
					h.FillTransparency = 0.65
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

local function addStroke(parent, color, thickness, transparency)
	local s = Instance.new("UIStroke")
	s.Color = color
	s.Thickness = thickness or 1
	s.Transparency = transparency or 0
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = parent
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

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(286, 444)
	frame.Position = UDim2.fromOffset(32, 92)
	frame.BackgroundColor3 = Color3.fromRGB(15, 14, 22)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Draggable = true
	frame.Parent = screenGui
	addCorner(frame, 14)
	addStroke(frame, Color3.fromRGB(115, 58, 235), 1.2, 0.35)

	-- Ust Bar
	local header = Instance.new("Frame")
	header.Size = UDim2.new(1, 0, 0, 48)
	header.BackgroundColor3 = Color3.fromRGB(22, 20, 33)
	header.BorderSizePixel = 0
	header.Parent = frame
	addCorner(header, 14)

	local headerFix = Instance.new("Frame")
	headerFix.Size = UDim2.new(1, 0, 0, 14)
	headerFix.Position = UDim2.new(0, 0, 1, -14)
	headerFix.BackgroundColor3 = Color3.fromRGB(22, 20, 33)
	headerFix.BorderSizePixel = 0
	headerFix.Parent = header

	local accentLine = Instance.new("Frame")
	accentLine.Size = UDim2.new(1, 0, 0, 2)
	accentLine.Position = UDim2.new(0, 0, 1, -2)
	accentLine.BorderSizePixel = 0
	accentLine.Parent = header
	local grad = Instance.new("UIGradient")
	grad.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.fromRGB(80, 40, 180)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(165, 95, 255)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(60, 180, 255))
	})
	grad.Parent = accentLine

	local dot = Instance.new("Frame")
	dot.Size = UDim2.fromOffset(8, 8)
	dot.Position = UDim2.fromOffset(14, 20)
	dot.BackgroundColor3 = Color3.fromRGB(145, 90, 255)
	dot.BorderSizePixel = 0
	dot.Parent = header
	addCorner(dot, 99)

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -86, 0, 20)
	title.Position = UDim2.fromOffset(30, 8)
	title.BackgroundTransparency = 1
	title.Text = "rvgx hub"
	title.TextColor3 = Color3.fromRGB(244, 243, 255)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamBold
	title.TextSize = 14
	title.Parent = header

	local sub = Instance.new("TextLabel")
	sub.Size = UDim2.new(1, -86, 0, 14)
	sub.Position = UDim2.fromOffset(30, 27)
	sub.BackgroundTransparency = 1
	sub.Text = "RightShift: Toggle"
	sub.TextColor3 = Color3.fromRGB(145, 140, 175)
	sub.TextXAlignment = Enum.TextXAlignment.Left
	sub.Font = Enum.Font.Gotham
	sub.TextSize = 10
	sub.Parent = header

	local hideBtn = Instance.new("TextButton")
	hideBtn.Size = UDim2.fromOffset(28, 28)
	hideBtn.Position = UDim2.new(1, -40, 0, 10)
	hideBtn.BackgroundColor3 = Color3.fromRGB(36, 33, 52)
	hideBtn.Text = "-"
	hideBtn.TextColor3 = Color3.fromRGB(230, 228, 245)
	hideBtn.Font = Enum.Font.GothamBold
	hideBtn.TextSize = 16
	hideBtn.BorderSizePixel = 0
	hideBtn.Parent = header
	addCorner(hideBtn, 8)
	addStroke(hideBtn, Color3.fromRGB(255, 255, 255), 1, 0.88)

	-- Kaydirilabilir Icerik
	local scroll = Instance.new("ScrollingFrame")
	scroll.Size = UDim2.new(1, -16, 1, -60)
	scroll.Position = UDim2.fromOffset(8, 54)
	scroll.BackgroundTransparency = 1
	scroll.BorderSizePixel = 0
	scroll.ScrollBarThickness = 3
	scroll.ScrollBarImageColor3 = Color3.fromRGB(130, 76, 245)
	scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
	scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
	scroll.Parent = frame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 7)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = scroll

	local pad = Instance.new("UIPadding")
	pad.PaddingBottom = UDim.new(0, 8)
	pad.Parent = scroll

	local order = 0
	local function nextOrder()
		order += 1
		return order
	end

	local function makeSection(text)
		local lbl = Instance.new("TextLabel")
		lbl.LayoutOrder = nextOrder()
		lbl.Size = UDim2.new(1, -4, 0, 18)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.upper(text)
		lbl.TextColor3 = Color3.fromRGB(142, 134, 185)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10
		lbl.Parent = scroll
	end

	local function makeSwitch(label, desc, key, cb)
		local row = Instance.new("TextButton")
		row.LayoutOrder = nextOrder()
		row.Size = UDim2.new(1, -4, 0, 42)
		row.BackgroundColor3 = Color3.fromRGB(24, 22, 36)
		row.BorderSizePixel = 0
		row.Text = ""
		row.AutoButtonColor = false
		row.Parent = scroll
		addCorner(row, 10)
		local rowStroke = addStroke(row, Color3.fromRGB(255, 255, 255), 1, 0.92)

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, -72, 0, 18)
		lbl.Position = UDim2.fromOffset(12, 5)
		lbl.BackgroundTransparency = 1
		lbl.Text = label
		lbl.TextColor3 = Color3.fromRGB(238, 236, 252)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamMedium
		lbl.TextSize = 12
		lbl.Parent = row

		local subLbl = Instance.new("TextLabel")
		subLbl.Size = UDim2.new(1, -72, 0, 14)
		subLbl.Position = UDim2.fromOffset(12, 23)
		subLbl.BackgroundTransparency = 1
		subLbl.Text = desc
		subLbl.TextColor3 = Color3.fromRGB(122, 118, 152)
		subLbl.TextXAlignment = Enum.TextXAlignment.Left
		subLbl.Font = Enum.Font.Gotham
		subLbl.TextSize = 10
		subLbl.Parent = row

		local track = Instance.new("Frame")
		track.Size = UDim2.fromOffset(42, 22)
		track.Position = UDim2.new(1, -54, 0.5, -11)
		track.BorderSizePixel = 0
		track.Parent = row
		addCorner(track, 99)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(16, 16)
		knob.Position = UDim2.fromOffset(3, 3)
		knob.BackgroundColor3 = Color3.fromRGB(250, 250, 255)
		knob.BorderSizePixel = 0
		knob.Parent = track
		addCorner(knob, 99)

		local function refresh(instant)
			local on = Config[key]
			local targetPos = on and UDim2.fromOffset(23, 3) or UDim2.fromOffset(3, 3)
			local targetTrack = on and Color3.fromRGB(124, 62, 245) or Color3.fromRGB(48, 45, 68)
			rowStroke.Transparency = on and 0.45 or 0.92
			row.BackgroundColor3 = on and Color3.fromRGB(30, 25, 48) or Color3.fromRGB(24, 22, 36)

			if instant then
				knob.Position = targetPos
				track.BackgroundColor3 = targetTrack
			else
				TweenService:Create(knob, TweenInfo.new(0.14, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {Position = targetPos}):Play()
				TweenService:Create(track, TweenInfo.new(0.14), {BackgroundColor3 = targetTrack}):Play()
			end
		end

		row.MouseButton1Click:Connect(function()
			Config[key] = not Config[key]
			refresh(false)
			if cb then cb(Config[key]) end
		end)
		refresh(true)
	end

	local function makeAction(label, accent, cb)
		local btn = Instance.new("TextButton")
		btn.LayoutOrder = nextOrder()
		btn.Size = UDim2.new(1, -4, 0, 34)
		btn.BorderSizePixel = 0
		btn.BackgroundColor3 = accent and Color3.fromRGB(58, 38, 108) or Color3.fromRGB(32, 30, 48)
		btn.TextColor3 = Color3.fromRGB(242, 240, 255)
		btn.Text = label
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.Parent = scroll
		addCorner(btn, 9)
		addStroke(btn, accent and Color3.fromRGB(145, 95, 255) or Color3.fromRGB(255, 255, 255), 1, accent and 0.55 or 0.88)

		btn.MouseButton1Click:Connect(function()
			safeCall(cb)
		end)
	end

	makeSection("Visuals")
	makeSwitch("ESP", "Highlight players through walls", "ESP", function() safeCall(updateESP) end)

	makeSection("Weapons")
	makeSwitch("No Recoil", "Zero camera & weapon kick", "NoRecoil", function() safeCall(applyAllWeaponMods, true) end)
	makeSwitch("No Spread", "Tighten shot dispersion", "NoSpread", function() safeCall(applyAllWeaponMods, true) end)
	makeSwitch("Max Range", "Capped range for tracers", "MaxRange", function() safeCall(applyAllWeaponMods, true) end)
	makeSwitch("Rapid Fire", "Safe fire-rate boost", "RapidFire", function() safeCall(applyAllWeaponMods, true) end)
	makeSwitch("Infinite Ammo", "Config & attribute ammo", "InfiniteAmmo", function() safeCall(applyAllWeaponMods, true) end)

	makeSection("Tools")
	makeSwitch("Debug Log", "Print status to F9 console", "Debug")
	makeAction("Rescan Tool / Configs", false, function()
		syncCharacter()
		discoverRemotes()
		discoverConfigModules()
		state.lastConfigSig = ""
	end)
	makeAction("Test Fire (Manual)", true, tryManualFire)

	local minimized = false
	hideBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		scroll.Visible = not minimized
		headerFix.Visible = not minimized
		frame.Size = minimized and UDim2.fromOffset(286, 48) or UDim2.fromOffset(286, 444)
		hideBtn.Text = minimized and "+" or "-"
	end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.RightShift then
			frame.Visible = not frame.Visible
		end
	end)

	print("[rvgx hub] Loaded -> " .. tostring(screenGui.Parent:GetFullName()))
end

task.spawn(mountGui)

RunService.Heartbeat:Connect(function()
	if not state.character or not state.humanoid or state.humanoid.Health <= 0 then
		syncCharacter()
	end

	safeCall(applyAllWeaponMods, false)
	safeCall(applyAmmoMod)
	safeCall(updateESP)
end)
