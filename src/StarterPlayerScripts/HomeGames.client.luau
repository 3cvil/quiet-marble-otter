--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HomeGameScreen = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HomeGameScreen"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("HomeGame") :: RemoteEvent
local player = Players.LocalPlayer

local AWAY = 5
local SEATED = 12

remote.OnClientEvent:Connect(function(what: string, id: number, first: any, second: any)
	if what == "Start" then
		local character = player.Character
		local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
		local chair = first.Chair
		local from, far = if chair then chair elseif root then root.Position else Vector3.zero, if chair then SEATED else AWAY
		HomeGameScreen.Start(id, first, function(say, mine, answer) remote:FireServer(say, mine, answer) end, function(): boolean
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			return root ~= nil and humanoid ~= nil and player.Character == character and humanoid.Health > 0 and not (character :: Model):GetAttribute("Downed") and (root.Position - from).Magnitude <= far
		end)
	elseif what == "Result" then
		HomeGameScreen.Result(id, first, second)
	else
		HomeGameScreen.Ended(id)
	end
end)
