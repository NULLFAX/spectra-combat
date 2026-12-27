--[[
	SPECTRA UI - Fallen Survival Profile (Mobile Compatible)
	UI เดิม / เปลี่ยนฟังก์ชันเป็นแนวเอาตัวรอด (ESP + Loot + Aim Assist)
]]

local Players          = game:GetService("Players")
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

--==================== FALLEN SURVIVAL STATE ====================--
local State = {
	ESP = {
		Enabled = true,
		Filter = "Enemy",         -- "Enemy" | "All"
		ScanMode = "PlayersOnly", -- "PlayersOnly" | "Deep"
		MaxDist = 320,
		Box = true,
		Name = true,
		Weapon = true,
		LootESP = true,
		ThreatColor = Color3.fromRGB(235, 38, 70),
		NormalColor = Color3.fromRGB(220, 220, 230),
		ItemColor = Color3.fromRGB(255, 200, 50),
		LootColor = Color3.fromRGB(60, 220, 255),
	},
	Aim = {
		Enabled = false,
		Filter = "Enemy",
		TriggerMode = "HoldBtn", -- "HoldBtn" | "WhileTouch" | "Always"
		Mode = "Smooth",         -- "Smooth" | "Hard Lock"
		TargetPart = "Head",     -- "Head" | "UpperTorso" | "HumanoidRootPart"
		VisibleCheck = true,
		ShowFOV = true,
		RainbowFOV = true,
		FOV = 140,
		Smooth = 60,
		MaxDist = 320,
		RiskyHitbox = false,
		HitboxSize = 5,
	},
}

local HoldAim = false
local ToggleAim = false
local ScreenTouching = false

--==================== UTILS ====================--
local function New(class, props, children)
	local ok, obj = pcall(Instance.new, class)
	if not ok or not obj then return nil end
	local parent = nil
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else pcall(function() obj[k] = v end) end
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
	Name = "SpectraUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	DisplayOrder = 999, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
})
if not Gui then return end

local FOVRing = New("Frame", {
	Name = "FOVRing", Parent = Gui, AnchorPoint = Vector2.new(.5, .5),
	Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(State.Aim.FOV * 2, State.Aim.FOV * 2),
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
	Name = "MobileToggle", Parent = Gui, Position = UDim2.fromOffset(12, 68),
	Size = UDim2.fromOffset(98, 34), BackgroundColor3 = T.Sidebar, TextColor3 = T.Text,
	Font = T.Bold, TextSize = 11, Text = "MENU : ON", AutoButtonColor = false, Active = true, ZIndex = 30,
}, {Corner(8), Stroke(T.Accent, 1.4, .1)})

local AimPad = New("TextButton", {
	Name = "AimPad", Parent = Gui, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -18, .55, 0),
	Size = UDim2.fromOffset(68, 68), BackgroundColor3 = T.Sidebar, BackgroundTransparency = .1,
	TextColor3 = T.White, Font = T.Bold, TextSize = 10, Text = "AIM\nHOLD", AutoButtonColor = false, Active = true, ZIndex = 30,
}, {Corner("full"), Stroke(T.Accent, 2, .1)})

local ESPContainer = New("Frame", {
	Name = "ESPContainer", Parent = Gui, Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, ZIndex = 4,
})

local LootFolder = New("Folder", {Name = "SpectraFallenLoot", Parent = Gui})

local Holder = New("Frame", {
	Parent = Gui, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ZIndex = 20,
})
local Scale = New("UIScale", {Parent = Holder, Scale = 1})

local function updateMobileScale()
	local cam = Workspace.CurrentCamera
	if not cam or not Scale then return end
	local vp = cam.ViewportSize
	Scale.Scale = math.clamp(math.min((vp.X - 24) / W, (vp.Y - 24) / H, 1), .55, 1)
end
updateMobileScale()

local Main = New("Frame", {Parent = Holder, Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Bg, ZIndex = 1}, {Corner(8), Stroke(T.Stroke, 1, 0)})
local Sidebar = New("Frame", {Parent = Main, Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0})
local LogoArea = New("Frame", {Parent = Sidebar, Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Active = true})
Label({Parent = LogoArea, Position = UDim2.fromOffset(12, 13), Size = UDim2.fromOffset(108, 16), RichText = true, Font = T.Bold, TextSize = 14, Text = '<font color="#EB2646">SPECTRA</font> UI'})
Label({Parent = LogoArea, Position = UDim2.fromOffset(12, 30), Size = UDim2.fromOffset(108, 12), Font = T.Medium, TextSize = 9, TextColor3 = T.Sub, Text = "FALLEN SURVIVAL"})

local TabHolder = New("Frame", {Parent = Sidebar, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -68), BackgroundTransparency = 1})
local Content = New("Frame", {Parent = Main, Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 1, 0), BackgroundTransparency = 1})
local TopBar = New("Frame", {Parent = Content, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Active = true})
local Title = Label({Parent = TopBar, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -80, 1, 0), Font = T.Bold, TextSize = 14, Text = "Visuals"})

local CloseBtn = New("TextButton", {Parent = TopBar, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0), Size = UDim2.fromOffset(30, 28), BackgroundColor3 = T.Accent, Text = "X", TextColor3 = T.White, Font = T.Bold, TextSize = 13, ZIndex = 10}, {Corner(6)})
local MinBtn   = New("TextButton", {Parent = TopBar, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -46, .5, 0), Size = UDim2.fromOffset(30, 28), BackgroundColor3 = T.Row, Text = "-", TextColor3 = T.Text, Font = T.Bold, TextSize = 14, ZIndex = 10}, {Corner(6)})
local Pages = New("Frame", {Parent = Content, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1})

--==================== CONTROLS ====================--
local Tabs, PagesMap = {}, {}
local function makePage(name)
	local p = New("ScrollingFrame", {
		Parent = Pages, Size = UDim2.fromScale(1, 1), Visible = false, BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 3, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {New("UIListLayout", {Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder}), New("UIPadding", {PaddingTop = UDim.new(0, 6), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), PaddingBottom = UDim.new(0, 12)})})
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
	local b = New("TextButton", {Name = name, Parent = TabHolder, Position = UDim2.fromOffset(6, (idx - 1) * 38), Size = UDim2.new(1, -12, 0, 34), BackgroundColor3 = T.Sidebar, Text = name, Font = T.Medium, TextSize = 12, TextColor3 = T.Sub, AutoButtonColor = false}, {Corner(6)})
	b.Activated:Connect(function() selectTab(name) end)
	table.insert(Tabs, b)
end

for i, n in ipairs({"Visuals", "Combat", "World", "Configs"}) do addTabButton(n, i) end
selectTab("Visuals")

local function addToggle(page, labelText, initial, onChanged)
	local state = initial and true or false
	local row = New("TextButton", {Parent = page, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row, Text = "", AutoButtonColor = false}, {Corner(6)})
	Label({Parent = row, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(1, -80, 1, 0), Text = labelText})
	local badge = New("TextLabel", {Parent = row, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0), Size = UDim2.fromOffset(52, 22), BackgroundColor3 = state and T.Accent or T.Off, TextColor3 = T.White, Font = T.Bold, TextSize = 10, Text = state and "ON" or "OFF"}, {Corner(5)})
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
	local row = New("TextButton", {Parent = page, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row, Text = "", AutoButtonColor = false}, {Corner(6)})
	Label({Parent = row, Position = UDim2.fromOffset(10, 0), Size = UDim2.new(0.5, 0, 1, 0), Text = labelText})
	local valLbl = New("TextLabel", {Parent = row, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, -10, .5, 0), Size = UDim2.fromOffset(118, 22), BackgroundColor3 = T.Panel, TextColor3 = T.Accent, Font = T.Bold, TextSize = 10, Text = values[idx]}, {Corner(5)})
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
addToggle(pVis, "Survival ESP", State.ESP.Enabled, function(v) State.ESP.Enabled = v end)
addCycle(pVis, "ESP Filter", {"Enemy", "All"}, State.ESP.Filter, function(v) State.ESP.Filter = v end)
addCycle(pVis, "Scan Mode", {"PlayersOnly", "Deep"}, State.ESP.ScanMode, function(v) State.ESP.ScanMode = v end)
addStepSlider(pVis, "ESP Range", 60, 700, 40, State.ESP.MaxDist, "m", function(v) State.ESP.MaxDist = v; State.Aim.MaxDist = v end)
addToggle(pVis, "ESP Box", State.ESP.Box, function(v) State.ESP.Box = v end)
addToggle(pVis, "Name & Dist", State.ESP.Name, function(v) State.ESP.Name = v end)
addToggle(pVis, "Held Gear", State.ESP.Weapon, function(v) State.ESP.Weapon = v end)
addToggle(pVis, "Loot / Drop ESP", State.ESP.LootESP, function(v) State.ESP.LootESP = v end)

-- Combat tab
local pCom = PagesMap["Combat"]
addToggle(pCom, "Aim Assist", State.Aim.Enabled, function(v) State.Aim.Enabled = v end)
addCycle(pCom, "Aim Filter", {"Enemy", "All"}, State.Aim.Filter, function(v) State.Aim.Filter = v end)
addCycle(pCom, "Trigger", {"HoldBtn", "WhileTouch", "Always"}, State.Aim.TriggerMode, function(v) State.Aim.TriggerMode = v end)
addCycle(pCom, "Lock Mode", {"Smooth", "Hard Lock"}, State.Aim.Mode, function(v) State.Aim.Mode = v end)
addCycle(pCom, "Target Part", {"Head", "UpperTorso", "HumanoidRootPart"}, State.Aim.TargetPart, function(v) State.Aim.TargetPart = v end)
addToggle(pCom, "Vis Check", State.Aim.VisibleCheck, function(v) State.Aim.VisibleCheck = v end)
addToggle(pCom, "Show FOV", State.Aim.ShowFOV, function(v) State.Aim.ShowFOV = v end)
addToggle(pCom, "Rainbow FOV", State.Aim.RainbowFOV, function(v) State.Aim.RainbowFOV = v end)
addStepSlider(pCom, "FOV Radius", 50, 320, 20, State.Aim.FOV, "px", function(v) State.Aim.FOV = v end)
addStepSlider(pCom, "Smoothness", 15, 100, 15, State.Aim.Smooth, "%", function(v) State.Aim.Smooth = v end)
addToggle(pCom, "Hitbox (Risky)", State.Aim.RiskyHitbox, function(v) State.Aim.RiskyHitbox = v end)
addStepSlider(pCom, "Hitbox Size", 2, 14, 1, State.Aim.HitboxSize, "st", function(v) State.Aim.HitboxSize = v end)

-- World tab
local pWor = PagesMap["World"]
addStepSlider(pWor, "Time of Day", 0, 24, 2, math.floor(Lighting.ClockTime), "h", function(v) Lighting.ClockTime = v end)
addToggle(pWor, "Global Shadows", Lighting.GlobalShadows, function(v) Lighting.GlobalShadows = v end)

-- Configs tab
local pCfg = PagesMap["Configs"]
local centerBtn = New("TextButton", {Parent = pCfg, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row, TextColor3 = T.White, Font = T.Bold, TextSize = 12, Text = "Center Menu"}, {Corner(6)})
centerBtn.Activated:Connect(function() Holder.Position = UDim2.fromScale(.5, .5); updateMobileScale() end)

local presetBtn = New("TextButton", {Parent = pCfg, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Accent, TextColor3 = T.White, Font = T.Bold, TextSize = 12, Text = "Apply Fallen Survival Preset"}, {Corner(6)})
presetBtn.Activated:Connect(function()
	State.ESP.Enabled = true
	State.ESP.Filter = "Enemy"
	State.ESP.MaxDist = 320
	State.ESP.LootESP = true
	State.Aim.Enabled = true
	State.Aim.TriggerMode = "HoldBtn"
	State.Aim.VisibleCheck = true
	State.Aim.RiskyHitbox = false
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
				if now - lastToggleClock > 0.18 then lastToggleClock = now; onTap() end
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
		HoldAim = true
		AimPad.BackgroundColor3 = T.Accent
	end
end)
AimPad.Activated:Connect(function()
	ToggleAim = not ToggleAim
	AimPad.Text = ToggleAim and "AIM\nON" or "AIM\nHOLD"
	AimPad.BackgroundColor3 = ToggleAim and T.Accent or T.Sidebar
end)
UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		HoldAim = false
		if not ToggleAim then AimPad.BackgroundColor3 = T.Sidebar end
	end
end)
UserInputService.TouchStarted:Connect(function(_, gp) if not gp then ScreenTouching = true end end)
UserInputService.TouchEnded:Connect(function() ScreenTouching = false end)

--==================== FALLEN ENGINE ====================--
local Slots = {}
for i = 1, 20 do
	local box = New("Frame", {Parent = ESPContainer, BackgroundTransparency = 1, Visible = false})
	local st = Stroke(State.ESP.NormalColor, 1.5, 0); if st and box then st.Parent = box end
	local info = Label({Parent = ESPContainer, Size = UDim2.fromOffset(220, 18), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Bold, TextSize = 12, TextStrokeTransparency = .25, Visible = false})
	local item = Label({Parent = ESPContainer, Size = UDim2.fromOffset(240, 16), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Medium, TextSize = 11, TextStrokeTransparency = .25, Visible = false})
	Slots[i] = {Box = box, Stroke = st, Info = info, Item = item}
end

local BlockedNames = {
	rig = true, dummy = true, corpse = true, ragdoll = true,
	lobby = true, viewport = true, preview = true,
}

local LootTags = {}
local SavedHitboxes = {}

local function isSameTeam(player)
	if not player or player == LocalPlayer then return false end
	if LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then return true end
	return false
end

local function isRealRig(model, camPos, maxDist)
	if not model or not model:IsA("Model") or model.Parent ~= Workspace then return false end
	if BlockedNames[string.lower(model.Name)] then return false end
	local hum = model:FindFirstChildOfClass("Humanoid")
	if not hum or hum.Health <= 0 or hum:GetState() == Enum.HumanoidStateType.Dead then return false end
	local root = model:FindFirstChild("HumanoidRootPart")
	local head = model:FindFirstChild("Head")
	if not root or not root:IsA("BasePart") or not head or not head:IsA("BasePart") then return false end
	if (root.Position - head.Position).Magnitude > 6.5 then return false end
	if (root.Position - camPos).Magnitude > maxDist then return false end
	return true
end

local function getHeldGear(model)
	for _, c in ipairs(model:GetChildren()) do
		if c:IsA("Tool") then return c.Name end
	end
	return nil
end

local function collectTargets(filterMode, scanMode, camPos, maxDist)
	local list = {}
	local seen = {}
	local myChar = LocalPlayer.Character

	for _, p in ipairs(Players:GetPlayers()) do
		if p ~= LocalPlayer then
			local char = p.Character
			if isRealRig(char, camPos, maxDist) then
				local okTeam = (filterMode == "All") or (not isSameTeam(p))
				if okTeam then
					seen[char] = true
					local root = char:FindFirstChild("HumanoidRootPart")
					local gear = getHeldGear(char)
					table.insert(list, {
						Name = p.DisplayName,
						Player = p,
						Model = char,
						Root = root,
						Head = char:FindFirstChild("Head"),
						Dist = (root.Position - camPos).Magnitude,
						Gear = gear,
					})
				end
			end
		end
	end

	if scanMode == "Deep" then
		for _, child in ipairs(Workspace:GetChildren()) do
			if child:IsA("Model") and child ~= myChar and not seen[child] and isRealRig(child, camPos, maxDist) then
				local p = Players:GetPlayerFromCharacter(child)
				if p ~= LocalPlayer then
					local okTeam = (filterMode == "All") or (not p) or (not isSameTeam(p))
					if okTeam then
						seen[child] = true
						local root = child:FindFirstChild("HumanoidRootPart")
						table.insert(list, {
							Name = p and p.DisplayName or child.Name,
							Player = p,
							Model = child,
							Root = root,
							Head = child:FindFirstChild("Head"),
							Dist = (root.Position - camPos).Magnitude,
							Gear = getHeldGear(child),
						})
					end
				end
			end
		end
	end

	table.sort(list, function(a, b) return a.Dist < b.Dist end)
	return list
end

local function updateLoot(camPos)
	if not State.ESP.LootESP then
		for inst, bb in pairs(LootTags) do
			if bb then bb.Enabled = false end
			if not inst.Parent then LootTags[inst] = nil end
		end
		return
	end

	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("BasePart") and not LootTags[obj] then
			local n = string.lower(obj.Name)
			local isLoot = string.find(n, "crate", 1, true)
				or string.find(n, "loot", 1, true)
				or string.find(n, "supply", 1, true)
				or string.find(n, "airdrop", 1, true)
				or string.find(n, "backpack", 1, true)
				or string.find(n, "ammo", 1, true)
			if isLoot then
				local bb = New("BillboardGui", {
					Parent = LootFolder, Adornee = obj, AlwaysOnTop = true,
					Size = UDim2.fromOffset(115, 20), StudsOffset = Vector3.new(0, 1.5, 0),
				})
				New("TextLabel", {
					Parent = bb, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
					Font = T.Bold, TextSize = 10, TextColor3 = State.ESP.LootColor,
					TextStrokeTransparency = .25, Text = string.upper(obj.Name),
				})
				LootTags[obj] = bb
			end
		end
	end

	for inst, bb in pairs(LootTags) do
		if not inst.Parent then
			if bb then pcall(function() bb:Destroy() end) end
			LootTags[inst] = nil
		else
			local d = (inst.Position - camPos).Magnitude
			bb.Enabled = d <= State.ESP.MaxDist
		end
	end
end

local function isVisible(cam, part, model)
	local origin = cam.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local filter = {}
	if LocalPlayer.Character then table.insert(filter, LocalPlayer.Character) end
	if model then table.insert(filter, model) end
	params.FilterDescendantsInstances = filter
	return Workspace:Raycast(origin, part.Position - origin, params) == nil
end

local function shouldAim()
	if not State.Aim.Enabled then return false end
	local myChar = LocalPlayer.Character
	local myHum = myChar and myChar:FindFirstChildOfClass("Humanoid")
	if not myHum or myHum.Health <= 0 then return false end
	if State.Aim.TriggerMode == "Always" then return true end
	if State.Aim.TriggerMode == "WhileTouch" then return ScreenTouching or HoldAim or ToggleAim end
	return HoldAim or ToggleAim
end

local fovHue = 0
local scanTimer = 0
local lootTimer = 0
local cached = {}

local function step(dt)
	pcall(function()
		updateMobileScale()
		local cam = Workspace.CurrentCamera
		if not cam then return end
		local vp = cam.ViewportSize
		local center = Vector2.new(vp.X * .5, vp.Y * .5)

		AimPad.Visible = State.Aim.Enabled and (State.Aim.TriggerMode ~= "Always")
		FOVRing.Visible = State.Aim.Enabled and State.Aim.ShowFOV
		FOVRing.Position = UDim2.fromScale(.5, .5)
		FOVRing.Size = UDim2.fromOffset(State.Aim.FOV * 2, State.Aim.FOV * 2)
		if FOVRing.Visible and FOVRainbow then
			if State.Aim.RainbowFOV then
				fovHue = (fovHue + dt * .45) % 1
				FOVRainbow.Rotation = fovHue * 360
				if FOVStroke then FOVStroke.Color = T.White end
			else
				FOVRainbow.Rotation = 0
				if FOVStroke then FOVStroke.Color = State.ESP.ThreatColor end
			end
		end

		scanTimer += dt
		if scanTimer >= 0.25 then
			scanTimer = 0
			cached = collectTargets(State.ESP.Filter, State.ESP.ScanMode, cam.CFrame.Position, State.ESP.MaxDist)
		end

		lootTimer += dt
		if lootTimer >= 1.5 then
			lootTimer = 0
			updateLoot(cam.CFrame.Position)
		end

		for i, slot in ipairs(Slots) do
			local e = cached[i]
			if not State.ESP.Enabled or not e or not e.Root or not e.Root.Parent or not e.Head or not e.Head.Parent then
				slot.Box.Visible = false; slot.Info.Visible = false; slot.Item.Visible = false
			else
				local topPt, topOk = cam:WorldToViewportPoint(e.Head.Position + Vector3.new(0, 0.85, 0))
				local botPt, botOk = cam:WorldToViewportPoint(e.Root.Position - Vector3.new(0, 2.7, 0))
				if not topOk or not botOk or topPt.Z <= 0 or botPt.Z <= 0 then
					slot.Box.Visible = false; slot.Info.Visible = false; slot.Item.Visible = false
				else
					local h = math.clamp(math.abs(botPt.Y - topPt.Y), 14, 340)
					local w = h * .55
					local cx = (topPt.X + botPt.X) * .5
					local cy = (topPt.Y + botPt.Y) * .5
					local col = e.Gear and State.ESP.ThreatColor or State.ESP.NormalColor

					slot.Box.Visible = State.ESP.Box
					slot.Box.Position = UDim2.fromOffset(cx - w * .5, cy - h * .5)
					slot.Box.Size = UDim2.fromOffset(w, h)
					if slot.Stroke then slot.Stroke.Color = col end

					slot.Info.Visible = State.ESP.Name
					slot.Info.Position = UDim2.fromOffset(cx - 110, cy - h * .5 - 19)
					slot.Info.Text = string.format("%s [%d]", e.Name, math.floor(e.Dist))
					slot.Info.TextColor3 = col

					slot.Item.Visible = State.ESP.Weapon
					slot.Item.Position = UDim2.fromOffset(cx - 120, cy + h * .5 + 3)
					slot.Item.Text = e.Gear and ("[" .. e.Gear .. "]") or "[Empty]"
					slot.Item.TextColor3 = State.ESP.ItemColor
				end
			end
		end

		if shouldAim() then
			local aimList = (State.Aim.Filter == State.ESP.Filter) and cached or collectTargets(State.Aim.Filter, "PlayersOnly", cam.CFrame.Position, State.Aim.MaxDist)
			local bestPart, bestScore = nil, math.huge
			for _, e in ipairs(aimList) do
				local part = e.Model:FindFirstChild(State.Aim.TargetPart)
					or e.Model:FindFirstChild("UpperTorso")
					or e.Head
				if part and part:IsA("BasePart") then
					local sp, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen and sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
						if d <= State.Aim.FOV then
							if (not State.Aim.VisibleCheck) or isVisible(cam, part, e.Model) then
								local score = d + e.Dist * 0.25
								if score < bestScore then
									bestScore = score; bestPart = part
								end
							end
						end
					end
				end
			end
			if bestPart then
				local cur = cam.CFrame
				local goal = CFrame.lookAt(cur.Position, bestPart.Position)
				if State.Aim.Mode == "Hard Lock" then
					cam.CFrame = goal
				else
					local alpha = math.clamp((State.Aim.Smooth / 100) * math.min(dt * 60, 2), .12, 1)
					cam.CFrame = cur:Lerp(goal, alpha)
				end
			end
		end

		for _, e in ipairs(cached) do
			local r = e.Root
			if r and r:IsA("BasePart") then
				if State.Aim.RiskyHitbox then
					if not SavedHitboxes[r] then
						SavedHitboxes[r] = {Size = r.Size, Transparency = r.Transparency, CanCollide = r.CanCollide}
					end
					local s = State.Aim.HitboxSize
					r.Size = Vector3.new(s, s, s)
					r.Transparency = 0.85
					r.CanCollide = false
				elseif SavedHitboxes[r] then
					local sv = SavedHitboxes[r]
					r.Size = sv.Size; r.Transparency = sv.Transparency; r.CanCollide = sv.CanCollide
					SavedHitboxes[r] = nil
				end
			end
		end
	end)
end

local okBind = pcall(function()
	RunService:BindToRenderStep("SpectraFallenLate", Enum.RenderPriority.Last.Value, step)
end)
if not okBind then
	RunService.RenderStepped:Connect(step)
end

setVisible(true)
