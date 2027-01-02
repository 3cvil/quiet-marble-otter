



local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local Debris = game:GetService("Debris")

local ThrowArc = require(ReplicatedStorage:WaitForChild("ThrowArc"))
local BikePoses = require(ReplicatedStorage:WaitForChild("BikePoses"))
local HudLayout = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HudLayout"))
local Blast = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Blast"))
local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local OnStick = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("OnStick"))

local Player = Players.LocalPlayer
local RemoteEvents = ReplicatedStorage:WaitForChild("RemoteEvents")
local ThrowRE = RemoteEvents:WaitForChild("Throw")
local FxRE = RemoteEvents:WaitForChild("ThrowableFX")


local SOUNDS = {
	Blast = { Id = 9114086657, Volume = 2.2, Speed = 1.0 },
	Thump = { Id = 9116973350, Volume = 2.0, Speed = 1.0 },
	Bang = { Id = 9114086657, Volume = 2.4, Speed = 1.45 },
	Glass = { Id = 9114592510, Volume = 1.4, Speed = 1.0 },
	Smash = { Id = 9114614830, Volume = 3.2, Speed = 1.0 },
	Shards = { Id = 9114615010, Volume = 2.0, Speed = 1.1 },
	Whoosh = { Id = 9117987817, Volume = 1.6, Speed = 1.0 },
	Burn = { Id = 9112906396, Volume = 0.9, Speed = 1.0 },
	Ring = { Id = 9113756070, Volume = 0.5, Speed = 2.3, From = 0.8, To = 3.2 },
	Pin = { Id = 9116322910, Volume = 0.8, Speed = 1.5 },

	FragClose = { Id = 101767123218902, Volume = 2.6, Speed = 1.0 },
	FragFar = { Id = 111942421000268, Volume = 2.2, Speed = 1.0 },
	FragCrackle = { Id = 104659002493326, Volume = 1.0, Speed = 1.0 },
}
local FRAG_NEAR = 90
local FIRE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"


local GLARE: ScreenGrade.Look = { Brightness = 0.6, Contrast = -0.4, Saturation = -1, Blur = 40 }
local SHAKE_RANGE = 70

local function Play(name: string, parent: Instance, maxDistance: number?): Sound
	local info = SOUNDS[name]
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. info.Id
	sound.Volume = info.Volume
	sound.PlaybackSpeed = info.Speed
	if info.From then
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(info.From, info.To)
	end
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance = 15
	sound.RollOffMaxDistance = maxDistance or 900
	sound.Parent = parent
	sound:Play()
	return sound
end


local function Anchor(position: Vector3, life: number): Part
	local part = Instance.new("Part")
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch = true, false, false, false
	part.Transparency = 1
	part.Size = Vector3.new(1, 1, 1)
	part.Position = position
	part.Parent = workspace
	Debris:AddItem(part, life)
	return part
end

local function Emitter(parent: Instance, props): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Enabled = false
	for key, value in props do emitter[key] = value end
	emitter.Parent = parent
	return emitter
end

local function FadeLight(parent: Instance, color: Color3, brightness: number, range: number, time: number)
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = color, brightness, range, not UIStyle.Touch()
	light.Parent = parent
	TweenService:Create(light, TweenInfo.new(time, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), { Brightness = 0 }):Play()
end


local function Shake(position: Vector3, strength: number)
	local camera = workspace.CurrentCamera
	local distance = (camera.CFrame.Position - position).Magnitude
	if distance > SHAKE_RANGE then return end
	local amount = strength * (1 - distance / SHAKE_RANGE) ^ 2 * CameraFeel.Share
	local started = os.clock()
	local name = "ThrowableShake" .. started
	RunService:BindToRenderStep(name, Enum.RenderPriority.Camera.Value + 1, function()
		local t = os.clock() - started
		if t > 0.6 then RunService:UnbindFromRenderStep(name) return end
		if camera.CameraType ~= Enum.CameraType.Custom then return end
		local fade = amount * (1 - t / 0.6)
		camera.CFrame *= CFrame.Angles(math.rad(math.noise(t * 25, 0) * fade), math.rad(math.noise(0, t * 25) * fade), 0)
	end)
end

local function Frag(position: Vector3)
	local part = Anchor(position, 8)

	local distance = (workspace.CurrentCamera.CFrame.Position - position).Magnitude
	local near = math.clamp(1 - (distance - FRAG_NEAR * 0.5) / FRAG_NEAR, 0, 1)
	local close = Play("FragClose", part)
	close.Volume *= 0.25 + 0.75 * near
	local far = Play("FragFar", part, 1500)
	far.Volume *= 1 - near * 0.7
	Play("FragCrackle", part, 200)
	Play("Thump", part).Volume = 1.2
	FadeLight(part, Color3.fromRGB(255, 170, 90), 12, 45, 0.5)
	Emitter(part, { Texture = FIRE, LightEmission = 1, Color = ColorSequence.new(Color3.fromRGB(255, 200, 120), Color3.fromRGB(255, 90, 30)),
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 7) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.15, 0.35), Speed = NumberRange.new(10, 26), SpreadAngle = Vector2.new(180, 180), Drag = 6 }):Emit(26)
	Emitter(part, { Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(70, 64, 58)), LightInfluence = 1,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 13) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(2.5, 4.5), Speed = NumberRange.new(4, 12), SpreadAngle = Vector2.new(180, 70),
		Acceleration = Vector3.new(0, 2.5, 0), Drag = 2, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30) }):Emit(22)
	Emitter(part, { Texture = SPARK, LightEmission = 1, Color = ColorSequence.new(Color3.fromRGB(255, 190, 110)),
		Size = NumberSequence.new(0.35, 0), Lifetime = NumberRange.new(0.4, 1), Speed = NumberRange.new(40, 80),
		SpreadAngle = Vector2.new(180, 180), Acceleration = Vector3.new(0, -60, 0) }):Emit(40)
	Shake(position, 4)
end



local function Flash(position: Vector3, safe: boolean?)
	local part = Anchor(position, 6)
	Play("Bang", part)
	FadeLight(part, Color3.new(1, 1, 1), 20, 50, 0.35)
	Emitter(part, { Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(200, 200, 200)), Size = NumberSequence.new(2, 6),
		Transparency = NumberSequence.new(0.5, 1), Lifetime = NumberRange.new(1.5, 2.5), Speed = NumberRange.new(2, 5),
		SpreadAngle = Vector2.new(180, 180) }):Emit(8)
	Shake(position, 2)
	if safe then return end

	local settings = ThrowArc.Kinds.Flash
	local camera = workspace.CurrentCamera
	local eye = camera.CFrame.Position
	local distance = (eye - position).Magnitude
	if distance > settings.Range then return end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { Player.Character, part }
	params.RespectCanCollide = true
	local blocked = workspace:Raycast(eye, position - eye, params)
	if blocked and (blocked.Position - position).Magnitude > 1.5 then return end
	local facing = camera.CFrame.LookVector:Dot((position - eye).Unit)

	local near = 1 - (distance / settings.Range) ^ 2
	local strength = near * (if facing > 0 then 0.55 + 0.45 * facing else 0.45)
	if strength < 0.05 then return end
	local duration = settings.MinBlind + (settings.MaxBlind - settings.MinBlind) * strength

	local gui = Instance.new("ScreenGui")
	gui.Name = "Flashbanged"
	gui.ScreenInsets = Enum.ScreenInsets.None
	gui.DisplayOrder = 200
	local white = Instance.new("Frame")
	white.BackgroundColor3 = Color3.new(1, 1, 1)
	white.BorderSizePixel = 0
	white.Size = UDim2.fromScale(1, 1)
	white.BackgroundTransparency = 1 - math.min(strength * 2.2, 1)
	white.Parent = gui
	gui.Parent = Player.PlayerGui
	ScreenGrade.Set(gui, GLARE, strength)
	local ring = Play("Ring", camera)
	ring.Looped = true
	ring.Volume = SOUNDS.Ring.Volume * strength * 2
	local hold = duration * 0.45
	task.delay(hold, function()
		local info = TweenInfo.new(duration - hold, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		TweenService:Create(white, info, { BackgroundTransparency = 1 }):Play()
		ScreenGrade.FadeOut(gui, duration - hold)
		TweenService:Create(ring, info, { Volume = 0 }):Play()
	end)
	Debris:AddItem(gui, duration + 0.1)
	Debris:AddItem(ring, duration + 0.1)



	local muffles = {}
	local function Muffle(sound: Instance)
		if not sound:IsA("Sound") or sound == ring or sound:FindFirstChild("FlashMuffle") then return end
		local eq = Instance.new("EqualizerSoundEffect")
		eq.Name = "FlashMuffle"
		eq.HighGain, eq.MidGain, eq.LowGain = -40 * strength, -18 * strength, -6 * strength
		eq.Priority = 10
		eq.Parent = sound
		table.insert(muffles, eq)
	end
	for _, sound in workspace:GetDescendants() do Muffle(sound) end
	local adding = workspace.DescendantAdded:Connect(Muffle)
	task.delay(hold, function()
		adding:Disconnect()
		local info = TweenInfo.new(duration - hold, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		for _, eq in muffles do
			if eq.Parent then TweenService:Create(eq, info, { HighGain = 0, MidGain = 0, LowGain = 0 }):Play() end
		end
		task.delay(duration - hold + 0.1, function()
			for _, eq in muffles do eq:Destroy() end
		end)
	end)
end





local function Fire(position: Vector3, duration: number, patches: { any }): (() -> ())?
	if type(patches) ~= "table" then return nil end
	local part = Anchor(position, duration + 6)

	local smash = Play("Smash", part, 350)
	smash.RollOffMinDistance = 25
	task.delay(0.12, function() Play("Shards", part, 200) end)
	task.delay(0.3, function() Play("Whoosh", part).Volume = 1.2 end)
	local burn = Play("Burn", part, 300)
	burn.Looped = true
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Shadows = Color3.fromRGB(255, 130, 50), 38, 3, not UIStyle.Touch()
	light.Parent = part
	local emitters = {}
	local function Add(emitter) table.insert(emitters, emitter) end

	local column = Instance.new("Attachment")
	column.Position = Vector3.yAxis * 1.5
	column.Parent = part
	Add(Emitter(column, { Enabled = true, Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(14, 13, 12), Color3.fromRGB(34, 31, 29)),
		LightInfluence = 0, Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 3), NumberSequenceKeypoint.new(1, 14) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.6, 0.45), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(4, 6.5), Rate = 9, Speed = NumberRange.new(5, 9), SpreadAngle = Vector2.new(12, 12),
		Acceleration = Vector3.new(1.2, 2.5, 0.6), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-20, 20) }))
	local busy = if UIStyle.Touch() then 0.6 else 1
	for index, patch in patches do
		task.delay(patch.Delay, function()
			local disc = Anchor(patch.Position, duration + 6 - patch.Delay)
			local radius = patch.Radius
			if patch.Wall then
				disc.CFrame = CFrame.lookAlong(patch.Position, patch.Normal)
				disc.Size = Vector3.new(radius * 2, radius, 0.4)
			else
				local start = ThrowArc.FireRadius(patch, patch.Delay)
				disc.CFrame = CFrame.lookAlong(patch.Position + patch.Normal * 0.3, patch.Normal) * CFrame.Angles(math.rad(-90), 0, 0)
				disc.Size = Vector3.new(start * 2, 0.2, start * 2)
				TweenService:Create(disc, TweenInfo.new(ThrowArc.Kinds.Fire.Creep - patch.Delay, Enum.EasingStyle.Linear),
					{ Size = Vector3.new(radius * 2, 0.2, radius * 2) }):Play()
			end
			Add(Emitter(disc, { Enabled = true, Texture = FIRE, LightEmission = 0.9,
				Shape = if patch.Wall then Enum.ParticleEmitterShape.Box else Enum.ParticleEmitterShape.Disc,
				ShapePartial = 0,
				ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume,
				Color = ColorSequence.new(Color3.fromRGB(255, 190, 90), Color3.fromRGB(255, 70, 20)),
				Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2 + radius * 0.35), NumberSequenceKeypoint.new(1, 0.3) }),
				Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.3), NumberSequenceKeypoint.new(0.7, 0.5), NumberSequenceKeypoint.new(1, 1) }),
				Lifetime = NumberRange.new(0.45, 0.9), Rate = (4 + radius * 4.5) * busy, Speed = NumberRange.new(2, 5),
				SpreadAngle = Vector2.new(15, 15),
				Acceleration = Vector3.new(0, 7, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) }))
			if index % 3 == 1 then
				Add(Emitter(disc, { Enabled = true, Texture = SMOKE, Color = ColorSequence.new(Color3.fromRGB(16, 15, 14)),
					LightInfluence = 0, Size = NumberSequence.new(1.5, 7), Transparency = NumberSequence.new(0.35, 1),
					Lifetime = NumberRange.new(2.5, 4), Rate = 4, Speed = NumberRange.new(3, 6), Acceleration = Vector3.new(0.6, 3, 0),
					Rotation = NumberRange.new(0, 360) }))
			end
		end)
	end

	local started = os.clock()
	local connection
	connection = RunService.Heartbeat:Connect(function()
		local t = os.clock() - started
		local left = math.clamp((duration - t) / 2, 0, 1)
		light.Brightness = (2.5 + math.noise(t * 6, 3) * 1.5) * left
		burn.Volume = SOUNDS.Burn.Volume * left
		if t >= duration then
			connection:Disconnect()
			for _, emitter in emitters do emitter.Enabled = false end
		end
	end)
	return function() duration = 0 end
end

local Effects = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Effects"))
Effects.Frag, Effects.Flash, Effects.Fire = Frag, Flash, Fire
FxRE.OnClientEvent:Connect(function(kind, position, ...)
	if typeof(position) ~= "Vector3" or Effects.Replaying() then return end
	if kind == "Frag" then
		Frag(position)
	elseif kind == "Flash" then
		Flash(position, ...)
	elseif kind == "Fire" then
		Fire(position, ...)
	elseif kind == "Blast" then
		Blast.Play(position, ...)
	end
end)


local countGui = Instance.new("ScreenGui")
countGui.Name = "ThrowableCount"
countGui.ResetOnSpawn = false
local countLabel = Instance.new("TextLabel")
countLabel.AutomaticSize = Enum.AutomaticSize.X
countLabel.Size = UDim2.fromOffset(0, 28)
countLabel.Text = ""
countLabel.FontFace = UIStyle.Current().Bold
countLabel.TextSize = 18
UIStyle.Dress(countLabel, UIStyle.Current().HudBox or UIStyle.Current().Small)
UIStyle.Outline(countLabel)
UIStyle.Make("UIPadding", { PaddingLeft = UDim.new(0, 10), PaddingRight = UDim.new(0, 10), Parent = countLabel })
countLabel.Visible = false
countLabel.Parent = countGui
countGui.Parent = Player:WaitForChild("PlayerGui")
Player:GetAttributeChangedSignal("HudCovered"):Connect(function() countGui.Enabled = not Player:GetAttribute("HudCovered") end)
HudLayout.AboveBar(countGui, 96, function(above) HudLayout.Put("Throw", countLabel, Vector2.new(0.5, 1), UDim2.new(0.5, 0, 1, -above), 1) end)

local function ShowCount(tool: Tool?)
	countLabel.Visible = tool ~= nil and HudLayout.On("Throw")
	if tool then countLabel.Text = tool.Name .. "  x" .. (tool:GetAttribute("Count") or 1) end
end



local arcStart, arcEnd = Instance.new("Attachment"), Instance.new("Attachment")
arcStart.Name, arcEnd.Name = "ThrowArcStart", "ThrowArcEnd"
arcStart.Parent, arcEnd.Parent = workspace.Terrain, workspace.Terrain
local function ArcBeam(color: Color3, width: number, transparency: number, behind: number): Beam
	local beam = Instance.new("Beam")
	beam.Name = "ThrowArc"
	beam.Attachment0, beam.Attachment1 = arcStart, arcEnd
	beam.FaceCamera = true
	beam.Segments = 28
	beam.LightInfluence = 0
	beam.Color = ColorSequence.new(color)
	beam.Width0, beam.Width1 = width * 0.4, width
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.12, transparency), NumberSequenceKeypoint.new(1, transparency) })
	beam.ZOffset = -behind
	beam.Enabled = false
	beam.Parent = arcStart
	return beam
end
local arcLine = ArcBeam(Color3.new(1, 1, 1), 0.24, 0.15, 0)
local arcEdge = ArcBeam(Color3.new(0, 0, 0), 0.44, 0.6, 0.05)
local landing = Instance.new("Part")
landing.Name = "ThrowLanding"
landing.Shape = Enum.PartType.Cylinder
landing.Size = Vector3.new(0.05, 2.6, 2.6)
landing.Anchored, landing.CanCollide, landing.CanQuery, landing.CanTouch, landing.CastShadow = true, false, false, false, false
landing.Material = Enum.Material.Neon
landing.Color = Color3.new(1, 1, 1)
landing.Transparency = 0.4
local arcParams = RaycastParams.new()
arcParams.FilterType = Enum.RaycastFilterType.Exclude
arcParams.RespectCanCollide = true



local CROSSES_AT = 22
local function Aim(head: BasePart): Vector3
	local camera = workspace.CurrentCamera.CFrame
	local look = camera.LookVector
	local back = (head.Position - camera.Position):Dot(look)
	if back < 1 then return look end
	local across = camera.Position + look * (back + CROSSES_AT) - head.Position
	local flat, turned = Vector3.new(look.X, 0, look.Z), Vector3.new(across.X, 0, across.Z)
	if flat.Magnitude < 0.2 or turned.Magnitude < 1 then return look end
	return turned.Unit * flat.Magnitude + Vector3.yAxis * look.Y
end


local function Along(at: Vector3, way: Vector3): CFrame
	return CFrame.lookAlong(at, way) * CFrame.Angles(0, math.rad(90), 0)
end

local held: Tool? = nil
local COVERED = { "InMenu", "MenuOpen", "PromptsCovered", "ToolbarHidden" }
local function CanThrow(character: Model): boolean
	for _, covered in COVERED do
		if Player:GetAttribute(covered) then return false end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return humanoid ~= nil and humanoid.Health > 0 and not character:GetAttribute("Downed")
		and BikePoses.MayHold(held, BikePoses.Vehicle(character))
end

local function HideArc()
	arcLine.Enabled, arcEdge.Enabled = false, false
	landing.Parent = nil
end


local function HandSide(head: Vector3, from: Vector3, character: Model): Vector3
	local ignore: { Instance } = {}
	for _, other in Players:GetPlayers() do
		if other.Character then table.insert(ignore, other.Character) end
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local seat = humanoid and humanoid.SeatPart
	local rig = seat and seat:FindFirstAncestor("Car Rig")
	local vehicle = if rig then rig.Parent else seat and seat:FindFirstAncestorOfClass("Model")
	if vehicle and vehicle ~= workspace then table.insert(ignore, vehicle) end
	arcParams.FilterDescendantsInstances = ignore
	local hit = workspace:Raycast(head, from - head, arcParams)
	return if hit then hit.Position + hit.Normal * 0.4 else from
end

local STILL_EVERY = 0.1
local lastOrigin, lastVelocity, lastAt = Vector3.zero, Vector3.zero, 0
local moving = Vector3.zero
RunService:BindToRenderStep("ThrowArc", Enum.RenderPriority.Camera.Value + 10, function(dt)
	if not held then return end
	local character = Player.Character
	local head = character and character:FindFirstChild("Head")
	local root = character and character:FindFirstChild("HumanoidRootPart")
	if not head or not root or not CanThrow(character) then HideArc() return end
	moving = moving:Lerp(root.AssemblyLinearVelocity, 1 - math.exp(-15 * dt))
	local origin, velocity = ThrowArc.Launch(head.Position, Aim(head), moving)
	local now = os.clock()
	if arcLine.Enabled and now - lastAt < 1 / 30 then return end
	if arcLine.Enabled and now - lastAt < STILL_EVERY and (origin - lastOrigin).Magnitude < 0.02 and (velocity - lastVelocity).Magnitude < 0.1 then return end
	lastOrigin, lastVelocity, lastAt = origin, velocity, now

	origin = HandSide(head.Position, origin, character)
	arcParams.FilterDescendantsInstances = { character }
	local points, hit, time = ThrowArc.Path(origin, velocity, arcParams, ThrowArc.Kinds[held:GetAttribute("Throwable")].Fuse)
	time = math.max(time, 0.01)
	local finish = points[#points]

	local camera = workspace.CurrentCamera
	local start = origin + camera.CFrame.RightVector * 0.7 - camera.CFrame.UpVector * 0.6
	local leave = origin + velocity * time / 3 - start
	local arrive = (velocity - Vector3.yAxis * workspace.Gravity * time) * time / 3
	arcStart.WorldCFrame, arcEnd.WorldCFrame = Along(start, leave), Along(finish, arrive)
	for _, beam in { arcLine, arcEdge } do
		beam.CurveSize0, beam.CurveSize1 = leave.Magnitude, arrive.Magnitude
		beam.Enabled = true
	end

	local normal = if hit then hit.Normal else Vector3.yAxis
	landing.CFrame = Along(finish + normal * 0.05, normal)
	landing.Parent = camera
end)

local function Hold(tool: Tool?)
	held = tool
	ShowCount(tool)
	if not tool then HideArc() end
end
HudLayout.Watch("Throw", function()
	countLabel.TextColor3 = HudLayout.Colour("Throw", Color3.new(1, 1, 1))
	ShowCount(held)
end)

local watched = {}
local function Watch(tool: Tool)
	if watched[tool] then return end
	watched[tool] = true
	local last = 0
	tool:GetAttributeChangedSignal("Count"):Connect(function() if tool == held then ShowCount(tool) end end)
	tool.Destroying:Connect(function() watched[tool] = nil end)
	tool.Activated:Connect(function()
		if os.clock() - last < 0.8 or OnStick() then return end
		last = os.clock()
		local head = Player.Character and Player.Character:FindFirstChild("Head")
		if not head then return end
		Play("Pin", head, 60)
		ThrowRE:FireServer(tool, Aim(head))
	end)
end




local THROW_TIME = 0.45
local SWING = { { 0, 0 }, { 0.14, 3.3 }, { 0.3, 1.1 }, { THROW_TIME, 0 } }
local function SwingAngle(t: number): number
	for i = 2, #SWING do
		local a, b = SWING[i - 1], SWING[i]
		if t <= b[1] then
			local k = (t - a[1]) / (b[1] - a[1])
			k = k * k * (3 - 2 * k)
			return a[2] + (b[2] - a[2]) * k
		end
	end
	return 0
end
RunService.PreSimulation:Connect(function()
	local now = workspace:GetServerTimeNow()
	for _, other in Players:GetPlayers() do
		local character = other.Character
		local at = character and character:GetAttribute("ThrowAt")
		if type(at) == "number" and now - at >= 0 and now - at < THROW_TIME then
			local torso = character:FindFirstChild("Torso")
			local shoulder = torso and torso:FindFirstChild("Right Shoulder")
			if shoulder and shoulder:IsA("Motor6D") then
				shoulder.Transform = CFrame.Angles(0, 0, SwingAngle(now - at))
			end
		end
	end
end)



local function OnCharacter(character: Model)
	Hold(nil)
	local function Added(child: Instance)
		if child:IsA("Tool") and child:GetAttribute("Throwable") then
			Watch(child)
			Hold(child)
		end
	end
	character.ChildAdded:Connect(Added)
	character.ChildRemoved:Connect(function(child) if child == held then Hold(nil) end end)
	for _, child in character:GetChildren() do Added(child) end
end
Player.CharacterAdded:Connect(OnCharacter)
if Player.Character then OnCharacter(Player.Character) end
