

local Players = game:GetService("Players")
local LocalPlayer = Players.LocalPlayer

local SWING, PLAIN = "180435792", "rbxassetid://180435571"

local function Plain(item: Instance)
	if item:IsA("Animation") and string.find(item.AnimationId, SWING, 1, true) then item.AnimationId = PLAIN end
end
local function Fit(character: Model)
	local animate = character:WaitForChild("Animate", 20)
	local idle = animate and animate:WaitForChild("idle", 20)
	if not idle then return end
	idle.ChildAdded:Connect(Plain)
	for _, item in idle:GetChildren() do Plain(item) end
end

LocalPlayer.CharacterAdded:Connect(Fit)
if LocalPlayer.Character then Fit(LocalPlayer.Character) end
