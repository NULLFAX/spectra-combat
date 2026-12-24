--[[
	SPECTRA UI + Combat Suite (Mobile Edition)
	วางใน StarterPlayer > StarterPlayerScripts
	ปุ่ม SPECTRA มุมจอ / RightShift = ซ่อน/แสดง
]]

local Players          = game:GetService("Players")
local TweenService     = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local RunService       = game:GetService("RunService")
local Lighting         = game:GetService("Lighting")
local Workspace        = game:GetService("Workspace")

local LocalPlayer = Players.LocalPlayer
local PlayerGui   = LocalPlayer:WaitForChild("PlayerGui")

--==================== THEME ====================--
local T = {
	Bg        = Color3.fromRGB(16, 16, 19),
	Sidebar   = Color3.fromRGB(11, 11, 13),
	Panel     = Color3.fromRGB(21, 21, 25),
	Row       = Color3.fromRGB(26, 26, 31),
	Stroke    = Color3.fromRGB(36, 36, 42),
	Accent    = Color3.fromRGB(235, 38, 70),
	AccentDim = Color3.fromRGB(105, 16, 32),
	Text      = Color3.fromRGB(236, 236, 240),
	Sub       = Color3.fromRGB(135, 135, 146),
	Dim       = Color3.fromRGB(70, 70, 80),
	Off       = Color3.fromRGB(42, 42, 49),
	White     = Color3.new(1, 1, 1),
	Font      = Enum.Font.Gotham,
	Medium    = Enum.Font.GothamMedium,
	Bold      = Enum.Font.GothamBold,
	ToggleKey = Enum.KeyCode.RightShift,
}
local W, H, SIDE = 520, 310, 126
local Conns = {}

--==================== RUNTIME STATE ====================--
local State = {
	ESP = {
		Enabled = false,
		TeamCheck = true,
		LimitDistance = true,
		MaxDistance = 600,
		Box = true,
		Name = true,
		Weapon = true,
		IncludeBackpack = false,
		Chams = true,
		Color = Color3.fromRGB(235, 38, 70),
		ItemColor = Color3.fromRGB(255, 200, 50),
	},
	Aimbot = {
		Enabled = false,
		MobileTrigger = "Always", -- "Always" | "HoldBtn" | "WhileTouch"
		TeamCheck = true,
		VisibleCheck = false,
		ShowFOV = true,
		RainbowFOV = true,
		FOV = 145,
		Smoothness = 75,     -- 1..100 (%)
		TargetPart = "Head", -- "Head" | "HumanoidRootPart"
		Mode = "Smooth",     -- "Smooth" | "Hard Lock"
	},
	Hitbox = {
		Enabled = false,
		TeamCheck = true,
		Size = 8,
		Transparency = 75, -- 0..100 (%)
	},
}

local MobileAimHolding = false
local MobileAimToggled = false
local ScreenTouching = false

--==================== UTILS ====================--
local function New(class, props, children)
	local obj = Instance.new(class)
	local parent
	for k, v in pairs(props or {}) do
		if k == "Parent" then parent = v else obj[k] = v end
	end
	for _, c in ipairs(children or {}) do c.Parent = obj end
	if parent then obj.Parent = parent end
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

local function Tween(obj, t, goal, style, dir, delay)
	local tw = TweenService:Create(obj, TweenInfo.new(t, style or Enum.EasingStyle.Quint,
		dir or Enum.EasingDirection.Out, 0, false, delay or 0), goal)
	tw:Play()
	return tw
end

local function Label(props)
	local base = {
		BackgroundTransparency = 1, Font = T.Font, TextColor3 = T.Text,
		TextSize = 12, TextXAlignment = Enum.TextXAlignment.Left,
	}
	for k, v in pairs(props) do base[k] = v end
	return New("TextLabel", base)
end

local function Seg(parent, x, y, w, h, rot, color)
	return New("Frame", {
		Parent = parent, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromOffset(x, y),
		Size = UDim2.fromOffset(w, h), Rotation = rot or 0,
		BackgroundColor3 = color or T.White, BorderSizePixel = 0,
	}, {Corner(2)})
end

--==================== ICONS ====================--
local function MakeIcon(kind, parent, color, size, bg)
	local holder = New("Frame", {
		Name = "Icon_" .. kind, Parent = parent, BackgroundTransparency = 1,
		Size = UDim2.fromOffset(18, 18),
	})
	if size and size ~= 18 then New("UIScale", {Parent = holder, Scale = size / 18}) end

	local parts = {}
	local function line(x, y, w, h, rot)
		local f = Seg(holder, x, y, w, h, rot, color)
		table.insert(parts, {f, "BackgroundColor3"})
		return f
	end
	local function ring(x, y, w, h, th, rad)
		local f = New("Frame", {
			Parent = holder, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromOffset(x, y),
			Size = UDim2.fromOffset(w, h), BackgroundTransparency = 1,
		})
		New("UICorner", {Parent = f, CornerRadius = rad or UDim.new(1, 0)})
		local s = New("UIStroke", {Parent = f, Color = color, Thickness = th or 1.5})
		table.insert(parts, {s, "Color"})
		return f
	end
	local function dot(x, y, d)
		local f = line(x, y, d, d)
		f.UICorner.CornerRadius = UDim.new(1, 0)
		return f
	end
	local function knob(x, y, d)
		local f = ring(x, y, d, d, 1.5)
		f.BackgroundTransparency = 0
		f.BackgroundColor3 = bg or T.Sidebar
		return f
	end

	if kind == "eye" then
		ring(9, 9, 16, 10, 1.5); dot(9, 9, 4)
	elseif kind == "combat" then
		ring(9, 9, 11, 11, 1.5)
		line(9, 1.5, 1.5, 4); line(9, 16.5, 1.5, 4)
		line(1.5, 9, 4, 1.5); line(16.5, 9, 4, 1.5)
		dot(9, 9, 2.5)
	elseif kind == "world" then
		ring(9, 9, 16, 16, 1.5); ring(9, 9, 7, 16, 1.2); line(9, 9, 16, 1.2)
	elseif kind == "view" then
		ring(9, 7.5, 16, 11, 1.5, UDim.new(0, 2)); line(9, 13.8, 1.5, 3); line(9, 15.8, 8, 1.5)
	elseif kind == "configs" then
		for _, y in ipairs({4, 9, 14}) do line(9, y, 16, 1.5) end
		knob(5, 4, 5); knob(12.5, 9, 5); knob(7, 14, 5)
	elseif kind == "gear" then
		for i = 0, 7 do
			local a = math.rad(i * 45)
			line(9 + math.cos(a) * 6.3, 9 + math.sin(a) * 6.3, 3, 3.5, i * 45 + 90)
		end
		local r = ring(9, 9, 10, 10, 2.2)
		r.BackgroundTransparency = 0
		r.BackgroundColor3 = bg or T.Bg
	elseif kind == "close" then
		line(9, 9, 14, 1.8, 45); line(9, 9, 14, 1.8, -45)
	elseif kind == "minimize" then
		line(9, 9, 12, 1.8)
	elseif kind == "chevron" then
		line(7, 8, 6.2, 1.6, 45); line(11, 8, 6.2, 1.6, -45)
	end

	local obj = {Frame = holder}
	function obj:SetColor(c, t)
		for _, p in ipairs(parts) do
			if t then Tween(p[1], t, {[p[2]] = c}) else p[1][p[2]] = c end
		end
	end
	return obj
end

--==================== ROOT ====================--
local Old = PlayerGui:FindFirstChild("SpectraUI")
if Old then Old:Destroy() end

local Gui = New("ScreenGui", {
	Name = "SpectraUI", ResetOnSpawn = false, IgnoreGuiInset = true,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui,
})

-- FOV Circle (ล็อกตรงกลางจอ + ไฟรุ้ง)
local FOVRing = New("Frame", {
	Name = "FOVRing", Parent = Gui,
	AnchorPoint = Vector2.new(.5, .5),
	Position = UDim2.fromScale(.5, .5),
	Size = UDim2.fromOffset(State.Aimbot.FOV * 2, State.Aimbot.FOV * 2),
	BackgroundTransparency = 1, Visible = false, ZIndex = 10,
}, {Corner("full")})
local FOVStroke = Stroke(T.White, 2.2, .05)
FOVStroke.Parent = FOVRing
local FOVRainbow = New("UIGradient", {
	Parent = FOVStroke,
	Rotation = 0,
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

-- Mobile Floating Menu Button
local MobileToggle = New("TextButton", {
	Name = "MobileToggle", Parent = Gui,
	Position = UDim2.fromOffset(12, 68),
	Size = UDim2.fromOffset(92, 32),
	BackgroundColor3 = T.Sidebar, TextColor3 = T.Text,
	Font = T.Bold, TextSize = 11, Text = "MENU : ON",
	AutoButtonColor = false, Active = true, ZIndex = 30,
}, {Corner(8), Stroke(T.Accent, 1.2, .2)})

-- Mobile Aim Lock Button (สำหรับกดค้าง / แตะสลับล็อกเป้า)
local AimPad = New("TextButton", {
	Name = "AimPad", Parent = Gui,
	AnchorPoint = Vector2.new(1, .5),
	Position = UDim2.new(1, -18, .55, 0),
	Size = UDim2.fromOffset(68, 68),
	BackgroundColor3 = T.Sidebar, BackgroundTransparency = .15,
	TextColor3 = T.Text, Font = T.Bold, TextSize = 11,
	Text = "AIM\nOFF", AutoButtonColor = false, Active = true, ZIndex = 30,
}, {Corner("full"), Stroke(T.Stroke, 2, .1)})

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
	if not cam then return end
	local vp = cam.ViewportSize
	local sx = (vp.X - 24) / W
	local sy = (vp.Y - 24) / H
	Scale.Scale = math.clamp(math.min(sx, sy, 1), .55, 1)
end
updateMobileScale()
table.insert(Conns, Workspace:GetPropertyChangedSignal("CurrentCamera"):Connect(updateMobileScale))

local Shadows = {}
for i = 1, 3 do
	local s = New("Frame", {
		Parent = Holder, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, 0, .5, 4),
		Size = UDim2.new(1, i * 7, 1, i * 7), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1, ZIndex = 0,
	}, {Corner(10 + i * 3)})
	Shadows[i] = {s, .78 + i * .06}
end

local Main = New("CanvasGroup", {
	Parent = Holder, Size = UDim2.fromScale(1, 1), BackgroundColor3 = T.Bg,
	GroupTransparency = 1, ZIndex = 1,
}, {Corner(8)})

local Outline = New("Frame", {Parent = Holder, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 5}, {Corner(8)})
local OutlineStroke = Stroke(T.Stroke, 1, 1); OutlineStroke.Parent = Outline

--==================== POPUP SYSTEM ====================--
local Overlay = New("Frame", {Parent = Main, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, ZIndex = 50})
local Blocker = New("TextButton", {
	Parent = Overlay, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1,
	Text = "", Visible = false, ZIndex = 1,
})
local ActivePopup

local function ClosePopup()
	if not ActivePopup then return end
	local p = ActivePopup; ActivePopup = nil
	Blocker.Visible = false
	if p.onClose then p.onClose() end
	p.frame:Destroy()
end
Blocker.MouseButton1Click:Connect(ClosePopup)

local function OpenPopup(anchor, w, h, build, onClose)
	ClosePopup()
	local s = Scale.Scale
	local rel = (anchor.AbsolutePosition - Main.AbsolutePosition) / s
	local aSize = anchor.AbsoluteSize / s
	local x = math.clamp(rel.X + aSize.X - w, 6, W - w - 6)
	local below = rel.Y + aSize.Y + 4
	local up = below + h > H - 6

	local frame = New("Frame", {
		Parent = Overlay, ZIndex = 2, ClipsDescendants = true,
		AnchorPoint = Vector2.new(0, up and 1 or 0),
		Position = UDim2.fromOffset(x, up and (rel.Y - 4) or below),
		Size = UDim2.fromOffset(w, h), BackgroundColor3 = T.Panel,
	}, {
		Corner(6),
		New("UIPadding", {
			PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4),
			PaddingLeft = UDim.new(0, 4), PaddingRight = UDim.new(0, 4),
		}),
	})
	local st = Stroke(T.Stroke); st.Parent = frame
	build(frame, ClosePopup)
	Blocker.Visible = true
	ActivePopup = {frame = frame, w = w, onClose = onClose, stroke = st}
end

--==================== COMPONENTS ====================--
local Palette = {
	T.Accent, Color3.fromRGB(0, 220, 255), Color3.fromRGB(50, 120, 255), Color3.fromRGB(60, 220, 120),
	Color3.fromRGB(255, 200, 50), Color3.fromRGB(255, 130, 40), Color3.fromRGB(160, 80, 255),
	Color3.fromRGB(255, 90, 200), Color3.fromRGB(240, 240, 240), Color3.fromRGB(110, 110, 120),
}

local function MakeRow(parent, text, order, height)
	local row = New("Frame", {
		Parent = parent, LayoutOrder = order, Size = UDim2.new(1, 0, 0, height or 30),
		BackgroundColor3 = T.Row, BackgroundTransparency = .25,
	}, {Corner(5)})
	Label({Parent = row, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(.58, 0, 1, 0), Text = text})
	local right = New("Frame", {
		Parent = row, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, .5),
		Position = UDim2.new(1, -6, .5, 0), Size = UDim2.new(.56, 0, 1, 0),
	})
	New("UIListLayout", {
		Parent = right, FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 8),
	})
	return row, right
end

local function MakeToggle(parent, default, callback)
	local state = default and true or false
	local btn = New("TextButton", {
		Parent = parent, LayoutOrder = 10, AutoButtonColor = false, Text = "",
		Size = UDim2.fromOffset(34, 18), BackgroundColor3 = state and T.Accent or T.Off,
	}, {Corner("full")})
	local st = Stroke(state and T.Accent or T.Stroke, 1, state and .35 or 0); st.Parent = btn
	local knob = New("Frame", {
		Parent = btn, AnchorPoint = Vector2.new(0, .5),
		Position = state and UDim2.new(1, -16, .5, 0) or UDim2.new(0, 2, .5, 0),
		Size = UDim2.fromOffset(14, 14), BackgroundColor3 = state and T.White or T.Sub,
	}, {Corner("full")})

	local function set(v, silent)
		state = v
		btn.BackgroundColor3 = v and T.Accent or T.Off
		st.Color = v and T.Accent or T.Stroke
		knob.Position = v and UDim2.new(1, -16, .5, 0) or UDim2.new(0, 2, .5, 0)
		knob.BackgroundColor3 = v and T.White or T.Sub
		if not silent and callback then task.spawn(callback, v) end
	end
	btn.MouseButton1Click:Connect(function() set(not state) end)
	return {Set = set, Get = function() return state end}
end

local function MakeSwatch(parent, color, callback)
	local cur = color
	local b = New("TextButton", {
		Parent = parent, LayoutOrder = 2, AutoButtonColor = false, Text = "",
		Size = UDim2.fromOffset(22, 14), BackgroundColor3 = cur,
	}, {Corner(4), Stroke(T.White, 1, .75)})
	b.MouseButton1Click:Connect(function()
		OpenPopup(b, 128, 53, function(pop, close)
			New("UIGridLayout", {
				Parent = pop, CellSize = UDim2.fromOffset(20, 20),
				CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder,
			})
			for i, c in ipairs(Palette) do
				local cb = New("TextButton", {Parent = pop, LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = c}, {Corner(5)})
				cb.MouseButton1Click:Connect(function()
					cur = c; b.BackgroundColor3 = c; close()
					if callback then task.spawn(callback, c) end
				end)
			end
		end)
	end)
end

local function MakeDropdown(parent, options, default, callback)
	local value = default or options[1]
	local b = New("TextButton", {
		Parent = parent, LayoutOrder = 5, AutoButtonColor = false, Text = "",
		Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X,
		BackgroundColor3 = T.Panel,
	}, {Corner(5), Stroke(T.Stroke, 1, .2), New("UIPadding", {PaddingLeft = UDim.new(0, 7), PaddingRight = UDim.new(0, 5)})})
	local txt = Label({Parent = b, Size = UDim2.fromOffset(0, 22), AutomaticSize = Enum.AutomaticSize.X, TextSize = 11, TextColor3 = T.Text, Text = value})
	b.MouseButton1Click:Connect(function()
		OpenPopup(b, math.max(116, b.AbsoluteSize.X), #options * 26 + 8, function(pop, close)
			New("UIListLayout", {Parent = pop, SortOrder = Enum.SortOrder.LayoutOrder})
			for i, opt in ipairs(options) do
				local ob = New("TextButton", {Parent = pop, LayoutOrder = i, AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 26), BackgroundColor3 = T.Row, BackgroundTransparency = .3}, {Corner(4)})
				Label({Parent = ob, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -12, 1, 0), TextSize = 12, Text = opt, TextColor3 = (opt == value) and T.Accent or T.Text})
				ob.MouseButton1Click:Connect(function()
					value = opt; txt.Text = opt; close()
					if callback then task.spawn(callback, opt) end
				end)
			end
		end)
	end)
	return {Get = function() return value end, Set = function(v) value = v; txt.Text = v end}
end

local function MakeSlider(container, text, min, max, default, suffix, callback, order)
	local row = New("Frame", {Parent = container, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 44), BackgroundColor3 = T.Row, BackgroundTransparency = .25}, {Corner(5)})
	Label({Parent = row, Position = UDim2.fromOffset(8, 3), Size = UDim2.new(1, -66, 0, 18), Text = text})
	local valLbl = Label({Parent = row, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 3), Size = UDim2.fromOffset(58, 18), TextXAlignment = Enum.TextXAlignment.Right, Font = T.Bold, TextSize = 11, TextColor3 = T.Accent, Text = ""})
	local hit = New("TextButton", {Parent = row, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Position = UDim2.new(0, 8, 0, 22), Size = UDim2.new(1, -16, 0, 18)})
	local track = New("Frame", {Parent = hit, AnchorPoint = Vector2.new(0, .5), Position = UDim2.fromScale(0, .5), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = T.Off, BorderSizePixel = 0}, {Corner("full")})
	local fill = New("Frame", {Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent, BorderSizePixel = 0}, {Corner("full")})
	local knob = New("Frame", {Parent = track, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(0, .5), Size = UDim2.fromOffset(14, 14), BackgroundColor3 = T.White}, {Corner("full"), Stroke(T.Accent, 2)})

	local value
	local function set(v, silent)
		v = math.clamp(math.floor(v + .5), min, max)
		if v == value then return end
		value = v
		local p = (v - min) / (max - min)
		fill.Size = UDim2.fromScale(p, 1)
		knob.Position = UDim2.fromScale(p, .5)
		valLbl.Text = tostring(v) .. (suffix or "")
		if not silent and callback then task.spawn(callback, v) end
	end
	set(default or min, true)

	local dragging = false
	local function fromX(x)
		set(min + math.clamp((x - track.AbsolutePosition.X) / math.max(track.AbsoluteSize.X, 1), 0, 1) * (max - min))
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = true; fromX(i.Position.X)
		end
	end)
	table.insert(Conns, UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseMovement) then
			fromX(i.Position.X)
		end
	end))
	table.insert(Conns, UserInputService.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			dragging = false
		end
	end))
	return {Set = set, Get = function() return value end}
end

local function MakeButton(container, text, callback, order)
	local b = New("TextButton", {Parent = container, LayoutOrder = order, AutoButtonColor = false, Text = "", Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.Row}, {Corner(6), Stroke(T.Stroke)})
	Label({Parent = b, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Medium, TextSize = 12, Text = text})
	b.MouseButton1Click:Connect(function() if callback then task.spawn(callback) end end)
end

local function SectionAPI(items)
	local S, n = {}, 0
	local function o() n += 1; return n end
	function S:Toggle(text, default, opt)
		opt = opt or {}
		local _, right = MakeRow(items, text, o())
		local tg = MakeToggle(right, default, opt.Callback)
		if opt.Color then MakeSwatch(right, opt.Color, opt.OnColor) end
		return tg
	end
	function S:Dropdown(text, list, default, cb)
		local _, right = MakeRow(items, text, o())
		return MakeDropdown(right, list, default, cb)
	end
	function S:Slider(text, min, max, def, suffix, cb)
		return MakeSlider(items, text, min, max, def, suffix, cb, o())
	end
	function S:Button(text, cb) return MakeButton(items, text, cb, o()) end
	return S
end

--==================== SIDEBAR & SHELL ====================--
local Sidebar = New("Frame", {Parent = Main, Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0})
New("Frame", {Parent = Sidebar, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = T.Stroke, BorderSizePixel = 0})

local LogoArea = New("Frame", {Parent = Sidebar, Size = UDim2.new(1, 0, 0, 56), BackgroundTransparency = 1, Active = true})
local Logo = New("Frame", {Parent = LogoArea, Position = UDim2.fromOffset(10, 12), Size = UDim2.fromOffset(30, 30), BackgroundColor3 = T.White}, {Corner("full"), New("UIGradient", {Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 75, 105), Color3.fromRGB(140, 12, 36))})})
Seg(Logo, 12, 14.5, 14, 2.5, -65); Seg(Logo, 18, 14.5, 14, 2.5, 65); Seg(Logo, 15, 18.5, 6, 2.2, 0)
Label({Parent = LogoArea, Position = UDim2.fromOffset(46, 13), Size = UDim2.fromOffset(78, 15), RichText = true, Font = T.Bold, TextSize = 13, Text = '<font color="#EB2646">SPECTRA</font>'})
Label({Parent = LogoArea, Position = UDim2.fromOffset(46, 28), Size = UDim2.fromOffset(78, 11), Font = T.Medium, TextSize = 8, TextColor3 = T.Sub, Text = "MOBILE"})

local TabHolder = New("Frame", {Parent = Sidebar, Position = UDim2.fromOffset(0, 62), Size = UDim2.new(1, 0, 1, -68), BackgroundTransparency = 1})
local Highlight = New("Frame", {Parent = TabHolder, Position = UDim2.fromOffset(6, 0), Size = UDim2.new(1, -12, 0, 34), BackgroundColor3 = T.Row}, {Corner(6)})
local Indicator = New("Frame", {Parent = TabHolder, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 7), Size = UDim2.fromOffset(3, 20), BackgroundColor3 = T.Accent, BorderSizePixel = 0, ZIndex = 3}, {Corner(2)})

local Content = New("Frame", {Parent = Main, Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 1, 0), BackgroundTransparency = 1})
local TopBar = New("Frame", {Parent = Content, Size = UDim2.new(1, 0, 0, 40), BackgroundTransparency = 1, Active = true})
local Title = Label({Parent = TopBar, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -86, 1, 0), Font = T.Bold, TextSize = 14, Text = ""})

local function TopButton(kind, xOff, hoverColor)
	local b = New("TextButton", {Parent = TopBar, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, xOff, .5, 0), Size = UDim2.fromOffset(26, 26), BackgroundColor3 = hoverColor, BackgroundTransparency = 1, Text = "", AutoButtonColor = false}, {Corner(6)})
	local ic = MakeIcon(kind, b, T.Sub, 14)
	ic.Frame.AnchorPoint = Vector2.new(.5, .5); ic.Frame.Position = UDim2.fromScale(.5, .5)
	return b
end
local CloseBtn = TopButton("close", -10, T.Accent)
local MinBtn   = TopButton("minimize", -40, T.Row)
local Pages = New("Frame", {Parent = Content, Position = UDim2.fromOffset(0, 40), Size = UDim2.new(1, 0, 1, -40), BackgroundTransparency = 1})

local Window, Tabs, Current = {}, {}, nil
local function NewColumn(page, side)
	return New("ScrollingFrame", {
		Parent = page,
		Position = side == 1 and UDim2.fromOffset(10, 0) or UDim2.new(.5, 4, 0, 0),
		Size = UDim2.new(.5, -14, 1, -8), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {New("UIListLayout", {Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder}), New("UIPadding", {PaddingBottom = UDim.new(0, 8)})})
end

function Window:Select(tab)
	if Current == tab then return end
	ClosePopup()
	local old = Current; Current = tab
	if old then old.Icon:SetColor(T.Sub); old.Label.TextColor3 = T.Sub; old.Page.Visible = false end
	tab.Icon:SetColor(T.White); tab.Label.TextColor3 = T.White
	local y = (tab.Index - 1) * 38
	Highlight.Position = UDim2.fromOffset(6, y)
	Indicator.Position = UDim2.new(1, 0, 0, y + 7)
	Title.Text = tab.Name
	tab.Page.Visible = true
end

function Window:AddTab(name, icon)
	local i = #Tabs + 1
	local btn = New("TextButton", {Parent = TabHolder, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, (i - 1) * 38), Size = UDim2.new(1, 0, 0, 34), ZIndex = 2})
	local ic = MakeIcon(icon, btn, T.Sub, 15, T.Sidebar); ic.Frame.AnchorPoint = Vector2.new(0, .5); ic.Frame.Position = UDim2.new(0, 14, .5, 0)
	local lbl = Label({Parent = btn, Position = UDim2.fromOffset(38, 0), Size = UDim2.new(1, -38, 1, 0), Font = T.Medium, TextSize = 12, TextColor3 = T.Sub, Text = name})
	local page = New("Frame", {Parent = Pages, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false})
	local tab = {Name = name, Button = btn, Icon = ic, Label = lbl, Page = page, Index = i}
	tab.LeftCol, tab.RightCol = NewColumn(page, 1), NewColumn(page, 2)
	function tab:Section(side, title)
		local col = (side == "Right") and tab.RightCol or tab.LeftCol
		local sec = New("Frame", {Parent = col, LayoutOrder = #col:GetChildren(), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
		New("UIListLayout", {Parent = sec, Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})
		Label({Parent = sec, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 20), Font = T.Bold, TextSize = 11, TextColor3 = T.Sub, Text = title})
		return SectionAPI(sec)
	end
	btn.MouseButton1Click:Connect(function() Window:Select(tab) end)
	table.insert(Tabs, tab)
	if not Current then Window:Select(tab) end
	return tab
end

--==================== DRAG & VISIBILITY ====================--
local function MakeDraggable(handle: GuiObject, target: GuiObject, onTap: (() -> ())?)
	local activeInput: InputObject? = nil
	local dragStart = Vector3.zero
	local startPos = target.Position
	local moved = false

	handle.InputBegan:Connect(function(input)
		if activeInput then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeInput = input; dragStart = input.Position; startPos = target.Position; moved = false
		end
	end)
	table.insert(Conns, UserInputService.InputChanged:Connect(function(input)
		if input == activeInput and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 7 then moved = true end
			target.Position = UDim2.new(startPos.X.Scale, startPos.X.Offset + delta.X, startPos.Y.Scale, startPos.Y.Offset + delta.Y)
		end
	end))
	table.insert(Conns, UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then
			local wasTap = not moved
			activeInput = nil
			if wasTap and onTap then onTap() end
		end
	end))
end

MakeDraggable(LogoArea, Holder)
MakeDraggable(TopBar, Holder)
MakeDraggable(MobileToggle, MobileToggle, function() SetVisible(not Visible) end)
MakeDraggable(AimPad, AimPad, function()
	MobileAimToggled = not MobileAimToggled
	AimPad.Text = MobileAimToggled and "AIM\nON" or "AIM\nOFF"
	AimPad.BackgroundColor3 = MobileAimToggled and T.Accent or T.Sidebar
end)
AimPad.InputBegan:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		MobileAimHolding = true
	end
end)
table.insert(Conns, UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
		MobileAimHolding = false
	end
end))

table.insert(Conns, UserInputService.TouchStarted:Connect(function(_, gp)
	if not gp then ScreenTouching = true end
end))
table.insert(Conns, UserInputService.TouchEnded:Connect(function()
	ScreenTouching = false
end))

local Visible, Minimized = false, false
function SetVisible(v)
	Visible = v
	MobileToggle.Text = v and "MENU : ON" or "MENU : OFF"
	if v then
		Holder.Visible = true
		Scale.Scale = 1
		Main.GroupTransparency = 0
		OutlineStroke.Transparency = 0
		for _, s in ipairs(Shadows) do s[1].BackgroundTransparency = s[2] end
	else
		ClosePopup()
		Holder.Visible = false
	end
end

MinBtn.MouseButton1Click:Connect(function()
	Minimized = not Minimized
	ClosePopup()
	Holder.Size = Minimized and UDim2.fromOffset(W, 56) or UDim2.fromOffset(W, H)
end)
CloseBtn.MouseButton1Click:Connect(function() SetVisible(false) end)
table.insert(Conns, UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == T.ToggleKey then SetVisible(not Visible) end
end))

--==================== TABS & CONTROLS ====================--
local Visuals = Window:AddTab("Visuals", "eye")
local Combat  = Window:AddTab("Combat", "combat")
local World   = Window:AddTab("World", "world")
local View    = Window:AddTab("View", "view")
local Configs = Window:AddTab("Configs", "configs")

local espSec = Visuals:Section("Left", "Player ESP")
espSec:Toggle("Enabled", State.ESP.Enabled, {Color = State.ESP.Color, Callback = function(v) State.ESP.Enabled = v end, OnColor = function(c) State.ESP.Color = c end})
espSec:Toggle("Team check", State.ESP.TeamCheck, {Callback = function(v) State.ESP.TeamCheck = v end})
espSec:Toggle("Limit distance", State.ESP.LimitDistance, {Callback = function(v) State.ESP.LimitDistance = v end})
espSec:Slider("Max distance", 100, 1500, State.ESP.MaxDistance, "m", function(v) State.ESP.MaxDistance = v end)
espSec:Toggle("Box", State.ESP.Box, {Callback = function(v) State.ESP.Box = v end})
espSec:Toggle("Name & dist", State.ESP.Name, {Callback = function(v) State.ESP.Name = v end})
espSec:Toggle("Held item", State.ESP.Weapon, {Color = State.ESP.ItemColor, Callback = function(v) State.ESP.Weapon = v end, OnColor = function(c) State.ESP.ItemColor = c end})
espSec:Toggle("Bag items", State.ESP.IncludeBackpack, {Callback = function(v) State.ESP.IncludeBackpack = v end})

local chamsSec = Visuals:Section("Right", "Chams")
chamsSec:Toggle("Highlight", State.ESP.Chams, {Color = State.ESP.Color, Callback = function(v) State.ESP.Chams = v end, OnColor = function(c) State.ESP.Color = c end})

local aimSec = Combat:Section("Left", "Aimbot")
aimSec:Toggle("Enabled", State.Aimbot.Enabled, {Callback = function(v) State.Aimbot.Enabled = v end})
aimSec:Dropdown("Trigger", {"Always", "HoldBtn", "WhileTouch"}, State.Aimbot.MobileTrigger, function(v) State.Aimbot.MobileTrigger = v end)
aimSec:Dropdown("Lock mode", {"Smooth", "Hard Lock"}, State.Aimbot.Mode, function(v) State.Aimbot.Mode = v end)
aimSec:Toggle("Show FOV", State.Aimbot.ShowFOV, {Callback = function(v) State.Aimbot.ShowFOV = v end})
aimSec:Toggle("Rainbow FOV", State.Aimbot.RainbowFOV, {Callback = function(v) State.Aimbot.RainbowFOV = v end})
aimSec:Toggle("Team check", State.Aimbot.TeamCheck, {Callback = function(v) State.Aimbot.TeamCheck = v end})
aimSec:Toggle("Vis check", State.Aimbot.VisibleCheck, {Callback = function(v) State.Aimbot.VisibleCheck = v end})
aimSec:Dropdown("Target", {"Head", "HumanoidRootPart"}, State.Aimbot.TargetPart, function(v) State.Aimbot.TargetPart = v end)
aimSec:Slider("FOV radius", 40, 320, State.Aimbot.FOV, "px", function(v) State.Aimbot.FOV = v end)
aimSec:Slider("Smoothness", 10, 100, State.Aimbot.Smoothness, "%", function(v) State.Aimbot.Smoothness = v end)

local hbSec = Combat:Section("Right", "Hitbox")
hbSec:Toggle("Enabled", State.Hitbox.Enabled, {Callback = function(v) State.Hitbox.Enabled = v end})
hbSec:Toggle("Team check", State.Hitbox.TeamCheck, {Callback = function(v) State.Hitbox.TeamCheck = v end})
hbSec:Slider("Size", 2, 24, State.Hitbox.Size, "st", function(v) State.Hitbox.Size = v end)
hbSec:Slider("Transparency", 0, 100, State.Hitbox.Transparency, "%", function(v) State.Hitbox.Transparency = v end)

local env = World:Section("Left", "Environment")
env:Slider("Time", 0, 24, math.floor(Lighting.ClockTime), "h", function(v) Lighting.ClockTime = v end)
env:Toggle("Shadows", Lighting.GlobalShadows, {Callback = function(v) Lighting.GlobalShadows = v end})

local cam = View:Section("Left", "Camera")
cam:Slider("FOV", 50, 120, 70, "°", function(v)
	local c = Workspace.CurrentCamera
	if c then c.FieldOfView = v end
end)

local cfg = Configs:Section("Left", "Layout")
cfg:Button("Center Menu", function() Holder.Position = UDim2.fromScale(.5, .5); SetVisible(true) end)
cfg:Button("Reset AimPad", function() AimPad.Position = UDim2.new(1, -18, .55, 0) end)

--==================== CORE COMBAT / ESP ENGINE ====================--
type ESPWidgets = {Box: Frame, BoxStroke: UIStroke, Info: TextLabel, Item: TextLabel, Highlight: Highlight}
local ESPMap: { [Player]: ESPWidgets } = {}
local SavedHitboxes: { [BasePart]: { Size: Vector3, Transparency: number, CanCollide: boolean, Massless: boolean } } = {}

local function isEnemy(player: Player, teamCheck: boolean): boolean
	if player == LocalPlayer then return false end
	if teamCheck and LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then return false end
	return true
end

local function getHeldAndBagText(player: Player, char: Model): string
	local held: string? = nil
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") then held = child.Name; break end
	end
	local bagCount = 0
	if State.ESP.IncludeBackpack then
		local ok, bp = pcall(function() return player:FindFirstChildOfClass("Backpack") end)
		if ok and bp then
			for _, item in ipairs(bp:GetChildren()) do
				if item:IsA("Tool") then bagCount += 1 end
			end
		end
	end
	local out = held and ("[" .. held .. "]") or "[Hands]"
	if bagCount > 0 then out ..= " +" .. tostring(bagCount) .. " bag" end
	return out
end

local function ensureESP(player: Player): ESPWidgets
	local existing = ESPMap[player]
	if existing then return existing end
	local box = New("Frame", {Parent = ESPContainer, BackgroundTransparency = 1, Visible = false})
	local boxStroke = Stroke(State.ESP.Color, 1.5, 0); boxStroke.Parent = box
	local info = Label({Parent = ESPContainer, Size = UDim2.fromOffset(220, 18), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Bold, TextSize = 12, TextStrokeTransparency = .25, Visible = false})
	local item = Label({Parent = ESPContainer, Size = UDim2.fromOffset(240, 16), TextXAlignment = Enum.TextXAlignment.Center, Font = T.Medium, TextSize = 11, TextStrokeTransparency = .25, Visible = false})
	local hl = Instance.new("Highlight"); hl.Name = "SpectraHighlight"; hl.FillTransparency = .7; hl.OutlineTransparency = 0; hl.Enabled = false
	local rec = {Box = box, BoxStroke = boxStroke, Info = info, Item = item, Highlight = hl}
	ESPMap[player] = rec
	return rec
end

local function cleanupESP(player: Player)
	local rec = ESPMap[player]
	if not rec then return end
	rec.Box:Destroy(); rec.Info:Destroy(); rec.Item:Destroy(); rec.Highlight:Destroy()
	ESPMap[player] = nil
end
table.insert(Conns, Players.PlayerRemoving:Connect(cleanupESP))

local function restoreHitbox(part: BasePart)
	local saved = SavedHitboxes[part]
	if not saved then return end
	part.Size = saved.Size; part.Transparency = saved.Transparency; part.CanCollide = saved.CanCollide; part.Massless = saved.Massless
	SavedHitboxes[part] = nil
end

local function updateHitboxes()
	for part, _ in pairs(SavedHitboxes) do
		if not part.Parent then SavedHitboxes[part] = nil end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			if State.Hitbox.Enabled and isEnemy(player, State.Hitbox.TeamCheck) then
				if not SavedHitboxes[root] then
					SavedHitboxes[root] = {Size = root.Size, Transparency = root.Transparency, CanCollide = root.CanCollide, Massless = root.Massless}
				end
				local s = State.Hitbox.Size
				root.Size = Vector3.new(s, s, s)
				root.Transparency = State.Hitbox.Transparency / 100
				root.CanCollide = false; root.Massless = true
			else
				restoreHitbox(root)
			end
		end
	end
end

local function isVisible(cam: Camera, targetPart: BasePart, char: Model): boolean
	local origin = cam.CFrame.Position
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {LocalPlayer.Character :: Instance, char}
	return Workspace:Raycast(origin, targetPart.Position - origin, params) == nil
end

local function getAimTarget(cam: Camera, centerPos: Vector2): BasePart?
	local best: BasePart? = nil
	local bestDist = State.Aimbot.FOV
	for _, player in ipairs(Players:GetPlayers()) do
		if not isEnemy(player, State.Aimbot.TeamCheck) then continue end
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if not char or not hum or hum.Health <= 0 then continue end
		local part = char:FindFirstChild(State.Aimbot.TargetPart) or char:FindFirstChild("HumanoidRootPart")
		if not part or not part:IsA("BasePart") then continue end
		local screenPos, onScreen = cam:WorldToViewportPoint(part.Position)
		if not onScreen then continue end
		local dist = (Vector2.new(screenPos.X, screenPos.Y) - centerPos).Magnitude
		if dist <= bestDist then
			if State.Aimbot.VisibleCheck and not isVisible(cam, part, char) then continue end
			bestDist = dist; best = part
		end
	end
	return best
end

local function isMobileAimActive(): boolean
	if not State.Aimbot.Enabled then return false end
	if State.Aimbot.MobileTrigger == "HoldBtn" then
		return MobileAimHolding or MobileAimToggled
	elseif State.Aimbot.MobileTrigger == "WhileTouch" then
		return ScreenTouching or MobileAimHolding or MobileAimToggled
	end
	return true
end

local fovHue = 0
local function frameStep(dt: number)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local centerPos = Vector2.new(vp.X * .5, vp.Y * .5)

	AimPad.Visible = State.Aimbot.Enabled and (State.Aimbot.MobileTrigger ~= "Always")
	FOVRing.Visible = State.Aimbot.Enabled and State.Aimbot.ShowFOV
	FOVRing.Position = UDim2.fromScale(.5, .5)
	FOVRing.Size = UDim2.fromOffset(State.Aimbot.FOV * 2, State.Aimbot.FOV * 2)
	if FOVRing.Visible then
		if State.Aimbot.RainbowFOV then
			fovHue = (fovHue + dt * .45) % 1
			FOVRainbow.Rotation = fovHue * 360
			FOVStroke.Color = T.White
		else
			FOVRainbow.Rotation = 0
			FOVStroke.Color = State.ESP.Color
		end
	end

	for _, player in ipairs(Players:GetPlayers()) do
		local rec = ensureESP(player)
		local char = player.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		local root = char and char:FindFirstChild("HumanoidRootPart")

		if not State.ESP.Enabled or not char or not hum or not root or not root:IsA("BasePart") or hum.Health <= 0 or not isEnemy(player, State.ESP.TeamCheck) then
			rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false; rec.Highlight.Enabled = false
			continue
		end
		local dist = (root.Position - cam.CFrame.Position).Magnitude
		if State.ESP.LimitDistance and dist > State.ESP.MaxDistance then
			rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false; rec.Highlight.Enabled = false
			continue
		end
		rec.Highlight.Enabled = State.ESP.Chams
		if State.ESP.Chams then
			rec.Highlight.Adornee = char; rec.Highlight.Parent = ESPContainer
			rec.Highlight.FillColor = State.ESP.Color; rec.Highlight.OutlineColor = State.ESP.Color
		end
		local rootScreen, onScreen = cam:WorldToViewportPoint(root.Position)
		if not onScreen then
			rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false
			continue
		end
		local topY = cam:WorldToViewportPoint((root.CFrame * CFrame.new(0, 3.1, 0)).Position).Y
		local botY = cam:WorldToViewportPoint((root.CFrame * CFrame.new(0, -3.4, 0)).Position).Y
		local h = math.max(math.abs(topY - botY), 18)
		local w = h * .58

		rec.Box.Visible = State.ESP.Box
		rec.Box.Position = UDim2.fromOffset(rootScreen.X - w * .5, topY)
		rec.Box.Size = UDim2.fromOffset(w, h)
		rec.BoxStroke.Color = State.ESP.Color

		rec.Info.Visible = State.ESP.Name
		rec.Info.Position = UDim2.fromOffset(rootScreen.X - 110, topY - 19)
		rec.Info.Text = string.format("%s [%d]", player.DisplayName, math.floor(dist))

		rec.Item.Visible = State.ESP.Weapon
		rec.Item.Position = UDim2.fromOffset(rootScreen.X - 120, botY + 3)
		rec.Item.Text = getHeldAndBagText(player, char)
		rec.Item.TextColor3 = State.ESP.ItemColor
	end

	if isMobileAimActive() then
		local target = getAimTarget(cam, centerPos)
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

	updateHitboxes()
end

local boundOk = pcall(function()
	RunService:BindToRenderStep("SpectraMobileFrameStep", Enum.RenderPriority.Camera.Value + 1, frameStep)
end)
if not boundOk then
	table.insert(Conns, RunService.RenderStepped:Connect(frameStep))
end

SetVisible(true)
