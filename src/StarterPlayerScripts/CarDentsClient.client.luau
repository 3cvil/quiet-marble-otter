
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local CarDents = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CarDents"))

CarDents.Watch(workspace:WaitForChild("Organised"):WaitForChild("Other"):WaitForChild("CarDealership"):WaitForChild("Spawned Cars"))
CarDents.Start()


local cracked = game:GetService("MaterialService"):FindFirstChild("CrackedGlass")
if cracked then game:GetService("ContentProvider"):PreloadAsync({ cracked }) end
