






local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ActivityConfig = require(ReplicatedStorage:WaitForChild("ActivityConfig"))
local CarriedMoney = require(ReplicatedStorage:WaitForChild("CarriedMoney"))
local LevelUnlocks = require(ReplicatedStorage:WaitForChild("LevelUnlocks"))
local ShopCatalog = require(ReplicatedStorage:WaitForChild("ShopCatalog"))
local HomeListings = require(script.Parent:WaitForChild("HomeListings"))
local MapMarkers = require(script.Parent:WaitForChild("MapMarkers"))
local Places = require(script.Parent:WaitForChild("Places"))

local player = Players.LocalPlayer

export type Step = { Text: string, Target: (() -> Vector2?)?, Menu: string?, Reach: number? }
local DOOR = 8
export type Goal = { Key: string, Article: string, Part: string, Text: string, Level: number, Now: () -> Step }

local HELIPAD = Vector2.new(-1812, 424)
local AT_HELIPAD = 60
local BIKE = 900
local NEAR = 12
local HOMES_KEPT = 60
local COPPER = { ["Scrap Copper Wire"] = true, ["Scrap Copper Coil"] = true, ["Rusty Scrap Wire"] = true }


local function Nearest(spots: { Vector2 }): Vector2?
	local here = MapMarkers.Here()
	if not here then return nil end
	local from = Vector2.new(here.X, here.Z)
	table.sort(spots, function(a, b) return (a - from).Magnitude < (b - from).Magnitude end)
	if #spots < 2 or not MapMarkers.Grid then return spots[1] end
	local near = table.move(spots, 1, math.min(#spots, NEAR), 1, {})
	local MapWorld = require(script.Parent.MapWorld)
	local found = MapWorld.FirstReached(MapMarkers.Grid, here, near) or 1
	if found == 1 then return near[1] end

	local function Walk(to: Vector2): number
		local path, long = MapWorld.FindPath(MapMarkers.Grid, here, Vector3.new(to.X, here.Y, to.Y)), 0
		if not path then return math.huge end
		for i = 2, #path do long += (path[i] - path[i - 1]).Magnitude end
		return long
	end
	return if Walk(near[1]) <= Walk(near[found]) then near[1] else near[found]
end

local homes: { HomeListings.Home } = {}
local homesAt = -HOMES_KEPT
local function NearestHome(wanted: (home: HomeListings.Home) -> boolean): Vector2?
	if os.clock() - homesAt >= HOMES_KEPT then
		homesAt = os.clock()
		local list = HomeListings.Ask(true)
		if list then homes = list else homesAt += 5 - HOMES_KEPT end
	end
	local spots = {}
	for _, home in homes do
		if not home.Mine and not home.Taken and wanted(home) then table.insert(spots, Vector2.new(home.X, home.Z)) end
	end
	return Nearest(spots)
end


local function Funds(): number
	local cash = CarriedMoney.Of(player)
	return ShopCatalog.BankCovers(player:GetAttribute("BankBalance") or 0) + cash
end

local function Holds(what: (tool: Instance) -> boolean): boolean
	for _, holder in { player.Character or false, player:FindFirstChildOfClass("Backpack") or false } do
		for _, tool in if holder then holder:GetChildren() else {} do
			if what(tool) then return true end
		end
	end
	return false
end


local function Earn(price: number, what: string): Step?
	if Funds() >= price then return nil end
	return { Text = ("Earn %s for a %s"):format(ShopCatalog.Cost(price), what), Target = function() return Places.Nearest("Delivery") end }
end


local function Home(): Vector2?
	local level, funds = ShopCatalog.PlayerLevel(player), Funds()
	local function Within(money: number): Vector2?
		return NearestHome(function(home) return home.Rent <= money and level >= LevelUnlocks.HomeLevel(home.Tier) end)
	end
	return Within(funds) or Within(math.huge)
end


local function Ride(): Vector2?
	local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("CarListings")
	local ok, list = pcall(remote.InvokeServer, remote)
	if not ok or type(list) ~= "table" or not list.Bikes then return Places.Nearest("Bikes") or Places.Nearest("Cars") end
	local money = Funds()
	for _, car in list.Cars do
		if not car.Bike and car.Price <= money then return Vector2.new(list.X, list.Z) end
	end
	return Vector2.new(list.Bikes.X, list.Bikes.Z)
end

local function BuyRide(): Step
	return Earn(BIKE, "bike") or { Text = "Buy a ride", Target = Ride }
end


local function Vehicle(): BasePart?
	local at: Instance? = workspace
	for _, name in { "Organised", "Other", "CarDealership", "Spawned Cars" } do at = at and at:FindFirstChild(name) end
	for _, car in if at then at:GetChildren() else {} do
		if car:GetAttribute("Owner") ~= player.UserId or car:GetAttribute("Wrecked") then continue end
		local seat = car:FindFirstChild("DriverSeat", true)
		if seat and seat:IsA("BasePart") then return seat end
	end
	return nil
end


local function RaceLine(): Vector2?
	local level, lines = ShopCatalog.PlayerLevel(player), {}
	for _, race in ActivityConfig :: any do
		if race.Race and not race.Craft and level >= race.Level then table.insert(lines, Vector2.new(race.Points[1][1], race.Points[1][2])) end
	end
	return Nearest(lines)
end

local function Crew(): Step
	return { Text = if player:GetAttribute("CrewId") then "Invite someone to your crew" else "Start or join a crew", Menu = "Crew" }
end


local function Race(): Step
	if not table.find(string.split(player:GetAttribute("GoalsDone") or "", ","), "Ride") then return BuyRide() end
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.SeatPart then return { Text = "Drive to a race", Target = RaceLine } end
	local seat = Vehicle()
	if not seat then return { Text = "Get your vehicle out", Menu = "Cars", Target = RaceLine } end
	return { Text = "Get in your vehicle", Target = function() return Vector2.new(seat.Position.X, seat.Position.Z) end }
end


local function Box(): Vector2?
	local at: Instance? = workspace
	for _, name in { "Organised", "Other", "Electrical Boxes" } do at = at and at:FindFirstChild(name) end
	local empty: { Vector2 } = {}
	for _, box in if at then at:GetChildren() else {} do
		if not box:IsA("PVInstance") or not box:GetAttribute("Empty") then continue end
		local spot = box:GetPivot().Position
		table.insert(empty, Vector2.new(spot.X, spot.Z))
	end
	return Places.Nearest("Copper", "substation", function(spot)
		for _, one in empty do if (one - spot).Magnitude < 5 then return false end end
		return true
	end) or Places.Nearest("Copper", "substation")
end

local function Copper(): Step
	local has = Holds(function(tool) return COPPER[tool.Name] and not tool:GetAttribute("FleaPaid") and not tool:GetAttribute("AdminGiven") end)
	if has then return { Text = "Go to the scrap dealer", Target = function() return Places.Nearest("Scrap") end } end
	return { Text = "Smash an electrical box", Target = Box }
end


local function House(): Step
	if player:GetAttribute("HouseUntil") then return { Text = "Fill your bag, then leave" } end
	if Holds(function(tool) return tool:GetAttribute("Melee") == "Crowbar" end) then
		return { Text = "Break into a house", Target = function() return NearestHome(function(home) return home.Rob end) end, Reach = DOOR }
	end
	local crowbar = ShopCatalog.Get("Crowbar")
	return Earn(if crowbar then crowbar.Price else 0, "crowbar") or { Text = "Buy a crowbar", Target = function() return Places.Nearest("Guns", "mo'") end }
end

local function Skydive(): Step
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local near = root ~= nil and (Vector2.new(root.Position.X, root.Position.Z) - HELIPAD).Magnitude < AT_HELIPAD
	return { Text = if near then "Get in the helicopter" else "Go to the helicopter", Target = function() return HELIPAD end }
end

local GuideGoals: { Goal } = {
	{ Key = "Home", Article = "homes", Part = "Get your first one", Text = "Rent a home", Level = 0, Now = function() return { Text = "Rent a home", Target = Home, Reach = DOOR } end },
	{ Key = "Ride", Article = "cars", Part = "Buy one", Text = "Buy a ride", Level = 0, Now = BuyRide },
	{ Key = "Skydive", Article = "skydive", Part = "Make a jump", Text = "Skydive", Level = ActivityConfig.Skydive.Level, Now = Skydive },
	{ Key = "Race", Article = "races", Part = "Run your first race", Text = "Run a race", Level = ActivityConfig.Block.Level, Now = Race },
	{ Key = "House", Article = "rob-house", Part = "Rob one", Text = "Rob a house", Level = 0, Now = House },
	{ Key = "Copper", Article = "copper", Part = "Get some and sell it", Text = "Sell scrap copper", Level = 0, Now = Copper },
	{ Key = "Crew", Article = "crews", Part = "Join or start one", Text = "Start or join a crew", Level = 0, Now = Crew },
}

return GuideGoals
