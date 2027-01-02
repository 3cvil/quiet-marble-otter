

if not game:IsLoaded() then game.Loaded:Wait() end
if not workspace:GetAttribute("Learn") then return end
local player = game:GetService("Players").LocalPlayer
local remote = game:GetService("ReplicatedStorage"):WaitForChild("RemoteEvents"):WaitForChild("TutorialBusy")

player:GetAttributeChangedSignal("PromptsCovered"):Connect(function()
	remote:FireServer(player:GetAttribute("PromptsCovered") == true)
end)
