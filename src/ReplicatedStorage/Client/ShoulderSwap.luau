--!strict

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local IsFirstPerson = require(script.Parent:WaitForChild("IsFirstPerson"))

local ShoulderSwap = {}

function ShoulderSwap.Scoped(tool: Tool): boolean
	return tool:GetAttribute("BuiltInOptic") == "Scope" or GunMods.Fitted(tool).Scope ~= nil
end


function ShoulderSwap.Aims(tool: Tool?): boolean
	if not tool or tool:GetAttribute("NoADS") then return false end
	return tool:HasTag("Gun") or (tool:GetAttribute("Toy") ~= nil and tool:GetAttribute("BuiltInOptic") ~= nil)
end

function ShoulderSwap.Works(character: Model?): boolean
	if not character or character:GetAttribute("Downed") or IsFirstPerson(character) then return false end
	if UserInputService.MouseBehavior == Enum.MouseBehavior.LockCenter then return true end
	local tool = character:FindFirstChildOfClass("Tool")
	return tool ~= nil and tool:HasTag("Gun") and not tool:GetAttribute("NoADS") and not ShoulderSwap.Scoped(tool)
end

return ShoulderSwap
