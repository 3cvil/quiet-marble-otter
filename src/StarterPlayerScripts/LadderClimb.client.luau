

local Players = game:GetService("Players")
local IsLadder = require(game:GetService("ReplicatedStorage"):WaitForChild("IsLadder"))

local CHECK_EVERY = 0.1
local REACH = Vector3.new(3, 5, 4)
local CLIMBING = Enum.HumanoidStateType.Climbing

local player = Players.LocalPlayer
local params = OverlapParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude

local function NearLadder(character: Model, root: BasePart): boolean
	params.FilterDescendantsInstances = { character }
	for _, part in workspace:GetPartBoundsInBox(root.CFrame * CFrame.new(0, -0.5, -1), REACH, params) do
		if IsLadder(part) then return true end
	end
	return false
end

while true do
	task.wait(CHECK_EVERY)
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if humanoid and root and not character:GetAttribute("Downed") and humanoid.Health > 0 then
		local climb = NearLadder(character, root)
		if humanoid:GetStateEnabled(CLIMBING) ~= climb then humanoid:SetStateEnabled(CLIMBING, climb) end
	end
end
