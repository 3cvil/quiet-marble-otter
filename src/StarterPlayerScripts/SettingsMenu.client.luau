



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local AdminRanks = require(ReplicatedStorage:WaitForChild("AdminRanks"))
local GunCrosshair = require(ReplicatedStorage:WaitForChild("GunCrosshair"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local PadSlider = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadSlider"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local THEME = UIStyle.Current()

local player = Players.LocalPlayer
local FONT, BOLD = THEME.Font, THEME.Bold
local FIELD = Color3.fromRGB(40, 40, 45)
local WHITE, MUTED = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 176)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local SWATCHES = { "FFFFFF", "FF4545", "45E06A", "45C2FF", "FFE045", "F25CE6", "FF9A3C", "000000" }
local TOUCH = UIStyle.Touch()
local PANEL_SIZE = Vector2.new(if TOUCH then 620 else 540, 490)
local TALL = if TOUCH then 44 else 32
local TOP = 86
local PREVIEW = 172

local New = UIStyle.Make
local function Round(radius: number) return New("UICorner", { CornerRadius = UDim.new(0, radius) }) end
local function Edge() return New("UIStroke", { Color = WHITE, Thickness = 1.2, Transparency = 0.82, ApplyStrokeMode = Enum.ApplyStrokeMode.Border }) end
local function Text(props: { [string]: any })
	return UIStyle.Label(props.Text or "", props.TextSize or 15, props)
end
local function Button(text: string, props: { [string]: any }): TextButton
	return UIStyle.TextButton(text, props, true)
end
local function Field(props: { [string]: any })
	props.FontFace = FONT
	props.TextSize = 15
	props.TextColor3 = WHITE
	props.PlaceholderColor3 = MUTED
	props.ClearTextOnFocus = false
	props.TextXAlignment = Enum.TextXAlignment.Left
	local box = New("TextBox", props, { Edge(), New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
	UIStyle.Dress(box, THEME.Small)
	return box
end

local function Choice(button: TextButton): (boolean) -> ()
	local was = false
	return function(on: boolean)
		if on == was then return end
		was = on
		UIStyle.Dress(button, if on then THEME.Button else THEME.Small)
		button.TextColor3 = if on then THEME.Button.TextColor else WHITE
	end
end

local gui = New("ScreenGui", { Name = "SettingsMenu", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 30, Parent = player:WaitForChild("PlayerGui") })

local openButton = New("TextButton", {
	Name = "Open", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 14, 1, -14), Size = UDim2.fromOffset(96, 34),
	FontFace = BOLD, Text = "Settings", TextColor3 = WHITE, TextSize = 16, Parent = gui,
})

local backdrop = New("TextButton", {
	Name = "Backdrop", Size = UDim2.fromScale(1, 1), BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45,
	Text = "", AutoButtonColor = false, Modal = true, Visible = false, Parent = gui,
})
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(backdrop, "Visible")
local panel = New("Frame", {
	Name = "Panel", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(PANEL_SIZE.X, PANEL_SIZE.Y),
	Active = true, Parent = backdrop,
})
UIStyle.Dress(panel, THEME.Panel)
UIStyle.Dress(openButton, THEME.HudBox)
local scale = New("UIScale", { Parent = panel })
local function Fit()
	local view = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(TvSize.Window(), (view.X - 24) / PANEL_SIZE.X)
	panel.Size = UDim2.fromOffset(PANEL_SIZE.X, math.min(PANEL_SIZE.Y, (view.Y - 24) / scale.Scale))
end
Fit()
workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(Fit)
TvSize.Changed(Fit)

Text({ Text = "Settings", TextSize = 22, Position = UDim2.fromOffset(22, 12), Size = UDim2.fromOffset(200, 28), Parent = panel })
local closeButton = Button("X", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -10, 0, 8), Size = UDim2.fromOffset(44, 44), Parent = panel })

local controlsButton = Button("All controls", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -62, 0, 8), Size = UDim2.fromOffset(140, 44), Parent = panel })

local tabs = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(22, TOP - 4 - TALL), Size = UDim2.new(1, -44, 0, TALL), Parent = panel },
	{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, Padding = UDim.new(0, 18), SortOrder = Enum.SortOrder.LayoutOrder }) })
local tabButtons = {}
local pages = { Crosshair = {}, Controls = {}, Graphics = {}, HUD = {}, Style = {} }
local currentTab = "Crosshair"
local function ShowTab(name: string)
	currentTab = name
	for tab, objects in pages do
		for _, object in objects do object.Visible = tab == name end
		tabButtons[tab].TextColor3 = if tab == name then WHITE else MUTED
	end
end
for i, name in { "Crosshair", "Controls", "Graphics", "HUD", "Style" } do
	local button = New("TextButton", {
		BackgroundTransparency = 1, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, TALL), LayoutOrder = i,
		FontFace = BOLD, Text = name, TextSize = 15, TextColor3 = MUTED, Parent = tabs,
	})
	UIStyle.Outline(button)
	button.Activated:Connect(function() ShowTab(name) end)
	tabButtons[name] = button
end



local function Page(name: string, gap: number, right: number, foot: number): ScrollingFrame
	local page = New("ScrollingFrame", {
		BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(14, TOP), Size = UDim2.new(1, -28 - right, 1, -TOP - 10 - foot),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = MUTED,
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = panel,
	}, { New("UIListLayout", { Padding = UDim.new(0, gap), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 8), PaddingRight = UDim.new(0, 13), PaddingTop = UDim.new(0, 4), PaddingBottom = UDim.new(0, 4) }) })
	table.insert(pages[name], page)
	return page
end
local column = Page("Crosshair", 10, PREVIEW + 24, 0)

local refreshers = {}
local rows = 0
local rowParent = column
local function Row(title: string, height: number)
	rows += 1
	local row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, height), LayoutOrder = rows, Parent = rowParent })
	Text({ Text = title, FontFace = BOLD, Size = UDim2.new(1, -90, 0, 18), Parent = row })
	local value = Text({ FontFace = BOLD, TextColor3 = MUTED, TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(90, 18), Text = "", Parent = row })
	return row, value
end


do
	local row = Row("Style", 20 + 2 * (TALL + 4))
	local buttons = {}
	for i, style in PlayerSettings.CrosshairStyles do
		local col, line = (i - 1) % 3, (i - 1) // 3
		local button = Button(style, { TextSize = 13, Position = UDim2.new(col / 3, col * 2, 0, 24 + line * (TALL + 4)), Size = UDim2.new(1 / 3, -4, 0, TALL), Parent = row })
		buttons[style] = Choice(button)
		button.Activated:Connect(function()
			PlayerSettings.Set("CrosshairStyle", style)
			PlayerSettings.Set("CrosshairImage", 0)
		end)
	end
	table.insert(refreshers, function()
		local current = if PlayerSettings.Get("CrosshairImage") > 0 then nil else PlayerSettings.Get("CrosshairStyle")
		for style, pick in buttons do pick(style == current) end
	end)
end


do
	local row = Row("Image", 24 + TALL)
	local box = Field({ Position = UDim2.fromOffset(0, 24), Size = UDim2.new(1, 0, 0, TALL), PlaceholderText = "Image ID", Text = "", Parent = row })

	box.FocusLost:Connect(function(enterPressed)
		if enterPressed then
			PlayerSettings.Set("CrosshairImage", tonumber(box.Text:match("%d+")) or 0)
		end
		box.Text = if PlayerSettings.Get("CrosshairImage") > 0 then tostring(PlayerSettings.Get("CrosshairImage")) else ""
	end)
	table.insert(refreshers, function()
		if box:IsFocused() then return end
		local id = PlayerSettings.Get("CrosshairImage")
		box.Text = if id > 0 then tostring(id) else ""
	end)
end

local function Slider(title: string, key: string, min: number, max: number, step: number, show: (number) -> string)
	local row, value = Row(title, 40)
	local track = New("Frame", { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 6), BackgroundColor3 = FIELD, Parent = row }, { Round(3) })
	local fill = New("Frame", { BackgroundColor3 = WHITE, Size = UDim2.fromScale(0, 1), Parent = track }, { Round(3) })
	local knob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0, 0.5), Size = UDim2.fromOffset(16, 16), BackgroundColor3 = WHITE, Parent = track }, { Round(8) })
	local hit = New("TextButton", { BackgroundTransparency = 1, Text = "", Position = UDim2.fromOffset(-8, 11), Size = UDim2.new(1, 16, 0, 44), Parent = row })
	DragCursor.Watch(hit)
	local ring = player.PlayerGui.SelectionImageObject
	if ring then
		ring = ring:Clone()
		ring.Position, ring.Size = UDim2.fromOffset(0, 11), UDim2.new(1, 0, 1, -22)
		hit.SelectionImageObject = ring
	end
	local dragging = false
	local function SetFrom(x: number)
		local alpha = math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)
		PlayerSettings.Set(key, math.round((min + alpha * (max - min)) / step) * step)
	end
	local nudge = math.max(step, (max - min) / 40)
	PadSlider.Watch(hit, function(push)
		local v = math.clamp(PlayerSettings.Get(key) + push * nudge, min, max)
		PlayerSettings.Set(key, math.round(v / step) * step)
	end)
	local function Take(x: number)
		dragging = true
		DragCursor.Grab("SettingsSlider", true)
		SetFrom(x)
	end

	local finger: InputObject?, from = nil, Vector3.zero
	hit.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 then
			Take(input.Position.X)
		elseif input.UserInputType == Enum.UserInputType.Touch then
			finger, from = input, input.Position
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if finger and input == finger then
			local by = input.Position - from
			if math.max(math.abs(by.X), math.abs(by.Y)) < 6 then return end
			finger = nil
			if math.abs(by.X) > math.abs(by.Y) then Take(input.Position.X) end
		elseif dragging and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			SetFrom(input.Position.X)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if finger and input == finger then
			finger = nil
			SetFrom(input.Position.X)
		elseif dragging and (input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch) then
			dragging = false
			DragCursor.Grab("SettingsSlider", false)
		end
	end)
	table.insert(refreshers, function()
		local v = PlayerSettings.Get(key)
		local alpha = (v - min) / (max - min)
		fill.Size = UDim2.fromScale(alpha, 1)
		knob.Position = UDim2.fromScale(alpha, 0.5)
		value.Text = show(v)
	end)
end

local function Pixels(v: number): string
	return if v > 0 then `+{v} px` else `{v} px`
end

Slider("Size", "CrosshairSize", 0.5, 3, 0.05, function(v) return string.format("%.2fx", v) end)

do
	local row = Row("Colour", if TOUCH then 120 else 54)
	local side = if TOUCH then 44 else 24
	local dots = {}
	for i, hex in SWATCHES do
		local swatch = New("TextButton", {
			Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.fromHex(hex),
			Position = UDim2.fromOffset((i - 1) * (side + if TOUCH then 4 else 3), 26), Size = UDim2.fromOffset(side, side), Parent = row,
		}, { Round(4), Edge() })
		swatch:SetAttribute("KeepColour", true)
		dots[hex] = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(8, 8), Visible = false,
			BackgroundColor3 = if hex == "000000" then WHITE else Color3.new(), Parent = swatch }, { Round(4) })
		swatch.Activated:Connect(function() PlayerSettings.Set("CrosshairColour", hex) end)
	end
	local box = Field({ AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 0, 0, if TOUCH then 76 else 24), Size = UDim2.fromOffset(if TOUCH then 92 else 68, if TOUCH then 44 else 28), PlaceholderText = "Hex", Text = "", Parent = row })
	box.FocusLost:Connect(function()
		local hex = box.Text:gsub("#", ""):match("^%s*(%x%x%x%x%x%x)%s*$")
		if hex then PlayerSettings.Set("CrosshairColour", hex) end
		box.Text = PlayerSettings.Get("CrosshairColour")
	end)
	table.insert(refreshers, function()
		local current = PlayerSettings.Get("CrosshairColour")
		for hex, dot in dots do dot.Visible = hex == current end
		if not box:IsFocused() then box.Text = current end
	end)
end

Slider("Left / right", "CrosshairOffsetX", -100, 100, 1, Pixels)
Slider("Up / down", "CrosshairOffsetY", -100, 100, 1, Pixels)


local preview = New("Frame", {
	AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, TOP + 4), Size = UDim2.fromOffset(PREVIEW, PREVIEW),
	BackgroundColor3 = WHITE, ClipsDescendants = true, Parent = panel,
}, {
	Round(4), Edge(),
	New("UIGradient", { Rotation = 90, Color = ColorSequence.new(Color3.fromRGB(128, 132, 136), Color3.fromRGB(56, 58, 62)) }),
})
local mouseDot = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(5, 5), BackgroundColor3 = Color3.new(), ZIndex = 3, Parent = preview }, { Round(3) })
local reticle = GunCrosshair.NewReticle(preview)
table.insert(pages.Crosshair, preview)
local resetButton = Button("Reset", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -22, 0, TOP + 4 + PREVIEW + 8), Size = UDim2.fromOffset(PREVIEW, TALL), Parent = panel })
resetButton.Activated:Connect(function() PlayerSettings.Reset("Crosshair") end)
table.insert(pages.Crosshair, resetButton)



local controls = Page("Controls", 6, 0, TALL + 8)
local listening: string? = nil


local function Listen(id: string?)
	listening = id
	if id then
		player:SetAttribute("BindingKey", true)
	else
		task.delay(0.1, function() if not listening then player:SetAttribute("BindingKey", nil) end end)
	end
end
local keyButtons = {}
local function KeyButtonText(id: string): string
	return if listening == id then "Press a key" else PlayerSettings.KeyLabel(id)
end
rowParent = controls
local function Times(v: number): string return string.format("%.2fx", v) end
Slider("Look sensitivity", "MouseSensitivity", 0.1, 3, 0.05, Times)
Slider("Aiming sensitivity", "AimSensitivity", 0.1, 3, 0.05, Times)
Slider("Camera shake", "CameraMotion", 0, 1, 0.05, function(v) return if v == 0 then "Off" else string.format("%d%%", math.round(v * 100)) end)
Slider("Car camera distance", "CarCamera", 0.5, 4, 0.05, function(v) return string.format("%d%%", math.round(v * 100)) end)
Slider("Music volume", "MusicVolume", 0, 3, 0.05, function(v) return string.format("%d%%", math.round(v * 100)) end)
Slider("Others' music", "MusicOthers", 0, 1, 0.05, function(v) return if v == 0 then "Off" else string.format("%d%%", math.round(v * 100)) end)
Slider("Menu sounds", "MenuSounds", 0, 1, 0.05, function(v) return if v == 0 then "Off" else string.format("%d%%", math.round(v * 100)) end)

local function ButtonRow(title: string, order: number): (Frame, TextButton)
	local row = UIStyle.Row("Frame", { Size = UDim2.new(1, 0, 0, TALL), LayoutOrder = order, Parent = controls })
	Text({ Text = title, FontFace = BOLD, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -164, 1, 0), Parent = row })
	return row, Button("", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.new(0, 140, 1, 0), Parent = row })
end

local function NeedsKeys(row: Frame, also: (() -> boolean)?): () -> ()
	local function Check() row.Visible = UserInputService.KeyboardEnabled and (not also or also()) end
	UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(Check)
	Check()
	return Check
end
for _, choice in {
	{ "Camera shoulder", "ShiftLockSide", "Right", "Left" },
	{ "Shift lock aiming", "ShiftLockAim", "Third person", "First person" },
	{ "Vibration", "Vibration", "Off", "On" },
} do
	local id = choice[2]
	rows += 1
	local row, button = ButtonRow(choice[1], rows)
	if id == "ShiftLockAim" then NeedsKeys(row) end
	button.Activated:Connect(function() PlayerSettings.Set(id, 1 - PlayerSettings.Get(id)) end)
	table.insert(refreshers, function() button.Text = if PlayerSettings.Get(id) == 1 then choice[4] else choice[3] end)
end
for i, key in PlayerSettings.Keys do
	local row, button = ButtonRow(key.Label, rows + i)
	local pick = Choice(button)
	if key.Staff then
		player:GetAttributeChangedSignal("StaffLevel"):Connect(NeedsKeys(row, function() return (player:GetAttribute("StaffLevel") or 0) >= AdminRanks.STAFF end))
	else
		NeedsKeys(row)
	end
	button.Activated:Connect(function()
		Listen(if listening == key.Id then nil else key.Id)
		for _, refresh in keyButtons do refresh() end
	end)
	keyButtons[key.Id] = function()
		button.Text = KeyButtonText(key.Id)
		pick(listening == key.Id)
	end
end
table.insert(refreshers, function()
	for _, refresh in keyButtons do refresh() end
end)
local problem = Text({ FontFace = BOLD, TextColor3 = RED, AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 22, 1, -10), Size = UDim2.new(1, -174, 0, TALL), Parent = panel })
table.insert(pages.Controls, problem)
local resetKeys = Button("Reset", { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -27, 1, -10), Size = UDim2.fromOffset(120, TALL), Parent = panel })
resetKeys.Activated:Connect(function()
	Listen(nil)
	PlayerSettings.Reset("Key")
	PlayerSettings.Reset("MouseSensitivity")
	PlayerSettings.Reset("AimSensitivity")
	PlayerSettings.Reset("CameraMotion")
	PlayerSettings.Reset("CarCamera")
	PlayerSettings.Reset("Vibration")
	PlayerSettings.Reset("MusicVolume")
	PlayerSettings.Reset("MusicOthers")
	PlayerSettings.Reset("MenuSounds")
	PlayerSettings.Reset("ShiftLockSide")
	PlayerSettings.Reset("ShiftLockAim")
end)
table.insert(pages.Controls, resetKeys)
local function SetKey(id: string, name: string)
	local old = PlayerSettings.Get("Key" .. id)
	for _, other in PlayerSettings.Keys do
		if other.Id ~= id and PlayerSettings.Get("Key" .. other.Id) == name then

			PlayerSettings.Set("Key" .. other.Id, if PlayerSettings.Bindable(old, other.Mouse) then old else other.Default)
		end
	end
	PlayerSettings.Set("Key" .. id, name)
end
UserInputService.InputBegan:Connect(function(input)
	if not listening then return end
	local id = listening
	local mouseToo = PlayerSettings.KeyById[id].Mouse
	local isMouse = input.UserInputType.Name:match("^MouseButton%d$") ~= nil
	if input.UserInputType ~= Enum.UserInputType.Keyboard and not (mouseToo and isMouse) then return end
	if input.KeyCode ~= Enum.KeyCode.Escape then
		local name = if isMouse then input.UserInputType.Name else input.KeyCode.Name
		if not PlayerSettings.Bindable(name, mouseToo) then
			problem.Text = `Can't use {PlayerSettings.KeyText(name)}`
			return
		end
		SetKey(id, name)
	end
	problem.Text = ""
	Listen(nil)
	for _, refresh in keyButtons do refresh() end
end)

local function Switch(page: Instance, order: number, title: string, key: string)
	local button = UIStyle.Row("TextButton", { Size = UDim2.new(1, 0, 0, 44), LayoutOrder = order, Parent = page })
	Text({ Text = title, FontFace = BOLD, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Parent = button })
	local state = Text({ FontFace = BOLD, TextXAlignment = Enum.TextXAlignment.Right, Position = UDim2.fromOffset(12, 0), Size = UDim2.new(1, -24, 1, 0), Parent = button })
	button.Activated:Connect(function() PlayerSettings.Set(key, 1 - PlayerSettings.Get(key)) end)
	table.insert(refreshers, function()
		local on = PlayerSettings.Get(key) == 1
		state.Text, state.TextColor3 = if on then "On" else "Off", if on then GREEN else RED
	end)
end

local function Pick(page: Instance, order: number, title: string, key: string, choices: { { any } })
	Text({ Text = title, FontFace = BOLD, Size = UDim2.new(1, 0, 0, 18), LayoutOrder = order, Parent = page })
	local row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = order + 1, Parent = page })
	local buttons = {}
	for i, choice in choices do
		local button = Button(choice[1], { Position = UDim2.new((i - 1) / #choices, (i - 1) * 10 / #choices, 0, 0), Size = UDim2.new(1 / #choices, 10 / #choices - 10, 1, 0), Parent = row })
		buttons[choice[2]] = Choice(button)
		button.Activated:Connect(function() PlayerSettings.Set(key, choice[2]) end)
	end
	table.insert(refreshers, function()
		for value, pick in buttons do pick(PlayerSettings.Get(key) == value) end
	end)
end

do
	local page = Page("Graphics", 12, 0, 0)
	rowParent = page
	Slider("Particles", "Particles", 0, 2, 0.05, function(v) return if v <= 0 then "Off" else string.format("%d%%", math.round(v * 100)) end)
	Switch(page, 100, "FPS counter", "FpsCounter")
end

do
	local page = Page("HUD", 10, 0, 0)
	do
		local row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 44), LayoutOrder = 0, Parent = page })
		local function Half(text: string, x: UDim): TextButton
			return Button(text, { Position = UDim2.new(x, UDim.new()), Size = UDim2.new(0.5, -5, 1, 0), Parent = row })
		end
		Half("Edit HUD", UDim.new(0, 0)).Activated:Connect(function() HudActions.Run("Edit HUD") end)
		local reset = Half("Reset HUD", UDim.new(0.5, 5))
		local asked = 0
		local function Ask(on: boolean)
			asked = if on then os.clock() else 0
			reset.Text, reset.TextColor3 = if on then "Sure?" else "Reset HUD", if on then RED else WHITE
		end
		reset.Activated:Connect(function()
			if asked > 0 then
				Ask(false)
				HudLayout.Reset()
				HudLayout.Save()
				return
			end
			Ask(true)
			local mine = asked
			task.delay(3, function() if asked == mine then Ask(false) end end)
		end)
	end
	Pick(page, 1, "Look", "MenuLook", { { "Clear white", 2 }, { "Clear black", 3 }, { "White", 1 }, { "Dark", 0 } })
	Switch(page, 10, "Compass", "HudCompass")
	Switch(page, 11, "Item hints", "SellHints")
end

do
	local page = Page("Style", 10, 0, 0)
	for i, group in { { "Walk", "WalkStyle", PlayerSettings.WalkStyles }, { "Pistol grip", "PistolGrip", PlayerSettings.PistolGrips } } :: { { any } } do
		local choices = {}
		for n, style in group[3] do choices[n] = { style[1], n - 1 } end
		Pick(page, i * 2, group[1], group[2], choices)
	end
end
ShowTab("Crosshair")
table.insert(refreshers, function()
	mouseDot.Visible = GunCrosshair.Offset().Magnitude > 0
	reticle.Place(Vector2.new(PREVIEW / 2, PREVIEW / 2) + GunCrosshair.Offset() / 2, 4)
end)

local function Refresh()
	for _, refresh in refreshers do refresh() end
end

local function SetOpen(open: boolean)
	Listen(nil)
	problem.Text = ""
	backdrop.Visible = open
	if open then Refresh() end
end

openButton.Activated:Connect(function() SetOpen(not backdrop.Visible) end)

local openEvent = Instance.new("BindableEvent")
openEvent.Name = "Open"
openEvent.Event:Connect(function() SetOpen(true) end)
openEvent.Parent = script


local TopbarIcons = require(script.Parent:WaitForChild("TopbarIcons"))
HudActions.Register("Settings", 10, function() SetOpen(not backdrop.Visible) end)
HudActions.Register("Edit HUD", 17, function()
	SetOpen(false)
	local editor = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudEditor"))
	task.defer(editor.Open)
end)
TopbarIcons.Add("Settings", "rbxasset://textures/ui/Settings/MenuBarIcons/GameSettingsTab.png", 1, function() SetOpen(not backdrop.Visible) end, "Settings")
openButton.Visible = false
controlsButton.Activated:Connect(function()
	SetOpen(false)
	local controls = player.PlayerGui:FindFirstChild("ControlsPanel")
	local toggle = controls and controls:FindFirstChild("Toggle")
	if toggle then toggle:Fire() end
end)
closeButton.Activated:Connect(function() SetOpen(false) end)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("PadClose"))(backdrop, "Visible", function() SetOpen(false) end)
UIStyle.CloseOutside(backdrop, panel, function() SetOpen(false) end)

panel:GetPropertyChangedSignal("Visible"):Connect(function()
	if not panel.Visible then task.defer(SetOpen, false) end
end)
PlayerSettings.Changed:Connect(Refresh)


local function UpdateShown()
	gui.Enabled = not player:GetAttribute("InCreator")
end
player:GetAttributeChangedSignal("InCreator"):Connect(UpdateShown)
UpdateShown()
Refresh()
