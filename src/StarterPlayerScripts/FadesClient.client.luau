
local Client = game:GetService("ReplicatedStorage"):WaitForChild("Client")

local CarDents = require(Client:WaitForChild("CarDents"))
local Fades = require(Client:WaitForChild("Fades"))

Fades.Also(CarDents.Copies)
Fades.Start()
