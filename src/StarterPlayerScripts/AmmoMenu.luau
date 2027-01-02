



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))

local player = Players.LocalPlayer
local THEME = UIStyle.Current()
local WHITE, BLACK = Color3.new(1, 1, 1), Color3.new(0, 0, 0)
local GREY = Color3.fromRGB(170, 170, 170)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)



local RADIUS = 140
local SLOT = 84
local CARD = Vector2.new(SLOT, SLOT)
local HUB = 150
local DEAD_ZONE = 45

local AmmoMenu = {}

local gui = Instance.new("ScreenGui")
gui.Name = "AmmoMenu"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 15
gui.Enabled = false
gui:SetAttribute("Window", false)
gui:SetAttribute("StayOpen", true)
gui.Parent = player:WaitForChild("PlayerGui")
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(gui, "Enabled", true)

local function New(class: string, props: { [string]: any }, children: { Instance }?): any
	local object = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then object[key] = value end
	end
	for _, child in children or {} do child.Parent = object end
	object.Parent = props.Parent
	return object
end
local function Label(props: { [string]: any })
	props.BackgroundTransparency = 1
	props.TextColor3 = props.TextColor3 or WHITE
	props.FontFace = THEME.Bold
	local label = New("TextLabel", props)
	UIStyle.Outline(label)
	return label
end

local function Disc(object: GuiObject, style)
	UIStyle.Dress(object, style)
	local corner = object:FindFirstChildOfClass("UICorner") or New("UICorner", { Parent = object })
	corner.CornerRadius = UDim.new(0.5, 0)
end

local wheel = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(1, 1),
	BackgroundTransparency = 1, Parent = gui })
local scale = New("UIScale", { Parent = wheel })
local ring = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(2 * RADIUS + SLOT + 20, 2 * RADIUS + SLOT + 20), Parent = wheel })
Disc(ring, THEME.HudBox or THEME.Panel)
local hub = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(HUB, HUB), Parent = wheel })
Disc(hub, THEME.HudBox or THEME.Panel)
local hubName = Label({ TextSize = 17, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Bottom, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 34), Size = UDim2.new(1, -20, 0, 42), Text = "", Parent = hub })
local hubInfo = Label({ TextSize = 13, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 80), Size = UDim2.new(1, -32, 0, 46), Text = "", Parent = hub })
local pointer = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(10, 10), BackgroundColor3 = WHITE,
	Visible = false, ZIndex = 3, Parent = wheel }, { New("UICorner", { CornerRadius = UDim.new(0.5, 0) }) })

local cards = {}
local hovered: number? = nil
local onPick: ((string) -> ())? = nil
local loadedNow = ""
local menuCalibre: string? = nil
local stepping: RBXScriptConnection? = nil

local function Clear()
	for _, card in cards do card.Button:Destroy() end
	table.clear(cards)
	hovered = nil
end

function AmmoMenu.IsOpen(): boolean
	return gui.Enabled
end

function AmmoMenu.Close()
	gui.Enabled = false
	onPick = nil
	if stepping then stepping:Disconnect() stepping = nil end
	Clear()
end

local function Pick(card)
	if card.Blocked then return end
	local callback = onPick
	AmmoMenu.Close()
	if callback then callback(card.Variant) end
end

local function RoundsText(rounds: number): string
	return if rounds == math.huge then "Infinite" elseif rounds <= 0 then "None" else ("%d carried"):format(rounds)
end

local function ShowHover(index: number?)
	if index == hovered then return end
	hovered = index
	for i, card in cards do
		local on = i == index
		local lit = on and not card.Blocked
		TweenService:Create(card.Scale, TweenInfo.new(0.08), { Scale = if on then 1.1 else 1 }):Play()
		TweenService:Create(card.Button, TweenInfo.new(0.08), { BackgroundColor3 = if lit then WHITE else THEME.Row.Color, BackgroundTransparency = if lit then 0.1 else THEME.Row.Transparency }):Play()
		for label, colour in card.Inks do label.TextColor3 = if lit then BLACK else colour end
	end
	local card = index and cards[index]
	if card then
		hubName.Text = AmmoTypes.VariantName(card.Variant, menuCalibre)
		hubInfo.Text = card.Needs or RoundsText(card.Rounds)
		hubInfo.TextColor3 = if card.Blocked then RED else GREY
	else
		hubName.Text = AmmoTypes.VariantName(loadedNow, menuCalibre)
		hubInfo.Text, hubInfo.TextColor3 = "Loaded", GREEN
	end
end


local function Aim()
	local centre = wheel.AbsolutePosition
	local offset = UserInputService:GetMouseLocation() - centre
	local stick
	for _, state in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if state.KeyCode == Enum.KeyCode.Thumbstick2 and state.Position.Magnitude > 0.5 then stick = state.Position end
	end
	if stick then offset = Vector2.new(stick.X, -stick.Y) * RADIUS * scale.Scale end
	local reach = offset.Magnitude / scale.Scale
	pointer.Visible = reach > DEAD_ZONE
	if reach <= DEAD_ZONE then
		ShowHover(nil)
		return
	end
	local shown = offset.Unit * math.min(reach, RADIUS - CARD.Y / 2 - 6)
	pointer.Position = UDim2.fromOffset(shown.X, shown.Y)
	local angle = math.atan2(offset.Y, offset.X)
	local best, bestGap = nil, math.huge
	for i, card in cards do
		local gap = math.abs((angle - card.Angle + math.pi) % (2 * math.pi) - math.pi)
		if gap < bestGap then best, bestGap = i, gap end
	end
	ShowHover(best)
end



function AmmoMenu.Open(choices, loaded: string, calibre: string?, pick: (string) -> ())
	menuCalibre = calibre
	Clear()
	onPick = pick
	loadedNow = loaded
	local view = workspace.CurrentCamera.ViewportSize
	scale.Scale = math.min(TvSize.Window(), (math.min(view.X, view.Y) - 40) / (2 * RADIUS + CARD.Y + 20))
	for index, entry in choices do
		local variant, rounds, needs = entry[1], entry[2], entry[3]
		local blocked = needs ~= nil or rounds <= 0
		local isLoaded = variant == loaded and not blocked
		local angle = -math.pi / 2 + (index - 1) * 2 * math.pi / #choices
		local at = Vector2.new(math.cos(angle), math.sin(angle)) * RADIUS
		local button = New("TextButton", {
			AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(at.X, at.Y), Size = UDim2.fromOffset(CARD.X, CARD.Y),
			Text = "", AutoButtonColor = false, Modal = true,
			Parent = wheel,
		})
		Disc(button, THEME.Row)
		local cardScale = New("UIScale", { Parent = button })
		local inks: { [TextLabel]: Color3 } = {}
		local function Ink(colour: Color3, props: { [string]: any })
			props.TextColor3, props.Parent = colour, button
			inks[Label(props)] = colour
		end
		Ink(GREY, { TextSize = 12, Position = UDim2.fromOffset(0, 10), Size = UDim2.new(1, 0, 0, 12), Text = tostring(index) })
		Ink(WHITE, { TextSize = 20, TextTransparency = if blocked then 0.6 else 0, Position = UDim2.new(0, 0, 0.5, -14), Size = UDim2.new(1, 0, 0, 24),
			Text = if variant == "" then "STD" else AmmoTypes.Variants[variant].Short })
		Ink(if isLoaded then GREEN else GREY, { TextSize = 12, TextTransparency = if blocked then 0.5 else 0, Position = UDim2.new(0, 0, 1, -26), Size = UDim2.new(1, 0, 0, 14),
			Text = if isLoaded then "Loaded" elseif rounds == math.huge then "∞" else tostring(rounds) })
		local card = { Button = button, Variant = variant, Rounds = rounds, Needs = needs, Blocked = blocked, Angle = angle, Scale = cardScale, Inks = inks }
		button.Activated:Connect(function() Pick(card) end)
		table.insert(cards, card)
	end
	hovered = -1
	ShowHover(nil)
	gui.Enabled = true
	if stepping then stepping:Disconnect() end
	stepping = RunService.RenderStepped:Connect(Aim)
end


function AmmoMenu.Release()
	if not gui.Enabled then return end
	local card = hovered and cards[hovered]
	if card and not card.Blocked then Pick(card) else AmmoMenu.Close() end
end

local NUMBERS = { One = 1, Two = 2, Three = 3, Four = 4, Five = 5, Six = 6, Seven = 7 }
UserInputService.InputBegan:Connect(function(input)
	if not gui.Enabled then return end
	if input.KeyCode == Enum.KeyCode.Escape then AmmoMenu.Close() return end
	local n = NUMBERS[input.KeyCode.Name]
	local card = n and cards[n]
	if card then Pick(card) end
end)

return AmmoMenu
