

local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HousingPrices = require(ReplicatedStorage:WaitForChild("Prices"):WaitForChild("HousingPrices"))
local LevelUnlocks = require(ReplicatedStorage:WaitForChild("LevelUnlocks"))
local HomeListings = require(script.Parent.Parent:WaitForChild("HomeListings"))
local MapMarkers = require(script.Parent.Parent:WaitForChild("MapMarkers"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local TvSize = require(script.Parent.Parent:WaitForChild("TvSize"))
local player = game:GetService("Players").LocalPlayer

local RGB = Color3.fromRGB
local PAGE, INK, SOFT, LINE = Color3.new(1, 1, 1), RGB(34, 31, 28), RGB(112, 105, 98), RGB(230, 225, 219)
local BRICK, BRICK_DOWN, PRESS = RGB(166, 66, 44), RGB(124, 46, 30), RGB(243, 239, 234)
local TIERS = { "Low", "Medium", "High" }
local COLOURS: { [string]: Color3 } = { Low = RGB(92, 164, 240), Medium = RGB(240, 178, 62), High = RGB(232, 96, 130) }
local HEAD, TABS, ROW = 46, 45, 84
local WIDE = { 44, 68, 86, 80 }

type Home = HomeListings.Home

return function(App: any)
	local New, Icon, Money = App.New, App.Icon, App.Money
	local SERIF, SERIF_BOLD = App.Font("Merriweather"), App.Font("Merriweather", Enum.FontWeight.Bold)
	local SANS, SANS_BOLD = App.Font("SourceSansPro"), App.Font("SourceSansPro", Enum.FontWeight.SemiBold)
	local Text = App.Writer(SANS, INK)

	local page = App.Screen("Homes", PAGE, PAGE)
	local NAME = '<font color="#221f1c">Hobb</font> <font color="#a6422c">&amp;</font> <font color="#221f1c">Lane</font>'
	App.Splash("Homes", PAGE, function(cover)
		Text(NAME, 34, { RichText = true, FontFace = SERIF_BOLD, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, -34), Size = UDim2.new(1, 0, 0, 44), Parent = cover })
		Text("Letting agents", 16, { TextColor3 = SOFT, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, 12), Size = UDim2.new(1, 0, 0, 22), Parent = cover })
	end)
	local browse, detail = App.View(page, "Browse"), App.View(page, "Detail")

	local function Level(): number return ShopCatalog.PlayerLevel(player) end
	local function Spot(home: Home): Vector2 return Vector2.new(home.X, home.Z) end
	local function Picture(home: Home): string return HousingPrices.Pictures[HousingPrices.Interiors[home.Tier]] end

	local function Flag(home: Home): string?
		local need = LevelUnlocks.HomeLevel(home.Tier)
		return if home.Mine then "Your home" elseif home.Taken then "Taken" elseif Level() < need then "Level " .. need else nil
	end


	local function Item(props: { [string]: any }, z: number): any
		props.BackgroundColor3, props.ZIndex = PAGE, z
		local box = App.Button(props, PRESS)
		local photo = New("ImageLabel", { Name = "Photo", BackgroundColor3 = LINE, BorderSizePixel = 0, ScaleType = Enum.ScaleType.Crop, Position = UDim2.fromOffset(16, 10), Size = UDim2.fromOffset(84, 64), ZIndex = z, Parent = box })
		local flag = Text("", 14, { Name = "Flag", FontFace = SANS_BOLD, TextXAlignment = App.Centre, BackgroundTransparency = 0, BorderSizePixel = 0, Position = UDim2.new(0, 0, 1, -22), Size = UDim2.new(1, 0, 0, 22), ZIndex = z, Parent = photo })
		local rent = Text("", 18, { Name = "Rent", FontFace = SERIF_BOLD, Position = UDim2.fromOffset(110, 8), Size = UDim2.fromOffset(74, 24), ZIndex = z, Parent = box })
		Text(HousingPrices.RentEvery, 15, { TextColor3 = SOFT, TextXAlignment = App.Right, Position = UDim2.fromOffset(180, 10), Size = UDim2.new(1, -192, 0, 22), ZIndex = z, Parent = box })
		local name = Text("", 15, { Name = "Address", Position = UDim2.fromOffset(110, 32), Size = UDim2.new(1, -118, 0, 21), TextTruncate = Enum.TextTruncate.AtEnd, ZIndex = z, Parent = box })
		local about = Text("", 15, { Name = "About", TextColor3 = SOFT, Position = UDim2.fromOffset(110, 53), Size = UDim2.new(1, -118, 0, 19), ZIndex = z, Parent = box })
		App.Line(LINE, { Position = UDim2.new(0, 0, 1, -1), ZIndex = z, Parent = box })
		return { Box = box, Set = function(home: Home)
			local says, far = Flag(home), App.Far(Spot(home))
			photo.Image = Picture(home)
			photo.ImageTransparency = if says and not home.Mine then 0.55 else 0
			flag.Visible, flag.Text = says ~= nil, says or ""
			flag.BackgroundColor3, flag.TextColor3 = if home.Mine then BRICK else INK, PAGE
			rent.Text, name.Text = Money(home.Rent), home.Name
			about.Text = HousingPrices.TierNames[home.Tier] .. (if far then ", " .. far .. " away" else "")
		end }
	end



	local shown: Home? = nil
	local facts = App.List({ Size = UDim2.new(1, 0, 1, -64), Parent = detail })
	local foot = New("Frame", { BackgroundColor3 = PAGE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, 64), Parent = detail })
	App.Line(LINE, { Parent = foot })
	local route = App.Button({ Name = "Route", BackgroundColor3 = BRICK, Position = UDim2.fromOffset(16, 9), Size = UDim2.new(1, -32, 0, 46), Parent = foot }, BRICK_DOWN, { App.Corner(3) })
	route:SetAttribute("PadFirst", true)
	Text("Route", 18, { FontFace = SANS_BOLD, TextColor3 = PAGE, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = route })
	route.Activated:Connect(function() if shown then App.Route(Spot(shown)) end end)
	local back = App.Button({ Name = "Back", BackgroundColor3 = PAGE, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(44, 44), ZIndex = 2, Parent = detail }, PRESS, { App.Corner(22) })
	Icon("Arrow", 21, INK, { ZIndex = 2, Parent = back })

	local function Open(home: Home)
		shown = home
		App.Clear(facts)
		facts.CanvasPosition = Vector2.zero
		New("ImageLabel", { LayoutOrder = 1, BackgroundColor3 = LINE, BorderSizePixel = 0, Image = Picture(home), ScaleType = Enum.ScaleType.Crop, Size = UDim2.new(1, 0, 0, math.clamp(math.floor(page.AbsoluteSize.Y / TvSize.Inside(page) * 0.38), 100, 190)), Parent = facts })
		local head = New("Frame", { LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 78), Parent = facts })
		Text(home.Name, 17, { FontFace = SERIF_BOLD, Position = UDim2.fromOffset(16, 12), Size = UDim2.new(1, -32, 0, 26), TextTruncate = Enum.TextTruncate.AtEnd, Parent = head })
		Text(("%s %s"):format(Money(home.Rent), HousingPrices.RentEvery), 22, { FontFace = SERIF, TextColor3 = BRICK, Position = UDim2.fromOffset(16, 40), Size = UDim2.new(1, -32, 0, 30), Parent = head })
		local need = LevelUnlocks.HomeLevel(home.Tier)
		local list: { { string } } = {}
		local function Fact(what: string, value: string?) if value then table.insert(list, { what, value }) end end
		if home.Mine or home.Taken then Fact("Status", if home.Mine then "Your home" else "Taken") end
		Fact("Kind", HousingPrices.TierNames[home.Tier])
		for _, fact in HousingPrices.Facts(home.Tier) do Fact(fact[1], fact[2]) end
		if not home.Mine and need > 0 then Fact("Level needed", if Level() >= need then tostring(need) else ("%d, you're %d"):format(need, Level())) end
		Fact("Away", App.Far(Spot(home)))
		Fact("Map square", MapMarkers.Square(home.X, home.Z))
		for i, fact in list do
			local row = New("Frame", { LayoutOrder = 2 + i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 36), Parent = facts })
			App.Line(LINE, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -32, 0, 1), Parent = row })
			Text(fact[1], 16, { TextColor3 = SOFT, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(0.5, -16, 1, 0), Parent = row })
			Text(fact[2], 16, { FontFace = SANS_BOLD, TextXAlignment = App.Right, Position = UDim2.fromScale(0.4, 0), Size = UDim2.new(0.6, -16, 1, 0), Parent = row })
		end
		App.Turn(page, detail)
	end
	local Browse: () -> ()
	back.Activated:Connect(function() Browse() end)



	local head = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, HEAD), Parent = browse })
	Text(NAME, 20, { RichText = true, FontFace = SERIF_BOLD, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -132, 1, 0), Parent = head })
	local tabs = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(0, HEAD), Size = UDim2.new(1, 0, 0, TABS), Parent = browse })
	App.Line(LINE, { Position = UDim2.new(0, 0, 1, -1), Parent = tabs })
	local under = { Position = UDim2.fromOffset(0, HEAD + TABS), Size = UDim2.new(1, 0, 1, -HEAD - TABS) }
	local scroll = New("ScrollingFrame", { Name = "List", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, ScrollingDirection = Enum.ScrollingDirection.Y,
		CanvasSize = UDim2.new(), Position = under.Position, Size = under.Size, Parent = browse })
	local city = New("Frame", { Name = "Map", BackgroundTransparency = 1, ClipsDescendants = true, Position = under.Position, Size = under.Size, Visible = false, Parent = browse })
	local note = Text("", 16, { Name = "Note", TextColor3 = SOFT, BackgroundTransparency = 0, BackgroundColor3 = PAGE, TextXAlignment = App.Centre, AnchorPoint = App.Middle, Position = UDim2.new(0.5, 0, 0.5, 45),
		Size = UDim2.fromOffset(190, 36), Visible = false, ZIndex = 3, Parent = browse })

	local homes: { Home } = {}
	local problem, onMap, placed = false, false, false
	local tier: string? = nil


	local shownHomes: { Home } = {}
	local rows: { { Item: any, Home: Home? } } = {}
	local function Fill()
		local high = ROW * TvSize.Inside(scroll)
		local fit = math.ceil(scroll.AbsoluteSize.Y / high) + 3
		for i = #rows + 1, fit do
			local row = { Item = Item({ Name = "Row", Size = UDim2.new(1, 0, 0, ROW), Visible = false, Parent = scroll }, 1), Home = nil }
			row.Item.Box.Activated:Connect(function() Open(row.Home) end)
			rows[i] = row
		end
		local first = math.max(scroll.CanvasPosition.Y // high, 1)
		for i = first, first + #rows - 1 do
			local row, home = rows[i % #rows + 1], shownHomes[i]
			if row.Home == home then continue end
			row.Home = home
			row.Item.Box.Visible = home ~= nil
			if not home then continue end
			row.Item.Box.Position = UDim2.fromOffset(0, (i - 1) * ROW)
			row.Item.Set(home)
		end
	end
	scroll:GetPropertyChangedSignal("CanvasPosition"):Connect(Fill)
	scroll:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fill)


	local function Rank(home: Home): number
		local need = LevelUnlocks.HomeLevel(home.Tier)
		return if home.Mine then 0 elseif home.Taken then 1000 elseif Level() < need then 1 + need else 1
	end

	local map: any, card: any = nil, nil
	local function Picked(home: Home?): number
		local at = GuiService.SelectedObject
		card.Box.Visible = home ~= nil
		card.Home = home
		if home then card.Set(home) end
		if at == map.Button or at == card.Box then GuiService.SelectedObject = if home then card.Box else map.Button end
		return if home then ROW else 0
	end

	local function Draw()
		shownHomes = {}
		for _, home in homes do
			if not tier or home.Tier == tier then table.insert(shownHomes, home) end
		end
		note.Visible, note.Text = #shownHomes == 0, if problem then "No signal. Try again" else "Nothing listed"
		if onMap then
			map.Set(shownHomes)
			return
		end
		local here = MapMarkers.Here()
		local rank, away = {}, {}
		for _, home in shownHomes do
			rank[home], away[home] = Rank(home), if here then (Spot(home) - Vector2.new(here.X, here.Z)).Magnitude else 0
		end
		table.sort(shownHomes, function(a, b)
			if rank[a] ~= rank[b] then return rank[a] < rank[b] end
			return away[a] < away[b]
		end)
		scroll.CanvasSize = UDim2.fromOffset(0, #shownHomes * ROW)
		for _, row in rows do
			row.Home, row.Item.Box.Visible = nil, false
		end
		Fill()
	end

	local marks: { () -> () } = {}
	local function Mark() for _, mark in marks do mark() end end


	local function Look(asMap: boolean)
		if asMap and not map then
			local HomesMap = require(script.Parent.Parent:WaitForChild("HomesMap"))
			if not map then
				map = HomesMap.new(App, city, COLOURS, function() return onMap and browse.Visible and App.Up("Homes") end, Picked)
				card = Item({ Name = "Card", AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, ROW), Visible = false, Parent = city }, 3)
				card.Box.Activated:Connect(function() Open(card.Home) end)
			end
		end
		onMap = asMap
		scroll.Visible, city.Visible = not asMap, asMap
		Mark()
		Draw()
		if not asMap then return end
		map.Start(not placed)
		placed = true
	end
	for i, name in { "List", "Map" } do
		local asMap = i == 2
		local key = App.Button({ Name = "As" .. name, BackgroundColor3 = PAGE, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12 - (2 - i) * 50, 0.5, 0), Size = UDim2.fromOffset(50, 44), Parent = head }, PAGE)
		local face = Text(name, 16, { TextXAlignment = App.Centre, BackgroundTransparency = 0, BorderSizePixel = 0, AnchorPoint = App.Middle, Position = UDim2.fromScale(0.5, 0.5), Size = UDim2.new(1, 0, 0, 30), Parent = key })
		table.insert(marks, function()
			local on = onMap == asMap
			face.BackgroundColor3, face.TextColor3, face.FontFace = if on then INK else PRESS, if on then PAGE else INK, if on then SANS_BOLD else SANS
		end)
		key.Activated:Connect(function()
			if onMap == asMap then return end
			Look(asMap)
			if asMap then App.Pick(city) end
		end)
	end

	local x = 0
	for i, wide in WIDE do
		local mine = TIERS[i - 1]
		local key = App.Button({ Name = mine or "All", BackgroundColor3 = PAGE, Position = UDim2.fromScale(x / 278, 0), Size = UDim2.new(wide / 278, 0, 1, -1), Parent = tabs }, PRESS)
		x += wide
		local inside = New("Frame", { BackgroundTransparency = 1, Size = UDim2.fromScale(1, 1), Parent = key }, { New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, SortOrder = Enum.SortOrder.LayoutOrder,
			HorizontalAlignment = Enum.HorizontalAlignment.Center, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 5) }) })

		local dot = mine and New("Frame", { Name = "Dot", LayoutOrder = 1, BackgroundColor3 = COLOURS[mine], BorderSizePixel = 0, Size = UDim2.fromOffset(9, 9), Parent = inside }, { App.Corner(5) })
		local label = Text(if mine then HousingPrices.TierNames[mine] else "All", 15, { LayoutOrder = 2, TextXAlignment = App.Centre, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = inside })
		local line = New("Frame", { BackgroundColor3 = BRICK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.new(0.5, 0, 1, 1), Size = UDim2.new(1, -16, 0, 3), Parent = key })
		table.insert(marks, function()
			local on = tier == mine
			line.Visible, label.FontFace, label.TextColor3 = on, if on then SANS_BOLD else SANS, if on then INK else SOFT
			if dot then dot.Visible = onMap end
		end)
		key.Activated:Connect(function()
			tier = mine
			Mark()
			scroll.CanvasPosition = Vector2.zero
			if map then map.Pick(nil) end
			Draw()
		end)
	end
	Mark()

	function Browse()
		App.Turn(page, browse)
		if onMap then map.Start(false) end
	end

	return {
		Show = function()
			App.Go("Homes")
			scroll.CanvasPosition, placed = Vector2.zero, false
			Browse()
			if map then map.Pick(nil) end
			if #homes > 0 then Look(onMap) end
			local list = HomeListings.Ask()
			problem = list == nil
			homes = list or homes
			Look(onMap)
		end,
		Back = function(): boolean
			if detail.Visible then
				Browse()
			elseif onMap and card.Box.Visible then
				map.Pick(nil)
			else
				return false
			end
			return true
		end,
	}
end
