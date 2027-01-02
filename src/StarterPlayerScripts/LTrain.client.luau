--!strict




local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Doppler = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Doppler"))
local TrainInside = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("TrainInside"))
local LTrack = require(ReplicatedStorage:WaitForChild("LTrack")) :: any
local Template = ReplicatedStorage:WaitForChild("LTrainCar", 60) :: Model?
if not Template then return end

local EVERY = 140
local SPEED = 62
local CARS = 4
local SPACING = 51
local SIDE = 6.4
local CAR_LENGTH = 50
local INSIDE = 20
local FAR = 900
local SOUND_NEAR, SOUND_FAR = 45, 420
local SOUNDS = { "rbxassetid://9116330273", "rbxassetid://9116330286" }
local SEEN = 150
local LAMPS = 2
local MOST = if UserInputService.TouchEnabled then 3 else 7

local TRAIN = CARS * SPACING
local RUN = LTrack.Length + TRAIN
local folder = Instance.new("Folder")
folder.Name = "LTrain"
folder.Parent = workspace

type Car = { Model: Model, Root: BasePart, Inside: TrainInside.Inside }
local cars: { Car } = {}
for i = 1, CARS do
	local model = Template:Clone()
	model.Name = "Car" .. i
	local space = model:FindFirstChild("Glow") :: BasePart
	cars[i] = { Model = model, Root = model.PrimaryPart :: BasePart, Inside = TrainInside.Fit(model, space, i, LAMPS, MOST) }
end


local speaker = Instance.new("Part")
speaker.Name = "Speaker"
speaker.Anchored, speaker.CanCollide, speaker.CanQuery, speaker.CanTouch = true, false, false, false
speaker.Transparency = 1
speaker.Size = Vector3.one
speaker.Parent = folder
local sounds: { Sound } = {}
for i, id in SOUNDS do
	local sound = Instance.new("Sound")
	sound.SoundId = id
	sound.Looped = true
	sound.Volume = 0
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = SOUND_NEAR
	sound.RollOffMaxDistance = SOUND_FAR
	sound.Parent = speaker
	sounds[i] = sound
end

local bend = Doppler.New()
local running = false
local lastLight: boolean? = nil

local function Stop()
	running = false
	for _, car in cars do car.Model.Parent = nil end
	for _, sound in sounds do sound:Stop() end
end

local function Lights(on: boolean)
	if lastLight == on then return end
	lastLight = on
	for _, car in cars do car.Inside.Light(on) end
end

RunService.PreRender:Connect(function(dt: number)
	local now = workspace:GetServerTimeNow()
	local trip = math.floor(now / EVERY)
	local travelled = (now - trip * EVERY) * SPEED
	if travelled > RUN then
		if running then Stop() end
		return
	end
	local north = trip % 2 == 0
	local camera = workspace.CurrentCamera.CFrame.Position
	local sound = sounds[trip // 2 % #sounds + 1]
	if not running then
		running = true
		sound.TimePosition = 0
		sound:Play()
	end
	Lights(Lighting.ClockTime < 6.5 or Lighting.ClockTime > 17.5)

	local nearest, best = nil :: Vector3?, math.huge
	for i, car in cars do
		local along = travelled - (i - 1) * SPACING - CAR_LENGTH / 2
		local d = if north then along else LTrack.Length - along
		local shown = d > INSIDE and d < LTrack.Length - INSIDE
		if shown then
			local cf = LTrack.CarAt(d, CAR_LENGTH, if north then SIDE else -SIDE)
			local away = (cf.Position - camera).Magnitude
			if away < best then nearest, best = cf.Position, away end
			shown = away < FAR
			if shown then

				car.Root.CFrame = cf * CFrame.Angles(0, if north then math.pi / 2 else -math.pi / 2, 0)
				car.Inside.Look(camera)
				if away < SEEN then car.Inside.Move(now % 3600) end
			end
		end
		local parent = if shown then folder else nil
		if car.Model.Parent ~= parent then car.Model.Parent = parent end
	end
	if nearest then
		speaker.Position = nearest + Vector3.new(0, 4, 0)
		sound.PlaybackSpeed = Doppler.Moved(bend, speaker, dt)

		sound.Volume = 1.1 * math.clamp(math.min(travelled, RUN - travelled) / (SPEED * 3), 0, 1)
	end
end)
