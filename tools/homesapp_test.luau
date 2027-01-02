


local rbx = require("@lune/roblox")
local World = require("./fakegui")
local fs = require("./gamefiles")
local Enum, UDim2, UDim, Vector2, Vector3 = rbx.Enum, rbx.UDim2, rbx.UDim, rbx.Vector2, rbx.Vector3

local phone = string.gsub(fs.readFile("src/StarterPlayerScripts/Phone.client.luau"), "\r\n", "\n")
local W, H = string.match(phone, "local W, H = (%d+), (%d+)")
local STATUS, NAV = string.match(phone, "local STATUS_H, NAV_H = (%d+), (%d+)")
local BEZEL = tonumber(string.match(phone, "local BEZEL = (%d+)"))
W, H, STATUS, NAV = tonumber(W), tonumber(H), tonumber(STATUS), tonumber(NAV)

local MIN, SIZE = Vector2.new(-1890, -1000), Vector2.new(1850, 2300)
local LEVEL = 10
local COUNT, MINE = 525, 40
local TAKEN = { 3, 8, 100, 101 }


local ALL, lines = {}, {}
for i = 1, COUNT do
	local home = { Tier = if i % 7 == 0 then "High" elseif i % 3 == 0 then "Medium" else "Low", X = -1800 + (i - 1) % 35 * 24 + (i - 1) // 35 % 2 * 800, Z = -900 + (i - 1) // 35 * 140, Name = `{1000 + i * 8} Bristow Ave{if i % 50 == 0 then " Unit 2" else ""}` }
	ALL[i] = home
	table.insert(lines, `{string.sub(home.Tier, 1, 1)}{home.X},{home.Z},{home.Name}`)
end
local LIST = table.concat(lines, "\n")


local function Phone(high, slow)
	local c = World({ Width = if high < 500 then 667 else 1280, Height = high, Touch = high < 500 })
	c.At, c.Routes, c.Asked, c.Bound = "Homes", {}, {}, nil
	c.Say = function(known) return { List = if known then nil else LIST, Mine = MINE, Tier = "Low", Taken = TAKEN } end
	c.Answer = function(path, known, robbing)
		assert(string.find(path, "PropertyListings$"), "asks " .. path)
		assert(not robbing, "the app has no use for what can be robbed")
		table.insert(c.Asked, known)
		return c.Say(known)
	end
	c.Services.ContextActionService = {
		BindActionAtPriority = function(_, name, run, _, _, ...) c.Bound = { Name = name, Run = run, Keys = { ... } } end,
		UnbindAction = function(_, name) if c.Bound and c.Bound.Name == name then c.Bound = nil end end,
	}
	local root = c.New("Part")
	local character = c.New("Model")
	root.Name, root.Position, root.Parent = "HumanoidRootPart", Vector3.new(ALL[1].X, 0, ALL[1].Z), character
	character.Parent = c.Environment.workspace
	c.Player._d.Extra.Character, c.Root = character, root
	c.Modules["ReplicatedStorage/ShopCatalog"] = { Format = function(n) return "$" .. n end, PlayerLevel = function() return LEVEL end }
	c.Modules["ReplicatedStorage/LevelUnlocks"] = { HomeLevel = function(tier) return ({ Medium = 8, High = 20 })[tier] or 0 end }
	c.Modules["ReplicatedStorage/DayNight"], c.Modules["ReplicatedStorage/Hell"] = {}, { Price = function(price) return price end }
	c.Modules["ReplicatedStorage/Client/MapWorld"] = { Size = SIZE, Min = MIN, Max = MIN + SIZE, Colors = { Void = rbx.Color3.new() }, Photo = { Origin = MIN, Tiles = { { "x", 0, 0, SIZE.X, SIZE.Y } } } }
	local function New(class, props, children)
		local object = c.New(class)
		for name, value in props or {} do if name ~= "Parent" then object[name] = value end end
		for _, child in children or {} do child.Parent = object end
		if props and props.Parent then object.Parent = props.Parent end
		return object
	end
	local gui = New("ScreenGui", { Name = "Phone", Parent = c.Gui })
	local screen = New("Frame", { Size = UDim2.fromOffset(W - 2 * BEZEL, math.min(H, high - 16) - 2 * BEZEL), Parent = gui })
	c.Page = screen
	local kit = { New = New, Glass = screen, Skins = {}, Bars = function() end, IsOpen = function() return true end, Current = function() return c.At end, Go = function() end, Route = function(at) table.insert(c.Routes, at) end,
		Corner = function(r) return New("UICorner", { CornerRadius = UDim.new(0, r) }) end,
		Page = function(name) return New("ScrollingFrame", { Name = name, Position = UDim2.fromOffset(0, STATUS), Size = UDim2.new(1, 0, 1, -STATUS - NAV), Parent = screen }) end,
		Text = function(text, size, props)
			local label = New("TextLabel", { Text = text, TextSize = size, BackgroundTransparency = 1, TextXAlignment = Enum.TextXAlignment.Left })
			for name, value in props do if name ~= "Parent" then label[name] = value end end
			label.Parent = props.Parent
			return label
		end }
	c.Require("Client/HomesMap")
	if slow then
		local Require = c.Environment.require
		c.Environment.require = function(module) while string.find(module._path, "HomesMap$") and not c.Loaded do c.Environment.task.wait() end return Require(module) end
	end
	c.App = c.Require("Client/PhoneApps/Homes")(c.Require("Client/PhoneApps/App")(kit))
	c.Open = function() c.Environment.task.spawn(c.App.Show) c.Run(0.2) end
	c.Find = function(name) return assert(screen:FindFirstChild(name, true), "no " .. name) end
	c.Press = function(name) (if type(name) == "string" then c.Find(name) else name).Activated:Fire() c.Run(0.1) end
	return c
end

local function Shown(object, top)
	local at = object
	while at and at ~= top do
		if not at.Visible then return false end
		at = at.Parent
	end
	return true
end
local function Fits(c, what)
	for _, object in c.Page:GetDescendants() do
		if not object:IsA("GuiObject") or not Shown(object, c.Page) then continue end
		local x, y, w, h = c.Rect(object)
		if object:IsA("TextButton") then assert(w >= 44 and h >= 44 - 0.5, `{what}: {object.Name} is {w} by {h}, too small to press`) end
		if object:IsA("TextLabel") and object.Text ~= "" then
			local text = string.gsub(string.gsub(object.Text, "<[^>]*>", ""), "&amp;", "&")

			local long = utf8.len(text) * object.TextSize * (if string.find(object.FontFace.Family, "Merriweather") then 0.6 else 0.45)
			assert(long <= w + 0.5 and object.TextSize <= h + 1, `{what}: "{text}" needs {long} and has {w} by {h}`)
		end
	end
end
local function Homes(c)
	local list = {}
	for _, row in c.Find("List"):GetChildren() do if row.Name == "Row" and row.Visible then table.insert(list, row) end end
	table.sort(list, function(a, b) return a.Position.Y.Offset < b.Position.Y.Offset end)
	return list
end
local function Dots(c)
	local list = {}
	for _, dot in c.Find("City").Homes:GetChildren() do if dot.Name == "Dot" and dot.Visible then table.insert(list, dot) end end
	return list
end

local function On(c, home)
	local x, y = c.Rect(c.Find("Ground"))
	local zoom = c.Find("Ground").UIScale.Scale
	return Vector2.new(x + (MIN.X + SIZE.X - home.X) * zoom, y + (MIN.Y + SIZE.Y - home.Z) * zoom)
end
local function Middle(c, object) local x, y, w, h = c.Rect(object) return Vector2.new(x + w / 2, y + h / 2) end

for _, high in { 375, 720 } do
	local c = Phone(high)
	c.Open()
	assert(#c.Asked == 1 and c.Asked[1] == false, "asks once, for the list")
	Fits(c, "list")


	local scroll = c.Find("List")
	local rows = Homes(c)
	assert(#rows < 12, `{#rows} rows for what's on the screen`)
	assert(scroll.CanvasSize.Y.Offset == COUNT * 84, "it doesn't scroll as far as the last one")
	assert(rows[1].Address.Text == ALL[MINE].Name and rows[1].Photo.Flag.Text == "Your home", "yours isn't first")
	assert(rows[2].Address.Text == ALL[1].Name and rows[2].Rent.Text == "$70" and string.find(rows[2].About.Text, "Budget, 0 m away"), rows[2].Address.Text)
	local seen, order, groups = {}, {}, {}
	for y = 0, COUNT * 84, 84 do
		scroll.CanvasPosition = Vector2.new(0, y)
		for _, row in Homes(c) do
			local i = row.Position.Y.Offset / 84 + 1
			local name, flag = row.Address.Text, if row.Photo.Flag.Visible then row.Photo.Flag.Text else "free"
			assert(not seen[i] or seen[i] == name, "a row changed as it scrolled")
			if not seen[i] then seen[i] = name table.insert(order, name) if groups[#groups] ~= flag then table.insert(groups, flag) end end
		end
	end
	local all = {}
	for _, name in order do assert(not all[name], name .. " twice") all[name] = true end
	assert(#order == COUNT, `{#order} homes in the list`)
	assert(table.concat(groups, ",") == "Your home,free,Level 20,Taken", table.concat(groups, ","))
	local built = 0
	for _, row in scroll:GetChildren() do if row.Name == "Row" then built += 1 end end
	assert(built < 12, `{built} rows built`)


	c.Press("Medium")
	assert(scroll.CanvasPosition.Y == 0 and #Homes(c) > 0)
	for _, row in Homes(c) do assert(row.Rent.Text == "$240" and string.find(row.About.Text, "Mid-range", 1, true), row.Address.Text) end
	Fits(c, "mid-range")
	local first = Homes(c)[1]
	local name = first.Address.Text
	c.Press(first)
	assert(c.Find("Detail").Visible and not c.Find("Browse").Visible)
	Fits(c, "a home")
	c.Press("Route")
	local at for _, home in ALL do if home.Name == name then at = home end end
	assert(#c.Routes == 1 and c.Routes[1] == Vector2.new(at.X, at.Z), "the wrong way")
	assert(c.App.Back() and c.Find("Browse").Visible and not c.App.Back(), "back is wrong")
	c.Press("All")


	c.Press("AsMap")
	assert(c.Find("Map").Visible and not scroll.Visible and c.Find("Dot").Visible and c.Find("Key").Visible)
	Fits(c, "map")
	local city = c.Find("City")
	local function Zoom() return c.Find("Ground").UIScale.Scale end
	assert((On(c, ALL[1]) - Middle(c, city)).Magnitude < 2, "you aren't in the middle")
	c.Run(0.1)
	assert(c.Find("You").Visible and (Middle(c, c.Find("You")) - Middle(c, city)).Magnitude < 2, "no arrow")
	assert((Middle(c, c.Find("Yours")) - On(c, ALL[MINE])).Magnitude < 2, "yours isn't where it is")
	local function Check(what)
		local dots, count = Dots(c), 0
		assert(#dots <= 150, `{what}: {#dots} dots at once`)
		for i, dot in dots do
			count += tonumber(dot.Count.Text) or 1
			if tonumber(dot.Count.Text) then continue end
			local best = math.huge
			for _, home in ALL do best = math.min(best, (On(c, home) - Middle(c, dot)).Magnitude) end
			assert(best < 2, `{what}: a dot {best} px from any home`)
		end
		if Zoom() < 1.2 then
			for i, dot in dots do
				for k = i + 1, #dots do assert((Middle(c, dot) - Middle(c, dots[k])).Magnitude > 26, `{what}: two dots on top of each other`) end
			end
		end
		return count
	end
	Check("as it opens")
	for _ = 1, 12 do c.Press("Further") end
	local _, _, wide, tall = c.Rect(city)
	assert(math.abs(Zoom() - math.min(wide / SIZE.X, tall / SIZE.Y)) < 0.001, "it goes further out than the city")
	local far = Check("all of it")
	assert(far >= COUNT - #TAKEN - 1 and far <= COUNT - 1, `all of it: {far} homes counted`)
	for _ = 1, 12 do c.Press("Closer") end
	assert(Zoom() == 2.5) Check("close in")


	local kind = if high < 500 then Enum.UserInputType.Touch else Enum.UserInputType.MouseButton1
	local input = c.Services.UserInputService
	local function Point(at, what) return { UserInputType = what or kind, Position = Vector3.new(at.X, at.Y, 0) } end
	local function Move(finger, at)
		local moved = if finger.UserInputType == Enum.UserInputType.Touch then finger else Point(at, Enum.UserInputType.MouseMovement)
		moved.Position = Vector3.new(at.X, at.Y, 0)
		input.InputChanged:Fire(moved)
	end
	local function Tap(at) local finger = Point(at) city.InputBegan:Fire(finger) input.InputEnded:Fire(finger) c.Run(0.1) end
	c.Open()
	assert(#c.Asked == 2 and c.Asked[2] == true, "asks for the whole list again")
	assert(math.abs(Zoom() - 0.45) < 0.001 and (On(c, ALL[1]) - Middle(c, city)).Magnitude < 2, "it opens where you left it")
	local before = On(c, ALL[1])
	local finger = Point(before)
	city.InputBegan:Fire(finger) Move(finger, before + Vector2.new(10, 0)) Move(finger, before + Vector2.new(60, 30)) input.InputEnded:Fire(finger)
	assert((On(c, ALL[1]) - before - Vector2.new(60, 30)).Magnitude < 2, "it doesn't go with the finger")
	assert(not c.Find("Card").Visible, "a drag picked something")
	c.Open()
	local spot = Middle(c, city) + Vector2.new(40, 20)
	local ground = c.Find("Ground")
	local function Under(at) local x, y = c.Rect(ground) return (at - Vector2.new(x, y)) / Zoom() end
	local was, zoom = Under(spot), Zoom()
	if high > 500 then
		local wheel = Point(spot, Enum.UserInputType.MouseWheel) wheel.Position = Vector3.new(spot.X, spot.Y, 1)
		input.InputChanged:Fire(wheel)
		assert(Zoom() > zoom and (Under(spot) - was).Magnitude < 3, "the wheel doesn't go in on what's under it")
		wheel.Position = Vector3.new(5, 5, 1) zoom = Zoom() input.InputChanged:Fire(wheel) assert(Zoom() == zoom, "the wheel somewhere else")
	else
		local one, two = Point(spot - Vector2.new(20, 0)), Point(spot + Vector2.new(20, 0))
		city.InputBegan:Fire(one) city.InputBegan:Fire(two) Move(one, spot - Vector2.new(40, 0)) Move(two, spot + Vector2.new(40, 0))
		assert(math.abs(Zoom() / zoom - 2) < 0.01 and (Under(spot) - was).Magnitude < 3, "a pinch")
		input.InputEnded:Fire(one) input.InputEnded:Fire(two) assert(not c.Find("Card").Visible, "a pinch picked something")
	end


	c.Open()
	local disc for _, dot in Dots(c) do if dot.Count.Text ~= "" and (Middle(c, dot) - Middle(c, city)).Magnitude < 200 then disc = dot break end end
	zoom = Zoom() Tap(Middle(c, assert(disc, "no disc")))
	assert(math.abs(Zoom() / zoom - 2) < 0.01 and not c.Find("Card").Visible, "a disc doesn't open up")
	c.Open()
	for _ = 1, 3 do c.Press("Closer") end
	Tap(On(c, ALL[2]) + Vector2.new(4, -15))
	local card = c.Find("Card")
	assert(card.Visible and card.Address.Text == ALL[2].Name and card.Rent.Text == "$70" and card.Photo.Image ~= "", "the wrong home")
	assert((Middle(c, c.Find("Picked")) - On(c, ALL[2])).Magnitude < 2)
	Fits(c, "card")
	local mapTop, keysBottom, cardTop = select(2, c.Rect(city)), select(2, c.Rect(c.Find("Zoom"))) + 89, select(2, c.Rect(card))
	assert(cardTop > mapTop and keysBottom <= cardTop, "the card is over the buttons")
	assert(Middle(c, c.Find("Picked")).Y + 10 <= cardTop, "the card is over the home")
	Tap(On(c, ALL[3])) assert(card.Address.Text == ALL[3].Name and card.Photo.Flag.Text == "Taken" and card.Rent.Text == "$240")
	c.Press(card) assert(c.Find("Detail").Visible, "the card doesn't open its page")
	zoom = Zoom()
	assert(c.App.Back() and c.Find("Map").Visible and card.Visible and Zoom() == zoom, "back to the map as it was")
	assert(c.App.Back() and not card.Visible and not c.App.Back(), "back puts the card away first")
	Tap(On(c, ALL[2])) assert(card.Visible) Tap(On(c, ALL[2]) + Vector2.new(0, 60)) assert(not card.Visible, "nothing there")


	c.Open()
	assert(c.Bound, "the stick isn't the map's")
	local gui = c.Services.GuiService
	c.Press("AsList") gui.SelectedObject = c.Find("AsMap") c.Press("AsMap") assert(gui.SelectedObject == city, "A on Map leaves the stick on the button")
	city.SelectionGained:Fire() assert(c.Find("Cross").Visible, "no cross")
	local function Pad(key, state, x, y) c.Bound.Run("", state, { UserInputType = Enum.UserInputType.Gamepad1, KeyCode = key, Position = Vector3.new(x or 0, y or 0, 0) }) end
	local function Wheel(at) return c.Bound.Run("", Enum.UserInputState.Change, Point(at, Enum.UserInputType.MouseWheel)) end
	assert(Wheel(Middle(c, city)) == Enum.ContextActionResult.Sink and Wheel(Vector2.new(5, 5)) == Enum.ContextActionResult.Pass, "the wheel zooms the camera too, or nothing else")
	before = On(c, ALL[1])
	Pad(Enum.KeyCode.Thumbstick2, Enum.UserInputState.Change, -1, 0) c.Run(0.2) Pad(Enum.KeyCode.Thumbstick2, Enum.UserInputState.End) c.Run(0.2)
	local went = On(c, ALL[1]) - before
	assert(went.X > 60 and went.X < 110 and math.abs(went.Y) < 1, `the stick took it {went}`)
	zoom = Zoom() Pad(Enum.KeyCode.ButtonR2, Enum.UserInputState.Begin) c.Run(0.5) Pad(Enum.KeyCode.ButtonR2, Enum.UserInputState.End) assert(Zoom() > zoom * 1.6)
	city.Activated:Fire({ UserInputType = Enum.UserInputType.Gamepad1, KeyCode = Enum.KeyCode.ButtonA }) c.Run(0.1)
	local nearest, best = nil, math.huge
	for _, home in ALL do local away = (On(c, home) - Middle(c, city)).Magnitude if away < best then nearest, best = home, away end end
	assert(card.Visible and card.Address.Text == nearest.Name and gui.SelectedObject == card, "A didn't pick the nearest")
	city.Activated:Fire(Point(before)) assert(card.Visible, "a click counted twice")
	c.App.Back() assert(gui.SelectedObject == city, "and it goes back to the map")
	gui.SelectedObject = nil


	c.Press("High")
	for _, dot in Dots(c) do assert(dot.BackgroundColor3 == c.Find("High").Frame.Dot.BackgroundColor3, "another kind's dot") end
	assert(#Dots(c) > 0 and not c.Find("Yours").Visible)
	c.At = "Home" c.Run(0.2) assert(not c.Bound, "it keeps the stick") c.At = "Homes"
	c.Open() assert(c.Bound)
	c.Press("AsList") c.Run(0.2) assert(not c.Bound and scroll.Visible)

	c.Say = function() return { Taken = { 1 } } end
	c.Press("All") c.Open()
	assert(Homes(c)[1].Address.Text == ALL[2].Name, "taken since, and still at the top")
	c.Say = function() return nil end c.Open() assert(#Homes(c) > 0 and not c.Find("Note").Visible, "an old list is better than none")
	assert(#c.Warnings == 0, c.Warnings[1])


	c = Phone(high, true)
	c.Open() c.Press("AsMap") c.Press("AsMap") c.Press("Medium") c.Open()
	assert(c.Find("List").Visible and #Homes(c) > 0, "nothing to look at meanwhile")
	c.Loaded = true c.Run(0.2)
	local maps = 0 for _, object in c.Page:GetDescendants() do if object.Name == "City" then maps += 1 end end
	assert(maps == 1 and c.Find("Map").Visible and #Dots(c) > 0, `{maps} maps`)


	c = Phone(high)
	c.Say = function() error("gone") end
	c.Open()
	assert(c.Find("Note").Visible and c.Find("Note").Text == "No signal. Try again" and #Homes(c) == 0)
	c.Press("AsMap") assert(c.Find("Note").Visible) Fits(c, "no signal")
end
print("homesapp_test ok")
