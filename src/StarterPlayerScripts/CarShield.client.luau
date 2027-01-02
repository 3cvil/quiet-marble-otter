






local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local LocalPlayer = Players.LocalPlayer

local MPH = 1.4667
local SPIN = 30
local TOP, OVER, TOP_DEFAULT = 1.35, 40, 90
local JUMP, UP = 40, 60
local NEAR = 80
local GHOST_FOR = 1.5
local LIST_EVERY = 0.5
local LIE, LIE_OVER = 1.5, 30

local SANE = 1e5

local flat = Vector3.new(1, 0, 1)
local function Real(part: BasePart): boolean
	return part.Position.Magnitude < SANE and part.AssemblyLinearVelocity.Magnitude < SANE and part.AssemblyAngularVelocity.Magnitude < SANE
end
local other = workspace:WaitForChild("Organised"):WaitForChild("Other")
local spawnedCars = other:WaitForChild("CarDealership"):WaitForChild("Spawned Cars")


local function Driven(seat: Instance?): (Model?, BasePart?)
	if not seat then return nil, nil end
	local boats = workspace:FindFirstChild("WaterCraft")
	local isBoat = seat.Name == "Helm" and boats ~= nil and seat:IsDescendantOf(boats)
	if not isBoat and not (seat.Name == "DriverSeat" and seat:IsDescendantOf(spawnedCars)) then return nil, nil end
	local at = seat
	while at.Parent ~= (if isBoat then boats else spawnedCars) do at = at.Parent :: Instance end
	local body = if isBoat then (at :: Model).PrimaryPart else at:FindFirstChild("Chassis", true)
	return at :: Model, body :: BasePart?
end

local function Top(vehicle: Model): number
	local rig = vehicle:FindFirstChild("Car Rig")
	local engine = rig and rig:FindFirstChild("Engine")
	local mph = engine and engine:GetAttribute("forwardMaxSpeed")
	return (if type(mph) == "number" then math.max(mph, 30) * MPH else TOP_DEFAULT) * TOP + OVER
end


type Groups = { [BasePart]: { Was: string, Now: string } }
local function Join(groups: Groups, part: Instance, group: string)
	if not part:IsA("BasePart") or not part.CanCollide or groups[part] or part:FindFirstAncestorOfClass("Tool") then return end
	local model = part:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then return end
	groups[part] = { Was = part.CollisionGroup, Now = group }
	part.CollisionGroup = group
end
local function Leave(groups: Groups)
	for part, group in groups do
		if part.CollisionGroup == group.Now then part.CollisionGroup = group.Was end
	end
	table.clear(groups)
end


local function Others(mine: Model): { [BasePart]: Model }
	local list = {}
	for _, car in spawnedCars:GetChildren() do
		local chassis = car ~= mine and car:FindFirstChild("Chassis", true)
		if chassis then list[chassis] = car end
	end
	local boats = workspace:FindFirstChild("WaterCraft")
	for _, folder in { boats, other:FindFirstChild("ATMs") } do
		for _, thing in folder:GetChildren() do
			local main = thing ~= mine and thing:IsA("Model") and thing.PrimaryPart
			if main and not main.Anchored then list[main] = thing end
		end
	end
	return list
end

local stop: (() -> ())? = nil

local function Shield(vehicle: Model, body: BasePart)
	local groups: Groups = {}
	local function Mine(part: Instance)
		if part:IsA("BasePart") then Join(groups, part, if part.CollisionGroup == "Car Wheel" then "DrivenWheel" else "DrivenBody") end
	end
	for _, part in vehicle:GetDescendants() do Mine(part) end

	local pieces: { BasePart }, seen = { body }, { [body.AssemblyRootPart or body] = true }
	for _, part in vehicle:GetDescendants() do
		local root = if part:IsA("BasePart") then part.AssemblyRootPart else nil
		if root and not seen[root] and root:IsDescendantOf(vehicle) then
			seen[root] = true
			table.insert(pieces, root)
		end
	end

	local limit = Top(vehicle)
	local others, listed = {}, -math.huge
	local tops: { [BasePart]: number } = {}
	local places: { [BasePart]: Vector3 }, lying: { [BasePart]: boolean } = {}, {}
	local ghosts: { [Model]: { Until: number, Groups: Groups } } = {}

	local frames: { [number]: CFrame }, speed, spin = {}, Vector3.zero, Vector3.zero
	local again = false
	local rig = vehicle:FindFirstChild("Car Rig")
	local engine = rig and rig:FindFirstChild("Engine")
	local function PutBack()
		if not frames[1] then return end
		if again then speed, spin = speed * 0.9, spin * 0.9 end
		again = true
		for i, piece in pieces do
			if frames[i] then piece.CFrame = frames[i] end
			piece.AssemblyAngularVelocity = spin
			piece.AssemblyLinearVelocity = speed
		end

		local wheels = engine and engine:GetAttribute("_speed")
		if engine and wheels ~= wheels then engine:SetAttribute("_speed", 0) end
	end

	local before = RunService.PreSimulation:Connect(function()
		local now = os.clock()
		if now - listed > LIST_EVERY then
			others, limit = Others(vehicle), Top(vehicle)
			local was = places
			places, lying, tops = {}, {}, {}
			for main, model in others do
				places[main], tops[main] = main.Position, Top(model)
				local seen = was[main] and (main.Position - was[main]).Magnitude / (now - listed)
				lying[main] = seen and not ((main.AssemblyLinearVelocity * flat).Magnitude <= seen * LIE + LIE_OVER)
			end
			listed = now
		end
		local at = body.Position
		for main, model in others do
			if not ((main.Position - at).Magnitude < NEAR) then continue end
			local claimed = main.AssemblyLinearVelocity
			if not lying[main] and main.AssemblyAngularVelocity.Magnitude <= SPIN and (claimed * flat).Magnitude <= tops[main] and claimed.Y <= limit then continue end
			local ghost = ghosts[model]
			if not ghost then
				ghost = { Until = 0, Groups = {} }
				ghosts[model] = ghost
				for _, part in model:GetDescendants() do Join(ghost.Groups, part, "GhostBodyParts") end
			end
			ghost.Until = now + GHOST_FOR
		end
		for model, ghost in ghosts do
			if now > ghost.Until then
				Leave(ghost.Groups)
				ghosts[model] = nil
			end
		end
		if not Real(body) then return PutBack() end
		for i, piece in pieces do
			if Real(piece) then frames[i] = piece.CFrame end
		end
		speed, spin = body.AssemblyLinearVelocity, body.AssemblyAngularVelocity
	end)
	local after = RunService.PostSimulation:Connect(function()
		if body.Anchored then return end
		local newSpeed, newSpin = body.AssemblyLinearVelocity, body.AssemblyAngularVelocity.Magnitude
		local along, was = (newSpeed * flat).Magnitude, (speed * flat).Magnitude
		if Real(body) and newSpin <= math.max(SPIN, spin.Magnitude) and along <= math.max(limit, was + JUMP) and newSpeed.Y <= math.max(limit, speed.Y + UP) then
			again = false
			return
		end
		PutBack()
	end)
	local added = vehicle.DescendantAdded:Connect(Mine)

	stop = function()
		stop = nil
		before:Disconnect()
		after:Disconnect()
		added:Disconnect()
		Leave(groups)
		for _, ghost in ghosts do Leave(ghost.Groups) end
	end
end

local function Watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	local function Check()
		if stop then stop() end
		local vehicle, body = Driven(humanoid.SeatPart)
		if vehicle and body then Shield(vehicle, body) end
	end
	humanoid:GetPropertyChangedSignal("SeatPart"):Connect(Check)
	Check()
end
if LocalPlayer.Character then task.spawn(Watch, LocalPlayer.Character) end
LocalPlayer.CharacterAdded:Connect(Watch)
