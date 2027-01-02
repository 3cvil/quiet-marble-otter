





local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local TvSize = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TvSize"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local GameInputs = require(script.Parent:WaitForChild("GameInputs"))
local ShopCatalog = require(game:GetService("ReplicatedStorage"):WaitForChild("ShopCatalog"))
local ShownAs = require(ReplicatedStorage:WaitForChild("ShownAs"))
local KeyfobRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Keyfob")
local spawnedCars = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars")

local player = Players.LocalPlayer
local playerGui = player:WaitForChild("PlayerGui")

local REACH = 20
local TILE_W, TILE_H, GAP, HEAD = 112, 46, 4, 24
local TOUCH, TOUCH_LOCK = 44, 78
local WHITE, MUTED = Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 176)
local GREEN, RED = Color3.fromRGB(120, 200, 110), Color3.fromRGB(240, 100, 95)
local THEME: any = UIStyle.Current()


local function DropOld(object: Instance)
	if object.Name == "Keyfob" and object:IsA("ScreenGui") then task.defer(object.Destroy, object) end
end
for _, object in playerGui:GetDescendants() do DropOld(object) end
playerGui.DescendantAdded:Connect(DropOld)

local gui = UIStyle.Make("ScreenGui", { Name = "CarKeys", ResetOnSpawn = false, DisplayOrder = 4, Enabled = false, Parent = playerGui })
local panel = UIStyle.Make("Frame", { Name = "Panel", BackgroundTransparency = 1, Parent = gui })
HudLayout.Put("CarKeys", panel, Vector2.new(1, 0), UDim2.new(1, -16, 0, 64), 1)
local LOW = 560
local title = UIStyle.Label("", 16, { Name = "Title", Size = UDim2.new(1, 0, 0, HEAD - 4), TextTruncate = Enum.TextTruncate.AtEnd, Parent = panel })
panel:SetAttribute("Window", false)
require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MenuLook")).Watch(panel)


local function Tile(name: string, parent: Instance)
	local button = UIStyle.Make("TextButton", { Name = name, Text = "", Size = UDim2.fromOffset(TILE_W, TILE_H), Parent = parent })
	UIStyle.Dress(button, THEME.HudBox)
	local face = UIStyle.Make("ImageLabel", { Name = "Face", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 6, 0.5, 0), Size = UDim2.fromOffset(30, 30), Visible = false, Parent = button },
		{ UIStyle.Make("UICorner", { CornerRadius = UDim.new(0, 4) }) })
	local label = UIStyle.Label(name, 13, { Name = "Label", FontFace = THEME.Bold, Position = UDim2.new(0, 9, 0.5, -17), Size = UDim2.new(1, -14, 0, 17), TextTruncate = Enum.TextTruncate.AtEnd, Parent = button })
	local state = UIStyle.Label("", 13, { Name = "State", FontFace = THEME.Bold, Position = UDim2.new(0, 9, 0.5, 0), Size = UDim2.new(1, -14, 0, 17), Parent = button })
	return { Box = button, Face = face, Label = label, State = state }
end

local car: Model? = nil
local near = false
local function Lock(name: string, action: string, attribute: string)
	local tile = Tile(name, panel)
	tile.Box.Activated:Connect(function()
		if car then KeyfobRE:FireServer(action, car:GetAttribute(attribute) ~= true) end
	end)
	return function()
		local locked = car ~= nil and car:GetAttribute(attribute) == true
		tile.State.Text = if locked then "Locked" else "Open"
		tile.State.TextColor3 = if locked then GREEN else RED
	end, tile
end
local ShowDriver, driverLock = Lock("Driver", "LockDriverSeat", "isDriverSeatLocked")
local ShowPassengers, passengerLock = Lock("Passengers", "LockPassengerSeats", "arePassengerSeatsLocked")

type Spot = { Seat: any, Name: string, X: number, Row: number, Tile: any, Look: string? }
local spots: { Spot } = {}
local spotsOf: Instance? = nil
local seatRows = 0


local doorActions = Instance.new("BindableFunction")
doorActions.Name = "DoorActions"
doorActions.OnInvoke = function()
	local list = {}
	if not near or not car then return list end
	local function Add(tile, action: string, attribute: string)
		if not tile.Box.Visible then return end
		local locked = car:GetAttribute(attribute) == true
		table.insert(list, { Text = (if locked then "Unlock " else "Lock ") .. string.lower(tile.Label.Text), Action = action, On = not locked })
	end
	Add(driverLock, "LockDriverSeat", "isDriverSeatLocked")
	Add(passengerLock, "LockPassengerSeats", "arePassengerSeatsLocked")
	for _, spot in spots do
		local rider = spot.Seat.Occupant
		if rider and rider.Parent ~= player.Character then table.insert(list, { Text = "Kick " .. spot.Tile.Label.Text, Action = "EjectSeat", On = spot.Name }) end
	end
	return list
end
doorActions.Parent = script

local function MyCar(): Model?
	for _, model in spawnedCars:GetChildren() do
		if model:GetAttribute("Owner") == player.UserId and not model:GetAttribute("Wrecked") then return model :: Model end
	end
	return nil
end


local function DrawSeats(rig: Instance)
	for _, spot in spots do spot.Tile.Box:Destroy() end
	table.clear(spots)
	seatRows = 0
	local driver, folder = rig:FindFirstChild("DriverSeat") :: BasePart?, rig:FindFirstChild("PassengerSeats")
	if not driver then return end
	local passengers = {}
	for _, seat in if folder then folder:GetChildren() else {} do
		if seat:IsA("Seat") or seat:IsA("VehicleSeat") then table.insert(passengers, seat) end
	end
	table.sort(passengers, function(a, b) return a.Name < b.Name end)
	local wide = 0
	for _, seat in passengers do wide = math.max(wide, driver.CFrame:PointToObjectSpace(seat.Position).X) end
	local bike = wide < 1
	local function Add(seat: any, name: string)
		local from = driver.CFrame:PointToObjectSpace(seat.Position)
		local row = if from.Z > 2 and not bike then 1 else 0
		local across = if bike then #spots else math.clamp(math.round(from.X / wide * 2) / 2, 0, 1)
		local tile = Tile("Seat" .. name, panel)
		tile.Box.Activated:Connect(function()
			local rider = seat.Occupant
			if rider and rider.Parent ~= player.Character then KeyfobRE:FireServer("EjectSeat", name) end
		end)
		seatRows = math.max(seatRows, row + 1)
		table.insert(spots, { Seat = seat, Name = name, X = across, Row = row, Tile = tile })
	end
	Add(driver, "Driver")
	for _, seat in passengers do Add(seat, seat.Name) end
end


local function Arrange()
	local touch = UIStyle.Touch()
	local wide, head = if touch then TOUCH else TILE_W, if touch then 0 else HEAD
	local tall = if touch then TOUCH else TILE_H
	local size, across, down = UDim2.fromOffset(wide, tall), wide + GAP, tall + GAP
	title.Visible = not touch
	for _, spot in spots do
		spot.Tile.Box.Size, spot.Tile.Box.Position = size, UDim2.fromOffset(spot.X * across, head + spot.Row * down)
	end
	local lock = if touch then UDim2.fromOffset(TOUCH_LOCK, tall) else size
	driverLock.Box.Size, passengerLock.Box.Size = lock, lock
	for _, tile in { driverLock, passengerLock } do
		tile.Label.TextSize, tile.State.TextSize = if touch then 12 else 13, if touch then 12 else 13
	end
	passengerLock.Box.Visible = #spots > 1
	if touch then
		local most = 0
		for _, spot in spots do most = math.max(most, spot.X) end
		local x = (most + 1) * across + GAP
		driverLock.Box.Position, passengerLock.Box.Position = UDim2.fromOffset(x, 0), UDim2.fromOffset(x, down)
		panel.Size = UDim2.fromOffset(x + TOUCH_LOCK, math.max(seatRows, 2) * down - GAP)
	else
		local y = head + seatRows * down + GAP
		driverLock.Box.Position, passengerLock.Box.Position = UDim2.fromOffset(0, y), UDim2.fromOffset(across, y)
		panel.Size = UDim2.fromOffset(2 * across - GAP, y + tall)
	end
end

local function ShowSeats()
	local touch = UIStyle.Touch()
	for _, spot in spots do
		local tile, rider = spot.Tile, spot.Seat.Occupant
		local character = rider and rider.Parent
		local who = character and Players:GetPlayerFromCharacter(character)
		local me = who == player and who ~= nil
		local other = character ~= nil and not me
		tile.Label.Text = if me then "You" elseif who then ShopCatalog.FaceName(who) elseif character then character.Name elseif spot.Name == "Driver" then "Driver" elseif spot.Name == "Gunner" then "Gunner" else "Seat"
		tile.State.Text = if other then "Kick" elseif me then "" else "Empty"
		local look = if other then "Other" elseif character then "Me" else "Empty"
		if spot.Look ~= look then
			spot.Look = look
			tile.State.TextColor3, tile.Label.TextColor3 = if other then RED else MUTED, if character then WHITE else MUTED
		end
		tile.Box.AutoButtonColor = other
		tile.Face.Visible = who ~= nil
		if who then tile.Face.Image = ShownAs.Picture(who.UserId, 48) end
		local left = if who then 42 else 9
		tile.Label.Position, tile.Label.Size = UDim2.new(0, left, 0.5, if me then -9 else -17), UDim2.new(1, -left - 5, 0, 17)
		tile.State.Position = UDim2.new(0, left, 0.5, 0)

		local middle = if touch then Enum.TextXAlignment.Center else Enum.TextXAlignment.Left
		tile.Label.TextXAlignment, tile.State.TextXAlignment = middle, middle
		tile.Label.Visible = not touch or me or (who == nil and other)
		tile.Face.Visible = who ~= nil and not (touch and me)
		tile.Label.TextSize, tile.State.TextSize = if touch then 12 else 13, if touch then 12 else 13
		tile.State.Size = if touch then UDim2.new(1, 0, 0, 15) else UDim2.new(1, -14, 0, 17)
		tile.Face.AnchorPoint = Vector2.new(if touch then 0.5 else 0, 0.5)
		tile.Face.Position = if touch then UDim2.new(0.5, 0, 0.5, if other then -6 else 0) else UDim2.new(0, 6, 0.5, 0)
		tile.Face.Size = if touch and other then UDim2.fromOffset(24, 24) else UDim2.fromOffset(30, 30)
		if touch then
			tile.Label.Position, tile.Label.Size = if me then UDim2.new(0, 2, 0.5, -8) else UDim2.fromOffset(2, 6), UDim2.new(1, -4, 0, 15)
			tile.State.Position = UDim2.new(0, 0, if other then 1 else 0.5, if other then -17 else -8)
		end
	end
end

local wasIn = false

local ProximityPromptService = game:GetService("ProximityPromptService")
ProximityPromptService.PromptShown:Connect(function()
	if wasIn and UIStyle.Touch() and player:GetAttribute("KeysOpen") then player:SetAttribute("KeysOpen", false) end
end)

local function Update()
	car = MyCar()
	local rig = car and car:FindFirstChild("Car Rig")
	local chassis = rig and rig:FindFirstChild("Chassis")
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not car or not rig or not chassis or not root then near, gui.Enabled = false, false return end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local inIt = humanoid ~= nil and humanoid.SeatPart ~= nil and humanoid.SeatPart:IsDescendantOf(rig)
	if inIt ~= wasIn then
		wasIn = inIt
		player:SetAttribute("KeysOpen", inIt and not UIStyle.Touch())
	end
	local holding = character:FindFirstChild("Car Key") ~= nil
	near = inIt or holding or (chassis.Position - root.Position).Magnitude <= REACH
	if not near then gui.Enabled = false return end

	local folder = rig:FindFirstChild("PassengerSeats")
	if spotsOf ~= rig or #spots ~= (if folder then #folder:GetChildren() else 0) + 1 then
		spotsOf = rig
		DrawSeats(rig)
	end
	title.Text = car.Name
	ShowSeats()
	ShowDriver()
	ShowPassengers()
	Arrange()


	local touch = UIStyle.Touch()
	local touchDriving = inIt and touch
	if touch then
		local at = Vector2.new(4, 92)
		for _, id in { "Map", "Crew" } do
			local corner, size, there = HudLayout.Rect(id)
			if corner and size and there and not HudLayout.Moved(id) then
				local from = corner - gui.AbsolutePosition
				at = if id == "Map" then Vector2.new(from.X, from.Y + size.Y + 8) else Vector2.new(from.X + size.X + 8, at.Y)
			end
		end
		HudLayout.Put("CarKeys", panel, Vector2.zero, UDim2.fromOffset(math.round(at.X), math.round(at.Y)), 1)
	else
		local low = gui.AbsoluteSize.Y < LOW

		local corner, size, there = HudLayout.Rect("Double")
		local under = if corner and size and there and not HudLayout.Moved("Double") then corner.Y - gui.AbsolutePosition.Y + size.Y + 4 else 0
		HudLayout.Put("CarKeys", panel, Vector2.new(1, 0), UDim2.new(1, if low then -158 else -16, 0, math.max(TvSize.Down(64), math.round(under))), 1)
	end
	local riding = touchDriving and chassis.AssemblyLinearVelocity.Magnitude > 4
	if (riding or (touchDriving and player:GetAttribute("Racing"))) and player:GetAttribute("KeysOpen") then player:SetAttribute("KeysOpen", false) end
	gui.Enabled = (holding or player:GetAttribute("KeysOpen") == true) and not riding and not player:GetAttribute("InMenu") and not player:GetAttribute("MenuOpen") and not player:GetAttribute("WindowOpen")
		and not player:GetAttribute("InventoryOpen") and not player:GetAttribute("ListOverBar")
end




local hidden: { [ProximityPrompt]: Instance } = {}
local function HideSeats(rig: Instance)
	local driver, passengers = rig:FindFirstChild("DriverSeat"), rig:FindFirstChild("PassengerSeats")
	local seats = if passengers then passengers:GetChildren() else {}
	if driver then table.insert(seats, driver) end
	for _, seat in seats do
		local prompt = seat:FindFirstChildOfClass("ProximityPrompt")
		if prompt then
			hidden[prompt] = rig
			prompt.Enabled = false
		end
	end
end
local function HidePrompts()
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local rig = seat and seat:FindFirstAncestor("Car Rig")
	if rig then HideSeats(rig) end
	for prompt, from in table.clone(hidden) do
		if not prompt:IsDescendantOf(workspace) then
			hidden[prompt] = nil
		elseif from ~= rig and (prompt.Parent :: any).Occupant == nil then
			hidden[prompt] = nil
			prompt.Enabled = not (from.Parent and from.Parent:GetAttribute("Wrecked"))
		end
	end
end

player:GetAttributeChangedSignal("KeysOpen"):Connect(Update)
GameInputs.Pressed("CarKeys", function()
	local character = player.Character
	if near and not (character and character:GetAttribute("Carrying")) then player:SetAttribute("KeysOpen", not player:GetAttribute("KeysOpen")) end
end)

while true do
	Update()
	HidePrompts()
	task.wait(if gui.Enabled then 0.15 else 0.5)
end
