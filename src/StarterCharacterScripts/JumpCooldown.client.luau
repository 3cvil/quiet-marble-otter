




local Players = game:GetService("Players")

local character = Players.LocalPlayer.Character or Players.LocalPlayer.CharacterAdded:Wait()
local humanoid = character:WaitForChild("Humanoid")

local COOLDOWN = 1
local AIRBORNE = { [Enum.HumanoidStateType.Jumping] = true, [Enum.HumanoidStateType.Freefall] = true }

humanoid.StateChanged:Connect(function(_, newState)
	if newState == Enum.HumanoidStateType.Jumping then
		character:SetAttribute("JumpReadyAt", math.huge)
	elseif not AIRBORNE[newState] and character:GetAttribute("JumpReadyAt") == math.huge then
		character:SetAttribute("JumpReadyAt", os.clock() + COOLDOWN)
	end
end)

