


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local GuiService = game:GetService("GuiService")
local ContextActionService = game:GetService("ContextActionService")

local TweenService = game:GetService("TweenService")

local MapWorld = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapWorld"))
local HudLayout = require(ReplicatedStorage.Client:WaitForChild("HudLayout"))
local MapMarkers = require(ReplicatedStorage.Client:WaitForChild("MapMarkers"))
local MapLegend = require(ReplicatedStorage.Client:WaitForChild("MapLegend"))
local RacePath = require(ReplicatedStorage.Client:WaitForChild("RacePath"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local Player = Players.LocalPlayer
local PlayerGui = Player:WaitForChild("PlayerGui")
local Camera = workspace.CurrentCamera
local Colors = MapWorld.Colors
local theme = UIStyle.Current()
local WHITE, GREY = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local BOX = theme.HudBox or theme.Small
local EDGE = BOX.Stroke or { Thickness = 1.2, Transparency = 0.82 }
local JOB_COLOR = MapMarkers.GOLD

local MIN, SIZE = MapWorld.Min, MapWorld.Size
local MINI_ZOOM, MINI_ZOOM_CAR = 0.55, 0.32
local PIN_COLORS = MapMarkers.Colours
local MAX_PINS = 10


local PIN_ICONS = MapMarkers.Icons
local OLD_ICONS = { ["⚑"] = "▲", ["☠"] = "×" }
local HttpService = game:GetService("HttpService")

local function New(class: string, props: { [string]: any }, children: { Instance }?)
	local object = Instance.new(class)
	for key, value in props do
		if key ~= "Parent" then (object :: any)[key] = value end
	end
	for _, child in children or {} do child.Parent = object end
	object.Parent = props.Parent
	return object
end


local function ToCanvas(x: number, z: number): Vector2
	return Vector2.new(SIZE.X - (x - MIN.X), SIZE.Y - (z - MIN.Y))
end

local function Root(): BasePart?
	local character = Player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end




local function BuildCanvas()
	local canvas = New("Frame", { Name = "Canvas", BackgroundColor3 = Colors.Void, BorderSizePixel = 0,
		Size = UDim2.fromOffset(SIZE.X, SIZE.Y), ZIndex = 1 })
	local sheet = New("Frame", { Name = "Sheet", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ClipsDescendants = true, Parent = canvas })
	New("UIScale", { Parent = canvas })
	New("UIStroke", { Name = "Outline", Color = WHITE, Thickness = EDGE.Thickness, Transparency = EDGE.Transparency,
		ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Parent = canvas })
	local photo = MapWorld.Photo
	local shift = photo.Origin - MapWorld.Min
	for _, t in photo.Tiles do

		New("ImageLabel", { Name = "Photo", BackgroundTransparency = 1, Image = t[1], ZIndex = 1, Rotation = 180,
			Position = UDim2.fromOffset(SIZE.X - (shift.X + t[2] + t[4]), SIZE.Y - (shift.Y + t[3] + t[5])),
			Size = UDim2.fromOffset(t[4], t[5]), Parent = sheet })
	end
	RacePath.Attach(canvas, ToCanvas)
	require(ReplicatedStorage.Client:WaitForChild("MapCircles")).Attach(canvas, ToCanvas)
	require(ReplicatedStorage.Client:WaitForChild("SubwayLines")).Attach(canvas, ToCanvas)
	return canvas
end




local function Badge(color: Color3, glyph: string?, size: number, z: number, image: string?, info: any?)
	if image then
		return New("ImageLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1, Image = image, ZIndex = z })
	end
	if info and (info.Glyph or info.Disc or info.Drawn) then
		local edge = math.max(1, size / 16)
		local disc = Badge(color, nil, size - 2 * edge, z)
		disc.UIStroke.Thickness, disc.UIStroke.Transparency = edge, 0
		if info.Drawn then
			require(ReplicatedStorage.Client.BikeGlyph).Draw(disc, size, z)
			return disc
		end
		local middle = { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), BackgroundTransparency = 1, Name = "Glyph", Parent = disc }
		if info.Glyph then
			local sheet, at = info.Glyph[1], info.Glyph[2]
			middle.Size, middle.Image = UDim2.fromScale(0.72, 0.72), sheet
			if at then middle.ImageRectSize, middle.ImageRectOffset = Vector2.new(102, 102), Vector2.new(at % 5, at // 5) * 102 end
			New("ImageLabel", middle)
		else
			middle.Size, middle.Text, middle.TextColor3, middle.FontFace, middle.TextScaled = UDim2.fromScale(0.86, 0.86), glyph, WHITE, theme.Bold, true
			New("TextLabel", middle)
		end
		return disc
	end
	if glyph and glyph ~= "" then
		return New("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size),
			BackgroundTransparency = 1, Text = glyph, TextColor3 = color, FontFace = theme.Bold, TextScaled = true, ZIndex = z },
			{ New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = math.max(1.5, size / 9) }) })
	end
	return New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(size, size),
		BackgroundColor3 = color, ZIndex = z }, {
		New("UICorner", { CornerRadius = UDim.new(0.5, 0) }),
		New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5, Transparency = 0.35 }),
	})
end

local function Arrow(z: number)
	return New("TextLabel", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(22, 22), BackgroundTransparency = 1,
		Text = "▲", TextColor3 = WHITE, TextScaled = true, FontFace = Font.new("rbxasset://fonts/families/Arial.json"), ZIndex = z },
		{ New("UIStroke", { Color = Color3.new(0, 0, 0), Thickness = 1.5 }) })
end



local shapes, grid
local bigCanvas, miniCanvas
local places = {}
local filter = MapLegend.State()
local hiddenPlaces: { [string]: boolean } = {}
filter.Changed = function(alone, all)
	for key, off in hiddenPlaces do
		if all or alone and not off then hiddenPlaces[key] = nil end
	end
	require(ReplicatedStorage.Client:WaitForChild("SubwayLines")).Show(filter.Shown.Subway == true, filter.Only() == "Subway")
end
local function PlaceKey(place): string
	if place.KeyAt == place.Pos then return place.Key end
	place.KeyAt = place.Pos
	place.Key = ("%s|%s|%d|%d"):format(place.Kind, place.Name or "", place.Pos.X, place.Pos.Y)
	return place.Key
end
local function PlaceShown(place): boolean
	if not place.Pos then return false end
	local off = hiddenPlaces[PlaceKey(place)]
	if off ~= nil then return not off end
	return filter.Shown[place.Kind] == true
end
require(ReplicatedStorage.Client:WaitForChild("MapChoice")).Keep(filter, hiddenPlaces, function(key)
	for _, place in places do if place.Pos and PlaceKey(place) == key then return true end end
	return false
end)
local FillResults: (() -> ())?
local pins = {}
local EditPin, CloseEditor
local ways
local SetWaypoint: (Vector2?, number?) -> ()



local bigGui = New("ScreenGui", { Name = "WorldMap", ResetOnSpawn = false, IgnoreGuiInset = true, ClipToDeviceSafeArea = false, DisplayOrder = 250,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false, Parent = PlayerGui })
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuPrompts"))(bigGui, "Enabled", true)

local backdrop = New("TextButton", { Name = "Backdrop", Text = "", AutoButtonColor = false, BackgroundColor3 = Color3.new(0, 0, 0),
	BackgroundTransparency = 0.45, BorderSizePixel = 0, Position = UDim2.fromOffset(-200, -200), Size = UDim2.new(1, 400, 1, 400), ZIndex = 0, Parent = bigGui })

local window = New("CanvasGroup", { Name = "Window", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
	Size = UDim2.fromScale(0.72, 0.8), BackgroundColor3 = Colors.Void, BorderSizePixel = 0, ZIndex = 1, Parent = bigGui }, {
	New("UICorner", { CornerRadius = UDim.new(0, theme.Panel.Corner) }),
	New("UISizeConstraint", { MaxSize = Vector2.new(1400, 950) }),
})
local windowEdge = New("Frame", { Name = "Border", AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromScale(0.72, 0.8),
	BackgroundTransparency = 1, ZIndex = 2, Parent = bigGui }, {
	New("UICorner", { CornerRadius = UDim.new(0, theme.Panel.Corner) }),
	New("UIStroke", { Color = WHITE, Thickness = EDGE.Thickness, Transparency = EDGE.Transparency }),
	New("UISizeConstraint", { MaxSize = Vector2.new(1400, 950) }),
})
local catcher = New("TextButton", { Name = "Catcher", Text = "", AutoButtonColor = false, BackgroundColor3 = Colors.Void,
	BorderSizePixel = 0, Size = UDim2.fromScale(1, 1), ZIndex = 0, Parent = window })
local bigIcons = New("Frame", { Name = "Icons", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 100, Parent = window })
local bigArrow = Arrow(160)
bigArrow.Size = UDim2.fromOffset(24, 24)
bigArrow.Parent = bigIcons

local function WayColour(): Color3 return PIN_COLORS[PlayerSettings.Get("WaypointColour")] or Colors.Route end
local function WayIcon(): string return PIN_ICONS[PlayerSettings.Get("WaypointIcon")] or "" end
local function PinBadge(color: Color3, icon: string, big: boolean, z: number)
	local size = if icon == "" then (if big then 16 else 12) else (if big then 22 else 16)
	return Badge(color, icon, size, z, MapMarkers.Image(icon))
end

local gridFrame = New("Frame", { Name = "Grid", BackgroundTransparency = 1, ZIndex = 60, Parent = window })
do
	local cell = SIZE.X / MapMarkers.COLUMNS
	local rows = math.ceil(SIZE.Y / cell)
	for i = 0, MapMarkers.COLUMNS do
		New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 60,
			Position = UDim2.fromScale(i / MapMarkers.COLUMNS, 0), Size = UDim2.new(0, 1, 1, 0), Parent = gridFrame })
	end
	for i = 0, rows do
		New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.72, BorderSizePixel = 0, ZIndex = 60,
			Position = UDim2.fromScale(0, math.min(i * cell / SIZE.Y, 1)), Size = UDim2.new(1, 0, 0, 1), Parent = gridFrame })
	end
	for row = 1, rows do
		for column = 1, MapMarkers.COLUMNS do
			UIStyle.Label(string.char(64 + column) .. row, 14, { FontFace = theme.Bold, ZIndex = 61,
				Position = UDim2.new((column - 1) / MapMarkers.COLUMNS, 4, (row - 1) * cell / SIZE.Y, 2), Size = UDim2.fromOffset(30, 16), Parent = gridFrame })
		end
	end
end

UIStyle.Label("Brimsdon", 22, { Name = "Town", Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(200, 28), ZIndex = 210, Parent = window })
local status = UIStyle.Label("", 16, { Position = UDim2.fromOffset(16, 38), Size = UDim2.fromOffset(200, 20), ZIndex = 210, Parent = window })
local function Say(text: string, colour: Color3?) status.Text, status.TextColor3 = text, colour or WHITE end

local function touch(): boolean return UIStyle.Touch() end

local function Tag(props: { [string]: any }): TextLabel
	local tag = New("TextLabel", { AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromOffset(0, 26), FontFace = theme.Bold, TextSize = 14, TextColor3 = WHITE },
		{ New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
	for k, v in props do tag[k] = v end
	UIStyle.Dress(tag, theme.Panel)
	UIStyle.Outline(tag)
	tag:SetAttribute("Solid", true)
	return tag
end
local hints = Tag({ ZIndex = 210, Parent = window })
local function HintText(): string return if touch() then "Tap to set a waypoint" else "Right-click: waypoint\nShift+click: pin" end
local tooltip = Tag({ Text = "", Visible = false, ZIndex = 220, Parent = window })


local side = New("Frame", { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -14, 0, 14), Size = UDim2.fromOffset(200, 0),
	AutomaticSize = Enum.AutomaticSize.Y, ZIndex = 200, Parent = window }, {
	New("UIListLayout", { Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
})
UIStyle.Dress(side, theme.Panel)
side:SetAttribute("Solid", true)
New("TextLabel", { Name = "Hints", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 38), FontFace = theme.Font, TextSize = 13, TextColor3 = GREY, LayoutOrder = 99, ZIndex = 201, Parent = side })

local sideButtons = New("Frame", { Name = "Buttons", BackgroundColor3 = theme.Panel.Color, BackgroundTransparency = 1, LayoutOrder = 1, ZIndex = 201, Parent = side }, {
	New("UIGridLayout", { CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UICorner", { CornerRadius = UDim.new(0, theme.Panel.Corner) }), New("UIPadding", {}) })
sideButtons:SetAttribute("Solid", true)
local function SideButton(text: string, order: number): TextButton
	return UIStyle.TextButton(text, { TextSize = 14, TextWrapped = true, LayoutOrder = order, ZIndex = 201, Parent = sideButtons }, true)
end
local centreButton = SideButton("Centre", 1)
local clearButton = SideButton("Clear route", 2)
local pinButton = SideButton("Pin: off", 3)
local clearPinsButton = SideButton("Clear pins", 4)


local legend = New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 0),
	CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y, ScrollBarThickness = 4, ScrollBarImageColor3 = WHITE, ScrollingDirection = Enum.ScrollingDirection.Y,
	LayoutOrder = 10, ZIndex = 201, Parent = side }, { New("UIListLayout", { Padding = UDim.new(0, 2), SortOrder = Enum.SortOrder.LayoutOrder }) })

local function TypeBox(hint: string, props: { [string]: any }): TextBox
	local box = New("TextBox", { Text = "", PlaceholderText = hint, PlaceholderColor3 = GREY, ClearTextOnFocus = false, FontFace = theme.Font, TextSize = 15,
		TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left }, { New("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }) })
	for k, v in props do box[k] = v end
	UIStyle.Dress(box, BOX)
	return box
end
local searchBox = TypeBox("Search", { Name = "Search", ZIndex = 201, Parent = New("Frame", { Name = "Top", BackgroundTransparency = 1, LayoutOrder = 0, ZIndex = 201, Parent = side }, {
	UIStyle.TextButton("X", { Name = "Close", AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0), Size = UDim2.fromOffset(44, 44), ZIndex = 201 }, true) }) })
local results = legend:Clone()
results.Name, results.Visible, results.Parent = "Results", false, side


local switches = {}
for _, switch in { { "Grid", "MapGrid", "▦" }, { "My markers", "MapMine", "★" }, { "Crew markers", "MapCrew", "☺" }, { "Compass", "HudCompass", "◎" } } do
	local row = New("TextButton", { Size = UDim2.new(1, -6, 0, 24), Text = "", AutoButtonColor = false, BackgroundTransparency = 1,
		ZIndex = 201, Parent = legend })
	local badge = Badge(WHITE, switch[3], 18, 202)
	badge.Position = UDim2.new(0, 24, 0.5, 0)
	badge.Parent = row
	local label = UIStyle.Label(switch[1], 15, { Position = UDim2.fromOffset(42, 0), Size = UDim2.new(1, -42, 1, 0), ZIndex = 202, Parent = row })
	local function Show()
		local on = PlayerSettings.Get(switch[2]) == 1
		label.TextTransparency, badge.TextTransparency = if on then 0 else 0.6, if on then 0 else 0.7
		if switch[2] == "MapGrid" then gridFrame.Visible = on end
	end
	row.Activated:Connect(function() PlayerSettings.Set(switch[2], 1 - PlayerSettings.Get(switch[2])) end)
	PlayerSettings.Changed:Connect(Show)
	Show()
	table.insert(switches, row)
end
local FitWindow: () -> ()
local LegendTip = MapLegend.Build(legend, filter, MapWorld.Kinds, function(info) return Badge(info.Color, info.Letter, 20, 202, info.Image, info) end,
	function() FitWindow() end, switches)



local function RowHigh(): number return if touch() then 44 else 24 end
FitWindow = function()
	local phone, high = touch(), RowHigh()
	local above, below = GuiService:GetGuiInset().Y + 4, 8
	for _, frame in { window, windowEdge } do
		frame.Size = if phone then UDim2.new(0.9, 0, 1, -above - below) else UDim2.fromScale(0.72, 0.8)
		frame.Position = UDim2.new(0.5, 0, 0.5, if phone then (above - below) / 2 else 0)
	end
	hints.AnchorPoint, hints.Position, hints.Visible = Vector2.new(0, 1), UDim2.new(0, 14, 1, -70), phone
	side.Hints.Visible = not phone
	window.Town.Visible = not phone
	status.Position = UDim2.fromOffset(16, if phone then 12 else 38)
	hints.Text, side.Hints.Text = HintText(), HintText()
	LegendTip(phone)
	local sideWide = if phone then math.min(220, math.round(window.AbsoluteSize.X * 0.37)) else 200
	side.Size = UDim2.fromOffset(sideWide, 0)
	local TvSize = require(ReplicatedStorage.Client:WaitForChild("TvSize"))
	local times = TvSize.Window()
	for _, object in { side, tooltip } do TvSize.Grow(object, TvSize.Window) end
	if (sideButtons.Parent == window) ~= phone then
		sideButtons.Parent = if phone then window else side
		sideButtons:RemoveTag(UIStyle.BOX_TAG)
		if phone then UIStyle.Follow(sideButtons) end
	end
	local pad = UDim.new(0, if phone then 4 else 0)
	sideButtons.UIPadding.PaddingTop, sideButtons.UIPadding.PaddingLeft, sideButtons.UIPadding.PaddingRight = pad, pad, pad
	sideButtons.BackgroundTransparency = if phone then theme.Panel.Transparency else 1
	sideButtons.AnchorPoint, sideButtons.Position = Vector2.new(0, if phone then 1 else 0), UDim2.new(0, if phone then 14 else 0, if phone then 1 else 0, if phone then -10 else 0)
	sideButtons.Size = if phone then UDim2.new(1, -sideWide - 38, 0, 52) else UDim2.new(1, 0, 0, 132)
	sideButtons.UIGridLayout.CellSize = if phone then UDim2.new(0.25, -4, 0, 44) else UDim2.new(1, 0, 0, 30)
	local top = searchBox.Parent
	top.Size, top.Close.Size = UDim2.new(1, 0, 0, if phone then 44 else 30), UDim2.fromOffset(44, if phone then 44 else 30)
	searchBox.Size = UDim2.new(1, -48, 1, 0)
	local rows = 0
	for _, row in legend:GetChildren() do
		if not row:IsA("GuiObject") then continue end
		if row.Visible then rows += 1 end
		row.Size = UDim2.new(1, -12, 0, if row.Name == "Tip" then 24 else high)
	end

	local room = (window.AbsoluteSize.Y - 28) / times - 20 - (if phone then 44 + 4 else 132 + 30 + 8 + 40)
	legend.Size = UDim2.new(1, 0, 0, math.clamp(room, 80, rows * (high + 2)))
	results.Size = legend.Size
end
FitWindow()
window:GetPropertyChangedSignal("AbsoluteSize"):Connect(FitWindow)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(FitWindow)

local zoom, origin = 1, Vector2.zero
local pinMode = false

local function FitZoom(): number
	local view = MapLegend.Room(window, side)
	return math.min(view.X / SIZE.X, view.Y / SIZE.Y) * (if touch() then 0.84 else 0.92)
end

local function ToScreen(x: number, z: number): Vector2
	return origin + ToCanvas(x, z) * zoom
end
local function FromScreen(p: Vector2): Vector2
	local c = (p - origin) / zoom
	return Vector2.new(MIN.X + SIZE.X - c.X, MIN.Y + SIZE.Y - c.Y)
end

local function ClampView()
	local view = MapLegend.Room(window, side)
	local w, h = SIZE.X * zoom, SIZE.Y * zoom

	local loose = math.clamp((zoom / FitZoom() - 1) / 0.5, 0, 1) / 2
	local function Axis(o, viewSize, mapSize)
		local middle, extra = (viewSize - mapSize) / 2, viewSize * loose
		local room = math.max(mapSize - viewSize, 0) / 2 + extra
		return math.clamp(o, middle - room, middle + room)
	end
	origin = Vector2.new(Axis(origin.X, view.X, w), Axis(origin.Y, view.Y, h))
end

local function RouteThickness(lines: Frame, px: number)
	for _, line in lines:GetChildren() do
		line.Size = UDim2.fromOffset(line.Size.X.Offset, px)
	end
end

local function ApplyBig()
	ClampView()
	gridFrame.Position, gridFrame.Size = UDim2.fromOffset(origin.X, origin.Y), UDim2.fromOffset(SIZE.X * zoom, SIZE.Y * zoom)
	if bigCanvas then
		bigCanvas.Position = UDim2.fromOffset(origin.X, origin.Y)
		bigCanvas.UIScale.Scale = zoom
		bigCanvas.Outline.Thickness = EDGE.Thickness / zoom
		if ways then
			for _, way in ways do RouteThickness(bigCanvas[way.Folder], way.Thick(zoom)) end
		end
		RouteThickness(bigCanvas.Race, 6 / zoom)
		require(ReplicatedStorage.Client.MapCircles).Thick(bigCanvas, 2 / zoom)
		require(ReplicatedStorage.Client.SubwayLines).Zoom(bigCanvas, zoom)
	end
end

window:GetPropertyChangedSignal("AbsoluteSize"):Connect(ApplyBig)

local function ZoomAt(point: Vector2, factor: number)
	local fit = FitZoom()
	local new = math.clamp(zoom * factor, fit, 4)
	origin = point - (point - origin) * (new / zoom)
	zoom = new
	ApplyBig()
end
require(ReplicatedStorage.Client:WaitForChild("SubwayLines")).Key(window, filter, function() ZoomAt(window.AbsoluteSize / 2, 0) end)

local function CentreOn(x: number, z: number)
	origin = MapLegend.Room(window, side) / 2 - ToCanvas(x, z) * zoom
	ApplyBig()
end



local function MakePlaceIcons(place)
	local info = MapWorld.Kinds[place.Kind]
	place.Big = Badge(info.Color, info.Letter, if info.Minor then 17 else 24, if info.Minor then 109 else 110, info.Image, info)
	place.Big.Parent = bigIcons
	if MapMarkers.Note(place.Name, place.R) then
		place.Note = UIStyle.Label("", 13, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 1, 0), Size = UDim2.fromOffset(160, 16),
			TextXAlignment = Enum.TextXAlignment.Center, FontFace = theme.Bold, ZIndex = 111, Parent = place.Big })
	end
	place.Mini = Badge(info.Color, info.Letter, if info.Minor then 14 else 18, if info.Minor then 29 else 30, info.Image, info)
end

local miniIcons

local function RefreshPlaces()

	local list = {}

	for name, x, z in string.gmatch(Player:GetAttribute("Homes") or "", "([^|\n]+)|(%-?%d+)|(%-?%d+)") do
		local at = Vector2.new(tonumber(x) :: number, tonumber(z) :: number)
		table.insert(list, { Kind = "Home", Name = if #list == 0 then "Your home" else name, Pos = at, Door = at })
	end
	for _, m in ReplicatedStorage:WaitForChild("MapData"):WaitForChild("Markers"):GetChildren() do
		if not table.find(MapWorld.KindOrder, m:GetAttribute("Kind")) then continue end
		table.insert(list, { Kind = m:GetAttribute("Kind"), Name = m:GetAttribute("Label"), Pos = Vector2.new(m:GetAttribute("X"), m:GetAttribute("Z")),
			Door = MapMarkers.Door(m), R = m:GetAttribute("R") })
	end

	local moved: { [any]: Vector2 } = {}
	local old = {}
	for _, place in places do
		old[PlaceKey(place)] = place
		for _, way in ways do
			if not way.At or place.Door ~= way.At then continue end
			for _, new in list do
				if PlaceKey(new) == PlaceKey(place) and new.Door ~= way.At then moved[way] = new.Door end
			end
		end
	end
	places = list
	for _, place in places do
		local same = old[PlaceKey(place)]
		if same and same.Big then
			place.Big, place.Mini, place.Note, same.Big = same.Big, same.Mini, same.Note, nil
		else
			MakePlaceIcons(place)
		end
		if place.Mini and not place.Mini.Parent then place.Mini.Parent = miniIcons end
	end
	for _, place in old do
		if not place.Big then continue end
		place.Big:Destroy()
		if place.Mini then place.Mini:Destroy() end
	end
	if FillResults then FillResults() end
	for way, to in moved do way.Move(to) end
end


local shareToken = 0
local function ShareWaypoint()
	shareToken += 1
	local token = shareToken
	task.delay(0.3, function()
		local remote = token == shareToken and ReplicatedStorage.RemoteEvents:FindFirstChild("ShareWaypoint")
		if not remote then return end
		local at = ways.Own.At or ways.Game.At
		if at then
			remote:FireServer(at.X, at.Y, PlayerSettings.Get("WaypointColour"), WayIcon())
		else
			remote:FireServer()
		end
	end)
end

do
	local MapWay = require(ReplicatedStorage.Client:WaitForChild("MapWay"))
	local function Make(name: string, z: number, wide: number, colour: () -> Color3, icon: () -> string)
		return MapWay.new({ Name = name, ZIndex = z, Wide = wide, Lead = name == "Game", Colour = colour, Icon = icon, Badge = PinBadge, ToCanvas = ToCanvas,
			Say = function(text: string) Say(text, if text == "No road" then RED else nil) end, Big = bigIcons, Mini = function() return miniIcons end, Changed = ShareWaypoint })
	end
	ways = { Game = Make("Game", 89, 4, function() return JOB_COLOR end, function() return "" end), Own = Make("Own", 90, 0, WayColour, WayIcon) }
end
function SetWaypoint(pos: Vector2?, reach: number?) ways.Own.Set(pos, reach) end

local function ClearWay()
	if ways.Own.At then ways.Own.Set(nil) else ways.Game.Set(nil) end
end

local function WayAt(screen: Vector2): any
	for _, way in { ways.Own, ways.Game } do
		if way.At and (ToScreen(way.At.X, way.At.Y) - screen).Magnitude < (if touch() then 22 else 14) then return way end
	end
	return nil
end



local jobMark
local function MarkJob(pos: Vector2?, name: string?)
	if jobMark then
		jobMark.Big:Destroy()
		jobMark.Mini:Destroy()
		jobMark = nil
	end
	if not pos then return end
	local function Mark(size: number, z: number, text: number): Frame
		local mark = Badge(JOB_COLOR, nil, size, z)
		UIStyle.Label(name or "", text, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 0, -3), Size = UDim2.fromOffset(160, text + 2),
			TextXAlignment = Enum.TextXAlignment.Center, TextColor3 = JOB_COLOR, FontFace = theme.Bold, ZIndex = z + 1, Parent = mark })
		return mark
	end
	jobMark = { Pos = pos, Big = Mark(20, 155, 18), Mini = Mark(14, 55, 12) }
	jobMark.Mini.TextLabel.Visible = false
	jobMark.Big.Parent = bigIcons
	jobMark.Mini.Parent = miniIcons
end



local setWaypointEvent = Instance.new("BindableEvent")
setWaypointEvent.Name = "SetWaypoint"
setWaypointEvent.Event:Connect(function(pos: Vector2?, reach: number?, game: boolean?)
	if game then ways.Game.Set(pos, reach) elseif pos then SetWaypoint(pos, reach) else ClearWay() end
end)
setWaypointEvent.Parent = script

task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("JobWaypoint", 60)
	if remote then
		remote.OnClientEvent:Connect(function(pos: Vector2?, name: string?)
			MapMarkers.Job = pos
			ways.Game.Set(pos, 6)
			MarkJob(if name then pos else nil, name)
		end)
	end
end)


local function DrawPin(pin)
	if pin.Big then pin.Big:Destroy() end
	if pin.Mini then pin.Mini:Destroy() end
	local color = PIN_COLORS[pin.Color] or WHITE
	pin.Big = PinBadge(color, pin.Icon, true, 140)
	pin.Big.Parent = bigIcons
	pin.Mini = PinBadge(color, pin.Icon, false, 40)
	pin.Mini.Parent = miniIcons
end


local saveRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("SaveMapPins", 30)
local saveToken: number? = nil
local function SavePins()
	if not saveToken then return end
	local list = {}
	for _, pin in pins do
		table.insert(list, { X = math.round(pin.Pos.X), Z = math.round(pin.Pos.Y), C = pin.Color, I = pin.Icon, N = pin.Name, F = pin.Fav or nil, P = pin.Private or nil })
	end
	Player:SetAttribute("MapPins", HttpService:JSONEncode(list))

	saveToken += 1
	local token = saveToken
	task.delay(0.7, function()
		if token == saveToken and saveRemote then saveRemote:FireServer(list) end
	end)
end

local function AddPin(pos: Vector2, data: { [string]: any }?)
	if not saveToken then
		Say("Pins still loading", RED)
		return nil
	end
	if #pins >= MAX_PINS then
		Say("Pins full", RED)
		return nil
	end
	local pin = { Pos = pos, Color = (#pins % 6) + 1, Icon = "", Name = "Point " .. (#pins + 1), Fav = false }
	if data then
		pin.Color = if PIN_COLORS[data.C] then data.C else pin.Color
		local icon = OLD_ICONS[data.I] or data.I
		pin.Icon = if table.find(PIN_ICONS, icon) then icon else ""
		pin.Name = if type(data.N) == "string" and data.N ~= "" then data.N else pin.Name
		pin.Fav = data.F == true
		pin.Private = data.P == true
	end
	DrawPin(pin)
	table.insert(pins, pin)
	return pin
end

local function RemovePin(pin)
	pin.Big:Destroy()
	pin.Mini:Destroy()
	table.remove(pins, table.find(pins, pin))
end




local miniGui = New("ScreenGui", { Name = "Minimap", ResetOnSpawn = false, DisplayOrder = 4,
	ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Parent = PlayerGui })
local miniFrame = New("CanvasGroup", { Name = "Minimap", BackgroundColor3 = Colors.Void, BorderSizePixel = 0,
	Position = UDim2.new(0, 12, 1, -232), Size = UDim2.fromOffset(220, 220), Visible = false, Parent = miniGui },
	{ New("UICorner", { CornerRadius = UDim.new(0, BOX.Corner) }) })
local mini = { Up = false, On = true, Folded = false, Round = false, Turn = true, Zoom = 1 }
mini.Fold, mini.Sums = require(ReplicatedStorage.Client:WaitForChild("HudFold")), require(ReplicatedStorage.Client:WaitForChild("FoldLayout"))
mini.Tv = require(ReplicatedStorage.Client:WaitForChild("TvSize"))
local function ShowMini() miniGui.Enabled = not Player:GetAttribute("HudCovered") end
Player:GetAttributeChangedSignal("HudCovered"):Connect(ShowMini)
require(ReplicatedStorage:WaitForChild("ScreenFlow")).HudBack:Connect(ShowMini)
local miniEdge = New("UIStroke", { Color = WHITE, Thickness = EDGE.Thickness, Transparency = EDGE.Transparency, Parent = miniFrame })
local rotor = New("Frame", { Name = "Rotor", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(0, 0), Parent = miniFrame })

local iconRotor = rotor:Clone()
iconRotor.Name, iconRotor.ZIndex, iconRotor.Parent = "IconRotor", 30, miniFrame
miniIcons = New("Frame", { Name = "Icons", BackgroundTransparency = 1, Size = UDim2.fromOffset(0, 0), Parent = iconRotor })


mini.Edge = New("Frame", { Name = "EdgeIcons", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 31, Parent = miniFrame })
rotor:GetPropertyChangedSignal("Visible"):Connect(function() mini.Edge.Visible = rotor.Visible end)
local miniArrow = Arrow(60)
miniArrow.Size = UDim2.fromOffset(18, 18)
miniArrow.Position = UDim2.fromScale(0.5, 0.5)
miniArrow.Parent = miniFrame
do
	for _, way in ways do way.Look() end
	local function Look(): number return PlayerSettings.Get("WaypointColour") * 100 + PlayerSettings.Get("WaypointIcon") end
	local was = Look()
	PlayerSettings.Changed:Connect(function()
		if Look() == was then return end
		was = Look()
		ways.Own.Look()
	end)
end
local miniSquare = New("TextLabel", { Name = "Square", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -7, 1, -4),
	Size = UDim2.fromOffset(40, 18), Text = "", FontFace = theme.Bold, TextSize = 16, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Right,
	ZIndex = 65, Parent = miniFrame })
UIStyle.Outline(miniSquare)
mini.Away = New("TextLabel", { Name = "Away", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), RichText = true, Text = "", FontFace = theme.Bold, TextSize = 16,
	TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextYAlignment = Enum.TextYAlignment.Bottom, Size = UDim2.fromOffset(90, 40), ZIndex = 65, Parent = miniFrame })
UIStyle.Outline(mini.Away)
local miniOpen = New("TextButton", { Text = "", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 70, Parent = miniFrame })


mini.Tab = UIStyle.Label("Map", 14, { Name = "Tab", FontFace = theme.Bold, Size = UDim2.fromScale(1, 1), Visible = false, ZIndex = 66, Parent = miniFrame })
New("UIPadding", { PaddingLeft = UDim.new(0, 8), Parent = mini.Tab })
UIStyle.Dress(mini.Tab, { Color = BOX.Color, Transparency = BOX.Transparency, Corner = 0 })


local miniSize = 0
local function PlaceMini()
	local touch = UIStyle.Touch()
	miniGui.ScreenInsets = if touch then Enum.ScreenInsets.CoreUISafeInsets else Enum.ScreenInsets.DeviceSafeInsets
	local screen = miniGui.AbsoluteSize
	miniSize = math.round(math.min(screen.X * 0.1156, screen.Y * 0.2268) * if touch then 1.3 else 1)
	local _, area = HudLayout.Area()
	if area.X > 0 then miniSize = math.round(math.min(miniSize * HudLayout.Size("Map"), area.X, area.Y)) end
	if mini.Fold.Is("Map", mini.Fold.Large) then

		local room = if touch then Camera.ViewportSize.Y / 2 - GuiService:GetGuiInset().Y - screen.Y * 0.017 else area.Y / 2
		miniSize = mini.Sums.Large(miniSize, room)
	end
	local words = mini.Tv.Hud()
	mini.Tab.TextSize = math.round(14 * words)
	for _, label in { miniSquare, mini.Away } do mini.Tv.Grow(label, mini.Tv.Hud) end
	miniFrame.Size = if mini.Folded then UDim2.fromOffset(math.round(66 * words), math.round(28 * words)) else UDim2.fromOffset(miniSize, miniSize)

	HudLayout.Put("Map", miniFrame, Vector2.new(0, if touch then 0 else 1),
		UDim2.new(0, math.round(screen.X * 0.00645), if touch then 0 else 1, math.round(screen.Y * if touch then 0.017 else -0.027)))
end
miniGui:GetPropertyChangedSignal("AbsoluteSize"):Connect(PlaceMini)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(PlaceMini)
HudLayout.Watch("Map", function(own)
	mini.On, mini.Round, mini.Turn, mini.Zoom = HudLayout.On("Map"), own.k == 2, own.w == 1, ({ 1.5, 1, 0.65 })[own.z + 1]
	mini.Folded = own.f == mini.Fold.Folded
	for _, part in { rotor, iconRotor, miniArrow, miniSquare, mini.Away } do part.Visible = not mini.Folded end
	mini.Tab.Visible, miniFrame.BackgroundTransparency = mini.Folded, if mini.Folded then 1 else 0
	miniFrame.UICorner.CornerRadius = if mini.Round and not mini.Folded then UDim.new(0.5, 0) else UDim.new(0, BOX.Corner)
	miniEdge.Color, miniEdge.Transparency = HudLayout.Colour("Map", WHITE), if own.c then 0.2 else EDGE.Transparency
	miniFrame.GroupTransparency = HudLayout.Clear("Map", 0)

	miniSquare.AnchorPoint = Vector2.new(if mini.Round then 0.5 else 1, 1)
	miniSquare.Position = if mini.Round then UDim2.new(0.5, 0, 1, -4) else UDim2.new(1, -7, 1, -4)
	miniSquare.TextXAlignment = if mini.Round then Enum.TextXAlignment.Center else Enum.TextXAlignment.Right
	mini.Away.AnchorPoint = Vector2.new(if mini.Round then 0.5 else 0, 1)
	mini.Away.Position = if mini.Round then UDim2.new(0.5, 0, 1, -20) else UDim2.new(0, 7, 1, -4)
	mini.Away.TextXAlignment = if mini.Round then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
	PlaceMini()
end)
mini.Fold.Add("Map", miniFrame, Vector2.new(5, 14), true)

local miniZoom = MINI_ZOOM
local function Rotate(v: Vector2, degrees: number): Vector2
	local r = math.rad(degrees)
	local c, s = math.cos(r), math.sin(r)
	return Vector2.new(v.X * c - v.Y * s, v.X * s + v.Y * c)
end

local lastYaw = 0




local CREW_COLORS = {
	Alive = GREEN, Downed = Color3.fromRGB(240, 204, 64), Dead = RED,
}
local crewDots = {}
local function CrewDot(id: number, name: string)
	local dot = crewDots[id]
	if dot then return dot end

	local initial = (name:match("%a") or "?"):upper()
	dot = { Big = Badge(CREW_COLORS.Alive, initial, 18, 145), Mini = Badge(CREW_COLORS.Alive, initial, 14, 45) }
	dot.Label = UIStyle.Label(name, 13, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(1, 4, 0.5, 0), Size = UDim2.fromOffset(120, 16),
		FontFace = theme.Bold, ZIndex = 146, Parent = dot.Big })
	dot.Big.Parent = bigIcons
	dot.Mini.Parent = miniIcons
	crewDots[id] = dot
	return dot
end
task.spawn(function()
	local crewRemote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CrewState", 30)
	if not crewRemote then return end
	crewRemote.OnClientEvent:Connect(function(kind: string, data: any)
		if kind ~= "State" then return end
		local seen = {}
		for _, member in (data and data.Members) or {} do
			local color = CREW_COLORS[member.Status]
			if member.Id ~= Player.UserId and color and member.X and member.Z then
				seen[member.Id] = true
				local dot = CrewDot(member.Id, member.Name)
				dot.Pos = Vector2.new(member.X, member.Z)
				dot.Big.TextColor3, dot.Mini.TextColor3 = color, color
				dot.Label.Text = member.Name
			end
		end
		for id, dot in crewDots do
			if not seen[id] then
				dot.Big:Destroy()
				dot.Mini:Destroy()
				crewDots[id] = nil
			end
		end
	end)
end)

mini.Car = require(ReplicatedStorage.Client:WaitForChild("MapCar")).New(function(size, z, colour, info) return Badge(colour, nil, size, z, nil, info) end, bigIcons, miniIcons)
mini.Track = require(ReplicatedStorage.Client:WaitForChild("ParcelTrack"))
mini.Parcels = mini.Track.New(bigIcons, miniIcons, ToCanvas)


local crewMarks = {}
task.spawn(function()
	local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CrewMarkers", 30)
	if not remote then return end
	remote.OnClientEvent:Connect(function(owners: { any })
		for _, mark in crewMarks do
			mark.Big:Destroy()
			mark.Mini:Destroy()
		end
		table.clear(crewMarks)
		local function Add(owner, data, way: boolean)
			local colour, icon = PIN_COLORS[data.C] or WHITE, data.I or ""
			local mark = { Pos = Vector2.new(data.X, data.Z), Colour = colour, Icon = icon,
				Name = if way then owner.Name .. "'s waypoint" else ("%s (%s)"):format(data.N, owner.Name),
				Big = PinBadge(colour, icon, true, 135), Mini = PinBadge(colour, icon, false, 38) }
			mark.Big.Parent, mark.Mini.Parent = bigIcons, miniIcons
			table.insert(crewMarks, mark)
		end
		for _, owner in owners do
			if owner.Id == Player.UserId then continue end
			if owner.Way then Add(owner, owner.Way, true) end
			for _, pin in owner.Pins do Add(owner, pin, false) end
		end
	end)
end)

MapMarkers.Route = function(): ({ Vector2 }?, number?)
	return ways.Game.Points or ways.Game.Straight, ways.Game.Leg
end

MapMarkers.Shown = function(): boolean return mini.Up end
MapMarkers.List = function(): { any }
	local list = {}
	if PlayerSettings.Get("MapCrew") == 1 then
		for _, mark in crewMarks do table.insert(list, { X = mark.Pos.X, Z = mark.Pos.Y, Colour = mark.Colour, Icon = mark.Icon }) end
	end
	if PlayerSettings.Get("MapMine") == 1 then
		for _, pin in pins do table.insert(list, { X = pin.Pos.X, Z = pin.Pos.Y, Colour = PIN_COLORS[pin.Color] or WHITE, Icon = pin.Icon }) end
	end
	for _, dot in crewDots do
		table.insert(list, { X = dot.Pos.X, Z = dot.Pos.Y, Colour = dot.Big.TextColor3, Icon = dot.Big.Text })
	end
	if ways.Game.At then table.insert(list, { X = ways.Game.At.X, Z = ways.Game.At.Y, Colour = JOB_COLOR, Icon = "", Way = true, Away = ways.Game.Away }) end
	if ways.Own.At then table.insert(list, { X = ways.Own.At.X, Z = ways.Own.At.Y, Colour = WayColour(), Icon = WayIcon(), Way = true, Own = true, Away = ways.Own.Away }) end
	return list
end



local halves: { [GuiObject]: Vector2 } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any
local halvesAt = 0
local function Half(icon: GuiObject): Vector2
	local half = halves[icon]
	if not half then
		half = icon.AbsoluteSize / 2
		if half.X > 0 then halves[icon] = half end
	end
	return half
end



local PHONE_EVERY = 1 / 35
local function UpdateMini(dt: number)
	local root = Root()
	mini.Up = root ~= nil and miniCanvas ~= nil and not bigGui.Enabled
	local shown = mini.Up and mini.On
	miniFrame.Visible = shown
	if not shown or mini.Folded then
		mini.Since = nil
		return
	end
	local size = Vector2.new(miniSize, miniSize)
	local drew = mini.Since == 0
	dt += mini.Since or 0
	mini.Since = if mini.Since and (drew or dt < PHONE_EVERY) and UIStyle.Touch() then dt else 0
	if mini.Since > 0 then return end
	if os.clock() - halvesAt > 3 then
		halvesAt = os.clock()
		table.clear(halves)
		if jobMark then jobMark.Wide = nil end
	end
	local humanoid = root.Parent:FindFirstChildOfClass("Humanoid")
	local target = (if humanoid and humanoid.SeatPart then MINI_ZOOM_CAR else MINI_ZOOM) * mini.Zoom
	miniZoom += (target - miniZoom) * math.min(1, dt * 3)
	if math.abs(target - miniZoom) < 0.002 then miniZoom = target end

	local look = Camera.CFrame.LookVector
	if Vector2.new(look.X, look.Z).Magnitude > 0.05 then lastYaw = math.deg(math.atan2(-look.Z, -look.X)) end

	local turn = if mini.Turn then math.round((-90 - lastYaw) * 10) / 10 else 0
	rotor.Rotation, iconRotor.Rotation = turn, turn
	local spot = MapMarkers.Here() or root.Position
	local here = ToCanvas(spot.X, spot.Z)
	local canvasAt = Vector2.new(math.round(-here.X * miniZoom), math.round(-here.Y * miniZoom))
	miniCanvas.Position = UDim2.fromOffset(canvasAt.X, canvasAt.Y)
	miniCanvas.UIScale.Scale = miniZoom
	local wide = math.round(18 * math.clamp((MINI_ZOOM / miniZoom) ^ 0.5, 1, 1.7))
	if miniArrow.Size.X.Offset ~= wide then miniArrow.Size = UDim2.fromOffset(wide, wide) end
	miniIcons.Position = miniCanvas.Position

	local facing = root.CFrame.LookVector
	miniArrow.Rotation = math.round((math.deg(math.atan2(-facing.Z, -facing.X)) + turn + 90) * 2) / 2

	local half = size / 2

	local function Place(icon: GuiObject, x: number, z: number, clamp: boolean): boolean
		local at = ToCanvas(x, z) * miniZoom
		local offset = Rotate(at + canvasAt, turn)
		local away = if mini.Round then Vector2.new(offset.Magnitude, 0) else Vector2.new(math.abs(offset.X), math.abs(offset.Y))
		local inside = if clamp then math.max(9, Half(icon).X + 1) else 0
		local limit = half - Vector2.new(inside, inside)

		local reach = half + Half(icon)
		local over = away.X <= reach.X and away.Y <= reach.Y
		local k = if clamp then math.max(away.X / limit.X, away.Y / limit.Y) else 0
		if k > 1 then
			local spot, was = offset / k + half, icon.Position
			icon.Parent, icon.Rotation = mini.Edge, 0

			if math.max(math.abs(was.X.Offset - spot.X), math.abs(was.Y.Offset - spot.Y)) > 0.75 then
				icon.Position = UDim2.fromOffset(math.round(spot.X), math.round(spot.Y))
			end
		elseif over then
			icon.Parent, icon.Rotation = miniIcons, -turn
			icon.Position = UDim2.fromOffset(math.round(at.X), math.round(at.Y))
		end
		return over
	end

	local now = os.clock()
	if mini.IconZoom == miniZoom and now - mini.IconsAt < 0.1 then
		for _, set in { places, pins, crewMarks } do
			for _, item in set do
				if item.Mini and item.Mini.Visible and item.Mini.Parent == miniIcons then item.Mini.Rotation = -turn end
			end
		end
	else
		mini.IconZoom, mini.IconsAt = miniZoom, now

		local seek, closest = filter.Only(), math.huge
		mini.Nearest = nil
		require(ReplicatedStorage.Client.MapCircles).Places(places, PlaceShown)
		for _, place in places do
			local shown = PlaceShown(place)
			place.Mini.Visible = shown and Place(place.Mini, place.Pos.X, place.Pos.Y, false)
			if not shown or place.Kind ~= seek then continue end
			local away = (place.Pos - Vector2.new(spot.X, spot.Z)).Magnitude
			if away < closest then mini.Nearest, closest = place, away end
		end
		local mine, crews = PlayerSettings.Get("MapMine") == 1, PlayerSettings.Get("MapCrew") == 1
		for _, pin in pins do
			pin.Mini.Visible = mine and Place(pin.Mini, pin.Pos.X, pin.Pos.Y, false)
		end
		for _, mark in crewMarks do
			mark.Mini.Visible = crews and Place(mark.Mini, mark.Pos.X, mark.Pos.Y, false)
		end
		local square = if PlayerSettings.Get("MapGrid") == 1 then MapMarkers.Square(spot.X, spot.Z) or "" else ""
		if miniSquare.Text ~= square then miniSquare.Text = square end
	end
	if mini.Nearest then
		mini.Nearest.Mini.Visible = true
		Place(mini.Nearest.Mini, mini.Nearest.Pos.X, mini.Nearest.Pos.Y, true)
	end
	for _, dot in crewDots do
		dot.Mini.Visible = true
		Place(dot.Mini, dot.Pos.X, dot.Pos.Y, true)
	end
	mini.CarAt = mini.Car.At()
	mini.Car.Mini.Visible = mini.CarAt ~= nil
	if mini.CarAt then Place(mini.Car.Mini, mini.CarAt.X, mini.CarAt.Y, true) end
	for _, mark in mini.Parcels() do
		mark.Mini.Visible = Place(mark.Mini, mark.At.X, mark.At.Y, mark.Edge) or mark.Edge
		mini.Track.Turn(mark.Mini, mark, turn)
	end
	if jobMark then
		jobMark.Mini.Visible = true
		local label = jobMark.Mini.TextLabel
		label.Visible = Place(jobMark.Mini, jobMark.Pos.X, jobMark.Pos.Y, true)
		if label.Visible then

			local offset = Rotate(ToCanvas(jobMark.Pos.X, jobMark.Pos.Y) * miniZoom + canvasAt, turn)
			if jobMark.Mini.Parent == mini.Edge then offset = Vector2.new(jobMark.Mini.Position.X.Offset, jobMark.Mini.Position.Y.Offset) - half end
			local wide = jobMark.Wide or label.TextBounds.X
			if wide > 0 then jobMark.Wide = wide end
			local room = math.max(half.X - wide / 2 - 4, 0)
			local low = offset.Y < 26 - half.Y
			local right = if offset.Y < 88 - half.Y then math.max(room - 32, -room) else room
			label.Position = UDim2.new(0.5, math.round(math.clamp(offset.X, -room, right) - offset.X), if low then 1 else 0, if low then 17 else -3)
			label.Visible = wide < size.X - (if touch() then 54 else 0)
		end
	end
	for _, way in ways do
		way.Mini.Visible = way.At ~= nil
		if way.At then Place(way.Mini, way.At.X, way.At.Y, true) end
	end
end

local function UpdateBig()
	for _, way in ways do way.DrawBig(zoom) end
	local root = Root()
	if root then
		local spot = MapMarkers.Here() or root.Position
		local p = ToScreen(spot.X, spot.Z)
		bigArrow.Position = UDim2.fromOffset(p.X, p.Y)
		local wide = math.round(24 * math.clamp(zoom ^ -0.4, 1, 1.6))
		bigArrow.Size = UDim2.fromOffset(wide, wide)
		local facing = root.CFrame.LookVector
		bigArrow.Rotation = math.deg(math.atan2(-facing.Z, -facing.X)) + 90
	end
	require(ReplicatedStorage.Client.MapCircles).Places(places, PlaceShown)
	for _, place in places do
		place.Big.Visible = PlaceShown(place)
		if place.Note then place.Note.Text = ("%s  %s"):format(place.Name, MapMarkers.Note(place.Name, place.R) or "") end
		if place.Pos then
			local p = ToScreen(place.Pos.X, place.Pos.Y)
			place.Big.Position = UDim2.fromOffset(p.X, p.Y)
		end
	end
	local mine, crews = PlayerSettings.Get("MapMine") == 1, PlayerSettings.Get("MapCrew") == 1
	for _, pin in pins do
		local p = ToScreen(pin.Pos.X, pin.Pos.Y)
		pin.Big.Visible = mine
		pin.Big.Position = UDim2.fromOffset(p.X, p.Y)
	end
	for _, mark in crewMarks do
		local p = ToScreen(mark.Pos.X, mark.Pos.Y)
		mark.Big.Visible = crews
		mark.Big.Position = UDim2.fromOffset(p.X, p.Y)
	end
	for _, dot in crewDots do
		local p = ToScreen(dot.Pos.X, dot.Pos.Y)
		dot.Big.Position = UDim2.fromOffset(p.X, p.Y)
	end
	mini.CarAt = mini.Car.At()
	mini.Car.Big.Visible = mini.CarAt ~= nil
	if mini.CarAt then
		local p = ToScreen(mini.CarAt.X, mini.CarAt.Y)
		mini.Car.Big.Position = UDim2.fromOffset(p.X, p.Y)
	end
	for _, mark in mini.Parcels() do
		local p = ToScreen(mark.At.X, mark.At.Y)
		mark.Big.Position = UDim2.fromOffset(p.X, p.Y)
		mini.Track.Turn(mark.Big, mark, 0)
	end
	if jobMark then
		local p = ToScreen(jobMark.Pos.X, jobMark.Pos.Y)
		jobMark.Big.Position = UDim2.fromOffset(p.X, p.Y)
	end
	for _, way in ways do
		if not way.At then continue end
		local p = ToScreen(way.At.X, way.At.Y)
		way.Big.Position = UDim2.fromOffset(p.X, p.Y)
	end
end



local function FollowRoute()
	local spot = MapMarkers.Here()
	if not spot then return end
	local here = Vector2.new(spot.X, spot.Z)

	local reach = miniSize * 0.71 / (MINI_ZOOM_CAR * mini.Zoom) + 100
	local away = {}
	for _, way in { ways.Game, ways.Own } do
		way.Follow(here, reach)
		if way.At then table.insert(away, ('<font color="#%s">%d m</font>'):format(way.Colour():ToHex(), math.round(way.Away * MapMarkers.METRE))) end
	end
	local text = table.concat(away, "\n")
	if mini.Away.Text ~= text then mini.Away.Text = text end
end



local dragging, dragStart, originStart, moved = false, nil, nil, false



local function Screen(position: Vector3 | Vector2): Vector2
	return Vector2.new(position.X, position.Y) - window.AbsolutePosition
end

local function Inside(local_: Vector2): boolean
	local size = window.AbsoluteSize
	return local_.X >= 0 and local_.Y >= 0 and local_.X <= size.X and local_.Y <= size.Y
end

local function OverSide(position: Vector2): boolean
	for _, object in PlayerGui:GetGuiObjectsAtPosition(position.X, position.Y) do
		if object == side or object:IsDescendantOf(side) or object == sideButtons or object:IsDescendantOf(sideButtons) or object:FindFirstAncestor("PointEditor") or object.Name == "PointEditor" or object.Name == "SubwayBox" or object.Name == "SubwayKey" then return true end
	end
	return false
end




local editing
local wayPin = { Way = true, Color = 1, Icon = "" }
local editor = New("Frame", { Name = "PointEditor", Size = UDim2.fromOffset(250, 0), AutomaticSize = Enum.AutomaticSize.Y,
	Visible = false, ZIndex = 230, Parent = window }, {
	New("UIListLayout", { Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
	New("UIPadding", { PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 10), PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10) }),
})
UIStyle.Dress(editor, theme.Panel)
editor:SetAttribute("Solid", true)
local editorScale = New("UIScale", { Parent = editor })
local nameBox = TypeBox("Name", { LayoutOrder = 1, ZIndex = 231, Parent = editor })

local function Row(order: number)
	return New("ScrollingFrame", { BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.X,
		CanvasSize = UDim2.new(), LayoutOrder = order, ZIndex = 231, Parent = editor }, {
		New("UIPadding", { PaddingTop = UDim.new(0, 2), PaddingLeft = UDim.new(0, 2) }),
		New("UIGridLayout", { CellPadding = UDim2.fromOffset(4, 4), SortOrder = Enum.SortOrder.LayoutOrder }) })
end
local iconRow, colourRow = Row(2), Row(3)
local editorButtons = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 0), AutomaticSize = Enum.AutomaticSize.Y, LayoutOrder = 4, ZIndex = 231, Parent = editor }, {
	New("UIGridLayout", { CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
local iconButtons, colourButtons = {}, {}
local function Picked()
	return New("UIStroke", { Name = "Picked", ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Color = WHITE, Thickness = 2, Enabled = false })
end
local function Mark()
	for i, button in iconButtons do button.Picked.Enabled = editing ~= nil and editing.Icon == PIN_ICONS[i] end
	for i, button in colourButtons do button.Picked.Enabled = editing ~= nil and editing.Color == i end
end

local function Restyle()
	if editing.Way then
		PlayerSettings.Set("WaypointColour", editing.Color)
		PlayerSettings.Set("WaypointIcon", table.find(PIN_ICONS, editing.Icon) or 1)
		ShareWaypoint()
	else
		DrawPin(editing)
		SavePins()
	end
	Mark()
end
for i, icon in PIN_ICONS do
	local image = MapMarkers.Image(icon)
	local button = New("TextButton", { Text = if image then "" elseif icon == "" then "●" else icon, FontFace = theme.Bold, TextScaled = true, TextColor3 = WHITE,
		LayoutOrder = i, ZIndex = 232, Parent = iconRow }, { Picked() })
	UIStyle.Dress(button, theme.Small)
	if image then
		New("ImageLabel", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(22, 22), Image = image, ZIndex = 233, Parent = button })
	end
	button.Activated:Connect(function()
		if not editing then return end
		editing.Icon = icon
		Restyle()
	end)
	iconButtons[i] = button
end
for i, colour in PIN_COLORS do
	local button = New("TextButton", { Text = "", BackgroundColor3 = colour, LayoutOrder = i, ZIndex = 232, Parent = colourRow }, {
		New("UICorner", { CornerRadius = UDim.new(0, theme.Small.Corner) }), Picked() })
	button:SetAttribute("KeepColour", true)
	button.Activated:Connect(function()
		if not editing then return end
		editing.Color = i
		Restyle()
	end)
	colourButtons[i] = button
end
local function EditorButton(text: string, order: number, main: boolean?): TextButton
	return UIStyle.TextButton(text, { TextSize = 14, LayoutOrder = order, ZIndex = 231, Parent = editorButtons }, not main)
end
local routeButton = EditorButton("Waypoint", 1, true)
local favButton = EditorButton("Favourite", 2)
local shareButton = EditorButton("Crew: shown", 3)
local deleteButton = EditorButton("Delete", 4)
deleteButton.TextColor3 = RED
local doneButton = EditorButton("Done", 5)

local function ShowSwitches()
	favButton.TextColor3 = if editing.Fav then GREEN else WHITE
	shareButton.Text = if editing.Private then "Crew: hidden" else "Crew: shown"
	shareButton.TextColor3 = if editing.Private then WHITE else GREEN
end


local function FitEditor(): number
	local phone = touch()
	editor.Size = UDim2.fromOffset(if phone then 330 else 250, 0)
	nameBox.Size = UDim2.new(1, 0, 0, if phone then 44 else 30)
	for row, buttons in { [iconRow] = iconButtons, [colourRow] = colourButtons } do
		row.UIGridLayout.CellSize = if phone then UDim2.fromOffset(44, 44) else UDim2.fromOffset(34, 28)
		row.UIGridLayout.FillDirection = if phone then Enum.FillDirection.Vertical else Enum.FillDirection.Horizontal
		row.Size = UDim2.new(1, 0, 0, if phone then 48 else math.ceil(#buttons / 6) * 32)
		row.CanvasSize = UDim2.fromOffset(if phone then #buttons * 48 else 0, 0)
		row.CanvasPosition = Vector2.zero
	end
	editorButtons.UIGridLayout.CellSize = if phone then UDim2.new(1 / 3, -4, 0, 44) else UDim2.new(1, 0, 0, 30)
	return if phone then 276 else 460
end

CloseEditor = function()
	local typing = UserInputService:GetFocusedTextBox()
	if typing == nameBox or typing == searchBox then typing:ReleaseFocus() end
	editor.Visible = false
	editing = nil
end
EditPin = function(pin, screen: Vector2)
	editing = pin
	for _, object in { nameBox, favButton, shareButton, routeButton } do object.Visible = not pin.Way end
	deleteButton.Text = if pin.Way then "Clear" else "Delete"
	nameBox.Text = pin.Name or ""
	ShowSwitches()
	Mark()
	local size, tall = window.AbsoluteSize, FitEditor()
	editorScale.Scale = math.min(mini.Tv.Window(), (size.Y - 20) / tall)
	editor.Position = UDim2.fromOffset(math.clamp(screen.X + 18, 10, math.max(10, size.X - (if touch() then 340 else 20 + 450 * mini.Tv.Window()))),
		math.clamp(screen.Y - 40, 10, math.max(10, size.Y - tall * editorScale.Scale - 10)))
	editor.Visible = true
end
nameBox.FocusLost:Connect(function()
	if not editing or editing.Way then return end
	local name = string.sub(string.gsub(nameBox.Text, "[%c]", ""), 1, 24)
	editing.Name = if name ~= "" then name else editing.Name
	nameBox.Text = editing.Name
	SavePins()
end)
favButton.Activated:Connect(function()
	if not editing then return end
	editing.Fav = not editing.Fav
	ShowSwitches()
	SavePins()
end)
shareButton.Activated:Connect(function()
	if not editing then return end
	editing.Private = not editing.Private
	ShowSwitches()
	SavePins()
end)
routeButton.Activated:Connect(function()
	if editing then SetWaypoint(editing.Pos) end
	CloseEditor()
end)
deleteButton.Activated:Connect(function()
	if editing and editing.Way then
		SetWaypoint(nil)
	elseif editing then
		RemovePin(editing)
		SavePins()
	end
	CloseEditor()
end)
doneButton.Activated:Connect(CloseEditor)

local function PinAt(screen: Vector2)
	if PlayerSettings.Get("MapMine") ~= 1 then return nil end
	local nearest, best = nil, if touch() then 22 else 12
	for _, pin in pins do
		local d = (ToScreen(pin.Pos.X, pin.Pos.Y) - screen).Magnitude
		if d < best then nearest, best = pin, d end
	end
	return nearest
end


local function ToggleWaypointAt(screen: Vector2)
	local to, best = FromScreen(screen), if touch() then 22 else 12
	for _, place in places do
		local d = if PlaceShown(place) then (ToScreen(place.Pos.X, place.Pos.Y) - screen).Magnitude else math.huge
		if d < best then to, best = place.Door, d end
	end
	local way = WayAt(screen) or (if ways.Own.At == to then ways.Own else nil)
	if way then
		way.Set(nil)
	else
		SetWaypoint(to)
	end
end

local function ClickAt(screen: Vector2, pinning: boolean)
	local pin = PinAt(screen)
	local crewMark
	for _, mark in crewMarks do
		if mark.Big.Visible and (ToScreen(mark.Pos.X, mark.Pos.Y) - screen).Magnitude < (if touch() then 22 else 12) then crewMark = mark end
	end
	if pin then
		EditPin(pin, screen)
	elseif WayAt(screen) == ways.Own then
		wayPin.Color, wayPin.Icon = PlayerSettings.Get("WaypointColour"), WayIcon()
		EditPin(wayPin, screen)
	elseif crewMark then
		SetWaypoint(crewMark.Pos)
	elseif pinning then
		local added = AddPin(FromScreen(screen))
		if added then
			SavePins()
			EditPin(added, screen)
		end
	elseif touch() then
		ToggleWaypointAt(screen)
	end
end

local function Hover(screen: Vector2)
	local nearest, best = nil, 14
	for _, place in places do
		if place.Big.Visible then
			local d = (ToScreen(place.Pos.X, place.Pos.Y) - screen).Magnitude
			if d < best then nearest, best = place.Name, d end
		end
	end
	for _, pin in pins do
		local d = (ToScreen(pin.Pos.X, pin.Pos.Y) - screen).Magnitude
		if pin.Big.Visible and d < best then nearest, best = (if pin.Fav then "★ " else "") .. pin.Name, d end
	end
	for _, mark in crewMarks do
		local d = (ToScreen(mark.Pos.X, mark.Pos.Y) - screen).Magnitude
		if mark.Big.Visible and d < best then nearest, best = mark.Name, d end
	end
	if mini.CarAt and (ToScreen(mini.CarAt.X, mini.CarAt.Y) - screen).Magnitude < best then nearest = mini.Car.Name end
	for _, mark in mini.Parcels() do
		if (ToScreen(mark.At.X, mark.At.Y) - screen).Magnitude < best then nearest = mark.Name end
	end
	if not nearest and WayAt(screen) then
		nearest = if WayAt(screen) == ways.Own then "Waypoint" else "Go here"
	end
	tooltip.Visible = nearest ~= nil
	if nearest then
		tooltip.Text = nearest
		tooltip.Position = UDim2.fromOffset(screen.X + 16, screen.Y - 12)
	end
end



local shell = New("Frame", { Name = "Shell", BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), ZIndex = 1 })
for _, child in bigGui:GetChildren() do
	if child ~= backdrop then child.Parent = shell end
end
shell.Parent = bigGui
local shellScale = New("UIScale", { Parent = shell })
local borderStroke = windowEdge:FindFirstChildOfClass("UIStroke")
local OPEN_TIME, CLOSE_TIME = 0.16, 0.12
local fadeId = 0
local shownOpen = false
local openedAt = 0

local OpenBig
local function Fade(open: boolean)
	fadeId += 1
	local id = fadeId
	local info = TweenInfo.new(if open then OPEN_TIME else CLOSE_TIME, Enum.EasingStyle.Quad, if open then Enum.EasingDirection.Out else Enum.EasingDirection.In)
	if open then
		bigGui.Enabled = true
		if shellScale.Scale > 0.99 and window.GroupTransparency < 0.01 then
			shellScale.Scale, window.GroupTransparency, backdrop.BackgroundTransparency = 0.94, 1, 1
			if borderStroke then borderStroke.Transparency = 1 end
		end
	end
	TweenService:Create(shellScale, info, { Scale = if open then 1 else 0.94 }):Play()
	TweenService:Create(window, info, { GroupTransparency = if open then 0 else 1 }):Play()
	TweenService:Create(backdrop, info, { BackgroundTransparency = if open then 0.45 else 1 }):Play()
	if borderStroke then TweenService:Create(borderStroke, info, { Transparency = if open then EDGE.Transparency else 1 }):Play() end
	if not open then
		task.delay(CLOSE_TIME, function()
			if fadeId == id then
				bigGui.Enabled = false
				shellScale.Scale, window.GroupTransparency = 1, 0
			end
		end)
	end
end




local PAD_ACTION, PAD_PAN, PAD_ZOOM = "MapPad", 700, 4
local PadControls
do
	local cross = New("TextLabel", { Name = "Cross", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(30, 30), Text = "+", FontFace = theme.Bold, TextSize = 30, TextColor3 = WHITE, Visible = false, ZIndex = 215, Parent = window })
	UIStyle.Outline(cross)
	local stick, zoomIn, zoomOut = Vector2.zero, 0, 0
	local stepping: RBXScriptConnection?

	local pad = false
	UserInputService.InputChanged:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseMovement then pad = false end
	end)
	local listing = false
	local function OnPad(): boolean
		return UserInputService.PreferredInput == Enum.PreferredInput.Gamepad
			or (RunService:IsStudio() and workspace:GetAttribute("StudioPad") == true)
	end
	local function List(on: boolean)
		if on == listing then return end
		listing = on
		Players.LocalPlayer:SetAttribute("PadMenu", on)
		local service = game:GetService("GuiService")
		if not on then
			if service.SelectedObject and service.SelectedObject:IsDescendantOf(bigGui) then service.SelectedObject = nil end
			return
		end
		legend.Selectable = false
		for _, object in bigGui:GetDescendants() do
			if object:IsA("GuiButton") and not object:IsDescendantOf(side) and object.AbsoluteSize.X > 400 then object.Selectable = false end
		end
		service.SelectedObject = sideButtons:FindFirstChildWhichIsA("TextButton")
	end
	local function Press(key: Enum.KeyCode)
		local middle = window.AbsoluteSize / 2
		if key == Enum.KeyCode.ButtonY or (listing and key == Enum.KeyCode.ButtonB) then
			List(not listing)
		elseif key == Enum.KeyCode.ButtonB then
			OpenBig(false)
		elseif key == Enum.KeyCode.ButtonA then
			ToggleWaypointAt(middle)
		elseif key == Enum.KeyCode.ButtonX then
			local pin = PinAt(middle)
			if pin then RemovePin(pin) else AddPin(FromScreen(middle)) end
			SavePins()
		end
	end
	local function Handle(_, state: Enum.UserInputState, input: InputObject)
		if input.KeyCode == Enum.KeyCode.Unknown then return Enum.ContextActionResult.Pass end
		pad = true
		local key, down = input.KeyCode, state == Enum.UserInputState.Begin or state == Enum.UserInputState.Change
		if key == Enum.KeyCode.Thumbstick2 then
			local at = Vector2.new(input.Position.X, input.Position.Y)
			stick = if down and at.Magnitude > 0.15 then at else Vector2.zero
		elseif key == Enum.KeyCode.ButtonR2 then
			zoomIn = if down then 1 else 0
		elseif key == Enum.KeyCode.ButtonL2 then
			zoomOut = if down then 1 else 0
		elseif listing and key == Enum.KeyCode.ButtonA then
			return Enum.ContextActionResult.Pass
		elseif state == Enum.UserInputState.Begin then
			Press(key)
		end
		return Enum.ContextActionResult.Sink
	end
	local function Step(dt: number)
		cross.Visible = pad and not listing
		hints.Text = if pad and listing then "B  Back to the map" elseif pad then "A  Waypoint     X  Pin\nRT / LT  Zoom     Y  List" else HintText()
		side.Hints.Text = hints.Text
		LegendTip(pad or touch())
		if not pad then return end
		local middle = window.AbsoluteSize / 2
		if stick ~= Vector2.zero then
			origin -= Vector2.new(stick.X, -stick.Y) * PAD_PAN * dt
			ApplyBig()
		end
		if zoomIn ~= zoomOut then ZoomAt(middle, PAD_ZOOM ^ ((zoomIn - zoomOut) * dt)) end
		if not listing then Hover(middle) end
	end
	function PadControls(open: boolean)
		stick, zoomIn, zoomOut = Vector2.zero, 0, 0
		List(false)
		if stepping then stepping:Disconnect() end
		stepping = nil
		ContextActionService:UnbindAction(PAD_ACTION)
		if not open then return end
		pad = OnPad()

		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if humanoid and pad then humanoid:UnequipTools() end
		stepping = RunService.RenderStepped:Connect(Step)
		ContextActionService:BindActionAtPriority(PAD_ACTION, Handle, false, Enum.ContextActionPriority.High.Value + 100, Enum.KeyCode.Thumbstick2,
			Enum.KeyCode.ButtonR2, Enum.KeyCode.ButtonL2, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonB, Enum.KeyCode.ButtonX, Enum.KeyCode.ButtonY)
	end
end

local capsHeld = false
do
local function Start()
	zoom = math.clamp(FitZoom() * (if touch() then 3.6 else 2.2), FitZoom(), 4)
	local here = MapMarkers.Here()
	if here then CentreOn(here.X, here.Z) else origin = Vector2.zero; ApplyBig() end
end
window:GetPropertyChangedSignal("AbsoluteSize"):Connect(function()
	if shownOpen and os.clock() - openedAt < 0.5 then Start() end
end)
function OpenBig(open: boolean)
	if open and not bigCanvas then return end
	if open == shownOpen then return end
	if open then
		local character = Players.LocalPlayer.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then return end
	end
	shownOpen = open
	bigGui:SetAttribute("Wanted", open)
	openedAt = os.clock()
	Fade(open)
	if not open then CloseEditor() end

	Players.LocalPlayer:SetAttribute("ToolbarHidden", open)
	tooltip.Visible = false
	dragging = false
	PadControls(open)
	if open then
		searchBox.Text = ""
		FitWindow()
		Start()
	end
end
end

local GameInputs = require(script.Parent:WaitForChild("GameInputs"))
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("KeyMenu")).OnHit(bigGui, function() OpenBig(false) end)
require(ReplicatedStorage:WaitForChild("HudActions")).Register("Map", 4.5, function() OpenBig(not shownOpen) end)
GameInputs.Pressed("MapToggle", function()
	capsHeld = false
	OpenBig(not shownOpen)
end)

GuiService.MenuOpened:Connect(function()
	capsHeld = false
	OpenBig(false)
end)

GameInputs.Pressed("Map", function()
	capsHeld = not shownOpen
	OpenBig(true)
end)
GameInputs.Released("Map", function()
	if capsHeld then
		capsHeld = false
		OpenBig(false)
	end
end)

UserInputService.InputBegan:Connect(function(input, processed)
	if not shownOpen then return end
	local raw = Vector2.new(input.Position.X, input.Position.Y)
	local position = Screen(raw)
	if not Inside(position) then return end
	if input.UserInputType == Enum.UserInputType.MouseButton1 and not OverSide(raw) then
		dragging, dragStart, originStart, moved = true, position, origin, false
	elseif input.UserInputType == Enum.UserInputType.MouseButton2 and not OverSide(raw) then
		ToggleWaypointAt(position)
	end
end)

UserInputService.InputChanged:Connect(function(input)
	if not shownOpen then return end
	if input.UserInputType == Enum.UserInputType.MouseMovement then
		local position = Screen(input.Position)
		if dragging then
			if (position - dragStart).Magnitude > 4 then moved = true end
			origin = originStart + (position - dragStart)
			ApplyBig()
		end
		Hover(position)
	elseif input.UserInputType == Enum.UserInputType.MouseWheel then
		local mouse = UserInputService:GetMouseLocation() - GuiService:GetGuiInset()
		if OverSide(mouse) then return end
		local here = Screen(mouse)
		if not Inside(here) then return end
		ZoomAt(here, 1.18 ^ input.Position.Z)
	end
end)

UserInputService.InputEnded:Connect(function(input)
	if input.UserInputType == Enum.UserInputType.MouseButton1 and dragging then
		dragging = false
		if not moved then
			ClickAt(dragStart, pinMode or UserInputService:IsKeyDown(Enum.KeyCode.LeftShift) or UserInputService:IsKeyDown(Enum.KeyCode.RightShift))
		end
	end
end)


local pinchStart
UserInputService.TouchPan:Connect(function(positions, translation, _, state)
	if not shownOpen or #positions ~= 1 then return end
	if state == Enum.UserInputState.Begin then originStart = if OverSide(positions[1]) then nil else origin end
	if originStart then
		origin = originStart + translation
		ApplyBig()
	end
end)
UserInputService.TouchPinch:Connect(function(positions, scale, _, state)
	if not shownOpen or #positions < 2 then return end
	if state == Enum.UserInputState.Begin then pinchStart = zoom end
	originStart = nil
	if pinchStart then
		local centre = Screen((positions[1] + positions[2]) / 2)
		ZoomAt(centre, (pinchStart * scale) / zoom)
	end
end)
UserInputService.TouchTap:Connect(function(positions, processed)
	if not shownOpen or OverSide(positions[1]) or os.clock() - openedAt < 0.3 then return end
	if not Inside(Screen(positions[1])) then return end
	ClickAt(Screen(positions[1]), pinMode)
end)

centreButton.Activated:Connect(function()
	local here = MapMarkers.Here()
	if here then CentreOn(here.X, here.Z) end
end)
clearButton.Activated:Connect(ClearWay)
searchBox.Parent.Close.Activated:Connect(function() OpenBig(false) end)



FillResults = function()
	local wanted = searchBox.Text:lower():match("^%s*(.-)%s*$")
	local searching = wanted ~= ""
	legend.Visible, results.Visible = not searching, searching
	for _, row in results:GetChildren() do
		if row:IsA("GuiObject") then row:Destroy() end
	end
	if not searching then return end
	local spot = MapMarkers.Here()
	local here = if spot then Vector2.new(spot.X, spot.Z) else Vector2.zero
	local found = {}
	for _, place in places do
		local info = MapWorld.Kinds[place.Kind]
		local name = place.Name or info.Label
		if place.Pos and (name .. " " .. info.Label .. " " .. (info.Words or "")):lower():find(wanted, 1, true) then
			local away = (place.Pos - here).Magnitude
			table.insert(found, { Place = place, Name = name, Metres = math.round(away * MapMarkers.METRE), Away = away + (if info.Minor then 1e5 else 0) })
		end
	end
	table.sort(found, function(a, b) return a.Away < b.Away end)
	for i = 1, math.min(#found, 30) do
		local place = found[i].Place
		local row = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, -12, 0, math.max(28, RowHigh())), LayoutOrder = i, ZIndex = 201, Parent = results })
		local go = New("TextButton", { BackgroundTransparency = 1, Size = UDim2.new(1, -46, 1, 0),
			Text = found[i].Name .. (if place.Note then "  " .. (MapMarkers.Note(place.Name, place.R) or "") else ("  %dm"):format(found[i].Metres)), FontFace = theme.Font,
			TextSize = 15, TextColor3 = WHITE, TextXAlignment = Enum.TextXAlignment.Left, TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = 202, Parent = row })
		local toggle = New("TextButton", { BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 0), Position = UDim2.fromScale(1, 0),
			Size = UDim2.new(0, 44, 1, 0), Text = "", FontFace = theme.Bold, TextSize = 14, TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = GREY, ZIndex = 202, Parent = row })
		local function Draw()
			local off = not PlaceShown(place)
			toggle.Text = if off then "Show" else "Hide"
			go.TextTransparency = if off then 0.6 else 0
		end
		Draw()
		toggle.Activated:Connect(function()
			hiddenPlaces[PlaceKey(place)] = PlaceShown(place)
			filter.Save()
			Draw()
		end)
		go.Activated:Connect(function()
			if not PlaceShown(place) then hiddenPlaces[PlaceKey(place)] = false filter.Save() Draw() end
			zoom = math.max(zoom, math.clamp(FitZoom() * 4, FitZoom(), 4))
			CentreOn(place.Pos.X, place.Pos.Y)
		end)
	end
end
searchBox:GetPropertyChangedSignal("Text"):Connect(FillResults)
pinButton.Activated:Connect(function()
	pinMode = not pinMode
	pinButton.Text, pinButton.TextColor3 = if pinMode then "Pin: on" else "Pin: off", if pinMode then GREEN else WHITE
end)
clearPinsButton.Activated:Connect(function()
	for i = #pins, 1, -1 do RemovePin(pins[i]) end
	CloseEditor()
	SavePins()
end)
miniOpen.Activated:Connect(function() if mini.Folded then mini.Fold.Fold("Map") else OpenBig(true) end end)

local openEvent = Instance.new("BindableEvent")
openEvent.Name = "Open"
openEvent.Event:Connect(function() OpenBig(true) end)
openEvent.Parent = script
backdrop.Activated:Connect(function() OpenBig(false) end)



task.spawn(function()
	miniCanvas = BuildCanvas()

	miniCanvas.Sheet.ClipsDescendants, miniCanvas.Outline.Enabled = false, false
	New("Frame", { Name = "Sea", BackgroundColor3 = Color3.fromRGB(111, 160, 181), BorderSizePixel = 0, ZIndex = 0,
		Position = UDim2.fromOffset(SIZE.X, -4000), Size = UDim2.fromOffset(8000, SIZE.Y + 8000), Parent = miniCanvas })
	miniCanvas.Parent = rotor
	bigCanvas = BuildCanvas()
	bigCanvas.Parent = catcher
	for _, way in ways do way.Attach(bigCanvas, miniCanvas) end
	RefreshPlaces()

	local function LoadPins()
		local text = Player:GetAttribute("MapPins")
		if saveToken or not text then return end
		saveToken = 0
		local ok, list = pcall(HttpService.JSONDecode, HttpService, text)
		if not ok or type(list) ~= "table" then return end
		for _, data in list do
			if type(data) == "table" and type(data.X) == "number" and type(data.Z) == "number" then AddPin(Vector2.new(data.X, data.Z), data) end
		end
	end
	LoadPins()
	if not saveToken then Player:GetAttributeChangedSignal("MapPins"):Once(LoadPins) end

	local packed = ReplicatedStorage:WaitForChild("MapData"):WaitForChild("GetGrid"):InvokeServer()
	local src = buffer.fromstring(packed)
	local nx, nz = buffer.readu32(src, 0), buffer.readu32(src, 4)
	local cost = buffer.create(nx * nz)
	local at, i = 8, 0
	while at < buffer.len(src) do
		local v, run = buffer.readu8(src, at), buffer.readu16(src, at + 1)
		buffer.fill(cost, i, v, run)
		i += run
		at += 3
	end
	grid = { NX = nx, NZ = nz, Cost = cost }
	RacePath.SetGrid(grid)
	MapMarkers.Grid = grid
	for _, way in ways do way.Reroute() end
end)



local placesDirty = false
local markerFolder = ReplicatedStorage:WaitForChild("MapData"):WaitForChild("Markers")
local function WatchMarker(marker: Instance)
	marker.AttributeChanged:Connect(function() placesDirty = true end)
end
for _, marker in markerFolder:GetChildren() do WatchMarker(marker) end
markerFolder.ChildAdded:Connect(function(marker)
	WatchMarker(marker)
	placesDirty = true
end)
markerFolder.ChildRemoved:Connect(function() placesDirty = true end)
Player:GetAttributeChangedSignal("Homes"):Connect(function() placesDirty = true end)
task.spawn(function()
	while true do
		task.wait(1)
		if placesDirty and bigCanvas then
			placesDirty = false
			RefreshPlaces()
		end
	end
end)

local followClock = 0
RunService.RenderStepped:Connect(function(dt)
	UpdateMini(dt)
	if bigGui.Enabled then UpdateBig() end
	followClock += dt
	if followClock > 0.4 then
		followClock = 0
		FollowRoute()
	end
end)
