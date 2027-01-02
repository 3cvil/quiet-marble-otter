




local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local CarSense = require(script.Parent:WaitForChild("CarSense"))
local Doppler = require(script.Parent:WaitForChild("Doppler"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local CarTyreFX = {}

local GREY = Color3.fromRGB(205, 205, 205)
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local HEAT_UP, HEAT_DOWN = 0.9, 0.45
local WISP_RATE, CLOUD_RATE, SPRAY_RATE = 34, 22, 40
local MARK = 0.21
local MARK_LASTS, MARK_LASTS_LESS = 12, 5
local LIFT = 0.07
local JUMPED = 10
local NARROWS = 3
local STEP = 0.22

local Material = Enum.Material
local SOFT = { [Material.Grass] = true, [Material.LeafyGrass] = true, [Material.Ground] = true, [Material.Mud] = true, [Material.Sand] = true, [Material.Pebble] = true, [Material.Salt] = true }
local SNOW = { [Material.Snow] = true, [Material.Glacier] = true, [Material.Ice] = true }
function CarTyreFX.Ground(material: Enum.Material): string
	return if SNOW[material] then "Snow" elseif SOFT[material] then "Soft" else "Hard"
end

local MARKS = {
	Hard = { Color = Color3.fromRGB(16, 16, 17), Clear = 0.32 },
	Soft = { Color = Color3.fromRGB(52, 41, 30), Clear = 0.45 },
	Snow = { Color = Color3.fromRGB(118, 124, 134), Clear = 0.4 },
}




local SOUNDS = {
	Squeal = { Id = 109487442763183, Volume = 0.5 },
	Scrub = { Id = 15548500836, Volume = 1.1, From = 0.2, To = 5.4 },
	Loose = { Id = 86441459072083, Volume = 1.2 },
}
local FAR = 180


local group = Instance.new("SoundGroup")
group.Name, group.Volume, group.Parent = "CarTyres", 1, SoundService
CarTyreFX.Group = group



type Kit = {
	At: Attachment, A: Attachment, B: Attachment,
	Marks: { [string]: Trail }, Wisp: ParticleEmitter, Cloud: ParticleEmitter, Spray: ParticleEmitter?,
	Heat: number, On: boolean, Wide: number, Kind: string, Last: Vector3?, Tint: Color3?, SprayTint: Color3?,
}
type Set = { Kits: { Kit? }, Sounds: { [string]: Sound }, Rays: RaycastParams, Quiet: boolean, Bend: Doppler.Bend }
local sets: { [CarSense.Seen]: Set } = setmetatable({}, { __mode = "k" }) :: any

local function Steps(list: { { number } }): NumberSequence
	local keys = {}
	for i, key in list do keys[i] = NumberSequenceKeypoint.new(key[1], key[2], key[3] or 0) end
	return NumberSequence.new(keys)
end

local function Smoke(at: Attachment, name: string): ParticleEmitter
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name, smoke.Texture, smoke.Rate = name, SMOKE_TEXTURE, 0
	smoke.EmissionDirection = Enum.NormalId.Top
	smoke.Rotation, smoke.RotSpeed = NumberRange.new(0, 360), NumberRange.new(-35, 35)
	smoke.LightInfluence = 1
	return smoke
end

local function NewKit(chassis: BasePart): Kit
	local function Attach(name: string): Attachment
		local at = Instance.new("Attachment")
		at.Name, at.Parent = name, chassis
		return at
	end
	local at, a, b = Attach("TyreContact"), Attach("SkidA"), Attach("SkidB")

	local wisp = Smoke(at, "Wisp")
	wisp.Lifetime, wisp.Speed, wisp.SpreadAngle = NumberRange.new(0.7, 1.3), NumberRange.new(2, 6), Vector2.new(65, 65)
	wisp.Drag, wisp.Acceleration = 2.5, Vector3.new(0, 1.5, 0)
	wisp.Size = Steps({ { 0, 1, 0.3 }, { 1, 4.5, 1 } })
	wisp.Transparency = Steps({ { 0, 0.55 }, { 0.3, 0.7 }, { 1, 1 } })
	wisp.Parent = at

	local cloud = Smoke(at, "Cloud")
	cloud.Lifetime, cloud.Speed, cloud.SpreadAngle = NumberRange.new(2.4, 4.2), NumberRange.new(2, 7), Vector2.new(75, 75)
	cloud.Drag, cloud.Acceleration = 1.6, Vector3.new(0.6, 1.1, 0.3)
	cloud.VelocityInheritance = 0.12
	cloud.Size = Steps({ { 0, 2, 0.5 }, { 0.25, 6, 1.5 }, { 1, 13, 3 } })
	cloud.Transparency = Steps({ { 0, 0.72 }, { 0.12, 0.55 }, { 0.5, 0.78 }, { 1, 1 } })
	cloud.Parent = at
	return { At = at, A = a, B = b, Marks = {}, Wisp = wisp, Cloud = cloud, Heat = 0, On = false, Wide = 0, Kind = "" }
end

local function Mark(kit: Kit, kind: string): Trail
	local trail = kit.Marks[kind]
	if not trail then
		local look = MARKS[kind]
		trail = Instance.new("Trail")
		trail.Name, trail.Enabled = "Skid" .. kind, false
		trail.Attachment0, trail.Attachment1 = kit.A, kit.B
		trail.Color = ColorSequence.new(look.Color)
		trail.Transparency = Steps({ { 0, look.Clear }, { 0.7, look.Clear + 0.12 }, { 1, 1 } })
		trail.Lifetime = if CarSense.Quality() < 1 then MARK_LASTS_LESS else MARK_LASTS
		trail.MinLength, trail.LightInfluence, trail.FaceCamera = 0.3, 1, false
		trail.Parent = kit.A
		kit.Marks[kind] = trail
	end
	return trail
end

local function Spray(kit: Kit): ParticleEmitter
	local spray = kit.Spray
	if not spray then
		spray = Smoke(kit.At, "Spray")
		spray.Lifetime, spray.Speed, spray.SpreadAngle = NumberRange.new(0.5, 1.1), NumberRange.new(5, 14), Vector2.new(40, 40)
		spray.Drag, spray.Acceleration = 2, Vector3.new(0, -14, 0)
		spray.VelocityInheritance = 0.15
		spray.Size = Steps({ { 0, 0.7, 0.3 }, { 1, 4, 1.2 } })
		spray.Transparency = Steps({ { 0, 0.35 }, { 0.4, 0.6 }, { 1, 1 } })
		spray.Parent = kit.At
		kit.Spray = spray
	end
	return spray :: ParticleEmitter
end

local function Lift(kit: Kit)
	if not kit.On then return end
	kit.On, kit.Wide, kit.Last = false, 0, nil
	for _, trail in kit.Marks do trail.Enabled = false end
	if kit.Spray then kit.Spray.Rate = 0 end
	kit.Wisp.Rate = 0
end



local function SetOf(s: CarSense.Seen): Set
	local set = sets[s]
	if not set then
		local rays = RaycastParams.new()
		rays.FilterType = Enum.RaycastFilterType.Exclude
		rays.FilterDescendantsInstances = { s.Car }
		set = { Kits = {}, Sounds = {}, Rays = rays, Quiet = true, Bend = Doppler.New() }
		sets[s] = set
	end
	return set
end

local function Sing(s: CarSense.Seen, set: Set, name: string, volume: number, pitch: number)
	local sound = set.Sounds[name]
	if not sound then
		if volume < 0.02 then return end
		sound = Instance.new("Sound")
		sound.Name, sound.SoundId, sound.Looped, sound.Volume = "Tyre" .. name, "rbxassetid://" .. SOUNDS[name].Id, true, 0
		sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 16, FAR
		sound.SoundGroup = group
		local what: any = SOUNDS[name]
		if what.From then sound.PlaybackRegionsEnabled, sound.LoopRegion = true, NumberRange.new(what.From, what.To) end
		sound.Parent = s.Chassis
		set.Sounds[name] = sound
	end
	if math.abs(sound.Volume - volume) > 0.01 then sound.Volume = volume end
	if math.abs(sound.PlaybackSpeed - pitch) > 0.004 then sound.PlaybackSpeed = pitch end
	local on = volume > 0.015
	if sound.Playing ~= on then
		if on then sound.TimePosition = math.random() * 2 end
		sound.Playing = on
	end
end

local levels: { [CarSense.Seen]: { Squeal: number, Scrub: number, Loose: number } } = setmetatable({}, { __mode = "k" }) :: any


function CarTyreFX.Step(s: CarSense.Seen, dt: number): number
	local set = SetOf(s)
	local amount = PlayerSettings.Get("Particles") * CarSense.Quality()
	local frame = s.Chassis.CFrame
	local worst, strain, loose = 0, 0, 0
	local smokeColour = s.Car:GetAttribute("TyreSmokeColor") or GREY
	for i, wheel in s.Wheels do
		local kit = set.Kits[i]
		local skid = wheel.Skid
		if wheel.Front and (s.Bike or not s.Full) or s.Bike and i == 4 then skid = 0 end
		if (s.Full or not wheel.Front) and not s.Wear.Wheels[i].Rim then strain = math.max(strain, wheel.Strain) end
		local hit: RaycastResult? = nil
		local hub = if s.Bike and i == 3 then (wheel.Hub.Position + s.Wheels[4].Hub.Position) / 2 else wheel.Hub.Position
		local ending = kit ~= nil and kit.On and s.Speed > 1
		if (skid > 0.05 or ending) and wheel.Touching ~= false then
			hit = Workspace:Raycast(hub, -frame.UpVector * (wheel.Radius + 0.6), set.Rays)
		end
		if kit and skid <= 0.05 and kit.Heat <= 0 and not kit.On then continue end
		if not kit then
			if not hit then continue end
			kit = NewKit(s.Chassis)
			set.Kits[i] = kit
		end
		local ground = if hit then CarTyreFX.Ground(hit.Material) else kit.Kind
		if hit and s.Wear.Wheels[i].Rim and ground == "Hard" then
			kit.Heat, kit.Cloud.Rate = 0, 0
			Lift(kit)
			continue
		end

		local burning = hit ~= nil and ground == "Hard" and skid > 0.05
		kit.Heat = math.clamp(kit.Heat + dt * (if burning then HEAT_UP * skid else -HEAT_DOWN), 0, 1)
		if not hit or hit.Normal.Y < 0.6 then
			kit.Cloud.Rate = 0
			Lift(kit)
			continue
		end
		worst = math.max(worst, skid)
		if ground ~= "Hard" then loose = math.max(loose, skid) end

		local going = wheel.Hub.AssemblyLinearVelocity
		going -= hit.Normal * going:Dot(hit.Normal)
		local way = if going.Magnitude > 3 then going.Unit else frame.LookVector
		local across = hit.Normal:Cross(way)
		local at = hit.Position + hit.Normal * LIFT
		local along = math.min(s.Speed * dt / NARROWS, 0.34)
		local full = if skid > 0.05 then math.min(0.5 + skid, s.Speed / 8, 1) else 0
		kit.Wide += math.clamp(full - kit.Wide, -along, along)
		if full == 0 and kit.Wide <= 0.02 then
			kit.Cloud.Rate = 0
			Lift(kit)
			continue
		end
		local width = across * wheel.Hub.Size.X * MARK * kit.Wide
		kit.At.Position = frame:PointToObjectSpace(at)
		kit.A.Position, kit.B.Position = frame:PointToObjectSpace(at + width), frame:PointToObjectSpace(at - width)


		local last = kit.Last
		local whole = true
		if last then
			local moved = at - last
			whole = math.abs(moved:Dot(hit.Normal)) < STEP and ground == kit.Kind
			if moved.Magnitude > JUMPED + s.Speed * dt * 3 then
				whole = false
				for _, trail in kit.Marks do trail:Clear() end
			end
		end
		if not whole then kit.Wide = 0 end
		kit.Last = at
		if ground ~= kit.Kind then
			local old = kit.Marks[kit.Kind]
			if old then old.Enabled = false end
			kit.Kind = ground
		end
		local mark = Mark(kit, ground)
		if mark.Enabled ~= whole then mark.Enabled = whole end
		kit.On = true

		if kit.Tint ~= smokeColour then
			kit.Tint = smokeColour
			local colour = ColorSequence.new(smokeColour)
			kit.Wisp.Color, kit.Cloud.Color = colour, colour
		end
		kit.Wisp.Rate = if burning then WISP_RATE * (0.25 + 0.75 * skid) * amount else 0
		kit.Cloud.Rate = if burning then CLOUD_RATE * kit.Heat * kit.Heat * skid * amount else 0
		if ground ~= "Hard" then
			local spray = Spray(kit)
			local tint = if ground == "Snow" then Color3.fromRGB(240, 244, 250) else hit.Instance.Color:Lerp(Color3.fromRGB(122, 104, 80), 0.6)
			if kit.SprayTint ~= tint then
				kit.SprayTint = tint
				spray.Color = ColorSequence.new(tint)
			end
			spray.Rate = SPRAY_RATE * skid * amount * math.clamp(s.Speed / 25, 0.4, 1)
		elseif kit.Spray then
			kit.Spray.Rate = 0
		end
	end


	local level = levels[s]
	if not level then
		if strain < 0.02 and worst == 0 then return worst end
		level = { Squeal = 0, Scrub = 0, Loose = 0 }
		levels[s] = level
	end
	local hard = 1 - loose
	local follow = math.min(dt * 10, 1)
	level.Squeal += (strain ^ 1.6 * hard - level.Squeal) * follow
	level.Scrub += (worst * hard - level.Scrub) * follow
	level.Loose += (loose - level.Loose) * follow
	local quick = math.clamp(s.Speed / 70, 0, 1)
	local passing = Doppler.Step(set.Bend, s.Chassis, dt)
	Sing(s, set, "Squeal", SOUNDS.Squeal.Volume * level.Squeal, (0.86 + 0.16 * strain + 0.08 * quick) * passing)
	local rest = if s.Full then 1 else 0
	Sing(s, set, "Scrub", SOUNDS.Scrub.Volume * level.Scrub * rest, (0.8 + 0.3 * quick) * passing)
	Sing(s, set, "Loose", SOUNDS.Loose.Volume * level.Loose * rest, (0.75 + 0.35 * quick) * passing)
	set.Quiet = false
	return worst
end


function CarTyreFX.Stop(s: CarSense.Seen)
	local set = sets[s]
	if not set or set.Quiet then return end
	set.Quiet = true
	for _, kit in set.Kits do
		kit.Heat = 0
		kit.Cloud.Rate = 0
		Lift(kit)
	end
	for _, sound in set.Sounds do sound.Playing, sound.Volume = false, 0 end
	levels[s] = nil
end

return CarTyreFX
