

local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent
local CarExit = require(Client:WaitForChild("CarExit"))
local CarSense = require(Client:WaitForChild("CarSense"))
local CarSides = require(Client:WaitForChild("CarSides"))

local CarWind = {}

local MPH = 1.4667
local WIND = { Id = 88113568272089, Volume = 0.5, From = 18 * MPH, Most = 58 * MPH }
local ROAD = { Id = 15424343006, Volume = 0.75, From = 6 * MPH, Most = 45 * MPH }
local PASS = { Id = 9114157694, Volume = 1, From = 32 * MPH, Within = 6.5, Again = 0.5 }
local INSIDE = { Mid = -7, High = -17, Wind = 0.5 }

local OUTSIDE = { "CarEngines", "ExhaustSport", "ExhaustStraight", "CarTyres", "CityAmbience" }

local group = Instance.new("SoundGroup")
group.Name, group.Volume, group.Parent = "CarWind", 1, SoundService
local passes: { Sound } = {}
local passAt = 0
local gaps: { [CarSides.Side]: boolean } = {}
local air, hum = 0, 0

local function Make(id: number, looped: boolean, parent: Instance): Sound
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Looped, sound.Volume = "rbxassetid://" .. id, looped, 0
	sound.SoundGroup, sound.Parent = group, parent
	return sound
end

local wind, road = Make(WIND.Id, true, SoundService), Make(ROAD.Id, true, SoundService)



local muffled = 0
local function Muffle(to: number)
	if muffled == to then return end
	muffled = to
	for _, name in OUTSIDE do
		local outside = SoundService:FindFirstChild(name)
		if not outside then continue end
		local cabin = outside:FindFirstChild("Cabin") :: EqualizerSoundEffect?
		if not cabin then
			cabin = Instance.new("EqualizerSoundEffect")
			cabin.Name, cabin.LowGain = "Cabin", 0
			cabin.Parent = outside
		end
		local eq = cabin :: EqualizerSoundEffect
		eq.MidGain, eq.HighGain, eq.Enabled = INSIDE.Mid * to, INSIDE.High * to, to > 0
	end
end


local function Inside(s: CarSense.Seen): boolean
	if s.Bike then return false end
	local shape = CarExit.Shape(s.Car, s.Chassis)
	local at = s.Chassis.CFrame:PointToObjectSpace(Workspace.CurrentCamera.CFrame.Position)
	return math.abs(at.X) < shape.Half * 0.95 and at.Y > 0 and at.Y < shape.Top and at.Z > -4 and at.Z < 7
end



local function Pass(s: CarSense.Seen, side: CarSides.Side, way: number)
	local close = side.Gap < PASS.Within and side.Gap > 0.4
	local was = gaps[side]
	gaps[side] = close or nil
	local now = os.clock()

	if not close or was or s.Speed < PASS.From or now - passAt < PASS.Again then return end
	passAt = now
	local sound = passes[way]
	if not sound or not sound.Parent or not sound.Parent:IsDescendantOf(s.Chassis) then
		if sound then sound:Destroy() end
		local ear = s.Chassis:FindFirstChild("Pass" .. way) or Instance.new("Attachment")
		ear.Name, ear.Parent = "Pass" .. way, s.Chassis;
		(ear :: Attachment).Position = Vector3.new(if way == 1 then -12 else 12, 2, 4)
		sound = Make(PASS.Id, false, ear)
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 30, 200
		passes[way] = sound
	end
	local quick = math.clamp((s.Speed - PASS.From) / 45, 0, 1)
	sound.Volume = PASS.Volume * (0.35 + 0.65 * quick) * (1 - side.Gap / PASS.Within * 0.5)
	sound.PlaybackSpeed, sound.TimePosition = 1.15 + 0.5 * quick + math.random() * 0.15, 0
	sound:Play()
end



local function Set(sound: Sound, volume: number, pitch: number)
	if math.abs(sound.Volume - volume) > 0.004 then sound.Volume = volume end
	if math.abs(sound.PlaybackSpeed - pitch) > 0.01 then sound.PlaybackSpeed = pitch end
	local on = volume > 0.004
	if sound.Playing ~= on then sound.Playing = on end
end

function CarWind.Step(s: CarSense.Seen, dt: number, left: CarSides.Side, right: CarSides.Side)
	local inside = Inside(s)
	Muffle(if inside then 1 else 0)
	local speed = s.Speed
	local share = if s.Bike then 1 else 1 - s.Character.Quiet
	local fast = math.clamp((speed - WIND.From) / (WIND.Most - WIND.From), 0, 1.2)
	local rolling = math.clamp((speed - ROAD.From) / (ROAD.Most - ROAD.From), 0, 1)
	local follow = math.min(dt * 5, 1)
	air += (fast ^ 1.5 * share * (if inside then INSIDE.Wind else 1) - air) * follow
	hum += (rolling ^ 1.3 * share - hum) * follow
	Set(wind, WIND.Volume * air, 0.8 + 0.35 * fast)
	Set(road, ROAD.Volume * hum, 0.7 + 0.5 * rolling)
	Pass(s, left, 1)
	Pass(s, right, 2)
end


function CarWind.Stop()
	if air == 0 and hum == 0 and muffled == 0 then return end
	air, hum = 0, 0
	Set(wind, 0, 1)
	Set(road, 0, 1)
	Muffle(0)
	table.clear(gaps)
end

return CarWind
