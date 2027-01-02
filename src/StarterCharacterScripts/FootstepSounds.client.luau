


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local StepSounds = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("StepSounds"))

local player = Players.LocalPlayer
local character = script.Parent
if character ~= player.Character then return end
local humanoid = character:WaitForChild("Humanoid") :: Humanoid
local root = character:WaitForChild("HumanoidRootPart") :: BasePart
local torso = character:WaitForChild("Torso")
for _, name in { "Right Hip", "Left Hip" } do torso:WaitForChild(name) end
local feet = StepSounds.Feet(root, torso) :: StepSounds.Feet

local CLOTH, CLOTH_LENGTH = 9113533613, 0.35
local CLOTH_MOVE, CLOTH_STEP, CLOTH_JUMP = 0.25, 0.08, 0.15

local sounds: { [number]: Sound } = {}
local function Ready(id: number): Sound
	local sound = sounds[id]
	if not sound then
		sound = Instance.new("Sound")
		sound.Name = "Step"
		sound.SoundId = "rbxassetid://" .. id
		sound.SoundGroup = SoundService:FindFirstChild("Footsteps") :: SoundGroup
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMaxDistance = 60
		sound.Parent = root
		sounds[id] = sound
	end
	return sound
end

for _, set in { StepSounds.Sets.ConcreteWalk, StepSounds.Sets.ConcreteRun } do
	for _, id in set.Ids do Ready(id) end
end
for _, id in StepSounds.Thuds do Ready(id) end
local cloth = Ready(CLOTH)
cloth.PlaybackRegionsEnabled = true
cloth.PlaybackRegion = NumberRange.new(0, CLOTH_LENGTH)

local function Play(id: number, volume: number, pitch: number)
	local sound = Ready(id)
	sound.Volume, sound.PlaybackSpeed, sound.TimePosition = volume, pitch, 0
	sound:Play()
end
local function Rustle(volume: number) Play(CLOTH, volume, 0.9 + math.random() * 0.2) end

local lastStep = 0
local ground = Enum.Material.Concrete
local falling = 0

local function PlayStep(speed: number)
	character:SetAttribute("StepAt", os.clock())
	local gait = StepSounds.Gait(character, speed)
	Play(StepSounds.Pick(character, ground, gait))
	if gait == "Crouch" then Rustle(CLOTH_STEP) end
end

local function Land(speed: number)
	local thud, volume = StepSounds.Landing(speed)
	if not thud or player:GetAttribute("InMenu") or character:GetAttribute("Downed") or humanoid.SeatPart then return end
	lastStep = os.clock()
	Play(StepSounds.Pick(character, ground, "Sprint"))
	Play(thud, volume, 0.95 + math.random() * 0.1)
end

RunService.PostSimulation:Connect(function(dt)
	if humanoid.Health <= 0 then return end
	local velocity = root.AssemblyLinearVelocity
	local under = humanoid.FloorMaterial
	falling = StepSounds.Falling(falling, -velocity.Y, dt)
	local onGround = under ~= Enum.Material.Air and under ~= Enum.Material.Water
	if onGround then
		ground = under
		if velocity.Y > -5 and falling > 0 then
			Land(falling)
			falling = 0
		end
	end

	if StepSounds.Landed(feet, dt) then
		local now = os.clock()
		local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
		if speed > 2 and onGround and now - lastStep > StepSounds.MIN_GAP then
			lastStep = now
			PlayStep(speed)
		end
	end
end)

humanoid.StateChanged:Connect(function(_, new)
	if new ~= Enum.HumanoidStateType.Jumping then return end
	lastStep = os.clock()
	Play(StepSounds.Pick(character, ground, "Walk"))
	Rustle(CLOTH_JUMP)
end)
character:GetAttributeChangedSignal("Crouching"):Connect(function()
	if humanoid.Health > 0 then Rustle(CLOTH_MOVE) end
end)
