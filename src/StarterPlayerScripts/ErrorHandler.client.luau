

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Notify = require(ReplicatedStorage:WaitForChild("Notify"))
local ErrorMessageRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("ErrorMessage")

ErrorMessageRE.OnClientEvent:Connect(function(title, content)
	Notify.Show(title, content)
end)
