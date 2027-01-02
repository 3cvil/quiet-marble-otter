
local ReplicatedStorage = game:GetService("ReplicatedStorage")


local F9LogUpdateRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("F9LogUpdate")




F9LogUpdateRE.OnClientEvent:Connect(function(...)
	print(...)
end)