--!strict


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Crawl = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Crawl"))

local LocalPlayer = Players.LocalPlayer
local Controls = require(LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any):GetControls()

local JOINTS = { "RootJoint", "Neck", "Right Shoulder", "Left Shoulder", "Right Hip", "Left Hip" }
local HIT = 10
local FAR = 220



type Mover = { Root: BasePart, At: Attachment, Push: LinearVelocity, Face: AlignOrientation, Yaw: number, Loose: number }
local mover: Mover?
local rays = RaycastParams.new()
rays.FilterType, rays.RespectCanCollide = Enum.RaycastFilterType.Exclude, true

local function Size(character: Model, name: string): Vector3
	local part = character:FindFirstChild(name)
	return if part and part:IsA("BasePart") then part.Size else Vector3.new(1, 2, 1)
end

local function Let()
	if not mover then return end
	mover.At:Destroy()
	mover = nil
end

local function Take(root: BasePart): Mover
	local at, push, face = Instance.new("Attachment"), Instance.new("LinearVelocity"), Instance.new("AlignOrientation")
	at.Name = "Crawl"
	push.Attachment0, push.MaxForce, push.VelocityConstraintMode = at, root.AssemblyMass * 900, Enum.VelocityConstraintMode.Vector
	push.RelativeTo, push.VectorVelocity, push.Enabled = Enum.ActuatorRelativeTo.World, Vector3.zero, false
	face.Mode, face.Attachment0, face.MaxTorque, face.Responsiveness = Enum.OrientationAlignmentMode.OneAttachment, at, root.AssemblyMass * 4000, 14
	push.Parent, face.Parent, at.Parent = at, at, root
	local along = root.CFrame.UpVector
	if Vector3.new(along.X, 0, along.Z).Magnitude < 0.2 then along = root.CFrame.LookVector end
	return { Root = root, At = at, Push = push, Face = face, Yaw = math.atan2(-along.X, -along.Z), Loose = 0 }
end

local function Ground(from: Vector3): number?
	local hit = workspace:Raycast(from + Vector3.new(0, Crawl.STEP, 0), Vector3.new(0, -Crawl.STEP - 2.2, 0), rays)
	return hit and hit.Position.Y
end

local function Drag(character: Model, dt: number, phase: number): number
	local root = character:FindFirstChild("HumanoidRootPart")
	local torso = character:FindFirstChild("Torso")
	if not (root and root:IsA("BasePart") and torso and torso:IsA("BasePart")) or root.Anchored then Let() return 0 end
	if mover and mover.Root ~= root then Let() end
	if not mover then mover = Take(root) end
	local m = mover :: Mover

	if root.AssemblyLinearVelocity.Magnitude > HIT then m.Loose = os.clock() + 0.4 end
	m.Face.Enabled = os.clock() > m.Loose
	if not m.Face.Enabled then
		m.Push.Enabled = false
		return 0
	end
	local steer = Controls:GetMoveVector()
	local look = workspace.CurrentCamera.CFrame.LookVector
	local want = CFrame.Angles(0, math.atan2(-look.X, -look.Z), 0) * Vector3.new(steer.X, 0, steer.Z)
	local pull = math.min(want.Magnitude, 1)
	if pull < 0.1 then pull = 0 end
	if pull > 0 then
		local to = math.atan2(-want.X, -want.Z)
		m.Yaw = Crawl.Turn(m.Yaw, to, dt)
		pull *= math.max(math.cos(to - m.Yaw), 0)
	end

	local others: { Instance } = {}
	for _, player in Players:GetPlayers() do if player.Character then table.insert(others, player.Character) end end
	rays.FilterDescendantsInstances = others
	local flat = Vector3.new(-math.sin(m.Yaw), 0, -math.cos(m.Yaw))
	local ground: { number | false } = {}
	for i, along in Crawl.SPOTS do ground[i] = Ground(root.Position + flat * along) or false end
	local floor, climb = Crawl.Rest(ground)
	m.Face.CFrame = Crawl.Lie(m.Yaw, climb)
	local up = if floor then floor + Crawl.High(Size(character, "Right Leg")) - root.Position.Y else -math.huge
	if up < -1.6 then
		m.Push.Enabled = false
		return 0
	end
	local speed = Crawl.SPEED * pull
	m.Push.Enabled = true
	m.Push.VectorVelocity = flat * speed * Crawl.Surge(phase) + Vector3.new(0, math.clamp(up * 8, -10, 3.5), 0)
	return speed
end



type Body = { Phase: number, Moving: number, Since: number, From: { [string]: CFrame }, On: boolean }
local bodies: { [Model]: Body } = {}

local function Joint(character: Model, torso: Instance, name: string): Motor6D?
	local host = if name == "RootJoint" then character:FindFirstChild("HumanoidRootPart") else torso
	local joint = host and host:FindFirstChild(name)
	return if joint and joint:IsA("Motor6D") and joint.Part0 and joint.Part1 then joint else nil
end

local function Pose(character: Model, body: Body, dt: number, speed: number?)
	local torso = character:FindFirstChild("Torso")
	local root = character:FindFirstChild("HumanoidRootPart")
	if not (torso and root and root:IsA("BasePart")) then return end
	if not character:GetAttribute("Crawling") then
		body.On = false
		for _, name in JOINTS do
			local joint = Joint(character, torso, name)
			if joint then body.From[name] = ((joint.Part0 :: BasePart).CFrame * joint.C0):Inverse() * (joint.Part1 :: BasePart).CFrame * joint.C1 end
		end
		return
	end
	if not body.On then body.On, body.Since, body.Moving = true, os.clock(), 0 end
	local going = speed or math.max(root.AssemblyLinearVelocity:Dot(root.CFrame.UpVector), 0)
	body.Moving += (math.clamp(going / (Crawl.SPEED * 0.5), 0, 1) - body.Moving) * math.min(dt * 6, 1)
	local arm = Size(character, "Right Arm")
	body.Phase = if speed then (body.Phase + speed * dt / Crawl.Travel(arm)) % 1 else Crawl.Step(body.Phase, going * dt, arm, dt)
	local pose = Crawl.Pose(body.Phase, body.Moving, os.clock(), { Torso = Size(character, "Torso"), Arm = arm, Leg = Size(character, "Right Leg"), Head = Vector3.new(1, 1, 1) })
	local k = math.min((os.clock() - body.Since) / Crawl.BLEND, 1)
	k = k * k * (3 - 2 * k)
	for _, name in JOINTS do
		local joint = Joint(character, torso, name)
		if not joint then continue end
		local posed = joint.C0:Inverse() * pose[name] * joint.C1
		local from = body.From[name]
		joint.Transform = if k < 1 and from then from:Lerp(posed, k) else posed
	end
end

local function Forget(character: Model)
	bodies[character] = nil
	local torso = character:FindFirstChild("Torso")
	for _, name in JOINTS do
		local joint = torso and Joint(character, torso, name)
		if joint then joint.Transform = CFrame.identity end
	end
end

RunService.PreSimulation:Connect(function(dt)
	local eye = workspace.CurrentCamera.CFrame.Position
	local dragging = false
	for _, player in Players:GetPlayers() do
		local character = player.Character
		if not character or not character:GetAttribute("Downed") then continue end
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not humanoid or humanoid.Health <= 0 then continue end
		local body = bodies[character]
		if not body then
			body = { Phase = math.random(), Moving = 0, Since = 0, From = {}, On = false }
			bodies[character] = body
		end
		local speed: number? = nil
		if player == LocalPlayer and character:GetAttribute("Crawling") and not character:GetAttribute("CarriedBy") then
			dragging = true
			speed = Drag(character, dt, body.Phase)
		end
		local root = character.PrimaryPart
		if speed or (root and (root.Position - eye).Magnitude < FAR) then Pose(character, body, dt, speed) end
	end
	if not dragging then Let() end
	for character in bodies do
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		if not character.Parent or not character:GetAttribute("Downed") or not humanoid or humanoid.Health <= 0 then Forget(character) end
	end
end)
