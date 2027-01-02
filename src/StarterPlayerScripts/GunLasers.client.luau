




local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local GunMods = require(game:GetService("ReplicatedStorage"):WaitForChild("GunMods"))
local UIStyle = require(game:GetService("ReplicatedStorage"):WaitForChild("UIStyle"))
local LampGlow = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("LampGlow"))

local LASERS = {

	RedLaser = { Color = Color3.fromRGB(255, 40, 40), Range = 220, Width = 0.028, Dot = 0.15, Picked = true },

	IRLaser = { Color = Color3.fromRGB(235, 255, 235), Range = 300, Width = 0.035, Dot = 0.2, Infrared = true },
}
local LIGHTS = {
	Flashlight = { Brightness = 7, Range = 50, Angle = 48, Cone = 3.4, Clear = 0.55 },
	WeaponLight = { Brightness = 11, Range = 60, Angle = 60, Cone = 4.2, Clear = 0.45 },
}


local CONE_LENGTH = 22
local DUSK, DAWN = 17.8, 6.4



local RUN_SPEED = 14
local RAISED_AFTER_SHOT = 0.45
local RUN_SPOT = Vector3.new(0.6, 0.8, -2.4)
local CAMERA_SHARE = 0.7



local LENS = 0.05
local ARMS = { "Left Arm", "Right Arm" }

local active = {}
local rayParams = RaycastParams.new()
rayParams.FilterType = Enum.RaycastFilterType.Exclude
local wallParams = RaycastParams.new()
wallParams.FilterType = Enum.RaycastFilterType.Exclude
wallParams.RespectCanCollide = true


local function Holder(emitter: Attachment): (Model?, Tool?, Humanoid?)
	local tool = emitter:FindFirstAncestorOfClass("Tool")
	local character = tool and tool.Parent
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if humanoid and humanoid.Health > 0 then return character, tool, humanoid end
	return nil, nil, nil
end

local function Add(emitter: Instance)
	if not emitter:IsA("Attachment") or active[emitter] then return end
	local kind = emitter:GetAttribute("Kind")
	local entry = { Kind = kind, Speed = 0, Run = 0, ShotAt = -math.huge }
	if LASERS[kind] then
		local spec = LASERS[kind]
		local dot = Instance.new("Part")
		dot.Name = "LaserDot"
		dot.Shape = Enum.PartType.Ball
		dot.Size = Vector3.one * spec.Dot
		dot.Material = Enum.Material.Neon
		dot.Color = spec.Color
		dot.Anchored, dot.CanCollide, dot.CanQuery, dot.CanTouch, dot.CastShadow = true, false, false, false, false
		local endAttachment = Instance.new("Attachment")
		endAttachment.Parent = dot
		local start = Instance.new("Attachment")
		start.Parent = dot
		local beam = Instance.new("Beam")
		beam.Attachment0, beam.Attachment1 = emitter, endAttachment
		beam.Color = ColorSequence.new(spec.Color)
		beam.LightEmission, beam.LightInfluence = 1, 0
		beam.Width0, beam.Width1 = spec.Width, spec.Width
		beam.FaceCamera = true
		beam.Segments = 1

		beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 0.85) })
		beam.Enabled = false
		beam.Parent = dot
		entry.Beam, entry.Dot, entry.Start = beam, dot, start
	elseif LIGHTS[kind] then
		local spec = LIGHTS[kind]
		local light = Instance.new("SpotLight")
		light.Brightness, light.Range, light.Angle = spec.Brightness, spec.Range, spec.Angle
		light.Color = Color3.fromRGB(255, 246, 228)
		light.Face = Enum.NormalId.Front
		light.Shadows = true
		light.Enabled = false
		local source = Instance.new("Attachment")
		source.Name = "LightSource"
		light.Parent = source
		source.Parent = emitter.Parent
		local far = Instance.new("Attachment")
		far.Name = "LightEnd"
		far.Parent = emitter.Parent
		local cone = Instance.new("Beam")
		cone.Attachment0, cone.Attachment1, cone.FaceCamera, cone.Segments = source, far, true, 1
		cone.Texture, cone.TextureMode, cone.TextureLength, cone.TextureSpeed = LampGlow.BEAM, Enum.TextureMode.Stretch, 1, 0
		cone.LightEmission, cone.LightInfluence, cone.Color = 1, 0, ColorSequence.new(light.Color)
		cone.Transparency, cone.Enabled = NumberSequence.new(spec.Clear), false
		cone.Parent = source
		entry.Light, entry.Source, entry.Cone, entry.Far = light, source, cone, far
	else
		return
	end
	active[emitter] = entry
end


local function Unshade(entry, tool: Tool, holder: Model)
	if entry.Unshaded then return end
	local parts = {}
	local function Take(part: Instance?)
		if part and part:IsA("BasePart") and part.CastShadow then
			part.CastShadow = false
			table.insert(parts, part)
		end
	end
	for _, part in tool:GetDescendants() do Take(part) end
	for _, name in ARMS do Take(holder:FindFirstChild(name)) end
	entry.Unshaded = parts
end

local function Reshade(entry)
	for _, part in entry.Unshaded or {} do part.CastShadow = true end
	entry.Unshaded = nil
end

local function Remove(emitter: Instance)
	local entry = active[emitter]
	if not entry then return end
	active[emitter] = nil
	Reshade(entry)
	if entry.Dot then entry.Dot:Destroy() end
	if entry.Source then entry.Source:Destroy() end
	if entry.Far then entry.Far:Destroy() end
end

CollectionService:GetInstanceAddedSignal("GunEmitter"):Connect(Add)
CollectionService:GetInstanceRemovedSignal("GunEmitter"):Connect(Remove)
for _, emitter in CollectionService:GetTagged("GunEmitter") do Add(emitter) end

local function Off(entry)
	if entry.Light then
		entry.Light.Enabled = false
		entry.Cone.Enabled = false
		Reshade(entry)
	else
		entry.Beam.Enabled = false
		entry.Dot.Parent = nil
	end
end




local function Run(entry, tool: Tool, holder: Model, humanoid: Humanoid, root: BasePart, dt: number)
	local velocity = root.AssemblyLinearVelocity
	local speed = if humanoid.SeatPart then 0 else Vector2.new(velocity.X, velocity.Z).Magnitude
	entry.Speed += (speed - entry.Speed) * math.min(dt * 5, 1)
	local shots = tool:GetAttribute("ShotCount") or 0
	if entry.Shots and shots ~= entry.Shots then entry.ShotAt = os.clock() end
	entry.Shots = shots
	local running = entry.Speed > RUN_SPEED and not holder:GetAttribute("GunADS") and os.clock() - entry.ShotAt > RAISED_AFTER_SHOT
	entry.Run += ((if running then 1 else 0) - entry.Run) * math.min(dt * 10, 1)
	if holder == Players.LocalPlayer.Character then entry.Run = math.min(entry.Run, tool:GetAttribute("LocalSprint") or 0) end
end



local function OnViewmodel(emitter: Attachment, tool: Tool, camera: Camera): CFrame?
	if tool.Parent ~= Players.LocalPlayer.Character then return nil end
	local viewmodel = camera:FindFirstChild("Viewmodel")
	local shown, muzzle = viewmodel and viewmodel:FindFirstChild("Muzzle"), tool:FindFirstChild("Muzzle")
	if not (shown and muzzle) then return nil end
	return shown.CFrame * muzzle.CFrame:ToObjectSpace(emitter.WorldCFrame)
end

local function Shine(lamp: CFrame, entry, tool: Tool, holder: Model, humanoid: Humanoid, root: BasePart, run: number, camera: Camera, cone: boolean)
	local way = lamp.LookVector
	local at = lamp.Position + way * LENS
	if run > 0.01 then
		local facing = root.CFrame.LookVector
		if holder == Players.LocalPlayer.Character then

			local look = camera.CFrame.LookVector
			facing = facing:Lerp(look, CAMERA_SHARE * math.clamp(facing:Dot(look), 0, 1))
		end
		at, way = at:Lerp(root.CFrame * RUN_SPOT, run), way:Lerp(facing, run)
	end

	local head = holder:FindFirstChild("Head") :: BasePart?
	if head and not humanoid.SeatPart then
		wallParams.FilterDescendantsInstances = { holder }
		local reach = at - head.Position
		local wall = workspace:Raycast(head.Position, reach, wallParams)
		if wall then at = wall.Position - reach.Unit * 0.2 end
	end
	entry.Source.WorldCFrame = CFrame.lookAt(at, at + way)
	Unshade(entry, tool, holder)
	entry.Light.Enabled = true
	if cone then
		wallParams.FilterDescendantsInstances = { holder }
		local hit = workspace:Raycast(at, way.Unit * CONE_LENGTH, wallParams)
		local length = if hit then hit.Distance else CONE_LENGTH
		local width = LIGHTS[entry.Kind].Cone * length / CONE_LENGTH
		entry.Far.WorldPosition = at + way.Unit * length
		entry.Cone.Width0, entry.Cone.Width1 = width, width
	end
	entry.Cone.Enabled = cone
end

local MAX_DRAWN = 12

RunService:BindToRenderStep("GunLasers", Enum.RenderPriority.Camera.Value + 4, function(dt)
	local camera = workspace.CurrentCamera
	local eye = camera and camera.CFrame.Position or Vector3.zero
	local drawn = {}
	local touch = UIStyle.Touch()
	local most = if touch then 4 else MAX_DRAWN
	local goggles = Players.LocalPlayer.Character and Players.LocalPlayer.Character:GetAttribute("NightVision") == true
	for emitter, entry in active do
		if not emitter.Parent then
			Remove(emitter)
			continue
		end
		local holder, tool, humanoid = nil, nil, nil
		if emitter:IsDescendantOf(workspace) then holder, tool, humanoid = Holder(emitter) end
		local root = holder and holder:FindFirstChild("HumanoidRootPart")

		if holder and root then Run(entry, tool, holder, humanoid, root, dt) else entry.Speed, entry.Run, entry.Shots = 0, 0, nil end
		if holder and root and not tool:GetAttribute("RailOff")
			and (goggles or entry.Light or not LASERS[entry.Kind].Infrared) then
			table.insert(drawn, { emitter, entry, holder, (emitter.WorldPosition - eye).Magnitude, root, tool, humanoid })
		else
			Off(entry)
		end
	end
	table.sort(drawn, function(a, b) return a[4] < b[4] end)
	local clock = Lighting.ClockTime
	local dark = clock > DUSK or clock < DAWN
	for i, item in drawn do
		local emitter, entry, holder, root, tool = item[1], item[2], item[3], item[5], item[6]
		local humanoid, run = item[7], entry.Run
		if i > most or (entry.Beam and run > 0.5) then
			Off(entry)
			continue
		end
		local shown = OnViewmodel(emitter, tool, camera)
		local frame = shown or emitter.WorldCFrame
		if entry.Light then

			entry.Light.Shadows = holder == Players.LocalPlayer.Character or (not touch and i <= 3)
			Shine(frame, entry, tool, holder, humanoid, root, run, camera, dark and not shown)
			continue
		end
		local spec = LASERS[entry.Kind]
		if spec.Picked then
			local hue, strength = GunMods.LaserTone(tool)
			if entry.Hue ~= hue or entry.Strength ~= strength then
				entry.Hue, entry.Strength = hue, strength
				entry.Dot.Color = Color3.fromHSV(hue, strength, 1)
				entry.Beam.Color = ColorSequence.new(entry.Dot.Color)
			end
		end
		local from = frame.Position
		local direction = frame.LookVector * spec.Range
		rayParams.FilterDescendantsInstances = { holder }

		if shown and workspace:Raycast(eye, from - eye, rayParams) then
			Off(entry)
			continue
		end
		local hit = workspace:Raycast(from, direction, rayParams)
		local at = if hit then hit.Position else from + direction
		entry.Dot.CFrame = CFrame.new(at)
		entry.Beam.Attachment0 = if shown then entry.Start else emitter
		if shown then entry.Start.WorldPosition = from end

		entry.Dot.Transparency = if hit then 0 else 1
		entry.Dot.Parent = workspace
		entry.Beam.Enabled = true
	end
end)
