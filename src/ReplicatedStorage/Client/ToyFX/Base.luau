--!strict


local Debris = game:GetService("Debris")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Client = ReplicatedStorage:WaitForChild("Client")
local Blast = require(Client:WaitForChild("Blast"))
local BlastSums = require(Client:WaitForChild("BlastSums"))
local CameraFeel = require(Client:WaitForChild("CameraFeel"))
local CarSense = require(Client:WaitForChild("CarSense"))
local Kit = require(Client:WaitForChild("BanShow"):WaitForChild("Kit"))

local Base = {}
Base.Blast, Base.BlastSums, Base.Kit = Blast, BlastSums, Kit

function Base.Low(): boolean return CarSense.Quality() < 1 end
function Base.Now(): number return workspace:GetServerTimeNow() end
function Base.Eye(): Vector3 return workspace.CurrentCamera.CFrame.Position end
function Base.Far(at: Vector3): number return (at - Base.Eye()).Magnitude end



type Run = (t: number, dt: number) -> boolean?
local runs: { { From: number, Do: Run } } = {}
local stepping: RBXScriptConnection? = nil
Base.ByHand = false
local clock = 0

function Base.Step(dt: number)
	clock += dt
	for i = #runs, 1, -1 do
		local one = runs[i]
		local ok, over = pcall(one.Do, clock - one.From, dt)
		if not ok then warn("[ToyFX]", over) end
		if not ok or over then table.remove(runs, i) end
	end
end

function Base.Every(run: Run)
	table.insert(runs, { From = clock, Do = run })
	if stepping or Base.ByHand then return end
	stepping = RunService.RenderStepped:Connect(function(dt)
		Base.Step(math.min(dt, 0.1))
		if #runs == 0 and stepping then
			stepping:Disconnect()
			stepping = nil
		end
	end)
end
function Base.After(seconds: number, run: () -> ())
	Base.Every(function(t)
		if t < seconds then return false end
		run()
		return true
	end)
end



local holder: BasePart? = nil

function Base.Holder(): BasePart
	if holder and holder.Parent then return holder end
	local new = Kit.Part("ToyFX", Vector3.one * 0.1, workspace)
	new.CFrame = CFrame.identity
	holder = new
	return new
end
function Base.Point(at: Vector3): Attachment
	local new = Instance.new("Attachment")
	new.Position = at
	new.Parent = Base.Holder()
	return new
end
function Base.Light(parent: Instance, colour: Color3, range: number, bright: number): PointLight
	local new = Instance.new("PointLight")
	new.Color, new.Range, new.Brightness, new.Shadows = colour, math.min(range, 60), bright, false
	new.Parent = parent
	return new
end

function Base.Stop(thing: Instance, seconds: number?)
	for _, one in { thing, table.unpack(thing:GetDescendants()) } do
		if one:IsA("ParticleEmitter") or one:IsA("Trail") or one:IsA("Beam") or one:IsA("Light") then (one :: any).Enabled = false end
	end
	Debris:AddItem(thing, seconds or 4)
end


local missing = false
function Base.Piece(name: string, parent: Instance?): Model?
	local pieces = ReplicatedStorage:FindFirstChild("ToyPieces")
	local gears = ReplicatedStorage:FindFirstChild("GearPieces")
	local piece = pieces and pieces:FindFirstChild(name) or gears and gears:FindFirstChild(name)
	if not piece or not piece:IsA("Model") then
		if not missing then warn("[ToyFX] ReplicatedStorage.ToyPieces or GearPieces is missing (tools/studio/toys.luau, gears.luau): drawn without " .. name) end
		missing = true
		return nil
	end
	local new = piece:Clone()
	for _, part in new:GetDescendants() do
		if part:IsA("BasePart") then part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false end
	end
	new.Parent = parent or Base.Holder()
	return new
end


local rays = RaycastParams.new()
rays.RespectCanCollide = true
rays.CollisionGroup = "BulletCasings"
function Base.Under(at: Vector3, far: number?): RaycastResult?
	return workspace:Raycast(at, Vector3.new(0, -(far or 60), 0), rays)
end


type Kept = { Wire: any, Busy: boolean }
local wires: { [string]: { Kept } } = {}
function Base.Wire(count: number, colour: Color3, glow: boolean): (any, () -> ())
	local name = count .. colour:ToHex() .. tostring(glow)
	local pile = wires[name] or {}
	wires[name] = pile
	local one: Kept? = nil
	for _, kept in pile do
		if not kept.Busy then one = kept break end
	end
	if not one then
		one = { Wire = Kit.Wire(Base.Holder(), count, colour, glow), Busy = false }
		table.insert(pile, one :: Kept)
	end
	local mine = one :: Kept
	mine.Busy = true
	return mine.Wire, function()
		mine.Wire:Off()
		mine.Busy = false
	end
end


local punch, punchAt = 0, -math.huge
function Base.Punch(degrees: number, seconds: number)
	punch, punchAt = degrees * CameraFeel.Share, clock
	local mine = clock
	Base.Every(function(t)
		if mine ~= punchAt then return true end
		CameraFeel.Punch = punch * (1 - math.clamp(t / seconds, 0, 1)) ^ 2
		if t >= seconds then CameraFeel.Punch = 0 return true end
		return false
	end)
end



export type Voice = { Loud: number?, Speed: number?, Heard: number?, Near: number?, Skip: number?, Loop: boolean?, Late: boolean?, Lasts: number? }
local LOUDEST = 3


function Base.Say(id: number | string, at: any, voice: Voice?): Sound
	local with: Voice = voice or {}
	local parent: Instance, spot = Base.Holder(), nil :: Vector3?
	if typeof(at) == "Vector3" then
		spot = at
		parent = Base.Point(at)
	elseif typeof(at) == "Instance" then
		parent = at
		if at:IsA("BasePart") then spot = at.Position end
	end
	local sound = Instance.new("Sound")
	sound.SoundId, sound.Volume, sound.PlaybackSpeed, sound.Looped = if type(id) == "string" then id else "rbxassetid://" .. id, math.min(with.Loud or 1, LOUDEST), with.Speed or 1, with.Loop == true
	sound.RollOffMode, sound.RollOffMinDistance, sound.RollOffMaxDistance = Enum.RollOffMode.InverseTapered, with.Near or 30, with.Heard or 900
	if with.Skip then sound.TimePosition = with.Skip end
	if at == nil then
		parent = game:GetService("SoundService")
	end
	sound.Parent = parent
	local function Go()
		sound:Play()
		if with.Skip then sound.TimePosition = with.Skip end
	end
	local wait = if with.Late and spot then BlastSums.Delay(Base.Far(spot)) else 0
	if wait > 0.05 then Base.After(wait, Go) else Go() end
	if not with.Loop then
		local lasts = with.Lasts or 12
		Base.After(wait + lasts, function() Base.Hush(sound, 0.4) end)
	end
	return sound
end
function Base.Hush(sound: Sound, seconds: number)
	if not sound.Parent then return end
	local from = sound.Volume
	Base.Every(function(t)
		if t < seconds and sound.Parent then
			sound.Volume = from * (1 - t / seconds)
			return false
		end
		local place = sound.Parent
		if place and place:IsA("Attachment") and #place:GetChildren() == 1 then place:Destroy() else sound:Destroy() end
		return true
	end)
end


function Base.Ring(at: CFrame, wide: number, seconds: number, colour: Color3, solid: number, picture: string?)
	local ring = Kit.Flat("Ring", 1, picture or Kit.RING, Enum.NormalId.Top, 2, Base.Holder())
	ring.Image.ImageColor3 = colour
	Base.Every(function(t)
		local share = t / seconds
		if share >= 1 then
			ring.Part:Destroy()
			return true
		end
		Kit.Lay(ring, at, wide * (1 - (1 - share) ^ 2.6), solid * (1 - share) ^ 1.4)
		return false
	end)
end


function Base.Smoke(name: string, parent: Instance, props: { [string]: any }): ParticleEmitter
	local emitter = Blast.Puffs(name, props)
	emitter.Parent = parent
	return emitter
end

return Base
