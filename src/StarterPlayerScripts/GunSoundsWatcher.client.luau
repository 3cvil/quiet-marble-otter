
local GunSounds = require(game:GetService("ReplicatedStorage"):WaitForChild("GunSounds"))
GunSounds.WatchOthers()
local Effects = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Effects"))

game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("Weapons"):WaitForChild("Guns"):WaitForChild("GunFarShot")
	.OnClientEvent:Connect(function(tool: Tool?, name: string, position: Vector3, loudness: number)
		if not (tool and tool:IsDescendantOf(workspace)) and not Effects.Replaying() then GunSounds.PlayFar(name, position, loudness) end
	end)


task.spawn(function()
	local list = {}
	for _, id in GunSounds.Ids() do
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. id
		table.insert(list, sound)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)
