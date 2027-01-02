

local Players = game:GetService("Players")
local SoundService = game:GetService("SoundService")
local CollectionService = game:GetService("CollectionService")

local AmmoTypes = require(game:GetService("ReplicatedStorage"):WaitForChild("AmmoTypes"))

local LocalPlayer = Players.LocalPlayer


local GUN_DRAW = 81102724493720
local DRAWS = {
	Pistol = { Id = GUN_DRAW, Volume = 0.45, Speed = 1.15 },
	SMG = { Id = GUN_DRAW, Volume = 0.5, Speed = 1.02 },
	Rifle = { Id = GUN_DRAW, Volume = 0.5, Speed = 0.9 },
	Shotgun = { Id = GUN_DRAW, Volume = 0.55, Speed = 0.8 },
	Heavy = { Id = GUN_DRAW, Volume = 0.6, Speed = 0.7 },
}
local HEAVY = { ["Minigun"] = true, ["M249"] = true, ["M240"] = true, ["MG42"] = true, ["BFG-50"] = true }
local TOOL_DRAW = { Id = 76809333017046, Volume = 0.7 }
local PICKUP = { Id = 76809333017046, Volume = 0.8 }

local function DrawFor(gun: Tool)
	local base = string.match((gun:GetAttribute("SaveId") or gun.Name) .. " - ", "^(.-) %- ")
	local category = gun:GetAttribute("Category")
	if HEAVY[base] then return DRAWS.Heavy end
	if category == "Shotgun" then return DRAWS.Shotgun end
	if category == "Pistol" or base == "Glock 19 Switch" then return DRAWS.Pistol end
	return if category ~= "Rifle" and AmmoTypes.Of(gun) == "Pistol" then DRAWS.SMG else DRAWS.Rifle
end

local function Play(info, parent: Instance?)
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. info.Id
	sound.Volume = info.Volume
	sound.PlaybackSpeed = (info.Speed or 1) * (0.95 + math.random() * 0.1)
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 8
	sound.RollOffMaxDistance = 60
	if parent then
		sound.Parent = parent
		sound:Play()
		sound.Ended:Once(function() sound:Destroy() end)
	else
		SoundService:PlayLocalSound(sound)
		task.delay(3, sound.Destroy, sound)
	end
end

local function WatchCharacter(character: Model)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not root then return end
	character.ChildAdded:Connect(function(child)
		if not child:IsA("Tool") then return end
		if not child:FindFirstChild("Ammo") then return Play(TOOL_DRAW, root) end
		local draw = DrawFor(child)
		Play(draw, root)

		task.delay(0.12, function()
			if child.Parent == character then Play({ Id = draw.Id, Volume = draw.Volume * 0.6, Speed = draw.Speed }, root) end
		end)
	end)
end

local function WatchPlayer(player: Player)
	if player.Character then task.spawn(WatchCharacter, player.Character) end
	player.CharacterAdded:Connect(WatchCharacter)
end
for _, player in Players:GetPlayers() do WatchPlayer(player) end
Players.PlayerAdded:Connect(WatchPlayer)

CollectionService:GetInstanceAddedSignal("Gunman"):Connect(function(clerk)
	local gun, root = clerk:FindFirstChildOfClass("Tool"), clerk:FindFirstChild("HumanoidRootPart")
	if gun and root then Play(DrawFor(gun), root) end
end)




local KNOWN = "PickupHeard"
local TOGETHER = 0.4
local heardAt = 0
local function WatchBackpack(backpack: Instance)
	for _, tool in backpack:GetChildren() do tool:SetAttribute(KNOWN, true) end
	if LocalPlayer.Character then
		for _, tool in LocalPlayer.Character:GetChildren() do
			if tool:IsA("Tool") then tool:SetAttribute(KNOWN, true) end
		end
	end
	backpack.ChildAdded:Connect(function(tool)
		if not tool:IsA("Tool") or tool:GetAttribute(KNOWN) then return end
		tool:SetAttribute(KNOWN, true)
		if os.clock() - heardAt < TOGETHER then return end
		heardAt = os.clock()
		Play(PICKUP)
	end)
end
LocalPlayer.CharacterAdded:Connect(function(character)

	task.delay(2, function()
		local backpack = LocalPlayer:FindFirstChildOfClass("Backpack")
		if backpack and LocalPlayer.Character == character then WatchBackpack(backpack) end
	end)
end)
if LocalPlayer.Character then
	local backpack = LocalPlayer:WaitForChild("Backpack")
	WatchBackpack(backpack)
end
