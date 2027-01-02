

local SoundService = game:GetService("SoundService")
local Workspace = game:GetService("Workspace")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent
local CarExit = require(Client:WaitForChild("CarExit"))
local CarSense = require(Client:WaitForChild("CarSense"))
local CarTyreFX = require(Client:WaitForChild("CarTyreFX"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))

local CarSides = {}

local LOOK_EVERY = 0.1
local REACH = 9
local TOUCHING = 0.4
local FROM = 12
local HOLD = 0.24
local SCRAPE = { Id = 9116892712, Volume = 1.3, From = 0.9, To = 6.4 }

local Material = Enum.Material
local DULL = { [Material.Wood] = true, [Material.WoodPlanks] = true, [Material.Grass] = true, [Material.LeafyGrass] = true, [Material.Fabric] = true,
	[Material.Snow] = true, [Material.Glass] = true, [Material.Plastic] = true, [Material.Ground] = true, [Material.Sand] = true, [Material.Mud] = true }

export type Side = { Gap: number, Along: number, Part: BasePart?, At: Vector3 }
type Look = {
	Left: Side, Right: Side, Turn: number, Since: number, Rays: RaycastParams, ListedAt: number,
	Shape: { Half: number, Long: number }, Until: number, Hard: number, Point: Attachment?, Sparks: ParticleEmitter?, Dust: ParticleEmitter?, Sound: Sound?,
}
local looks: { [CarSense.Seen]: Look } = setmetatable({}, { __mode = "k" }) :: any

local function LookOf(s: CarSense.Seen): Look
	local look = looks[s]
	if not look then
		local rays = RaycastParams.new()
		rays.FilterType, rays.RespectCanCollide = Enum.RaycastFilterType.Exclude, true
		local shell = s.Car:FindFirstChild("Main_Shell", true)
		local long = if shell and shell:IsA("BasePart") then math.max(shell.Size.X, shell.Size.Z) else s.Chassis.Size.Z
		local function Empty(): Side return { Gap = math.huge, Along = 0, Part = nil, At = Vector3.zero } end
		look = {
			Left = Empty(), Right = Empty(), Turn = 1, Since = 0, Rays = rays, ListedAt = -math.huge,
			Shape = { Half = CarExit.Shape(s.Car, s.Chassis).Half, Long = math.min(long, 28) }, Until = 0, Hard = 0,
		}
		looks[s] = look
	end
	return look
end

local function Effects(s: CarSense.Seen, look: Look)
	local at = Instance.new("Attachment")
	at.Name, at.Parent = "Scrape", s.Chassis
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name, sparks.Texture, sparks.Rate = "Sparks", "rbxasset://textures/particles/sparkles_main.dds", 0
	sparks.Lifetime, sparks.Speed, sparks.SpreadAngle = NumberRange.new(0.15, 0.5), NumberRange.new(10, 30), Vector2.new(32, 32)
	sparks.EmissionDirection = Enum.NormalId.Front
	sparks.Acceleration, sparks.Drag = Vector3.new(0, -55, 0), 1
	sparks.Orientation = Enum.ParticleOrientation.VelocityParallel
	sparks.Size, sparks.Squash = NumberSequence.new(0.3, 0), NumberSequence.new(2)
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 226, 160), Color3.fromRGB(255, 120, 40))
	sparks.LightEmission, sparks.LightInfluence, sparks.Brightness = 1, 0, 3
	sparks.Parent = at
	local dust = Instance.new("ParticleEmitter")
	dust.Name, dust.Texture, dust.Rate = "Dust", "rbxasset://textures/particles/smoke_main.dds", 0
	dust.Lifetime, dust.Speed, dust.SpreadAngle = NumberRange.new(0.5, 1.2), NumberRange.new(1, 5), Vector2.new(60, 60)
	dust.Rotation, dust.RotSpeed, dust.Drag, dust.LightInfluence = NumberRange.new(0, 360), NumberRange.new(-40, 40), 2, 1
	dust.Size, dust.Transparency = NumberSequence.new(0.6, 3), NumberSequence.new(0.65, 1)
	dust.Parent = at
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId, sound.Looped, sound.Volume = "Scrape", "rbxassetid://" .. SCRAPE.Id, true, 0
	sound.PlaybackRegionsEnabled, sound.LoopRegion = true, NumberRange.new(SCRAPE.From, SCRAPE.To)
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, 16, 220
	sound.SoundGroup, sound.Parent = CarTyreFX.Group, at
	look.Point, look.Sparks, look.Dust, look.Sound = at, sparks, dust, sound
end

local function Still(look: Look)
	if not look.Point or look.Hard == 0 then return end
	look.Hard = 0
	local sound = look.Sound :: Sound
	sound.Playing, sound.Volume = false, 0;
	(look.Sparks :: ParticleEmitter).Rate, (look.Dust :: ParticleEmitter).Rate = 0, 0
end


local function Reach(s: CarSense.Seen, half: number): number
	local out = if s.Bike then 0 else half
	for _, wheel in s.Wheels do
		out = math.max(out, math.abs(s.Chassis.CFrame:PointToObjectSpace(wheel.Hub.Position).X) + wheel.Radius)
	end
	return math.min(out, 9)
end

local function Sweep(s: CarSense.Seen, look: Look)
	local now = os.clock()
	if now - look.ListedAt > 1 then
		look.ListedAt = now
		local out: { Instance } = { s.Car }
		local temp = Workspace:FindFirstChild("Temp")
		if temp then table.insert(out, temp) end
		for _, player in Players:GetPlayers() do
			if player.Character then table.insert(out, player.Character) end
		end
		look.Rays.FilterDescendantsInstances = out
	end
	look.Turn = -look.Turn
	local side = if look.Turn > 0 then look.Right else look.Left
	local frame = s.Chassis.CFrame
	local way = frame.RightVector * look.Turn
	local half = Reach(s, look.Shape.Half)

	local box = Vector3.new(0.2, 1.2, look.Shape.Long * 0.92)
	local hit = Workspace:Blockcast(frame + frame.UpVector * 1.4, box, way * (half + REACH), look.Rays)
	local body = hit and hit.Instance:FindFirstAncestorOfClass("Model")
	if not hit or math.abs(hit.Normal.Y) > 0.5 or (body and body:FindFirstChildOfClass("Humanoid")) then
		side.Gap, side.Part = math.huge, nil
		return
	end
	local along = s.Velocity - hit.Normal * s.Velocity:Dot(hit.Normal)
	side.Gap, side.Part, side.At, side.Along = hit.Distance - half, hit.Instance, hit.Position, along.Magnitude
	if side.Gap > TOUCHING or along.Magnitude < FROM then return end

	if not look.Point then Effects(s, look) end
	local hard = math.clamp((along.Magnitude - FROM) / 50, 0.15, 1)
	look.Until, look.Hard = now + HOLD, hard
	local at = look.Point :: Attachment
	at.CFrame = frame:ToObjectSpace(CFrame.lookAlong(hit.Position, (hit.Normal * 0.5 + Vector3.yAxis * 0.4 - along.Unit * 0.7).Unit))
	local amount = PlayerSettings.Get("Particles") * CarSense.Quality();
	(look.Sparks :: ParticleEmitter).Rate = if DULL[hit.Material] then 0 else 150 * hard * amount;
	(look.Dust :: ParticleEmitter).Rate = 16 * hard * amount
	local sound = look.Sound :: Sound
	sound.Volume, sound.PlaybackSpeed = SCRAPE.Volume * hard, 0.85 + 0.3 * hard
	if not sound.Playing then sound.Playing = true end
end


function CarSides.Step(s: CarSense.Seen, dt: number): (number, Side, Side)
	local look = LookOf(s)
	look.Since += dt
	if s.Speed < FROM then
		look.Left.Gap, look.Right.Gap = math.huge, math.huge
	elseif look.Since >= LOOK_EVERY then
		look.Since = 0
		Sweep(s, look)
	end
	if look.Hard > 0 and os.clock() > look.Until then Still(look) end
	return look.Hard, look.Left, look.Right
end

function CarSides.Stop(s: CarSense.Seen)
	local look = looks[s]
	if look then Still(look) end
end

return CarSides
