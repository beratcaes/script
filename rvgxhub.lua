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

	local shadow = Instance.new("ImageLabel")
	shadow.Name = "Shadow"
	shadow.BackgroundTransparency = 1
	shadow.Image = "rbxassetid://6014261993"
	shadow.ImageColor3 = Color3.fromRGB(0, 0, 0)
	shadow.ImageTransparency = 0.45
	shadow.ScaleType = Enum.ScaleType.Slice
	shadow.SliceCenter = Rect.new(49, 49, 450, 450)
	shadow.Size = UDim2.fromOffset(378, 536)
	shadow.Position = UDim2.fromOffset(22, 74)
	shadow.ZIndex = 1
	shadow.Parent = screenGui

	local frame = Instance.new("Frame")
	frame.Name = "MainFrame"
	frame.Size = UDim2.fromOffset(338, 496)
	frame.Position = UDim2.fromOffset(42, 94)
	frame.BackgroundColor3 = Color3.fromRGB(13, 12, 20)
	frame.BorderSizePixel = 0
	frame.Active = true
	frame.Draggable = true
	frame.ZIndex = 2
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
	header.ZIndex = 3
	header.Parent = frame
	addCorner(header, 16)

	local headerFix = Instance.new("Frame")
	headerFix.Size = UDim2.new(1, 0, 0, 16)
	headerFix.Position = UDim2.new(0, 0, 1, -16)
	headerFix.BackgroundColor3 = Color3.fromRGB(20, 18, 31)
	headerFix.BorderSizePixel = 0
	headerFix.ZIndex = 3
	headerFix.Parent = header

	local accent = Instance.new("Frame")
	accent.Size = UDim2.new(1, 0, 0, 2)
	accent.Position = UDim2.new(0, 0, 1, -2)
	accent.BorderSizePixel = 0
	accent.ZIndex = 4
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
	badge.ZIndex = 4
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
	badgeTxt.ZIndex = 5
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
	title.ZIndex = 4
	title.Parent = header

	local verTag = Instance.new("TextLabel")
	verTag.Size = UDim2.fromOffset(42, 18)
	verTag.Position = UDim2.fromOffset(128, 12)
	verTag.BackgroundColor3 = Color3.fromRGB(36, 32, 56)
	verTag.Text = "v1.0"
	verTag.TextColor3 = Color3.fromRGB(175, 150, 255)
	verTag.Font = Enum.Font.GothamBold
	verTag.TextSize = 10
	verTag.ZIndex = 4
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
	sub.ZIndex = 4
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
	hideBtn.ZIndex = 5
	hideBtn.Parent = header
	addCorner(hideBtn, 9)
	addStroke(hideBtn, Color3.fromRGB(255, 255, 255), 1, 0.86)

	-- Sekme Bar
	local tabBar = Instance.new("Frame")
	tabBar.Size = UDim2.new(1, -20, 0, 34)
	tabBar.Position = UDim2.fromOffset(10, 65)
	tabBar.BackgroundColor3 = Color3.fromRGB(20, 18, 30)
	tabBar.BorderSizePixel = 0
	tabBar.ZIndex = 3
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
	local switchRefreshers = {}
	local stepperRefreshers = {}

	local function createPage(name)
		local p = Instance.new("ScrollingFrame")
		p.Name = name
		p.Size = UDim2.fromOffset(318, 348)
		p.Position = UDim2.fromOffset(10, 108)
		p.BackgroundTransparency = 1
		p.BorderSizePixel = 0
		p.ScrollBarThickness = 4
		p.ScrollBarImageColor3 = Color3.fromRGB(145, 90, 255)
		p.CanvasSize = UDim2.fromOffset(0, 620)
		p.ScrollingDirection = Enum.ScrollingDirection.Y
		p.ClipsDescendants = true
		p.ZIndex = 4
		p.Visible = false
		p.Parent = frame

		local l = Instance.new("UIListLayout")
		l.Padding = UDim.new(0, 8)
		l.SortOrder = Enum.SortOrder.LayoutOrder
		l.Parent = p

		local pad = Instance.new("UIPadding")
		pad.PaddingTop = UDim.new(0, 2)
		pad.PaddingBottom = UDim.new(0, 14)
		pad.Parent = p

		l:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(function()
			p.CanvasSize = UDim2.fromOffset(0, math.max(l.AbsoluteContentSize.Y + 20, 348))
		end)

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
		tb.ZIndex = 5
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
		lbl.Size = UDim2.fromOffset(308, 18)
		lbl.BackgroundTransparency = 1
		lbl.Text = string.upper(text)
		lbl.TextColor3 = Color3.fromRGB(150, 138, 200)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Font = Enum.Font.GothamBold
		lbl.TextSize = 10
		lbl.ZIndex = 5
		lbl.Parent = p
	end

	local function addSwitch(pageName, label, desc, key, cb)
		local p = pages[pageName]
		local row = Instance.new("TextButton")
		row.LayoutOrder = nextOrder(pageName)
		row.Size = UDim2.fromOffset(308, 48)
		row.BackgroundColor3 = Color3.fromRGB(22, 20, 34)
		row.BorderSizePixel = 0
		row.Text = ""
		row.AutoButtonColor = false
		row.ZIndex = 5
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
		lbl.ZIndex = 6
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
		subLbl.ZIndex = 6
		subLbl.Parent = row

		local track = Instance.new("Frame")
		track.Size = UDim2.fromOffset(46, 24)
		track.Position = UDim2.new(1, -58, 0.5, -12)
		track.BorderSizePixel = 0
		track.ZIndex = 6
		track.Parent = row
		addCorner(track, 99)

		local knob = Instance.new("Frame")
		knob.Size = UDim2.fromOffset(18, 18)
		knob.Position = UDim2.fromOffset(3, 3)
		knob.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
		knob.BorderSizePixel = 0
		knob.ZIndex = 7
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

		table.insert(switchRefreshers, refresh)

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
		btn.Size = UDim2.fromOffset(308, 38)
		btn.BorderSizePixel = 0
		btn.BackgroundColor3 = accentBtn and Color3.fromRGB(78, 42, 165) or Color3.fromRGB(31, 29, 46)
		btn.TextColor3 = Color3.fromRGB(246, 244, 255)
		btn.Text = label
		btn.Font = Enum.Font.GothamBold
		btn.TextSize = 12
		btn.ZIndex = 5
		btn.Parent = p
		addCorner(btn, 10)
		addStroke(btn, accentBtn and Color3.fromRGB(165, 105, 255) or Color3.fromRGB(255, 255, 255), 1, accentBtn and 0.45 or 0.88)
		btn.MouseButton1Click:Connect(function() safeCall(cb) end)
	end

	local function addStepper(pageName, label, key, step, minVal, maxVal)
		local p = pages[pageName]
		local box = Instance.new("Frame")
		box.LayoutOrder = nextOrder(pageName)
		box.Size = UDim2.fromOffset(308, 46)
		box.BackgroundColor3 = Color3.fromRGB(22, 20, 34)
		box.BorderSizePixel = 0
		box.ZIndex = 5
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
		lbl.ZIndex = 6
		lbl.Parent = box

		local valLbl = Instance.new("TextLabel")
		valLbl.Size = UDim2.fromOffset(48, 26)
		valLbl.Position = UDim2.new(1, -116, 0.5, -13)
		valLbl.BackgroundColor3 = Color3.fromRGB(32, 30, 48)
		valLbl.TextColor3 = Color3.fromRGB(185, 160, 255)
		valLbl.Font = Enum.Font.GothamBold
		valLbl.TextSize = 11
		valLbl.ZIndex = 6
		valLbl.Parent = box
		addCorner(valLbl, 7)

		local function syncVal()
			valLbl.Text = tostring(Config[key])
		end
		table.insert(stepperRefreshers, syncVal)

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
			b.ZIndex = 7
			b.Parent = box
			addCorner(b, 7)
			b.MouseButton1Click:Connect(function()
				Config[key] = math.clamp(Config[key] + delta, minVal, maxVal)
				syncVal()
				safeCall(applyAllWeaponMods, true)
			end)
		end

		syncVal()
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
	paletteRow.Size = UDim2.fromOffset(308, 42)
	paletteRow.BackgroundColor3 = Color3.fromRGB(22, 20, 34)
	paletteRow.BorderSizePixel = 0
	paletteRow.ZIndex = 5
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
		sb.Position = UDim2.fromOffset(12 + (i - 1) * 58, 8)
		sb.BackgroundColor3 = col
		sb.Text = ""
		sb.BorderSizePixel = 0
		sb.ZIndex = 6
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
		for _, fn in ipairs(switchRefreshers) do pcall(fn, false) end
		for _, fn in ipairs(stepperRefreshers) do pcall(fn) end
		notify("Tum modlar kapatildi")
	end)

	local footer = Instance.new("Frame")
	footer.Size = UDim2.new(1, -20, 0, 26)
	footer.Position = UDim2.new(0, 10, 1, -34)
	footer.BackgroundColor3 = Color3.fromRGB(19, 17, 29)
	footer.BorderSizePixel = 0
	footer.ZIndex = 4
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
	statusLbl.ZIndex = 5
	statusLbl.Parent = footer

	local toast = Instance.new("TextLabel")
	toast.Size = UDim2.fromOffset(220, 30)
	toast.Position = UDim2.new(0.5, -110, 0, -40)
	toast.BackgroundColor3 = Color3.fromRGB(30, 22, 54)
	toast.TextColor3 = Color3.fromRGB(245, 240, 255)
	toast.Font = Enum.Font.GothamBold
	toast.TextSize = 11
	toast.ZIndex = 20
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
		statusLbl.Text = string.format("Tool: %s  •  Modules: %d  •  Active: %d", toolName, #state.cachedModules, activeCount)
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
			frame.Size = UDim2.fromOffset(338, 496)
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
