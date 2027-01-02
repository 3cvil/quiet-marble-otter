





local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")

local CameraFeel = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("CameraFeel"))
local HurtHaze = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("HurtHaze"))
local ScreenGrade = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("ScreenGrade"))

local LocalPlayer = Players.LocalPlayer
local HurtRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Downed"):WaitForChild("Hurt")


local THUMPS = ReplicatedStorage:WaitForChild("MeleeSounds"):WaitForChild("Fist")
local function Thump(strength: number)
	local choices = THUMPS:GetChildren()
	local sound = choices[math.random(#choices)]:Clone()
	sound.PlaybackSpeed = 0.55 * math.random(94, 106) / 100
	sound.Volume = 0.15 + 0.25 * strength
	sound.Parent = SoundService
	sound:Play()
	game:GetService("Debris"):AddItem(sound, 3)
end

local RED = Color3.fromRGB(190, 12, 16)
local FULL_DAMAGE, FULL_BLOW = 45, 26
local EDGE_TIME = 0.55
local WASH = 0.14
local WASH_RISE = 0.1
local WASH_FADE = 0.3


local LOW_HEALTH = 0.35
local LOW_HAZE = NumberRange.new(0.55, 0.95)
local THIN = 0.24
local BEAT = 0.16
local LOW_WASH = NumberRange.new(0.04, 0.1)
local WASH_MOST = 0.2
local LOW: ScreenGrade.Look = { Saturation = -0.65, Tint = Color3.fromRGB(236, 241, 247) }
local HIT: ScreenGrade.Look = { Brightness = 0.03, Saturation = -0.35, Contrast = 0.1, Tint = Color3.fromRGB(255, 208, 202) }
local BLOW: ScreenGrade.Look = { Brightness = 0.03, Saturation = -0.5, Contrast = 0.12, Tint = Color3.fromRGB(255, 224, 214) }
local KNOCKED: ScreenGrade.Look = { Blur = 12 }
local ARC_TIME = 1.3
local ARC_SIZE = 0.36
local FLINCH = math.rad(2.6)

local gui = Instance.new("ScreenGui")
gui.Name = "HurtEffects"
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.ResetOnSpawn = false
gui.DisplayOrder = -2

local washFrame = Instance.new("Frame")
washFrame.Size = UDim2.fromScale(1, 1)
washFrame.BackgroundColor3 = RED
washFrame.BorderSizePixel = 0
washFrame.Visible = false
washFrame.Parent = gui

local haze = Instance.new("ImageLabel")
haze.AnchorPoint, haze.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
haze.BackgroundTransparency = 1
haze.Visible = false
haze.Parent = gui



local EDGE_STRENGTH = 0.42
local edges = Instance.new("Frame")
edges.BackgroundTransparency = 1
edges.Size = UDim2.fromScale(1, 1)
edges.Visible = false
edges.Parent = gui
for _, strip in { { 0, 0, 0.2, 1, 0 }, { 0.8, 0, 0.2, 1, 180 }, { 0, 0, 1, 0.26, 90 }, { 0, 0.74, 1, 0.26, 270 } } do
	local frame = Instance.new("Frame")
	frame.Position, frame.Size = UDim2.fromScale(strip[1], strip[2]), UDim2.fromScale(strip[3], strip[4])
	frame.BackgroundColor3 = RED
	frame.BackgroundTransparency = 1
	frame.BorderSizePixel = 0
	frame.Parent = edges
	local fade = Instance.new("UIGradient")
	fade.Rotation = strip[5]
	fade.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(0.45, 0.78), NumberSequenceKeypoint.new(1, 1),
	})
	fade.Parent = frame
end
gui.Parent = LocalPlayer:WaitForChild("PlayerGui")
task.spawn(HurtHaze.Fill, haze)



local arcGui = Instance.new("ScreenGui")
arcGui.Name = "HurtArcs"
arcGui.IgnoreGuiInset = true
arcGui.ResetOnSpawn = false
arcGui.DisplayOrder = -2
arcGui.Parent = gui.Parent
local arcs = {}
local function NewArc()
	local ring = Instance.new("Frame")
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.fromScale(ARC_SIZE, ARC_SIZE)
	ring.SizeConstraint = Enum.SizeConstraint.RelativeYY
	ring.BackgroundTransparency = 1
	ring.Visible = false
	ring.Parent = arcGui
	local round = Instance.new("UICorner")
	round.CornerRadius = UDim.new(0.5, 0)
	round.Parent = ring
	local stroke = Instance.new("UIStroke")
	stroke.Color = RED
	stroke.Thickness = 7
	stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	stroke.Parent = ring
	local top = Instance.new("UIGradient")
	top.Rotation = 90
	top.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.06, 0.15), NumberSequenceKeypoint.new(0.13, 1), NumberSequenceKeypoint.new(1, 1),
	})
	top.Parent = stroke
	return { Ring = ring, Stroke = stroke, Until = 0, From = Vector3.zero, Strength = 0 }
end
for _ = 1, 4 do table.insert(arcs, NewArc()) end


local function Bearing(from: Vector3): number
	local at = workspace.CurrentCamera.CFrame
	local to = from - at.Position
	local look, right = at.LookVector * Vector3.new(1, 0, 1), at.RightVector * Vector3.new(1, 0, 1)
	return math.deg(math.atan2(to:Dot(right), to:Dot(look)))
end

local edge = 0
local wash, washTop, washRising = 0, 0, false
local low, lowWash, lowHaze, thin = 0, 0, 0, THIN


local function Low(): number
	local character = LocalPlayer.Character
	local humanoid = character and character:FindFirstChildOfClass("Humanoid")
	if not character or not humanoid or humanoid.Health <= 0 then return 0 end
	if character:GetAttribute("Downed") then return 1 end
	return math.clamp(1 - humanoid.Health / humanoid.MaxHealth / LOW_HEALTH, 0, 1)
end


local heart: Sound? = nil
local function Beat(): number
	heart = heart or SoundService:FindFirstChild("Heartbeat") :: Sound?
	if GuiService.ReducedMotionEnabled or not heart or not heart.IsPlaying or heart.TimeLength <= 0 then return 0.5 end
	return (1 - heart.TimePosition / heart.TimeLength) ^ 2
end



local flinch, flinchSpeed, applied = Vector3.zero, Vector3.zero, Vector3.zero

HurtRE.OnClientEvent:Connect(function(amount: number, from: Vector3?, blow: boolean?)
	local strength = math.clamp(amount / (if blow then FULL_BLOW else FULL_DAMAGE), 0.12, 1)
	Thump(strength)
	local snap = (0.3 + 0.7 * strength) * (if GuiService.ReducedMotionEnabled then 0.5 else 1)
	local shake = CameraFeel.Share
	if blow then
		ScreenGrade.Pulse("Blow", BLOW, snap, 0.04, 0.35 + 0.35 * strength)
		if shake > 0 then ScreenGrade.Pulse("Knocked", KNOCKED, snap * shake, 0.04, 0.2 + 0.25 * strength) end
	else
		ScreenGrade.Pulse("Hit", HIT, snap, 0.05, 0.45)
	end
	edge = math.max(edge, 0.3 + 0.7 * strength)

	washTop = math.max(if washRising then washTop else wash, WASH * (0.3 + 0.7 * strength))
	washRising = true
	local side = if math.random() < 0.5 then -1 else 1
	if from then
		local bearing = Bearing(from)
		side = if bearing > 0 then 1 else -1

		local pick = arcs[1]
		for _, arc in arcs do
			if arc.Until > os.clock() and (arc.From - from).Magnitude < 12 then pick = arc break end
			if arc.Until < pick.Until then pick = arc end
		end
		pick.From, pick.Until, pick.Strength = from, os.clock() + ARC_TIME, strength
	end
	local knock = FLINCH * strength * 22 * shake
	flinchSpeed += if blow then Vector3.new(0.4 * knock, 0.8 * side * knock, 1.7 * side * knock) else Vector3.new(0.8 * knock, 0.45 * side * knock, side * knock)
end)

RunService:BindToRenderStep("HurtEffects", Enum.RenderPriority.Camera.Value + 2, function(dt)
	dt = math.min(dt, 1 / 20)
	edge = math.max(edge - dt / EDGE_TIME, 0)
	edges.Visible = edge > 0
	if edge > 0 then
		for _, strip in edges:GetChildren() do strip.BackgroundTransparency = 1 - EDGE_STRENGTH * edge * edge end
	end

	if washRising then
		wash = math.min(wash + washTop * dt / WASH_RISE, washTop)
		washRising = wash < washTop
	else
		wash = math.max(wash - washTop * dt / WASH_FADE, 0)
	end
	local now = Low()
	if now ~= low then
		ScreenGrade.Set("LowHealth", LOW, now, if now > low then 0.2 else 1)
		low = now
	end
	lowWash += ((if low > 0 then math.lerp(LOW_WASH.Min, LOW_WASH.Max, low) else 0) - lowWash) * math.min(dt * 6, 1)
	lowHaze += ((if low > 0 then math.lerp(LOW_HAZE.Min, LOW_HAZE.Max, low) else 0) - lowHaze) * math.min(dt * (if low > 0 then 5 else 2), 1)
	haze.Visible = lowHaze > 0.01
	if haze.Visible then
		haze.ImageTransparency = 1 - lowHaze * (1 - BEAT * (1 - Beat()))
		thin += (THIN * (1 - low) - thin) * math.min(dt * 3, 1)
		haze.Size = UDim2.fromScale(1 + thin, 1 + thin)
	end
	local red = math.min(wash + lowWash, WASH_MOST)
	washFrame.Visible = red > 0.004
	washFrame.BackgroundTransparency = 1 - red

	local clock = os.clock()
	for _, arc in arcs do
		local left = (arc.Until - clock) / ARC_TIME
		arc.Ring.Visible = left > 0
		if left > 0 then
			arc.Ring.Rotation = Bearing(arc.From)
			arc.Stroke.Thickness = 5 + 6 * arc.Strength
			arc.Stroke.Transparency = 1 - math.min(left * 2.2, 1) * 0.9
		end
	end

	if flinchSpeed.Magnitude < 1e-4 and flinch.Magnitude < 1e-5 and applied.Magnitude < 1e-5 then return end
	for _ = 1, 4 do
		flinchSpeed += (-420 * flinch - 30 * flinchSpeed) * dt / 4
		flinch += flinchSpeed * dt / 4
	end
	local change = flinch - applied
	applied = flinch
	workspace.CurrentCamera.CFrame *= CFrame.Angles(change.X, change.Y, flinch.Z)
end)
