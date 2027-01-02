


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent
local Stations = require(Client:WaitForChild("Stations"))
local Art = require(Client:WaitForChild("SpoonifyArt"))
local Lyrics = require(Client:WaitForChild("Lyrics"))
local LyricLines = require(Client:WaitForChild("LyricLines"))
local TvSize = require(Client:WaitForChild("TvSize"))
local PadSlider = require(Client:WaitForChild("PadSlider"))
local DragCursor = require(ReplicatedStorage:WaitForChild("DragCursor"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Radio")
local player = Players.LocalPlayer
local LIKED, OWN_MAX = Stations.LIKED, Stations.OWN_MAX

local GREEN, WHITE, GREY = Color3.fromRGB(62, 207, 110), Color3.new(1, 1, 1), Color3.fromRGB(179, 179, 179)
local BLACK, CARD = Color3.fromRGB(18, 18, 18), Color3.fromRGB(42, 42, 42)
local TABS, MINI, GAP = 48, 50, 14
local CENTRE, RIGHT = Enum.TextXAlignment.Center, Enum.TextXAlignment.Right

local Songs, StationName, Ground, SetIcon, SetCover = Art.Songs, Art.StationName, Art.Ground, Art.SetIcon, Art.SetCover

local function Clock(seconds: number): string
	seconds = math.max(math.floor(seconds), 0)
	return ("%d:%02d"):format(seconds // 60, seconds % 60)
end
local function IsLiked(id: number): boolean
	return table.find(Stations.Read(player:GetAttribute("LikedSongs")), id) ~= nil
end

return function(kit: any)
	local New, Corner = kit.New, kit.Corner
	local function Text(text: string, size: number, props: { [string]: any }): TextLabel
		props.TextColor3 = props.TextColor3 or WHITE
		props.TextTruncate = props.TextTruncate or Enum.TextTruncate.AtEnd
		return kit.Text(text, size, props)
	end
	local function Icon(name: string, size: number, props: { [string]: any }): ImageLabel
		props.BackgroundTransparency = 1
		props.AnchorPoint, props.Position = props.AnchorPoint or Vector2.new(0.5, 0.5), props.Position or UDim2.fromScale(0.5, 0.5)
		props.Size = UDim2.fromOffset(size, size)
		local image = New("ImageLabel", props)
		SetIcon(image, name)
		return image
	end

	local function IconButton(name: string, size: number, wide: number, props: { [string]: any }, press: () -> ()): (TextButton, ImageLabel)
		props.Text, props.Size, props.Name = "", UDim2.fromOffset(wide, wide), name
		if not props.BackgroundColor3 then props.BackgroundTransparency = 1 end
		local button = New("TextButton", props, { Corner(wide / 2) })
		local image = Icon(name, size, { Parent = button })
		button.Activated:Connect(press)
		return button, image
	end
	local function Cover(station: number, song: any?, corner: number, props: { [string]: any }): ImageLabel
		props.BackgroundColor3, props.BorderSizePixel = CARD, 0
		local image = New("ImageLabel", props, { Corner(corner) })
		SetCover(image, station, song)
		return image
	end
	local function Scroll(props: { [string]: any }, padding: number?): ScrollingFrame
		props.BackgroundTransparency, props.BorderSizePixel, props.ScrollBarThickness = 1, 0, 0
		props.CanvasSize, props.AutomaticCanvasSize = UDim2.new(), Enum.AutomaticSize.Y
		props.ScrollingDirection = Enum.ScrollingDirection.Y
		return New("ScrollingFrame", props, { New("UIListLayout", { Padding = UDim.new(0, padding or 0), SortOrder = Enum.SortOrder.LayoutOrder }) })
	end
	local function Clear(parent: Instance)
		for _, child in parent:GetChildren() do
			if child:IsA("GuiObject") then child:Destroy() end
		end
	end

	local function Row(parent: Instance, order: number, high: number, press: () -> ()): TextButton
		local row = New("TextButton", { Text = "", BackgroundTransparency = 1, LayoutOrder = order, Size = UDim2.new(1, 0, 0, high), Parent = parent })
		row.Activated:Connect(press)
		return row
	end

	local page = kit.Page("Spoonify")
	page.AutomaticCanvasSize, page.CanvasSize, page.ScrollingEnabled = Enum.AutomaticSize.None, UDim2.new(), false
	local function View(name: string): Frame
		return New("Frame", { Name = name, Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Visible = false, Parent = page })
	end
	local main, nowView, lyricsView, queueView, menuView, nameView = View("Main"), View("Now"), View("Lyrics"), View("Queue"), View("Menu"), View("Name")
	local views = { main, nowView, lyricsView, queueView, menuView, nameView }
	local content = New("Frame", { Size = UDim2.new(1, 0, 1, -TABS - MINI - 4), BackgroundTransparency = 1, ClipsDescendants = true, Parent = main })

	local Refresh
	local titles: { [TextLabel]: number } = {}
	local hearts: { [ImageLabel]: number } = {}



	local trail: { () -> () } = {}
	local here: (() -> ())? = nil
	local top: Frame = main
	local function Put(view: Frame, colour: Color3?)
		top = view
		for _, other in views do other.Visible = other == view end
		kit.Tint(colour or BLACK, BLACK, if view == lyricsView then 1 elseif view == main then 0.45 else 0.9)
	end
	local function Open(screen: () -> ())
		if here then table.insert(trail, here) end
		here = screen
		screen()
		Refresh(true)
	end
	local function Root(screen: () -> ())
		table.clear(trail)
		here = screen
		screen()
		Refresh(true)
	end
	local function Back(): boolean
		local before = table.remove(trail)
		if not before then return false end
		here = before
		before()
		Refresh(true)
		return true
	end



	local toast = New("TextLabel", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -TABS - MINI - 12), AutomaticSize = Enum.AutomaticSize.X,
		Size = UDim2.fromOffset(0, 32), BackgroundColor3 = WHITE, TextColor3 = BLACK, TextSize = 13, FontFace = kit.Theme.Bold, Text = "", Visible = false, ZIndex = 20,
		Parent = page }, { Corner(6), New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
	local toastNumber = 0
	local function Say(text: string)
		toastNumber += 1
		local number = toastNumber
		toast.Text, toast.Visible = text, true
		task.delay(1.6, function() if toastNumber == number then toast.Visible = false end end)
	end
	local function Ask(...)
		local target = Stations.Target(player)
		if Stations.Locked(player, target) then Say("Locked by the driver") elseif target then remote:FireServer(...) end
	end

	local function Driving(): Model?
		local character = player.Character
		local humanoid = character and character:FindFirstChildOfClass("Humanoid")
		local seat = humanoid and humanoid.SeatPart
		return if seat and seat.Name == "DriverSeat" then Stations.StereoOf(seat) else nil
	end
	local function ToggleLock()
		local on = player:GetAttribute("RadioLock") ~= true
		if not Driving() then
			Say("Locked by the driver")
			return
		end
		remote:FireServer("Lock", on)
		Say(if on then "Radio locked" else "Radio unlocked")
	end
	local function Like(song: any)
		remote:FireServer("Like", song[1])
		Say(if IsLiked(song[1]) then "Removed from Liked Songs" else "Added to Liked Songs")
	end
	local function Playing(): (any, number, boolean, number)
		local target = Stations.Target(player)
		local song, at, _, paused = Stations.Now(target)
		return song, at, paused, if target then target:GetAttribute("RadioStation") or 0 else 0
	end
	local function Has(name: string): boolean
		local target = Stations.Target(player)
		return target ~= nil and target:GetAttribute(name) == true
	end

	local function IsOn(station: number): boolean
		local song, _, _, on = Playing()
		local target = Stations.Target(player)
		return song ~= nil and on == station and (station < LIKED or (target :: Instance):GetAttribute("RadioOwner") == player.UserId)
	end

	local function ShuffleList(station: number)
		if IsOn(station) then
			Ask("Shuffle")
		elseif #Songs(station) > 0 then
			Ask("Play", station, nil, true)
		end
	end

	local function PlayList(station: number)
		if IsOn(station) then
			Ask("Toggle")
		elseif #Songs(station) > 0 then
			Ask("Play", station)
		end
	end

	local OpenList, OpenMenu, OpenNow, OpenLyrics, OpenQueue, OpenAdd, OpenName, OpenPick, OpenAbout, OpenJam


	local function SongRow(parent: Instance, order: number, song: any, press: () -> (), drop: (() -> ())?, from: number?)
		local row = Row(parent, order, 50, press)
		row.Name = song[2]
		Cover(0, song, 3, { Position = UDim2.fromOffset(GAP, 5), Size = UDim2.fromOffset(40, 40), Parent = row })
		local wide = -GAP - (if drop then 94 else 124)
		local title = Text(song[2], 14, { Position = UDim2.fromOffset(GAP + 50, 7), Size = UDim2.new(1, wide, 0, 18), FontFace = kit.Theme.Bold, Parent = row })
		Text(song[5], 12, { Position = UDim2.fromOffset(GAP + 50, 25), Size = UDim2.new(1, wide, 0, 16), TextColor3 = GREY, Parent = row })
		titles[title] = song[1]
		title.Destroying:Connect(function() titles[title] = nil end)
		local _, image = IconButton(if drop then "X" else "Dots", 18, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -6, 0.5, 0), Parent = row },
			drop or function() OpenMenu(song, from) end)
		image.ImageColor3 = GREY
		if drop then return end
		local _, heart = IconButton("Heart", 18, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -38, 0.5, 0), Parent = row }, function() Like(song) end)
		hearts[heart] = song[1]
		heart.Destroying:Connect(function() hearts[heart] = nil end)
	end

	local function Heading(parent: Instance, order: number, text: string, size: number, inset: number?)
		local holder = New("Frame", { BackgroundTransparency = 1, LayoutOrder = order, Size = UDim2.new(1, 0, 0, size + 22), Parent = parent })
		Text(text, size, { Position = UDim2.fromOffset(inset or 0, 0), Size = UDim2.new(1, -2 * (inset or 0), 1, 0), FontFace = kit.Theme.Bold,
			TextYAlignment = Enum.TextYAlignment.Center, Parent = holder })
	end
	local function Margin(list: ScrollingFrame)
		New("UIPadding", { PaddingLeft = UDim.new(0, GAP), PaddingRight = UDim.new(0, GAP), PaddingBottom = UDim.new(0, 10), Parent = list })
	end



	local screens: { [string]: GuiObject } = {}
	local tabs: { [string]: { Icon: ImageLabel, Label: TextLabel } } = {}
	local tab = "Home"
	local function Screen(name: string, colour: Color3?)
		Put(main, colour)
		for key, screen in screens do screen.Visible = key == name end
		if tabs[name] then tab = name end
		for key, t in tabs do
			local colour = if key == tab then WHITE else GREY
			t.Icon.ImageColor3, t.Label.TextColor3 = colour, colour
		end
	end

	local home = Scroll({ Size = UDim2.fromScale(1, 1), Parent = content }, 4)
	Margin(home)
	screens.Home = home
	local greetingRow = New("Frame", { BackgroundTransparency = 1, LayoutOrder = 0, Size = UDim2.new(1, 0, 0, 44), Parent = home })
	IconButton("Jam", 22, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -30, 0.5, 0), Parent = greetingRow }, function() OpenJam() end)
	local greeting = Text("", 20, { Size = UDim2.new(1, -70, 1, 0), FontFace = kit.Theme.Bold, TextYAlignment = Enum.TextYAlignment.Center, TextScaled = true, Parent = greetingRow })
	New("UITextSizeConstraint", { MaxTextSize = 20, Parent = greeting })
	IconButton("Sound", 22, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, 6, 0.5, 0), Parent = greetingRow }, kit.OpenSound)

	local getEars = New("TextButton", { Text = "", LayoutOrder = 1, BackgroundColor3 = CARD, Size = UDim2.new(1, 0, 0, 54), Visible = false, Parent = home }, { Corner(8) })
	Icon("Headphones", 24, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 12, 0.5, 0), Parent = getEars })
	Text("Get headphones", 14, { Position = UDim2.fromOffset(46, 9), Size = UDim2.new(1, -128, 0, 18), FontFace = kit.Theme.Bold, Parent = getEars })
	Text("Pawn shop", 12, { Position = UDim2.fromOffset(46, 27), Size = UDim2.new(1, -128, 0, 16), TextColor3 = GREY, Parent = getEars })
	local route = Text("Route", 14, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(66, 30), BackgroundTransparency = 0, BackgroundColor3 = GREEN,
		TextColor3 = BLACK, FontFace = kit.Theme.Bold, TextXAlignment = Enum.TextXAlignment.Center, TextYAlignment = Enum.TextYAlignment.Center, Parent = getEars })
	New("UICorner", { CornerRadius = UDim.new(0.5, 0), Parent = route })
	getEars.Activated:Connect(kit.PawnShop)
	local quick = New("Frame", { BackgroundTransparency = 1, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 4 * 48), Parent = home },
		{ New("UIGridLayout", { CellSize = UDim2.new(0.5, -3, 0, 42), CellPadding = UDim2.fromOffset(6, 6), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for i = 0, 7 do
		local station = if i == 0 then LIKED else i
		local tile = New("TextButton", { Text = "", BackgroundColor3 = WHITE, BackgroundTransparency = 0.88, LayoutOrder = i, Parent = quick }, { Corner(4) })
		Cover(station, nil, 4, { Size = UDim2.fromOffset(42, 42), Parent = tile })
		Text(StationName(station), 12, { Position = UDim2.fromOffset(49, 0), Size = UDim2.new(1, -53, 1, 0), FontFace = kit.Theme.Bold, TextWrapped = true,
			TextYAlignment = Enum.TextYAlignment.Center, Parent = tile })
		tile.Activated:Connect(function() OpenList(station) end)
	end

	local function Shelf(order: number, title: string, cards: { { Station: number, Song: any?, Title: string, Note: string, Press: () -> () } })
		Heading(home, order, title, 18)
		local shelf = New("ScrollingFrame", { LayoutOrder = order + 1, BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, Size = UDim2.new(1, GAP, 0, 152),
			CanvasSize = UDim2.fromOffset(#cards * 120, 0), ScrollingDirection = Enum.ScrollingDirection.X, Parent = home })
		for i, card in cards do
			local button = New("TextButton", { Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset((i - 1) * 120, 0), Size = UDim2.fromOffset(110, 150), Parent = shelf })
			Cover(card.Station, card.Song, 4, { Size = UDim2.fromOffset(110, 110), Parent = button })
			Text(card.Title, 13, { Position = UDim2.fromOffset(0, 115), Size = UDim2.new(1, 0, 0, 17), FontFace = kit.Theme.Bold, Parent = button })
			Text(card.Note, 12, { Position = UDim2.fromOffset(0, 131), Size = UDim2.new(1, 0, 0, 16), TextColor3 = GREY, Parent = button })
			button.Activated:Connect(card.Press)
		end
	end
	local fresh, lists = {}, {}
	for _, song in Stations.List[1].Songs do
		table.insert(fresh, { Station = 1, Song = song, Title = song[2], Note = song[5], Press = function() Ask("Play", 1, song[1]) end })
	end
	for i, station in Stations.List do
		table.insert(lists, { Station = i, Title = station.Name, Note = station.Genre, Press = function() OpenList(i) end })
	end
	Shelf(3, "New from Brimsdon", fresh)
	Shelf(5, "Playlists", lists)
	local function ShowHome()
		greeting.Text = kit.Greeting()
		Screen("Home", Color3.fromRGB(34, 62, 46))
	end



	local search = New("Frame", { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 1, Parent = content })
	screens.Search = search
	Text("Search", 20, { Position = UDim2.fromOffset(GAP, 0), Size = UDim2.new(1, -2 * GAP, 0, 44), FontFace = kit.Theme.Bold, TextYAlignment = Enum.TextYAlignment.Center,
		Parent = search })
	local well = New("Frame", { BackgroundColor3 = WHITE, Position = UDim2.fromOffset(GAP, 44), Size = UDim2.new(1, -2 * GAP, 0, 36), Parent = search }, { Corner(5) })
	Icon("Search", 20, { Position = UDim2.new(0, 19, 0.5, 0), ImageColor3 = BLACK, Parent = well })
	local box = New("TextBox", { Text = "", PlaceholderText = "Songs or artists", ClearTextOnFocus = false, FontFace = kit.Theme.Bold, TextSize = 14, TextColor3 = BLACK,
		PlaceholderColor3 = Color3.fromRGB(90, 90, 90), BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left, Position = UDim2.fromOffset(38, 0),
		Size = UDim2.new(1, -46, 1, 0), Parent = well })
	local browse = Scroll({ Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 1, -84), Parent = search })
	Margin(browse)
	Heading(browse, 1, "Browse all", 15)
	local genres = New("Frame", { BackgroundTransparency = 1, LayoutOrder = 2, Size = UDim2.new(1, 0, 0, 4 * 78), Parent = browse },
		{ New("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, 68), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }) })
	for i, station in Stations.List do
		local tile = New("TextButton", { Text = "", BackgroundColor3 = Ground(i), LayoutOrder = i, Parent = genres }, { Corner(5) })
		Cover(i, nil, 3, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -8, 1, -7), Size = UDim2.fromOffset(36, 36), Rotation = 12, Parent = tile })
		Text(station.Genre, 14, { Position = UDim2.fromOffset(9, 7), Size = UDim2.new(1, -18, 0, 18), FontFace = kit.Theme.Bold, Parent = tile })
		tile.Activated:Connect(function() OpenList(i) end)
	end
	local found = Scroll({ Position = UDim2.fromOffset(0, 84), Size = UDim2.new(1, 0, 1, -84), Visible = false, Parent = search })
	box:GetPropertyChangedSignal("Text"):Connect(function()
		local words = string.lower(box.Text):match("^%s*(.-)%s*$") :: string
		found.Visible, browse.Visible = words ~= "", words == ""
		Clear(found)
		if words == "" then return end
		local n = 0
		for _, song in Stations.All do
			local station = Stations.List[song.Station]
			if string.find(string.lower(table.concat({ song[2], song[5], station.Name, station.Genre }, "\n")), words, 1, true) then
				n += 1
				SongRow(found, n, song, function() Ask("Play", song.Station, song[1]) end)
			end
		end
		if n == 0 then Text("Nothing found", 14, { Size = UDim2.new(1, 0, 0, 60), TextXAlignment = CENTRE, TextColor3 = GREY, Parent = found }) end
		Refresh(true)
	end)
	local function ShowSearch() Screen("Search") end



	local library = Scroll({ Size = UDim2.fromScale(1, 1), Parent = content })
	screens.Library = library

	local function ListRow(parent: Instance, order: number, station: number, press: () -> ()): TextButton
		local row = Row(parent, order, 62, press)
		Cover(station, nil, 4, { Position = UDim2.fromOffset(GAP, 5), Size = UDim2.fromOffset(52, 52), Parent = row })
		Text(StationName(station), 15, { Position = UDim2.fromOffset(GAP + 63, 12), Size = UDim2.new(1, -GAP - 108, 0, 19), FontFace = kit.Theme.Bold, Parent = row })
		local n = #Songs(station)
		Text(if Stations.List[station] then Stations.List[station].Genre elseif n == 1 then "1 song" else n .. " songs", 12, { Position = UDim2.fromOffset(GAP + 63, 31),
			Size = UDim2.new(1, -GAP - 108, 0, 16), TextColor3 = GREY, Parent = row })
		return row
	end

	local function PlusRow(parent: Instance, order: number, text: string, press: () -> ())
		local row = Row(parent, order, 62, press)
		local square = New("Frame", { BackgroundColor3 = CARD, Position = UDim2.fromOffset(GAP, 5), Size = UDim2.fromOffset(52, 52), Parent = row }, { Corner(4) })
		Icon("Plus", 24, { ImageColor3 = GREY, Parent = square })
		Text(text, 15, { Position = UDim2.fromOffset(GAP + 63, 0), Size = UDim2.new(1, -GAP - 70, 1, 0), FontFace = kit.Theme.Bold, TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
	end
	local function ShowLibrary()
		Clear(library)
		Heading(library, 0, "Your Library", 20, GAP)
		local own = Stations.OwnAll(player)
		if #own < OWN_MAX then PlusRow(library, 1, "New playlist", function() OpenName() end) end
		ListRow(library, 2, LIKED, function() OpenList(LIKED) end)
		for i, mine in own do ListRow(library, 2 + i, mine.Id, function() OpenList(mine.Id) end) end
		for i in Stations.List do ListRow(library, 50 + i, i, function() OpenList(i) end) end
		Screen("Library")
	end



	local list = Scroll({ Size = UDim2.fromScale(1, 1), Parent = content })
	screens.List = list
	local listStation = 0
	local listPlay: ImageLabel?, listShuffle: { any }? = nil, nil
	local function ShowList(station: number)
		Clear(list)
		listStation = station
		local songs = Songs(station)
		local length = 0
		for _, song in songs do length += song[3] end
		local head = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 244), Parent = list })
		Cover(station, nil, 4, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 10), Size = UDim2.fromOffset(128, 128), Parent = head })
		IconButton("Left", 22, 38, { Position = UDim2.fromOffset(6, 2), Parent = head }, Back)
		Text(StationName(station), 21, { Position = UDim2.fromOffset(GAP, 142), Size = UDim2.new(1, -2 * GAP, 0, 28), FontFace = kit.Theme.Bold, Parent = head })
		Text(if #songs == 0 then "No songs yet" else ("%d songs, %d min"):format(#songs, math.round(length / 60)), 12, { Position = UDim2.fromOffset(GAP, 169),
			Size = UDim2.new(1, -2 * GAP, 0, 18), TextColor3 = GREY, Parent = head })
		local play, playIcon = IconButton("Play", 22, 46, { AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -GAP, 1, -10), BackgroundColor3 = GREEN, Parent = head },
			function() PlayList(station) end)
		play:SetAttribute("PadFirst", true)
		playIcon.ImageColor3 = BLACK
		local mixed = New("TextButton", { Name = "Shuffle", Text = "", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, GAP, 1, -11), Size = UDim2.fromOffset(112, 44), BackgroundColor3 = CARD, Parent = head },
			{ Corner(22) })
		listPlay, listShuffle = playIcon, { Icon("Shuffle", 20, { Position = UDim2.new(0, 25, 0.5, 0), Parent = mixed }),
			Text("Shuffle", 14, { Position = UDim2.fromOffset(43, 0), Size = UDim2.new(1, -50, 1, 0), FontFace = kit.Theme.Bold, TextYAlignment = Enum.TextYAlignment.Center, Parent = mixed }) }
		mixed.Activated:Connect(function() ShuffleList(station) end)
		if station > LIKED then
			IconButton("Dots", 22, 38, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 2), Parent = head }, function() OpenAbout(station) end)
			PlusRow(list, 1, "Add songs", function() OpenPick(station) end)
		end
		for i, song in songs do SongRow(list, 1 + i, song, function() Ask("Play", station, song[1]) end, nil, station) end
		Screen("List", Ground(station))
	end
	function OpenList(station: number)
		list.CanvasPosition = Vector2.zero
		Open(function() ShowList(station) end)
	end



	local bars: { (number, number) -> () } = {}
	local function IsPress(input: InputObject): boolean
		return input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch
	end
	local nowScroll = Scroll({ Size = UDim2.fromScale(1, 1), Parent = nowView })


	local function Track(holder: Instance, name: string, high: number, moved: (number) -> (), dropped: () -> ()): (TextButton, (number) -> ())
		local track = New("Frame", { Position = UDim2.fromOffset(0, 8), Size = UDim2.new(1, 0, 0, 4), BackgroundColor3 = WHITE, BackgroundTransparency = 0.7, BorderSizePixel = 0,
			Parent = holder }, { Corner(2) })
		local fill = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = track }, { Corner(2) })
		local knob = New("Frame", { AnchorPoint = Vector2.new(0.5, 0.5), Size = UDim2.fromOffset(11, 11), BackgroundColor3 = WHITE, Parent = track }, { Corner(6) })
		local hit = New("TextButton", { Name = name, Text = "", BackgroundTransparency = 1, Position = UDim2.fromOffset(0, 10 - high / 2), Size = UDim2.new(1, 0, 0, high), Parent = holder })
		DragCursor.Watch(hit)
		local held: InputObject? = nil
		local picked = false
		local function Colour() fill.BackgroundColor3 = if held or picked then GREEN else WHITE end
		hit.SelectionGained:Connect(function() picked = true Colour() end)
		hit.SelectionLost:Connect(function() picked = false Colour() end)
		local function From(x: number) moved(math.clamp((x - track.AbsolutePosition.X) / track.AbsoluteSize.X, 0, 1)) end
		hit.InputBegan:Connect(function(input)
			if not IsPress(input) or input.UserInputState ~= Enum.UserInputState.Begin then return end
			held = input
			nowScroll.ScrollingEnabled = false
			Colour()
			DragCursor.Grab("Spoonify", true)
			From(input.Position.X)
		end)
		UserInputService.InputChanged:Connect(function(input)
			if held and (input == held or (held.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType == Enum.UserInputType.MouseMovement)) then From(input.Position.X) end
		end)
		UserInputService.InputEnded:Connect(function(input)
			if not held or (input ~= held and (held.UserInputType == Enum.UserInputType.Touch or input.UserInputType ~= held.UserInputType)) then return end
			held = nil
			nowScroll.ScrollingEnabled = true
			Colour()
			DragCursor.Grab("Spoonify", false)
			dropped()
		end)
		return hit, function(part: number)
			fill.Size, knob.Position = UDim2.fromScale(part, 1), UDim2.fromScale(part, 0.5)
		end
	end
	local function Progress(parent: Instance, props: { [string]: any })
		props.BackgroundTransparency, props.Size, props.Parent = 1, UDim2.new(1, -2 * GAP - 8, 0, 34), parent
		local holder = New("Frame", props)
		local gone = Text("", 11, { Position = UDim2.fromOffset(0, 18), Size = UDim2.new(0.5, 0, 0, 14), TextColor3 = GREY, Parent = holder })
		local whole = Text("", 11, { Position = UDim2.new(0.5, 0, 0, 18), Size = UDim2.new(0.5, 0, 0, 14), TextColor3 = GREY, TextXAlignment = RIGHT, Parent = holder })
		local dragging: number? = nil
		local drops = 0
		local length = 1
		local Line: (number) -> ()
		local function Draw(part: number)
			Line(part)
			gone.Text, whole.Text = Clock(part * length), Clock(length)
		end
		local hit
		hit, Line = Track(holder, "Seek", 26, function(part)
			drops += 1
			dragging = part
			Draw(part)
		end, function()
			Ask("Seek", (dragging or 0) * length)
			local drop = drops
			task.delay(0.2, function() if drops == drop then dragging = nil end end)
		end)
		PadSlider.Watch(hit, function(push)
			local _, at = Playing()
			Ask("Seek", at + push * 5)
		end)
		table.insert(bars, function(at, long)
			length = long
			if not dragging then Draw(math.clamp(at / long, 0, 1)) end
		end)
	end



	local face = New("Frame", { BackgroundTransparency = 1, LayoutOrder = 1, Parent = nowScroll })
	IconButton("Down", 22, 38, { Position = UDim2.fromOffset(8, 2), Parent = face }, Back)
	local fromTop = Text("Playing from", 11, { Position = UDim2.fromOffset(50, 6), Size = UDim2.new(1, -100, 0, 14), TextXAlignment = CENTRE, Parent = face })
	local fromLabel = Text("", 13, { Position = UDim2.fromOffset(50, 19), Size = UDim2.new(1, -100, 0, 17), TextXAlignment = CENTRE, FontFace = kit.Theme.Bold, Parent = face })
	IconButton("Dots", 22, 38, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 2), Parent = face }, function()
		local song = Playing()
		if song then OpenMenu(song) end
	end)
	local art = Cover(1, nil, 6, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 48), Parent = face })
	local UNDER = 246
	local under = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, UNDER), Parent = face })
	local nowTitle = Text("", 18, { Position = UDim2.fromOffset(GAP + 4, 0), Size = UDim2.new(1, -2 * GAP - 46, 0, 23), FontFace = kit.Theme.Bold, Parent = under })
	local nowArtist = Text("", 13, { Position = UDim2.fromOffset(GAP + 4, 23), Size = UDim2.new(1, -2 * GAP - 46, 0, 18), TextColor3 = GREY, Parent = under })
	local function LikePlaying()
		local song = Playing()
		if song then Like(song) end
	end
	local _, nowHeart = IconButton("Heart", 24, 40, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -GAP + 3, 0, 1), Parent = under }, LikePlaying)
	Progress(under, { Position = UDim2.fromOffset(GAP + 4, 48) })
	local function Control(name: string, x: number, size: number): ImageLabel
		local _, image = IconButton(name, size, 42, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(x, 0, 0, 113), Parent = under }, function() Ask(name) end)
		return image
	end
	local shuffleIcon = Control("Shuffle", 0.12, 22)
	Control("Back", 0.31, 28)
	Control("Skip", 0.69, 28)
	local repeatIcon = Control("Repeat", 0.88, 22)
	local function Toggle()
		if Playing() then Ask("Toggle") else Ask("Play", 1) end
	end
	local bigPlay, nowPlay = IconButton("Play", 24, 56, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.new(0.5, 0, 0, 113), BackgroundColor3 = WHITE, Parent = under }, Toggle)
	nowPlay.ImageColor3 = BLACK
	bigPlay:SetAttribute("PadFirst", true)

	local loudest = 3
	local loud = 1
	local using = false
	local function KeepLoud()
		local volume = PlayerSettings.Get("MusicVolume")
		if volume > 0 then loud = volume end
	end
	local _, speaker = IconButton("Speaker", 20, 44, { Position = UDim2.fromOffset(GAP - 8, 144), Parent = under }, function()
		KeepLoud()
		PlayerSettings.Set("MusicVolume", if PlayerSettings.Get("MusicVolume") > 0 then 0 else loud)
	end)
	speaker.AnchorPoint, speaker.Position = Vector2.new(0, 0.5), UDim2.new(0, 12, 0.5, 0)
	local muted = Icon("X", 10, { Position = UDim2.new(0, 31, 0.5, 0), Parent = speaker.Parent })
	local volumeHolder = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(GAP + 44, 156), Size = UDim2.new(1, -2 * GAP - 48, 0, 20), Parent = under })
	local function PutVolume(volume: number)
		if not using then KeepLoud() end
		using = true
		PlayerSettings.Set("MusicVolume", math.clamp(math.round(volume * 20) / 20, 0, loudest), true)
	end
	local function LeaveVolume()
		using = false
		KeepLoud()
		PlayerSettings.Save()
	end
	local volumeHit, DrawVolume = Track(volumeHolder, "Volume", 44, function(part) PutVolume(part * loudest) end, LeaveVolume)
	PadSlider.Watch(volumeHit, function(push) PutVolume(PlayerSettings.Get("MusicVolume") + push * 0.1) end, LeaveVolume)
	local function ShowVolume()
		local volume = PlayerSettings.Get("MusicVolume")
		DrawVolume(volume / loudest)
		muted.Visible = volume == 0
		local part, high = if volume == 0 then 0.65 else 1, speaker.ImageRectSize.Y
		speaker.Size, speaker.ImageRectSize = UDim2.fromOffset(20 * part, 20), Vector2.new(high * part, high)
	end
	PlayerSettings.Changed:Connect(ShowVolume)
	ShowVolume()

	local deviceIcon = Icon("Headphones", 17, { AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, GAP + 4, 0, 234), ImageColor3 = GREEN, Parent = under })
	local deviceLabel = Text("", 13, { Position = UDim2.fromOffset(GAP + 32, 224), Size = UDim2.new(1, -2 * GAP - 40, 0, 20), TextColor3 = GREEN, FontFace = kit.Theme.Bold,
		TextYAlignment = Enum.TextYAlignment.Center, Parent = under })

	local _, popIcon = IconButton("PopOut", 20, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -GAP - 68, 0, 206), Parent = under },
		function() PlayerSettings.Set("MusicWidget", if PlayerSettings.Get("MusicWidget") == 0 then 1 else 0) end)
	IconButton("Sound", 20, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -GAP - 32, 0, 206), Parent = under }, kit.OpenSound)
	local lockButton, lockIcon = IconButton("Lock", 19, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -GAP - 104, 0, 206), Parent = under }, ToggleLock)
	IconButton("Queue", 20, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -GAP + 4, 0, 206), Parent = under }, function() OpenQueue() end)

	local wordsCard = Row(nowScroll, 2, 190, function() OpenLyrics() end)
	local wordsBack = New("Frame", { Position = UDim2.fromOffset(GAP, 6), Size = UDim2.new(1, -2 * GAP, 1, -18), Parent = wordsCard }, { Corner(10) })
	Text("Lyrics", 15, { Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -28, 0, 20), FontFace = kit.Theme.Bold, Parent = wordsBack })
	local function WordsList(props: { [string]: any }, size: number, gap: number, after: number, rest: number, looks: any, press: ((any) -> ())?): any
		local frame = Scroll(props, gap)
		New("UIPadding", { PaddingBottom = UDim.new(0, after), Parent = frame })
		return LyricLines.New(frame, looks, rest, function(text: string, order: number, line: any)
			local label = New(if press then "TextButton" else "TextLabel", { Text = text, LayoutOrder = order, BackgroundTransparency = 1, FontFace = kit.Theme.Bold, TextSize = size,
				TextWrapped = true, TextXAlignment = Enum.TextXAlignment.Left, Size = UDim2.new(1, 0, 0, size), Parent = frame })
			if press then label.Activated:Connect(function() press(line) end) end
			return label
		end)
	end
	local dim = { Colour = WHITE, Clear = 0.5 }
	local card = WordsList({ Position = UDim2.fromOffset(14, 38), Size = UDim2.new(1, -28, 1, -50), ScrollingEnabled = false, Active = false, Interactable = false, Parent = wordsBack },
		17, 8, 150, 0, { Past = { Colour = WHITE, Clear = 1 }, Now = { Colour = WHITE, Clear = 0 }, Next = dim, Later = dim })

	function OpenNow()
		Open(function()
			local song, _, _, station = Playing()
			Put(nowView, if song then Ground(station, song) else nil)
		end)
		nowScroll.CanvasPosition = Vector2.zero
		nowView.Position = UDim2.fromScale(0, 0.25)
		TweenService:Create(nowView, TweenInfo.new(0.22, Enum.EasingStyle.Quart, Enum.EasingDirection.Out), { Position = UDim2.new() }):Play()
	end



	IconButton("Down", 22, 38, { Position = UDim2.fromOffset(8, 2), Parent = lyricsView }, Back)
	local wordsTitle = Text("", 14, { Position = UDim2.fromOffset(50, 4), Size = UDim2.new(1, -100, 0, 18), TextXAlignment = CENTRE, FontFace = kit.Theme.Bold, Parent = lyricsView })
	local wordsArtist = Text("", 12, { Position = UDim2.fromOffset(50, 21), Size = UDim2.new(1, -100, 0, 16), TextXAlignment = CENTRE, Parent = lyricsView })

	local _, screenIcon = IconButton("Screen", 20, 38, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -8, 0, 2), Parent = lyricsView }, function()
		local on = PlayerSettings.Get("MusicLyrics") ~= 1
		PlayerSettings.Set("MusicLyrics", if on then 1 else 0)
		Say(if on then "Lyrics on screen" else "Lyrics off screen")
		Refresh(true)
	end)
	local ahead = { Colour = BLACK, Clear = 0.25 }
	local sheet = WordsList({ Position = UDim2.fromOffset(18, 56), Size = UDim2.new(1, -36, 1, -56 - 96), Parent = lyricsView }, 20, 12, 160, 0.28,
		{ Past = { Colour = WHITE, Clear = 0.35 }, Now = { Colour = WHITE, Clear = 0 }, Next = ahead, Later = ahead }, function(line) Ask("Seek", line.At) end)
	local words = sheet.Frame
	local noWords = Text("No lyrics for this song", 20, { Position = UDim2.fromOffset(18, 56), Size = UDim2.new(1, -36, 0, 60), TextWrapped = true, FontFace = kit.Theme.Bold, Parent = lyricsView })
	local _, wordsPlay = IconButton("Play", 20, 44, { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, -8), BackgroundColor3 = WHITE, Parent = lyricsView }, Toggle)
	wordsPlay.ImageColor3 = BLACK
	Progress(lyricsView, { AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, GAP + 4, 1, -56) })
	local wordsSong, touched = 0, 0
	words.InputBegan:Connect(function(input) if IsPress(input) then touched = os.clock() end end)
	words.InputChanged:Connect(function(input) if input.UserInputType == Enum.UserInputType.MouseWheel then touched = os.clock() end end)
	local function DrawWords(song: any)
		wordsSong = song[1]
		local lines = Lyrics.Lines(song[1])
		sheet:Draw(lines)
		card:Draw(lines)
		noWords.Visible = #lines == 0
	end
	function OpenLyrics()
		Open(function()
			local song, _, _, station = Playing()
			Put(lyricsView, if song then Ground(station, song) else nil)
		end)
	end



	IconButton("Down", 22, 38, { Position = UDim2.fromOffset(8, 2), Parent = queueView }, Back)
	Text("Queue", 15, { Position = UDim2.fromOffset(50, 0), Size = UDim2.new(1, -100, 0, 42), TextXAlignment = CENTRE, FontFace = kit.Theme.Bold,
		TextYAlignment = Enum.TextYAlignment.Center, Parent = queueView })
	local queue = Scroll({ Position = UDim2.fromOffset(0, 44), Size = UDim2.new(1, 0, 1, -44), Parent = queueView })
	local function DrawQueue()
		Clear(queue)
		local target = Stations.Target(player)
		local song, _, _, station = Playing()
		if not target or not song then return end
		Heading(queue, 1, "Now playing", 14, GAP)
		SongRow(queue, 2, song, Back)
		local queued = Stations.Read(target:GetAttribute("RadioQueue"))
		if #queued > 0 then Heading(queue, 3, "Next in queue", 14, GAP) end
		for i, id in queued do
			SongRow(queue, 3 + i, Stations.Songs[id], function() Ask("JumpQueue", i) end, function() Ask("Unqueue", i) end)
		end
		Heading(queue, 50, "Next from " .. StationName(station, target), 14, GAP)
		for i, id in Stations.Read(target:GetAttribute("RadioUp")) do
			SongRow(queue, 50 + i, Stations.Songs[id], function() Ask("JumpUp", i) end)
		end
	end
	function OpenQueue()
		queue.CanvasPosition = Vector2.zero
		Open(function() Put(queueView) end)
	end



	local menuList = Scroll({ Size = UDim2.new(1, 0, 1, -44), Parent = menuView })
	local menuClose = New("TextButton", { Text = "Close", FontFace = kit.Theme.Bold, TextSize = 15, TextColor3 = WHITE, BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 42), Parent = menuView })
	menuClose.Activated:Connect(Back)
	local function Item(order: number, icon: string, text: string, press: () -> ())
		local row = Row(menuList, order, 46, press)
		Icon(icon, 22, { Position = UDim2.new(0, GAP + 14, 0.5, 0), ImageColor3 = if icon == "HeartFull" then GREEN else GREY, Parent = row })
		Text(text, 15, { Position = UDim2.fromOffset(GAP + 42, 0), Size = UDim2.new(1, -GAP - 50, 1, 0), TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
	end

	function OpenMenu(song: any, from: number?)
		Open(function()
			Clear(menuList)
			local head = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 196), Parent = menuList })
			Cover(0, song, 4, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(116, 116), Parent = head })
			Text(song[2], 16, { Position = UDim2.fromOffset(GAP, 138), Size = UDim2.new(1, -2 * GAP, 0, 22), TextXAlignment = CENTRE, FontFace = kit.Theme.Bold, Parent = head })
			Text(song[5], 13, { Position = UDim2.fromOffset(GAP, 160), Size = UDim2.new(1, -2 * GAP, 0, 18), TextXAlignment = CENTRE, TextColor3 = GREY, Parent = head })
			local liked = IsLiked(song[1])
			Item(1, if liked then "HeartFull" else "Heart", if liked then "Remove from Liked Songs" else "Add to Liked Songs", function()
				Like(song)
				Back()
			end)
			Item(2, "Plus", "Add to playlist", function() OpenAdd(song) end)
			if from and from > LIKED then
				Item(3, "Bin", "Remove from this playlist", function()
					remote:FireServer("Put", from, song[1], false)
					Say("Removed")
					Back()
				end)
			end
			Item(4, "Queue", "Add to queue", function()
				if Stations.Target(player) then Say("Added to queue") end
				Ask("Queue", song[1])
				Back()
			end)
			Item(5, "Playlist", "Go to playlist", function() OpenList(song.Station) end)
			Item(6, "Jam", if player:GetAttribute("Jam") then "Jam" else "Start a jam", function() OpenJam() end)
			Put(menuView, Ground(song.Station, song))
		end)
	end



	local function OnList(station: number, song: any): boolean return table.find(Songs(station), song) ~= nil end

	local function Tick(row: Instance, on: boolean)
		Icon(if on then "Check" else "Plus", 24, { Position = UDim2.new(1, -GAP - 12, 0.5, 0), ImageColor3 = if on then GREEN else GREY, Parent = row })
	end

	function OpenAdd(song: any)
		Open(function()
			Clear(menuList)
			Heading(menuList, 0, "Add to playlist", 18, GAP)
			local own = Stations.OwnAll(player)
			if #own < OWN_MAX then PlusRow(menuList, 1, "New playlist", function() OpenName(nil, song) end) end
			Tick(ListRow(menuList, 2, LIKED, function() Like(song) end), IsLiked(song[1]))
			for i, mine in own do
				local on = OnList(mine.Id, song)
				Tick(ListRow(menuList, 2 + i, mine.Id, function()
					remote:FireServer("Put", mine.Id, song[1], not on)
					Say((if on then "Removed from " else "Added to ") .. mine.Name)
				end), on)
			end
			Put(menuView, Ground(song.Station, song))
		end)
	end

	function OpenPick(station: number)
		menuList.CanvasPosition = Vector2.zero
		Open(function()
			Clear(menuList)
			Heading(menuList, 0, "Add songs", 18, GAP)
			for i, song in Stations.All do
				local on = OnList(station, song)
				local row = Row(menuList, i, 50, function() remote:FireServer("Put", station, song[1], not on) end)
				Cover(0, song, 3, { Position = UDim2.fromOffset(GAP, 5), Size = UDim2.fromOffset(40, 40), Parent = row })
				Text(song[2], 14, { Position = UDim2.fromOffset(GAP + 50, 7), Size = UDim2.new(1, -GAP - 94, 0, 18), FontFace = kit.Theme.Bold, Parent = row })
				Text(song[5], 12, { Position = UDim2.fromOffset(GAP + 50, 25), Size = UDim2.new(1, -GAP - 94, 0, 16), TextColor3 = GREY, Parent = row })
				Tick(row, on)
			end
			Put(menuView, Ground(station))
		end)
	end
	local sure = 0
	function OpenAbout(station: number)
		sure = 0
		Open(function()
			Clear(menuList)
			local head = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 176), Parent = menuList })
			Cover(station, nil, 4, { AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0, 14), Size = UDim2.fromOffset(116, 116), Parent = head })
			Text(StationName(station), 16, { Position = UDim2.fromOffset(GAP, 138), Size = UDim2.new(1, -2 * GAP, 0, 22), TextXAlignment = CENTRE, FontFace = kit.Theme.Bold, Parent = head })
			Item(1, "Plus", "Add songs", function() OpenPick(station) end)
			Item(2, "Pencil", "Rename", function() OpenName(station) end)
			Item(3, "Bin", if sure > 0 then "Delete for good?" else "Delete", function()
				if sure == 0 then
					sure = 1
					if here then here() end
					return
				end
				remote:FireServer("Delete", station)
				Say("Deleted")
				Root(ShowLibrary)
			end)
			Put(menuView, Ground(station))
		end)
	end

	Text("Name your playlist", 18, { Position = UDim2.fromOffset(GAP, 60), Size = UDim2.new(1, -2 * GAP, 0, 26), TextXAlignment = CENTRE, FontFace = kit.Theme.Bold, Parent = nameView })
	local nameBox = New("TextBox", { Text = "", PlaceholderText = "Playlist name", ClearTextOnFocus = false, FontFace = kit.Theme.Bold, TextSize = 20, TextColor3 = WHITE,
		PlaceholderColor3 = GREY, BackgroundTransparency = 1, TextTruncate = Enum.TextTruncate.AtEnd, Position = UDim2.fromOffset(GAP, 106), Size = UDim2.new(1, -2 * GAP, 0, 40), Parent = nameView })
	New("Frame", { BackgroundColor3 = WHITE, BackgroundTransparency = 0.6, BorderSizePixel = 0, Position = UDim2.fromOffset(GAP + 10, 148), Size = UDim2.new(1, -2 * GAP - 20, 0, 1), Parent = nameView })
	local save: (() -> ())? = nil
	local function NameButton(text: string, x: number, colour: Color3, ink: Color3, press: () -> ()): TextButton
		local button = New("TextButton", { Text = text, FontFace = kit.Theme.Bold, TextSize = 15, TextColor3 = ink, BackgroundColor3 = colour, AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(x, 0, 0, 176), Size = UDim2.fromOffset(112, 40), Parent = nameView }, { Corner(20) })
		button.Activated:Connect(press)
		return button
	end
	NameButton("Cancel", 0.27, Color3.fromRGB(85, 85, 85), WHITE, Back)
	local saveButton = NameButton("Create", 0.73, GREEN, BLACK, function() if save then save() end end)
	nameBox:GetPropertyChangedSignal("Text"):Connect(function()
		if #nameBox.Text > Stations.NAME_MAX then nameBox.Text = string.sub(nameBox.Text, 1, utf8.offset(nameBox.Text, 0, Stations.NAME_MAX + 1) - 1) end
	end)
	nameBox.FocusLost:Connect(function(enter) if enter and save and top == nameView then save() end end)

	local opening = false
	function OpenName(station: number?, song: any?)
		Open(function()
			nameBox.Text = if station then StationName(station) else "My playlist " .. #Stations.OwnAll(player) + 1
			saveButton.Text = if station then "Save" else "Create"
			save = function()
				save = nil
				if station then
					remote:FireServer("Rename", station, nameBox.Text)
				else
					opening = song == nil
					remote:FireServer("New", nameBox.Text, if song then song[1] else nil)
					if song then Say("Added to " .. nameBox.Text) end
				end
				Back()
			end
			Put(nameView, Color3.fromRGB(70, 70, 70))
		end)
	end
	player:GetAttributeChangedSignal("Playlists"):Connect(function()
		if not here or top == nameView then return end
		local own = Stations.OwnAll(player)
		if opening and own[1] then
			opening = false
			OpenList(own[1].Id)
		else
			here()
			Refresh(true)
		end
	end)



	local jamRemote = remote.Parent:WaitForChild("Jam")
	local invites: { [Player]: number } = {}
	local NameOf = ShownAs.Name

	local function Person(order: number, other: Player, note: string, press: () -> ()): TextLabel
		local row = Row(menuList, order, 52, press)
		New("ImageLabel", { Image = ShownAs.Picture(math.max(other.UserId, 1), 150), BackgroundColor3 = CARD, Position = UDim2.fromOffset(GAP, 6),
			Size = UDim2.fromOffset(40, 40), Parent = row }, { Corner(20) })
		Text(NameOf(other), 15, { Position = UDim2.fromOffset(GAP + 50, 0), Size = UDim2.new(1, -GAP - 126, 1, 0), FontFace = kit.Theme.Bold, TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
		return Text(note, 13, { AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, -GAP, 0, 0), Size = UDim2.new(0, 70, 1, 0), TextXAlignment = Enum.TextXAlignment.Right,
			TextColor3 = GREY, TextYAlignment = Enum.TextYAlignment.Center, Parent = row })
	end
	local function Nothing() end
	local function ShowInvite()
		Clear(menuList)
		Heading(menuList, 0, "Invite", 18, GAP)
		local others = {}
		for _, other in Players:GetPlayers() do
			if other ~= player and other:GetAttribute("Jam") ~= player:GetAttribute("Jam") then table.insert(others, other) end
		end
		table.sort(others, function(a, b) return NameOf(a) < NameOf(b) end)
		for i, other in others do
			local note
			note = Person(i, other, "Invite", function()
				jamRemote:FireServer("Invite", other)
				note.Text = "Invited"
			end)
			note.TextColor3 = GREEN
		end
		if #others == 0 then Heading(menuList, 1, "Nobody else is here", 14, GAP) end
		Put(menuView, Color3.fromRGB(34, 92, 58))
	end
	local function ShowJam()
		Clear(menuList)
		local members = Stations.Jam(player)
		Heading(menuList, 0, "Jam", 18, GAP)
		if #members > 0 then
			for i, other in members do Person(i, other, if i == 1 then "Host" else "", Nothing) end
			Item(100, "Invite", "Invite", function() Open(ShowInvite) end)
			Item(101, "Leave", "Leave", function() jamRemote:FireServer("Leave") end)
		else
			Item(1, "Jam", "Start a jam", function() jamRemote:FireServer("Start") end)
		end
		local i = 200
		for other, till in invites do
			if not other.Parent or os.clock() > till or not other:GetAttribute("Jam") or table.find(members, other) then continue end
			i += 1
			Person(i, other, "Join", function()
				invites[other] = nil
				jamRemote:FireServer("Join", other)
			end).TextColor3 = GREEN
		end
		Put(menuView, Color3.fromRGB(34, 92, 58))
	end
	function OpenJam() Open(ShowJam) end
	local function Again()
		if here == ShowJam and top == menuView then ShowJam() end
	end
	jamRemote.OnClientEvent:Connect(function(what: string, from: Player)
		if what ~= "Invited" then return end
		invites[from] = os.clock() + 180
		Again()
	end)
	local function Watch(other: Player)
		other:GetAttributeChangedSignal("Jam"):Connect(function()
			Again()
			Refresh(true)
		end)
	end
	Players.PlayerAdded:Connect(Watch)
	Players.PlayerRemoving:Connect(function(other) invites[other] = nil end)
	for _, other in Players:GetPlayers() do Watch(other) end



	local mini = New("TextButton", { Name = "Mini", Text = "", AnchorPoint = Vector2.new(0, 1), Position = UDim2.new(0, 7, 1, -TABS), Size = UDim2.new(1, -14, 0, MINI),
		BackgroundColor3 = CARD, Parent = main }, { Corner(6) })
	local miniCover = Cover(1, nil, 4, { Position = UDim2.fromOffset(6, 6), Size = UDim2.fromOffset(38, 38), Parent = mini })
	local miniTitle = Text("", 13, { Position = UDim2.fromOffset(52, 8), Size = UDim2.new(1, -132, 0, 17), FontFace = kit.Theme.Bold, Parent = mini })
	local miniNote = Text("", 12, { Position = UDim2.fromOffset(52, 25), Size = UDim2.new(1, -132, 0, 16), Parent = mini })
	local miniLike, miniHeart = IconButton("Heart", 20, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -40, 0.5, 0), Parent = mini }, LikePlaying)
	local miniToggle, miniPlay = IconButton("Play", 20, 36, { AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -4, 0.5, 0), Parent = mini }, Toggle)
	local miniTrack = New("Frame", { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 1), Size = UDim2.new(1, -14, 0, 2), BackgroundColor3 = WHITE,
		BackgroundTransparency = 0.7, BorderSizePixel = 0, Parent = mini })
	local miniFill = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Parent = miniTrack })
	mini.Activated:Connect(function()
		if Playing() then OpenNow() end
	end)
	local function Tab(i: number, name: string, title: string, show: () -> ())
		local button = New("TextButton", { Name = "Tab" .. name, Text = "", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale((i - 1) / 3, 1),
			Size = UDim2.new(1 / 3, 0, 0, TABS), Parent = main })
		tabs[name] = { Icon = Icon(name, 22, { Position = UDim2.new(0.5, 0, 0, 17), Parent = button }),
			Label = Text(title, 10, { Position = UDim2.fromOffset(0, 30), Size = UDim2.new(1, 0, 0, 13), TextXAlignment = CENTRE, Parent = button }) }
		button.Activated:Connect(function() Root(show) end)
	end
	Tab(1, "Home", "Home", ShowHome)
	Tab(2, "Search", "Search", ShowSearch)
	Tab(3, "Library", "Your Library", ShowLibrary)



	local shown = ""

	local function Device(target: Instance): (string, string)
		if target == player then
			if Stations.Wearing(player) then return "Headphones", "Headphones" end
			return "Speaker", "Phone speaker"
		end
		if target:IsA("Model") then return "Car", "Connected to " .. target.Name end
		return "Speaker", "Connected to home radio"
	end
	local function PlayIcon(image: ImageLabel?, going: boolean)
		if image then SetIcon(image, if going then "Pause" else "Play") end
	end

	local function Redraw(target: Instance?, song: any, paused: boolean, station: number)
		if top == queueView then DrawQueue() end
		local going = song ~= nil and not paused
		for heart, id in hearts do
			local liked = IsLiked(id)
			SetIcon(heart, if liked then "HeartFull" else "Heart")
			heart.ImageColor3 = if liked then GREEN else GREY
		end
		for title, id in titles do title.TextColor3 = if song and id == song[1] then GREEN else WHITE end
		PlayIcon(listPlay, going and IsOn(listStation))
		for _, image in { miniPlay, nowPlay, wordsPlay } do PlayIcon(image, going) end
		if listShuffle then
			local colour = if Has("RadioShuffle") and IsOn(listStation) then GREEN else WHITE
			listShuffle[1].ImageColor3, listShuffle[2].TextColor3 = colour, colour
		end
		shuffleIcon.ImageColor3 = if Has("RadioShuffle") then GREEN else WHITE
		repeatIcon.ImageColor3 = if Has("RadioRepeat") then GREEN else WHITE
		SetIcon(repeatIcon, if Has("RadioRepeat") then "RepeatOne" else "Repeat")
		screenIcon.ImageColor3 = if PlayerSettings.Get("MusicLyrics") == 1 then GREEN else WHITE
		local drives = Driving() ~= nil
		local locked = if drives then player:GetAttribute("RadioLock") == true else Stations.Locked(player, target)
		lockButton.Visible = drives or locked
		SetIcon(lockIcon, if locked then "Lock" else "Unlock")
		lockIcon.ImageColor3 = if locked then GREEN else WHITE
		local jammers = #Stations.Jam(player)
		fromTop.Text = if jammers > 1 then ("Jam with %d people"):format(jammers) elseif jammers == 1 then "Jam" else "Playing from"
		popIcon.ImageColor3 = if PlayerSettings.Get("MusicWidget") > 0 then GREEN else WHITE
		miniToggle.Visible = target ~= nil
		miniLike.Visible, miniTrack.Visible, miniCover.Visible = song ~= nil, song ~= nil, song ~= nil
		local left = if song then 52 else 14
		miniTitle.Position, miniNote.Position = UDim2.fromOffset(left, 8), UDim2.fromOffset(left, 25)
		if not song then
			miniTitle.Text, miniNote.Text = "Nothing playing", if target and target ~= player then select(2, Device(target)) else ""
			if miniNote.Text == "" then miniTitle.Position = UDim2.new(0, left, 0.5, -9) end
			miniNote.TextColor3 = GREEN
			mini.BackgroundColor3 = CARD
			if top ~= main and top ~= menuView and top ~= nameView then Root(ShowHome) end
			return
		end
		local liked = IsLiked(song[1])
		for _, heart in { miniHeart, nowHeart } do
			SetIcon(heart, if liked then "HeartFull" else "Heart")
			heart.ImageColor3 = if liked then GREEN else WHITE
		end
		local ground = Ground(station, song)
		SetCover(miniCover, 0, song)
		SetCover(art, 0, song)
		miniTitle.Text, miniNote.Text, miniNote.TextColor3 = song[2], song[5], Color3.fromRGB(215, 215, 215)
		mini.BackgroundColor3 = ground
		nowTitle.Text, nowArtist.Text, fromLabel.Text = song[2], song[5], StationName(station, target)
		wordsTitle.Text, wordsArtist.Text = song[2], song[5]
		local icon, device = Device(target :: Instance)
		SetIcon(deviceIcon, icon)
		deviceLabel.Text = device
		wordsCard.Visible = #Lyrics.Lines(song[1]) > 0
		wordsBack.BackgroundColor3 = ground:Lerp(WHITE, 0.12)


		local room = page.AbsoluteWindowSize.Y / TvSize.Inside(page) - 48 - 12 - UNDER
		local lying = room < 90
		local size = if lying then 48 else math.clamp(room - (if wordsCard.Visible then 34 else 0), 90, 236)
		local y, x = if lying then 49 else 48 + size + 12, if lying then GAP + 4 + size + 12 else GAP + 4
		art.Size = UDim2.fromOffset(size, size)
		art.Position = if lying then UDim2.fromOffset(GAP + 4 + size / 2, 44) else UDim2.new(0.5, 0, 0, 48)
		nowTitle.Position, nowTitle.Size = UDim2.fromOffset(x, 0), UDim2.new(1, -x - GAP - 42, 0, 23)
		nowArtist.Position, nowArtist.Size = UDim2.fromOffset(x, 23), UDim2.new(1, -x - GAP - 42, 0, 18)
		under.Position = UDim2.fromOffset(0, y)
		face.Size = UDim2.new(1, 0, 0, y + UNDER)
		if wordsSong ~= song[1] then DrawWords(song) end
		if top == nowView or top == lyricsView then kit.Tint(ground, BLACK, if top == lyricsView then 1 else 0.9) end
	end
	RunService.RenderStepped:Connect(function(dt: number)
		if (top ~= lyricsView and top ~= nowView) or not kit.Showing() then return end
		local song, at = Playing()
		if not song or wordsSong ~= song[1] then return end
		local now = Lyrics.Line(Lyrics.Lines(song[1]), at)
		if top == lyricsView then sheet:Step(now, dt, os.clock() - touched < 3) else card:Step(now, dt) end
	end)
	function Refresh(all: boolean?)
		local target = Stations.Target(player)
		local song, at, paused, station = Playing()
		local state = { target and target:GetFullName() or "", song and song[1] or 0, tostring(paused), station, page.AbsoluteWindowSize.Y, player:GetAttribute("LikedSongs") or "", tostring(Stations.Wearing(player)), PlayerSettings.Get("MusicWidget"),
			tostring(Driving() ~= nil), tostring(player:GetAttribute("RadioLock")), tostring(Stations.Locked(player, target)) }
		for _, name in { "RadioShuffle", "RadioRepeat", "RadioQueue", "RadioUp" } do table.insert(state, tostring(target and target:GetAttribute(name))) end
		local key = table.concat(state, "|")
		if all or key ~= shown then
			shown = key
			getEars.Visible = target == player and not Stations.Wearing(player)
			Redraw(target, song, paused, station)
		end
		if not song then return end
		miniFill.Size = UDim2.fromScale(math.clamp(at / song[3], 0, 1), 1)
		for _, bar in bars do bar(at, song[3]) end
	end
	task.spawn(function()
		while true do
			if kit.Showing() then Refresh() end
			task.wait(0.1)
		end
	end)

	return {
		Back = Back,

		ShowPlaying = function()
			if not Playing() then Root(ShowHome) elseif top ~= nowView then OpenNow() end
		end,

		Show = function()
			if here then
				here()
				Refresh(true)
			else
				Root(ShowHome)
			end
		end,
	}
end
