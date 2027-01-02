


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")

local LocalPlayer = Players.LocalPlayer
if not game:IsLoaded() then game.Loaded:Wait() end
SoundService:WaitForChild("Footsteps").Volume = 1

local CollectionService = game:GetService("CollectionService")
local Effects = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Effects"))
local StepSounds = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("StepSounds"))
local SPRINT_SPEED, MIN_GAP = StepSounds.SPRINT_SPEED, StepSounds.MIN_GAP

local FULL_WITHIN = 4
local CAMERA_NEAR = 40

local MAX_WALKERS = 8
local PICK_RANGE = 70
local PICK_EVERY = 0.5
local TICK = 1 / 30



local STRIDE, LOST = 3.6, 7



local EACH = 3
local pool = {}
local function Take(id: number)
	local takes = pool[id]
	if not takes then
		takes = { Next = 0 }
		pool[id] = takes
	end
	takes.Next = takes.Next % EACH + 1
	local take = takes[takes.Next]
	if not take then
		local spot = Instance.new("Attachment")
		spot.Name = "Footstep"
		local sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. id
		sound.SoundGroup = SoundService:FindFirstChild("Footsteps")
		sound.RollOffMode = Enum.RollOffMode.Linear
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 1000, 2000
		sound.Parent = spot
		spot.Parent = workspace.Terrain
		take = { Spot = spot, Sound = sound }
		takes[takes.Next] = take
	end
	return take
end



local function Hearing(point: Vector3): number
	local ear = workspace.CurrentCamera.CFrame.Position
	local distance = (point - ear).Magnitude
	local character = LocalPlayer.Character
	local body = character and character:FindFirstChild("HumanoidRootPart")
	if body and (body.Position - ear).Magnitude < CAMERA_NEAR then
		distance = math.min(distance, (point - body.Position).Magnitude)
	end
	return distance
end


local function Fade(point: Vector3, range: number): number
	return math.clamp((range - Hearing(point)) / (range - FULL_WITHIN), 0, 1)
end
local function PlayAt(point: Vector3, id: number, volume: number, pitch: number)
	local take = Take(id)
	take.Spot.WorldPosition = point
	take.Sound.Volume, take.Sound.PlaybackSpeed, take.Sound.TimePosition = volume, pitch, 0
	take.Sound:Play()
end

local walkers = {}

local function Follow(player: Instance, character: Model, root: BasePart)
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local torso = character:FindFirstChild("Torso")
	local feet = if torso then StepSounds.Feet(root, torso) else nil
	if not (humanoid and feet) then return nil end
	local rays = RaycastParams.new()
	rays.FilterDescendantsInstances = { character }
	rays.RespectCanCollide = true
	rays.IgnoreWater = true
	return { Player = player, Humanoid = humanoid, Root = root, Feet = feet, Rays = rays, LastStep = 0, Travelled = 0, Falling = 0 }
end

local function PickNearest()
	local near = {}
	local function See(player: Instance, character: Model?)
		local root = character and character:FindFirstChild("HumanoidRootPart")
		if not root or player == LocalPlayer or not character:IsDescendantOf(workspace) then return end
		local distance = Hearing(root.Position)
		if distance < PICK_RANGE then table.insert(near, { Distance = distance, Player = player, Character = character, Root = root }) end
	end
	if Effects.Replaying() then
		for _, body in CollectionService:GetTagged("ReplayBody") do See(body, body) end
	else
		for _, player in Players:GetPlayers() do See(player, player.Character) end
	end
	table.sort(near, function(a, b) return a.Distance < b.Distance end)
	local picked = {}
	for i = 1, math.min(#near, MAX_WALKERS) do
		local one = near[i]
		local walker = walkers[one.Character]

		if not walker or walker.Root ~= one.Root or not walker.Feet.Feet[1].Hip.Parent then walker = Follow(one.Player, one.Character, one.Root) end
		picked[one.Character] = walker
	end
	walkers = picked
end

local function Silent(character: Model, walker): boolean
	return walker.Humanoid.Health <= 0 or character:GetAttribute("Downed") or walker.Player:GetAttribute("AdminInvisible")
end
local function GroundUnder(walker): RaycastResult?
	local root = walker.Root
	return workspace:Raycast(root.Position, -Vector3.yAxis * (root.Size.Y * 1.5 + walker.Humanoid.HipHeight + 1), walker.Rays)
end

local function PlayStep(character: Model, walker)
	if Silent(character, walker) then return end
	local humanoid, root = walker.Humanoid, walker.Root

	local state = humanoid:GetState()
	if walker.Player == character then
		if not character:GetAttribute("OnGround") then return end
	elseif state ~= Enum.HumanoidStateType.Running and state ~= Enum.HumanoidStateType.RunningNoPhysics then
		return
	end
	local ground = GroundUnder(walker)
	if not ground then return end

	local velocity = root.AssemblyLinearVelocity - ground.Instance:GetVelocityAtPosition(ground.Position)
	local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
	if speed < 2 then return end
	local gait = StepSounds.Gait(character, speed)
	local fade = Fade(ground.Position, StepSounds.Gaits[gait].Range)
	if fade <= 0 then return end
	local id, volume, pitch = StepSounds.Pick(character, ground.Material, gait)
	PlayAt(ground.Position, id, volume * fade, pitch)
end


local function PlayLanding(character: Model, walker, speed: number)
	local thud, loud, range = StepSounds.Landing(speed)
	if not thud or Silent(character, walker) or walker.Humanoid.SeatPart or character:GetAttribute("CarriedBy") then return end
	local fade = Fade(walker.Root.Position, range)
	local ground = if fade > 0 then GroundUnder(walker) else nil
	if not ground then return end
	walker.LastStep = os.clock()
	local id, volume, pitch = StepSounds.Pick(character, ground.Material, "Sprint")
	PlayAt(ground.Position, id, volume * fade, pitch)
	PlayAt(ground.Position, thud, loud * fade, 0.95 + math.random() * 0.1)
end

local sincePick = PICK_EVERY
while true do
	local dt = task.wait(TICK)
	sincePick += dt
	if sincePick >= PICK_EVERY then
		sincePick = 0
		PickNearest()
	end
	local now = os.clock()
	for character, walker in walkers do
		local velocity = walker.Root.AssemblyLinearVelocity
		local speed = Vector2.new(velocity.X, velocity.Z).Magnitude
		walker.Falling = StepSounds.Falling(walker.Falling, -velocity.Y, dt)
		if velocity.Y > -5 and walker.Falling > 0 then
			PlayLanding(character, walker, walker.Falling)
			walker.Falling = 0
		end
		local landed = StepSounds.Landed(walker.Feet, dt)
		if speed < 2 then
			walker.Travelled = 0
			continue
		end
		walker.Travelled += speed * dt
		local lost = not landed and walker.Travelled > LOST and speed <= SPRINT_SPEED and not character:GetAttribute("Crouching")
		if (landed or lost) and now - walker.LastStep > MIN_GAP then
			walker.LastStep = now
			walker.Travelled = if lost then LOST - STRIDE else 0
			PlayStep(character, walker)
		end
	end
end
