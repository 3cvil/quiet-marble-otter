--!strict

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BikeHorn = require(script.Parent:WaitForChild("BikeHorn"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("HandsUp") :: RemoteEvent

local HandsUp = {}
HandsUp.Warning = "Others can rob you"

function HandsUp.Up(): boolean
	local character = Players.LocalPlayer.Character
	return character ~= nil and character:GetAttribute("HandsUp") == true
end


function HandsUp.Set(up: boolean?): string?
	if up == HandsUp.Up() then return nil end
	if BikeHorn.Mine() then return "Can't while driving" end
	remote:FireServer()
	return nil
end

return HandsUp
