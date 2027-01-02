

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local HackScreen = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HackScreen"))
local CardAct = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CardAct"))
local HackStep = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HackStep"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local remote = ReplicatedStorage.RemoteEvents.ATM:WaitForChild("Robbery")
local player = Players.LocalPlayer

local REACH = 12

remote.OnClientEvent:Connect(function(action, atm, puzzle)
	if action == "StartHack" then
		HackScreen.Start(puzzle, function(what, value) remote:FireServer(what, value) end, function()
			local character = player.Character
			local root = character and character:FindFirstChild("HumanoidRootPart")
			local humanoid = character and character:FindFirstChildOfClass("Humanoid")
			local body = atm and atm.Parent and atm.PrimaryPart
			if not humanoid or humanoid.Health <= 0 or character:GetAttribute("Downed") then return false end
			return root ~= nil and body ~= nil and (root.Position - body.Position).Magnitude <= REACH
		end)
	elseif action == "HackFailed" then
		HackScreen.Refused()
	end
end)


local DYE: ScreenGrade.Look = { Saturation = -0.3, Tint = Color3.fromRGB(255, 90, 90), Blur = 18 }

local function Stunned(character)
	local untilTime = character:GetAttribute("Stunned")
	if not untilTime then return end
	local left = untilTime - workspace:GetServerTimeNow()
	if left <= 0 then return end
	ScreenGrade.Set("Dye", DYE, 1)
	ScreenGrade.FadeOut("Dye", math.max(left, 0.5))
end

local function OnCharacter(character)
	HackScreen.Stop()
	character:GetAttributeChangedSignal("Stunned"):Connect(function() Stunned(character) end)

	character:GetAttributeChangedSignal("HackAt"):Connect(function()
		if not character:GetAttribute("HackAt") then return end
		local on = character:WaitForChild("HackOn", 1)
		local target = on and on.Value
		if target and target:IsA("Model") then HackStep.Begin(character, target, function() remote:FireServer("HackCancel") end) end
	end)

	character:GetAttributeChangedSignal("CardAt"):Connect(function()
		if not character:GetAttribute("CardAt") then return end
		local on, humanoid = character:WaitForChild("CardOn", 1), character:FindFirstChildOfClass("Humanoid")
		local target = on and on.Value
		if target and target:IsA("Model") and humanoid then HackStep.Begin(character, target, function() humanoid:UnequipTools() end, "CardAt", "CardEnd", CardAct.OPEN) end
	end)
end
player.CharacterAdded:Connect(OnCharacter)
if player.Character then OnCharacter(player.Character) end
