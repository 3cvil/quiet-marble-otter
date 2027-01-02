


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local MapWorld = require(script.Parent:WaitForChild("MapWorld"))
local PadMenu = require(script.Parent:WaitForChild("PadMenu"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))

local DARK = Color3.fromRGB(24, 24, 26)
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(190, 190, 196)
local BORDER = Enum.ApplyStrokeMode.Border
local TOP, GAP = 34, 10
local BUTTON = 44
local AREA = 140
local DOTS = 18

local player = Players.LocalPlayer
local New = UIStyle.Make

local SpawnPicker = { GOLD = Color3.fromRGB(232, 186, 72) }

local function Chosen(): string
	local folder = workspace:FindFirstChild("VIPSpots", true)
	local name = player:GetAttribute("SpawnChoice")
	return if name and folder and folder:FindFirstChild(name) then name else "Random"
end
SpawnPicker.Chosen = Chosen



local function Fill(holder: Instance, current: TextLabel, buttons: Instance, list: boolean)
	local theme = UIStyle.Current()
	local min, size = MapWorld.Min, MapWorld.Size
	local map = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = MapWorld.Colors.Void, ClipsDescendants = true, Parent = holder },
		{ New("UIAspectRatioConstraint", { AspectRatio = size.X / size.Y }), New("UICorner", { CornerRadius = UDim.new(0, 4) }),
			New("UIStroke", { Color = WHITE, Thickness = 1.2, Transparency = 0.82, ApplyStrokeMode = BORDER }) })
	map:SetAttribute("KeepColour", true)
	local shift = MapWorld.Photo.Origin - min
	for _, t in MapWorld.Photo.Tiles do

		New("ImageLabel", { BackgroundTransparency = 1, Image = t[1], Rotation = 180,
			Position = UDim2.fromScale(1 - (shift.X + t[2] + t[4]) / size.X, 1 - (shift.Y + t[3] + t[5]) / size.Y),
			Size = UDim2.fromScale(t[4] / size.X, t[5] / size.Y), Parent = map })
	end
	local pins, rows, rings = {}, {}, {}
	local function Show()
		local chosen = Chosen()
		current.Text = chosen
		for name, button in rows do
			local on = name == chosen
			UIStyle.Dress(button, if on then theme.Button else theme.Small)
			button.TextColor3 = if on then theme.Button.TextColor else WHITE
		end
		for name, pin in pins do
			local on = name == chosen
			pin.BackgroundColor3 = if on then WHITE else DARK
			pin.Label.TextColor3 = if on then WHITE else GREY
			pin.Label.Visible = on or not list
			pin.ZIndex = if on then 4 else 3
			rings[name].Visible = on
		end
	end
	local function Pick(name: string)
		if Chosen() == name then return end
		player:SetAttribute("SpawnChoice", name)
		ReplicatedStorage.RemoteEvents.Character.SetSpawn:FireServer(name)
	end
	local random = UIStyle.TextButton("Random", { Name = "Random", TextSize = 16,
		AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, BUTTON), Parent = buttons }, true)
	random.Activated:Connect(function() Pick("Random") end)
	rows.Random = random
	local folder = workspace:FindFirstChild("VIPSpots", true)
	for _, spot in if folder then folder:GetChildren() else {} do
		if not spot:IsA("BasePart") then continue end
		local x = 1 - (spot.Position.X - min.X) / size.X
		local y = 1 - (spot.Position.Z - min.Y) / size.Y
		local pin = New("TextButton", { Name = spot.Name, Text = "", AutoButtonColor = false, AnchorPoint = Vector2.new(0.5, 0.5),
			Selectable = not list,
			Position = UDim2.fromScale(x, y), Size = if list then UDim2.fromOffset(14, 14) else UDim2.fromOffset(12, 12), ZIndex = 3, Parent = map },
			{ New("UICorner", { CornerRadius = UDim.new(1, 0) }), New("UIStroke", { Color = WHITE, Thickness = 2, ApplyStrokeMode = BORDER }) })

		local side = spot:GetAttribute("MapLabel") or (if x > 0.5 then "Left" else "Right")
		local anchor = if side == "Left" then Vector2.new(1, 0.5) elseif side == "Right" then Vector2.new(0, 0.5) else Vector2.new(0.5, 0)
		local at = if side == "Left" then UDim2.new(0, -5, 0.5, 0) elseif side == "Right" then UDim2.new(1, 5, 0.5, 0) else UDim2.new(0.5, 0, 1, 3)
		local label = New("TextLabel", { Name = "Label", BackgroundTransparency = 1, Text = spot.Name, FontFace = theme.Bold, TextSize = 13, TextColor3 = WHITE,
			AnchorPoint = anchor, Position = at, Size = UDim2.fromOffset(0, 16), AutomaticSize = Enum.AutomaticSize.X, ZIndex = 3, Parent = pin })
		UIStyle.Outline(label)

		local ring = New("Frame", { Name = "Ring", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(x, y),
			Size = UDim2.fromScale(2 * AREA / size.X, 2 * AREA / size.Y), ZIndex = 2, Parent = map })
		for i = 1, DOTS do
			local angle = i / DOTS * math.pi * 2
			New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(4, 4), ZIndex = 2,
				Position = UDim2.fromScale(0.5 + math.cos(angle) / 2, 0.5 + math.sin(angle) / 2), Parent = ring },
				{ New("UICorner", { CornerRadius = UDim.new(1, 0) }) })
		end
		rings[spot.Name] = ring
		pins[spot.Name] = pin
		pin.Activated:Connect(function() Pick(spot.Name) end)
		if list then
			local button = UIStyle.TextButton(spot.Name, { Name = spot.Name, TextSize = 16, TextTruncate = Enum.TextTruncate.AtEnd,
				LayoutOrder = spot.Name:byte(1) * 256 + spot.Name:byte(2), Parent = buttons }, true)
			button.Activated:Connect(function() Pick(spot.Name) end)
			rows[spot.Name] = button
		end
	end
	local changed = player:GetAttributeChangedSignal("SpawnChoice"):Connect(Show)
	map.Destroying:Once(function() changed:Disconnect() end)
	Show()
end

local function Panel(props: { [string]: any }): (Frame, TextLabel, TextLabel)
	local panel = New("Frame", props,
		{ New("UIPadding", { PaddingTop = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12), PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
	UIStyle.Dress(panel, UIStyle.Current().Panel)
	local heading = UIStyle.Label("Spawn at", 18, { Size = UDim2.new(1, 0, 0, 26), TextColor3 = GREY, Parent = panel })
	local current = UIStyle.Label("", 16, { Position = UDim2.fromOffset(96, 0), Size = UDim2.new(1, -96, 0, 26), TextXAlignment = Enum.TextXAlignment.Right,
		TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
	return panel, heading, current
end

function SpawnPicker.Side(ui: ScreenGui)
	local times = TvSize.Window()
	local panel, _, current = Panel({ Name = "SpawnMap", AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -math.max(48, TvSize.Edge() + 12), 0.55, 0),
		Size = UDim2.fromScale(0.3 / times, 0.8 / times), Parent = ui })
	New("UIScale", { Scale = times, Parent = panel })
	local holder = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP - BUTTON - GAP), Parent = panel })
	Fill(holder, current, panel, false)
end


function SpawnPicker.Sheet(ui: ScreenGui, closed: (() -> ())?): { Open: () -> (), Close: () -> (), IsOpen: () -> boolean }
	local sheet = New("TextButton", { Name = "SpawnSheet", Text = "", AutoButtonColor = false, Selectable = false, Visible = false, ZIndex = 20,
		BackgroundColor3 = Color3.new(0, 0, 0), BackgroundTransparency = 0.45, Size = UDim2.fromScale(1, 1), Parent = ui })
	local panel, heading, current = Panel({ Name = "SpawnMap", Active = true, Parent = sheet })
	heading.Size, current.Size = UDim2.new(0, 92, 0, BUTTON), UDim2.new(0.6, -208, 0, BUTTON)
	current.TextXAlignment = Enum.TextXAlignment.Left
	local done = UIStyle.TextButton("Done", { Name = "Done", TextSize = 17, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(0.6, 0),
		Size = UDim2.fromOffset(100, BUTTON), Parent = panel })
	local list = New("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, Position = UDim2.fromOffset(0, 54), Size = UDim2.new(0.6, 0, 1, -54),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollingDirection = Enum.ScrollingDirection.Y, ScrollBarThickness = 4, Parent = panel },
		{ New("UIGridLayout", { CellSize = UDim2.new(0.5, -10, 0, BUTTON), CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
		  New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }) })
	local holder = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromScale(0.62, 0), Size = UDim2.fromScale(0.38, 1), Parent = panel })
	if UIStyle.Touch() then

		local function Place()
			local edge, top = -ui.AbsolutePosition.X, -ui.AbsolutePosition.Y
			panel.Position, panel.Size = UDim2.fromOffset(edge + 8, top + 2), UDim2.new(1, -2 * edge - 16, 1, -top - 12)
		end
		ui:GetPropertyChangedSignal("AbsolutePosition"):Connect(Place)
		Place()
	else
		panel.AnchorPoint, panel.Position, panel.Size = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5), UDim2.new(1, -40, 1, -130)
		New("UISizeConstraint", { MaxSize = Vector2.new(880, 560), Parent = panel })
		TvSize.Grow(panel)
	end
	Fill(holder, current, list, true)

	local function Close()
		if not sheet.Visible then return end
		sheet.Visible = false
		if closed then closed() end
	end
	done.Activated:Connect(Close)
	UIStyle.CloseOutside(sheet, panel, Close)
	PadMenu(sheet, "Visible", Close)
	return { Open = function() sheet.Visible = true end, Close = Close, IsOpen = function() return sheet.Visible end }
end

return SpawnPicker
