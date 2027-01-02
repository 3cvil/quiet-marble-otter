

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarExit = require(script.Parent:WaitForChild("CarExit"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local RailKey = {}

RailKey.HOLD = 0.35

function RailKey.Shared(character: Model?): boolean
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local tool = character and character:FindFirstChildOfClass("Tool")
	return humanoid ~= nil and tool ~= nil and tool:HasTag("Gun")
		and PlayerSettings.Key("Seat") == PlayerSettings.Key("Rail")
		and CarExit.CarOf(humanoid.SeatPart) ~= nil and GunMods.FittedBySlot(tool).Rail ~= nil
end

return RailKey
