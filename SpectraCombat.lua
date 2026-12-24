-- แทนที่บล็อก DRAG & VISIBILITY เดิมใน SpectraCombat.lua ด้วยชุดนี้
local lastToggleClock = 0

local function MakeDraggable(handle: GuiObject, target: GuiObject, onTap: (() -> ())?)
	local activeInput: InputObject? = nil
	local dragStart = Vector3.zero
	local startPos = target.Position
	local moved = false

	handle.InputBegan:Connect(function(input)
		if activeInput then return end
		if input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseButton1 then
			activeInput = input
			dragStart = input.Position
			startPos = target.Position
			moved = false
		end
	end)

	table.insert(Conns, UserInputService.InputChanged:Connect(function(input)
		if input == activeInput and (input.UserInputType == Enum.UserInputType.Touch or input.UserInputType == Enum.UserInputType.MouseMovement) then
			local delta = input.Position - dragStart
			if delta.Magnitude > 10 then
				moved = true
			end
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
	end))
end

MakeDraggable(LogoArea, Holder)
MakeDraggable(TopBar, Holder)

local Visible, Minimized = false, false
function SetVisible(v)
	Visible = v
	MobileToggle.Text = v and "MENU : ON" or "MENU : OFF"
	MobileToggle.BackgroundColor3 = v and T.Sidebar or T.Panel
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

MakeDraggable(MobileToggle, MobileToggle, function()
	SetVisible(not Visible)
end)
MobileToggle.Activated:Connect(function()
	local now = os.clock()
	if now - lastToggleClock > 0.18 then
		lastToggleClock = now
		SetVisible(not Visible)
	end
end)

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

MinBtn.Activated:Connect(function()
	Minimized = not Minimized
	ClosePopup()
	Holder.Size = Minimized and UDim2.fromOffset(W, 56) or UDim2.fromOffset(W, H)
end)
CloseBtn.Activated:Connect(function()
	SetVisible(false)
end)
table.insert(Conns, UserInputService.InputBegan:Connect(function(input, gp)
	if not gp and input.KeyCode == T.ToggleKey then SetVisible(not Visible) end
end))
