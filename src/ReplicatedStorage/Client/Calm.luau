--!strict


local Players = game:GetService("Players")

local QUIET = 6
local LOOK = 0.5

local player = Players.LocalPlayer
local hurtAt = -math.huge

local function Watch(character: Model)
	local humanoid = character:WaitForChild("Humanoid", 30) :: Humanoid?
	if not humanoid then return end
	local health = humanoid.Health
	humanoid.HealthChanged:Connect(function(now)
		if now < health then hurtAt = os.clock() end
		health = now
	end)
end
player.CharacterAdded:Connect(Watch)
if player.Character then task.spawn(Watch, player.Character) end

local Calm = {}

function Calm.Fighting(): boolean
	local character = player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return true end
	if character:GetAttribute("GunAiming") or os.clock() - hurtAt < QUIET then return true end
	if os.clock() - (character:GetAttribute("LocalShot") :: number? or -math.huge) < QUIET then return true end
	return workspace:GetServerTimeNow() - (character:GetAttribute("UnderFireAt") :: number? or -math.huge) < QUIET
end


local waiting: { [any]: boolean } = {}
function Calm.After(key: any, fn: () -> ())
	if waiting[key] then return end
	waiting[key] = true
	task.spawn(function()
		while Calm.Fighting() do task.wait(LOOK) end
		waiting[key] = nil
		fn()
	end)
end

return Calm
