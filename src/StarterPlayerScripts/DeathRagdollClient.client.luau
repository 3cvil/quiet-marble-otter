--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Ragdoll = require(ReplicatedStorage:WaitForChild("Ragdoll"))

local player = Players.LocalPlayer

local function Fall(character: Model, humanoid: Humanoid)
	local torso = character:FindFirstChild("Torso") :: BasePart?
	if not torso then return end
	if not torso:FindFirstChild("RagdollRight Hip") then
		Ragdoll.Set(character, true, "Local")

		torso.ChildAdded:Connect(function(child: Instance)
			local mine = child.Name:sub(1, 7) == "Ragdoll" and torso:FindFirstChild("Local" .. child.Name:sub(8))
			if mine and child:IsA("BallSocketConstraint") then mine:Destroy() end
		end)
	end
	humanoid.PlatformStand = true
	Ragdoll.Fall(character)
end

local function CharacterAdded(character: Model)
	local humanoid = character:WaitForChild("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		Fall(character, humanoid)
	end)
end

if player.Character then task.spawn(CharacterAdded, player.Character) end
player.CharacterAdded:Connect(CharacterAdded)
