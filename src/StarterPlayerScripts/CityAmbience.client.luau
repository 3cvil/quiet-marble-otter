--!strict







local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local RunService = game:GetService("RunService")
local Hell = require(game:GetService("ReplicatedStorage"):WaitForChild("Hell"))

local SkyOver = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("SkyOver"))

local Player = Players.LocalPlayer

local DAY_BED = "rbxassetid://9112891623"
local TRAFFIC_BED = "rbxassetid://9112812439"
local NIGHT_BED = "rbxassetid://9112798079"


local ONE_SHOTS = {
	{ Id = 9117090951, Seconds = 6 },
	{ Id = 9113955748, Seconds = 6 },
	{ Id = 9113956178, Seconds = 6 },
	{ Id = 9112786028, Seconds = 6 },
	{ Id = 9112871822, Seconds = 13 },
}

local GRIM = if Hell.On() then 0.5 else 1
if Hell.On() then ONE_SHOTS = { ONE_SHOTS[2], ONE_SHOTS[3], ONE_SHOTS[5] } end

local BED_VOLUME = 0.32
local DAY, NIGHT = 1.25, 2.4
local INDOOR_SCALE = 0.35
local OUTDOORS, INDOORS = { Mid = -1, High = -18 }, { Mid = -5, High = -30 }

local group = Instance.new("SoundGroup")
group.Name = "CityAmbience"
group.Volume = 1
group.Parent = SoundService


local beds = Instance.new("SoundGroup")
beds.Name = "Beds"
beds.Volume = 1
beds.Parent = group
local tone = Instance.new("EqualizerSoundEffect")
tone.LowGain, tone.MidGain, tone.HighGain = 0, OUTDOORS.Mid, OUTDOORS.High
tone.Parent = beds

local function Bed(id: string): Sound
	local s = Instance.new("Sound")
	s.SoundId = id
	s.Looped = true
	s.Volume = 0
	s.PlaybackSpeed = GRIM
	s.SoundGroup = beds
	s.Parent = SoundService
	return s
end

local day = Bed(DAY_BED)
local traffic = Bed(TRAFFIC_BED)
local night = Bed(NIGHT_BED)


local function Daylight(): number
	local t = Lighting.ClockTime
	if t >= 7 and t <= 18 then return 1 end
	if t <= 6 or t >= 19 then return 0 end
	if t < 12 then return t - 6 end
	return 19 - t
end

local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude

local function Indoors(): boolean
	local char = Player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not root then return false end
	rayParams.FilterDescendantsInstances = { char :: Instance }
	return workspace:Raycast(root.Position, Vector3.new(0, 80, 0), rayParams) ~= nil
end

if not Player:GetAttribute("IntroDone") then
	Player:GetAttributeChangedSignal("IntroDone"):Wait()
end
task.wait(1)

day:Play()
traffic:Play()
night:Play()


local indoorScale = 1
local indoorTarget = 1
task.spawn(function()
	while true do
		indoorTarget = if Indoors() then INDOOR_SCALE else 1
		task.wait(0.5)
	end
end)

RunService.Heartbeat:Connect(function(dt)
	if math.abs(indoorTarget - indoorScale) > 0.001 then
		indoorScale += (indoorTarget - indoorScale) * math.min(1, dt * 2)
		local inside = (1 - indoorScale) / (1 - INDOOR_SCALE)
		tone.MidGain = math.lerp(OUTDOORS.Mid, INDOORS.Mid, inside)
		tone.HighGain = math.lerp(OUTDOORS.High, INDOORS.High, inside)
	end
	group.Volume = 1 - SkyOver.Hush()
	local d = Daylight()
	local v = BED_VOLUME * indoorScale
	day.Volume = v * DAY * d
	traffic.Volume = v * 0.55 * d + v * 0.25 * (1 - d)
	night.Volume = v * NIGHT * (1 - d)
end)


local last = 0
while true do
	task.wait(15 + math.random() * 25)
	local char = Player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local pick
		repeat pick = math.random(#ONE_SHOTS) until pick ~= last or #ONE_SHOTS == 1
		last = pick
		local angle = math.random() * math.pi * 2
		local dist = 60 + math.random() * 80
		local spot = Instance.new("Attachment")
		spot.WorldPosition = root.Position + Vector3.new(math.cos(angle) * dist, 8, math.sin(angle) * dist)
		spot.Parent = workspace.Terrain
		local s = Instance.new("Sound")
		s.SoundId = "rbxassetid://" .. ONE_SHOTS[pick].Id
		s.Volume = 0.9 * indoorScale
		s.RollOffMode = Enum.RollOffMode.InverseTapered
		s.RollOffMinDistance = 40
		s.RollOffMaxDistance = 400
		s.PlaybackSpeed = (0.92 + math.random() * 0.16) * GRIM
		s.SoundGroup = group
		s.Parent = spot
		s:Play()

		task.delay(ONE_SHOTS[pick].Seconds, function()
			for i = 1, 10 do
				s.Volume *= 0.7
				task.wait(0.1)
			end
			spot:Destroy()
		end)
	end
end
