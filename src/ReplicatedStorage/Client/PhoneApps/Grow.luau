

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local Parcels = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Parcels"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("GrowShop")

local RGB = Color3.fromRGB
local PAPER, SHEET, SHEET_DOWN, EDGE = RGB(205, 180, 142), RGB(243, 236, 220), RGB(224, 212, 186), RGB(176, 148, 108)
local INK, SOFT, LEAF, RED = RGB(50, 38, 24), RGB(98, 78, 54), RGB(46, 98, 46), RGB(158, 36, 28)
local TILE = 154
local SAID = 3

return function(App: any)
	local New, Corner, Icon, Money = App.New, App.Corner, App.Icon, App.Money
	local HAND, SERIF = App.Font("PatrickHand"), App.Font("Merriweather", Enum.FontWeight.Bold)
	local Text = App.Writer(HAND, INK)

	local page = App.Screen("Grow", PAPER, PAPER)
	App.Splash("Grow", LEAF, function(cover)
		Icon("Leaf", 62, SHEET, { Position = UDim2.new(0.5, 0, 0.5, -30), Parent = cover })
		Text("The Potting Shed", 25, { FontFace = SERIF, TextColor3 = SHEET, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, 8), Size = UDim2.new(1, 0, 0, 38), Parent = cover })
	end)


	local GREEN, STEEL = RGB(92, 146, 62), RGB(134, 142, 150)
	local DRAWN: { [string]: { { any } } } = {
		Seeds = { { RGB(236, 214, 150), 14, 4, 32, 52, 2 }, { LEAF, 14, 4, 32, 12, 0 }, { GREEN, 20, 26, 11, 16, 6 }, { GREEN, 30, 22, 11, 20, 6 }, { RGB(204, 180, 116), 14, 50, 32, 3, 0 } },
		Fertiliser = { { RGB(176, 150, 104), 9, 8, 42, 48, 6 }, { RGB(144, 118, 76), 9, 13, 42, 3, 0 }, { SHEET, 16, 24, 28, 22, 2 }, { LEAF, 22, 30, 16, 4, 0 }, { LEAF, 25, 37, 10, 4, 0 } },
		Light = { { STEEL, 18, 0, 2, 16, 0 }, { STEEL, 40, 0, 2, 16, 0 }, { RGB(70, 74, 82), 3, 15, 54, 10, 3 }, { RGB(236, 160, 232), 7, 25, 46, 5, 2 }, { RGB(214, 178, 206), 12, 30, 36, 24, 0 } },
		Sprinkler = { { RGB(70, 92, 120), 27, 24, 6, 30, 0 }, { RGB(70, 92, 120), 16, 52, 28, 5, 2 }, { RGB(50, 66, 90), 19, 18, 22, 8, 4 }, { RGB(74, 150, 200), 8, 12, 5, 7, 3 }, { RGB(74, 150, 200), 17, 5, 5, 7, 3 },
			{ RGB(74, 150, 200), 38, 5, 5, 7, 3 }, { RGB(74, 150, 200), 47, 12, 5, 7, 3 } },
	}

	local BAR = 74
	local scroll = App.List({ Parent = page })
	local bar = New("Frame", { Name = "Cart", BackgroundColor3 = LEAF, BorderSizePixel = 0, AnchorPoint = Vector2.new(0, 1), Position = UDim2.fromScale(0, 1), Size = UDim2.new(1, 0, 0, BAR), Visible = false, Parent = page })
	local extra = Text("", 16, { TextColor3 = SHEET, Position = UDim2.fromOffset(14, 8), Size = UDim2.new(1, -172, 0, 20), Parent = bar })
	local total = Text("", 24, { TextColor3 = SHEET, Position = UDim2.fromOffset(14, 32), Size = UDim2.new(1, -172, 0, 30), Parent = bar })
	local empty = App.Button({ Name = "Empty", BackgroundColor3 = LEAF, Position = UDim2.new(1, -158, 0, 15), Size = UDim2.fromOffset(44, 44), Parent = bar }, RGB(70, 124, 70), { Corner(2) })
	Icon("X", 16, SHEET, { Parent = empty })
	local pay = App.Button({ Name = "Pay", BackgroundColor3 = SHEET, Position = UDim2.new(1, -110, 0, 13), Size = UDim2.fromOffset(98, 48), Parent = bar }, SHEET_DOWN, { Corner(2) })
	Text("Check out", 19, { TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = pay })
	local head = New("Frame", { LayoutOrder = 1, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 80), Parent = scroll })
	Icon("Leaf", 26, LEAF, { Position = UDim2.fromOffset(28, 21), Parent = head })
	Text("The Potting Shed", 20, { FontFace = SERIF, TextColor3 = LEAF, Position = UDim2.fromOffset(48, 4), Size = UDim2.new(1, -60, 0, 32), Parent = head })
	local status = Text("", 17, { TextWrapped = true, Position = UDim2.fromOffset(16, 38), Size = UDim2.new(1, -32, 0, 38), Parent = head })
	local shelf = New("Frame", { LayoutOrder = 2, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll }, {
		New("UIGridLayout", { CellSize = UDim2.new(0.5, -5, 0, TILE), CellPadding = UDim2.fromOffset(10, 10), SortOrder = Enum.SortOrder.LayoutOrder }),
		New("UIPadding", { PaddingLeft = UDim.new(0, 12), PaddingRight = UDim.new(0, 12), PaddingBottom = UDim.new(0, 12) }) })


	local home, usual, saidUntil, costs = true, 60, 0, ""


	local function BarSays(note: string?)
		extra.Text, extra.TextWrapped, total.Visible = note or costs, note ~= nil, note == nil
		extra.Size = UDim2.new(1, -172, 0, if note then 58 else 20)
	end
	local function Tell()
		if os.clock() < saidUntil then return end
		BarSays()
		local parcel = Parcels.Find("Grow")
		local stage = if parcel then Parcels.Stage(parcel) else 0
		status.TextColor3 = if parcel then LEAF else INK
		status.Text = if parcel then (if parcel.At then "At your door" else ("%s, %s"):format(Parcels.Stages[stage], Parcels.Clock(Parcels.Left(parcel))))
			elseif home then "Delivery " .. Parcels.Clock(usual) else "Needs a home"
	end
	local ticking = false
	local function Tick()
		if ticking then return end
		ticking = true
		while App.Up("Grow") do
			Tell()
			task.wait(0.25)
		end
		ticking = false
	end

	local cart: { [string]: number } = {}
	local info: any = nil
	local Shelf: () -> ()

	local function Bar()
		local sum = 0
		for _, item in info.Items do sum += item.Price * (cart[item.Key] or 0) end
		bar.Visible = sum > 0
		scroll.Size = UDim2.new(1, 0, 1, if sum > 0 then -BAR else 0)
		sum += info.Fee
		costs, total.Text = `Drone {Money(info.Fee)}, fee {Money(ShopCatalog.BankFee(sum))}`, Money(sum + ShopCatalog.BankFee(sum))
		if os.clock() >= saidUntil then BarSays() end
	end
	local function Say(note: string)
		BarSays(note)
		status.Text, status.TextColor3, saidUntil = note, RED, os.clock() + SAID
	end
	local function Add(item: any)
		local most = if item.Gear then 1 else info.Most
		if (cart[item.Key] or 0) + (item.Ordered or 0) >= most then Say(("%d at most"):format(most)) return end
		cart[item.Key] = (cart[item.Key] or 0) + 1
		Shelf()
	end
	empty.Activated:Connect(function()
		table.clear(cart)
		Shelf()
	end)
	local busy = false
	local Show: (string?, boolean?) -> ()
	pay.Activated:Connect(function()
		if busy then return end
		busy = true
		local ok, done, message = pcall(remote.InvokeServer, remote, "Checkout", cart)
		busy = false
		if ok and done then table.clear(cart) end
		Show(if ok then message else "No signal. Try again", ok and done)
	end)
	function Show(note: string?, good: boolean?)
		local ok, new = pcall(remote.InvokeServer, remote, "Info")
		if not ok or type(new) ~= "table" then
			status.Text, status.TextColor3 = "No signal. Try again", RED
			return
		end
		info, home, usual = new, new.HasHome, new.Time or usual
		if note and not good then
			Say(note)
		else
			saidUntil = 0
			Tell()
		end
		Shelf()
	end
	function Shelf()
		Bar()
		App.Clear(shelf)
		for i, item in info.Items do
			local tile = App.Button({ Name = item.Key, LayoutOrder = i, BackgroundColor3 = SHEET, Interactable = not item.Owned, Selectable = not item.Owned, Parent = shelf }, SHEET_DOWN, { Corner(2) })
			local art = New("Frame", { BackgroundTransparency = 1, Position = UDim2.fromOffset(10, 8), Size = UDim2.fromOffset(60, 60), Parent = tile })
			for _, shape in DRAWN[item.Key] or {} do
				New("Frame", { BackgroundColor3 = shape[1], BorderSizePixel = 0, Position = UDim2.fromOffset(shape[2], shape[3]), Size = UDim2.fromOffset(shape[4], shape[5]), Parent = art }, { Corner(shape[6]) })
			end

			local tag = New("TextLabel", { Text = if item.Gear and item.Ordered then "Coming" elseif item.Owned then "Got it" else Money(item.Price), TextSize = 18, FontFace = HAND, TextColor3 = SHEET, BackgroundColor3 = if item.Owned then SOFT else LEAF, BorderSizePixel = 0,
				AnchorPoint = Vector2.new(1, 0), Position = UDim2.new(1, 4, 0, 12), Rotation = 4, Size = UDim2.fromOffset(50, 26), Parent = tile }, { Corner(3) })
			tag.Name = "Tag"
			local coming = if cart[item.Key] then cart[item.Key] .. " in cart" elseif item.Ordered and not item.Owned then item.Ordered .. " coming" else nil
			Text(item.Name, 19, { Position = UDim2.fromOffset(10, 74), Size = UDim2.new(1, -16, 0, 22), Parent = tile })
			Text(item.Note, 16, { TextColor3 = SOFT, TextWrapped = true, TextYAlignment = Enum.TextYAlignment.Top, Position = UDim2.fromOffset(10, 95), Size = UDim2.new(1, -16, 0, 34), Parent = tile })
			if coming then Text(coming, 16, { TextColor3 = LEAF, Position = UDim2.new(0, 10, 1, -26), Size = UDim2.new(1, -16, 0, 20), Parent = tile }) end
			New("Frame", { BackgroundColor3 = EDGE, BorderSizePixel = 0, Position = UDim2.new(0, 2, 1, 0), Size = UDim2.new(1, -4, 0, 2), Parent = tile })
			tile.Activated:Connect(function() Add(item) end)
		end
	end

	Parcels.Changed(function() if App.Up("Grow") then Show() end end)

	return {
		Show = function()
			App.Go("Grow")
			scroll.CanvasPosition = Vector2.zero
			task.spawn(Tick)
			Show()
		end,
	}
end
