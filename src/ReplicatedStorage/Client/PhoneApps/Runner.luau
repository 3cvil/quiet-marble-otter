



local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = ReplicatedStorage:WaitForChild("Client")
local Afford = require(Client:WaitForChild("Afford"))
local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local Foods = require(ReplicatedStorage:WaitForChild("Foods"))
local HudActions = require(ReplicatedStorage:WaitForChild("HudActions"))
local LazyCards = require(Client:WaitForChild("LazyCards"))
local MapMarkers = require(Client:WaitForChild("MapMarkers"))
local Outfits = require(ReplicatedStorage:WaitForChild("Outfits"))
local Parcels = require(Client:WaitForChild("Parcels"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local ToolPicture = require(Client:WaitForChild("ToolPicture"))
local Wearables = require(ReplicatedStorage:WaitForChild("Wearables"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Runner")
local player = game:GetService("Players").LocalPlayer

local RGB = Color3.fromRGB
local PAGE, WHITE, INK, SOFT, LINE = RGB(244, 246, 239), Color3.new(1, 1, 1), RGB(22, 26, 18), RGB(100, 106, 92), RGB(220, 224, 210)
local LIME, LIME_DOWN, PRESS, GREEN, RED, OFF = RGB(184, 224, 62), RGB(154, 192, 40), RGB(232, 236, 222), RGB(62, 112, 14), RGB(182, 40, 32), RGB(206, 210, 198)
local STAGE_OFF, BACK = RGB(74, 82, 62), RGB(222, 226, 214)
local TILE, FOOD_TILE, ART = 158, 84, 76
local SAID = 3
local TOP = 104
local MOST_LINES = 30

type Good = { Id: string, Name: string, Group: string, Price: number, Lock: string?, Left: number, Coming: number?, Shop: string?, From: string? }
type Shop = { Key: string, Name: string, Kind: string, Sells: string, Shut: string? }
type Line = { Shop: string, From: string, Id: string, Name: string, Price: number, Left: number, N: number }

return function(App: any)
	local New, Corner, Icon, Money = App.New, App.Corner, App.Icon, App.Money
	local PLAIN, BOLD = App.Font("Ubuntu"), App.Font("Ubuntu", Enum.FontWeight.Bold)
	local MARK = Font.new("rbxasset://fonts/families/Ubuntu.json", Enum.FontWeight.Bold, Enum.FontStyle.Italic)
	local Text = App.Writer(PLAIN, INK)

	local page = App.Screen("Runner", PAGE, LIME, PAGE)
	App.Splash("Runner", LIME, function(cover)
		Text("Ober", 46, { FontFace = MARK, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, -34), Size = UDim2.new(1, 0, 0, 60), Parent = cover })
	end)
	local browse, store, basket, track = App.View(page, "Browse"), App.View(page, "Store"), App.View(page, "Cart"), App.View(page, "Track")
	local Track: (string, any) -> ()

	local function Ask(...: any): (boolean, any, any)
		return pcall(remote.InvokeServer, remote, ...)
	end



	local cart: { Line } = {}
	local counted: { () -> () } = {}
	local quoted = 0
	local function InCart(shop: string, id: string): (Line?, number?)
		for i, line in cart do if line.Shop == shop and line.Id == id then return line, i end end
		return nil, nil
	end
	local function Count(): number
		local count = 0
		for _, line in cart do count += line.N end
		return count
	end
	local function Counted() for _, run in counted do run() end end

	local function Put(shop: string, from: string, good: Good): string?
		local line = InCart(shop, good.Id)
		if (if line then line.N else 0) >= good.Left then return "Max " .. good.Left end
		if not line and #cart >= MOST_LINES then return "Cart's full" end
		if line then
			line.N += 1
		else
			table.insert(cart, { Shop = shop, From = from, Id = good.Id, Name = good.Name, Price = good.Price, Left = good.Left, N = 1 })
			quoted += 1
		end
		Counted()
		return nil
	end
	local ShowCart: (any) -> ()

	local function CartButton(parent: any, from: any): any
		local button = App.Button({ Name = "CartButton", BackgroundColor3 = INK, Position = UDim2.new(1, -92, 0, 3), Size = UDim2.fromOffset(84, 44), Visible = false, Parent = parent }, STAGE_OFF, { Corner(22) })
		local words = Text("", 16, { FontFace = BOLD, TextColor3 = LIME, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = button })
		table.insert(counted, function()
			local count = Count()
			button.Visible, words.Text = count > 0, "Cart " .. count
		end)
		button.Activated:Connect(function() ShowCart(from) end)
		return button
	end



	local top = New("Frame", { BackgroundColor3 = LIME, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, TOP), Parent = browse })
	Text("Ober", 28, { FontFace = MARK, Position = UDim2.fromOffset(16, 4), Size = UDim2.fromOffset(84, 40), Parent = top })
	local due = Text("", 18, { Name = "Due", FontFace = BOLD, Position = UDim2.fromOffset(104, 12), Size = UDim2.fromOffset(110, 26), Parent = top })
	CartButton(top, browse)
	local well = New("Frame", { BackgroundColor3 = WHITE, BorderSizePixel = 0, Position = UDim2.fromOffset(12, 51), Size = UDim2.new(1, -24, 0, 44), Parent = top }, { Corner(8) })
	local box = New("TextBox", { Name = "Search", Text = "", PlaceholderText = "Shops or items", ClearTextOnFocus = false, FontFace = PLAIN, TextSize = 16, TextColor3 = INK, PlaceholderColor3 = SOFT,
		BackgroundTransparency = 1, TextXAlignment = App.Left, ClipsDescendants = true, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -60, 1, 0), Parent = well })
	local wipe = App.Button({ Name = "Clear", BackgroundColor3 = WHITE, Position = UDim2.new(1, -44, 0, 0), Size = UDim2.fromOffset(44, 44), Visible = false, Parent = well }, PRESS, { Corner(8) })
	Icon("X", 16, INK, { Parent = wipe })
	wipe.Activated:Connect(function() box.Text = "" end)
	local list = App.List({ Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP), Parent = browse })
	local found = App.List({ Position = UDim2.fromOffset(0, TOP), Size = UDim2.new(1, 0, 1, -TOP), Parent = browse })
	found.Name, found.Visible = "Found", false
	local cards = New("Frame", { Name = "Out", LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = list },
		{ New("UIListLayout", { Padding = UDim.new(0, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 10), PaddingBottom = UDim.new(0, 4) }) })
	local shops = New("Frame", { Name = "Shops", LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = list },
		{ New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })

	local ticking: { [any]: () -> () } = {}
	local function Items(parcel: Parcels.Parcel): string
		return if parcel.N == 1 then "1 item" else ("%d items"):format(parcel.N or 0)
	end

	local function Bars(parent: any, y: number): (Parcels.Parcel) -> ()
		local bars = {}
		for n = 1, 4 do
			local bar = New("Frame", { BackgroundColor3 = STAGE_OFF, BorderSizePixel = 0, Position = UDim2.new((n - 1) / 4, 14 - (n - 1) * 5.5, 0, y), Size = UDim2.new(1 / 4, -11.5, 0, 6), Parent = parent }, { Corner(3) })
			bars[n] = New("Frame", { BackgroundColor3 = LIME, BorderSizePixel = 0, Size = UDim2.fromScale(0, 1), Parent = bar }, { Corner(3) })
		end
		return function(parcel)
			local at = Parcels.Stage(parcel)
			for n, bar in bars do bar.Size = UDim2.fromScale(if n < at then 1 elseif n == at then Parcels.Share(parcel) else 0, 1) end
		end
	end
	local homeless, kept, opened = false, 0, false
	local function Out()
		App.Clear(cards)
		table.clear(ticking)
		if homeless then
			local card = New("Frame", { BackgroundColor3 = INK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 64), Parent = cards }, { Corner(8) })
			Text("No home", 18, { FontFace = BOLD, TextColor3 = WHITE, Position = UDim2.fromOffset(14, if kept > 0 then 10 else 20), Size = UDim2.new(1, -120, 0, 24), Parent = card })
			if kept > 0 then Text(kept .. " waiting", 14, { TextColor3 = LIME, Position = UDim2.fromOffset(14, 34), Size = UDim2.new(1, -120, 0, 20), Parent = card }) end
			local go = App.Button({ Name = "Homes", BackgroundColor3 = LIME, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -10, 0.5, 0), Size = UDim2.fromOffset(88, 44), Parent = card }, LIME_DOWN, { Corner(6) })
			go:SetAttribute("PadFirst", true)
			Text("Homes", 16, { FontFace = BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = go })
			go.Activated:Connect(function() HudActions.Run("Homes") end)
		end
		for i, parcel in Parcels.List() do
			if parcel.Key == "Grow" then continue end
			local card = App.Button({ Name = parcel.Key, LayoutOrder = i, BackgroundColor3 = INK, Size = UDim2.new(1, 0, 0, 76), Parent = cards }, STAGE_OFF, { Corner(8) })
			card.Activated:Connect(function() Track(parcel.Key, browse) end)
			Text(parcel.Name, 15, { FontFace = BOLD, TextColor3 = WHITE, Position = UDim2.fromOffset(14, 9), Size = UDim2.new(1, -84, 0, 20), Parent = card })
			local clock = Text("", 20, { FontFace = BOLD, TextColor3 = LIME, TextXAlignment = App.Right, Position = UDim2.new(1, -70, 0, 7), Size = UDim2.fromOffset(56, 24), Parent = card })
			local stage = Text("", 14, { TextColor3 = LIME, Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -76, 0, 18), Parent = card })
			Text("Track", 14, { FontFace = BOLD, TextColor3 = WHITE, TextXAlignment = App.Right, Position = UDim2.new(1, -62, 0, 32), Size = UDim2.fromOffset(48, 18), Parent = card })
			local fill = Bars(card, 58)
			ticking[card] = function()
				local at = Parcels.Stage(parcel)
				stage.Text, clock.Text = Parcels.Stages[at] .. ", " .. Items(parcel), if parcel.At then "" else Parcels.Clock(Parcels.Left(parcel))
				fill(parcel)
			end
			ticking[card]()
		end
		cards.Visible = homeless or #cards:GetChildren() > 2
	end

	local Open: (Shop) -> ()
	local function Shelf(all: { Shop }, parent: any)
		App.Clear(parent)
		for i, shop in all do
			local row = App.Button({ Name = shop.Key, LayoutOrder = i, BackgroundColor3 = PAGE, Size = UDim2.new(1, 0, 0, 56), Parent = parent }, PRESS)
			if i == 1 and not homeless then row:SetAttribute("PadFirst", true) end
			local same = shop.Name == shop.Sells
			Text(shop.Name, 16, { FontFace = BOLD, Position = UDim2.fromOffset(16, if same then 17 else 8), Size = UDim2.new(1, -100, 0, 22), Parent = row })
			if not same then Text(shop.Sells, 14, { TextColor3 = SOFT, Position = UDim2.fromOffset(16, 29), Size = UDim2.new(1, -130, 0, 18), Parent = row }) end
			if shop.Shut then Text(shop.Shut, 14, { TextColor3 = RED, TextXAlignment = App.Right, Position = UDim2.new(1, -116, 0, 18), Size = UDim2.fromOffset(100, 20), Parent = row }) end
			App.Line(LINE, { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), Parent = row })
			row.Activated:Connect(function() Open(shop) end)
		end
	end
	local function Browse()
		local ok, info = Ask("Shops")
		if ok and type(info) == "table" then
			homeless, kept = not info.Home, info.Kept
			due.Text = if info.Time then Parcels.Clock(info.Time) .. " away" else ""
			Shelf(info.Shops, shops)
		end
		Out()
		if browse.Visible then App.Pick(browse) end
	end


	local seen: { [string]: () -> () } = {}
	local function Results(got: any)
		Shelf(got.Shops, found)
		table.clear(seen)
		for i, good: Good in got.Goods do
			local shop, from = good.Shop :: string, good.From :: string
			local row = New("Frame", { Name = "Item" .. i, LayoutOrder = 100 + i, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 72), Parent = found })
			Text(good.Name, 15, { FontFace = BOLD, TextWrapped = true, Position = UDim2.fromOffset(16, 6), Size = UDim2.new(1, -90, 0, 36), Parent = row })
			local under = Text("", 14, { TextColor3 = SOFT, Position = UDim2.fromOffset(16, 44), Size = UDim2.new(1, -90, 0, 20), Parent = row })
			local add, paint = App.Button({ Name = "Add", BackgroundColor3 = LIME, Position = UDim2.new(1, -62, 0, 13), Size = UDim2.fromOffset(46, 46), Parent = row }, LIME_DOWN, { Corner(8) })
			local plus = Text("+", 22, { FontFace = BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = add })
			App.Line(LINE, { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), Parent = row })
			if good.Lock then paint(OFF, OFF) end
			local function Now(no: string?)
				local line = InCart(shop, good.Id)
				plus.Text = if line then tostring(line.N) else "+"
				under.Text = no or good.Lock or ("%s, %s"):format(Money(good.Price), from)
				under.TextColor3 = if no then RED else SOFT
			end
			seen[row.Name] = Now
			Now()
			add.Activated:Connect(function() if not good.Lock then Now(Put(shop, from, good)) end end)
		end
		if #got.Shops + #got.Goods == 0 then Text("Nothing found", 16, { TextColor3 = SOFT, Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, 0, 0, 60), TextXAlignment = App.Centre, Parent = found }) end
	end
	table.insert(counted, function() for _, run in seen do run() end end)
	local asked = 0
	box:GetPropertyChangedSignal("Text"):Connect(function()
		if #box.Text > 30 then box.Text = string.sub(box.Text, 1, utf8.offset(box.Text, -1, 31) - 1) return end
		local words = box.Text:match("^%s*(.-)%s*$") :: string
		wipe.Visible = box.Text ~= ""
		list.Visible, found.Visible = words == "", words ~= ""
		asked += 1
		if words == "" then return end
		local mine = asked
		task.wait(0.25)
		if asked ~= mine then return end
		local ok, got = Ask("Find", words)
		if asked ~= mine or not ok or type(got) ~= "table" then return end
		found.CanvasPosition = Vector2.zero
		Results(got)
	end)



	local FOOT = 94
	local head = New("Frame", { BackgroundColor3 = LIME, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), Parent = store })
	local back = App.Button({ Name = "Back", BackgroundColor3 = LIME, Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(44, 44), Parent = head }, LIME_DOWN, { Corner(22) })
	Icon("Arrow", 21, INK, { Parent = back })
	local title = Text("", 17, { FontFace = BOLD, TextWrapped = true, Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -62, 0, 40), Parent = head })
	CartButton(head, store)
	table.insert(counted, function() title.Size = UDim2.new(1, if #cart > 0 then -150 else -62, 0, 40) end)
	local chips = New("ScrollingFrame", { Name = "Groups", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 0, 52),
		CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.X, ScrollingDirection = Enum.ScrollingDirection.X, Parent = store },
		{ New("UIListLayout", { FillDirection = Enum.FillDirection.Horizontal, VerticalAlignment = Enum.VerticalAlignment.Center, Padding = UDim.new(0, 6), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12) }) })
	local grid = New("ScrollingFrame", { Name = "Goods", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0, CanvasSize = UDim2.new(), AutomaticCanvasSize = Enum.AutomaticSize.Y,
		ScrollingDirection = Enum.ScrollingDirection.Y, Parent = store },
		{ New("UIGridLayout", { CellPadding = UDim2.fromOffset(8, 8), SortOrder = Enum.SortOrder.LayoutOrder }),
			New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingTop = UDim.new(0, 8), PaddingBottom = UDim.new(0, 12) }) })
	local lazy = LazyCards.new(grid)
	local foot = New("Frame", { Name = "Pick", BackgroundColor3 = WHITE, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, FOOT), Visible = false, Parent = store })
	App.Line(LINE, { Parent = foot })
	local picked = Text("", 15, { FontFace = BOLD, TextWrapped = true, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -134, 0, 36), Parent = foot })
	local says = Text("", 14, { TextColor3 = SOFT, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(14, 47), Size = UDim2.new(1, -134, 0, 38), Parent = foot })
	local order, Paint = App.Button({ Name = "Add", BackgroundColor3 = LIME, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(100, 54), Parent = foot }, LIME_DOWN, { Corner(8) })
	order:SetAttribute("PadFirst", true)
	local orderText = Text("Add", 17, { FontFace = BOLD, TextXAlignment = App.Centre, Position = UDim2.fromOffset(0, 7), Size = UDim2.new(1, 0, 0, 21), Parent = order })
	local orderPrice = Text("", 15, { TextXAlignment = App.Centre, Position = UDim2.fromOffset(0, 28), Size = UDim2.new(1, 0, 0, 19), Parent = order })

	local at: Shop? = nil
	local goods: { Good } = {}
	local group, chosen, saidUntil = "", nil :: string?, 0
	local tiles: { [string]: (Good) -> () } = {}

	local function Chosen(): Good?
		for _, good in goods do if good.Id == chosen then return good end end
		return nil
	end

	local function Say()
		local good = Chosen()
		if os.clock() < saidUntil or not good or not at then return end
		local line = InCart(at.Key, good.Id)
		says.Text = if line then line.N .. " in cart" else good.Lock or at.Shut or if homeless then "No home" else ""
		says.TextColor3, says.FontFace = if line then GREEN else SOFT, if line then BOLD else PLAIN
	end
	local function Foot()
		local good = Chosen()
		foot.Visible = good ~= nil
		grid.Size = UDim2.new(1, 0, 1, -(grid.Position.Y.Offset + if good then FOOT else 0))
		if not good or not at then return end
		picked.Text, orderPrice.Text = good.Name, Money(good.Price)
		local ready = not good.Lock and not at.Shut and not homeless and Afford.Can(good.Price, true)
		if ready then Paint(LIME, LIME_DOWN) else Paint(OFF, OFF) end
		orderText.TextColor3, orderPrice.TextColor3 = if ready then INK else SOFT, if ready then INK else SOFT
		Say()
	end

	local function Picture(good: Good, art: any)
		local kind = at and at.Kind
		local whole = { Position = UDim2.fromOffset(6, 3), Size = UDim2.fromOffset(111, ART - 6), Parent = art }
		if kind == "Clothes" then
			local item: any = Outfits.Get(tonumber(good.Id))
			if not item then return end
			if item.Wearable then
				local model = Wearables.Preview(item)
				local frame, size = model:GetBoundingBox()
				local view = New("ViewportFrame", { BackgroundTransparency = 1, Ambient = RGB(140, 140, 145), LightDirection = Vector3.new(-1, -1.5, -0.8), Position = whole.Position, Size = whole.Size, Parent = art })
				model.Parent = view
				local camera = New("Camera", { FieldOfView = 30, Parent = view })
				camera.CFrame = CFrame.lookAt(frame.Position + Vector3.new(-0.9, 0.7, -1).Unit * size.Magnitude / (2 * math.tan(math.rad(15))) * 1.05, frame.Position)
				view.CurrentCamera = camera
			else
				New("ImageLabel", { BackgroundTransparency = 1, Image = item.Face or ("rbxthumb://type=Asset&id=%d&w=150&h=150"):format(item.Id), ScaleType = Enum.ScaleType.Fit, Position = whole.Position, Size = whole.Size, Parent = art })
			end
			return
		end
		local product, item = ShopCatalog.AmmoProduct(good.Id), ShopCatalog.Get(good.Id)
		local tool: Instance? = if kind == "Supplies" then ReplicatedStorage.Tools.LaunderingLoot:FindFirstChild(good.Name)
			elseif product then AmmoTypes.Box(product.Kind) elseif item then item.Tool else nil
		if tool then ToolPicture.New(tool, whole) end
	end

	local function Choose(good: Good)
		chosen, saidUntil = good.Id, 0
		for _, other in goods do if tiles[other.Id] then tiles[other.Id](other) end end
		Foot()
		local from = GuiService.SelectedObject
		if from and from:IsDescendantOf(grid) then GuiService.SelectedObject = order end
	end

	local function Tiles()
		lazy.Clear()
		table.clear(tiles)
		App.Clear(grid)
		grid.CanvasPosition = Vector2.zero
		local food = at ~= nil and at.Kind == "Food"
		grid.UIGridLayout.CellSize = UDim2.fromOffset(123, if food then FOOD_TILE else TILE)
		local first = true
		for i, good in goods do
			if good.Group ~= group then continue end
			local tile = App.Button({ Name = good.Id, LayoutOrder = i, BackgroundColor3 = WHITE, Parent = grid }, PRESS, { Corner(8) })
			tile:SetAttribute("PadFirst", first or nil)
			first = false
			local ring = New("UIStroke", { Color = INK, Thickness = 2, ApplyStrokeMode = Enum.ApplyStrokeMode.Border, Enabled = false, Parent = tile })
			local down = 0
			if not food then
				local art = New("Frame", { BackgroundColor3 = BACK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, ART), Parent = tile }, { Corner(8) })
				lazy.Add(tile, function() Picture(good, art) end)
				down = ART - 4
			end
			Text(good.Name, 14, { FontFace = BOLD, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(9, down + 8), Size = UDim2.new(1, -14, 0, if food then 18 else 48), Parent = tile })
			local about = food and Foods.Get(good.Id)
			if food then
				local art = New("Frame", { Name = "Art", BackgroundTransparency = 1, AnchorPoint = Vector2.new(1, 1), Position = UDim2.new(1, -4, 1, -4), Size = UDim2.fromOffset(54, 52), Parent = tile })
				local thing = ReplicatedStorage.Tools.Food:FindFirstChild(good.Id)
				if thing then lazy.Add(tile, function() ToolPicture.New(thing, { Size = UDim2.fromScale(1, 1), Parent = art }) end) end
			end
			if about and about.Health > 0 then Text("Healthy", 14, { TextColor3 = GREEN, Position = UDim2.fromOffset(9, 28), Size = UDim2.new(1, -14, 0, 18), Parent = tile }) end
			local price = Text("", 15, { FontFace = BOLD, Position = UDim2.new(0, 9, 1, -25), Size = UDim2.new(1, -14, 0, 20), Parent = tile })
			local coming = Text("", 14, { TextColor3 = GREEN, TextXAlignment = App.Right, Position = UDim2.new(0, 9, 1, -25), Size = UDim2.new(1, -16, 0, 20), Parent = tile })
			tiles[good.Id] = function(now: Good)
				price.Text, price.TextColor3 = now.Lock or Money(now.Price), if now.Lock then SOFT else GREEN
				coming.Text = if now.Coming and now.Lock ~= "Ordered" then "+" .. now.Coming else ""
				ring.Enabled = chosen == now.Id
			end
			tiles[good.Id](good)
			tile.Activated:Connect(function() Choose(good) end)
		end
	end
	local function Groups()
		App.Clear(chips)
		local seen, names = {}, {}
		for _, good in goods do
			if not seen[good.Group] then
				seen[good.Group] = true
				table.insert(names, good.Group)
			end
		end
		if not seen[group] then group = names[1] or "" end
		chips.Visible, chips.CanvasPosition = #names > 1, Vector2.zero
		grid.Position = UDim2.fromOffset(0, if #names > 1 then 102 else 50)
		local paint: { [string]: () -> () } = {}
		for i, name in names do
			local chip, colour = App.Button({ Name = name, LayoutOrder = i, BackgroundColor3 = BACK, Size = UDim2.fromOffset(0, 44), AutomaticSize = Enum.AutomaticSize.X, Parent = chips }, OFF, { Corner(22),
				New("UIPadding", { PaddingLeft = UDim.new(0, 14), PaddingRight = UDim.new(0, 14) }) })
			local label = Text(name, 15, { FontFace = BOLD, AutomaticSize = Enum.AutomaticSize.X, Size = UDim2.fromScale(0, 1), Parent = chip })
			paint[name] = function()
				if group == name then colour(INK, INK) else colour(BACK, OFF) end
				label.TextColor3 = if group == name then LIME else INK
			end
			paint[name]()
			chip.Activated:Connect(function()
				group, chosen = name, nil
				for _, run in paint do run() end
				Tiles()
				Foot()
			end)
		end
	end


	local function Again()
		local shop = at
		if not shop then return end
		local ok, new = Ask("Goods", shop.Key)
		if not ok or type(new) ~= "table" or at ~= shop then return end
		goods = new
		for _, good in goods do if tiles[good.Id] then tiles[good.Id](good) end end
		Foot()
	end
	function Open(shop: Shop)
		at, goods, chosen, group = shop, {}, nil, ""
		title.Text = shop.Name
		Groups()
		Tiles()
		Foot()
		App.Turn(page, store)
		local ok, new = Ask("Goods", shop.Key)
		if not ok or type(new) ~= "table" or at ~= shop then return end
		goods = new
		Groups()
		Tiles()
		Foot()
		App.Pick(grid)
	end

	order.Activated:Connect(function()
		local good, shop = Chosen(), at
		if not good or not shop then return end
		local no = good.Lock or shop.Shut or (if homeless then "No home" else Put(shop.Key, shop.Name, good))
		if no then
			says.Text, says.TextColor3, says.FontFace, saidUntil = no, RED, PLAIN, os.clock() + SAID
		else
			saidUntil = 0
			Say()
		end
	end)



	local PAY, PAY_WHY = 74, 112
	local over = New("Frame", { BackgroundColor3 = LIME, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), Parent = basket })
	local out = App.Button({ Name = "Back", BackgroundColor3 = LIME, Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(44, 44), Parent = over }, LIME_DOWN, { Corner(22) })
	Icon("Arrow", 21, INK, { Parent = out })
	Text("Cart", 17, { FontFace = BOLD, Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -62, 0, 40), Parent = over })
	local lines = App.List({ Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50 - PAY), Parent = basket })
	lines.Name = "Lines"
	local till = New("Frame", { Name = "Till", BackgroundColor3 = INK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, PAY), Parent = basket })
	local fee = Text("", 14, { TextColor3 = OFF, Position = UDim2.fromOffset(14, 10), Size = UDim2.new(1, -140, 0, 18), Parent = till })
	local total = Text("", 24, { FontFace = BOLD, TextColor3 = WHITE, Position = UDim2.fromOffset(14, 30), Size = UDim2.new(1, -140, 0, 32), Parent = till })
	local pay, PaintPay = App.Button({ Name = "Pay", BackgroundColor3 = LIME, Position = UDim2.new(1, -122, 0, 12), Size = UDim2.fromOffset(110, 50), Parent = till }, LIME_DOWN, { Corner(8) })
	pay:SetAttribute("PadFirst", true)
	local payText = Text("Check out", 16, { FontFace = BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = pay })
	local no = Text("", 14, { TextColor3 = LIME, TextWrapped = true, Position = UDim2.fromOffset(14, 68), Size = UDim2.new(1, -28, 0, 36), Parent = till })
	no:GetPropertyChangedSignal("Text"):Connect(function()
		local high = if no.Text == "" then PAY else PAY_WHY
		till.Size, lines.Size = UDim2.new(1, 0, 0, high), UDim2.new(1, 0, 1, -50 - high)
	end)

	local cartFrom: any = browse
	local function Sent(): { { any } }
		local list = {}
		for _, line in cart do table.insert(list, { line.Shop, line.Id, line.N }) end
		return list
	end
	local drone = nil :: number?
	local Lines: () -> ()

	local function Quote()
		quoted += 1
		local mine = quoted
		local ok, quote = Ask("Quote", Sent())
		if mine ~= quoted or #cart == 0 then return end
		if not ok or type(quote) ~= "table" then
			no.Text = "No signal"
			return
		end
		local changed = drone ~= quote.Fee
		drone = quote.Fee
		for i, line in cart do
			local price = quote.Prices[i]
			if price and price ~= line.Price then line.Price, changed = price, true end
		end
		if changed then Lines() end
		fee.Text, total.Text = "Bank fee " .. Money(quote.Bank), Money(quote.Total)
		local can = not quote.Why and (player:GetAttribute("BankBalance") or 0) >= quote.Total
		no.Text = quote.Why or if can then "" else "Not enough money in the bank"
		if can then PaintPay(LIME, LIME_DOWN) else PaintPay(OFF, OFF) end
		payText.TextColor3 = if can then INK else SOFT
	end
	local function Leaves()
		App.Turn(page, cartFrom)
		if cartFrom == browse then task.spawn(Browse) else Foot() end
	end
	function Lines()
		App.Clear(lines)
		local shops, order = {}, 0
		for _, line in cart do if not table.find(shops, line.Shop) then table.insert(shops, line.Shop) end end
		for _, shop in shops do
			order += 1
			local name = New("Frame", { Name = "Drone" .. shop, LayoutOrder = order, BackgroundColor3 = BACK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 34), Parent = lines })
			local from = Text("", 14, { FontFace = BOLD, Position = UDim2.fromOffset(14, 0), Size = UDim2.new(1, -110, 1, 0), Parent = name })
			Text(if drone then "Drone " .. Money(drone) else "Drone", 14, { TextColor3 = SOFT, TextXAlignment = App.Right, Position = UDim2.new(1, -104, 0, 0), Size = UDim2.fromOffset(90, 34), Parent = name })
			for _, line in cart do
				if line.Shop ~= shop then continue end
				from.Text = line.From
				order += 1
				local row = New("Frame", { Name = line.Id, LayoutOrder = order, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 76), Parent = lines })
				Text(line.Name, 15, { FontFace = BOLD, TextWrapped = true, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -140, 0, 36), Parent = row })
				local cost = Text("", 15, { TextColor3 = GREEN, FontFace = BOLD, Position = UDim2.fromOffset(14, 48), Size = UDim2.new(1, -140, 0, 20), Parent = row })
				local less = App.Button({ Name = "Less", BackgroundColor3 = BACK, Position = UDim2.new(1, -126, 0, 16), Size = UDim2.fromOffset(44, 44), Parent = row }, OFF, { Corner(8) })
				Text("-", 22, { FontFace = BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = less })
				local count = Text("", 16, { FontFace = BOLD, TextXAlignment = App.Centre, Position = UDim2.new(1, -82, 0, 16), Size = UDim2.fromOffset(28, 44), Parent = row })
				local more, paint = App.Button({ Name = "More", BackgroundColor3 = BACK, Position = UDim2.new(1, -54, 0, 16), Size = UDim2.fromOffset(44, 44), Parent = row }, OFF, { Corner(8) })
				local plus = Text("+", 22, { FontFace = BOLD, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = more })
				App.Line(LINE, { Position = UDim2.new(0, 14, 1, -1), Size = UDim2.new(1, -28, 0, 1), Parent = row })
				local function Now()
					cost.Text, count.Text = Money(line.Price * line.N), tostring(line.N)
					local full = line.N >= line.Left
					paint(if full then PAGE else BACK, if full then PAGE else OFF)
					plus.TextColor3 = if full then OFF else INK
				end
				Now()
				more.Activated:Connect(function()
					if line.N >= line.Left then return end
					line.N += 1
					Now() Counted() Quote()
				end)
				less.Activated:Connect(function()
					line.N -= 1
					if line.N < 1 then
						table.remove(cart, table.find(cart, line))
						Counted()
						if #cart == 0 then Leaves() return end
						Lines()
						App.Pick(basket)
					else
						Now() Counted()
					end
					Quote()
				end)
			end
		end
	end
	function ShowCart(from: any)
		cartFrom = from
		fee.Text, total.Text, no.Text = "", "", ""
		lines.CanvasPosition = Vector2.zero
		Lines()
		App.Turn(page, basket)
		Quote()
	end
	out.Activated:Connect(Leaves)
	local busy = false
	pay.Activated:Connect(function()
		if busy or #cart == 0 then return end
		busy = true
		local ok, done, message = Ask("Checkout", Sent())
		busy = false
		if ok and done == true then
			table.clear(cart)
			Counted()
			box.Text = ""
			list.CanvasPosition = Vector2.zero
			cartFrom = browse
			if basket.Visible then Leaves() end
		else
			no.Text = if ok and type(message) == "string" then message else "No signal"
		end
	end)



	local PANEL = 104
	local above = New("Frame", { BackgroundColor3 = LIME, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, 50), Parent = track })
	local leave = App.Button({ Name = "Back", BackgroundColor3 = LIME, Position = UDim2.fromOffset(4, 3), Size = UDim2.fromOffset(44, 44), Parent = above }, LIME_DOWN, { Corner(22) })
	leave:SetAttribute("PadFirst", true)
	Icon("Arrow", 21, INK, { Parent = leave })
	local whose = Text("", 17, { FontFace = BOLD, Position = UDim2.fromOffset(52, 5), Size = UDim2.new(1, -62, 0, 40), Parent = above })
	local holder = New("Frame", { Name = "Map", BackgroundColor3 = BACK, BorderSizePixel = 0, ClipsDescendants = true, Position = UDim2.fromOffset(0, 50), Size = UDim2.new(1, 0, 1, -50 - PANEL), Parent = track })
	local panel = New("Frame", { Name = "Panel", BackgroundColor3 = INK, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, PANEL), Parent = track })
	local stage = Text("", 19, { FontFace = BOLD, TextColor3 = WHITE, Position = UDim2.fromOffset(14, 12), Size = UDim2.new(1, -104, 0, 26), Parent = panel })
	local away = Text("", 14, { TextColor3 = OFF, Position = UDim2.fromOffset(14, 42), Size = UDim2.new(1, -28, 0, 20), Parent = panel })
	local left = Text("", 30, { FontFace = BOLD, TextColor3 = LIME, TextXAlignment = App.Right, Position = UDim2.new(1, -94, 0, 8), Size = UDim2.fromOffset(80, 36), Parent = panel })
	local fillPanel = Bars(panel, 78)

	local map: any = nil
	local followed, backTo = nil :: string?, browse
	local function Follow(dt: number?): boolean
		local parcel = followed and Parcels.Find(followed)
		if not parcel then return false end
		local step = Parcels.Stage(parcel)
		whose.Text, stage.Text = parcel.Name, Parcels.Stages[step]
		left.Text = if parcel.At then "" else Parcels.Clock(Parcels.Left(parcel))
		local studs = math.sqrt((parcel.D[1] - parcel.F[1]) ^ 2 + (parcel.D[2] - parcel.F[2]) ^ 2) * (1 - Parcels.Gone(parcel))
		away.Text = Items(parcel) .. (if step <= 2 then (", %d m away"):format(math.round(studs * MapMarkers.METRE)) else "")
		fillPanel(parcel)
		map.Step(parcel, dt)
		return true
	end
	local function Leave()
		followed = nil
		App.Turn(page, backTo)
		if backTo == browse then task.spawn(Browse) end
	end
	local following = false
	function Track(key: string, from: any)
		map = map or require(Client:WaitForChild("TrackMap")).new(App, holder)
		followed, backTo = key, from
		App.Turn(page, track)
		if following then return end
		following = true
		local dt: number? = nil
		while track.Visible and App.Up("Runner") do
			if not Follow(dt) then Leave() break end
			dt = task.wait()
		end
		following = false
	end
	leave.Activated:Connect(Leave)

	local function Back(): boolean
		if track.Visible then
			Leave()
			return true
		end
		if basket.Visible then
			Leaves()
			return true
		end
		if browse.Visible and box.Text ~= "" then
			box.Text = ""
			return true
		end
		if not store.Visible then return false end
		at, chosen = nil, nil
		App.Turn(page, browse)
		task.spawn(Browse)
		return true
	end
	back.Activated:Connect(Back)



	Parcels.Changed(function()
		if not App.Up("Runner") then return end
		Out()
		if store.Visible then Again() end
	end)

	player:GetAttributeChangedSignal("Homes"):Connect(function()
		if not opened then return end
		Browse()
		Foot()
	end)
	player:GetAttributeChangedSignal("BankBalance"):Connect(function()
		if not App.Up("Runner") then return end
		if basket.Visible and #cart > 0 then Quote() else Foot() end
	end)

	local running = false
	local function Tick()
		if running then return end
		running = true
		while App.Up("Runner") do
			for _, run in ticking do run() end
			Say()
			task.wait(0.25)
		end
		running = false
	end

	return {
		Show = function()
			App.Go("Runner")
			opened = true
			at, chosen, box.Text = nil, nil, ""
			list.CanvasPosition = Vector2.zero
			App.Turn(page, browse)
			task.spawn(Tick)
			Browse()
		end,
		Back = Back,
	}
end
