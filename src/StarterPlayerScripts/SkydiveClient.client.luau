




local GuiService = game:GetService("GuiService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local UserInputService = game:GetService("UserInputService")

local Doppler = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Doppler"))
local FarView = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("FarView"))
local Freefall = require(ReplicatedStorage:WaitForChild("Freefall"))
local MapMarkers = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("MapMarkers"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local CONFIG = require(ReplicatedStorage:WaitForChild("ActivityConfig")).Skydive
local remote = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Skydive")
local assets = ReplicatedStorage:WaitForChild("ActivityAssets")

local player = Players.LocalPlayer
local Controls = require(player:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule") :: any):GetControls()
local Make = UIStyle.Make

local RIDE_TIME = 8
local JUMP_LOOK = 1.6
local CLEAR_OF = 25
local RED = Color3.fromRGB(226, 92, 82)
local TRAIL_FROM = 45
local RING_COLOUR, RING_DONE = Color3.fromRGB(255, 190, 60), Color3.fromRGB(90, 220, 120)



local panel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ActivityPanel")).New("Skydive")
local gui, top, bottom, button = panel.Gui, panel.Top, panel.Bottom, panel.Button
local BUTTON = button.TextColor3



local function Loop(id: string, volume: number): Sound
	return Make("Sound", { SoundId = id, Volume = volume, Looped = true, Parent = SoundService })
end
local wind = Loop("rbxasset://sounds/action_falling.mp3", 0)
wind.Name = "SkydiveWind"
local flap = Make("Sound", { Name = "SkydiveChute", SoundId = "rbxassetid://9125714280", Volume = 0.9, Parent = SoundService })
local ping = Make("Sound", { Name = "SkydiveRing", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.4, PlaybackSpeed = 0.75, Parent = SoundService })
local warnBeep = Make("Sound", { Name = "SkydiveLow", SoundId = "rbxasset://sounds/electronicpingshort.wav", Volume = 0.7, PlaybackSpeed = 0.6, Parent = SoundService })



local dive
local lastJump = 0

local function FlatOf(v: Vector3): Vector3
	local flat = Vector3.new(v.X, 0, v.Z)
	return if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(0, 0, -1)
end

local function Ring(at: Vector3, radius: number, thick: number, colour: Color3, parent: Instance): Model
	local model = Instance.new("Model")
	local sides = 16
	for i = 1, sides do
		local angle = i / sides * math.pi * 2
		Make("Part", { Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false, Material = Enum.Material.Neon,
			Color = colour, Size = Vector3.new(thick, thick, 2 * (radius + thick / 2) * math.tan(math.pi / sides)),
			CFrame = CFrame.new(at) * CFrame.Angles(0, angle, 0) * CFrame.new(radius, 0, 0), Parent = model })
	end
	model.Parent = parent
	return model
end

local function Finish()
	local d = dive
	if not d then return end
	dive = nil
	GuiService:SetGameplayPausedNotificationEnabled(true)
	gui.Enabled = false
	wind:Stop()
	Lighting:SetAttribute("ClearAir", nil)
	FarView.Show("Skydive", 0)
	for _, connection in d.Connections do connection:Disconnect() end
	for _, thing in { d.Velocity, d.Align, d.Attachment } do thing:Destroy() end
	task.delay(6, function() d.World:Destroy() end)
	local humanoid = d.Humanoid
	if humanoid.Parent and humanoid.Health > 0 then
		d.Root.CFrame = CFrame.lookAt(d.Root.Position, d.Root.Position + d.Heading)
		d.Root.AssemblyLinearVelocity = Vector3.zero
		d.Root.AssemblyAngularVelocity = Vector3.zero
		humanoid.PlatformStand = false
		humanoid:ChangeState(Enum.HumanoidStateType.GettingUp)
	end
end

local function Next()
	local d = dive
	if not d or os.clock() - d.Since < 0.6 then return end
	if d.State == "Ride" then
		d.State, d.Since = "Fall", os.clock()
		wind:Play()
		remote:FireServer("Jump")
	elseif d.State == "Fall" then
		d.State, d.Since = "Chute", os.clock()
		flap:Play()
		remote:FireServer("Open")
	end
end

local params = RaycastParams.new()
params.FilterType = Enum.RaycastFilterType.Exclude
params.IgnoreWater = false


local function FaceTarget(d, at: Vector3)
	d.Faced = true
	local camera = workspace.CurrentCamera
	local eye = camera.Focus.Position
	local look = (FlatOf(d.Target.At - at) + Vector3.new(0, -JUMP_LOOK, 0)).Unit
	camera.CFrame = CFrame.lookAlong(eye - look * (camera.CFrame.Position - eye).Magnitude, look)
end

local function ButtonText(d): string
	local key = if UIStyle.Touch() then "" elseif UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then "  (A)" else "  (Space)"
	return (if d.State == "Ride" then "Jump" else "Parachute") .. key
end

local function Step(d, dt: number)
	local root: BasePart, humanoid: Humanoid = d.Root, d.Humanoid
	if not root.Parent or humanoid.Health <= 0 then return Finish() end
	local at = root.Position
	local move = Controls:GetMoveVector()
	local ahead, aside = math.clamp(-move.Z, -1, 1), math.clamp(move.X, -1, 1)
	params.FilterDescendantsInstances = { d.Character }

	local turn
	if d.State == "Ride" then
		d.Speed = d.Speed:Lerp((d.Drop - at) * 4, 1 - math.exp(-dt * 12))
		turn = CFrame.lookAt(Vector3.zero, d.Heading)
		if os.clock() - d.Since > RIDE_TIME then Next() end
	else
		local falling = d.State == "Fall"
		if falling and not d.Faced and at.Y < d.Drop.Y - CLEAR_OF then FaceTarget(d, at) end
		local view = FlatOf(workspace.CurrentCamera.CFrame.LookVector)
		local right = view:Cross(Vector3.yAxis)
		local along, across = d.Speed:Dot(view), d.Speed:Dot(right)
		if falling then
			d.Down, along, across = Freefall.Fall(d.Down, along, across, ahead, aside, dt)
		else
			d.Down, along, across = Freefall.Glide(d.Down, along, across, ahead, aside, dt)
		end
		d.Speed = view * along + right * across - Vector3.new(0, d.Down, 0)

		local way = view * ahead + right * aside
		d.Lean = d.Lean:Lerp(Vector2.new(way:Dot(d.Heading:Cross(Vector3.yAxis)), way:Dot(d.Heading)), 1 - math.exp(-dt * 6))
		turn = CFrame.lookAt(Vector3.zero, d.Heading)
			* (if falling then CFrame.Angles(0, 0, d.Lean.X * -0.55) * CFrame.Angles(math.rad(-78 - (if d.Lean.Y > 0 then 32 else 14) * d.Lean.Y), 0, 0)
				else CFrame.Angles(d.Lean.Y * -0.3, 0, d.Lean.X * -0.35))
	end
	d.Velocity.VectorVelocity = d.Speed
	d.Align.CFrame = turn
	wind.Volume = math.clamp((d.Speed.Magnitude - 10) / Freefall.Terminal.Level, 0, 1.2) * 0.6


	if d.State ~= "Ride" and workspace:Raycast(at, Vector3.new(0, -4.2 - d.Down * dt, 0), params) then return Finish() end


	local clear = math.floor(math.clamp((at.Y - d.Target.At.Y - 60) / 350, 0, 1) * 20 + 0.5) / 20
	if Lighting:GetAttribute("ClearAir") ~= clear then Lighting:SetAttribute("ClearAir", clear) end
	FarView.Show("Skydive", clear)


	local away = Vector3.new(at.X - d.Target.At.X, 0, at.Z - d.Target.At.Z).Magnitude
	top.Text = ("Target %dm away, %dm down"):format(away * MapMarkers.METRE, math.max(at.Y - d.Target.At.Y, 0) * MapMarkers.METRE)
	bottom.Text = ("%d of %d rings"):format(d.Passed, #d.Rings)
	button.Visible = d.State ~= "Chute"
	button.Text = ButtonText(d)
	local late = d.State == "Fall" and workspace:Raycast(at, Vector3.new(0, -d.Down * Freefall.LATE, 0), params) ~= nil
	button.TextColor3 = if late then RED else BUTTON
	if late and not d.Late then warnBeep:Play() end
	d.Late = late


	local helicopter = d.Helicopter
	if helicopter.Parent then
		local gone = if d.State == "Ride" then 0 else os.clock() - d.Left
		if gone > 9 then
			helicopter:Destroy()
		else
			helicopter:PivotTo(d.HelicopterAt * CFrame.new(0, gone * 4, -8 * gone * gone))
			d.Chop.PlaybackSpeed = Doppler.Moved(d.Bend, d.Chop.Parent, dt)
			local rotor = helicopter:FindFirstChild("Rotor")
			if rotor then rotor:PivotTo(rotor:GetPivot() * CFrame.Angles(dt * 34, 0, 0)) end
			local tail = helicopter:FindFirstChild("TailRotor")
			if tail then tail.CFrame *= CFrame.Angles(dt * 60, 0, 0) end
		end
	end
	if d.State == "Ride" then d.Left = os.clock() end
end

local function Start(info)
	Finish()
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not (root and humanoid) then return end
	local heading = FlatOf(info.Target.At - info.Drop)
	local world = Instance.new("Folder")
	world.Name = "SkydiveWorld"

	local attachment = Make("Attachment", { Name = "Skydive", Parent = root })
	local velocity = Make("LinearVelocity", { Attachment0 = attachment, MaxForce = math.huge, VectorVelocity = Vector3.zero, Parent = root })
	local align = Make("AlignOrientation", { Mode = Enum.OrientationAlignmentMode.OneAttachment, Attachment0 = attachment, MaxTorque = math.huge,
		Responsiveness = 12, CFrame = CFrame.lookAt(Vector3.zero, heading), Parent = root })
	humanoid.PlatformStand = true
	root.CFrame = CFrame.lookAt(info.Drop, info.Drop + heading)

	local helicopter = assets:WaitForChild("Helicopter"):Clone()
	for _, part in helicopter:GetDescendants() do
		if part:IsA("BasePart") then part.CanCollide, part.CanQuery = false, false end
	end
	local chop = Make("Sound", { SoundId = "rbxassetid://4519888900", Volume = 0.8, Looped = true, RollOffMaxDistance = 400, Parent = helicopter.PrimaryPart, Playing = true })

	local helicopterAt = CFrame.lookAt(info.Drop, info.Drop + heading) * CFrame.new(-3.6, 1.6, 1.6)
	helicopter.Parent = world

	local rings = {}
	for i, at in info.Rings do rings[i] = Ring(at, CONFIG.RingRadius, 1.2, RING_COLOUR, world) end
	for i, tier in CONFIG.Landing do
		Ring(info.Target.At + Vector3.new(0, 0.35, 0), tier.Within, 0.7, if i == 1 then RING_DONE else RING_COLOUR, world)
	end
	Make("Part", { Name = "Pillar", Anchored = true, CanCollide = false, CanQuery = false, CanTouch = false, CastShadow = false,
		Material = Enum.Material.Neon, Color = RING_DONE, Transparency = 0.75, Shape = Enum.PartType.Cylinder, Size = Vector3.new(900, 3, 3),
		CFrame = CFrame.new(info.Target.At + Vector3.new(0, 450, 0)) * CFrame.Angles(0, 0, math.rad(90)), Parent = world })
	world.Parent = workspace


	local camera = workspace.CurrentCamera
	local right = heading:Cross(Vector3.yAxis)
	camera.CFrame = CFrame.lookAt(info.Drop + right * 12 + Vector3.new(0, 4, 0) - heading * 6, info.Drop)

	dive = {
		Character = character, Root = root, Humanoid = humanoid, World = world, Attachment = attachment, Velocity = velocity, Align = align,
		Drop = info.Drop, Target = info.Target, Rings = rings, Passed = 0, Heading = heading, Speed = Vector3.zero, Down = 0, Lean = Vector2.zero, State = "Ride",
		Since = os.clock(), Left = os.clock(), Helicopter = helicopter, Chop = chop, Bend = Doppler.New(), HelicopterAt = helicopterAt, Connections = {},
	}
	local d = dive
	GuiService:SetGameplayPausedNotificationEnabled(false)
	gui.Enabled = true
	table.insert(d.Connections, RunService.PreSimulation:Connect(function(dt) if dive == d then Step(d, dt) end end))
	table.insert(d.Connections, UserInputService.JumpRequest:Connect(function()

		local fresh = os.clock() - lastJump > 0.25
		lastJump = os.clock()
		if fresh then Next() end
	end))
	table.insert(d.Connections, button.Activated:Connect(Next))
end

remote.OnClientEvent:Connect(function(action, value)
	if action == "Start" then
		Start(value)
	elseif action == "Ring" and dive then
		dive.Passed += 1
		ping:Play()
		local ring = dive.Rings[value]
		for _, part in if ring then ring:GetChildren() else {} do part.Color = RING_DONE end
	elseif action == "End" then
		Finish()
	end
end)



local function Arm(joint: Motor6D?, side: number, state: string, sway: number)
	if not joint then return end
	local shoulder = Vector3.new(side * 1.5, 0.5, 0)
	local turn = if state == "Chute" then CFrame.Angles(0, 0, side * math.rad(168)) * CFrame.Angles(math.rad(8), 0, 0)
		elseif state == "Fall" then CFrame.Angles(0, 0, side * (math.rad(118) + sway)) * CFrame.Angles(math.rad(-18), 0, 0)
		else CFrame.Angles(0, 0, side * math.rad(12))
	joint.Transform = joint.C0:Inverse() * (CFrame.new(shoulder) * turn * CFrame.new(0, -0.5, 0)) * joint.C1
end
local function Leg(joint: Motor6D?, side: number, state: string, sway: number)
	if not joint then return end
	local turn = if state == "Fall" then CFrame.Angles(0, 0, side * math.rad(16)) * CFrame.Angles(math.rad(-22) + sway, 0, 0)
		elseif state == "Chute" then CFrame.Angles(math.rad(10) + sway * 2, 0, side * math.rad(4))
		else CFrame.identity
	joint.Transform = joint.C0:Inverse() * (CFrame.new(side * 0.5, -1, 0) * turn * CFrame.new(0, -1, 0)) * joint.C1
end



local MINE = {
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.6), NumberSequenceKeypoint.new(0.12, 0.96), NumberSequenceKeypoint.new(1, 1) }),
	WidthScale = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, 0.15), NumberSequenceKeypoint.new(1, 0.1) }),
}
local trails: { [Model]: { Trail } } = {}
local function Trails(character: Model, on: boolean)
	local made = trails[character]
	if not made then
		if not on then return end
		made = {}
		trails[character] = made
		for _, name in { "Left Arm", "Right Arm", "Left Leg", "Right Leg" } do
			local limb = character:FindFirstChild(name)
			if not limb or not limb:IsA("BasePart") then continue end
			local ends = {}
			for i, x in { -0.06, 0.06 } do
				ends[i] = Make("Attachment", { Name = "SkydiveTrail", Position = Vector3.new(x, -limb.Size.Y / 2, 0), Parent = limb })
			end
			table.insert(made, Make("Trail", { Name = "SkydiveTrail", Attachment0 = ends[1], Attachment1 = ends[2], Lifetime = 0.45, MinLength = 0.2,
				FaceCamera = true, LightInfluence = 0.4, LightEmission = 0.3, Color = ColorSequence.new(Color3.new(1, 1, 1)), Enabled = false,
				Transparency = if character == player.Character then MINE.Transparency else NumberSequence.new(0.7, 1),
				WidthScale = if character == player.Character then MINE.WidthScale else NumberSequence.new(1, 0.25), Parent = limb }))
		end
	end
	for _, trail in made do trail.Enabled = on end
end

local lastY: { [Model]: number } = {}
RunService.Stepped:Connect(function(_, dt)
	for character in trails do
		if character:GetAttribute("Skydive") == "Fall" and character.Parent then continue end
		Trails(character, false)
		if character.Parent then continue end
		trails[character], lastY[character] = nil, nil
	end
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local state = character and character:GetAttribute("Skydive")
		if not state then continue end
		if other == player and dive then state = dive.State end
		local torso = character:FindFirstChild("Torso")
		if not torso then continue end
		local y, was = torso.Position.Y, lastY[character]
		lastY[character] = y
		if state == "Fall" and was and dt > 0 and (was - y) / dt > TRAIL_FROM then Trails(character, true) end
		if state ~= "Fall" then Trails(character, false) end
		local sway = math.sin(os.clock() * 5 + other.UserId % 7) * 0.05
		Arm(torso:FindFirstChild("Right Shoulder"), 1, state, sway)
		Arm(torso:FindFirstChild("Left Shoulder"), -1, state, -sway)
		Leg(torso:FindFirstChild("Right Hip"), 1, state, sway)
		Leg(torso:FindFirstChild("Left Hip"), -1, state, -sway)
	end
end)
