


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = script.Parent
local CarExhaust = require(Client:WaitForChild("CarExhaust"))
local CarRumble = require(Client:WaitForChild("CarRumble"))
local CarSense = require(Client:WaitForChild("CarSense"))
local CarState = require(Client:WaitForChild("CarState"))
local CarTyreFX = require(Client:WaitForChild("CarTyreFX"))
local CarWear = require(Client:WaitForChild("CarWear"))
local Shards = require(Client:WaitForChild("Shards"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local CarWearFX = {}

local BANG = { Id = 140562715692021, Volume = 2.4, Speed = 0.62 }
local THUMP = { Id = 9113819689, Volume = 1.7 }
local SCRAPE = { Id = 9116892712, Volume = 1.1, From = 0.9, To = 6.4 }
local THUMP_GAP = 0.09
local FROM = 7
local FAST = 70
local SPARKS, SPARKS_FAR = 420, 90
local SCRATCH = 0.07
local SCRATCH_LASTS, SCRATCH_LASTS_LESS = 14, 6
local LIFT = 0.08
local JUMPED = 10
local WOBBLE = math.rad(7)
local FLOPS = 0.4
local SHEDS = 0.3
local STRIPS = 9
local COUGH = 0.7
local BACKFIRE = 1.8

type Rim = { At: Attachment, A: Attachment, B: Attachment, Sparks: ParticleEmitter, Scratch: Trail, Light: PointLight, Last: Vector3?, On: boolean }
type Joint = { Old: WeldConstraint, New: Weld, Offset: CFrame }
type Set = {
	Rims: { Rim? }, Was: { boolean }, Bare: { boolean }, Turned: { number }, Bent: { number }, Joints: { { Joint } },
	Thumps: { Sound }, Next: number, ThumpAt: number, Scrape: Sound?, Bang: Sound?, Rays: RaycastParams,
	Feel: CarWear.Feel, Missed: number, Quiet: boolean, Left: boolean,
}
local sets: { [CarSense.Seen]: Set } = setmetatable({}, { __mode = "k" }) :: any

local function SetOf(s: CarSense.Seen): Set
	local set = sets[s]
	if not set then
		local rays = RaycastParams.new()
		rays.FilterType = Enum.RaycastFilterType.Exclude
		rays.FilterDescendantsInstances = { s.Car }
		local was, bare = {}, {}
		for i, wheel in s.Wear.Wheels do was[i], bare[i] = wheel.Flat, wheel.Rim end
		set = {
			Rims = {}, Was = was, Bare = bare, Turned = { 0, 0, 0, 0 }, Bent = { 0, 0, 0, 0 }, Joints = {}, Thumps = {}, Next = 1, ThumpAt = 0,
			Rays = rays, Feel = CarWear.NewFeel(), Missed = 0, Quiet = true, Left = false,
		}
		sets[s] = set
	end
	return set
end

local function Sounds(parent: Instance, name: string, id: number, near: number): Sound
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId = name, "rbxassetid://" .. id
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, near, 220
	sound.SoundGroup, sound.Parent = CarTyreFX.Group, parent
	return sound
end



local function NewRim(chassis: BasePart): Rim
	local function Attach(name: string): Attachment
		local at = Instance.new("Attachment")
		at.Name, at.Parent = name, chassis
		return at
	end
	local at, a, b = Attach("RimContact"), Attach("ScratchA"), Attach("ScratchB")
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name, sparks.Texture, sparks.Rate = "RimSparks", "rbxasset://textures/particles/sparkles_main.dds", 0
	sparks.EmissionDirection, sparks.SpreadAngle = Enum.NormalId.Front, Vector2.new(14, 14)
	sparks.Lifetime, sparks.Speed = NumberRange.new(0.12, 0.5), NumberRange.new(8, 30)
	sparks.Acceleration, sparks.Drag = Vector3.new(0, -70, 0), 1
	sparks.VelocityInheritance = 0.5
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Size, sparks.Squash = NumberSequence.new(0.34, 0.05), NumberSequence.new(1.6)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 232, 178), Color3.fromRGB(255, 122, 36))
	sparks.LightEmission, sparks.LightInfluence, sparks.Brightness = 1, 0, 6
	sparks.Parent = at
	local scratch = Instance.new("Trail")
	scratch.Name, scratch.Enabled = "RimScratch", false
	scratch.Attachment0, scratch.Attachment1 = a, b
	scratch.Color = ColorSequence.new(Color3.fromRGB(150, 149, 146))
	scratch.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.7, 0.72), NumberSequenceKeypoint.new(1, 1) })
	scratch.Lifetime = if CarSense.Quality() < 1 then SCRATCH_LASTS_LESS else SCRATCH_LASTS
	scratch.MinLength, scratch.LightInfluence, scratch.FaceCamera = 0.6, 1, false
	scratch.Parent = a
	local light = Instance.new("PointLight")
	light.Name, light.Color, light.Range, light.Brightness, light.Shadows, light.Enabled = "RimLight", Color3.fromRGB(255, 160, 70), 9, 2, false, false
	light.Parent = at
	return { At = at, A = a, B = b, Sparks = sparks, Scratch = scratch, Light = light, Last = nil, On = false }
end

local function Lift(rim: Rim)
	if not rim.On then return end
	rim.On, rim.Last = false, nil
	rim.Sparks.Rate, rim.Scratch.Enabled, rim.Light.Enabled = 0, false, false
end


local function Grind(s: CarSense.Seen, set: Set, i: number, dt: number, amount: number): (number, boolean)
	local wheel, rim = s.Wheels[i], set.Rims[i]
	local going = wheel.Hub.AssemblyLinearVelocity
	local hit = if going.Magnitude > FROM and wheel.Touching ~= false then Workspace:Raycast(wheel.Hub.Position, -s.Chassis.CFrame.UpVector * (wheel.Radius + 0.6), set.Rays) else nil
	if not hit or hit.Normal.Y < 0.6 then
		if rim then Lift(rim) end
		return 0, false
	end
	local hard = CarTyreFX.Ground(hit.Material) == "Hard"
	local kit = rim or NewRim(s.Chassis)
	set.Rims[i], kit.On = kit, true
	local frame = s.Chassis.CFrame
	going -= hit.Normal * going:Dot(hit.Normal)
	local way = if going.Magnitude > 0.1 then going.Unit else frame.LookVector
	local across, at = hit.Normal:Cross(way) * SCRATCH, hit.Position + hit.Normal * LIFT
	local out = (wheel.Hub.Position - s.Chassis.Position):Dot(frame.RightVector)
	kit.At.CFrame = frame:ToObjectSpace(CFrame.lookAlong(at, (hit.Normal * 0.35 - way + frame.RightVector * 0.16 * math.sign(out)).Unit))
	kit.A.Position, kit.B.Position = frame:PointToObjectSpace(at + across), frame:PointToObjectSpace(at - across)
	local last = kit.Last
	local whole = hard
	if last then
		local moved = at - last
		if math.abs(moved:Dot(hit.Normal)) > 0.22 then whole = false end
		if moved.Magnitude > JUMPED + s.Speed * dt * 3 then
			whole = false
			kit.Scratch:Clear()
		end
	end
	kit.Last = at
	if kit.Scratch.Enabled ~= whole then kit.Scratch.Enabled = whole end
	local fast = math.clamp((going.Magnitude - FROM) / (FAST - FROM), 0.08, 1)
	kit.Sparks.Rate = if hard then (if s.Full then SPARKS else SPARKS_FAR) * fast * amount else 0
	local lit = hard and s.Full and amount >= 1
	if kit.Light.Enabled ~= lit then kit.Light.Enabled = lit end
	if lit then kit.Light.Brightness = fast * (0.8 + 1.8 * math.random()) end
	return fast, hard
end

local function Scrape(s: CarSense.Seen, set: Set, loud: number, hard: boolean)
	local sound = set.Scrape
	if not sound then
		if loud <= 0 then return end
		sound = Sounds(s.Chassis, "RimScrape", SCRAPE.Id, 14)
		sound.Looped, sound.Volume = true, 0
		sound.PlaybackRegionsEnabled, sound.LoopRegion = true, NumberRange.new(SCRAPE.From, SCRAPE.To)
		set.Scrape = sound
	end
	local fast = math.clamp(s.Speed / FAST, 0, 1)
	local want = SCRAPE.Volume * loud * (if hard then 1 else 0.3)
	sound.Volume += (want - sound.Volume) * 0.4
	sound.PlaybackSpeed = (if hard then 0.7 else 0.5) + 0.55 * fast
	local on = want > 0 or sound.Volume > 0.02
	if sound.Playing ~= on then sound.Playing = on end
end




local function Tilt(s: CarSense.Seen, set: Set, i: number, bent: number)
	if math.abs(bent - set.Bent[i]) < 0.005 then return end
	set.Bent[i] = bent
	local hub = s.Wheels[i].Hub
	local joints = set.Joints[i]
	if not joints then
		joints = {}
		set.Joints[i] = joints
		for _, old in s.Car:GetDescendants() do
			if not old:IsA("WeldConstraint") or not old.Enabled then continue end
			local mesh = if old.Part0 == hub then old.Part1 elseif old.Part1 == hub then old.Part0 else nil
			if not mesh or not mesh:IsA("BasePart") or not mesh.Massless then continue end
			local offset = hub.CFrame:ToObjectSpace(mesh.CFrame)
			local new = Instance.new("Weld")
			new.Name, new.Part0, new.Part1, new.C0 = "BentWheel", hub, mesh, offset
			new.Parent = hub
			old.Enabled = false
			table.insert(joints, { Old = old, New = new, Offset = offset })
		end
	end
	local tilt = CFrame.Angles(0, WOBBLE * bent, 0)
	for _, joint in joints do
		if joint.New.Parent then joint.New.C0 = tilt * joint.Offset end
	end
end



local function Crooked(wheel: CarWear.Wheel): number return if wheel.Flat and not wheel.Rim then math.max(wheel.Bent, FLOPS) else wheel.Bent end


function CarWearFX.Step(s: CarSense.Seen, dt: number)
	local set = SetOf(s)
	if set.Left then
		set.Left = false
		for i, wheel in s.Wear.Wheels do
			set.Was[i], set.Bare[i] = wheel.Flat, wheel.Rim
			Tilt(s, set, i, Crooked(wheel))
		end
	end
	if not s.Worn and set.Quiet then return end
	local wear = s.Wear
	set.Quiet = false
	local amount = PlayerSettings.Get("Particles") * CarSense.Quality()
	local loud, hard = 0, false
	for i, wheel in wear.Wheels do
		if wheel.Flat and not set.Was[i] then
			local bang = set.Bang or Sounds(s.Chassis, "TyreBang", BANG.Id, 24)
			set.Bang = bang
			bang.Volume, bang.PlaybackSpeed, bang.TimePosition = BANG.Volume, BANG.Speed * (0.93 + 0.14 * math.random()), 0
			bang:Play()
			if s.Mine then CarRumble.Crash(0.5) end
		end
		if wheel.Rim and not set.Bare[i] then
			local hub = s.Wheels[i].Hub
			Shards.Rubber(hub.Position, s.Chassis.CFrame.LookVector * -1, 0.9, math.ceil(STRIPS * amount), s.Car.Parent or s.Car, 2.6)
		end
		set.Was[i], set.Bare[i] = wheel.Flat, wheel.Rim
		Tilt(s, set, i, Crooked(wheel))
		if wheel.Rim then
			local grinds, onHard = Grind(s, set, i, dt, amount)
			loud, hard = math.max(loud, grinds), hard or onHard
		else
			local rim = set.Rims[i]
			if rim then Lift(rim) end
		end
	end
	Scrape(s, set, loud, hard)


	local missed = 0
	if CarState.Car == s.Car then
		s.Missing = CarState.Missing
		missed = if s.Missing then 1 else 0
	elseif not s.Bike or s.Mine then
		local feel = set.Feel
		CarWear.Step(feel, wear, s.Along, if s.Pedal == "Gas" then 1 else 0, 0, 1.3, dt, math.random)
		s.Missing = feel.Miss > 0
		missed = if s.Missing then 1 else 0
	end
	if missed > set.Missed and s.Full and not s.Car:GetAttribute("Electric") then
		local tip = s.Chassis:FindFirstChild("ExhaustTip") :: Attachment?
		CarExhaust.Pop(tip, if math.random() < CarWear.Numbers.Backfire then BACKFIRE else COUGH)
		if s.Mine then CarRumble.Tick() end
	end
	set.Missed = missed
	if not s.Worn then CarWearFX.Stop(s) end
end


function CarWearFX.Turn(s: CarSense.Seen, dt: number)
	local set = sets[s]
	if not set or not s.Full or s.Wear.Flats == s.Wear.Rims or not (s.Speed > 3) then return end
	for i, wheel in s.Wear.Wheels do
		if not wheel.Flat or wheel.Rim or s.Wheels[i].Touching == false then continue end
		local turned = set.Turned[i] + s.Wheels[i].Hub.AssemblyAngularVelocity.Magnitude * dt / (2 * math.pi)
		if not (turned < 1e6) then turned = 0 end
		set.Turned[i] = turned % 1
		local now = os.clock()
		if turned < 1 or now - set.ThumpAt < THUMP_GAP then continue end
		set.ThumpAt = now
		local sound = set.Thumps[set.Next]
		if not sound then
			sound = Sounds(s.Chassis, "TyreThump", THUMP.Id, 12)
			set.Thumps[set.Next] = sound
		end
		set.Next = set.Next % 3 + 1
		local fast = math.clamp(s.Speed / FAST, 0, 1)
		sound.Volume, sound.PlaybackSpeed, sound.TimePosition = THUMP.Volume * (0.35 + 0.65 * fast), (0.85 + 0.35 * fast) * (0.95 + 0.1 * math.random()), 0
		sound:Play()
		if math.random() < SHEDS * PlayerSettings.Get("Particles") then
			Shards.Rubber(s.Wheels[i].Hub.Position - Vector3.yAxis * s.Wheels[i].Radius * 0.6, -s.Velocity.Unit, 0.3 + 0.4 * fast, 1, s.Car.Parent or s.Car, 1.3)
		end
		if s.Mine then CarRumble.Bump(0.25 + 0.3 * fast) end
	end
end


function CarWearFX.Stop(s: CarSense.Seen)
	local set = sets[s]
	if not set then return end
	set.Left = true
	if set.Quiet then return end
	set.Quiet, s.Missing = true, false
	for _, rim in set.Rims do Lift(rim :: Rim) end
	if set.Scrape then set.Scrape.Playing, set.Scrape.Volume = false, 0 end
end

return CarWearFX
