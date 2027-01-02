--!strict



local ReplicatedStorage = game:GetService("ReplicatedStorage")

local SubwayLines = {}



type Station = { Name: string, X: number, Z: number, Side: string }
SubwayLines.STATIONS = {
	{ Name = "Projects", X = -733, Z = 803, Side = "Down" }, { Name = "Lakeside", X = -1216.5, Z = 572, Side = "Right" },
	{ Name = "Court", X = -688.5, Z = 150, Side = "Up" }, { Name = "Car Park", X = -1274, Z = -656.5, Side = "Right" },
	{ Name = "Rail Yard", X = -620, Z = -655, Side = "Left" }, { Name = "Warehouses", X = -504, Z = -148, Side = "Left" },
	{ Name = "Factory", X = -471, Z = 948.5, Side = "Up" },
} :: { Station }
local BLUE, EDGE, DARK = Color3.fromRGB(58, 112, 224), Color3.new(1, 1, 1), Color3.fromRGB(14, 18, 26)
local STUDS = 7
local CASING = 1.6
local NAME_OFF, NAME_HIGH = 16, 18

type Canvas = { Big: boolean, Folder: Frame, Dark: Frame, Lines: { Frame }, Dots: { Frame }, Names: { { Label: TextLabel, At: Vector2, Side: string } } }
local canvases: { [Instance]: Canvas } = {}
local shown, alone = false, false
local Lit: (() -> ())?

local function Show(canvas: Canvas)
	canvas.Folder.Visible = shown
	canvas.Dark.Visible = shown and alone and canvas.Big
	for _, name in canvas.Names do name.Label.Visible = alone and canvas.Big end
end


function SubwayLines.Bends(a: Vector2, b: Vector2): { Vector2 }
	local way = b - a
	local wide, high = math.abs(way.X), math.abs(way.Y)
	local slant = math.min(wide, high)
	local diagonal = Vector2.new(math.sign(way.X), math.sign(way.Y)) * slant
	local straight = (way - diagonal) / 2
	return { a, a + straight, a + straight + diagonal, b }
end

local function Piece(folder: Instance, colour: Color3, z: number, round: boolean): Frame
	local piece = Instance.new("Frame")
	piece.Name, piece.AnchorPoint, piece.BorderSizePixel = if round then "Dot" else "Line", Vector2.new(0.5, 0.5), 0
	piece.BackgroundColor3, piece.ZIndex = colour, z
	if round then
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = piece
	end
	piece.Parent = folder
	return piece
end

local function Thickness(canvas: Canvas, studs: number)
	for _, line in canvas.Lines do
		line.Size = UDim2.fromOffset(line.Size.X.Offset, if line.ZIndex == 1 then studs * CASING else studs)
	end
	for _, dot in canvas.Dots do
		local across = if dot.ZIndex == 1 then studs * CASING else studs
		dot.Size = UDim2.fromOffset(across, across)
	end
end

function SubwayLines.Attach(canvas: Frame, toCanvas: (number, number) -> Vector2)
	local dark = Instance.new("Frame")
	dark.Name, dark.BackgroundColor3, dark.BackgroundTransparency, dark.BorderSizePixel = "SubwayDark", DARK, 0.25, 0
	dark.Size, dark.ZIndex, dark.Parent = UDim2.fromScale(1, 1), 85, canvas
	local folder = Instance.new("Frame")
	folder.Name, folder.BackgroundTransparency, folder.Size, folder.ZIndex = "Subway", 1, UDim2.fromScale(1, 1), 86
	folder.Parent = canvas
	local record: Canvas = { Big = false, Folder = folder, Dark = dark, Lines = {}, Dots = {}, Names = {} }
	local theme = require(ReplicatedStorage:WaitForChild("UIStyle")) :: any
	local stations = SubwayLines.STATIONS
	for i, station in stations do
		local after = stations[i % #stations + 1]
		local bends = SubwayLines.Bends(toCanvas(station.X, station.Z), toCanvas(after.X, after.Z))
		for k = 1, #bends - 1 do
			local from, to = bends[k], bends[k + 1]
			local way = to - from
			for z, colour in { EDGE, BLUE } do
				if way.Magnitude > 0.5 then
					local line = Piece(folder, colour, z, false)
					local middle = (from + to) / 2
					line.Position, line.Size = UDim2.fromOffset(middle.X, middle.Y), UDim2.fromOffset(way.Magnitude, STUDS)
					line.Rotation = math.deg(math.atan2(way.Y, way.X))
					table.insert(record.Lines, line)
				end
				local dot = Piece(folder, colour, z, true)
				dot.Position = UDim2.fromOffset(from.X, from.Y)
				table.insert(record.Dots, dot)
			end
		end
		local side = station.Side
		local name = theme.Label(station.Name, 14, { Name = station.Name, TextScaled = true, FontFace = theme.Current().Bold, ZIndex = 5, Parent = folder,
			AnchorPoint = if side == "Up" then Vector2.new(0.5, 1) elseif side == "Down" then Vector2.new(0.5, 0) else Vector2.new(if side == "Left" then 1 else 0, 0.5),
			TextXAlignment = if side == "Up" or side == "Down" then Enum.TextXAlignment.Center elseif side == "Left" then Enum.TextXAlignment.Right else Enum.TextXAlignment.Left })
		theme.Outline(name)
		table.insert(record.Names, { Label = name, At = toCanvas(station.X, station.Z), Side = side })
	end
	canvases[canvas] = record
	Thickness(record, STUDS)
	Show(record)
end


function SubwayLines.Zoom(canvas: Instance, zoom: number)
	local record = canvases[canvas]
	if not record then return end
	if not record.Big then
		record.Big = true
		Show(record)
	end
	Thickness(record, 6 / zoom)
	for _, name in record.Names do
		local off = NAME_OFF / zoom
		local at = name.At + (if name.Side == "Up" then Vector2.new(0, -off) elseif name.Side == "Down" then Vector2.new(0, off) else Vector2.new(if name.Side == "Left" then -off else off, 0))
		name.Label.Position, name.Label.Size = UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(150 / zoom, NAME_HIGH / zoom)
	end
end

function SubwayLines.Show(on: boolean, only: boolean)
	if on == shown and only == alone then return end
	shown, alone = on, only
	for _, canvas in canvases do Show(canvas) end
	if Lit then Lit() end
end


function SubwayLines.Key(window: Instance, filter: any, fit: () -> ())
	local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle")) :: any
	local touch = UIStyle.Touch()
	local box = UIStyle.Make("Frame", { Name = "SubwayBox", Position = UDim2.fromOffset(14, if touch then 36 else 60), Size = UDim2.fromOffset(104, if touch then 52 else 40), ZIndex = 209, Parent = window })
	UIStyle.Dress(box, UIStyle.Current().Panel)
	box:SetAttribute("Solid", true)
	local key = UIStyle.TextButton("Subway", { Name = "SubwayKey", Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8), ZIndex = 210, Parent = box }, true)
	key.Activated:Connect(function()
		filter.Alone({ "Subway" })
		if alone then fit() end
	end)
	local grid, plain = window:FindFirstChild("Grid") :: Frame?, key.BackgroundColor3
	local over = if grid then grid.ZIndex else 0
	Lit = function()
		key.BackgroundColor3 = if alone then BLUE else plain
		if grid then grid.ZIndex = if alone then -1 else over end
	end
	return key
end

return SubwayLines
