--[[
	SPECTRA UI + BloxStrike Deep Scan (ESP + Aimbot Fix)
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

--==================== STATE ====================--
local State = {
	ESP = {
		Enabled = true,
		Filter = "Enemy", -- "Enemy" | "All"
		LimitDistance = true,
		MaxDistance = 450,
		Box = true,
		Name = true,
		Weapon = true,
		Chams = false,
		Color = Color3.fromRGB(235, 38, 70),
		ItemColor = Color3.fromRGB(255, 200, 50),
	},
	Aimbot = {
		Enabled = true,
		MobileTrigger = "Always", -- "Always" | "HoldBtn" | "WhileTouch"
		Filter = "Enemy", -- "Enemy" | "All"
		VisibleCheck = false,
		ShowFOV = true,
		RainbowFOV = true,
		FOV = 180,
		Smoothness = 100,
		TargetPart = "Head", -- "Head" | "UpperTorso" | "HumanoidRootPart"
		Mode = "Hard Lock", -- "Hard Lock" | "Smooth"
	},
	Hitbox = {
		Enabled = false,
		Size = 5,
		Transparency = 85,
	},
}

local MobileAimHolding = false
local MobileAimToggled = true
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
	Position = UDim2.fromScale(.5, .5), Size = UDim2.fromOffset(State.Aimbot.FOV * 2, State.Aimbot.FOV * 2),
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
	Size = UDim2.fromOffset(68, 68), BackgroundColor3 = T.Accent, BackgroundTransparency = .1,
	TextColor3 = T.White, Font = T.Bold, TextSize = 11, Text = "AIM\nON", AutoButtonColor = false, Active = true, ZIndex = 30,
}, {Corner("full"), Stroke(T.White, 2, .1)})

local ESPContainer = New("Frame", {
	Name = "ESPContainer", Parent = Gui, Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, ZIndex = 4,
})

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
Label({Parent = LogoArea, Position = UDim2.fromOffset(12, 30), Size = UDim2.fromOffset(108, 12), Font = T.Medium, TextSize = 9, TextColor3 = T.Sub, Text = "DEEP SCAN"})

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

local pVis = PagesMap["Visuals"]
addToggle(pVis, "ESP Enabled", State.ESP.Enabled, function(v) State.ESP.Enabled = v end)
addCycle(pVis, "ESP Filter", {"Enemy", "All"}, State.ESP.Filter, function(v) State.ESP.Filter = v end)
addToggle(pVis, "ESP Box", State.ESP.Box, function(v) State.ESP.Box = v end)
addToggle(pVis, "ESP Name & Dist", State.ESP.Name, function(v) State.ESP.Name = v end)
addToggle(pVis, "ESP Held Weapon", State.ESP.Weapon, function(v) State.ESP.Weapon = v end)
addToggle(pVis, "Highlight Chams", State.ESP.Chams, function(v) State.ESP.Chams = v end)

local pCom = PagesMap["Combat"]
addToggle(pCom, "Aimbot Enabled", State.Aimbot.Enabled, function(v) State.Aimbot.Enabled = v end)
addCycle(pCom, "Aim Filter", {"Enemy", "All"}, State.Aimbot.Filter, function(v) State.Aimbot.Filter = v end)
addCycle(pCom, "Aim Trigger", {"Always", "HoldBtn", "WhileTouch"}, State.Aimbot.MobileTrigger, function(v) State.Aimbot.MobileTrigger = v end)
addCycle(pCom, "Lock Mode", {"Hard Lock", "Smooth"}, State.Aimbot.Mode, function(v) State.Aimbot.Mode = v end)
addCycle(pCom, "Target Part", {"Head", "UpperTorso", "HumanoidRootPart"}, State.Aimbot.TargetPart, function(v) State.Aimbot.TargetPart = v end)
addToggle(pCom, "Show FOV", State.Aimbot.ShowFOV, function(v) State.Aimbot.ShowFOV = v end)
addToggle(pCom, "Rainbow FOV", State.Aimbot.RainbowFOV, function(v) State.Aimbot.RainbowFOV = v end)
addToggle(pCom, "Vis Check", State.Aimbot.VisibleCheck, function(v) State.Aimbot.VisibleCheck = v end)
addStepSlider(pCom, "FOV Radius", 60, 420, 20, State.Aimbot.FOV, "px", function(v) State.Aimbot.FOV = v end)
addStepSlider(pCom, "Smoothness", 20, 100, 20, State.Aimbot.Smoothness, "%", function(v) State.Aimbot.Smoothness = v end)
addToggle(pCom, "Hitbox (Risky)", State.Hitbox.Enabled, function(v) State.Hitbox.Enabled = v end)
addStepSlider(pCom, "Hitbox Size", 2, 16, 1, State.Hitbox.Size, "st", function(v) State.Hitbox.Size = v end)

local pWor = PagesMap["World"]
addStepSlider(pWor, "Time of Day", 0, 24, 2, math.floor(Lighting.ClockTime), "h", function(v) Lighting.ClockTime = v end)
addToggle(pWor, "Global Shadows", Lighting.GlobalShadows, function(v) Lighting.GlobalShadows = v end)

local pCfg = PagesMap["Configs"]
local centerBtn = New("TextButton", {Parent = pCfg, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row, TextColor3 = T.White, Font = T.Bold, TextSize = 12, Text = "Center Menu"}, {Corner(6)})
centerBtn.Activated:Connect(function() Holder.Position = UDim2.fromScale(.5, .5); updateMobileScale() end)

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
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType.MouseButton1 then
			activeInput = input; dragStart = input.Position; startPos = target.Position; moved = false
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if input == activeInput and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType.MouseMovement) then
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

--==================== DEEP SCAN ENGINE ====================--
local Slots = {}
for i = 1, 24 do
	local box = New("Frame", {Parent = ESPContainer, BackgroundTransparency = 1, Visible = false})
	local st = Stroke(State.ESP.Color, 1.5, 0); if st and box then st.Parent = box end
	local info = Label({Parent = ESPContainer, Size = UDim2.fromOffset(220, 18), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Bold, TextSize = 12, TextStrokeTransparency = .25, Visible = false})
	local item = Label({Parent = ESPContainer, Size = UDim2.fromOffset(240, 16), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Medium, TextSize = 11, TextStrokeTransparency = .25, Visible = false})
	Slots[i] = {Box = box, Stroke = st, Info = info, Item = item}
end

local function isSameTeam(player)
	if not player or player == LocalPlayer then return false end
	if LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then return true end
	return false
end

local function collectTargets(filterMode)
	local list = {}
	local seen = {}
	local myChar = LocalPlayer.Character

	for _, player in ipairs(Players:GetPlayers()) do
		if player ~= LocalPlayer then
			local char = player.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			local root = char and (char:FindFirstChild("HumanoidRootPart") or char:FindFirstChild("Head"))
			if char and hum and root and root:IsA("BasePart") and hum.Health > 0 then
				local okTeam = (filterMode == "All") or (not isSameTeam(player))
				if okTeam then
					seen[char] = true
					table.insert(list, {Name = player.DisplayName, Model = char, Root = root, Head = char:FindFirstChild("Head") or root, Team = player.Team})
				end
			end
		end
	end

	-- สแกนเสริมใน Workspace เผื่อเกมเก็บโมเดลผู้เล่น/บอทแยกจาก player.Character
	for _, obj in ipairs(Workspace:GetDescendants()) do
		if obj:IsA("Model") and obj ~= myChar and not seen[obj] then
			local hum = obj:FindFirstChildOfClass("Humanoid")
			if hum and hum.Health > 0 then
				local root = obj:FindFirstChild("HumanoidRootPart") or obj:FindFirstChild("Torso") or obj:FindFirstChild("UpperTorso")
				local head = obj:FindFirstChild("Head") or root
				if root and root:IsA("BasePart") and head and head:IsA("BasePart") then
					local matchedPlayer = Players:GetPlayerFromCharacter(obj)
					if matchedPlayer ~= LocalPlayer then
						local okTeam = (filterMode == "All") or (not matchedPlayer) or (not isSameTeam(matchedPlayer))
						if okTeam then
							seen[obj] = true
							table.insert(list, {Name = matchedPlayer and matchedPlayer.DisplayName or obj.Name, Model = obj, Root = root, Head = head, Team = matchedPlayer and matchedPlayer.Team})
						end
					end
				end
			end
		end
	end

	return list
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

local function isAimActive()
	if not State.Aimbot.Enabled then return false end
	if State.Aimbot.MobileTrigger == "HoldBtn" then return MobileAimHolding or MobileAimToggled end
	if State.Aimbot.MobileTrigger == "WhileTouch" then return ScreenTouching or MobileAimHolding or MobileAimToggled end
	return true
end

local fovHue = 0
local scanTimer = 0
local cachedTargets = {}

local function frameStep(dt)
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

		scanTimer += dt
		if scanTimer >= 0.35 then
			scanTimer = 0
			cachedTargets = collectTargets(State.ESP.Filter)
		end

		for i, slot in ipairs(Slots) do
			local entry = cachedTargets[i]
			local show = State.ESP.Enabled and entry and entry.Root and entry.Root.Parent
			if not show then
				slot.Box.Visible = false; slot.Info.Visible = false; slot.Item.Visible = false
			else
				local dist = (entry.Root.Position - cam.CFrame.Position).Magnitude
				if State.ESP.LimitDistance and dist > State.ESP.MaxDistance then
					slot.Box.Visible = false; slot.Info.Visible = false; slot.Item.Visible = false
				else
					local rs, onScreen = cam:WorldToViewportPoint(entry.Root.Position)
					local topPt, topOk = cam:WorldToViewportPoint((entry.Head.CFrame * CFrame.new(0, 1.1, 0)).Position)
					local botPt, botOk = cam:WorldToViewportPoint((entry.Root.CFrame * CFrame.new(0, -3.1, 0)).Position)
					if not onScreen or rs.Z <= 0 or not topOk or not botOk then
						slot.Box.Visible = false; slot.Info.Visible = false; slot.Item.Visible = false
					else
						local h = math.clamp(math.abs(topPt.Y - botPt.Y), 16, 420)
						local w = h * .55
						local cx = math.clamp(rs.X, 0, vp.X)
						local cy = math.clamp((topPt.Y + botPt.Y) * .5, 0, vp.Y)

						slot.Box.Visible = State.ESP.Box
						slot.Box.Position = UDim2.fromOffset(cx - w * .5, cy - h * .5)
						slot.Box.Size = UDim2.fromOffset(w, h)
						if slot.Stroke then slot.Stroke.Color = State.ESP.Color end

						slot.Info.Visible = State.ESP.Name
						slot.Info.Position = UDim2.fromOffset(cx - 110, cy - h * .5 - 19)
						slot.Info.Text = string.format("%s [%d]", entry.Name, math.floor(dist))

						local held = nil
						for _, child in ipairs(entry.Model:GetChildren()) do
							if child:IsA("Tool") then held = child.Name; break end
						end
						slot.Item.Visible = State.ESP.Weapon
						slot.Item.Position = UDim2.fromOffset(cx - 120, cy + h * .5 + 3)
						slot.Item.Text = held and ("[" .. held .. "]") or "[Hands]"
						slot.Item.TextColor3 = State.ESP.ItemColor
					end
				end
			end
		end

		if isAimActive() then
			local aimTargets = (State.Aimbot.Filter == State.ESP.Filter) and cachedTargets or collectTargets(State.Aimbot.Filter)
			local bestPart, bestModel, bestDist = nil, nil, State.Aimbot.FOV
			for _, entry in ipairs(aimTargets) do
				local part = entry.Model:FindFirstChild(State.Aimbot.TargetPart)
					or entry.Model:FindFirstChild("UpperTorso")
					or entry.Head
					or entry.Root
				if part and part:IsA("BasePart") then
					local sp, onScreen = cam:WorldToViewportPoint(part.Position)
					if onScreen and sp.Z > 0 then
						local d = (Vector2.new(sp.X, sp.Y) - center).Magnitude
						if d <= bestDist then
							if (not State.Aimbot.VisibleCheck) or isVisible(cam, part, entry.Model) then
								bestDist = d; bestPart = part; bestModel = entry.Model
							end
						end
					end
				end
			end
			if bestPart then
				local cur = cam.CFrame
				local goal = CFrame.lookAt(cur.Position, bestPart.Position)
				if State.Aimbot.Mode == "Hard Lock" then
					cam.CFrame = goal
				else
					local alpha = math.clamp((State.Aimbot.Smoothness / 100) * math.min(dt * 60, 2), .2, 1)
					cam.CFrame = cur:Lerp(goal, alpha)
				end
			end
		end
	end)
end

local bound = pcall(function()
	RunService:BindToRenderStep("SpectraDeepScanLate", Enum.RenderPriority.Last.Value, frameStep)
end)
if not bound then
	RunService.RenderStepped:Connect(frameStep)
end

setVisible(true)
