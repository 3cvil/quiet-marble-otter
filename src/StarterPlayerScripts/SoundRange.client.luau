


local StreamIn = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("StreamIn"))

local DEFAULT_MAX = 10000
local RANGE = 150

local function Limit(sound: Instance)
	if not sound:IsA("Sound") or sound.RollOffMode ~= Enum.RollOffMode.Inverse then return end
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	if sound.RollOffMaxDistance >= DEFAULT_MAX then sound.RollOffMaxDistance = RANGE end
end
StreamIn.Each({ "Sound" }, Limit)
for _, d in workspace:GetDescendants() do Limit(d) end
