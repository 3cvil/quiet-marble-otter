


local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage:WaitForChild("Client")
local CarRumble = require(Client:WaitForChild("CarRumble"))
local CarSense = require(Client:WaitForChild("CarSense"))
local CarSides = require(Client:WaitForChild("CarSides"))
local CarTyreFX = require(Client:WaitForChild("CarTyreFX"))
local CarWearFX = require(Client:WaitForChild("CarWearFX"))
local CarWind = require(Client:WaitForChild("CarWind"))

local FULL_EVERY, REST_EVERY = 1 / 20, 1 / 10

local since: { [CarSense.Seen]: number } = {}
local running: { [CarSense.Seen]: boolean } = {}

RunService.Heartbeat:Connect(function(dt)
	local ranked = CarSense.Ranked()
	local riding: CarSense.Seen? = nil
	for _, s in ranked do
		if s.Worn then CarWearFX.Turn(s, dt) end
		local waited = (since[s] or 0) + dt
		if waited < (if s.Full then FULL_EVERY else REST_EVERY) then
			since[s] = waited
			if s.Riding then riding = s end
			continue
		end
		since[s] = 0
		running[s] = true
		if not s.Chassis.Parent or not CarSense.Read(s.Car) then continue end
		waited = math.min(waited, 0.2)
		local sliding = CarTyreFX.Step(s, waited)
		CarWearFX.Step(s, waited)
		if not s.Full then
			CarSides.Stop(s)
			continue
		end
		local scraping, left, right = CarSides.Step(s, waited)
		if s.Riding then
			riding = s
			CarWind.Step(s, waited, left, right)
			if s.Mine then CarRumble.Slide(math.max(sliding * 0.8, scraping)) end
		end
	end
	for s in running do
		if s.Heard and s.Chassis.Parent then continue end
		running[s], since[s] = nil, nil
		CarTyreFX.Stop(s)
		CarWearFX.Stop(s)
		CarSides.Stop(s)
	end
	if not riding then CarWind.Stop() end
end)
