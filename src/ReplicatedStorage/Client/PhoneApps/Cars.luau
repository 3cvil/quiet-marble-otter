



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarCall = require(script.Parent.Parent:WaitForChild("CarCall"))
local CarHealth = require(script.Parent.Parent:WaitForChild("CarHealth"))
local CarPictures = require(script.Parent.Parent:WaitForChild("CarPictures"))
local Afford = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Afford"))
local Hell = require(ReplicatedStorage:WaitForChild("Hell"))
local Places = require(script.Parent.Parent:WaitForChild("Places"))
local SearchBox = require(script.Parent.Parent:WaitForChild("SearchBox"))
local TvSize = require(script.Parent.Parent:WaitForChild("TvSize"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarListings")
local callRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarAnywhere")
local player = Players.LocalPlayer

local RGB = Color3.fromRGB
local BLACK, COAL, STUDIO, FLOOR = RGB(20, 20, 22), RGB(52, 52, 56), RGB(206, 209, 213), RGB(178, 182, 187)
local PAGE, DOWN, LINE = RGB(238, 239, 240), RGB(216, 218, 221), RGB(212, 214, 217)
local SOFT, RED, RED_DOWN, WHITE = RGB(94, 96, 102), RGB(200, 30, 36), RGB(152, 18, 24), Color3.new(1, 1, 1)
local BAND, TABS, ROW = 64, 44, 48
local SEARCH = 48
local FROM = Vector3.new(0.6, 0.2, -0.77).Unit

type Car = { Name: string, Price: number, Mine: boolean, Bike: boolean }

return function(App: any)
	local New, Icon, Money = App.New, App.Icon, App.Money
	local PLAIN, HEAVY = App.Font("Oswald"), App.Font("Oswald", Enum.FontWeight.Bold)
	local Text = App.Writer(PLAIN, BLACK)

	local page = App.Screen("Cars", PAGE, BLACK, PAGE)
	App.Splash("Cars", BLACK, function(cover)
		Text("LAKESIDE", 44, { FontFace = HEAVY, TextColor3 = WHITE, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, -44), Size = UDim2.new(1, 0, 0, 48), Parent = cover })
		New("Frame", { BackgroundColor3 = RED, BorderSizePixel = 0, AnchorPoint = Vector2.new(0.5, 0), Position = UDim2.new(0.5, 0, 0.5, 8), Size = UDim2.fromOffset(150, 3), Parent = cover })
		Text("MOTORS", 20, { TextColor3 = WHITE, TextXAlignment = App.Centre, Position = UDim2.new(0, 0, 0.5, 15), Size = UDim2.new(1, 0, 0, 26), Parent = cover })
	end)

	local scroll = App.List({ Parent = page })


	local stage = New("ViewportFrame", { Name = "Stage", LayoutOrder = 1, BackgroundColor3 = WHITE, BorderSizePixel = 0, Ambient = RGB(158, 158, 162), LightColor = RGB(255, 250, 242),
		LightDirection = Vector3.new(-0.6, -1, -0.5), Parent = scroll }, { New("UIGradient", { Rotation = 90, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, STUDIO),
		ColorSequenceKeypoint.new(0.62, RGB(226, 228, 231)), ColorSequenceKeypoint.new(0.63, FLOOR), ColorSequenceKeypoint.new(1, RGB(200, 203, 208)) }) }) })
	local camera = New("Camera", { FieldOfView = 26, Parent = stage })
	stage.CurrentCamera = camera
	Text("LAKESIDE MOTORS", 15, { FontFace = HEAVY, Position = UDim2.fromOffset(16, 8), Size = UDim2.new(1, -32, 0, 20), Parent = stage })
	local band = New("Frame", { LayoutOrder = 2, BackgroundColor3 = BLACK, BorderSizePixel = 0, Size = UDim2.new(1, 0, 0, BAND), Parent = scroll })
	local carName = Text("", 22, { FontFace = HEAVY, TextColor3 = WHITE, Position = UDim2.fromOffset(16, 7), Size = UDim2.new(1, -118, 0, 28), TextScaled = true, Parent = band })
	New("UITextSizeConstraint", { MaxTextSize = 22, MinTextSize = 13, Parent = carName })
	local carPrice = Text("", 16, { TextColor3 = RGB(206, 208, 212), Position = UDim2.fromOffset(16, 35), Size = UDim2.new(1, -118, 0, 21), TextTruncate = Enum.TextTruncate.AtEnd, Parent = band })
	local route = App.Button({ Name = "Route", BackgroundColor3 = RED, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(84, 44), Parent = band }, RED_DOWN)
	route:SetAttribute("PadFirst", true)
	Text("ROUTE", 17, { FontFace = HEAVY, TextColor3 = WHITE, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = route })
	local call = App.Button({ Name = "Call", Visible = false, BackgroundColor3 = WHITE, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -12, 0.5, 0), Size = UDim2.fromOffset(84, 44), Parent = band }, DOWN)
	local callWord = Text("CALL", 17, { FontFace = HEAVY, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = call })
	local callPrice = Text("", 15, { Name = "Price", TextXAlignment = App.Centre, Position = UDim2.fromScale(0, 0.48), Size = UDim2.fromScale(1, 0.44), Parent = call })
	local canCall = false
	local function CallPrice()
		local price = CarCall.Mine(player)
		callPrice.Text = if not canCall then "PASS" elseif price then Money(Hell.Price(price)) else ""
		callWord.Size = UDim2.fromScale(1, if callPrice.Text ~= "" then 0.56 else 1)
	end

	local function Keys(mine: boolean)
		local both = mine
		CallPrice()
		call.Visible, route.Visible = mine, true
		local wide = if both then 62 else 84
		call.Size, route.Size = UDim2.fromOffset(wide, 44), UDim2.fromOffset(wide, 44)
		route.Position = UDim2.new(1, if both then -20 - wide else -12, 0.5, 0)
		local room = UDim2.new(1, if both then -164 else -118, 0, 28)
		carName.Size, carPrice.Size = room, UDim2.new(room.X, UDim.new(0, 21))
	end

	local shown: Model? = nil
	local function Aim()
		if not shown then return end

		local size, box = stage.AbsoluteSize, shown:GetExtentsSize() / 2
		local up = math.tan(math.rad(camera.FieldOfView / 2))
		local across = up * size.X / math.max(size.Y, 1)
		local view = CFrame.lookAt(FROM, Vector3.zero) + Vector3.new(0, box.Y * 0.14, 0) - FROM
		local distance = 0
		for x = -1, 1, 2 do
			for y = -1, 1, 2 do
				for z = -1, 1, 2 do
					local corner = view:PointToObjectSpace(box * Vector3.new(x, y, z))
					distance = math.max(distance, corner.Z + math.max(math.abs(corner.X) / across, math.abs(corner.Y) / up))
				end
			end
		end
		camera.CFrame = view * CFrame.new(0, 0, distance * 1.05)
	end
	local function Fit()
		local room = page.AbsoluteSize.Y / TvSize.Inside(page)
		stage.Size = UDim2.new(1, 0, 0, if room < 330 then 80 else math.clamp(math.floor(room * 0.4), 112, 190))
		Aim()
	end
	page:GetPropertyChangedSignal("AbsoluteSize"):Connect(Fit)
	Fit()

	local Funds = Afford.Funds
	local place: Vector2?, bikes: Vector2? = nil, nil
	local picked: Car? = nil
	local rows: { [string]: any } = {}
	local function Mark()
		for name, row in rows do row.Mark.Visible = picked ~= nil and picked.Name == name end
	end
	local function Pick(car: Car)
		picked = car
		carName.Text = car.Name:upper()
		Keys(car.Mine)
		local short = car.Price - Funds()
		carPrice.Text = if car.Mine then "Owned" elseif short > 0 then ("%s, %s short"):format(Money(car.Price), Money(short)) else Money(car.Price)
		Mark()
		if shown and shown.Name == car.Name then return end
		if shown then shown:Destroy() shown = nil end
		task.spawn(function()
			local model = CarPictures.Get(car.Name)
			if not model or picked ~= car then return end
			if shown then shown:Destroy() end
			model.Name, shown = car.Name, model
			Aim()
			model.Parent = stage
		end)
	end
	call.Activated:Connect(function()
		if picked and picked.Mine then callRE:FireServer("Spawn", picked.Name) end
	end)
	route.Activated:Connect(function()
		local at = if picked and picked.Bike then Places.Nearest("Bikes") or bikes else Places.Nearest("Cars") or place
		if at then App.Route(at) end
	end)

	task.spawn(function()
		while page.Parent do
			task.wait(1)
			if call.Visible and page.Visible then CallPrice() end
		end
	end)



	local tabs = New("Frame", { LayoutOrder = 3, BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, TABS), Parent = scroll })
	App.Line(BLACK, { ZIndex = 3, Position = UDim2.new(0, 0, 1, -2), Size = UDim2.new(1, 0, 0, 2), Parent = tabs })
	local stock = New("Frame", { LayoutOrder = 4, BackgroundTransparency = 1, Size = UDim2.fromScale(1, 0), AutomaticSize = Enum.AutomaticSize.Y, Parent = scroll },
		{ New("UIListLayout", { SortOrder = Enum.SortOrder.LayoutOrder }) })
	local cars: { Car } = {}
	local tab = "ALL"


	local search
	local function Finding(on: boolean) stage.Visible, band.Visible = not on, not on end
	local KEEP: { [string]: (Car) -> boolean } = {
		ALL = function() return true end,
		["CAN BUY"] = function(car) return not car.Mine and car.Price <= Funds() end,
		OWNED = function(car) return car.Mine end,
	}

	local function Damaged(name: string): boolean
		local out = workspace.Organised.Other.CarDealership:FindFirstChild("Spawned Cars")
		for _, one in if out then out:GetChildren() else {} do
			if one.Name == name and one:GetAttribute("Owner") == player.UserId then return one:GetAttribute("Wrecked") == true or CarHealth.Hurt(one) end
		end
		return false
	end
	local EMPTY = { ALL = "No signal. Try again", ["CAN BUY"] = "Nothing you can buy yet", OWNED = "No cars yet" }

	local function Draw()
		App.Clear(stock)
		table.clear(rows)
		local count = 0
		for i, car in cars do
			if search.On() then
				if not search.Has(car.Name, if car.Bike then "Bike" else "Car", if car.Mine then "Owned" else "") then continue end
			elseif not KEEP[tab](car) then
				continue
			end
			count += 1
			local row = App.Button({ Name = car.Name, LayoutOrder = i, BackgroundColor3 = PAGE, Size = UDim2.new(1, 0, 0, ROW), Parent = stock }, DOWN)
			Text(car.Name, 17, { Position = UDim2.fromOffset(16, 0), Size = UDim2.new(1, -130, 1, 0), TextTruncate = Enum.TextTruncate.AtEnd, Parent = row })
			if car.Mine then
				local hurt = Damaged(car.Name)
				New("Frame", { BackgroundColor3 = if hurt then RED else BLACK, BorderSizePixel = 0, AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -16, 0.5, 0), Size = UDim2.fromOffset(if hurt then 72 else 54, 24), Parent = row }, {
					Text(if hurt then "DAMAGED" else "OWNED", 13, { FontFace = HEAVY, TextColor3 = WHITE, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1) }) })
			else
				Text(Money(car.Price), 17, { FontFace = HEAVY, TextColor3 = if car.Price <= Funds() then BLACK else SOFT, TextXAlignment = App.Right, Position = UDim2.new(1, -116, 0, 0),
					Size = UDim2.new(0, 100, 1, 0), Parent = row })
			end
			App.Line(LINE, { Position = UDim2.new(0, 16, 1, -1), Size = UDim2.new(1, -32, 0, 1), Parent = row })
			rows[car.Name] = { Mark = New("Frame", { BackgroundColor3 = RED, BorderSizePixel = 0, Size = UDim2.new(0, 4, 1, -1), Visible = false, Parent = row }) }
			row.Activated:Connect(function()
				Finding(false)
				Pick(car)
				scroll.CanvasPosition = Vector2.zero
			end)
		end
		if count == 0 then
			Icon("Car", 34, RGB(150, 153, 160), { Position = UDim2.new(0.5, 0, 0, 40), Parent = New("Frame", { BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 62), Parent = stock }) })
			Text(if search.On() then "Nothing found" else EMPTY[tab], 16, { LayoutOrder = 1, TextColor3 = SOFT, TextXAlignment = App.Centre, Size = UDim2.new(1, 0, 0, 30), Parent = stock })
		end
		Mark()
	end
	local keys: { [string]: () -> () } = {}
	for i, name in { "ALL", "CAN BUY", "OWNED" } do
		local key, recolour = App.Button({ Name = name, BackgroundColor3 = PAGE, Position = UDim2.new((i - 1) / 3, -(i - 1) * SEARCH / 3, 0, 0), Size = UDim2.new(1 / 3, -SEARCH / 3, 1, 0), Parent = tabs }, DOWN)
		local label = Text(name, 16, { FontFace = HEAVY, TextXAlignment = App.Centre, Size = UDim2.fromScale(1, 1), Parent = key })
		keys[name] = function()
			local on = tab == name
			recolour(if on then BLACK else PAGE, if on then COAL else DOWN)
			label.TextColor3 = if on then WHITE else BLACK
		end
		key.Activated:Connect(function()
			tab = name
			for _, show in keys do show() end
			Draw()
		end)
	end
	for _, show in keys do show() end
	search = SearchBox.New({ Parent = tabs, Right = UDim2.new(1, 0, 0.5, 0), Width = 0, Left = 0, Fold = "Always", Lists = { scroll }, Look = { Back = PAGE, Ink = BLACK, Soft = SOFT, Font = PLAIN, Corner = 0 },
		Changed = function()
			if search.On() then Finding(true) end
			Draw()
		end,
		Over = function(over)
			for name in keys do tabs:FindFirstChild(name).Visible = not over end
			Finding(over)
			scroll.CanvasPosition = Vector2.zero
		end })

	return {
		Show = function()
			App.Go("Cars")
			search.Clear()
			local ok, list = pcall(remote.InvokeServer, remote)
			if ok and type(list) == "table" and list.Cars then
				cars, place, bikes, canCall = list.Cars, Vector2.new(list.X, list.Z), Vector2.new(list.Bikes.X, list.Bikes.Z), list.CanCall == true
			end
			Draw()

			local best: Car? = nil
			for _, car in cars do
				if picked and car.Name == picked.Name then best = car break end
				if not best or KEEP["CAN BUY"](car) then best = car end
			end
			if best then Pick(best) end
		end,
	}
end
