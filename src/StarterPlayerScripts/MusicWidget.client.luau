


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Client = ReplicatedStorage:WaitForChild("Client")
local Art = require(Client:WaitForChild("SpoonifyArt"))
local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local HudLayout = require(Client:WaitForChild("HudLayout"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local Stations = require(Client:WaitForChild("Stations"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Radio")
local New, theme = UIStyle.Make, UIStyle.Current()

local GREEN, WHITE, GREY = Color3.fromRGB(120, 200, 110), Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 176)
local EDGE, GRIP = 8, 9
local SMALLEST, BIGGEST = Vector2.new(210, 76), Vector2.new(460, 560)
local TALL = 150
local FOOT = 92
local MINI = Vector2.new(92, 48)
local CENTRE, LEFT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Left

local gui = New("ScreenGui", { Name = "MusicWidget", ResetOnSpawn = false, DisplayOrder = 2, ZIndexBehavior = Enum.ZIndexBehavior.Sibling, Enabled = false,
	Parent = player:WaitForChild("PlayerGui") })
local card = New("TextButton", { Name = "Card", Text = "", AutoButtonColor = false, Selectable = false, Parent = gui })
UIStyle.Dress(card, theme.HudBox or theme.Panel)
local cover = New("ImageLabel", { BackgroundColor3 = Color3.fromRGB(42, 42, 42), BorderSizePixel = 0, Parent = card }, { New("UICorner", { CornerRadius = UDim.new(0, 4) }) })
local function Text(size: number, colour: Color3): TextLabel
	return UIStyle.Label("", size, { FontFace = theme.Bold, TextColor3 = colour, TextTruncate = Enum.TextTruncate.AtEnd, Parent = card })
end
local title, artist = Text(14, WHITE), Text(13, GREY)
local taller = if UIStyle.Touch() then 8 else 0
local function Button(name: string, icon: string, wide: number, size: number, press: () -> ()): (TextButton, ImageLabel)
	local button = New("TextButton", { Name = name, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(wide, wide + taller), Selectable = false,
		Parent = card })
	local image = New("ImageLabel", { Name = "Icon", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.fromOffset(size, size), Parent = button })
	Art.SetIcon(image, icon)
	button.Activated:Connect(press)
	return button, image
end
local function Song(): (any, number, boolean, number, Instance?)
	local target = Stations.Target(player)
	local song, at, _, paused = Stations.Now(target)
	return song, at, paused, if target then (target:GetAttribute("RadioStation") :: any) or 0 else 0, target
end
local back = Button("Back", "Back", 34, 20, function() remote:FireServer("Back") end)
local play, playIcon = Button("Play", "Play", 36, 24, function()
	if Song() then remote:FireServer("Toggle") else remote:FireServer("Play", 1) end
end)
local skip = Button("Skip", "Skip", 34, 20, function() remote:FireServer("Skip") end)
local heart, heartIcon = Button("Heart", "Heart", 30, 19, function()
	local song = Song()
	if song then remote:FireServer("Like", song[1]) end
end)
local close = Button("Close", "X", 22, 14, function() PlayerSettings.Set("MusicWidget", 0) end)
local minimise = Button("Minimise", "Down", 22, 16, function() PlayerSettings.Set("MusicWidget", 2) end)
local track = New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0, Parent = card })
local fill = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = track })

local lines = {}
for _, side in { Vector2.new(-1, 0), Vector2.new(1, 0), Vector2.new(0, -1), Vector2.new(0, 1) } do
	local place = (side + Vector2.one) / 2
	lines[side] = New("Frame", { AnchorPoint = place, Position = UDim2.fromScale(place.X, place.Y), BackgroundColor3 = WHITE, BorderSizePixel = 0, Visible = false, ZIndex = 3,
		Size = if side.X ~= 0 then UDim2.new(0, 2, 1, -16) else UDim2.new(1, -16, 0, 2), Parent = card })
end

card:SetAttribute("Window", false)
require(Client:WaitForChild("MenuLook")).Watch(card)

local function Mini(): boolean
	return PlayerSettings.Get("MusicWidget") == 2
end
local function Put(object: GuiObject, x: number, y: number)
	object.Position = UDim2.fromOffset(x, y)
end

local function Key(name: string): string
	return (if UIStyle.Touch() then "MusicPhone" else "MusicWidget") .. name
end

local function Layout(size: Vector2)
	local mini, wide, high = Mini(), size.X, size.Y
	card.Size = UDim2.fromOffset(wide, high)
	for _, part in { title, artist, back, skip, heart, close, minimise, track } :: { GuiObject } do part.Visible = not mini end
	if mini then
		cover.Size = UDim2.fromOffset(high - 12, high - 12)
		Put(cover, 6, 6)
		Put(play, wide - 24, high / 2)
		return
	end
	Put(close, wide - 18, 18)
	Put(minimise, wide - 42, 18)
	local tall = high >= TALL
	title.TextXAlignment, artist.TextXAlignment = if tall then CENTRE else LEFT, if tall then CENTRE else LEFT
	if tall then
		local side = math.min(wide - 2 * EDGE, high - FOOT - 2 * EDGE - 22)
		local top = 30 + (high - FOOT - 30 - side) / 2
		cover.Size = UDim2.fromOffset(side, side)
		Put(cover, (wide - side) / 2, top)
		local y = high - FOOT + 4
		title.Size, artist.Size = UDim2.fromOffset(wide - 2 * EDGE, 18), UDim2.fromOffset(wide - 2 * EDGE, 16)
		Put(title, EDGE, y)
		Put(artist, EDGE, y + 18)
		Put(back, wide / 2 - 44, y + 56)
		Put(play, wide / 2, y + 56)
		Put(skip, wide / 2 + 44, y + 56)
		Put(heart, wide - 24, y + 56)
		track.Size = UDim2.fromOffset(wide - 4 * EDGE, 2)
		Put(track, 2 * EDGE, high - 10)
	else
		local side = math.min(high - 2 * EDGE, wide * 0.4)
		local x, middle = side + 2 * EDGE, high / 2
		cover.Size = UDim2.fromOffset(side, side)
		Put(cover, EDGE, (high - side) / 2)
		title.Size, artist.Size = UDim2.fromOffset(wide - x - 56, 18), UDim2.fromOffset(wide - x - EDGE, 16)
		Put(title, x, middle - 34)
		Put(artist, x, middle - 17)
		Put(back, x + 10, middle + 17)
		Put(play, x + 46, middle + 17)
		Put(skip, x + 82, middle + 17)
		Put(heart, wide - 20, middle + 17)
		track.Size = UDim2.fromOffset(wide - x - EDGE, 2)
		Put(track, x, middle + 34)
	end
end


local function Place(x: number, y: number)
	card.AnchorPoint, card.Position = Vector2.new(x, y), UDim2.fromScale(x, y)
end
local function PlaceAt(at: Vector2, size: Vector2)
	local room = gui.AbsoluteSize - size
	Place(math.clamp(at.X / math.max(room.X, 1), 0, 1), math.clamp(at.Y / math.max(room.Y, 1), 0, 1))
end
local function SavedSize(): Vector2
	if Mini() then return MINI end
	return Vector2.new(PlayerSettings.Get(Key("W")), PlayerSettings.Get(Key("H"))):Min(gui.AbsoluteSize):Max(SMALLEST)
end


local function IsPress(input: InputObject): boolean
	return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
end
local function Flat(position: Vector3): Vector2
	return Vector2.new(position.X, position.Y)
end

local function EdgeAt(point: Vector2, touch: boolean): Vector2
	if Mini() then return Vector2.zero end
	local at, size, grip = point - card.AbsolutePosition, card.AbsoluteSize, if touch then GRIP * 2 else GRIP
	local function Side(v: number, long: number): number
		return if v <= grip then -1 elseif v >= long - grip then 1 else 0
	end
	return Vector2.new(Side(at.X, size.X), Side(at.Y, size.Y))
end
local function ShowEdge(edge: Vector2)
	for side, line in lines do line.Visible = (side.X ~= 0 and side.X == edge.X) or (side.Y ~= 0 and side.Y == edge.Y) end
end
local hold: { From: Vector2, At: Vector2, Size: Vector2, Edge: Vector2, Moved: boolean, Input: InputObject }? = nil
DragCursor.Watch(card)
card.InputBegan:Connect(function(input)
	if hold or not IsPress(input) or input.UserInputState ~= Enum.UserInputState.Begin then return end
	local from = Flat(input.Position)
	local edge = EdgeAt(from, input.UserInputType == Enum.UserInputType.Touch)
	hold = { From = from, At = card.AbsolutePosition - gui.AbsolutePosition, Size = card.AbsoluteSize, Edge = edge, Moved = false, Input = input }
	ShowEdge(edge)
	DragCursor.Grab("MusicWidget", true)
end)
card.InputChanged:Connect(function(input)
	if not hold and input.UserInputType == Enum.UserInputType.MouseMovement then ShowEdge(EdgeAt(Flat(input.Position), false)) end
end)
card.MouseLeave:Connect(function()
	if not hold then ShowEdge(Vector2.zero) end
end)
UserInputService.InputChanged:Connect(function(input)
	local h = hold
	if not h or (input.UserInputType ~= Enum.UserInputType.MouseMovement and input ~= h.Input) then return end
	local by = Flat(input.Position) - h.From
	if not h.Moved and by.Magnitude < 4 then return end
	h.Moved = true
	if h.Edge == Vector2.zero then
		PlaceAt(h.At + by, h.Size)
		return
	end

	local screen = gui.AbsoluteSize
	local function Long(edge: number, from: number, long: number, move: number, least: number, most: number, room: number): (number, number)
		if edge == 0 then return from, long end
		local new = math.clamp(long + edge * move, least, math.max(math.min(most, if edge > 0 then room - from else from + long), least))
		return if edge > 0 then from else from + long - new, new
	end
	local x, wide = Long(h.Edge.X, h.At.X, h.Size.X, by.X, SMALLEST.X, BIGGEST.X, screen.X)
	local y, high = Long(h.Edge.Y, h.At.Y, h.Size.Y, by.Y, SMALLEST.Y, BIGGEST.Y, screen.Y)
	Layout(Vector2.new(wide, high))
	PlaceAt(Vector2.new(x, y), Vector2.new(wide, high))
end)
UserInputService.InputEnded:Connect(function(input)
	local h = hold
	if not h or (input ~= h.Input and input.UserInputType ~= Enum.UserInputType.MouseButton1) then return end
	DragCursor.Grab("MusicWidget", false)
	ShowEdge(Vector2.zero)
	if h.Moved then
		local at, size = card.AnchorPoint, card.Size
		PlayerSettings.Set(Key("X"), at.X)
		PlayerSettings.Set(Key("Y"), at.Y)
		if h.Edge ~= Vector2.zero then
			PlayerSettings.Set(Key("W"), size.X.Offset)
			PlayerSettings.Set(Key("H"), size.Y.Offset)
		end
	elseif Mini() then
		PlayerSettings.Set("MusicWidget", 1)
	end
	hold = nil
end)

local shown = ""
local function Draw()
	local song, at, paused, station, target = Song()
	if song then fill.Size = UDim2.fromScale(math.clamp(at / song[3], 0, 1), 1) end
	local liked = song ~= nil and table.find(Stations.Read(player:GetAttribute("LikedSongs")), song[1]) ~= nil
	local key = table.concat({ if song then song[1] else 0, station, tostring(paused), tostring(liked), tostring(target ~= nil) }, "|")
	if key == shown then return end
	shown = key
	cover.Visible, fill.Visible, heartIcon.Visible = song ~= nil, song ~= nil, song ~= nil
	Art.SetIcon(playIcon, if song and not paused then "Pause" else "Play")
	Art.SetIcon(heartIcon, if liked then "HeartFull" else "Heart")
	heartIcon.ImageColor3 = if liked then GREEN else WHITE
	title.Text, artist.Text = if song then song[2] else "No music", if song then song[5] else ""
	if song then Art.SetCover(cover, 0, song) end
end
local function Update()
	gui.Enabled = PlayerSettings.Get("MusicWidget") > 0 and not player:GetAttribute("InMenu") and not player:GetAttribute("InCreator") and not player:GetAttribute("WindowOpen")
		and not player:GetAttribute("MenuList") and not player:GetAttribute("ActionsOpen") and not player:GetAttribute("InventoryOpen")
	if hold then return end
	Layout(SavedSize())
	Place(PlayerSettings.Get(Key("X")), PlayerSettings.Get(Key("Y")))
end
PlayerSettings.Changed:Connect(Update)
HudLayout.EditChanged:Connect(function() gui.DisplayOrder = if HudLayout.Editing() then 46 else 2 end)
gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(Update)
UserInputService:GetPropertyChangedSignal("PreferredInput"):Connect(Update)
for _, name in { "InMenu", "InCreator", "WindowOpen", "MenuList", "ActionsOpen", "InventoryOpen" } do player:GetAttributeChangedSignal(name):Connect(Update) end
require(ReplicatedStorage:WaitForChild("ScreenFlow")).HudBack:Connect(Update)
Update()
while true do
	if gui.Enabled then Draw() end
	task.wait(0.1)
end
