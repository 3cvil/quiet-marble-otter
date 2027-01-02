--!strict


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local spawnedCars = workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars")

local SEEN = 350
local RING = "rbxassetid://77369555700542"
local PUMP = 0.16
local BEAT, GAP = 1.18, 0.2

type Rig = {
	Cones: { { Weld: Weld, Rest: CFrame } }, Glow: { BasePart }, Light: PointLight?, Rings: { ParticleEmitter },
	Fast: number, Slow: number, Peak: number, Last: number, Hit: number, Hue: number, Parts: number,
}
local rigs: { [Model]: Rig } = {}

local function Ring(at: Attachment): ParticleEmitter
	local ring = Instance.new("ParticleEmitter")
	ring.Name, ring.Texture, ring.Enabled, ring.Rate = "Beat", RING, false, 0
	ring.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
	ring.Lifetime, ring.Speed, ring.SpreadAngle = NumberRange.new(0.55), NumberRange.new(26), Vector2.zero
	ring.EmissionDirection = if at.Position.Z < 0 then Enum.NormalId.Front else Enum.NormalId.Back
	ring.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 2.5), NumberSequenceKeypoint.new(1, 13) })
	ring.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) })
	ring.LightEmission, ring.LightInfluence = 0.8, 0
	ring.Parent = at
	return ring
end


local function Build(car: Model, old: Rig?): Rig?
	local speakers, rig = car:FindFirstChild("Speakers"), car:FindFirstChild("Car Rig")
	local chassis = rig and rig:FindFirstChild("Chassis")
	if not speakers or not chassis then return nil end
	local parts = speakers:GetChildren()
	if old and old.Parts == #parts then return old end
	local new: Rig = { Cones = {}, Glow = {}, Rings = {}, Light = nil, Fast = 0, Slow = 0, Peak = 0.05, Last = 0, Hit = 0, Hue = 0.77, Parts = #parts }
	for _, part in parts do
		if part.Name == "SubCone" then
			local weld = part:FindFirstChildOfClass("Weld")
			if weld then
				local rest = (weld:GetAttribute("Rest") or weld.C0) :: CFrame
				weld:SetAttribute("Rest", rest)
				table.insert(new.Cones, { Weld = weld, Rest = rest })
			end
		elseif part.Name == "Glow" then
			table.insert(new.Glow, part :: BasePart)
		end
	end
	for _, name in { "FrontBeat", "BackBeat" } do
		local at = chassis:FindFirstChild(name) :: Attachment?
		if at then table.insert(new.Rings, (at:FindFirstChild("Beat") or Ring(at)) :: ParticleEmitter) end
	end
	local under = chassis:FindFirstChild("Underglow")
	new.Light = under and under:FindFirstChildOfClass("PointLight")
	return new
end


local meter: AudioAnalyzer? = nil
local function Loudness(car: Model): number
	local radio = (car :: any)["Car Rig"].Chassis:FindFirstChild("Radio")
	if radio and radio:IsA("Sound") and radio.IsPlaying then return radio.PlaybackLoudness / 1000 end
	local mine = SoundService:FindFirstChild("MyMusic")
	local source = mine and mine:FindFirstChild("Player")
	if not source then return 0 end
	if not meter or meter.Parent ~= mine then
		local new, wire = Instance.new("AudioAnalyzer"), Instance.new("Wire")
		new.Name, new.SpectrumEnabled = "Meter", false
		wire.SourceInstance, wire.TargetInstance, wire.Parent = source, new, new
		new.Parent = mine
		meter = new
	end
	return (meter :: AudioAnalyzer).RmsLevel
end

local function Step(rig: Rig, level: number, dt: number)
	rig.Peak = math.max(rig.Peak * (1 - 0.05 * dt), level, 0.05)
	local now = level / rig.Peak
	rig.Fast += (now - rig.Fast) * math.min(dt * 30, 1)
	rig.Slow += (now - rig.Slow) * math.min(dt * 2.5, 1)
	local clock = os.clock()
	if level > 0.02 and rig.Fast > 0.35 and rig.Fast > rig.Slow * BEAT and clock - rig.Last > GAP then
		rig.Last, rig.Hit = clock, 1
		rig.Hue = (rig.Hue + 0.07) % 1
		if PlayerSettings.Get("Particles") > 0 then
			for _, ring in rig.Rings do
				ring.Color = ColorSequence.new(Color3.fromHSV(rig.Hue, 0.45, 1))
				ring:Emit(1)
			end
		end
	end
	rig.Hit = math.max(rig.Hit - dt * 4, 0)
	local swell = if level > 0.02 then math.clamp(0.55 + 0.2 * rig.Fast + 0.3 * rig.Hit, 0, 1) else 0.4
	local colour = Color3.fromHSV(rig.Hue, 0.72, 1):Lerp(Color3.new(), 1 - swell)
	for _, part in rig.Glow do part.Color = colour end
	for _, cone in rig.Cones do
		cone.Weld.C0 = cone.Rest * CFrame.new(0, 0, -PUMP * (0.5 * rig.Fast * math.sin(clock * 70) + rig.Hit))
	end
	local light = rig.Light
	if light then
		light.Enabled, light.Color, light.Brightness = true, Color3.fromHSV(rig.Hue, 0.8, 1), 5 * swell
	end
end

local sinceLook = 0
RunService.Heartbeat:Connect(function(dt: number)
	sinceLook += dt
	if sinceLook > 0.5 then
		sinceLook = 0
		local camera = workspace.CurrentCamera.CFrame.Position
		for _, car: any in spawnedCars:GetChildren() do
			if not car:GetAttribute("SoundSystem") then continue end
			rigs[car] = if (car:GetPivot().Position - camera).Magnitude < SEEN then Build(car, rigs[car]) else nil :: any
		end
		for car in rigs do
			if not car.Parent or not car:FindFirstChild("Car Rig") or not (car :: any)["Car Rig"]:FindFirstChild("Chassis") then rigs[car] = nil end
		end
	end
	for car, rig in rigs do
		if not car:IsDescendantOf(workspace) then continue end
		local on = ((car:GetAttribute("RadioStation") or 0) :: number) > 0 and not car:GetAttribute("RadioPaused") and not car:GetAttribute("Wrecked")
		Step(rig, if on then Loudness(car) else 0, dt)
	end
end)
