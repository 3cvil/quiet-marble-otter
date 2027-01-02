--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MapWorld = require(script.Parent:WaitForChild("MapWorld"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local New = UIStyle.Make

export type Row = { Id: number, Street: string, Size: string, Age: number, X: number, Z: number, R: number, At: number? }

local RGB = Color3.fromRGB
local RUBBER, FACE, KEY = RGB(24, 30, 27), RGB(52, 66, 58), RGB(33, 41, 37)
local PAPER, INK, GREY, LINE = RGB(236, 239, 236), RGB(26, 31, 28), RGB(88, 97, 91), RGB(205, 211, 206)
local GREEN, PALE = RGB(24, 112, 66), RGB(120, 230, 160)
local ROWS = 4
local SHARE = 0.62


type Look = { Size: Vector2, Edge: number, Top: number, Foot: number, Corner: number, Head: number, Map: { number }, List: { number }, RowHigh: number,
	Text: number, SizeAt: number, SizeWide: number, AgeWide: number, Short: boolean }
local LOOKS: { [string]: Look } = {
	Big = { Size = Vector2.new(236, 356), Edge = 10, Top = 22, Foot = 42, Corner = 18, Head = 26, Map = { 0, 26, 216, 130 }, List = { 0, 180, 216 }, RowHigh = 28,
		Text = 13, SizeAt = 95, SizeWide = 48, AgeWide = 66, Short = false },
	Small = { Size = Vector2.new(226, 116), Edge = 6, Top = 6, Foot = 6, Corner = 12, Head = 18, Map = { 0, 18, 90, 86 }, List = { 90, 18, 124 }, RowHigh = 21,
		Text = 11, SizeAt = 78, SizeWide = 10, AgeWide = 31, Short = true },
}

local Screen = {}
Screen.Looks = LOOKS

local function Ago(seconds: number, short: boolean): string
	local minutes = math.floor(seconds / 60)
	if short then return if minutes < 60 then math.max(minutes, 1) .. "m" else minutes // 60 .. "h" end
	return if minutes < 1 then "Just now" elseif minutes < 60 then minutes .. " min" else minutes // 60 .. " h"
end
Screen.Ago = Ago

local function Corner(px: number): UICorner return New("UICorner", { CornerRadius = UDim.new(0, px) }) end
local function Text(name: string, text: string, size: number, colour: Color3, props: { [string]: any }): TextLabel
	local label = UIStyle.Label(text, size, { Name = name, TextColor3 = colour, TextTruncate = Enum.TextTruncate.AtEnd })
	for property, value in props do (label :: any)[property] = value end
	return label
end


function Screen.New(parent: Instance, route: string, picked: ({ Row }, number?) -> ())
	local self = {}
	local rows: { Row } = {}
	local choice: number? = nil
	local heard = false
	local look = LOOKS.Big
	local centre = Vector2.zero
	local zoom = 0.25
	local theme: any = UIStyle.Current()


	local case = New("TextButton", { Name = "Scanner", Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = RUBBER, BorderSizePixel = 0, Parent = parent })
	case:SetAttribute("KeepColour", true)
	local caseCorner = Corner(18)
	caseCorner.Parent = case
	New("UIStroke", { Color = RGB(8, 10, 9), Thickness = 1.5, Transparency = 0.3, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = case })
	local face = New("Frame", { Name = "Face", BackgroundColor3 = FACE, BorderSizePixel = 0, Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), Parent = case })
	local faceCorner = Corner(14)
	faceCorner.Parent = face
	local slot = New("Frame", { Name = "Speaker", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = KEY, BorderSizePixel = 0, Size = UDim2.fromOffset(44, 5), Parent = case }, { Corner(3) })
	local lamp = New("Frame", { Name = "Lamp", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = PALE, BorderSizePixel = 0, Size = UDim2.fromOffset(7, 7), Parent = case }, { Corner(4) })
	local key = New("TextLabel", { Name = "NextKey", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundColor3 = KEY, BorderSizePixel = 0, Size = UDim2.fromOffset(96, 24), Text = "Next",
		TextColor3 = PAPER, TextSize = 13, FontFace = theme.Bold, Parent = case }, { Corner(7) })


	local glass = New("Frame", { Name = "Glass", BackgroundColor3 = PAPER, BorderSizePixel = 0, ClipsDescendants = true, Parent = case }, { Corner(4) })
	local head = New("Frame", { Name = "Head", BackgroundColor3 = GREEN, BorderSizePixel = 0, Parent = glass })
	local make = Text("Make", "Amaz1", 15, PAPER, { FontFace = theme.Bold, Position = UDim2.fromOffset(8, 0), Size = UDim2.new(0.5, -8, 1, 0), Parent = head })
	local routeLabel = Text("Route", route, 12, PAPER, { Position = UDim2.fromScale(0.4, 0), Size = UDim2.new(0.6, -8, 1, 0), TextXAlignment = Enum.TextXAlignment.Right, Parent = head })
	local title = Text("Title", "Reported lost", 13, INK, { FontFace = theme.Bold, Position = UDim2.fromOffset(8, 157), Size = UDim2.new(1, -16, 0, 22), Parent = glass })


	local view = New("CanvasGroup", { Name = "Map", BackgroundColor3 = MapWorld.Colors.Void, BorderSizePixel = 0, Parent = glass })
	local size = MapWorld.Size
	local ground = New("Frame", { Name = "Ground", BackgroundTransparency = 1, Size = UDim2.fromOffset(size.X, size.Y), Parent = view })
	local scale = New("UIScale", { Parent = ground })
	local photo = MapWorld.Photo
	local shift = photo.Origin - MapWorld.Min
	for _, tile in photo.Tiles do
		New("ImageLabel", { Name = "Photo", BackgroundTransparency = 1, Image = tile[1], Rotation = 180, Size = UDim2.fromOffset(tile[4], tile[5]),
			Position = UDim2.fromOffset(size.X - (shift.X + tile[2] + tile[4]), size.Y - (shift.Y + tile[3] + tile[5])), Parent = ground })
	end
	local ringsFrame = New("Frame", { Name = "Rings", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 2, Parent = view })
	local you = New("TextLabel", { Name = "You", AnchorPoint = Vector2.new(0.5, 0.5), BackgroundTransparency = 1, Size = UDim2.fromOffset(15, 15), Text = "▲", TextScaled = true, Visible = false,
		FontFace = Font.new("rbxasset://fonts/families/Arial.json"), TextColor3 = Color3.new(1, 1, 1), ZIndex = 4, Parent = view }, { New("UIStroke", { Color = Color3.new(), Thickness = 1.5 }) })
	local empty = Text("Empty", "", 13, INK, { TextXAlignment = Enum.TextXAlignment.Center, Parent = glass })

	local lines: { { Button: TextButton, Street: TextLabel, Size: TextLabel, Age: TextLabel } } = {}
	for i = 1, ROWS do
		local button = New("TextButton", { Name = "Row" .. i, Text = "", AutoButtonColor = false, Selectable = false, BackgroundColor3 = GREEN, BackgroundTransparency = 1, BorderSizePixel = 0, Parent = glass })
		New("Frame", { Name = "Line", BackgroundColor3 = LINE, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 1), Parent = button })
		lines[i] = { Button = button,
			Street = Text("Street", "", 13, INK, { FontFace = theme.Bold, Parent = button }),
			Size = Text("Size", "", 13, GREY, { Parent = button }),
			Age = Text("Age", "", 13, GREY, { TextXAlignment = Enum.TextXAlignment.Right, AnchorPoint = Vector2.new(1, 0), Parent = button }) }
	end

	local function OnCanvas(x: number, z: number): Vector2
		return Vector2.new(size.X - (x - MapWorld.Min.X), size.Y - (z - MapWorld.Min.Y))
	end
	local function OnView(at: Vector2): Vector2
		return (at - centre) * zoom + Vector2.new(look.Map[3], look.Map[4]) / 2
	end

	local function Chosen(): Row?
		for _, row in rows do
			if row.Id == choice then return row end
		end
		return nil
	end

	local function DrawMap()
		scale.Scale = zoom
		local corner = OnView(Vector2.zero)
		ground.Position = UDim2.fromOffset(corner.X, corner.Y)
		ringsFrame:ClearAllChildren()
		for _, row in rows do
			local mine = row.Id == choice
			local at, wide = OnView(OnCanvas(row.X, row.Z)), row.R * 2 * zoom
			New("Frame", { Name = "Ring", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(at.X, at.Y), Size = UDim2.fromOffset(wide, wide), BackgroundColor3 = PALE,
				BackgroundTransparency = if mine then 0.72 else 0.9, BorderSizePixel = 0, ZIndex = if mine then 3 else 2, Parent = ringsFrame }, {
				New("UICorner", { CornerRadius = UDim.new(0.5, 0) }), New("UIStroke", { Color = PALE, Thickness = if mine then 2 else 1, Transparency = if mine then 0 else 0.4 }) })
		end
	end

	local function DrawAges()
		for i, line in lines do
			local row = rows[i]
			if row then line.Age.Text = Ago(row.Age + os.clock() - (row.At or os.clock()), look.Short) end
		end
	end

	local function Draw()
		for i, line in lines do
			local row = rows[i]
			line.Button.Visible = row ~= nil
			if not row then continue end
			local mine = row.Id == choice
			line.Button.BackgroundTransparency = if mine then 0 else 1
			line.Street.Text = if row.Street ~= "" then row.Street else "Unknown"
			line.Size.Text = if look.Short then row.Size:sub(1, 1) else row.Size
			line.Street.TextColor3 = if mine then PAPER else INK
			line.Size.TextColor3 = if mine then PAPER else GREY
			line.Age.TextColor3 = if mine then PAPER else GREY
		end
		empty.Text = if #rows > 0 then "" elseif heard then "No reports" else "Connecting"
		DrawAges()
		local row = Chosen()
		if row then
			centre = OnCanvas(row.X, row.Z)
			zoom = SHARE * math.min(look.Map[3], look.Map[4]) / (row.R * 2)
		end
		DrawMap()
		picked(rows, choice)
	end

	local function Pick(id: number?)
		choice = id
		Draw()
	end

	function self.Next()
		local at = 0
		for i, row in rows do
			if row.Id == choice then at = i end
		end
		if #rows > 0 then Pick(rows[at % #rows + 1].Id) end
	end


	function self.Set(new: { Row })
		rows, heard = {}, true
		for i = 1, math.min(#new, ROWS) do
			local row = table.clone(new[i])
			row.At = os.clock()
			rows[i] = row
		end
		if Chosen() then Draw() return end
		choice = nil
		self.Next()
		if not choice then Draw() end
	end


	function self.Show() Draw() end

	function self.Reset()
		rows, choice, heard = {}, nil, false
		Draw()
	end


	function self.Update(at: Vector3?, facing: Vector3?)
		you.Visible = at ~= nil
		if at and facing then
			local on = OnCanvas(at.X, at.Z)
			if not choice and (on - centre).Magnitude > 4 then
				centre = on
				DrawMap()
			end
			local spot = OnView(on)
			you.Position = UDim2.fromOffset(math.clamp(spot.X, 8, look.Map[3] - 8), math.clamp(spot.Y, 8, look.Map[4] - 8))
			you.Rotation = math.deg(math.atan2(-facing.Z, -facing.X)) + 90
		end
		DrawAges()
	end

	function self.Look(name: string)
		look = LOOKS[name]
		local edge, map, list = look.Edge, look.Map, look.List
		case.Size = UDim2.fromOffset(look.Size.X, look.Size.Y)
		caseCorner.CornerRadius, faceCorner.CornerRadius = UDim.new(0, look.Corner), UDim.new(0, look.Corner - 4)
		local big = not look.Short
		slot.Visible, lamp.Visible, key.Visible, title.Visible, face.Visible = big, big, big, big, big
		slot.Position, lamp.Position = UDim2.new(0.5, 0, 0, look.Top / 2 + 2), UDim2.new(1, -edge - 8, 0, look.Top / 2 + 2)
		key.Position = UDim2.new(0.5, 0, 1, -look.Foot / 2 - 1)
		glass.Position, glass.Size = UDim2.fromOffset(edge, look.Top), UDim2.new(1, -edge * 2, 1, -look.Top - look.Foot)
		head.Size = UDim2.new(1, 0, 0, look.Head)
		make.TextSize, routeLabel.TextSize = if big then 15 else 13, if big then 12 else 11
		view.Position, view.Size = UDim2.fromOffset(map[1], map[2]), UDim2.fromOffset(map[3], map[4])
		empty.Position, empty.Size = UDim2.fromOffset(list[1], list[2]), UDim2.fromOffset(list[3], look.RowHigh * ROWS)
		for i, line in lines do
			line.Button.Position, line.Button.Size = UDim2.fromOffset(list[1], list[2] + (i - 1) * look.RowHigh), UDim2.fromOffset(list[3], look.RowHigh)
			local pad = if big then 8 else 5
			line.Street.Position, line.Street.Size = UDim2.fromOffset(pad, 0), UDim2.new(0, look.SizeAt - pad, 1, 0)
			line.Size.Position, line.Size.Size = UDim2.fromOffset(look.SizeAt, 0), UDim2.new(0, look.SizeWide, 1, 0)
			line.Age.Position, line.Age.Size = UDim2.new(1, -pad, 0, 0), UDim2.new(0, look.AgeWide, 1, 0)
			for _, label in { line.Street, line.Size, line.Age } do label.TextSize = look.Text end
		end
		Draw()
	end

	case.Activated:Connect(function() self.Next() end)
	for i, line in lines do
		line.Button.Activated:Connect(function()
			if look.Short then self.Next() return end
			local row = rows[i]
			if row then Pick(row.Id) end
		end)
	end
	self.Case = case
	self.Look("Big")
	return self
end

return Screen
