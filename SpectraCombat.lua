--[[
	SPECTRA UI + BloxStrike Profile (Mobile Compatible)
	วางใน SpectraCombat.lua หรือ LocalScript
]]

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local Lighting         = game:GetService("Lighting")
local Workspace        = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end
local PlayerGui = LocalPlayer:FindFirstChildOfClass("PlayerGui") or LocalPlayer:WaitForChild("PlayerGui", 10)
if not PlayerGui then return end

--==================== THEME ====================--
local T = {
	Bg        = Color3.fromRGB(16, 16, 19),
	Sidebar   = Color3.fromRGB(11, 11, 13),
	Panel     = Color3.fromRGB(21, 21, 25),
	Row       = Color3.fromRGB(26, 26, 31),
	Stroke    = Color3.fromRGB(36, 36, 42),
	Accent    = Color3.fromRGB(235, 38, 70),
	Text      = Color3.fromRGB(236, 236, 240),
	Sub       = Color3.fromRGB(135, 135, 146),
	Off       = Color3.fromRGB(42, 42, 49),
	White     = Color3.new(1, 1, 1),
	Font      = Enum.Font.Gotham,
	Medium    = Enum.Font.GothamMedium,
	Bold      = Enum.Font.GothamBold,
	ToggleKey = Enum.KeyCode.RightShift,
}
local W, H, SIDE = 520, 310, 126
local Conns = {}

--==================== BLOXSTRIKE STATE ====================--
local State = {
	Profile = "BloxStrike",
	ESP = {
		Enabled = true,
		TeamCheck = true,
		LimitDistance = true,
		MaxDistance = 400,
		Box = true,
		Name = true,
		Weapon = true,
		IncludeBackpack = true,
		Chams = true,
		BombOrDropESP = true,
		Color = Color3.fromRGB(235, 38, 70),
		ItemColor = Color3.fromRGB(255, 200, 50),
		DropColor = Color3.fromRGB(0, 220, 255),
	},
	Aimbot = {
		Enabled = false,
		MobileTrigger = "HoldBtn", -- เหมาะกับ FPS บนมือถือมากกว่า
		TeamCheck = true,
		VisibleCheck = true,
		ShowFOV = true,
		RainbowFOV = true,
		FOV = 120,
		Smoothness = 55,
		TargetPart = "Head", -- "Head" | "UpperTorso" | "HumanoidRootPart"
		Mode = "Smooth",
	},
	Hitbox = {
		Enabled = false, -- แนะนำให้ปิดใน BloxStrike
		TeamCheck = true,
		Size = 5,
		Transparency = 85,
	},
}

local MobileAimHolding = false
local MobileAimToggled = false
local ScreenTouching = false

--==================== UTILS ====================--
local function New(class, props, children)
	local ok, obj = pcall(Instance.new, class)
	if not ok or not obj then return nil end
	local parent = nil
	for k, v in pairs(props or {}) do
		if k == "Parent" then
			parent = v
		else
			pcall(function() obj[k] = v end)
		end
	end
	for _, c in ipairs(children or {}) do
		if c then pcall(function() c.Parent = obj end) end
	end
	if parent then pcall(function() obj.Parent = parent end) end
	return obj
end

local function Corner(r)
	return New("UICorner", {CornerRadius = (r == "full") and UDim.new(1, 0) or UDim.new(0, r or 6)})
end

local function Stroke(color, thick, trans)
	return New("UIStroke", {
		Color = color or T.Stroke, Thickness = thick or 1, Transparency = trans or 0,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border,
	})
end

local function Label(props)
	local base = {
		BackgroundTransparency = 1, Font = T.Font, TextColor3 = T.Text,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in pairs(props or {}) do base[k] = v end
	return New("TextLabel", base)
end

--==================== ROOT UI ====================--
local Old = PlayerGui:FindFirstChild("SpectraUI")
if Old then pcall(function() Old:Destroy() end) end

local Gui = New("ScreenGui", {
	Name = "SpectraUI",
	ResetOnSpawn = false,
	IgnoreGuiInset = true,
	DisplayOrder = 999,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	Parent = PlayerGui,
})
if not Gui then return end

local FOVRing = New("Frame", {
	Name = "FOVRing", Parent = Gui,
	AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
	Size = UDim2.fromOffset(State.Aimbot.FOV * 2, State.Aimbot.FOV * 2),
	BackgroundTransparency = 1, Visible = false, ZIndex = 10,
}, {Corner("full")})
local FOVStroke = Stroke(T.White, 2.2, .05)
if FOVStroke and FOVRing then FOVStroke.Parent = FOVRing end
local FOVRainbow = New("UIGradient", {
	Parent = FOVStroke, Rotation = 0,
	Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0.00, Color3.fromRGB(255, 45, 85)),
		ColorSequenceKeypoint.new(0.17, Color3.fromRGB(255, 145, 0)),
		ColorSequenceKeypoint.new(0.34, Color3.fromRGB(255, 230, 0)),
		ColorSequenceKeypoint.new(0.51, Color3.fromRGB(45, 225, 120)),
		ColorSequenceKeypoint.new(0.68, Color3.fromRGB(0, 195, 255)),
		ColorSequenceKeypoint.new(0.85, Color3.fromRGB(145, 75, 255)),
		ColorSequenceKeypoint.new(1.00, Color3.fromRGB(255, 45, 85)),
	}),
})

local MobileToggle = New("TextButton", {
	Name = "MobileToggle", Parent = Gui,
	Position = UDim2.fromOffset(12, 68), Size = UDim2.fromOffset(98, 34),
	BackgroundColor3 = T.Sidebar, TextColor3 = T.Text,
	Font = T.Bold, TextSize = 11, Text = "MENU : ON",
	AutoButtonColor = false, Active = true, ZIndex = 30,
}, {Corner(8), Stroke(T.Accent, 1.4, .1)})

local AimPad = New("TextButton", {
	Name = "AimPad", Parent = Gui,
	AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -18, .55, 0),
	Size = UDim2.fromOffset(68, 68), BackgroundColor3 = T.Sidebar, BackgroundTransparency = .15,
	TextColor3 = T.Text, Font = T.Bold, TextSize = 11, Text = "AIM\nOFF",
	AutoButtonColor = false, Active = true, ZIndex = 30,
}, {Corner("full"), Stroke(T.Stroke, 2, .1)})

local ESPContainer = New("Frame", {
	Name = "ESPContainer", Parent = Gui, Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, ZIndex = 4,
})

local DropBillboardFolder = New("Folder", {Name = "SpectraDrops", Parent = Gui})

local Holder = New("Frame", {
	Parent = Gui, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ZIndex = 20,
})
local Scale = New("UIScale", {Parent = Holder, Scale = 1})

local function updateMobileScale()
	local cam = Workspace.CurrentCamera
	if not cam or not Scale then return end
	local vp = cam.ViewportSize
	local sx = (vp.X - 24) / W
	local sy = (vp.Y - 24) / H
	Scale.Scale = math.clamp(math.min(sx, sy, 1), .55, 1)
end
updateMobileScale()

local Main = New("Frame", {
	Parent = Holder, Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Bg, ZIndex = 1,
}, {Corner(8), Stroke(T.Stroke, 1, 0)})

local Sidebar = New("Frame", {Parent = Main, Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0})
local LogoArea = New("Frame", {Parent = Sidebar, Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Active = true})
Label({Parent = LogoArea, Position = UDim2.fromOffset(12, 13), Size = UDim2.fromOffset(108, 16), RichText = true, Font = T.Bold, TextSize = 14, Text = '<font color="#EB2646">SPECTRA</font> UI'})
Label({Parent = LogoArea, Position = UDim2.fromOffset(12, 30), Size = UDim2.fromOffset(108, 12), Font = T.Medium, TextSize = 9, TextColor3 = T.Sub, Text = "BLOXSTRIKE"})

local TabHolder = New("Frame", {Parent = Sidebar, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -68), BackgroundTransparency = 1})
local Content = New("Frame", {Parent = Main, Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 1, 0), BackgroundTransparency = 1})
local TopBar = New("Frame", {Parent = Content, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Active = true})
local Title = Label({Parent = TopBar, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -80, 1, 0), Font = T.Bold, TextSize = 14, Text = "Visuals"})

local CloseBtn = New("TextButton", {
	Parent = TopBar, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0),
	Size = UDim2.fromOffset(30, 28), BackgroundColor3 = T.Accent, Text = "X",
	TextColor3 = T.White, Font = T.Bold, TextSize = 13, ZIndex = 10,
}, {Corner(6)})

local MinBtn = New("TextButton", {
	Parent = TopBar, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -46, .5, 0),
	Size = UDim2.fromOffset(30, 28), BackgroundColor3 = T.Row, Text = "-",
	TextColor3 = T.Text, Font = T.Bold, TextSize = 14, ZIndex = 10,
}, {Corner(6)})

local Pages = New("Frame", {Parent = Content, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1})

--==================== CONTROLS ====================--
local Tabs, PagesMap = {}, {}
local function makePage(name)
	local p = New("ScrollingFrame", {
		Parent = Pages, Size = UDim2.fromScale(1, 1), Visible = false,
		BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 3,
		ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {
		New("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}),
		New("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12)}),
	})
	PagesMap[name] = p
	return p
end

local function selectTab(name)
	Title.Text = name
	for k, p in pairs(PagesMap) do p.Visible = (k == name) end
	for _, b in ipairs(Tabs) do
		b.BackgroundColor3 = (b.Name == name) and T.Row or T.Sidebar
		b.TextColor3 = (b.Name == name) and T.White or T.Sub
	end
end

local function addTabButton(name, idx)
	makePage(name)
	local b = New("TextButton", {
		Name = name, Parent = TabHolder, Position = UDim2.fromOffset(6, (idx - 1) * 38),
		Size = UDim2.new(1, -12, 0, 34), BackgroundColor3 = T.Sidebar,
		Text = name, Font = T.Medium, TextSize = 12, TextColor3 = T.Sub, AutoButtonColor = false,
	}, {Corner(6)})
	b.Activated:Connect(function() selectTab(name) end)
	table.insert(Tabs, b)
end

for i, n in ipairs({"Visuals", "Combat", "World", "Configs"}) do addTabButton(n, i) end
selectTab("Visuals")

local function addToggle(page, labelText, initial, onChanged)
	local state = initial and true or false
	local row = New("TextButton", {
		Parent = page, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row,
		Text = "", AutoButtonColor = false,
	}, {Corner(6)})
	Label({Parent = row, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -80, 1, 0), Text = labelText})
	local badge = New("TextLabel", {
		Parent = row, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0),
		Size = UDim2.fromOffset(52, 22), BackgroundColor3 = state and T.Accent or T.Off,
		TextColor3 = T.White, Font = T.Bold, TextSize = 10, Text = state and "ON" or "OFF",
	}, {Corner(5)})
	row.Activated:Connect(function()
		state = not state
		badge.BackgroundColor3 = state and T.Accent or T.Off
		badge.Text = state and "ON" or "OFF"
		if onChanged then pcall(onChanged, state) end
	end)
end

local function addCycle(page, labelText, values, current, onChanged)
	local idx = 1
	for i, v in ipairs(values) do if v == current then idx = i end end
	local row = New("TextButton", {
		Parent = page, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row,
		Text = "", AutoButtonColor = false,
	}, {Corner(6)})
	Label({Parent = row, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = labelText})
	local valLbl = New("TextLabel", {
		Parent = row, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0),
		Size = UDim2.fromOffset(118, 22), BackgroundColor3 = T.Panel,
		TextColor3 = T.Accent, Font = T.Bold, TextSize = 10, Text = values[idx],
	}, {Corner(5)})
	row.Activated:Connect(function()
		idx = (idx % #values) + 1
		valLbl.Text = values[idx]
		if onChanged then pcall(onChanged, values[idx]) end
	end)
end

local function addStepSlider(page, labelText, minV, maxV, stepV, current, suffix, onChanged)
	local val = current
	local row = New("Frame", {Parent = page, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row}, {Corner(6)})
	local lbl = Label({Parent = row, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -110, 1, 0), Text = labelText .. ": " .. tostring(val) .. (suffix or "")})
	local minus = New("TextButton", {Parent = row, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -56, .5, 0), Size = UDim2.fromOffset(40, 24), BackgroundColor3 = T.Off, TextColor3 = T.White, Font = T.Bold, Text = "-"}, {Corner(5)})
	local plus  = New("TextButton", {Parent = row, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0), Size = UDim2.fromOffset(40, 24), BackgroundColor3 = T.Accent, TextColor3 = T.White, Font = T.Bold, Text = "+"}, {Corner(5)})
	local function apply(delta)
		val = math.clamp(val + delta, minV, maxV)
		lbl.Text = labelText .. ": " .. tostring(val) .. (suffix or "")
		if onChanged then pcall(onChanged, val) end
	end
	minus.Activated:Connect(function() apply(-stepV) end)
	plus.Activated:Connect(function() apply(stepV) end)
end

-- Visuals tab
local pVis = PagesMap["Visuals"]
addToggle(pVis, "ESP Enabled", State.ESP.Enabled, function(v) State.ESP.Enabled = v end)
addToggle(pVis, "ESP Box", State.ESP.Box, function(v) State.ESP.Box = v end)
addToggle(pVis, "ESP Name & Dist", State.ESP.Name, function(v) State.ESP.Name = v end)
addToggle(pVis, "ESP Held Weapon", State.ESP.Weapon, function(v) State.ESP.Weapon = v end)
addToggle(pVis, "ESP Backpack", State.ESP.IncludeBackpack, function(v) State.ESP.IncludeBackpack = v end)
addToggle(pVis, "Highlight Chams", State.ESP.Chams, function(v) State.ESP.Chams = v end)
addToggle(pVis, "Bomb / Drop ESP", State.ESP.BombOrDropESP, function(v) State.ESP.BombOrDropESP = v end)
addToggle(pVis, "Team Check", State.ESP.TeamCheck, function(v) State.ESP.TeamCheck = v end)

-- Combat tab
local pCom = PagesMap["Combat"]
addToggle(pCom, "Aimbot Enabled", State.Aimbot.Enabled, function(v) State.Aimbot.Enabled = v end)
addCycle(pCom, "Aim Trigger", {"HoldBtn", "WhileTouch", "Always"}, State.Aimbot.MobileTrigger, function(v) State.Aimbot.MobileTrigger = v end)
addCycle(pCom, "Lock Mode", {"Smooth", "Hard Lock"}, State.Aimbot.Mode, function(v) State.Aimbot.Mode = v end)
addCycle(pCom, "Target Part", {"Head", "UpperTorso", "HumanoidRootPart"}, State.Aimbot.TargetPart, function(v) State.Aimbot.TargetPart = v end)
addToggle(pCom, "Show FOV", State.Aimbot.ShowFOV, function(v) State.Aimbot.ShowFOV = v end)
addToggle(pCom, "Rainbow FOV", State.Aimbot.RainbowFOV, function(v) State.Aimbot.RainbowFOV = v end)
addToggle(pCom, "Vis Check", State.Aimbot.VisibleCheck, function(v) State.Aimbot.VisibleCheck = v end)
addStepSlider(pCom, "FOV Radius", 40, 300, 20, State.Aimbot.FOV, "px", function(v) State.Aimbot.FOV = v end)
addStepSlider(pCom, "Smoothness", 10, 100, 15, State.Aimbot.Smoothness, "%", function(v) State.Aimbot.Smoothness = v end)
addToggle(pCom, "Hitbox (Risky)", State.Hitbox.Enabled, function(v) State.Hitbox.Enabled = v end)
addStepSlider(pCom, "Hitbox Size", 2, 16, 1, State.Hitbox.Size, "st", function(v) State.Hitbox.Size = v end)

-- World tab
local pWor = PagesMap["World"]
addStepSlider(pWor, "Time of Day", 0, 24, 2, math.floor(Lighting.ClockTime), "h", function(v) Lighting.ClockTime = v end)
addToggle(pWor, "Global Shadows", Lighting.GlobalShadows, function(v) Lighting.GlobalShadows = v end)

-- Configs tab
local pCfg = PagesMap["Configs"]
local centerBtn = New("TextButton", {Parent = pCfg, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row, TextColor3 = T.White, Font = T.Bold, TextSize = 12, Text = "Center Menu"}, {Corner(6)})
centerBtn.Activated:Connect(function() Holder.Position = UDim2.fromScale(.5, .5); updateMobileScale() end)

local presetBtn = New("TextButton", {Parent = pCfg, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Accent, TextColor3 = T.White, Font = T.Bold, TextSize = 12, Text = "Apply BloxStrike Safe Preset"}, {Corner(6)})
presetBtn.Activated:Connect(function()
	State.Hitbox.Enabled = false
	State.Aimbot.VisibleCheck = true
	State.Aimbot.MobileTrigger = "HoldBtn"
	State.Aimbot.FOV = 120
	State.Aimbot.Smoothness = 55
end)

--==================== DRAG & TOGGLE ====================--
local Visible, Minimized = true, false
local lastToggleClock = 0

local function setVisible(v)
	Visible = v
	Holder.Visible = v
	MobileToggle.Text = v and "MENU : ON" or "MENU : OFF"
	MobileToggle.BackgroundColor3 = v and T.Sidebar or T.Panel
end

local function makeDraggable(handle, target, onTap)
	local activeInput = nil
	local dragStart = Vector3.zero
	local startPos = target.Position
	local moved = false

	handle.InputBegan:Connect(function(input)
		if activeInput then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeInput = input; dragStart = input.Position; startPos = target.Position; moved = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == activeInput and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 12 then moved = true end
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then
			local wasTap = not moved
			activeInput = nil
			if wasTap and onTap then
				local now = os.clock()
				if now - lastToggleClock > 0.18 then
					lastToggleClock = now
					onTap()
				end
			end
		end
	end)
end

makeDraggable(LogoArea, Holder)
makeDraggable(TopBar, Holder)
makeDraggable(MobileToggle, MobileToggle, function() setVisible(not Visible) end)
MobileToggle.Activated:Connect(function()
	local now = os.clock()
	if now - lastToggleClock > 0.18 then lastToggleClock = now; setVisible(not Visible) end
end)

CloseBtn.Activated:Connect(function() setVisible(false) end)
MinBtn.Activated:Connect(function()
	Minimized = not Minimized
	Holder.Size = Minimized and UDim2.fromOffset(W, 56) or UDim2.fromOffset(W, H)
end)

AimPad.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		MobileAimHolding = true
	end
end)
AimPad.Activated:Connect(function()
	MobileAimToggled = not MobileAimToggled
	AimPad.Text = MobileAimToggled and "AIM\nON" or "AIM\nOFF"
	AimPad.BackgroundColor3 = MobileAimToggled and T.Accent or T.Sidebar
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		MobileAimHolding = false
	end
end)
UserInputService.TouchStarted:Connect(function(_, gp) if not gp then ScreenTouching = true end end)
UserInputService.TouchEnded:Connect(function() ScreenTouching = false end)

--==================== BLOXSTRIKE ENGINE ====================--
local ESPMap = {}
local SavedHitboxes = {}
local DropTags = {}

local function isEnemy(player, teamCheck)
	if player == LocalPlayer then return false end
	if teamCheck and LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then return false end
	return true
end

local function isAliveChar(char)
	if not char then return false end
	local hum = char:FindFirstChildOfClass("Humanoid")
	local root = char:FindFirstChild("HumanoidRootPart")
	return hum and root and root:IsA("BasePart") and hum.Health > 0
end

local function ensureESP(player)
	if ESPMap[player] then return ESPMap[player] end
	local box = New("Frame", {Parent = ESPContainer, BackgroundTransparency = 1, Visible = false})
	local st = Stroke(State.ESP.Color, 1.5, 0); if st and box then st.Parent = box end
	local info = Label({Parent = ESPContainer, Size = UDim2.fromOffset(220, 18), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Bold, TextSize = 12, TextStrokeTransparency = .25, Visible = false})
	local item = Label({Parent = ESPContainer, Size = UDim2.fromOffset(240, 16), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Medium, TextSize = 11, TextStrokeTransparency = .25, Visible = false})
	local hl = Instance.new("Highlight"); hl.Name = "SpectraHighlight"; hl.FillTransparency = .7; hl.OutlineTransparency = 0; hl.Enabled = false
	local rec = {Box = box, Stroke = st, Info = info, Item = item, Highlight = hl}
	ESPMap[player] = rec
	return rec
end

local function updateDropsESP(cam)
	if not State.ESP.BombOrDropESP then
		for inst, bb in pairs(DropTags) do
			if bb then bb.Enabled = false end
			if not inst.Parent then DropTags[inst] = nil end
		end
		return
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") then
			local n = string.lower(obj.Name)
			local isDrop = string.find(n, "c4", 1, true) or string.find(n, "bomb", 1, true) or string.find(n, "dropped", 1, true)
			if isDrop and not DropTags[obj] then
				local bb = New("BillboardGui", {
					Parent = DropBillboardFolder, Adornee = obj, AlwaysOnTop = true,
					Size = UDim2.fromOffset(110, 22), StudsOffset = Vector3.new(0, 1.5, 0),
				})
				New("TextLabel", {
					Parent = bb, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
					Font = T.Bold, TextSize = 11, TextColor3 = State.ESP.DropColor,
					TextStrokeTransparency = .2, Text = string.upper(obj.Name),
				})
				DropTags[obj] = bb
			end
		end
	end

	for inst, bb in pairs(DropTags) do
		if not inst.Parent then
			if bb then pcall(function() bb:Destroy() end) end
			DropTags[inst] = nil
		else
			local d = (inst.Position - cam.CFrame.Position).Magnitude
			bb.Enabled = (not State.ESP.LimitDistance) or (d <= State.ESP.MaxDistance)
		end
	end
end

local function isVisible(cam, targetPart, char)
	local origin = cam.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filter = {}
	if LocalPlayer.Character then table.insert(filter, LocalPlayer.Character) end
	if char then table.insert(filter, char) end
	params.FilterDescendantsInstances = filter
	return Workspace:Raycast(origin, targetPart.Position - origin, params) == nil
end

local function getAimTarget(cam, centerPos)
	local best, bestDist = nil, State.Aimbot.FOV
	for _, player in ipairs(Players:GetPlayers()) do
		if isEnemy(player, State.Aimbot.TeamCheck) then
			local char = player.Character
			if isAliveChar(char) then
				local part = char:FindFirstChild(State.Aimbot.TargetPart)
					or char:FindFirstChild("UpperTorso")
					or char:FindFirstChild("HumanoidRootPart")
				if part and part:IsA("BasePart") then
					local sp, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen then
						local d = (Vector2.new(sp.X, sp.Y) - centerPos).Magnitude
						if d <= bestDist then
							if (not State.Aimbot.VisibleCheck) or isVisible(cam, part, char) then
								bestDist = d; best = part
							end
						end
					end
				end
			end
		end
	end
	return best
end

local function isAimActive()
	if not State.Aimbot.Enabled then return false end
	if State.Aimbot.MobileTrigger == "HoldBtn" then return MobileAimHolding or MobileAimToggled end
	if State.Aimbot.MobileTrigger == "WhileTouch" then return ScreenTouching or MobileAimHolding or MobileAimToggled end
	return true
end

local fovHue = 0
local dropTimer = 0
RunService.RenderStepped:Connect(function(dt)
	pcall(function()
		updateMobileScale()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local center = Vector2.new(vp.X * .5, vp.Y * .5)

		AimPad.Visible = State.Aimbot.Enabled and (State.Aimbot.MobileTrigger ~= "Always")
		FOVRing.Visible = State.Aimbot.Enabled and State.Aimbot.ShowFOV
		FOVRing.Position = UDim2.fromScale(.5, .5)
		FOVRing.Size = UDim2.fromOffset(State.Aimbot.FOV * 2, State.Aimbot.FOV * 2)
		if FOVRing.Visible and FOVRainbow then
			if State.Aimbot.RainbowFOV then
				fovHue = (fovHue + dt * .45) % 1
				FOVRainbow.Rotation = fovHue * 360
				if FOVStroke then FOVStroke.Color = T.White end
			else
				FOVRainbow.Rotation = 0
				if FOVStroke then FOVStroke.Color = State.ESP.Color end
			end
		end

		for _, player in ipairs(Players:GetPlayers()) do
			local rec = ensureESP(player)
			local char = player.Character
			local show = State.ESP.Enabled and isAliveChar(char) and isEnemy(player, State.ESP.TeamCheck)
			if not show then
				rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false; rec.Highlight.Enabled = false
			else
				local root = char:FindFirstChild("HumanoidRootPart")
				local dist = (root.Position - cam.CFrame.Position).Magnitude
				if State.ESP.LimitDistance and dist > State.ESP.MaxDistance then
					rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false; rec.Highlight.Enabled = false
				else
					rec.Highlight.Enabled = State.ESP.Chams
					if State.ESP.Chams then
						rec.Highlight.Adornee = char; rec.Highlight.Parent = ESPContainer
						rec.Highlight.FillColor = State.ESP.Color; rec.Highlight.OutlineColor = State.ESP.Color
					end
					local rs, onScreen = cam:WorldToViewportPoint(root.Position)
					if not onScreen then
						rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false
					else
						local topY = cam:WorldToViewportPoint((root.CFrame * CFrame.new(0, 3.1, 0)).Position).Y
						local botY = cam:WorldToViewportPoint((root.CFrame * CFrame.new(0, -3.4, 0)).Position).Y
						local h = math.max(math.abs(topY - botY), 18)
						local w = h * .58
						rec.Box.Visible = State.ESP.Box
						rec.Box.Position = UDim2.fromOffset(rs.X - w * .5, topY)
						rec.Box.Size = UDim2.fromOffset(w, h)
						if rec.Stroke then rec.Stroke.Color = State.ESP.Color end

						rec.Info.Visible = State.ESP.Name
						rec.Info.Position = UDim2.fromOffset(rs.X - 110, topY - 19)
						rec.Info.Text = string.format("%s [%d]", player.DisplayName, math.floor(dist))

						local held = nil
						for _, child in ipairs(char:GetChildren()) do
							if child:IsA("Tool") then held = child.Name; break end
						end
						rec.Item.Visible = State.ESP.Weapon
						rec.Item.Position = UDim2.fromOffset(rs.X - 120, botY + 3)
						rec.Item.Text = held and ("[" .. held .. "]") or "[Hands]"
						rec.Item.TextColor3 = State.ESP.ItemColor
					end
				end
			end
		end

		dropTimer += dt
		if dropTimer >= 1.2 then
			dropTimer = 0
			updateDropsESP(cam)
		end

		if isAimActive() then
			local target = getAimTarget(cam, center)
			if target then
				local cur = cam.CFrame
				local goal = CFrame.lookAt(cur.Position, target.Position)
				if State.Aimbot.Mode == "Hard Lock" then
					cam.CFrame = goal
				else
					local alpha = math.clamp((State.Aimbot.Smoothness / 100) * math.min(dt * 60, 2), .08, 1)
					cam.CFrame = cur:Lerp(goal, alpha)
				end
			end
		end

		for _, player in ipairs(Players:GetPlayers()) do
			local char = player.Character
			local root = char and char:FindFirstChild("HumanoidRootPart")
			if root and root:IsA("BasePart") then
				if State.Hitbox.Enabled and isEnemy(player, State.Hitbox.TeamCheck) then
					if not SavedHitboxes[root] then
						SavedHitboxes[root] = {Size = root.Size, Transparency = root.Transparency, CanCollide = root.CanCollide}
					end
					local s = State.Hitbox.Size
					root.Size = Vector3.new(s, s, s)
					root.Transparency = State.Hitbox.Transparency / 100
					root.CanCollide = false
				elseif SavedHitboxes[root] then
					local sv = SavedHitboxes[root]
					root.Size = sv.Size; root.Transparency = sv.Transparency; root.CanCollide = sv.CanCollide
					SavedHitboxes[root] = nil
				end
			end
		end
	end)
end)

setVisible(true)
