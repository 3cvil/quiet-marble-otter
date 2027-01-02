
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local player = Players.LocalPlayer
ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("OwnState").OnClientEvent:Connect(function(name: string, value: any)
	player:SetAttribute(name, value)
end)
