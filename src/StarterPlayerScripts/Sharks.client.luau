



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local WarningText = require(ReplicatedStorage:WaitForChild("WarningText"))
local WaterCraft = require(ReplicatedStorage:WaitForChild("WaterCraft"))
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Sharks")
local Make = UIStyle.Make
local LocalPlayer = Players.LocalPlayer

local SURFACE = WaterCraft.Surface
local SEEN = 350
local MOST = 3
local LENGTH, DEEPEST = 15, 6
local FIN = 1.8
local CIRCLING = 14
local WIDE, CLOSE = 60, 14
local SPEED = 21
local BITE_PITCH = math.rad(35)
local DRAG_TIME = 1.6
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPLASH, THUMP = "rbxassetid://9120585252", "rbxassetid://9120915564"

local UNDER: ScreenGrade.Look = { Brightness = -0.75, Tint = Color3.fromRGB(150, 190, 215) }

local FLAT = Vector3.new(1, 0, 1)
local sharks: { [Model]: any } = {}
local stepping: RBXScriptConnection?



local function IsTail(part: Instance, model: Model): boolean
	local at: Instance? = part
	while at and at ~= model do
		local name = at.Name:lower():gsub("detail", "")
		if name:find("tail", 1, true) then return true end
		at = at.Parent
	end
	return false
end


local function Bounds(part: BasePart, root: BasePart): (Vector3, Vector3)
	local at = root.CFrame:ToObjectSpace(part.CFrame)
	local half = (at.RightVector:Abs() * part.Size.X + at.UpVector:Abs() * part.Size.Y + at.LookVector:Abs() * part.Size.Z) / 2
	return at.Position - half, at.Position + half
end

local function Measure(model: Model, root: BasePart): (Vector3, Vector3)
	local low, high = Vector3.one * math.huge, Vector3.one * -math.huge
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") and part.Transparency < 1 then
			local a, b = Bounds(part, root)
			low, high = low:Min(a), high:Max(b)
		end
	end
	return low, high
end

local function Build(template: Model): any
	local model = template:Clone()
	local root = model.PrimaryPart :: BasePart
	local low, high = Measure(model, root)
	model:ScaleTo(model:GetScale() * math.min(LENGTH / (high.Z - low.Z), DEEPEST / (high.Y - low.Y)))
	low, high = Measure(model, root)
	local parts, offsets, tail, hinge = {}, {}, {}, math.huge
	for _, item in model:GetDescendants() do
		if item:IsA("JointInstance") or item:IsA("WeldConstraint") then
			item:Destroy()
		elseif item:IsA("BasePart") then
			item.Anchored, item.CanCollide, item.CanQuery, item.CanTouch, item.CastShadow = true, false, false, false, false
			table.insert(parts, item)
			table.insert(offsets, root.CFrame:ToObjectSpace(item.CFrame))
			if IsTail(item, model) then
				tail[#parts] = true
				hinge = math.min(hinge, (Bounds(item, root)).Z)
			end
		end
	end
	return { Model = model, Parts = parts, Offsets = offsets, Frames = table.create(#parts), Tail = tail,
		Hinge = if next(tail) then CFrame.new(0, 0, hinge) else nil, Swim = SURFACE + FIN - high.Y, Mouth = -low.Z * 0.85 }
end



local function Effects(shark: any)
	local spot = Make("Attachment", { Name = "Shark", WorldPosition = Vector3.new(shark.At.X, SURFACE + 0.1, shark.At.Z), Parent = workspace.Terrain })
	shark.Spot = spot

	shark.Foam = Make("ParticleEmitter", {
		Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(235, 244, 248)), LightInfluence = 1, Rate = 0,
		Orientation = Enum.ParticleOrientation.VelocityPerpendicular, EmissionDirection = Enum.NormalId.Top,
		Speed = NumberRange.new(0.04), SpreadAngle = Vector2.zero, Lifetime = NumberRange.new(1, 1.8), Rotation = NumberRange.new(0, 360),
		Size = NumberSequence.new(0.8, 2.6), Transparency = NumberSequence.new(0.45, 1), Parent = spot,
	})
	shark.Spray = Make("ParticleEmitter", {
		Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(240, 247, 250)), LightInfluence = 1, Enabled = false,
		Lifetime = NumberRange.new(0.6, 1.2), Speed = NumberRange.new(12, 30), SpreadAngle = Vector2.new(38, 38), Acceleration = Vector3.new(0, -45, 0),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60), Drag = 1, EmissionDirection = Enum.NormalId.Top,
		Size = NumberSequence.new(1.4, 5), Transparency = NumberSequence.new(0.2, 1), Parent = spot,
	})
	local function Noise(id: string, pitch: number): Sound
		return Make("Sound", { SoundId = id, PlaybackSpeed = pitch, RollOffMode = Enum.RollOffMode.InverseTapered,
			RollOffMinDistance = 30, RollOffMaxDistance = 220, Parent = spot })
	end
	shark.Splash, shark.Thump = Noise(SPLASH, 0.8), Noise(THUMP, 0.35)
	shark.Splash.Volume = 1.4
end

local function Strike(shark: any)
	shark.Spray:Emit(40)
	shark.Foam:Emit(8)
	shark.Splash:Play()
	if shark.Player ~= LocalPlayer then return end
	ScreenGrade.Pulse("Shark", UNDER, 1, 0.35, 1.1)
end



local function Remove(shark: any)
	sharks[shark.Character] = nil
	shark.Model:Destroy()
	shark.Spot:Destroy()
	if not next(sharks) and stepping then
		stepping:Disconnect()
		stepping = nil
	end
end

local function Place(shark: any, pitch: number, dt: number, rush: boolean)
	shark.Pitch = pitch
	shark.Phase += dt * (if rush then 15 else 6)
	local sway = math.sin(shark.Phase + 1) * (if shark.Hinge then 0.05 else 0.13)
	local root = CFrame.lookAlong(shark.At, shark.Look) * CFrame.Angles(pitch, 0, 0) * CFrame.Angles(0, sway, 0)
	local tail = root
	if shark.Hinge then tail = root * shark.Hinge * CFrame.Angles(0, math.sin(shark.Phase) * 0.4, 0) * shark.Hinge:Inverse() end
	for i, offset in shark.Offsets do shark.Frames[i] = (if shark.Tail[i] then tail else root) * offset end
	workspace:BulkMoveTo(shark.Parts, shark.Frames, Enum.BulkMoveMode.FireCFrameChanged)
	shark.Spot.WorldPosition = Vector3.new(shark.At.X, SURFACE + 0.1, shark.At.Z)
	shark.Foam.Rate = if shark.At.Y > shark.Swim - FIN then 12 else 0
end

local function Circle(shark: any, dt: number, closing: number)
	local radius = WIDE + (CLOSE - WIDE) * closing
	shark.Centre += (shark.Prey * FLAT - shark.Centre) * math.min(dt * 2, 1)
	shark.Angle += shark.Way * SPEED / radius * dt
	local goal = shark.Centre + Vector3.new(math.cos(shark.Angle) * radius, shark.Swim, math.sin(shark.Angle) * radius)
	local step = (goal - shark.At) * math.min(dt * 4, 1)
	shark.At += step
	local way = step * FLAT
	if way.Magnitude > 0.01 then shark.Look = shark.Look:Lerp(way.Unit, math.min(dt * 6, 1)).Unit end
	shark.NextThump -= dt
	if shark.NextThump <= 0 then
		shark.NextThump = 1.5 - closing
		shark.Thump.Volume = 0.5 + closing * 0.9
		shark.Thump:Play()
	end
	Place(shark, shark.Pitch * math.exp(-5 * dt), dt, false)
end


local function Lunge(shark: any, dt: number, bite: number, dead: boolean)
	local now = workspace:GetServerTimeNow()
	if not shark.LungeAt then shark.LungeAt, shark.From = now, shark.At end
	local u = if dead or shark.Bitten then 1 else math.clamp((now - shark.LungeAt) / math.max(bite - shark.LungeAt, 0.35), 0, 1)
	local off = (shark.Prey - shark.From) * FLAT
	local way = if off.Magnitude > 1 then off.Unit else shark.Look
	shark.Look = shark.Look:Lerp(way, math.min(dt * 9, 1)).Unit
	local pitch = BITE_PITCH * u ^ 3
	local goal = shark.Prey - way * shark.Mouth * math.cos(pitch) + Vector3.new(0, 0.5 - math.sin(pitch) * shark.Mouth, 0)
	shark.At = shark.From:Lerp(goal, u * u) - Vector3.new(0, 3 * math.sin(u * math.pi), 0)
	if u == 1 and not shark.Bitten then
		shark.Bitten = os.clock()
		Strike(shark)
	end
	Place(shark, pitch, dt, true)
end


local function Drag(shark: any, dt: number, torso: BasePart?)
	local t = os.clock() - shark.Bitten
	if t > DRAG_TIME then return Remove(shark) end
	shark.At += shark.Look * 10 * dt - Vector3.new(0, 3.5 * dt, 0)
	local pitch = BITE_PITCH - math.rad(55) * math.min(t / 0.8, 1)
	Place(shark, pitch, dt, true)
	if torso and shark.Player == LocalPlayer then
		local mouth = (CFrame.lookAlong(shark.At, shark.Look) * CFrame.Angles(pitch, 0, 0) * CFrame.new(0, 0, -shark.Mouth)).Position
		local pull = (mouth - torso.Position) * 8
		torso.AssemblyLinearVelocity = if pull.Magnitude > 30 then pull.Unit * 30 else pull
	end
end

local function Leave(shark: any, dt: number)
	if os.clock() - shark.LeftAt > 2.5 then return Remove(shark) end
	shark.At += shark.Look * SPEED * dt - Vector3.new(0, 3 * dt, 0)
	Place(shark, shark.Pitch * math.exp(-5 * dt), dt, false)
end

local function Step(shark: any, dt: number)
	local character = shark.Character
	local torso = character:FindFirstChild("Torso") :: BasePart?
	if torso then shark.Prey = torso.Position end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local dead = not humanoid or humanoid.Health <= 0
	local started, bite = character:GetAttribute("SharkAt"), character:GetAttribute("SharkBite")
	if not bite then shark.LungeAt, shark.Bitten = nil, nil end
	if not shark.LeftAt and (not started or not character.Parent or dead and not bite) then shark.LeftAt = os.clock() end
	if shark.LeftAt then
		Leave(shark, dt)
	elseif dead and shark.Bitten then
		Drag(shark, dt, torso)
	elseif bite then
		Lunge(shark, dt, bite, dead)
	else
		Circle(shark, dt, math.clamp((workspace:GetServerTimeNow() - shark.Since) / CIRCLING, 0, 1))
	end
end

local function Start(player: Player, character: Model, prey: Vector3)
	local template = ReplicatedStorage:FindFirstChild("Shark")
	if not (template and template:IsA("Model") and template.PrimaryPart) then return end
	local shark = Build(template)
	shark.Player, shark.Character, shark.Prey, shark.Centre = player, character, prey, prey * FLAT
	shark.Angle, shark.Way = math.random() * math.pi * 2, if math.random() < 0.5 then 1 else -1
	local out = Vector3.new(math.cos(shark.Angle), 0, math.sin(shark.Angle))
	shark.Look = Vector3.new(-out.Z, 0, out.X) * shark.Way
	shark.At = shark.Centre + out * WIDE + Vector3.new(0, shark.Swim - 6, 0)
	shark.Phase, shark.Pitch, shark.NextThump = 0, 0, 0.5

	shark.Since = if player == LocalPlayer then workspace:GetServerTimeNow() else character:GetAttribute("SharkAt")
	Effects(shark)
	Place(shark, 0, 0, false)
	shark.Model.Parent = workspace
	sharks[character] = shark
	if player == LocalPlayer then WarningText.Show("Shark", 3) end
	stepping = stepping or RunService.PreSimulation:Connect(function(dt)
		for _, each in sharks do Step(each, dt) end
	end)
end

local sinceHeard = 0
while true do
	local dt = task.wait(0.25)
	local eye, others = workspace.CurrentCamera.CFrame.Position, 0
	for _, shark in sharks do
		if shark.Player ~= LocalPlayer then others += 1 end
	end
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character or not character:GetAttribute("SharkAt") or sharks[character] then continue end
		local torso = character:FindFirstChild("Torso") :: BasePart?
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not torso or not humanoid or humanoid.Health <= 0 then continue end
		if player ~= LocalPlayer then
			if others >= MOST or (torso.Position - eye).Magnitude > SEEN then continue end
			others += 1
		end
		Start(player, character, torso.Position)
	end
	local mine = LocalPlayer.Character and sharks[LocalPlayer.Character]
	sinceHeard = if mine then sinceHeard + dt else 1
	if mine and sinceHeard >= 1 then
		sinceHeard = 0
		remote:FireServer()
	end
end
