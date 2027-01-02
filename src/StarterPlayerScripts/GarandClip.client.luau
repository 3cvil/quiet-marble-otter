

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunFX = require(ReplicatedStorage:WaitForChild("GunFX"))

local PING_ID = "rbxassetid://231738531"
local CLIP_SIZE = Vector3.new(0.08, 0.32, 0.42)
local STEEL = Color3.fromRGB(58, 58, 60)

local folder = workspace:FindFirstChild("GunFX") or Instance.new("Folder")
folder.Name = "GunFX"
folder.Parent = workspace

local watched: { [Instance]: RBXScriptConnection } = {}

local function Ping(tool: Tool)
	local handle = tool:FindFirstChild("Handle") :: BasePart?
	if not handle then return end
	local sound = Instance.new("Sound")
	sound.SoundId = PING_ID
	sound.Volume = 1.1
	sound.RollOffMaxDistance = 120
	sound.Parent = handle
	sound:Play()
	sound.Ended:Once(function() sound:Destroy() end)


	local clip = Instance.new("Part")
	clip.Name = "GarandClip"
	clip.Size = CLIP_SIZE
	clip.Color = STEEL
	clip.Material = Enum.Material.Metal
	clip.Reflectance = 0.1
	clip.CanCollide, clip.CanQuery, clip.CanTouch = true, false, false
	clip.CollisionGroup = "BulletCasings"
	clip.CFrame = handle.CFrame * CFrame.new(-0.45, 0, 0.3)
	clip.Parent = folder
	local throw = Vector3.new(-math.random(14, 18), -math.random(2, 5), -math.random(1, 3))
	clip.AssemblyLinearVelocity = handle.AssemblyLinearVelocity + handle.CFrame:VectorToWorldSpace(throw)
	clip.AssemblyAngularVelocity = handle.CFrame:VectorToWorldSpace(Vector3.new(0, math.random(15, 25), 0))
	GunFX.Settle(clip)
end

local function Watch(tool: Instance)
	if not tool:IsA("Tool") or string.sub((tool:GetAttribute("SaveId") or tool.Name), 1, 9) ~= "M1 Garand" then return end
	local ammo = tool:WaitForChild("Ammo", 20) :: IntValue?
	if not ammo or watched[tool] or not tool:IsDescendantOf(game) then return end
	local last = ammo.Value
	watched[tool] = ammo.Changed:Connect(function(value)
		local before = last
		last = value

		if value == 0 and before == 1 and tool.Parent and tool.Parent:FindFirstChildOfClass("Humanoid") then Ping(tool) end
	end)
end

for _, tool in CollectionService:GetTagged("Gun") do task.spawn(Watch, tool) end
CollectionService:GetInstanceAddedSignal("Gun"):Connect(Watch)

CollectionService:GetInstanceRemovedSignal("Gun"):Connect(function(tool)
	if watched[tool] then watched[tool]:Disconnect() end
	watched[tool] = nil
end)
