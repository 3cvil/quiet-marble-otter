


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local ContentProvider = game:GetService("ContentProvider")

local OthersAway = require(script.Parent:WaitForChild("OthersAway"))
local ScreenFlow = require(ReplicatedStorage:WaitForChild("ScreenFlow"))
local TvSize = require(script.Parent:WaitForChild("TvSize"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))

local player = Players.LocalPlayer
local New = UIStyle.Make

local STAGE = CFrame.new(-1240, 232.7, 1050)
local SHIRT, PANTS = "rbxassetid://112457350310228", "rbxassetid://134732865191447"
local DOOR_X, DOOR_Z, DOOR_WIDE = 2.8, 4.4, 4.8
local STEP_Z, STEP_HIGH = 0.4, 0.4
local BUST, THROW, LAND, SPEAK, SHUT, UP, DONE = 0.5, 1.35, 1.97, 2.3, 4.9, 5.5, 7.1
local SOUNDS = { Bust = "rbxassetid://9113647302", Fall = "rbxassetid://9113480915", Shut = "rbxassetid://9120915095" }
local DUST = Color3.fromRGB(150, 138, 118)

local function A(x: number, y: number?, z: number?) return Vector3.new(x, y or 0, z or 0) end

local POSES = {
	Stand = { RS = A(0.05, 0, 0.06), LS = A(0.05, 0, -0.06) },
	Held = { RS = A(-0.35, 0, 0.35), LS = A(-0.35, 0, -0.35), N = A(-0.35) },
	Fly = { RS = A(2.5, 0, 0.35), LS = A(2.2, 0, -0.45), RH = A(-0.35), LH = A(0.25), N = A(0.35) },
	Lie = { RS = A(2.3, 0, 0.7), LS = A(1.9, 0, -0.9), RH = A(-0.05, 0, 0.12), LH = A(0.1, 0, -0.16), N = A(0.1, 0.8) },
	Push = { RS = A(1.35, 0, 0.2), LS = A(1.35, 0, -0.2), RH = A(0.75), LH = A(0.35), N = A(0.3) },
	Kneel = { RS = A(0.6, 0, 0.1), LS = A(0.9, 0, -0.15), RH = A(1.2), LH = A(-0.25), N = A(-0.2) },
	Grip = { RS = A(1.45, 0, -0.18), LS = A(1.2, 0, 0.18) },
	Shove = { RS = A(1.75, 0, 0.05), LS = A(1.75, 0, -0.05), RH = A(0.45), LH = A(-0.35) },
	Point = { RS = A(1.5, 0, 0.1), LS = A(0.15, 0, -0.2), N = A(-0.1) },
	Hips = { RS = A(0.25, 0, 0.55), LS = A(0.25, 0, -0.55) },
}
local JOINTS = { RS = "Right Shoulder", LS = "Left Shoulder", RH = "Right Hip", LH = "Left Hip", N = "Neck" }



local YOU = {
	{ 0.6, 2.8, -0.15, 8.5, -10, 0, "Held" },
	{ THROW, 2.8, -0.15, -0.4, -14, 0, "Held", Lin = true, Walk = true },
	{ 1.55, 2.6, 0.35, -2.2, -40, 0, "Fly", Lin = true },
	{ 1.78, 2.3, 2.1, -4.1, -68, 0, "Fly", Lin = true, Low = true },
	{ LAND, 2.0, 0.6, -5.3, -89, 0, "Fly", Lin = true, Low = true },
	{ 2.5, 1.7, 0.55, -6.4, -90, 0, "Lie", Low = true },
	{ 3.5, 1.7, 0.55, -6.4, -90, 0, "Lie", Low = true },
	{ 4.3, 1.6, 1.65, -6.5, -55, 0, "Push", Low = true },
	{ 4.9, 1.5, -1.0, -6.8, -22, 40, "Kneel" },
	{ UP, 1.5, 0, -7, 0, 90, "Stand" },
}
local THROWER = {
	{ 0.6, 2.8, 0, 10.6, 0, 0, "Grip" },
	{ THROW, 2.8, 0, 1.7, -4, 0, "Grip", Lin = true, Walk = true },
	{ 1.52, 2.8, -0.05, 0.6, -16, 0, "Shove", Lin = true },
	{ 2.1, 2.8, 0, 0.7, 0, 0, "Stand" },
	{ 2.4, 2.8, 0, 0.7, 0, 0, "Point" },
	{ 3.4, 2.8, 0, 0.7, 0, 0, "Point" },
	{ 3.8, 2.8, 0, 1.0, 0, 180, "Stand", Walk = true },
	{ 4.8, 2.8, 0, 8.5, 0, 180, "Stand", Lin = true, Walk = true },
}
local PARTNER = {
	{ 0.9, -2.8, 0, 9, 0, 0, "Stand" },
	{ 1.9, -2.6, 0, 1.6, 0, 0, "Stand", Walk = true },
	{ 2.2, -2.6, 0, 1.6, 0, -8, "Hips" },
	{ 3.6, -2.6, 0, 1.6, 0, -8, "Hips" },
	{ 4.0, -2.7, 0, 2.0, 0, -180, "Stand", Walk = true },
	{ 4.8, -2.8, 0, 8.5, 0, -180, "Stand", Lin = true, Walk = true },
}

local KickedOut = {}

local function Actor(model: Model, keys: { any }): any
	for _, d in model:GetDescendants() do
		if d:IsA("LuaSourceContainer") or d:IsA("LayerCollector") or d:IsA("Highlight") or d:IsA("ForceField") or d:IsA("Sound") or d:IsA("Tool") or d:IsA("Animator") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.CanCollide, d.CanQuery, d.CanTouch, d.Anchored = false, false, false, false
		end
	end
	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.EvaluateStateMachine = false
	humanoid.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
	local root, torso, leg = model:FindFirstChild("HumanoidRootPart") :: BasePart, model:FindFirstChild("Torso") :: BasePart, model:FindFirstChild("Left Leg") :: BasePart
	root.Anchored = true
	local joints = {}
	for short, name in JOINTS do
		local joint = torso:FindFirstChild(name)
		if joint and joint:IsA("Motor6D") then joints[short] = { Joint = joint, Rest = joint.C0 } end
	end
	return { Model = model, Root = root, Torso = torso, High = root.Position.Y - (leg.Position.Y - leg.Size.Y / 2), Joints = joints, Keys = keys, Step = 0 }
end

local function Officer(skin: Color3, face: number): Model
	local description = Instance.new("HumanoidDescription")
	for _, part in { "Head", "Torso", "LeftArm", "RightArm", "LeftLeg", "RightLeg" } do (description :: any)[part .. "Color"] = skin end
	local model = Players:CreateHumanoidModelFromDescription(description, Enum.HumanoidRigType.R6)
	model.Name = "Officer"
	local look = (model:FindFirstChild("Head") :: BasePart):FindFirstChildOfClass("Decal")
	if look then look.Texture = "rbxassetid://" .. face end
	New("Shirt", { ShirtTemplate = SHIRT, Parent = model })
	New("Pants", { PantsTemplate = PANTS, Parent = model })

	local head = model:FindFirstChild("Head") :: BasePart
	local function Piece(size: Vector3, at: CFrame, colour: Color3, shape: Enum.PartType)
		local part = New("Part", { Name = "Cap", Shape = shape, Size = size, Color = colour, Material = Enum.Material.SmoothPlastic, Massless = true, CastShadow = false,
			CFrame = head.CFrame * at, Parent = model })
		New("Weld", { Part0 = head, Part1 = part, C0 = at, Parent = part })
	end
	local lay = CFrame.Angles(0, 0, math.pi / 2)
	local navy, black = Color3.fromRGB(22, 28, 46), Color3.fromRGB(12, 12, 14)
	Piece(Vector3.new(0.3, 1.34, 1.34), CFrame.new(0, 0.55, 0) * lay, black, Enum.PartType.Cylinder)
	Piece(Vector3.new(0.24, 1.62, 1.62), CFrame.new(0, 0.8, -0.04) * CFrame.Angles(0.08, 0, 0) * lay, navy, Enum.PartType.Cylinder)
	Piece(Vector3.new(0.07, 1.3, 1.3), CFrame.new(0, 0.43, -0.3) * CFrame.Angles(-0.16, 0, 0) * lay, black, Enum.PartType.Cylinder)
	Piece(Vector3.new(0.26, 0.28, 0.05), CFrame.new(0, 0.68, -0.72), Color3.fromRGB(200, 164, 78), Enum.PartType.Block)
	return model
end


local function Act(actor: any, t: number, dt: number)
	local keys = actor.Keys
	local from, to = keys[1], keys[1]
	for i, key in keys do
		if key[1] <= t then from, to = key, keys[i + 1] or key end
	end
	local part = if to[1] > from[1] then math.clamp((t - from[1]) / (to[1] - from[1]), 0, 1) else 1
	if not to.Lin then part = part * part * (3 - 2 * part) end
	local function Mix(i: number): number return from[i] + (to[i] - from[i]) * part end
	local z = Mix(4)
	local ground = STEP_HIGH * math.clamp((z - STEP_Z + 0.5) * 2, 0, 1)
	local function Height(key: any): number return if key.Low then key[3] else actor.High + key[3] end
	local y = Height(from) + (Height(to) - Height(from)) * part + ground
	actor.Root.CFrame = STAGE * CFrame.new(Mix(2), y, z) * CFrame.Angles(0, math.rad(Mix(6)), 0) * CFrame.Angles(math.rad(Mix(5)), 0, 0)
	local swing = 0
	if to.Walk and from ~= to then
		actor.Step += dt * 11
		swing = math.sin(actor.Step) * 0.6 * math.min(part * 6, (1 - part) * 6, 1)
	end
	for short, j in actor.Joints do
		local a, b = POSES[from[7]][short] or Vector3.zero, POSES[to[7]][short] or Vector3.zero
		local want = a:Lerp(b, part)
		if short == "RH" then want += A(swing) elseif short == "LH" then want -= A(swing) end
		if (short == "RS" or short == "LS") and to[7] == "Stand" then want += A(if short == "RS" then -swing * 0.7 else swing * 0.7) end
		j.Joint.C0 = CFrame.new(j.Rest.Position) * CFrame.Angles(want.X, want.Y, want.Z) * j.Rest.Rotation
	end
end


local function Doors(): { any }
	local doors = {}
	for _, side in { 1, -1 } do
		local door = { Parts = {}, Side = side, Hinge = STAGE * CFrame.new(side * (DOOR_X + DOOR_WIDE / 2), 0, DOOR_Z) }
		for _, part in workspace:GetPartBoundsInBox(STAGE * CFrame.new(side * DOOR_X, 4, DOOR_Z), Vector3.new(3, 6, 1)) do
			if part.Name == "Door" or part.Name == "DoorBar" or part.Name == "DoorKick" or part.Name == "DoorGlass" then
				table.insert(door.Parts, { Part = part, Rest = part.CFrame, From = door.Hinge:ToObjectSpace(part.CFrame) })
			end
		end
		table.insert(doors, door)
	end
	return doors
end
local function Swing(door: any, angle: number)
	for _, p in door.Parts do p.Part.CFrame = door.Hinge * CFrame.Angles(0, door.Side * angle, 0) * p.From end
end

local function Dust(at: Vector3, count: number, size: number, speed: number)
	local spot = New("Attachment", { WorldPosition = at, Parent = workspace.Terrain })
	New("ParticleEmitter", { Texture = "rbxasset://textures/particles/smoke_main.dds", Color = ColorSequence.new(DUST), LightInfluence = 1, Enabled = false,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, size * 0.35), NumberSequenceKeypoint.new(1, size) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(0.5, 0.8), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.7, 1.7), Speed = NumberRange.new(speed * 0.4, speed), Drag = 3.5, SpreadAngle = Vector2.new(80, 80),
		Acceleration = Vector3.new(0, 0.5, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40), Parent = spot }):Emit(count)
	task.delay(2, function() spot:Destroy() end)
end


local function Hide(character: Model, restore: { () -> () })
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			d.LocalTransparencyModifier = 1
		elseif d:IsA("BillboardGui") and d.MaxDistance > 0.02 then
			local far = d.MaxDistance
			d.MaxDistance = 0.01
			table.insert(restore, function() d.MaxDistance = far end)
		elseif d:IsA("Highlight") and d.Enabled then
			d.Enabled = false
			table.insert(restore, function() d.Enabled = true end)
		elseif d:IsA("ForceField") and d.Visible then
			d.Visible = false
			table.insert(restore, function() d.Visible = true end)
		end
	end
end


local officers: { Model }? = nil
function KickedOut.Prepare(): { Model }
	if officers then return officers end
	local made = { Officer(Color3.fromRGB(204, 160, 128), 8560912), Officer(Color3.fromRGB(106, 74, 54), 9250431) }
	officers = made
	local load: { any } = { made[1], made[2], "rbxasset://textures/particles/smoke_main.dds" }
	for _, id in SOUNDS do table.insert(load, New("Sound", { SoundId = id })) end
	task.spawn(ContentProvider.PreloadAsync, ContentProvider, load)
	return made
end


function KickedOut.Play(character: Model)
	local root, humanoid = character:WaitForChild("HumanoidRootPart", 5) :: BasePart, character:FindFirstChildOfClass("Humanoid") :: Humanoid
	local camera = workspace.CurrentCamera
	local ui = New("ScreenGui", { Name = "KickedOut", IgnoreGuiInset = true, ResetOnSpawn = false, DisplayOrder = 60, Parent = player.PlayerGui })
	ScreenFlow.HoldHud("KickedOut", true, ui)
	local cops = KickedOut.Prepare()
	officers = nil
	local controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule")):GetControls()
	controls:Disable()
	pcall(player.RequestStreamAroundAsync, player, STAGE.Position, 4)
	for _ = 1, 40 do
		if humanoid.FloorMaterial ~= Enum.Material.Air then break end
		task.wait(0.05)
	end
	root.Anchored = true

	local scene = New("Folder", { Name = "KickedOut" })

	local lamp = New("Part", { Name = "Lamp", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, Transparency = 1, Size = Vector3.one, CFrame = STAGE * CFrame.new(6, 9, -9), Parent = scene })
	New("PointLight", { Range = 30, Brightness = 1.6, Color = Color3.fromRGB(255, 236, 208), Shadows = false, Parent = lamp })
	local line = UIStyle.Label("Stay out of trouble.", 24 * TvSize.Window(), { AnchorPoint = Vector2.new(0.5, 1), Position = UDim2.fromScale(0.5, 0.88), Size = UDim2.new(1, -40, 0, 32 * TvSize.Window()),
		TextXAlignment = Enum.TextXAlignment.Center, TextTransparency = 1, Parent = ui })
	local outline = line:FindFirstChildOfClass("UIStroke")
	local outlined = if outline then outline.Transparency else 1
	if outline then outline.Transparency = 1 end
	local function Say(on: boolean)
		TweenService:Create(line, TweenInfo.new(0.25), { TextTransparency = if on then 0 else 1 }):Play()
		if outline then TweenService:Create(outline, TweenInfo.new(0.25), { Transparency = if on then outlined else 1 }):Play() end
	end
	local sounds = {}
	for name, id in SOUNDS do sounds[name] = New("Sound", { SoundId = id, Volume = 0.8, Parent = scene }) end
	local there = STAGE:PointToObjectSpace(root.Position)
	YOU[#YOU][2], YOU[#YOU][4] = there.X, there.Z
	character.Archivable = true
	local you = Actor(character:Clone(), YOU)
	local actors = { you, Actor(cops[1], THROWER), Actor(cops[2], PARTNER) }
	for _, actor in actors do
		actor.Model.Parent = scene
		Act(actor, 0, 0)
	end
	scene.Parent = workspace
	task.wait(0.2)

	local doors = Doors()
	local view = ScreenFlow.DefaultView(root, humanoid)
	local fov = camera.FieldOfView
	local restore = {}
	OthersAway.Start(STAGE.Position)
	local cues = {
		{ BUST, function() sounds.Bust:Play() end },
		{ LAND, function()
			sounds.Fall:Play()
			Dust(you.Torso.Position - Vector3.new(0, 0.4, 0), 34, 4.2, 9)
		end },
		{ SPEAK, function() Say(true) end },
		{ 3.7, function() Say(false) end },
		{ 3.9, function() Dust(you.Torso.Position - Vector3.new(0, 0.8, 0), 6, 2, 3) end },
		{ SHUT, function() sounds.Shut:Play() end },
	}
	local seen = STAGE * Vector3.new(1.5, 3.4, 1)
	local slid = 0
	local t = 0
	task.spawn(ScreenFlow.Fade, false, 0.45)
	while t < DONE and character.Parent and player.Character == character and humanoid.Health > 0 do
		local dt = math.min(RunService.RenderStepped:Wait(), 0.1)
		t += dt
		while cues[1] and t >= cues[1][1] do table.remove(cues, 1)[2]() end
		local acting = t < UP + 0.05
		if acting then
			Hide(character, restore)
			for _, actor in actors do Act(actor, t, dt) end
		elseif you.Model.Parent then
			you.Model:Destroy()
			for _, d in character:GetDescendants() do if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end end
		end
		if t > LAND and t < 2.45 and t - slid > 0.07 then
			slid = t
			Dust(you.Torso.Position - Vector3.new(0, 0.4, 0), 4, 2.4, 3)
		end

		local open = math.clamp((t - BUST) / 0.2, 0, 1)
		local bounce = if t > BUST + 0.2 then 0.12 * math.exp(-(t - BUST - 0.2) * 5) * math.sin((t - BUST - 0.2) * 14) else 0
		local close = math.clamp((t - SHUT + 0.35) / 0.35, 0, 1)
		for _, door in doors do Swing(door, (1.75 * open - bounce) * (1 - close * close)) end


		local on = if t < THROW then STAGE * Vector3.new(1.5, 3.4, 1) else (if acting then you.Torso.Position else root.Position) + Vector3.new(0, if t < 3.4 then 0.9 else 0.4, 0)
		seen = seen:Lerp(on, 1 - math.exp(-dt * (if t < THROW then 3 else 5)))
		local push = math.clamp(t / UP, 0, 1)
		local eye = STAGE * Vector3.new(11 - 1.5 * push, 2.9 - 0.3 * push, -13 + 0.8 * push)
		local hit = math.max(t - LAND, 0)
		if t > LAND then eye += Vector3.new(math.sin(hit * 47), math.cos(hit * 39), 0) * 0.22 * math.exp(-hit * 6) end
		local shot = CFrame.lookAt(eye, seen)
		local ease = math.clamp((t - UP) / (DONE - UP), 0, 1)
		ease = ease * ease * ease * (ease * (ease * 6 - 15) + 10)
		OthersAway.Show(ease)
		camera.CameraType = Enum.CameraType.Scriptable
		camera.CFrame = shot:Lerp(view + root.Position, ease)
		camera.FieldOfView = 55 + (fov - 55) * ease
	end

	OthersAway.Stop()
	for _, back in restore do back() end
	for _, d in character:GetDescendants() do if d:IsA("BasePart") or d:IsA("Decal") then d.LocalTransparencyModifier = 0 end end
	for _, door in doors do for _, p in door.Parts do p.Part.CFrame = p.Rest end end
	root.Anchored = false
	camera.FieldOfView = fov
	camera.CameraType = Enum.CameraType.Custom
	controls:Enable()
	scene:Destroy()
	ui:Destroy()
	ScreenFlow.HoldHud("KickedOut", false, ui)
end

return KickedOut
