--!strict



local CollectionService = game:GetService("CollectionService")
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Breakables = require(ReplicatedStorage:WaitForChild("Breakables"))
local NearGrid = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("NearGrid"))
local Sparks = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Sparks"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("PropHit") :: RemoteEvent
local SpawnedCars = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars")

local player = Players.LocalPlayer
local RANGE = 350
local LAST, FADE = 8, 1
local MOST = 14
local GUSH = 25
local SOUNDS = {
	Can = { 9120256999, 9120253198 },
	Pole = { 9116718912, 9116674334, 9119632615 },
	Wood = { 9126242612, 9126242477, 9126242263 },
	Soft = { 9117564533, 9117564624, 9117561153 },
}

local folder = Instance.new("Folder")
folder.Name = "PropDebris"
folder.Parent = workspace

local random = Random.new()
local function Pick(list: { any }): any
	return list[random:NextInteger(1, #list)]
end

local function Sound(id: number | string, at: Instance, volume: number, looped: boolean?): Sound
	local sound = Instance.new("Sound")
	sound.SoundId = if type(id) == "number" then "rbxassetid://" .. id else id
	sound.Volume, sound.PlaybackSpeed, sound.Looped = volume, random:NextNumber(0.92, 1.08), looped == true
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 14, 220
	sound.Parent = at
	sound:Play()
	return sound
end

local function Spot(position: Vector3, seconds: number): Attachment
	local at = Instance.new("Attachment")
	at.WorldPosition = position
	at.Parent = workspace.Terrain
	Debris:AddItem(at, seconds)
	return at
end


local function Scatter(count: number, position: Vector3, velocity: Vector3, style: (Part) -> ())
	for _ = 1, count do
		local bit = Instance.new("Part")
		bit.CFrame = CFrame.new(position + random:NextUnitVector() * 1.2) * CFrame.Angles(random:NextNumber(0, 6), random:NextNumber(0, 6), 0)
		bit.CanTouch, bit.CastShadow = false, false
		bit.CollisionGroup = "PropDebris"
		style(bit)
		bit.AssemblyLinearVelocity = velocity * random:NextNumber(0.3, 0.8) + random:NextUnitVector() * 9 + Vector3.yAxis * random:NextNumber(8, 20)
		bit.AssemblyAngularVelocity = random:NextUnitVector() * 14
		bit.Parent = folder
		TweenService:Create(bit, TweenInfo.new(1, Enum.EasingStyle.Linear, Enum.EasingDirection.Out, 0, false, 4), { Transparency = 1 }):Play()
		Debris:AddItem(bit, 5.2)
	end
end

local RUBBISH = { Color3.fromRGB(214, 210, 198), Color3.fromRGB(168, 52, 44), Color3.fromRGB(52, 92, 150), Color3.fromRGB(150, 116, 74), Color3.fromRGB(40, 40, 42) }
local BITS: { [string]: (Vector3, Vector3) -> () } = {
	Rubbish = function(position, velocity)
		Scatter(9, position, velocity, function(bit)
			bit.Size = Vector3.new(random:NextNumber(0.25, 0.7), random:NextNumber(0.05, 0.35), random:NextNumber(0.25, 0.6))
			bit.Color, bit.Material = Pick(RUBBISH), Enum.Material.SmoothPlastic
		end)
	end,
	Letters = function(position, velocity)
		Scatter(12, position, velocity, function(bit)
			bit.Size = Vector3.new(0.75, 0.04, 0.45)
			bit.Color, bit.Material = Color3.fromRGB(236, 232, 220), Enum.Material.SmoothPlastic
		end)
	end,
	Wood = function(position, velocity)
		Scatter(8, position, velocity, function(bit)
			bit.Size = Vector3.new(random:NextNumber(0.1, 0.3), 0.12, random:NextNumber(0.6, 1.8))
			bit.Color, bit.Material = Color3.fromRGB(112, 82, 54), Enum.Material.Wood
		end)
	end,
	Card = function(position, velocity)
		Scatter(7, position, velocity, function(bit)
			bit.Size = Vector3.new(random:NextNumber(0.6, 1.4), 0.06, random:NextNumber(0.5, 1.1))
			bit.Color, bit.Material = Color3.fromRGB(158, 122, 82), Enum.Material.Cardboard
		end)
	end,
	Glass = function(position, velocity)
		Scatter(16, position, velocity, function(bit)
			bit.Size = Vector3.new(random:NextNumber(0.15, 0.6), 0.05, random:NextNumber(0.15, 0.6))
			bit.Color, bit.Material, bit.Transparency = Color3.fromRGB(205, 222, 226), Enum.Material.Glass, 0.35
		end)
		Sound(Breakables.Sounds.BigWindow, Spot(position, 6), 1)
	end,
	Lamp = function(position, _)
		local at = Spot(position + Vector3.yAxis * 0.5, 5)
		Sparks.Short(CFrame.new(at.WorldPosition) * CFrame.Angles(math.pi / 2, 0, 0), 70, 1.1, 1.3)
		Sound(Breakables.Sounds.Bulb, at, 0.8)
		Sound(Breakables.Sounds.Spark, at, 0.8)
	end,
	Water = function(position, _)

		local at = Spot(position - Vector3.yAxis * 1.3, GUSH + 3)
		local sprays = {}
		local function Spray(texture: string, rate: number, speed: NumberRange, spread: number, life: NumberRange, sizes: { number }, clear: { number })
			local spray = Instance.new("ParticleEmitter")
			spray.Texture = texture
			spray.Rate, spray.Speed, spray.Lifetime = rate, speed, life
			spray.SpreadAngle = Vector2.new(spread, spread)
			spray.Acceleration = Vector3.new(0, -72, 0)
			spray.LightInfluence = 1

			spray.Orientation = Enum.ParticleOrientation.VelocityParallel
			spray.Rotation = NumberRange.new(90)
			local Key = NumberSequenceKeypoint.new
			spray.Size = NumberSequence.new({ Key(0, sizes[1]), Key(0.5, sizes[2]), Key(1, sizes[3]) })
			spray.Transparency = NumberSequence.new({ Key(0, clear[1]), Key(0.3, clear[2]), Key(0.75, clear[3]), Key(1, 1) })
			spray.Parent = at
			table.insert(sprays, spray)
			return spray
		end
		Spray("rbxassetid://79349612292372", 32, NumberRange.new(42, 48), 3, NumberRange.new(0.5, 0.62), { 2.6, 4, 5 }, { 0.35, 0.42, 0.55 })
		Spray("rbxassetid://96036355026838", 80, NumberRange.new(34, 47), 13, NumberRange.new(1.15, 1.35), { 1.2, 2.5, 3 }, { 0.7, 0.25, 0.3 })
		local splash = Spray("rbxassetid://135055993572460", 16, NumberRange.new(1, 3), 40, NumberRange.new(0.25, 0.4), { 2, 3.4, 4.5 }, { 0.3, 0.4, 0.6 })
		splash.Orientation = Enum.ParticleOrientation.FacingCameraWorldUp
		splash.Rotation, splash.Acceleration = NumberRange.new(0), Vector3.zero
		Sound(9120502958, at, 1.2)
		local spray = Sound(9120591870, at, 0.8, true)
		task.delay(GUSH, function()
			for _, each in sprays do each.Enabled = false end
			TweenService:Create(spray, TweenInfo.new(1.5), { Volume = 0 }):Play()
		end)
	end,
}

local fallen: { Instance } = {}

local function Leave(thing: Instance, parts: { BasePart })
	table.insert(fallen, thing)
	if #fallen > MOST then table.remove(fallen, 1):Destroy() end
	task.delay(LAST, function()
		for _, part in parts do TweenService:Create(part, TweenInfo.new(FADE), { Transparency = 1 }):Play() end
		task.wait(FADE)
		local i = table.find(fallen, thing)
		if i then table.remove(fallen, i) end
		thing:Destroy()
	end)
end


local function Spill(model: BasePart, count: number, foot: Vector3, tall: number, velocity: Vector3)
	local pile, parts = Instance.new("Folder"), {}
	local speed = velocity.Magnitude
	local way = if speed > 0.1 then velocity.Unit else Vector3.xAxis
	local side = way:Cross(Vector3.yAxis)
	for i = 1, count do
		local part = model:Clone()
		part.CollisionGroup, part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery = "PropDebris", false, true, false, false
		part.CFrame = CFrame.new(foot + Vector3.yAxis * tall * (i - 0.5) / count) * CFrame.Angles(0, random:NextNumber(0, 6), 0) * CFrame.Angles(math.pi / 2, 0, 0)
		local out = random:NextNumber(-0.45, 0.45)
		part.AssemblyLinearVelocity = (way + side * out) * speed * random:NextNumber(0.6, 1.15) + Vector3.yAxis * random:NextNumber(6, 12 + speed * 0.12)
		part.AssemblyAngularVelocity = side * -random:NextNumber(4, 12) + random:NextUnitVector() * 5
		part.Parent = pile
		table.insert(parts, part)
	end
	pile.Parent = folder
	Leave(pile, parts)
end

local function Fly(prop: Instance, velocity: Vector3)
	local kind = Breakables.KindOf(prop) :: Breakables.Prop
	local into = kind.Into
	local pieces = ReplicatedStorage:FindFirstChild("PropParts")
	local piece = into and pieces and pieces:FindFirstChild(into.Model)
	if into and piece and piece:IsA("BasePart") and prop:IsA("Model") then
		local frame, box = prop:GetBoundingBox()
		local foot = frame.Position - Vector3.yAxis * box.Y / 2
		Spill(piece, into.Count, foot, box.Y, velocity)
		Sound(Pick(SOUNDS[kind.Sound]), Spot(frame.Position, 6), math.clamp(velocity.Magnitude / 60, 0.6, 1.5))
		return
	end
	local copy = prop:Clone()
	CollectionService:RemoveTag(copy, Breakables.PROP_TAG)
	local parts: { BasePart } = {}
	for _, thing in { copy, table.unpack(copy:GetDescendants()) } do
		if thing:IsA("BasePart") then table.insert(parts, thing) elseif thing:IsA("Light") then thing.Enabled = false end
	end
	local centre: Vector3, size: Vector3
	if prop:IsA("Model") then
		local frame, box = prop:GetBoundingBox()
		centre, size = frame.Position, box
	else
		centre, size = (prop :: BasePart).Position, (prop :: BasePart).Size
	end
	if #parts == 0 then copy:Destroy() return end
	local root = parts[1]
	for _, part in parts do
		if part.Size.X * part.Size.Y * part.Size.Z > root.Size.X * root.Size.Y * root.Size.Z then root = part end
	end
	for _, part in parts do
		part.CollisionGroup = "PropDebris"
		part.CanCollide, part.CanTouch = true, false
		if part ~= root then
			local weld = Instance.new("WeldConstraint")
			weld.Part0, weld.Part1 = root, part
			weld.Parent = root
		end
	end
	for _, part in parts do part.Anchored = false end
	copy.Parent = folder


	local speed = velocity.Magnitude
	local way = if speed > 0.1 then velocity.Unit else Vector3.xAxis
	local tall = size.Y > 7
	root.AssemblyLinearVelocity = way * speed * (if tall then 0.65 else random:NextNumber(0.9, 1.15)) + Vector3.yAxis * math.clamp(speed * (if tall then 0.12 else 0.3), 4, 30)
	local over = Vector3.yAxis:Cross(way)
	root.AssemblyAngularVelocity = if tall then -over * math.clamp(speed / size.Y, 1, 4) else over * random:NextNumber(3, 9) + random:NextUnitVector() * 4

	local at = Spot(centre, 6)
	Sound(Pick(SOUNDS[kind.Sound]), at, math.clamp(speed / 60, 0.6, 1.5))
	if kind.Bits then BITS[kind.Bits](Vector3.new(centre.X, centre.Y - size.Y / 2 + math.min(size.Y / 2, 2), centre.Z), velocity) end

	Leave(copy, parts)
end

local homes: { [Instance]: { At: Instance } } = {}
local function Smash(prop: Instance, velocity: Vector3)
	if not prop:IsDescendantOf(workspace) then return end
	if ((prop :: PVInstance):GetPivot().Position - workspace.CurrentCamera.CFrame.Position).Magnitude < RANGE then Fly(prop, velocity) end
	local home = { At = prop.Parent :: Instance }
	homes[prop] = home
	prop.Parent = nil
	task.delay(30, function()
		if homes[prop] == home then homes[prop] = nil end
	end)
end

remote.OnClientEvent:Connect(function(prop: Instance?, velocity: Vector3?)
	if not prop then return end
	if velocity then
		Smash(prop, velocity)
	elseif homes[prop] then
		prop.Parent = homes[prop].At
		homes[prop] = nil
	end
end)


local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Include
local grid = NearGrid.new(60)
local function Know(prop: Instance)
	if prop:IsA("PVInstance") then grid:Put(prop, prop:GetPivot().Position) end
end
CollectionService:GetInstanceAddedSignal(Breakables.PROP_TAG):Connect(Know)
CollectionService:GetInstanceRemovedSignal(Breakables.PROP_TAG):Connect(function(prop) grid:Take(prop) end)
for _, prop in CollectionService:GetTagged(Breakables.PROP_TAG) do Know(prop) end

local function PropOf(part: Instance?): Instance?
	local thing: Instance? = part
	while thing do
		if CollectionService:HasTag(thing, Breakables.PROP_TAG) then return thing end
		thing = thing.Parent
	end
	return nil
end

local driven: any = {}
RunService.PreSimulation:Connect(function(dt)
	local humanoid = player.Character and player.Character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or seat.Name ~= "DriverSeat" then return end
	local velocity = seat.AssemblyLinearVelocity
	local speed = velocity.Magnitude
	if speed < 8 then return end
	if driven.Seat ~= seat then
		local car = seat:FindFirstAncestorWhichIsA("Model")
		while car and car.Parent ~= SpawnedCars do car = car:FindFirstAncestorWhichIsA("Model") end
		local chassis = car and car:FindFirstChild("Chassis", true)
		if not car or not chassis or not chassis:IsA("BasePart") then return end
		driven = { Seat = seat, Car = car, Chassis = chassis, Shell = car:FindFirstChild("Main_Shell", true) }
	end
	local car, chassis, shell = driven.Car, driven.Chassis, driven.Shell
	local light = car:GetAttribute("Bike") or car:GetAttribute("Bicycle")
	local size = if shell and shell:IsA("BasePart") then shell.Size else chassis.Size
	local long, wide = math.max(size.X, size.Z), math.min(size.X, size.Z)
	local way = velocity.Unit

	local frame = CFrame.lookAlong(chassis.Position + Vector3.yAxis * 0.2, way)
	local reach = long / 2 + 1 + speed * math.max(dt, 1 / 60) * 2.5
	local near, other = grid:Near(chassis.Position)
	if other then params.FilterDescendantsInstances = near end
	if #near == 0 then return end
	for _ = 1, 6 do
		local hit = workspace:Blockcast(frame, Vector3.new(if light then 2 else wide, 4, 0.4), way * reach, params)
		local prop = hit and PropOf(hit.Instance)
		local kind = prop and Breakables.KindOf(prop)
		if not prop or not kind or speed < kind.Speed or (kind.Heavy and light) then return end
		remote:FireServer(prop)
		Smash(prop, velocity)
		if kind.Keep < 1 then chassis.AssemblyLinearVelocity *= kind.Keep end
	end
end)
