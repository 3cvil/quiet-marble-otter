




local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Client = script.Parent
local CarCharacter = require(Client:WaitForChild("CarCharacter"))
local CarGears = require(Client:WaitForChild("CarGears"))
local CarState = require(Client:WaitForChild("CarState"))
local CarWear = require(Client:WaitForChild("CarWear"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local CarSense = {}

export type Wheel = {
	Hub: BasePart, Front: boolean, Radius: number,
	Skid: number,
	Strain: number,
	Touching: boolean?,
}
export type Seen = {
	Car: Model, Chassis: BasePart, Rig: Instance, Bike: boolean, Character: CarCharacter.Character, Box: CarGears.Box,
	Mine: boolean,
	Riding: boolean,
	Full: boolean, Heard: boolean, Away: number,
	Velocity: Vector3, Speed: number, Along: number,
	Revs: number, Load: number,
	Gear: number, ShiftedAt: number, UpShift: boolean,
	Pedal: string,
	Wear: CarWear.Wear, Worn: boolean, WornAt: number,
	Missing: boolean,
	Wheels: { Wheel },
	At: number,
}

local SLIDE_FROM, SLIDE_MOST = 7, 13
local SPIN_FROM, SPIN_MOST = 14, 20
local BEND_SHARE = 0.45
local GRIP_FROM = 0.38
local CHIRP = 3
local MPH = 1.4667
local FULL_WITHIN, HEAR_WITHIN = 90, 260
local RANK_EVERY = 0.4
local WEAR_EVERY = 0.1
local FREE_UP, FREE_DOWN = 2.6, 1.5

local player = Players.LocalPlayer
local seen: { [Model]: Seen } = {}

local WHEELS = { "WheelFL", "WheelFR", "WheelRL", "WheelRR" }
local function Meet(car: Model): Seen?
	local rig = car:FindFirstChild("Car Rig")
	local chassis = rig and rig:FindFirstChild("Chassis")
	local hubs = rig and rig:FindFirstChild("Wheels")
	if not rig or not chassis or not chassis:IsA("BasePart") or not hubs or car:GetAttribute("Bicycle") then return nil end
	local bike = car:GetAttribute("Bike") == true
	local wheels = {}
	for i, name in WHEELS do
		local holder = hubs:FindFirstChild(name)
		local hub = holder and holder:FindFirstChild("Wheel")
		if not hub or not hub:IsA("BasePart") then return nil end
		wheels[i] = { Hub = hub, Front = i <= 2, Radius = hub.Size.Y / 2, Skid = 0, Strain = 0 }
	end
	return {
		Car = car, Chassis = chassis, Rig = rig, Bike = bike, Character = CarCharacter.For(car), Box = CarGears.New(),
		Mine = false, Riding = false, Full = false, Heard = false, Away = math.huge,
		Velocity = Vector3.zero, Speed = 0, Along = 0, Revs = 0, Load = 0, Gear = 1, ShiftedAt = 0, UpShift = false,
		Pedal = "Lift", Wheels = wheels, At = 0,
		Wear = CarWear.New(), Worn = false, WornAt = -math.huge, Missing = false,
	}
end


local function Shared(revs: number): number
	return math.clamp((revs - CarGears.Idle) / (1 - CarGears.Idle), 0, 1)
end

local function Geared(s: Seen, gear: number, shiftedAt: number)
	if shiftedAt ~= s.ShiftedAt then s.UpShift = gear > s.Gear end
	s.Gear, s.ShiftedAt = gear, shiftedAt
end


local function Turn(s: Seen, dt: number, now: number)
	local gas = s.Pedal == "Gas" or s.Pedal == "Reverse"
	if s.Car:GetAttribute("OnShow") then
		s.Revs = math.clamp(s.Revs + dt * (if gas then FREE_UP else -FREE_DOWN), 0, 0.92)
		s.Load = if gas then 1 else 0
		return
	end
	local engine = s.Rig:FindFirstChild("Engine")
	local top = math.max((engine and engine:GetAttribute("forwardMaxSpeed") or 45) * MPH, 10)

	local turning = s.Along
	if gas then
		for i = 3, 4 do
			local wheel = s.Wheels[i]
			local spin = math.min(wheel.Hub.AssemblyAngularVelocity.Magnitude * wheel.Radius, top)
			if spin > math.abs(turning) then turning = if s.Pedal == "Reverse" then -spin else spin end
		end
	end
	if turning ~= turning then turning = 0 end
	CarGears.Step(s.Box, s.Character, top, turning, if s.Pedal == "Gas" then 1 elseif s.Pedal == "Reverse" then -1 else 0, now, dt)
	Geared(s, s.Box.Gear, s.Box.ShiftedAt)
	s.Revs, s.Load = Shared(s.Box.Revs), math.max(s.Box.Load, 0)
end


local function Pair(s: Seen)
	local a, b = s.Wheels[1], s.Wheels[2]
	local both = math.min(a.Skid, b.Skid)
	a.Skid, b.Skid = both, both
end


local function Broken(s: Seen, now: number)
	if now - s.WornAt < WEAR_EVERY then return end
	s.WornAt = now
	CarWear.Of(s.Car, s.Wear)
	s.Worn = CarWear.Any(s.Wear)
	for _, wheel in s.Wheels do wheel.Radius = wheel.Hub.Size.Y / 2 end
end


local function Tread(s: Seen)
	local frame = s.Chassis.CFrame
	local right, look = frame.RightVector, frame.LookVector
	local pull = math.abs(s.Chassis.AssemblyAngularVelocity.Y) * math.abs(s.Along) / Workspace.Gravity

	local bend = if s.Bike then 0 else math.clamp((pull / s.Character.Hold * 0.5 - GRIP_FROM) / (0.5 - GRIP_FROM), 0, 1) * BEND_SHARE * math.clamp(s.Speed / 30, 0, 1)
	for _, wheel in s.Wheels do
		local velocity, turning = wheel.Hub.AssemblyLinearVelocity, wheel.Hub.AssemblyAngularVelocity
		local roll = turning.Magnitude * wheel.Radius

		local axle, ahead = right, look
		if wheel.Front and roll > 6 then
			axle = turning.Unit
			ahead = axle:Cross(frame.UpVector)
		end
		local side, along = math.abs(velocity:Dot(axle)), math.abs(velocity:Dot(ahead))
		local spin = math.abs(roll - along)
		if s.Pedal == "Brake" and along > 15 and roll < 2 then spin = along end
		local skid = math.max((side - SLIDE_FROM) / SLIDE_MOST, (spin - SPIN_FROM) / SPIN_MOST)
		if not (skid > 0) or not (s.Speed > 2 or roll > 5) then skid = 0 end
		wheel.Skid = math.min(skid, 1)
		local slip = if wheel.Front then 0 else side / (SLIDE_FROM + SLIDE_MOST / 2)
		wheel.Strain = math.clamp(math.max(slip, spin / (SPIN_FROM + SPIN_MOST / 2) - 0.2, bend), 0, 1)
		if wheel.Strain ~= wheel.Strain then wheel.Strain = 0 end
		wheel.Touching = nil
	end
	Pair(s)
	for _, wheel in s.Wheels do wheel.Strain = math.max(wheel.Strain, wheel.Skid) end
end


local function Told(s: Seen)
	Geared(s, CarState.Gear, CarState.ShiftedAt)
	s.Revs, s.Load = Shared(CarState.Revs), math.clamp(CarState.Load, 0, 1)
	for i, wheel in s.Wheels do
		local told = CarState.Wheels[i]
		local skid = math.clamp(math.max((math.abs(told.Side) - SLIDE_FROM) / SLIDE_MOST, (math.abs(told.Spin) - SPIN_FROM) / SPIN_MOST), 0, 1)

		local near = math.clamp((told.Slip - GRIP_FROM) / (0.5 - GRIP_FROM), 0, 1) * BEND_SHARE * math.clamp(math.max(s.Speed, math.abs(told.Spin) * CHIRP) / 30, 0, 1)
		wheel.Skid = if told.Contact then skid else 0
		wheel.Strain = if told.Contact then near else 0
		wheel.Touching = told.Contact
	end
	Pair(s)
	for _, wheel in s.Wheels do wheel.Strain = math.max(wheel.Strain, wheel.Skid) end
end


function CarSense.Read(car: Model): Seen?
	local s = seen[car]
	if not s or not s.Chassis.Parent then
		s = Meet(car) :: Seen
		seen[car] = s
		if not s then return nil end
	end
	local now = os.clock()
	local dt = now - s.At
	if dt < 0.004 then return s end
	s.At = now
	dt = math.min(dt, 0.2)
	local velocity = s.Chassis.AssemblyLinearVelocity
	if velocity ~= velocity then velocity = Vector3.zero end
	s.Velocity, s.Speed, s.Along = velocity, velocity.Magnitude, velocity:Dot(s.Chassis.CFrame.LookVector)
	s.Pedal = car:GetAttribute("Pedal") or "Lift"
	Broken(s, now)
	if CarState.Car == car and not s.Chassis.Anchored then
		Told(s)
		return s
	end
	if not s.Bike then Turn(s, dt, now) end
	Tread(s)
	return s
end




local quality, readAt = 1, -math.huge
local okSettings, userSettings = pcall(function() return (UserSettings() :: any):GetService("UserGameSettings") end)
function CarSense.Quality(): number
	if os.clock() - readAt > 5 then
		readAt = os.clock()
		local level = if okSettings then userSettings.SavedQualityLevel.Value else 0
		quality = if UIStyle.Touch() then 0.5 elseif level >= 1 and level <= 4 then 0.5 else 1
	end
	return quality
end

local folder: Instance? = nil
local function Folder(): Instance?
	folder = folder or Workspace:FindFirstChild("Organised") and Workspace.Organised.Other.CarDealership:FindFirstChild("Spawned Cars")
	return folder
end

local ranked: { Seen } = {}
local rankedAt = -math.huge

function CarSense.Ranked(): { Seen }
	local now = os.clock()
	if now - rankedAt < RANK_EVERY then return ranked end
	rankedAt = now
	local all = Folder()
	local camera = Workspace.CurrentCamera
	local character = player and player.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	ranked = {}
	if not all or not camera then return ranked end
	for _, car in all:GetChildren() do
		if not car:IsA("Model") then continue end
		local s = seen[car]
		if not s or not s.Chassis.Parent then
			s = Meet(car) :: Seen
			seen[car] = s
			if not s then continue end
		end
		s.Riding = seat ~= nil and seat:IsDescendantOf(car)
		s.Mine = s.Riding and (seat :: Instance).Name == "DriverSeat"
		s.Away = if s.Riding then 0 else (s.Chassis.Position - camera.CFrame.Position).Magnitude
		s.Heard, s.Full = false, false
		local driver = s.Rig:FindFirstChild("DriverSeat") :: any
		local used = (driver and driver.Occupant ~= nil) or s.Chassis.AssemblyLinearVelocity.Magnitude > 3
		if s.Away < HEAR_WITHIN and used and not car:GetAttribute("Wrecked") then
			s.Heard = true
			table.insert(ranked, s)
		end
	end
	table.sort(ranked, function(a, b) return a.Away < b.Away end)
	local others = if CarSense.Quality() < 1 then 1 else 2
	for _, s in ranked do
		if s.Riding then
			s.Full = true
		elseif others > 0 and s.Away < FULL_WITHIN then
			s.Full = true
			others -= 1
		end
	end
	for car in seen do
		if not car.Parent then
			seen[car].Heard = false
			seen[car] = nil
		end
	end
	return ranked
end

return CarSense
