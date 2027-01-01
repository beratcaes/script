local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
if not player then
	repeat task.wait() until Players.LocalPlayer
	player = Players.LocalPlayer
end

-- ================= CONFIG (HEPSI KAPALI BASLAR) =================
local Config = {
	ESP = false,
	ESPColor = Color3.fromRGB(0, 255, 127),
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
		print("[SCP-Full] " .. tostring(msg))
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
					h.Name = "Simple_ESP"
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

local function mountGui()
	local parent = nil
	pcall(function() if gethui then parent = gethui() end end)
	if not parent then
		pcall(function() parent = game:GetService("CoreGui") end)
	end

	local screenGui = Instance.new("ScreenGui")
	screenGui.Name = "Simple_ESP_GUI"
	screenGui.ResetOnSpawn = false
	screenGui.IgnoreGuiInset = true
	screenGui.DisplayOrder = 2147483647

	local ok = pcall(function() screenGui.Parent = parent end)
	if not ok or not screenGui.Parent then
		local pg = player:FindFirstChildOfClass("PlayerGui") or player:WaitForChild("PlayerGui", 5)
		if pg then screenGui.Parent = pg end
	end
	if not screenGui.Parent then
		warn("[SCP-Full] GUI parent bulunamadi.")
		return
	end

	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(244, 380)
	frame.Position = UDim2.fromOffset(30, 100)
	frame.BackgroundColor3 = Color3.fromRGB(18, 17, 26)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Draggable = true
	frame.Parent = screenGui

	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 10)
	corner.Parent = frame

	local title = Instance.new("TextLabel")
	title.Size = UDim2.new(1, -40, 0, 32)
	title.Position = UDim2.fromOffset(10, 0)
	title.BackgroundTransparency = 1
	title.Text = "SCP Panel [RShift]"
	title.TextColor3 = Color3.fromRGB(240, 240, 255)
	title.TextXAlignment = Enum.TextXAlignment.Left
	title.Font = Enum.Font.GothamBold
	title.TextSize = 13
	title.Parent = frame

	local hideBtn = Instance.new("TextButton")
	hideBtn.Size = UDim2.fromOffset(26, 24)
	hideBtn.Position = UDim2.new(1, -32, 0, 4)
	hideBtn.BackgroundColor3 = Color3.fromRGB(45, 42, 65)
	hideBtn.Text = "-"
	hideBtn.TextColor3 = Color3.new(1, 1, 1)
	hideBtn.Font = Enum.Font.GothamBold
	hideBtn.TextSize = 16
	hideBtn.Parent = frame

	local holder = Instance.new("Frame")
	holder.Size = UDim2.new(1, -20, 1, -42)
	holder.Position = UDim2.fromOffset(10, 38)
	holder.BackgroundTransparency = 1
	holder.Parent = frame

	local layout = Instance.new("UIListLayout")
	layout.Padding = UDim.new(0, 6)
	layout.Parent = holder

	local function makeToggle(label, key, cb)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 32)
		btn.BorderSizePixel = 0
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 12
		btn.Parent = holder

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = btn

		local function refresh()
			local on = Config[key]
			btn.Text = label .. ": " .. (on and "ON" or "OFF")
			btn.BackgroundColor3 = on and Color3.fromRGB(115, 58, 235) or Color3.fromRGB(34, 32, 48)
			btn.TextColor3 = on and Color3.new(1, 1, 1) or Color3.fromRGB(190, 188, 210)
		end

		btn.MouseButton1Click:Connect(function()
			Config[key] = not Config[key]
			refresh()
			if cb then cb(Config[key]) end
		end)
		refresh()
	end

	local function makeAction(label, cb)
		local btn = Instance.new("TextButton")
		btn.Size = UDim2.new(1, 0, 0, 30)
		btn.BorderSizePixel = 0
		btn.BackgroundColor3 = Color3.fromRGB(48, 42, 74)
		btn.TextColor3 = Color3.new(1, 1, 1)
		btn.Text = label
		btn.Font = Enum.Font.GothamMedium
		btn.TextSize = 12
		btn.Parent = holder

		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 6)
		c.Parent = btn

		btn.MouseButton1Click:Connect(function()
			safeCall(cb)
		end)
	end

	makeToggle("ESP", "ESP", function() safeCall(updateESP) end)
	makeToggle("No Recoil", "NoRecoil", function() safeCall(applyAllWeaponMods, true) end)
	makeToggle("No Spread", "NoSpread", function() safeCall(applyAllWeaponMods, true) end)
	makeToggle("Max Range", "MaxRange", function() safeCall(applyAllWeaponMods, true) end)
	makeToggle("Rapid Fire", "RapidFire", function() safeCall(applyAllWeaponMods, true) end)
	makeToggle("Infinite Ammo", "InfiniteAmmo", function() safeCall(applyAllWeaponMods, true) end)
	makeToggle("Debug Log", "Debug")
	makeAction("Rescan Tool / Configs", function()
		syncCharacter()
		discoverRemotes()
		discoverConfigModules()
		state.lastConfigSig = ""
	end)
	makeAction("Test Fire (Manual)", tryManualFire)

	local minimized = false
	hideBtn.MouseButton1Click:Connect(function()
		minimized = not minimized
		holder.Visible = not minimized
		frame.Size = minimized and UDim2.fromOffset(244, 32) or UDim2.fromOffset(244, 380)
		hideBtn.Text = minimized and "+" or "-"
	end)

	UserInputService.InputBegan:Connect(function(input, gp)
		if not gp and input.KeyCode == Enum.KeyCode.RightShift then
			frame.Visible = not frame.Visible
		end
	end)

	print("[SCP-Full] Loaded -> " .. tostring(screenGui.Parent:GetFullName()))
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
