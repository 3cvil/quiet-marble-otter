




local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage:WaitForChild("Client")
local Breakables = require(ReplicatedStorage:WaitForChild("Breakables"))
local CarDents = require(Client:WaitForChild("CarDents"))
local CarFire = require(Client:WaitForChild("CarFire"))
local CarMended = require(Client:WaitForChild("CarMended"))
local CarRumble = require(Client:WaitForChild("CarRumble"))
local CarSense = require(Client:WaitForChild("CarSense"))
local CarState = require(Client:WaitForChild("CarState"))
local Shards = require(Client:WaitForChild("Shards"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local SpawnedCars = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars")

local RANGE = 260
local HARD = 68
local BIG = 0.5
local SPARKS_FROM = 0.3
local AGAIN = 0.35
local OWN_FROM = 12
local SETTLED, SETTLED_MOST = 0.012, 0.06

local ANSWERED = 2
local JUMPED, JUMP_SPEED = 8, 200
local PUT_FOR = 1

local KNOCKS = { { 1897654568, 0.5 }, { 131532443217895, 0.8 }, { 9116673944, 0.45 }, { 9116673678, 0.45 } }
local CRASHES = { { 7340406573, 1 }, { 7340406427, 1.1 }, { 7340406603, 1 }, { 7340406550, 1 }, { 7340406466, 1.1 }, { 7340406517, 1 }, { 7340406496, 1 } }
local WRECKING = { { 9116546594, 1 }, { 9116546968, 1 }, { 9116546326, 1 }, { 9116547037, 1 } }
local BURSTS = { 9116495758, 9116495722, 9116495977 }
local BANG = 140562715692021
local TRIM = { Color3.fromRGB(28, 28, 30), Color3.fromRGB(70, 72, 76) }

local function Play(at: Attachment, id: string, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = id, volume, speed * (0.92 + math.random() * 0.16)
	sound.RollOffMinDistance, sound.RollOffMaxDistance = 18, 400
	sound.Parent = at
	sound:Play()
end

local lastPick = {}
local function PlayOne(at: Attachment, set, volume: number, speed: number)
	local i = math.random(#set)
	if i == lastPick[set] then i = i % #set + 1 end
	lastPick[set] = i
	Play(at, "rbxassetid://" .. set[i][1], volume * set[i][2], speed)
end


local function HitPoint(shell: BasePart, way: Vector3): Vector3
	local cf, half = shell.CFrame, shell.Size / 2
	local reach = math.abs(way:Dot(cf.XVector)) * half.X + math.abs(way:Dot(cf.YVector)) * half.Y + math.abs(way:Dot(cf.ZVector)) * half.Z
	return shell.Position + way * reach * 0.95
end

local function Fly(at: Attachment, force: number)
	local amount = force * PlayerSettings.Get("Particles")
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Enabled = false
	sparks.Lifetime, sparks.Speed = NumberRange.new(0.2, 0.6), NumberRange.new(12, 34)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Acceleration, sparks.Drag = Vector3.new(0, -50, 0), 1
	sparks.Orientation, sparks.Squash = Enum.ParticleOrientation.VelocityParallel, NumberSequence.new(1.5)
	sparks.Size = NumberSequence.new(0.35, 0)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 214, 140), Color3.fromRGB(255, 120, 40))
	sparks.LightEmission, sparks.Brightness = 1, 2
	sparks.Parent = at
	sparks:Emit(math.floor(34 * amount))
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Enabled = false
	dust.Lifetime, dust.Speed, dust.SpreadAngle = NumberRange.new(0.5, 1.4), NumberRange.new(2, 9), Vector2.new(180, 180)
	dust.Rotation, dust.RotSpeed, dust.Drag, dust.LightInfluence = NumberRange.new(0, 360), NumberRange.new(-40, 40), 3, 1
	dust.Size, dust.Transparency = NumberSequence.new(1, 5), NumberSequence.new(0.6, 1)
	dust.Color = ColorSequence.new(Color3.fromRGB(150, 146, 140))
	dust.Parent = at
	dust:Emit(math.floor(12 * amount))
end


local function Force(hit: Vector3): number
	return math.clamp(hit.Magnitude / HARD, 0.2, 1)
end


local function Crash(car: Model, seat: BasePart, hit: Vector3)
	local shell = car:FindFirstChild("Main_Shell", true) or seat
	if not (hit.Magnitude >= 1) or not shell:IsA("BasePart") then return end
	if (seat.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > RANGE then return end
	local flat = Vector3.new(hit.X, 0, hit.Z)
	local landing = math.abs(hit.Y) > flat.Magnitude
	local force = if landing then math.min(Force(hit), BIG - 0.05) else Force(hit)
	local way = seat.CFrame:VectorToWorldSpace(if flat.Magnitude > 1 and not landing then flat.Unit else hit.Unit)
	local point = HitPoint(shell, way)
	local glass = car:GetAttribute("SmashedHead") or car:GetAttribute("SmashedTail")
	local s = CarSense.Read(car)
	if s and s.Riding then CarRumble.Crash(force) end

	local at = Instance.new("Attachment")
	at.WorldPosition = point
	at.Parent = workspace.Terrain
	Debris:AddItem(at, 4)
	if force > SPARKS_FROM then Fly(at, force) end

	if force < BIG then
		PlayOne(at, KNOCKS, 0.5 + force * 1.6, 1.1 - force * 0.3)
		return
	end
	PlayOne(at, CRASHES, 1 + force * 2, 1.15 - force * 0.3)
	PlayOne(at, KNOCKS, force, 0.75)
	if force > 0.7 then PlayOne(at, WRECKING, force * 1.4, 1.05) end
	if glass then Play(at, Breakables.Sounds.BigWindow, 0.6 + force, 1.1) end


	local looks: { { any } } = { { shell.Color, Enum.Material.SmoothPlastic, 0 }, { TRIM[math.random(#TRIM)], Enum.Material.SmoothPlastic, 0 } }
	if glass then table.insert(looks, { Color3.fromRGB(225, 232, 238), Enum.Material.Glass, 0.35 }) end
	Shards.Throw(point - way * 0.5, way, force, math.floor((6 + 12 * force) * PlayerSettings.Get("Particles")), looks, SpawnedCars)
end

local function Puff(at: Attachment, texture: string, count: number, setup: (ParticleEmitter) -> ())
	local emitter = Instance.new("ParticleEmitter")
	emitter.Texture = texture
	emitter.Enabled = false
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Rotation, emitter.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-60, 60)
	setup(emitter)
	emitter.Parent = at
	emitter:Emit(count)
end


local function Burst(car: Model, hub: BasePart, out: Vector3)
	if (hub.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > RANGE then return end
	local amount = PlayerSettings.Get("Particles") * CarSense.Quality()
	local at = Instance.new("Attachment")
	at.Name = "Burst"
	at.Parent = hub
	Debris:AddItem(at, 4)
	Play(at, "rbxassetid://" .. BURSTS[math.random(#BURSTS)], 1.6, 1.35)
	local seen = CarSense.Read(car)
	if not seen or not seen.Heard then Play(at, "rbxassetid://" .. BANG, 2.2, 0.62) end
	Puff(at, "rbxasset://textures/particles/smoke_main.dds", math.ceil(20 * amount), function(p)
		p.Lifetime, p.Speed = NumberRange.new(0.2, 0.5), NumberRange.new(10, 24)
		p.Size, p.Transparency = NumberSequence.new(0.5, 3), NumberSequence.new(0.35, 1)
		p.Color, p.Drag = ColorSequence.new(Color3.fromRGB(226, 224, 220)), 6
	end)
	Puff(at, "rbxasset://textures/particles/smoke_main.dds", math.ceil(14 * amount), function(p)
		p.Lifetime, p.Speed = NumberRange.new(0.7, 1.6), NumberRange.new(3, 9)
		p.Size, p.Transparency = NumberSequence.new(0.8, 4.5), NumberSequence.new(0.5, 1)
		p.Color, p.Drag, p.LightInfluence = ColorSequence.new(Color3.fromRGB(150, 145, 138)), 4, 1
	end)
	Shards.Rubber(hub.Position + out * 0.5, out, 1, math.ceil(16 * amount), SpawnedCars, 1.9)
end


local done: { [Instance]: { At: number, Force: number, Own: boolean, Glass: boolean } } = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New() :: any

local knockedAt = 0
local knocks: { Car: Model, From: number, Last: number, Sum: Vector3 }? = nil
local putAt, place, placeOf = -math.huge, Vector3.zero, nil :: Model?
RunService.Heartbeat:Connect(function(dt)
	local now = os.clock()
	local driven = CarState.Car
	local seen = driven and CarSense.Read(driven)
	if seen then
		local at = seen.Chassis.Position
		if placeOf == driven and (at - place).Magnitude > JUMPED + JUMP_SPEED * dt then putAt = now end
		place, placeOf = at, driven
	else
		placeOf = nil
	end
	if now - putAt < PUT_FOR then
		knockedAt, knocks = CarState.KnockAt, nil
	elseif driven and CarState.KnockAt ~= knockedAt then
		knockedAt = CarState.KnockAt
		if not knocks or knocks.Car ~= driven then knocks = { Car = driven, From = now, Last = now, Sum = Vector3.zero } end
		local all = knocks :: any
		all.Last = now
		all.Sum += CarState.KnockWay * CarState.Knock * Vector3.new(1, 0, 1)
	end
	if not knocks or (dt < 0.03 and now - knocks.Last < SETTLED and now - knocks.From < SETTLED_MOST) then return end
	local car, lost = knocks.Car, -knocks.Sum
	knocks = nil
	local seat = car:FindFirstChild("DriverSeat", true)
	local before = done[car]
	if not (lost.Magnitude >= OWN_FROM) or not seat or not seat:IsA("BasePart") then return end
	local hit = seat.CFrame:VectorToObjectSpace(lost)
	if before and now - before.At < AGAIN and Force(hit) < before.Force + 0.25 then return end
	local broken = car:GetAttribute("SmashedHead") or car:GetAttribute("SmashedTail")
	done[car] = { At = now, Force = Force(hit), Own = true, Glass = broken ~= nil }
	CarDents.Knock(car, lost)
	Crash(car, seat, hit)
end)

local function Watch(car: Instance)
	if not car:IsA("Model") then return end
	CarFire.Watch(car)
	CarMended.Watch(car)
	local gone: { [string]: boolean } = {}
	local function Look(show: boolean)
		local rig = car:FindFirstChild("Car Rig")
		local wheels, chassis = rig and rig:FindFirstChild("Wheels"), rig and rig:FindFirstChild("Chassis")
		if not wheels or not chassis then return end
		for _, wheel in wheels:GetChildren() do
			local hub, flat = wheel:FindFirstChild("Wheel"), wheel:GetAttribute("Flat") == true
			local new = flat and not gone[wheel.Name]
			gone[wheel.Name] = flat
			if not (show and new and hub and hub:IsA("BasePart")) or (car:GetAttribute("Bike") and wheel.Name:sub(-1) == "R") then continue end
			Burst(car, hub, chassis.CFrame.RightVector * (if wheel.Name:sub(-1) == "L" then -1 else 1))
		end
	end
	Look(false)
	car:GetAttributeChangedSignal("Flats"):Connect(function() Look(true) end)
	car:GetAttributeChangedSignal("CrashHit"):Connect(function()
		local hit = car:GetAttribute("CrashHit")
		local seat = car:FindFirstChild("DriverSeat", true)
		if typeof(hit) ~= "Vector3" or not seat or not seat:IsA("BasePart") then return end
		local now, before = os.clock(), done[car]
		if CarState.Car == car and (now - putAt < PUT_FOR or math.abs(hit.Y) > (hit * Vector3.new(1, 0, 1)).Magnitude) then return end
		if before and now - before.At < (if before.Own then ANSWERED else AGAIN) and Force(hit) < before.Force + 0.25 then

			if before.Own and not before.Glass and (car:GetAttribute("SmashedHead") or car:GetAttribute("SmashedTail")) then
				local at = Instance.new("Attachment")
				at.Parent = seat
				Debris:AddItem(at, 3)
				Play(at, Breakables.Sounds.BigWindow, 0.6 + before.Force, 1.1)
				before.Glass = true
			end
			return
		end
		done[car] = { At = now, Force = Force(hit), Own = false, Glass = true }
		Crash(car, seat, hit)
	end)
end
SpawnedCars.ChildAdded:Connect(Watch)
for _, car in SpawnedCars:GetChildren() do Watch(car) end
