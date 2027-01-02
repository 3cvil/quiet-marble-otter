
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarFinish = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarFinish"))

CarFinish.Watch(workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars"))
task.spawn(function() CarFinish.Watch(workspace:WaitForChild("WashCars", math.huge)) end)
CarFinish.Start()
