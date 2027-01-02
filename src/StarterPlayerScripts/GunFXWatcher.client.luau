
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunFX = require(ReplicatedStorage:WaitForChild("GunFX"))
local Effects = require(ReplicatedStorage:WaitForChild("Client"):WaitForChild("Effects"))
local RenderEffectRE = ReplicatedStorage:WaitForChild("RemoteEvents"):WaitForChild("Weapons"):WaitForChild("Guns"):WaitForChild("RenderGunEffectRequest")

RenderEffectRE.OnClientEvent:Connect(function(tool, hits, bounces, from, ammo, suppressed)
	if Effects.Replaying() then return end

	GunFX.Seen(if typeof(tool) == "Instance" and tool:IsA("Tool") then tool else nil, hits, bounces, from, ammo, suppressed == true)
end)


local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")
local FlareFlight = require(ReplicatedStorage:WaitForChild("FlareFlight"))
local UIStyle = require(ReplicatedStorage:WaitForChild("UIStyle"))
local FlareRE = ReplicatedStorage.RemoteEvents.Weapons.Guns:WaitForChild("FlareFlight")
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local FADE = 1.5
local STRAY = 30
local SMOKE_CLEAR = 6
local folder = Instance.new("Folder")
folder.Name = "Flares"
folder.Parent = workspace
local flares = {}

local function Build(): BasePart
	local part = Instance.new("Part")
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(0.35, 0.35, 0.35)
	part.Material = Enum.Material.Neon
	part.Color = Color3.fromRGB(255, 70, 50)
	part.Anchored, part.CanCollide, part.CanQuery, part.CanTouch, part.CastShadow = true, false, false, false, false
	local light = Instance.new("PointLight")
	light.Name = "Light"
	light.Color = Color3.fromRGB(255, 70, 45)
	light.Range = 60
	light.Brightness = 4
	light.Shadows = not UIStyle.Touch()
	light.Parent = part
	local sparks = Instance.new("ParticleEmitter")
	sparks.Name = "Sparks"
	sparks.Texture = SPARK
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 180, 150), Color3.fromRGB(255, 40, 20))
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparks.Lifetime = NumberRange.new(0.2, 0.45)
	sparks.Speed = NumberRange.new(1, 4)
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.Rate = 60
	sparks.Parent = part
	local smoke = Instance.new("ParticleEmitter")
	smoke.Name = "Smoke"
	smoke.Texture = SMOKE
	smoke.Color = ColorSequence.new(Color3.fromRGB(235, 175, 170))
	smoke.LightInfluence = 0.6
	smoke.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 3.5) })
	smoke.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.55), NumberSequenceKeypoint.new(1, 1) })
	smoke.Lifetime = NumberRange.new(2.5, 4)
	smoke.Speed = NumberRange.new(0.2, 0.8)
	smoke.Acceleration = Vector3.new(0, 1.5, 0)
	smoke.Rate = 18
	smoke.Parent = part
	local hiss = Instance.new("Sound")


	hiss.SoundId = "rbxassetid://9112906396"
	hiss.Looped = true
	hiss.Volume = 0.5
	hiss.PlaybackSpeed = 1.6
	hiss.RollOffMaxDistance = 120
	hiss.Parent = part
	part.Parent = folder
	hiss:Play()
	return part
end

local function GoOut(flare)
	if flare.Out then return end
	flare.Out = true
	local part = flare.Part
	part.Sparks.Enabled, part.Smoke.Enabled = false, false
	TweenService:Create(part.Light, TweenInfo.new(FADE), { Brightness = 0 }):Play()
	TweenService:Create(part, TweenInfo.new(FADE), { Transparency = 1 }):Play()
	TweenService:Create(part:FindFirstChildOfClass("Sound"), TweenInfo.new(FADE), { Volume = 0 }):Play()
	task.delay(FADE + 3, function() part:Destroy() end)
end


local staged = 0
Effects.Flare = function(from: Vector3, speed: Vector3, gun: Tool?): () -> ()
	staged -= 1
	local id = staged
	local flare = { Part = Build(), Position = from, Velocity = speed, Born = workspace:GetServerTimeNow(), Flying = true, From = from, Gun = gun, Shown = 0, Staged = true }
	flare.Part.Position = from
	flares[id] = flare
	return function()
		flares[id] = nil
		GoOut(flare)
	end
end

FlareRE.OnClientEvent:Connect(function(kind, id, position, extra, sentAt, gun)
	if Effects.Replaying() then return end
	if kind == "Launch" and typeof(position) == "Vector3" and typeof(extra) == "Vector3" and type(sentAt) == "number" then
		local flare = { Part = Build(), Position = position, Velocity = extra, Born = sentAt, Flying = true, From = position, Gun = gun, Shown = 0 }

		local behind = math.clamp(workspace:GetServerTimeNow() - sentAt, 0, 0.5)
		while behind > 0 do
			local step = math.min(behind, 1 / 60)
			flare.Position, flare.Velocity = FlareFlight.Step(flare.Position, flare.Velocity, step)
			behind -= step
		end
		flare.Part.Position = flare.Position
		flares[id] = flare
	elseif kind == "Land" and flares[id] and typeof(position) == "Vector3" then
		local flare = flares[id]
		flare.Flying = false
		flare.Part.Position = position
		flare.Part.Smoke.Enabled = true
		if extra == true then
			GunFX.FlareBurst(position)
			GoOut(flare)
		end
	end
end)


RunService:BindToRenderStep("Flares", Enum.RenderPriority.Camera.Value + 4, function(dt)
	local now = workspace:GetServerTimeNow()
	for id, flare in flares do
		local age = now - flare.Born
		if age > FlareFlight.LIFE then
			GoOut(flare)
			flares[id] = nil
			continue
		end
		if flare.Flying then
			local from = flare.Position
			flare.Position, flare.Velocity = FlareFlight.Step(flare.Position, flare.Velocity, dt)
			local floor = flare.Staged and workspace:Raycast(from, flare.Position - from)
			if floor then flare.Flying, flare.Position = false, floor.Position end
			if flare.Gun then
				local muzzle = typeof(flare.Gun) == "Instance" and flare.Gun:IsDescendantOf(workspace) and GunFX.MuzzleCFrame(flare.Gun)
				if muzzle and (muzzle.Position - flare.From).Magnitude < STRAY then flare.Off = muzzle.Position - flare.Position end
				flare.Gun = nil
			end
			flare.Part.Position = if flare.Off then FlareFlight.Drawn(flare.Position, flare.Off, flare.Shown) else flare.Position
			flare.Shown += dt
			flare.Part.Smoke.Enabled = (flare.Part.Position - workspace.CurrentCamera.CFrame.Position).Magnitude > SMOKE_CLEAR
		end
		if not flare.Out then

			flare.Part.Light.Brightness = 3.6 + math.noise(age * 9, id) * 1.6
		end
	end
end)
