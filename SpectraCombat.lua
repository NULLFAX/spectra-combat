--[[
	SPECTRA UI + BloxStrike ESP Ceiling Fix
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
		Filter = "Enemy",        -- "Enemy" | "All"
		ScanMode = "PlayersOnly", -- "PlayersOnly" | "Deep"
		LimitDistance = true,
		MaxDistance = 260,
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
		Filter = "Enemy",
		VisibleCheck = false,
		ShowFOV = true,
		RainbowFOV = true,
		FOV = 160,
		Smoothness = 90,
		TargetPart = "Head",
		Mode = "Smooth",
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
Label({Parent = LogoArea, Position = UDim2.fromOffset(12, 30), Size = UDim2.fromOffset(108, 12), Font = T.Medium, TextSize = 9, TextColor3 = T.Sub, Text = "ESP FIX"})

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
	local row = New("TextButton", {Parent = page, Size = UDim2.new(1, 0, 0, 34), BackgroundColor3 = T.Row, Text = "", AutoButtonColor = false}, {Corner(6
