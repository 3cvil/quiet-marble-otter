

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local KeyMenu = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("KeyMenu"))
local player = Players.LocalPlayer

local LEAST = 0.5

local function Watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 30)
	if not humanoid or not humanoid:IsA("Humanoid") then return end
	local last = humanoid.Health
	humanoid.HealthChanged:Connect(function(health: number)
		local lost = last - health
		last = health
		if lost >= LEAST and not player:GetAttribute("InMenu") and not player:GetAttribute("InCreator") then KeyMenu.Hit() end
	end)
end
player.CharacterAdded:Connect(Watch)
if player.Character then Watch(player.Character) end
