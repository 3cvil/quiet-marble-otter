--!strict



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Horn") :: RemoteEvent
local Doppler = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Doppler"))


type Horn = { Id: number, Speed: number, Volume: number, Reach: number, From: number, To: number, Rings: boolean? }
local BELL: Horn = { Id = 9125390528, Speed = 1, Volume = 1.1, Reach = 130, From = 0.05, To = 1.6, Rings = true }
local CAR: Horn = { Id = 75630569167524, Speed = 1, Volume = 0.85, Reach = 320, From = 0.6, To = 4.2 }
local HORN: Horn = { Id = 75630569167524, Speed = 1.22, Volume = 0.7, Reach = 260, From = 0.6, To = 4.2 }
local OWN: { [string]: Horn } = {
	["Vento 125"] = { Id = 6472484477, Speed = 1.35, Volume = 1, Reach = 200, From = 3.6, To = 6.8 },
	["Haulmark Pickup"] = { Id = 6372023592, Speed = 0.92, Volume = 1.6, Reach = 340, From = 4.2, To = 6.4 },
	["Brute Bastion"] = { Id = 71276050546726, Speed = 0.9, Volume = 3.6, Reach = 420, From = 0.7, To = 2.7 },
	Dubstepper = { Id = 6671880732, Speed = 0.88, Volume = 1.7, Reach = 400, From = 6, To = 8.3 },
	["Mobility Scooter"] = { Id = 75630569167524, Speed = 1.6, Volume = 0.3, Reach = 110, From = 0.6, To = 4.2 },
}
local SHORTEST = 0.16
local FADE = 0.07
local GAP = 0.2

local BikeHorn = {}

local function End(sound: Sound)
	if sound.Name ~= "Horn" then return end
	sound.Name = "HornOver"
	if sound:GetAttribute("Rings") then
		sound.Looped = false
		sound.Ended:Once(function() sound:Destroy() end)
		return
	end
	local still = SHORTEST - (os.clock() - (sound:GetAttribute("At") :: number))
	task.delay(math.max(still, 0), function()
		TweenService:Create(sound, TweenInfo.new(FADE), { Volume = 0 }):Play()
		task.wait(FADE)
		sound:Destroy()
	end)
end

local function Stop(bike: Model)
	local rig = bike:FindFirstChild("Car Rig")
	local chassis = rig and rig:FindFirstChild("Chassis")
	local sound = chassis and chassis:FindFirstChild("Horn")
	if sound and sound:IsA("Sound") then End(sound) end
end

local function Play(bike: Model)
	local rig = bike:FindFirstChild("Car Rig")
	local chassis = rig and rig:FindFirstChild("Chassis")
	if not chassis then return end
	local old = chassis:FindFirstChild("Horn")
	if old then old:Destroy() end
	local horn = OWN[bike:GetAttribute("SaveId") or bike.Name] or (if bike:GetAttribute("Bicycle") then BELL elseif bike:GetAttribute("Bike") then HORN else CAR)
	local sound = Instance.new("Sound")
	sound.Name = "Horn"
	sound.SoundId = "rbxassetid://" .. horn.Id
	sound.PlaybackSpeed, sound.Volume = horn.Speed, horn.Volume
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 14, horn.Reach
	sound.PlaybackRegionsEnabled, sound.LoopRegion, sound.Looped = true, NumberRange.new(horn.From, horn.To), true
	sound:SetAttribute("At", os.clock())
	sound:SetAttribute("Rings", horn.Rings)
	sound.Parent = chassis
	sound:Play()
	local bend, step = Doppler.New(), nil :: RBXScriptConnection?
	step = RunService.Heartbeat:Connect(function(dt: number)
		if sound.Parent then sound.PlaybackSpeed = horn.Speed * Doppler.Step(bend, chassis, dt) elseif step then step:Disconnect() end
	end)
end


function BikeHorn.Mine(): Model?
	local character = Players.LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	if not seat or seat.Name ~= "DriverSeat" then return nil end
	local rig = seat.Parent
	local vehicle = rig and rig.Name == "Car Rig" and rig.Parent
	return if vehicle and vehicle:IsA("Model") then vehicle else nil
end

local last = 0
local held: Model? = nil
function BikeHorn.Release()
	local bike = held
	if not bike then return end
	held = nil
	Stop(bike)
	remote:FireServer(false)
end
function BikeHorn.Press()
	local bike = BikeHorn.Mine()
	if not bike or held or os.clock() - last < GAP then return end
	last, held = os.clock(), bike
	Play(bike)
	remote:FireServer(true)
	task.spawn(function()
		while held == bike and BikeHorn.Mine() == bike do task.wait(0.1) end
		if held == bike then BikeHorn.Release() end
	end)
end
UserInputService.WindowFocusReleased:Connect(BikeHorn.Release)

remote.OnClientEvent:Connect(function(bike: Model?, on: boolean)
	if not bike then return end
	if on then Play(bike) else Stop(bike) end
end)

return BikeHorn
