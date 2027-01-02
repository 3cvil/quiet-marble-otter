--!strict



local MapCircles = {}

export type Ring = { X: number, Z: number, R: number, Picked: boolean, Colour: Color3? }

local COLOUR = Color3.fromRGB(120, 230, 160)
local STUDS = 5

type Canvas = { Folder: Frame, ToCanvas: (number, number) -> Vector2, Edge: number }
local canvases: { [Instance]: Canvas } = {}
local rings: { Ring } = {}
local around: { Ring } = {}
local drawn = ""

local function Draw(canvas: Canvas)
	canvas.Folder:ClearAllChildren()
	local all = table.clone(around)
	table.move(rings, 1, #rings, #all + 1, all)
	for _, ring in all do
		local colour = ring.Colour or COLOUR
		local at = canvas.ToCanvas(ring.X, ring.Z)
		local circle = Instance.new("Frame")
		circle.AnchorPoint = Vector2.new(0.5, 0.5)
		circle.Position, circle.Size = UDim2.fromOffset(at.X, at.Y), UDim2.fromOffset(ring.R * 2, ring.R * 2)
		circle.BackgroundColor3, circle.BackgroundTransparency = colour, if ring.Picked then 0.72 else 0.9
		circle.BorderSizePixel, circle.ZIndex = 0, if ring.Picked then 89 else 88
		local corner = Instance.new("UICorner")
		corner.CornerRadius = UDim.new(0.5, 0)
		corner.Parent = circle
		local stroke = Instance.new("UIStroke")
		stroke.Color, stroke.Thickness, stroke.Transparency = colour, canvas.Edge, if ring.Picked then 0 else 0.45
		stroke.Parent = circle
		circle.Parent = canvas.Folder
	end
end

function MapCircles.Attach(canvas: Frame, toCanvas: (number, number) -> Vector2)
	local folder = Instance.new("Frame")
	folder.Name, folder.BackgroundTransparency, folder.Size, folder.ZIndex = "Circles", 1, UDim2.fromScale(1, 1), 88
	folder.Parent = canvas
	local record: Canvas = { Folder = folder, ToCanvas = toCanvas, Edge = STUDS }
	canvases[canvas] = record
	Draw(record)
end


function MapCircles.Thick(canvas: Instance, studs: number)
	local record = canvases[canvas]
	if not record then return end
	record.Edge = studs
	for _, circle in record.Folder:GetChildren() do
		local stroke = circle:FindFirstChildOfClass("UIStroke")
		if stroke then stroke.Thickness = studs end
	end
end

function MapCircles.Set(new: { Ring })
	rings = new
	for _, canvas in canvases do Draw(canvas) end
end


function MapCircles.Places(places: { any }, shown: (any) -> boolean)
	local key, list = "", {}
	for _, place in places do
		if not place.R or not shown(place) then continue end
		key ..= ("%d %d %d|"):format(place.Pos.X, place.Pos.Y, place.R)
		table.insert(list, place)
	end
	if key == drawn then return end
	drawn = key
	local kinds: { [string]: any } = require(script.Parent.MapWorld).Kinds
	around = {}
	for _, place in list do
		table.insert(around, { X = place.Pos.X, Z = place.Pos.Y, R = place.R, Picked = false, Colour = kinds[place.Kind].Color })
	end
	for _, canvas in canvases do Draw(canvas) end
end

return MapCircles
