



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local HttpService = game:GetService("HttpService")
local StarterGui = game:GetService("StarterGui")
local ContentProvider = game:GetService("ContentProvider")
local GuiService = game:GetService("GuiService")

local Options = require(ReplicatedStorage:WaitForChild("CharacterOptions"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local THEME = UIStyle.Current()
local Remotes = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Character")
local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera

local FONT, FONT_BOLD = THEME.Font, THEME.Bold
local BLACK = Color3.new(0, 0, 0)
local WHITE = Color3.new(1, 1, 1)
local NATURAL_SWATCH = Color3.fromRGB(92, 61, 36)
local BODY_VIEW = { Height = 0.9, Distance = 6.8 }
local LEGS_VIEW = { Height = -1.7, Distance = 5, Tilt = 0.35 }
local HEAD_VIEW = { Height = -0.1, Distance = 3.6 }

local LEFT = {
	{ Title = "Skin Tone", Key = "Skin", Kind = "Swatch" },
	{ Title = "Head", Key = "Head", Field = "Name", Focus = HEAD_VIEW },
	{ Title = "Height", Key = "Height", Kind = "Slider" },
	{ Title = "Build", Key = "Build", Kind = "Slider" },
}
local RIGHT = {
	{ Title = "Shirts", Key = "Shirt", Field = "Id" },
	{ Title = "Pants", Key = "Pants", Field = "Id", Focus = LEGS_VIEW },
	{ Title = "Hair", Key = "Hair", Field = "Id", Focus = HEAD_VIEW },
	{ Title = "Hair Colour", Key = "HairColour", Field = "Hex", Focus = HEAD_VIEW },
	{ Title = "Face", Key = "Face", Kind = "Picture", Field = "Id", Focus = HEAD_VIEW },
	{ Title = "Facial Hair", Key = "FacialHair", Field = "Id", Focus = HEAD_VIEW },
}

local appearance
local started
local gui: ScreenGui?
local hidden = {}
local refreshers = {}
local view = BODY_VIEW
local orbit, dragging = 0, false
local turned: number? = nil
local SHOULDER = 1.6
local touchDrag = false
local cameraCFrame: CFrame?
local connections = {}
local closers: { () -> boolean } = {}
local fit = 1
local lastMouseX: number?
local lastMouseY: number?
local pitch = 0.1
local PITCH_MIN, PITCH_MAX = -0.35, 1.25
local TURN_SPEED = 0.006
local heldFocus: Vector3?

local DRAG_AREA = { Left = 0.265, Right = 0.733, Bottom = 0.86 }
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local KickedOut = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("KickedOut"))
local OthersAway = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("OthersAway"))
local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local PadSlider = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadSlider"))
local RangeSlider = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("RangeSlider"))

local function InDragArea(x: number, y: number): boolean
	local size = Camera.ViewportSize
	return x > size.X * DRAG_AREA.Left and x < size.X * DRAG_AREA.Right and y < size.Y * DRAG_AREA.Bottom
end

local function New(class: string, props, children)
	local instance = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then instance[key] = value end
	end
	for _, child in children or {} do child.Parent = instance end
	instance.Parent = props.Parent
	return instance
end

local function Corner(pixels: number) return New("UICorner", { CornerRadius = UDim.new(0, pixels) }) end

local function Pad(parent: Instance, pixels: number)
	local inset = UDim.new(0, pixels)
	return New("UIPadding", { PaddingLeft = inset, PaddingRight = inset, PaddingTop = inset, PaddingBottom = inset, Parent = parent })
end

local function Text(text: string, size: number, props)
	local label = New("TextLabel", {
		BackgroundTransparency = 1, Text = text, TextColor3 = WHITE, FontFace = FONT, TextSize = size,
		TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd,
	})
	for key, value in props do label[key] = value end
	return label
end

local function RefreshAll()
	for _, refresh in refreshers do refresh() end
end

local function Choose(key: string, value)
	appearance[key] = value
	Remotes.CreatorChange:FireServer(key, value)
	RefreshAll()
end

local function Wear(look)
	for key, field in Options.Fields do
		if (field[1] or Options.Ranges[key]) and look[key] ~= appearance[key] then Choose(key, look[key]) end
	end
end
local function Randomise() Wear(Options.NewLook()) end
local function ResetLooks() Wear(started) end

local function Mark(button: GuiButton, selected: boolean)
	button.BackgroundTransparency = if selected then THEME.Row.Selected else THEME.Row.Transparency
	button:FindFirstChildOfClass("UIStroke").Enabled = selected
end


local function Keep(swatch: GuiObject) swatch:SetAttribute("KeepColour", true) end

local function OptionButton(parent: Instance, text: string, order: number, swatch: Color3?): TextButton
	local button = New("TextButton", {
		Text = "", AutoButtonColor = false, BackgroundColor3 = THEME.Row.Color, BackgroundTransparency = THEME.Row.Transparency,
		Size = UDim2.new(1, 0, 0, 44), LayoutOrder = order, Parent = parent,
	}, { Corner(THEME.Row.Corner), New("UIStroke", { Color = WHITE, Thickness = 1.5, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
	local x = 14
	if swatch then
		Keep(New("Frame", { BackgroundColor3 = swatch, Size = UDim2.fromOffset(22, 22), Position = UDim2.new(0, 12, 0.5, -11), Parent = button }, { Corner(11) }))
		x = 46
	end
	Text(text, 17, { Size = UDim2.new(1, -x - 10, 1, 0), Position = UDim2.fromOffset(x, 0), Parent = button })
	return button
end


local function FillChoices(body: ScrollingFrame, entry)
	local buttons = {}
	if entry.Kind == "Swatch" then
		local grid = New("UIGridLayout", { CellSize = UDim2.new(0.22, 0, 1, 0), CellPadding = UDim2.new(0.035, 0, 0, 10), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
		New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = grid })
		for i, hex in Options.Skin do
			local button = New("TextButton", { Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromHex(hex), LayoutOrder = i, Parent = body },
				{ Corner(THEME.Row.Corner), New("UIStroke", { Color = WHITE, Thickness = 3, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
			Keep(button)
			button.Activated:Connect(function() Choose(entry.Key, hex) end)
			buttons[hex] = button
		end
		Pad(body, 4)
		return function()
			for hex, button in buttons do button:FindFirstChildOfClass("UIStroke").Enabled = appearance.Skin == hex end
		end
	end

	if entry.Kind == "Picture" then
		local grid = New("UIGridLayout", { CellSize = UDim2.new(0.3, 0, 1, 0), CellPadding = UDim2.new(0.035, 0, 0, 8), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
		New("UIAspectRatioConstraint", { AspectRatio = 1, Parent = grid })
		for i, item in Options.Fields[entry.Key][1] do
			local value = item[entry.Field]
			local button = New("ImageButton", { AutoButtonColor = false, Image = "rbxassetid://" .. value, LayoutOrder = i, Parent = body },
				{ Corner(THEME.Row.Corner), New("UIStroke", { Color = WHITE, Thickness = 3, Enabled = false, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) })
			Keep(button)
			button.Activated:Connect(function() Choose(entry.Key, value) end)
			buttons[button] = value
		end
		Pad(body, 4)
		return function()
			for button, value in buttons do
				if appearance.Skin then button.BackgroundColor3 = Color3.fromHex(appearance.Skin) end
				button:FindFirstChildOfClass("UIStroke").Enabled = appearance[entry.Key] == value
			end
		end
	end

	New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder, Parent = body })
	Pad(body, 4)
	for i, item in Options.Fields[entry.Key][1] do
		local value = item[entry.Field]
		local swatch = if entry.Key == "HairColour" then (if value == "Natural" then NATURAL_SWATCH else Color3.fromHex(value)) else nil
		local button = OptionButton(body, item.Name, i, swatch)
		button.Activated:Connect(function() Choose(entry.Key, value) end)
		buttons[button] = value
	end
	return function()
		for button, value in buttons do Mark(button, appearance[entry.Key] == value) end
	end
end


local function FillSlider(body: ScrollingFrame, entry)
	return RangeSlider(body, Options.Ranges[entry.Key], connections, function() return appearance[entry.Key] end, function(value) Choose(entry.Key, value) end)
end


local function CurrentText(entry): string
	local value = appearance[entry.Key]
	if entry.Kind == "Swatch" or value == nil then return "" end
	if entry.Kind == "Slider" then
		local range = Options.Ranges[entry.Key]
		local alpha = (value - range.Min) / (range.Max - range.Min)
		if math.abs(alpha - 0.5) < 0.08 then return "Average" end
		return if alpha < 0.5 then range.Low else range.High
	end
	for _, item in Options.Fields[entry.Key][1] do
		if item[entry.Field] == value then return item.Name end
	end
	return ""
end

local PANEL_WIDTH = 0.246
local NARROW = 260
local LEFT_X, RIGHT_X = 0.0136, 0.7387


local function Panel(title: string, x: number, entries)
	local frame = New("Frame", {
		Size = UDim2.fromScale(PANEL_WIDTH / fit, 0.884 / fit), Position = UDim2.fromScale(x, 0.0576), Parent = gui,
	}, { New("UIScale", { Scale = fit }) })
	UIStyle.Dress(frame, THEME.Panel)
	Text(title, 24, { FontFace = FONT_BOLD, Size = UDim2.new(0.91, 0, 0, 64), Position = UDim2.fromScale(0.045, 0), Parent = frame })
	local list = New("ScrollingFrame", {
		Selectable = false,
		BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(0.91, 0, 1, -80), Position = UDim2.new(0.045, 0, 0, 64),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageTransparency = 0.5, Parent = frame,
	}, { New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }) })
	Pad(list, 4)

	local openSection
	table.insert(closers, function()
		if not openSection then return false end
		openSection.Set(false)
		GuiService.SelectedObject = openSection.Header
		openSection = nil
		view = BODY_VIEW
		return true
	end)
	for order, entry in entries do
		local header = OptionButton(list, entry.Title, order * 2 - 1)
		header.Size = UDim2.new(1, -6, 0, 52)
		local label = header:FindFirstChildOfClass("TextLabel")
		label.TextSize, label.FontFace, label.Size = 19, FONT_BOLD, UDim2.new(0.5, -14, 1, 0)
		local valueLabel = Text("", 16, { TextTransparency = 0.3, TextXAlignment = Enum.TextXAlignment.Right, Size = UDim2.new(0.5, -44, 1, 0), Position = UDim2.new(0.5, 0, 0, 0), Parent = header })
		if Camera.ViewportSize.X * PANEL_WIDTH / fit < NARROW and entry.Kind ~= "Swatch" then
			local left = label.Position.X
			label.Size, label.Position = UDim2.new(1, -left.Offset - 44, 0, 24), UDim2.new(left, UDim.new(0, 5))
			valueLabel.Size, valueLabel.Position = UDim2.new(1, -left.Offset - 44, 0, 20), UDim2.new(left, UDim.new(0, 27))
			valueLabel.TextXAlignment = Enum.TextXAlignment.Left
		end
		local swatch = if entry.Kind == "Swatch" then New("Frame", { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -44, 0.5, 0), Size = UDim2.fromOffset(24, 24), Parent = header },
			{ Corner(THEME.Row.Corner), New("UIStroke", { Color = WHITE, Transparency = 0.5 }) }) else nil
		if swatch then Keep(swatch) end
		local sign = Text("+", 22, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.new(0, 30, 1, 0), Position = UDim2.new(1, -38, 0, 0), Parent = header })
		local body = New("ScrollingFrame", {
			Selectable = false,
			BackgroundTransparency = 1, BorderSizePixel = 0, Visible = false, LayoutOrder = order * 2, Size = UDim2.new(1, -6, 0, 88),
			CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageTransparency = 0.5, Parent = list,
		})
		local refresh = if entry.Kind == "Slider" then FillSlider(body, entry) else FillChoices(body, entry)
		local layout = body:FindFirstChildWhichIsA("UIGridStyleLayout")
		if layout then
			local function Fit() body.Size = UDim2.new(1, -6, 0, math.min(layout.AbsoluteContentSize.Y / fit + 16, 260, math.max(list.AbsoluteWindowSize.Y / fit - 72, 120))) end
			layout:GetPropertyChangedSignal("AbsoluteContentSize"):Connect(Fit)
			Fit()
		end

		local section = { Header = header }
		function section.Set(open: boolean)
			body.Visible = open
			sign.Text = if open then "-" else "+"
			Mark(header, open)
		end
		header.Activated:Connect(function()
			local opening = openSection ~= section
			if openSection then openSection.Set(false) end
			openSection = if opening then section else nil
			section.Set(opening)
			view = if opening then entry.Focus or BODY_VIEW else BODY_VIEW
			if not opening then return end
			task.wait()
			local below = body.AbsolutePosition.Y + body.AbsoluteSize.Y - list.AbsolutePosition.Y - list.AbsoluteWindowSize.Y
			local above = header.AbsolutePosition.Y - list.AbsolutePosition.Y - 4
			if body.Visible and below > 0 then
				game:GetService("TweenService"):Create(list, TweenInfo.new(0.2, Enum.EasingStyle.Quad), { CanvasPosition = list.CanvasPosition + Vector2.new(0, math.min(below + 4, above)) }):Play()
			end
		end)
		refreshers[entry] = function()
			refresh()
			valueLabel.Text = CurrentText(entry)
			if swatch and appearance.Skin then swatch.BackgroundColor3 = Color3.fromHex(appearance.Skin) end
		end
	end
end


local function Photo()
	local shutter = game:GetService("SoundService"):FindFirstChild("CameraShutter")
	if shutter and shutter.SoundId ~= "" then game:GetService("SoundService"):PlayLocalSound(shutter) end
	local white = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundColor3 = WHITE, BorderSizePixel = 0 })
	local flash = New("ScreenGui", { Name = "PhotoFlash", ScreenInsets = Enum.ScreenInsets.None, DisplayOrder = 250, Parent = PlayerGui }, { white })
	game:GetService("TweenService"):Create(white, TweenInfo.new(0.7, Enum.EasingStyle.Quad), { BackgroundTransparency = 1 }):Play()
	game:GetService("Debris"):AddItem(flash, 0.8)
	task.wait(0.45)
end

local function Build()
	fit = math.clamp(math.min(Camera.ViewportSize.X / 1200, Camera.ViewportSize.Y / 600), 0.75, TvSize.Window())
	table.clear(closers)
	gui = New("ScreenGui", { Name = "CharacterCreator", Enabled = false, IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 50, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui })
	Panel("Character Options", LEFT_X, LEFT)
	Panel("Clothing & Hair", RIGHT_X, RIGHT)

	local between = Camera.ViewportSize.X * (RIGHT_X - LEFT_X - PANEL_WIDTH) / fit - 16
	local spawnWidth = math.clamp(between - 2 * (124 + 12), 130, 220)
	local beside = spawnWidth / 2 + 12 + 62
	local spawn = UIStyle.TextButton("Spawn", { TextSize = 22, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(spawnWidth, 52), Position = UDim2.fromScale(0.5, 0.875), Parent = gui })
	New("UIScale", { Scale = fit, Parent = spawn })
	local function SmallButton(text: string, offset: number, onClick)
		local button = UIStyle.TextButton(text, { TextSize = 18, AnchorPoint = Vector2.new(0.5, 0), Size = UDim2.fromOffset(124, 52), Position = UDim2.new(0.5, offset * fit, 0.875, 0), Parent = gui }, true)
		New("UIScale", { Scale = fit, Parent = button })
		UIStyle.Dress(button, THEME.HudBox)
		button.Activated:Connect(onClick)
	end
	SmallButton("Randomise", -beside, Randomise)
	SmallButton("Reset", beside, ResetLooks)
	local hint = New("Frame", { Name = "Hint", AnchorPoint = Vector2.new(0.5, 1), Size = UDim2.fromOffset(240, 40), Position = UDim2.new(0.5, 0, 0.875, -12), Parent = gui }, { New("UIScale", { Scale = fit }) })
	UIStyle.Dress(hint, THEME.HudBox)
	Text(if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "Right stick to look around" else "Drag to look around", 16, { FontFace = FONT_BOLD, TextXAlignment = Enum.TextXAlignment.Center, Size = UDim2.fromScale(1, 1), Parent = hint })
	spawn.Activated:Connect(function()
		if spawn.Active then
			spawn.Active = false
			Photo()
			ScreenFlow.Fade(true, 0.4)
			Remotes.CreatorFinish:FireServer()
			task.wait(8)
			if spawn.Parent and Player:GetAttribute("InCreator") then
				spawn.Active = true
				ScreenFlow.Fade(false, 0.4)
			end
		end
	end)
	RefreshAll()
	require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadMenu"))(gui, "Enabled", function()
		for _, close in closers do if close() then return end end
	end)
	gui.Enabled = true
end

local ALWAYS_SHOWN = { Announcement = true, WarningText = true }
local function HideGui(child: Instance)
	if child:IsA("ScreenGui") and child ~= gui and child.Enabled and not ALWAYS_SHOWN[child.Name] then
		child.Enabled = false
		table.insert(hidden, child)
	end
end


local lastHide = 0
local function HideOthers()
	lastHide = os.clock()

	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, false)
	for _, child in PlayerGui:GetChildren() do
		HideGui(child)
		if child:IsA("Folder") then
			for _, inner in child:GetChildren() do HideGui(inner) end
		end
	end
end

local tagDistance: { [BillboardGui]: number } = {}
local function UpdateCamera(dt: number)
	if os.clock() - lastHide > 0.5 then HideOthers() end
	local character = Player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local head = character and character:FindFirstChild("Head")
	if not (root and head) then return end
	local tag = head:FindFirstChild("NametagGUI")
	if tag and tag.MaxDistance > 0.1 then
		tagDistance[tag] = tag.MaxDistance
		tag.MaxDistance = 0.01
	end
	local mouse = UserInputService:GetMouseLocation()

	if dragging and not touchDrag and lastMouseX then
		orbit -= (mouse.X - lastMouseX) * TURN_SPEED
		pitch = math.clamp(pitch + (mouse.Y - lastMouseY) * TURN_SPEED, PITCH_MIN, PITCH_MAX)
	end
	lastMouseX, lastMouseY = mouse.X, mouse.Y
	local stick = PadSlider.Stick(Enum.KeyCode.Thumbstick2)
	orbit -= stick.X * dt * 2.5
	pitch = math.clamp(pitch - stick.Y * dt * 1.5, PITCH_MIN, PITCH_MAX)
	DragCursor.Hover("CreatorTurn", InDragArea(mouse.X, mouse.Y))
	DragCursor.Grab("CreatorTurn", dragging)
	local focus = if view == HEAD_VIEW then head.Position + Vector3.new(0, view.Height, 0) else root.Position + Vector3.new(0, view.Height, 0)

	if Player:GetAttribute("CreatorApplying") then
		heldFocus = heldFocus or focus
		focus = heldFocus
	else
		heldFocus = nil
	end


	local stand = workspace.CreatorRoom.Stand.CFrame
	turned = if turned then turned + (orbit - turned) * (1 - math.exp(-dt * 8)) else orbit
	local clear = SHOULDER * math.abs(math.sin(turned))
	root.CFrame = CFrame.new(stand.X, root.Position.Y, stand.Z) * stand.Rotation * CFrame.new(0, 0, -clear) * CFrame.Angles(0, -turned, 0)
	local flat = stand.LookVector * Vector3.new(1, 0, 1)
	local facing = (flat.Unit * math.cos(pitch + (view.Tilt or 0)) + Vector3.yAxis * math.sin(pitch + (view.Tilt or 0))) * view.Distance
	local target = CFrame.lookAt(focus + facing, focus)
	cameraCFrame = if cameraCFrame then cameraCFrame:Lerp(target, 1 - math.exp(-dt * 5)) else target
	Camera.CameraType = Enum.CameraType.Scriptable
	Camera.CFrame = cameraCFrame
end

local function Open()
	if gui then return end
	local ok, saved = pcall(HttpService.JSONDecode, HttpService, Player:GetAttribute("CreatorStart") or "")
	appearance = Options.Sanitize(if ok then saved else nil)
	started = table.clone(appearance)
	hidden, refreshers, view, orbit, turned, pitch, cameraCFrame = {}, {}, BODY_VIEW, 0, nil, 0.1, nil
	Build()
	task.spawn(KickedOut.Prepare)
	HideOthers()
	OthersAway.Start(workspace.CreatorRoom.Stand.Position)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Backpack, false)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	table.insert(connections, RunService.RenderStepped:Connect(UpdateCamera))
	table.insert(connections, UserInputService.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		local point = if input.UserInputType == Enum.UserInputType.Touch
			then Vector2.new(input.Position.X, input.Position.Y + GuiService:GetGuiInset().Y)
			else UserInputService:GetMouseLocation()
		if InDragArea(point.X, point.Y) then
			dragging, touchDrag = true, input.UserInputType == Enum.UserInputType.Touch
			local hint = gui and gui:FindFirstChild("Hint")
			if hint then hint.Visible = false end
		end
	end))

	task.spawn(function()
		local folder = ReplicatedStorage:WaitForChild("CreatorPreload", 30)
		if folder then ContentProvider:PreloadAsync(folder:GetDescendants()) end
	end)
	table.insert(connections, UserInputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then dragging = false end
	end))
	table.insert(connections, UserInputService.InputChanged:Connect(function(input)
		if dragging and input.UserInputType == Enum.UserInputType.Touch then
			orbit -= input.Delta.X * TURN_SPEED
			pitch = math.clamp(pitch + input.Delta.Y * TURN_SPEED, PITCH_MIN, PITCH_MAX)
		end
	end))
end

local function Close()
	if not gui then return end
	for _, connection in connections do connection:Disconnect() end
	connections = {}
	gui:Destroy()
	gui = nil
	OthersAway.Stop()
	for _, other in hidden do
		if other.Parent and other:GetAttribute("Wanted") ~= false then other.Enabled = true end
	end
	hidden = {}
	for tag, distance in tagDistance do tag.MaxDistance = distance end
	table.clear(tagDistance)
	StarterGui:SetCoreGuiEnabled(Enum.CoreGuiType.Chat, true)
	Camera.CameraType = Enum.CameraType.Custom
	dragging = false
	DragCursor.Clear("CreatorTurn")
end



local function Update()
	if Player:GetAttribute("InCreator") then
		if Player:GetAttribute("IntroDone") then
			Open()
			ScreenFlow.Fade(false, 1.2)
		elseif gui then
			Close()
		end
	elseif gui then
		local old = Player.Character
		ScreenFlow.SetBlack(true)
		Close()
		local waited = 0
		while (Player.Character == old or not Player.Character) and waited < 10 do waited += task.wait(0.1) end
		local character = Player.Character
		if not (character and character:WaitForChild("HumanoidRootPart", 5)) then
			ScreenFlow.Fade(false, 0.8)
			return
		end
		local ok, err = pcall(KickedOut.Play, character)
		if not ok then
			warn("Kicked out scene failed:", err)
			OthersAway.Stop()
			character.HumanoidRootPart.Anchored = false
			require(Player.PlayerScripts.PlayerModule):GetControls():Enable()
			local left = PlayerGui:FindFirstChild("KickedOut")
			if left then left:Destroy() end
			Camera.CameraType = Enum.CameraType.Custom
			ScreenFlow.HoldHud("KickedOut", false)
			ScreenFlow.Fade(false, 0.4)
		end
	end
end
Player:GetAttributeChangedSignal("InCreator"):Connect(Update)
Player:GetAttributeChangedSignal("IntroDone"):Connect(Update)
Update()
