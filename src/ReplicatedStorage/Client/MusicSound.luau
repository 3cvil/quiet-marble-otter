

local SoundService = game:GetService("SoundService")

local StreamIn = require(script.Parent:WaitForChild("StreamIn"))

local MusicSound = {}



local CUT = { Low = -42, Mid = -26, High = -18 }
local world: SoundGroup? = nil
local watching = false
local level = 0

local function Take(object: Instance)
	if object:IsA("Sound") and not object.SoundGroup then
		object.SoundGroup = world
	end
end
local function Cut(group: Instance)
	local cut = group:FindFirstChild("NoiseCancelling") :: EqualizerSoundEffect?
	if not cut then
		if level == 0 then return end
		cut = Instance.new("EqualizerSoundEffect")
		cut.Name = "NoiseCancelling"
		cut.Parent = group
	end
	cut.Enabled = level > 0
	cut.LowGain, cut.MidGain, cut.HighGain = CUT.Low * level, CUT.Mid * level, CUT.High * level
end


local QUIET = { C = true, D = true, E = true, F = true, Armoured = true }
function MusicSound.HasQuiet(car: Instance): boolean
	return not car:GetAttribute("Bike") and QUIET[car:GetAttribute("Tier") or ""] == true
end


function MusicSound.Level(): number return level end


function MusicSound.Cancel(to: number)
	if to == level then return end
	level = to
	if level > 0 and not watching then
		if not world then
			world = Instance.new("SoundGroup")
			world.Name = "World"
			world.Volume = 1
			world.Parent = SoundService
		end
		watching = true
		StreamIn.Each({ "Sound" }, Take)
		for _, object in workspace:GetDescendants() do Take(object) end
	end
	for _, group in SoundService:GetChildren() do
		if group:IsA("SoundGroup") and group.Name ~= "UI" then Cut(group) end
	end
end

return MusicSound
