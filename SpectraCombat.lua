--[[
	SPECTRA UI + Combat Suite (LocalScript)
	วางใน StarterPlayer > StarterPlayerScripts
	RightShift หรือปุ่ม SPECTRA มุมจอ = ซ่อน/แสดง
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
local W, H, SIDE = 660, 450, 170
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
		TeamCheck = true,
		VisibleCheck = true,
		HoldRMB = true,
		ShowFOV = true,
		RainbowFOV = true,
		FOV = 140,
		Smoothness = 22, -- 1..100 (%)
		TargetPart = "Head", -- "Head" | "HumanoidRootPart"
	},
	Hitbox = {
		Enabled = false,
		TeamCheck = true,
		Size = 8,
		Transparency = 75, -- 0..100 (%)
	},
}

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
		TextSize = 13, TextXAlignment = Enum.TextXAlignment.Left,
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
local FOVStroke = Stroke(T.White, 2, .1)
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

-- Floating Toggle Button (เปิด/ปิด UI ได้ทั้งบนมือถือและ PC)
local MobileToggle = New("TextButton", {
	Name = "MobileToggle", Parent = Gui,
	Position = UDim2.fromOffset(14, 62),
	Size = UDim2.fromOffset(92, 32),
	BackgroundColor3 = T.Sidebar,
	TextColor3 = T.Text,
	Font = T.Bold,
	TextSize = 11,
	Text = "SPECTRA : ON",
	AutoButtonColor = false,
	Active = true,
	ZIndex = 30,
}, {Corner(8), Stroke(T.Accent, 1.2, .2)})

local ESPContainer = New("Frame", {
	Name = "ESPContainer", Parent = Gui, Size = UDim2.fromScale(1, 1),
	BackgroundTransparency = 1, ZIndex = 4,
})

local Holder = New("Frame", {
	Parent = Gui, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(.5, .5),
	Size = UDim2.fromOffset(W, H), BackgroundTransparency = 1, ZIndex = 20,
})
local Scale = New("UIScale", {Parent = Holder, Scale = .88})

local Shadows = {}
for i = 1, 4 do
	local s = New("Frame", {
		Parent = Holder, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.new(.5, 0, .5, 5),
		Size = UDim2.new(1, i * 9, 1, i * 9), BackgroundColor3 = Color3.new(0, 0, 0),
		BackgroundTransparency = 1, ZIndex = 0,
	}, {Corner(10 + i * 4)})
	Shadows[i] = {s, .76 + i * .055}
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
	Tween(p.frame, .16, {Size = UDim2.fromOffset(p.w, 0), BackgroundTransparency = 1}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	Tween(p.stroke, .16, {Transparency = 1})
	task.delay(.17, function() p.frame:Destroy() end)
end
Blocker.MouseButton1Click:Connect(ClosePopup)

local function OpenPopup(anchor, w, h, build, onClose)
	ClosePopup()
	local s = Scale.Scale
	local rel = (anchor.AbsolutePosition - Main.AbsolutePosition) / s
	local aSize = anchor.AbsoluteSize / s
	local x = math.clamp(rel.X + aSize.X - w, 8, W - w - 8)
	local below = rel.Y + aSize.Y + 4
	local up = below + h > H - 8

	local frame = New("Frame", {
		Parent = Overlay, ZIndex = 2, ClipsDescendants = true,
		AnchorPoint = Vector2.new(0, up and 1 or 0),
		Position = UDim2.fromOffset(x, up and (rel.Y - 4) or below),
		Size = UDim2.fromOffset(w, 0), BackgroundColor3 = T.Panel,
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
	Tween(frame, .3, {Size = UDim2.fromOffset(w, h)})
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
		BackgroundColor3 = T.Row, BackgroundTransparency = 1,
	}, {Corner(5)})
	local lbl = Label({Parent = row, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(.6, 0, 1, 0), Text = text})
	local right = New("Frame", {
		Parent = row, BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, .5),
		Position = UDim2.new(1, -8, .5, 0), Size = UDim2.new(.6, 0, 1, 0),
	})
	New("UIListLayout", {
		Parent = right, FillDirection = Enum.FillDirection.Horizontal,
		HorizontalAlignment = Enum.HorizontalAlignment.Right,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 10),
	})
	row.MouseEnter:Connect(function()
		Tween(row, .2, {BackgroundTransparency = 0})
		Tween(lbl, .2, {Position = UDim2.fromOffset(11, 0)})
	end)
	row.MouseLeave:Connect(function()
		Tween(row, .25, {BackgroundTransparency = 1})
		Tween(lbl, .25, {Position = UDim2.fromOffset(8, 0)})
	end)
	return row, right
end

local function MakeToggle(parent, default, callback)
	local state = default and true or false
	local btn = New("TextButton", {
		Parent = parent, LayoutOrder = 10, AutoButtonColor = false, Text = "",
		Size = UDim2.fromOffset(32, 17), BackgroundColor3 = state and T.Accent or T.Off,
	}, {Corner("full")})
	local st = Stroke(state and T.Accent or T.Stroke, 1, state and .35 or 0); st.Parent = btn
	local knob = New("Frame", {
		Parent = btn, AnchorPoint = Vector2.new(0, .5),
		Position = state and UDim2.new(1, -15, .5, 0) or UDim2.new(0, 2, .5, 0),
		Size = UDim2.fromOffset(13, 13), BackgroundColor3 = state and T.White or T.Sub,
	}, {Corner("full")})

	local function set(v, silent)
		state = v
		Tween(btn, .25, {BackgroundColor3 = v and T.Accent or T.Off})
		Tween(st, .25, {Color = v and T.Accent or T.Stroke, Transparency = v and .35 or 0})
		Tween(knob, .4, {
			Position = v and UDim2.new(1, -15, .5, 0) or UDim2.new(0, 2, .5, 0),
			BackgroundColor3 = v and T.White or T.Sub,
		}, Enum.EasingStyle.Back)
		if not silent and callback then task.spawn(callback, v) end
	end
	btn.MouseButton1Click:Connect(function() set(not state) end)
	return {Set = set, Get = function() return state end}
end

local function MakeGear(parent, callback)
	local b = New("TextButton", {
		Parent = parent, LayoutOrder = 1, AutoButtonColor = false, Text = "",
		BackgroundTransparency = 1, Size = UDim2.fromOffset(16, 16),
	})
	local ic = MakeIcon("gear", b, T.Sub, 15, T.Bg)
	ic.Frame.AnchorPoint = Vector2.new(.5, .5)
	ic.Frame.Position = UDim2.fromScale(.5, .5)
	local rot = 0
	b.MouseEnter:Connect(function()
		ic:SetColor(T.Text, .2); rot += 60
		Tween(ic.Frame, .5, {Rotation = rot})
	end)
	b.MouseLeave:Connect(function() ic:SetColor(T.Sub, .2) end)
	b.MouseButton1Click:Connect(function()
		rot += 180
		Tween(ic.Frame, .6, {Rotation = rot}, Enum.EasingStyle.Back)
		if callback then task.spawn(callback) end
	end)
end

local function MakeSwatch(parent, color, callback)
	local cur = color
	local b = New("TextButton", {
		Parent = parent, LayoutOrder = 2, AutoButtonColor = false, Text = "",
		Size = UDim2.fromOffset(24, 13), BackgroundColor3 = cur,
	}, {Corner(4)})
	local st = Stroke(T.White, 1, .85); st.Parent = b
	b.MouseEnter:Connect(function() Tween(st, .2, {Transparency = .3}) end)
	b.MouseLeave:Connect(function() Tween(st, .2, {Transparency = .85}) end)
	b.MouseButton1Click:Connect(function()
		OpenPopup(b, 128, 53, function(pop, close)
			New("UIGridLayout", {
				Parent = pop, CellSize = UDim2.fromOffset(20, 20),
				CellPadding = UDim2.fromOffset(5, 5), SortOrder = Enum.SortOrder.LayoutOrder,
			})
			for i, c in ipairs(Palette) do
				local cb = New("TextButton", {Parent = pop, LayoutOrder = i, Text = "", AutoButtonColor = false, BackgroundColor3 = c}, {Corner(5)})
				local cs = Stroke(T.White, 1.5, c == cur and 0 or 1); cs.Parent = cb
				cb.MouseButton1Click:Connect(function()
					cur = c
					Tween(b, .3, {BackgroundColor3 = c})
					close()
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
		BackgroundColor3 = T.Panel, BackgroundTransparency = 1,
	}, {Corner(5), New("UIPadding", {PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 4)})})
	local st = Stroke(T.Stroke, 1, 1); st.Parent = b
	New("UIListLayout", {
		Parent = b, FillDirection = Enum.FillDirection.Horizontal,
		VerticalAlignment = Enum.VerticalAlignment.Center,
		SortOrder = Enum.SortOrder.LayoutOrder, Padding = UDim.new(0, 3),
	})
	local txt = Label({
		Parent = b, LayoutOrder = 1, Size = UDim2.fromOffset(0, 22),
		AutomaticSize = Enum.AutomaticSize.X, TextSize = 11, TextColor3 = T.Sub, Text = value,
	})
	local chevHolder = New("Frame", {Parent = b, LayoutOrder = 2, Size = UDim2.fromOffset(14, 14), BackgroundTransparency = 1})
	local chev = MakeIcon("chevron", chevHolder, T.Sub, 14)

	b.MouseButton1Click:Connect(function()
		Tween(chev.Frame, .3, {Rotation = 180}); chev:SetColor(T.Accent, .2)
		OpenPopup(b, math.max(120, b.AbsoluteSize.X), #options * 24 + 8, function(pop, close)
			New("UIListLayout", {Parent = pop, SortOrder = Enum.SortOrder.LayoutOrder})
			for i, opt in ipairs(options) do
				local sel = (opt == value)
				local ob = New("TextButton", {
					Parent = pop, LayoutOrder = i, AutoButtonColor = false, Text = "",
					Size = UDim2.new(1, 0, 0, 24), BackgroundColor3 = T.Row, BackgroundTransparency = 1,
				}, {Corner(4)})
				Label({
					Parent = ob, Position = UDim2.fromOffset(sel and 18 or 10, 0), Size = UDim2.new(1, -12, 1, 0),
					TextSize = 12, Text = opt, TextColor3 = sel and T.Accent or T.Text,
				})
				ob.MouseButton1Click:Connect(function()
					value = opt; txt.Text = opt
					close()
					if callback then task.spawn(callback, opt) end
				end)
			end
		end, function()
			Tween(chev.Frame, .3, {Rotation = 0}); chev:SetColor(T.Sub, .2)
		end)
	end)
	return {Get = function() return value end, Set = function(v) value = v; txt.Text = v end}
end

local function MakeSlider(container, text, min, max, default, suffix, callback, order)
	local row = New("Frame", {
		Parent = container, LayoutOrder = order, Size = UDim2.new(1, 0, 0, 46),
		BackgroundColor3 = T.Row, BackgroundTransparency = 1,
	}, {Corner(5)})
	Label({Parent = row, Position = UDim2.fromOffset(8, 4), Size = UDim2.new(1, -70, 0, 20), Text = text})
	local valLbl = Label({
		Parent = row, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 4),
		Size = UDim2.fromOffset(60, 20), TextXAlignment = Enum.TextXAlignment.Right,
		Font = T.Bold, TextSize = 12, TextColor3 = T.Accent, Text = "",
	})
	local hit = New("TextButton", {
		Parent = row, AutoButtonColor = false, Text = "", BackgroundTransparency = 1,
		Position = UDim2.new(0, 8, 0, 24), Size = UDim2.new(1, -16, 0, 16),
	})
	local track = New("Frame", {
		Parent = hit, AnchorPoint = Vector2.new(0, .5), Position = UDim2.fromScale(0, .5),
		Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = T.Off, BorderSizePixel = 0,
	}, {Corner("full")})
	local fill = New("Frame", {Parent = track, Size = UDim2.fromScale(0, 1), BackgroundColor3 = T.Accent, BorderSizePixel = 0}, {Corner("full")})
	local knob = New("Frame", {
		Parent = track, AnchorPoint = Vector2.new(.5, .5), Position = UDim2.fromScale(0, .5),
		Size = UDim2.fromOffset(12, 12), BackgroundColor3 = T.White,
	}, {Corner("full"), Stroke(T.Accent, 2)})

	local value
	local function set(v, silent)
		v = math.clamp(math.floor(v + .5), min, max)
		if v == value then return end
		value = v
		local p = (v - min) / (max - min)
		Tween(fill, .12, {Size = UDim2.fromScale(p, 1)})
		Tween(knob, .12, {Position = UDim2.fromScale(p, .5)})
		valLbl.Text = tostring(v) .. (suffix or "")
		if not silent and callback then task.spawn(callback, v) end
	end
	set(default or min, true)

	local dragging = false
	local function fromX(x)
		set(min + math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1) * (max - min))
	end
	hit.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch then
			dragging = true
			fromX(i.Position.X)
		end
	end)
	table.insert(Conns, UserInputService.InputChanged:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseMovement or i.UserInputType == Enum.UserInputType.Touch) then
			fromX(i.Position.X)
		end
	end))
	table.insert(Conns, UserInputService.InputEnded:Connect(function(i)
		if dragging and (i.UserInputType == Enum.UserInputType.MouseButton1 or i.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
		end
	end))
	return {Set = set, Get = function() return value end}
end

local function MakeButton(container, text, callback, order)
	local b = New("TextButton", {
		Parent = container, LayoutOrder = order, AutoButtonColor = false, Text = "",
		ClipsDescendants = true, Size = UDim2.new(1, 0, 0, 30), BackgroundColor3 = T.Row,
	}, {Corner(6)})
	local st = Stroke(T.Stroke); st.Parent = b
	Label({
		Parent = b, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center,
		Font = T.Medium, TextSize = 12, Text = text,
	})
	b.MouseButton1Click:Connect(function()
		if callback then task.spawn(callback) end
	end)
end

local function SectionAPI(items)
	local S, n = {}, 0
	local function o() n += 1; return n end
	function S:Toggle(text, default, opt)
		opt = opt or {}
		local _, right = MakeRow(items, text, o())
		local tg = MakeToggle(right, default, opt.Callback)
		if opt.Gear then MakeGear(right, opt.OnGear) end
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
	function S:Holder(height)
		return New("Frame", {Parent = items, LayoutOrder = o(), Size = UDim2.new(1, 0, 0, height), BackgroundTransparency = 1})
	end
	return S
end

--==================== SIDEBAR & SHELL ====================--
local Sidebar = New("Frame", {Parent = Main, Size = UDim2.new(0, SIDE, 1, 0), BackgroundColor3 = T.Sidebar, BorderSizePixel = 0})
New("Frame", {Parent = Sidebar, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 1, 1, 0), BackgroundColor3 = T.Stroke, BorderSizePixel = 0})

local LogoArea = New("Frame", {Parent = Sidebar, Size = UDim2.new(1, 0, 0, 78), BackgroundTransparency = 1, Active = true})
local Logo = New("Frame", {
	Parent = LogoArea, Position = UDim2.fromOffset(14, 16), Size = UDim2.fromOffset(34, 34),
	BackgroundColor3 = T.White,
}, {Corner("full"), New("UIGradient", {Rotation = 45, Color = ColorSequence.new(Color3.fromRGB(255, 75, 105), Color3.fromRGB(140, 12, 36))})})
Seg(Logo, 13.5, 16.5, 17, 3, -65); Seg(Logo, 20.5, 16.5, 17, 3, 65); Seg(Logo, 17, 21, 7, 2.5, 0)
Label({Parent = LogoArea, Position = UDim2.fromOffset(56, 15), Size = UDim2.fromOffset(110, 16), RichText = true, Font = T.Bold, TextSize = 15, Text = '<font color="#EB2646">SPECTRA</font>  UI'})
Label({Parent = LogoArea, Position = UDim2.fromOffset(56, 32), Size = UDim2.fromOffset(110, 10), Font = T.Medium, TextSize = 8, TextColor3 = T.Sub, Text = "COMBAT SUITE"})
New("Frame", {Parent = Sidebar, Position = UDim2.fromOffset(14, 78), Size = UDim2.new(1, -28, 0, 1), BackgroundColor3 = T.Stroke, BorderSizePixel = 0})

local TabHolder = New("Frame", {Parent = Sidebar, Position = UDim2.fromOffset(0, 92), Size = UDim2.new(1, 0, 1, -130), BackgroundTransparency = 1})
local Highlight = New("Frame", {Parent = TabHolder, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(1, -16, 0, 34), BackgroundColor3 = T.Row}, {Corner(6), New("UIGradient", {Transparency = NumberSequence.new(0, .85)})})
local Indicator = New("Frame", {Parent = TabHolder, AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, 7), Size = UDim2.fromOffset(3, 20), BackgroundColor3 = T.Accent, BorderSizePixel = 0, ZIndex = 3}, {Corner(2), Stroke(T.Accent, 2, .7)})

local Content = New("Frame", {Parent = Main, Position = UDim2.fromOffset(SIDE, 0), Size = UDim2.new(1, -SIDE, 1, 0), BackgroundTransparency = 1})
local TopBar = New("Frame", {Parent = Content, Size = UDim2.new(1, 0, 0, 44), BackgroundTransparency = 1, Active = true})
local Title = Label({Parent = TopBar, Position = UDim2.fromOffset(18, 0), Size = UDim2.new(1, -100, 1, 0), Font = T.Bold, TextSize = 15, Text = ""})

local function TopButton(kind, xOff, hoverColor)
	local b = New("TextButton", {
		Parent = TopBar, AnchorPoint = Vector2.new(1, .5), Position = UDim2.new(1, xOff, .5, 0),
		Size = UDim2.fromOffset(26, 26), BackgroundColor3 = hoverColor, BackgroundTransparency = 1,
		Text = "", AutoButtonColor = false,
	}, {Corner(6)})
	local ic = MakeIcon(kind, b, T.Sub, 14)
	ic.Frame.AnchorPoint = Vector2.new(.5, .5); ic.Frame.Position = UDim2.fromScale(.5, .5)
	b.MouseEnter:Connect(function() Tween(b, .2, {BackgroundTransparency = 0}); ic:SetColor(T.White, .2) end)
	b.MouseLeave:Connect(function() Tween(b, .2, {BackgroundTransparency = 1}); ic:SetColor(T.Sub, .2) end)
	return b
end
local CloseBtn = TopButton("close", -12, T.Accent)
local MinBtn   = TopButton("minimize", -42, T.Row)
local Pages = New("Frame", {Parent = Content, Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), BackgroundTransparency = 1})

local Window, Tabs, Current = {}, {}, nil
local function NewColumn(page, side)
	return New("ScrollingFrame", {
		Parent = page,
		Position = side == 1 and UDim2.fromOffset(16, 0) or UDim2.new(.5, 6, 0, 0),
		Size = UDim2.new(.5, -22, 1, -10), BackgroundTransparency = 1, BorderSizePixel = 0,
		ScrollBarThickness = 2, ScrollBarImageColor3 = T.Accent, CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
	}, {New("UIListLayout", {Padding = UDim.new(0, 14), SortOrder = Enum.SortOrder.LayoutOrder}), New("UIPadding", {PaddingRight = UDim.new(0, 6), PaddingBottom = UDim.new(0, 10)})})
end

function Window:Select(tab)
	if Current == tab then return end
	ClosePopup()
	local old = Current; Current = tab
	if old then
		old.Icon:SetColor(T.Sub, .25); Tween(old.Label, .25, {TextColor3 = T.Sub, Position = UDim2.fromOffset(48, 0)})
		old.Page.Visible = false
	end
	tab.Icon:SetColor(T.White, .25); Tween(tab.Label, .25, {TextColor3 = T.White, Position = UDim2.fromOffset(52, 0)})
	local y = (tab.Index - 1) * 38
	Tween(Highlight, .4, {Position = UDim2.fromOffset(8, y)})
	Tween(Indicator, .45, {Position = UDim2.new(1, 0, 0, y + 7)}, Enum.EasingStyle.Back)
	Title.Text = tab.Name
	tab.Page.Visible = true; tab.Page.GroupTransparency = 0
end

function Window:AddTab(name, icon)
	local i = #Tabs + 1
	local btn = New("TextButton", {Parent = TabHolder, AutoButtonColor = false, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, (i - 1) * 38), Size = UDim2.new(1, 0, 0, 34), ZIndex = 2})
	local ic = MakeIcon(icon, btn, T.Sub, 16, T.Sidebar); ic.Frame.AnchorPoint = Vector2.new(0, .5); ic.Frame.Position = UDim2.new(0, 20, .5, 0)
	local lbl = Label({Parent = btn, Position = UDim2.fromOffset(48, 0), Size = UDim2.new(1, -48, 1, 0), Font = T.Medium, TextSize = 13, TextColor3 = T.Sub, Text = name})
	local page = New("CanvasGroup", {Parent = Pages, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false})
	local tab = {Name = name, Button = btn, Icon = ic, Label = lbl, Page = page, Index = i}
	tab.LeftCol, tab.RightCol = NewColumn(page, 1), NewColumn(page, 2)
	function tab:Section(side, title)
		local col = (side == "Right") and tab.RightCol or tab.LeftCol
		local sec = New("Frame", {Parent = col, LayoutOrder = #col:GetChildren(), Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, BackgroundTransparency = 1})
		New("UIListLayout", {Parent = sec, Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder})
		Label({Parent = sec, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 24), Font = T.Medium, TextSize = 12, TextColor3 = T.Sub, Text = title})
		return SectionAPI(sec)
	end
	btn.MouseButton1Click:Connect(function() Window:Select(tab) end)
	table.insert(Tabs, tab)
	if not Current then Window:Select(tab) end
	return tab
end

--==================== DRAG & VISIBILITY ====================--
local function MakeDraggable(handle: GuiObject, target: GuiObject)
	local activeInput: InputObject? = nil
	local dragStart = Vector3.zero
	local startPos = target.Position

	handle.InputBegan:Connect(function(input)
		if activeInput then return end
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			activeInput = input
			dragStart = input.Position
			startPos = target.Position
		end
	end)

	table.insert(Conns, UserInputService.InputChanged:Connect(function(input)
		if input == activeInput and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			local delta = input.Position - dragStart
			target.Position = UDim2.new(
				startPos.X.Scale,
				startPos.X.Offset + delta.X,
				startPos.Y.Scale,
				startPos.Y.Offset + delta.Y
			)
		end
	end))

	table.insert(Conns, UserInputService.InputEnded:Connect(function(input)
		if input == activeInput then
			activeInput = nil
		end
	end))
end

MakeDraggable(LogoArea, Holder)
MakeDraggable(TopBar, Holder)
MakeDraggable(MobileToggle, MobileToggle)

local Visible, Minimized = false, false
local function SetVisible(v)
	Visible = v
	MobileToggle.Text = v and "SPECTRA : ON" or "SPECTRA : OFF"
	if v then
		Holder.Visible = true
		Tween(Scale, .35, {Scale = 1}, Enum.EasingStyle.Back)
		Tween(Main, .22, {GroupTransparency = 0})
		Tween(OutlineStroke, .22, {Transparency = 0})
		for _, s in ipairs(Shadows) do Tween(s[1], .3, {BackgroundTransparency = s[2]}) end
	else
		ClosePopup()
		Tween(Scale, .18, {Scale = .9}, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Tween(Main, .18, {GroupTransparency = 1})
		Tween(OutlineStroke, .18, {Transparency = 1})
		for _, s in ipairs(Shadows) do Tween(s[1], .18, {BackgroundTransparency = 1}) end
		task.delay(.2, function() if not Visible then Holder.Visible = false end end)
	end
end

MobileToggle.MouseButton1Click:Connect(function()
	SetVisible(not Visible)
end)

MinBtn.MouseButton1Click:Connect(function()
	Minimized = not Minimized
	ClosePopup()
	Tween(Holder, .3, {Size = Minimized and UDim2.fromOffset(W, 78) or UDim2.fromOffset(W, H)})
end)
CloseBtn.MouseButton1Click:Connect(function() SetVisible(false) end)

table.insert(Conns, UserInputService.InputBegan:Connect(function(input, gp)
	if gp then return end
	if input.KeyCode == T.ToggleKey then SetVisible(not Visible) end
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
espSec:Toggle("Name & distance", State.ESP.Name, {Callback = function(v) State.ESP.Name = v end})
espSec:Toggle("Held item / Weapon", State.ESP.Weapon, {Color = State.ESP.ItemColor, Callback = function(v) State.ESP.Weapon = v end, OnColor = function(c) State.ESP.ItemColor = c end})
espSec:Toggle("Try backpack items", State.ESP.IncludeBackpack, {Callback = function(v) State.ESP.IncludeBackpack = v end})

local chamsSec = Visuals:Section("Right", "Chams")
chamsSec:Toggle("Highlight chams", State.ESP.Chams, {Color = State.ESP.Color, Callback = function(v) State.ESP.Chams = v end, OnColor = function(c) State.ESP.Color = c end})

local aimSec = Combat:Section("Left", "Aimbot")
aimSec:Toggle("Enabled", State.Aimbot.Enabled, {Callback = function(v) State.Aimbot.Enabled = v end})
aimSec:Toggle("Show FOV circle", State.Aimbot.ShowFOV, {Callback = function(v) State.Aimbot.ShowFOV = v end})
aimSec:Toggle("Rainbow FOV", State.Aimbot.RainbowFOV, {Callback = function(v) State.Aimbot.RainbowFOV = v end})
aimSec:Toggle("Team check", State.Aimbot.TeamCheck, {Callback = function(v) State.Aimbot.TeamCheck = v end})
aimSec:Toggle("Visibility check", State.Aimbot.VisibleCheck, {Callback = function(v) State.Aimbot.VisibleCheck = v end})
aimSec:Toggle("Hold right-click", State.Aimbot.HoldRMB, {Callback = function(v) State.Aimbot.HoldRMB = v end})
aimSec:Dropdown("Target part", {"Head", "HumanoidRootPart"}, State.Aimbot.TargetPart, function(v) State.Aimbot.TargetPart = v end)
aimSec:Slider("FOV radius", 30, 400, State.Aimbot.FOV, "px", function(v) State.Aimbot.FOV = v end)
aimSec:Slider("Smoothness", 5, 100, State.Aimbot.Smoothness, "%", function(v) State.Aimbot.Smoothness = v end)

local hbSec = Combat:Section("Right", "Hitbox Expander")
hbSec:Toggle("Enabled", State.Hitbox.Enabled, {Callback = function(v) State.Hitbox.Enabled = v end})
hbSec:Toggle("Team check", State.Hitbox.TeamCheck, {Callback = function(v) State.Hitbox.TeamCheck = v end})
hbSec:Slider("Size", 2, 24, State.Hitbox.Size, "st", function(v) State.Hitbox.Size = v end)
hbSec:Slider("Transparency", 0, 100, State.Hitbox.Transparency, "%", function(v) State.Hitbox.Transparency = v end)

local env = World:Section("Left", "Environment")
env:Slider("Time of day", 0, 24, math.floor(Lighting.ClockTime), "h", function(v) Lighting.ClockTime = v end)
env:Toggle("Global shadows", Lighting.GlobalShadows, {Callback = function(v) Lighting.GlobalShadows = v end})

local cam = View:Section("Left", "Camera")
cam:Slider("Field of view", 50, 120, 70, "°", function(v)
	local c = Workspace.CurrentCamera
	if c then c.FieldOfView = v end
end)

local cfg = Configs:Section("Left", "Window")
cfg:Button("Center Menu", function()
	Holder.Position = UDim2.fromScale(.5, .5)
	SetVisible(true)
end)

--==================== CORE COMBAT / ESP ENGINE ====================--
type ESPWidgets = {
	Box: Frame,
	BoxStroke: UIStroke,
	Info: TextLabel,
	Item: TextLabel,
	Highlight: Highlight,
}
local ESPMap: { [Player]: ESPWidgets } = {}
local SavedHitboxes: { [BasePart]: { Size: Vector3, Transparency: number, CanCollide: boolean, Massless: boolean } } = {}

local function isEnemy(player: Player, teamCheck: boolean): boolean
	if player == LocalPlayer then return false end
	if teamCheck and LocalPlayer.Team and player.Team and LocalPlayer.Team == player.Team then
		return false
	end
	return true
end

local function getHeldAndBagText(player: Player, char: Model): string
	local held: string? = nil
	for _, child in ipairs(char:GetChildren()) do
		if child:IsA("Tool") then
			held = child.Name
			break
		end
	end

	local bag: { string } = {}
	if State.ESP.IncludeBackpack then
		local ok, bp = pcall(function() return player:FindFirstChildOfClass("Backpack") end)
		if ok and bp then
			for _, item in ipairs(bp:GetChildren()) do
				if item:IsA("Tool") then
					table.insert(bag, item.Name)
				end
			end
		end
	end

	local out = held and ("[" .. held .. "]") or "[Hands]"
	if #bag > 0 then
		out ..= " +" .. tostring(#bag) .. " bag"
	end
	return out
end

local function ensureESP(player: Player): ESPWidgets
	local existing = ESPMap[player]
	if existing then return existing end

	local box = New("Frame", {Parent = ESPContainer, BackgroundTransparency = 1, Visible = false})
	local boxStroke = Stroke(State.ESP.Color, 1.5, 0); boxStroke.Parent = box

	local info = Label({
		Parent = ESPContainer, Size = UDim2.fromOffset(220, 18),
		TextXAlignment = Enum.TextXAlignment.Center, Font = T.Bold, TextSize = 12,
		TextStrokeTransparency = .25, Visible = false,
	})
	local item = Label({
		Parent = ESPContainer, Size = UDim2.fromOffset(240, 16),
		TextXAlignment = Enum.TextXAlignment.Center, Font = T.Medium, TextSize = 11,
		TextStrokeTransparency = .25, Visible = false,
	})
	local hl = Instance.new("Highlight")
	hl.Name = "SpectraHighlight"
	hl.FillTransparency = .7
	hl.OutlineTransparency = 0
	hl.Enabled = false

	local rec = {Box = box, BoxStroke = boxStroke, Info = info, Item = item, Highlight = hl}
	ESPMap[player] = rec
	return rec
end

local function cleanupESP(player: Player)
	local rec = ESPMap[player]
	if not rec then return end
	rec.Box:Destroy()
	rec.Info:Destroy()
	rec.Item:Destroy()
	rec.Highlight:Destroy()
	ESPMap[player] = nil
end

table.insert(Conns, Players.PlayerRemoving:Connect(cleanupESP))

local function restoreHitbox(part: BasePart)
	local saved = SavedHitboxes[part]
	if not saved then return end
	part.Size = saved.Size
	part.Transparency = saved.Transparency
	part.CanCollide = saved.CanCollide
	part.Massless = saved.Massless
	SavedHitboxes[part] = nil
end

local function updateHitboxes()
	for part, _ in pairs(SavedHitboxes) do
		if not part.Parent then
			SavedHitboxes[part] = nil
		end
	end
	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") then
			local active = State.Hitbox.Enabled and isEnemy(player, State.Hitbox.TeamCheck)
			if active then
				if not SavedHitboxes[root] then
					SavedHitboxes[root] = {
						Size = root.Size,
						Transparency = root.Transparency,
						CanCollide = root.CanCollide,
						Massless = root.Massless,
					}
				end
				local s = State.Hitbox.Size
				root.Size = Vector3.new(s, s, s)
				root.Transparency = State.Hitbox.Transparency / 100
				root.CanCollide = false
				root.Massless = true
			else
				restoreHitbox(root)
			end
		end
	end
end

local function isVisible(cam: Camera, targetPart: BasePart, char: Model): boolean
	local origin = cam.CFrame.Position
	local dir = targetPart.Position - origin
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = {LocalPlayer.Character :: Instance, char}
	return Workspace:Raycast(origin, dir, params) == nil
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
			bestDist = dist
			best = part
		end
	end
	return best
end

local fovHue = 0
table.insert(Conns, RunService.RenderStepped:Connect(function(dt)
	local cam = Workspace.CurrentCamera
	if not cam then return end
	local vp = cam.ViewportSize
	local centerPos = Vector2.new(vp.X * .5, vp.Y * .5)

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
			rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false
			rec.Highlight.Enabled = false
			continue
		end

		local dist = (root.Position - cam.CFrame.Position).Magnitude
		if State.ESP.LimitDistance and dist > State.ESP.MaxDistance then
			rec.Box.Visible = false; rec.Info.Visible = false; rec.Item.Visible = false
			rec.Highlight.Enabled = false
			continue
		end

		rec.Highlight.Enabled = State.ESP.Chams
		if State.ESP.Chams then
			rec.Highlight.Adornee = char
			rec.Highlight.Parent = ESPContainer
			rec.Highlight.FillColor = State.ESP.Color
			rec.Highlight.OutlineColor = State.ESP.Color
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

	if State.Aimbot.Enabled then
		local active = (not State.Aimbot.HoldRMB) or UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if active then
			local target = getAimTarget(cam, centerPos)
			if target then
				local cur = cam.CFrame
				local goal = CFrame.lookAt(cur.Position, target.Position)
				local alpha = math.clamp(State.Aimbot.Smoothness / 100, .02, 1)
				cam.CFrame = cur:Lerp(goal, alpha)
			end
		end
	end

	updateHitboxes()
end))

SetVisible(true)
