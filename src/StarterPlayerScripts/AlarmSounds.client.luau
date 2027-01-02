


local CollectionService = game:GetService("CollectionService")
local TweenService = game:GetService("TweenService")


local KINDS = {
	Shop = { Id = 9113085114, Volume = 0.18, On = 1.1, Off = 0.26, Near = 15, Far = 150 },
	ATM = { Id = 9113865889, Volume = 0.2, On = 1.1, Off = 0.26, Near = 12, Far = 130 },
	Burglar = { Id = 9113089577, Volume = 0.35, On = 1.2, Off = 0.85, Near = 15, Far = 170 },
	Indoors = { Id = 9113089577, Volume = 0.12, On = 1.2, Off = 0.85, Near = 30, Far = 50 },
	Phone = { Id = 9113865889, Volume = 0.25, On = 0.35, Off = 0.2, Near = 0, Far = 0 },
}
local EDGE = TweenInfo.new(0.04)

local sounds: { [Instance]: Sound } = {}

local function Ring(alarm: Instance)
	local kind = KINDS[alarm:GetAttribute("Kind")]
	if not kind then return end
	local sound = Instance.new("Sound")
	sound.Name = "AlarmSound"
	sound.SoundId = "rbxassetid://" .. kind.Id
	sound.Looped = true
	sound.Volume = 0
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	if kind.Far > 0 then sound.RollOffMinDistance, sound.RollOffMaxDistance = kind.Near, kind.Far end
	sound.Parent = alarm.Parent
	sounds[alarm] = sound
	sound:Play()
	local on, off = TweenService:Create(sound, EDGE, { Volume = kind.Volume }), TweenService:Create(sound, EDGE, { Volume = 0 })
	while sounds[alarm] == sound do
		on:Play()
		task.wait(kind.On)
		off:Play()
		task.wait(kind.Off)
	end
end

CollectionService:GetInstanceRemovedSignal("Alarm"):Connect(function(alarm)
	local sound = sounds[alarm]
	sounds[alarm] = nil
	if sound then sound:Destroy() end
end)
CollectionService:GetInstanceAddedSignal("Alarm"):Connect(Ring)
for _, alarm in CollectionService:GetTagged("Alarm") do task.spawn(Ring, alarm) end
