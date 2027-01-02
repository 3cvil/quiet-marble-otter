


local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Client = script.Parent
local Blast = require(Client:WaitForChild("Blast"))
local BlastSums = require(Client:WaitForChild("BlastSums"))
local CarFire = require(Client:WaitForChild("CarFire"))
local CarSense = require(Client:WaitForChild("CarSense"))
local CarWear = require(Client:WaitForChild("CarWear"))
local Effects = require(Client:WaitForChild("Effects"))

local CarMended = {}

CarMended.Takes = 1.5
local SEEN = 120
local EACH = 0.26
local WRENCH, SHUT = 9116322910, 9113819689

local function Sound(at: Attachment, id: number, volume: number, speed: number)
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed = "rbxassetid://" .. id, volume, speed
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 10, SEEN
	sound.Parent = at
	sound:Play()
end

local function Spot(part: BasePart, at: Vector3): Attachment
	local spot = Instance.new("Attachment")
	spot.Name, spot.Position, spot.Parent = "Mended", at, part
	Debris:AddItem(spot, 4)
	return spot
end

function CarMended.Play(car: Model)
	local seat = car:FindFirstChild("DriverSeat", true)
	if Effects.Replaying() or not seat or not seat:IsA("BasePart") or (seat.Position - Workspace.CurrentCamera.CFrame.Position).Magnitude > SEEN then return end
	local rig = car:FindFirstChild("Car Rig")
	local holders = rig and rig:FindFirstChild("Wheels")
	for _, name in CarWear.Names do
		local holder = holders and holders:FindFirstChild(name)
		local hub = holder and holder:FindFirstChild("Wheel")
		if not car.Parent then return end
		if hub and hub:IsA("BasePart") then
			local side = if seat.CFrame:PointToObjectSpace(hub.Position).X < 0 then -1 else 1

			local spot = Spot(seat, seat.CFrame:PointToObjectSpace(hub.Position) + Vector3.new(side * 0.7, 0, 0))
			Sound(spot, WRENCH, 0.9, 0.9 + math.random() * 0.25)
			local sparks = Blast.Embers("MendSparks", 5)
			sparks.Lifetime, sparks.Enabled, sparks.Parent = NumberRange.new(0.15, 0.5), false, spot
			sparks:Emit(math.floor(10 * CarSense.Quality()))
		end
		task.wait(EACH)
	end
	if not car.Parent then return end
	local bonnet = Spot(seat, CarFire.Engine(car, seat))
	local steam = Blast.Puffs("MendSteam", { Lifetime = NumberRange.new(0.6, 1.3), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(45, 45), Drag = 2,
		Color = ColorSequence.new(Color3.fromRGB(240, 240, 240)), Size = NumberSequence.new(1, 3.4), Transparency = NumberSequence.new(0.6, 1),
		Acceleration = Vector3.new(BlastSums.Wind.X, 3, BlastSums.Wind.Z) })
	steam.Enabled, steam.Parent = false, bonnet
	steam:Emit(math.floor(9 * CarSense.Quality()))
	Sound(bonnet, SHUT, 1.8, 0.8)
end

function CarMended.Watch(car: Model)
	car:GetAttributeChangedSignal("MendedAt"):Connect(function()
		if car:GetAttribute("MendedAt") then CarMended.Play(car) end
	end)
end

return CarMended
