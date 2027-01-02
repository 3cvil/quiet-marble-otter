


local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GunMods = require(script.Parent:WaitForChild("GunMods"))
local AmmoTypes = require(script.Parent:WaitForChild("AmmoTypes"))
local GunSpread = require(script.Parent:WaitForChild("GunSpread"))
local PlayerSettings = require(script.Parent:WaitForChild("PlayerSettings"))
local GunCrosshair = require(script.Parent:WaitForChild("GunCrosshair"))
local Breakables = require(script.Parent:WaitForChild("Breakables"))
local Blast = require(script.Parent:WaitForChild("Client"):WaitForChild("Blast"))
local BodyHoles = require(script.Parent:WaitForChild("Client"):WaitForChild("BodyHoles"))
local RunService = game:GetService("RunService")
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Lighting = game:GetService("Lighting")

local GunFX = {}

local LocalPlayer = Players.LocalPlayer
local Terrain = workspace.Terrain
local FLASH_TEXTURE = "rbxasset://textures/particles/fire_main.dds"
local SMOKE_TEXTURE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK_TEXTURE = "rbxasset://textures/particles/sparkles_main.dds"
local TRACER_SPEED = 1400

local speeds = {}
local function SpeedFor(tool: Tool): number
	local key = tool.Name .. "|" .. tostring(tool:GetAttribute("Mods") or "")
	if speeds[key] then return speeds[key] end
	local settings = GunMods.For(tool)
	local bulletSpeed = settings and settings.BulletSpeed or 1000
	speeds[key] = TRACER_SPEED * bulletSpeed / 1000
	return speeds[key]
end
local TRACER_LENGTH = 9
local TRACER_MIN_TIME = 0.06
local TRACER_WIDTH = 0.002
local TRACER_NEAR = 0.018
local MAX_HOLES = 60
local MAX_CASINGS = 30
local CASING_BRASS = Color3.fromRGB(196, 156, 72)




local CASING_SCALE, SHELL_SCALE = 0.011, 0.0075
local CALIBRES = {
	["9mm"] = { 19, 9.9, "Straight" },
	[".45 ACP"] = { 23, 12, "Straight" },
	[".380 ACP"] = { 17, 9.5, "Straight" },
	[".50 AE"] = { 33, 13.9, "Straight" },
	[".500 Bushwhacker"] = { 41.3, 14.2, "Straight" },
	[".50 BMG"] = { 99, 20.4, "Bottle" },
	["5.7x28mm"] = { 28.9, 7.9, "Bottle" },
	["4.6x30mm"] = { 30.5, 8, "Bottle" },
	["5.45x39mm"] = { 39.5, 10, "Bottle" },
	["7.62x39mm"] = { 38.7, 11.3, "Bottle" },
	["5.56x45mm"] = { 44.7, 9.6, "Bottle" },
	["7.62x51mm"] = { 51, 12, "Bottle" },
	[".30-06"] = { 63, 12, "Bottle" },
	["12 gauge"] = { 70, 20.5, "Shell" },
}
local CASE_OF_ROUND = 0.72
local casingShapes = {}
local function CasingShape(shape: string): BasePart?
	if casingShapes[shape] == nil then
		local weapons = ReplicatedStorage:FindFirstChild("Tools") and ReplicatedStorage.Tools:FindFirstChild("Weapons")
		local from = weapons and require(ReplicatedStorage:WaitForChild("SaveIds")).Tool(if shape == "Bottle" then "FN 5-7" else "Glock 19")
		casingShapes[shape] = from and from:FindFirstChild("Casing") or false
	end
	return casingShapes[shape] or nil
end
local function BuildCasing(tool: Tool, fallback: BasePart): BasePart
	local round = if tool:GetAttribute("BeltFed") then tool:FindFirstChild("Cartridge", true) else nil
	if round and round:IsA("BasePart") then
		local clone = (CasingShape("Bottle") or fallback):Clone()
		clone.Size = Vector3.new(round.Size.X * CASE_OF_ROUND, round.Size.Y, round.Size.Z)
		return clone
	end
	local calibre = CALIBRES[AmmoTypes.Calibre(tool) or ""]
	if not calibre then return fallback:Clone() end
	local scale = if calibre[3] == "Shell" then SHELL_SCALE else CASING_SCALE
	local length, width = calibre[1] * scale, calibre[2] * scale
	if calibre[3] == "Shell" then
		local shell = Instance.new("Part")
		shell.Shape = Enum.PartType.Cylinder
		shell.Size = Vector3.new(length, width, width)
		shell.Color = Color3.fromRGB(150, 28, 24)
		shell.Material = Enum.Material.Plastic
		local base = Instance.new("Part")
		base.Shape = Enum.PartType.Cylinder
		base.Size = Vector3.new(length * 0.25, width * 1.04, width * 1.04)
		base.Color = CASING_BRASS
		base.Material = Enum.Material.Metal
		base.CanCollide, base.CanQuery, base.CanTouch, base.Massless = false, false, false, true
		base.Parent = shell


		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1 = shell, base
		weld.C0 = CFrame.new(-length * 0.38, 0, 0)
		weld.Parent = base
		shell:SetAttribute("Shell", true)
		return shell
	end
	local template = CasingShape(calibre[3]) or fallback
	local clone = template:Clone()
	clone.Size = Vector3.new(length, width, width)
	return clone
end

local casingTemplates: { [string]: BasePart } = {}
local function MakeCasing(tool: Tool, fallback: BasePart): BasePart
	local key = if tool:GetAttribute("BeltFed") then tool.Name else AmmoTypes.Calibre(tool) or tool.Name
	local template = casingTemplates[key]
	if not template then
		template = BuildCasing(tool, fallback)
		if not template:GetAttribute("Shell") then

			for _, child in template:GetChildren() do
				if not child:IsA("DataModelMesh") then child:Destroy() end
			end
			template.Color = CASING_BRASS
			template.Material = Enum.Material.Metal
			template.Reflectance = 0.15
		end
		template.Transparency = 0
		template.Anchored = true
		template.CanCollide, template.CanQuery, template.CanTouch, template.CastShadow = false, false, false, false
		casingTemplates[key] = template
	end
	return template:Clone()
end
local LINK_STEEL = Color3.fromRGB(104, 106, 110)
local STRAY_MUZZLE = 40
local EFFECT_RANGE = 550
local WISP_RANGE = 130
local CASING_RANGE = 80
local MARK_RANGE = 260

local WHIZZ_RADIUS = 7
local WHIZZ_SOUNDS = { "rbxassetid://9114115640", "rbxassetid://9114115733" }
local SHAKE_MAX = math.rad(1.6)
local SHAKE_DECAY = 9

local folder = Instance.new("Folder")
folder.Name = "GunFX"
folder.Parent = workspace

local holes = {}
local tracers = {}
local casings = {}
local links = {}


local shake = 0
RunService:BindToRenderStep("BulletShake", Enum.RenderPriority.Camera.Value + 1, function(dt)
	if shake < 0.0005 then shake = 0 return end
	local t = os.clock() * 38
	local camera = workspace.CurrentCamera
	if camera.CameraType == Enum.CameraType.Custom then
		camera.CFrame *= CFrame.Angles(math.noise(t, 0.3) * shake, math.noise(0.7, t) * shake, math.noise(t, 2.1) * shake * 0.5)
	end
	shake *= math.exp(-SHAKE_DECAY * dt)
end)

local whizzAttachment = Instance.new("Attachment")
whizzAttachment.Name = "Whizz"
whizzAttachment.Parent = Terrain

local function NearMiss(from: Vector3, to: Vector3, speed: number)
	local character = LocalPlayer.Character
	local head = character and character:FindFirstChild("Head")
	if not head then return end
	local path = to - from
	local length = path.Magnitude
	if length < 1 then return end
	local direction = path / length
	local along = (head.Position - from):Dot(direction)
	if along < 2 or along > length + 2 then return end
	local closest = from + direction * math.min(along, length)
	local miss = (head.Position - closest).Magnitude
	if miss > WHIZZ_RADIUS or miss < 0.6 then return end
	task.delay(along / speed, function()
		local closeness = 1 - miss / WHIZZ_RADIUS
		local sound = Instance.new("Sound")
		sound.SoundId = WHIZZ_SOUNDS[math.random(#WHIZZ_SOUNDS)]
		sound.Volume = 0.35 + 0.5 * closeness
		sound.PlaybackSpeed = 0.95 + math.random() * 0.15
		sound.RollOffMinDistance = 4
		sound.RollOffMaxDistance = 40
		whizzAttachment.WorldPosition = closest
		sound.Parent = whizzAttachment
		sound:Play()
		Debris:AddItem(sound, 2.5)
		shake = math.max(shake, SHAKE_MAX * (0.35 + 0.65 * closeness))
	end)
end

local function Emitter(props): ParticleEmitter
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	for k, v in props do e[k] = v end
	return e
end



local function Count(number: number): number
	return math.floor(number * PlayerSettings.Get("Particles") + math.random())
end


local function NewAnchor(name: string)
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	p.Transparency = 1
	p.Size = Vector3.one * 0.1
	p.Parent = folder
	return p
end
local anchor = NewAnchor("FXAnchor")



local spare: { [Instance]: { Attachment } } = {}
local function Take(template: Attachment, life: number): Attachment
	local pile = spare[template]
	if not pile then
		pile = {}
		spare[template] = pile
	end
	local a = table.remove(pile)
	if not a then
		a = template:Clone()
		a.Parent = anchor
	end
	task.delay(life, table.insert, pile, a)
	return a
end

local muzzleTemplate = Instance.new("Attachment")



local WISP_TEXTURE = "rbxassetid://107107164165214"
local BURST_TEXTURE, JET_TEXTURE, BALL_TEXTURE =
	"rbxassetid://128864166444780", "rbxassetid://132836140426131", "rbxassetid://75935300514514"
task.spawn(function()
	local list = {}
	for _, id in { BURST_TEXTURE, JET_TEXTURE, BALL_TEXTURE, "rbxassetid://80011574212750", WISP_TEXTURE } do
		local image = Instance.new("Decal")
		image.Texture = id
		table.insert(list, image)
	end
	game:GetService("ContentProvider"):PreloadAsync(list)
end)
local ballFire = Emitter({ Name = "Fire", Texture = BURST_TEXTURE, LightInfluence = 0,
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0),
	Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), ZOffset = 0.1,
	EmissionDirection = Enum.NormalId.Front, LockedToPart = true })
local tongueFire = Emitter({ Name = "Fire", Texture = JET_TEXTURE, LightInfluence = 0,
	FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0),
	Speed = NumberRange.new(0.5), Orientation = Enum.ParticleOrientation.VelocityParallel,
	Rotation = NumberRange.new(-90),
	EmissionDirection = Enum.NormalId.Front, LockedToPart = true })
do
	local glow = ballFire:Clone()
	glow.Name = "Glow"
	glow.Parent = muzzleTemplate
end

Emitter({ Name = "Embers", Texture = SPARK_TEXTURE, LightEmission = 1, LightInfluence = 0, Brightness = 3,
	Color = ColorSequence.new(Color3.fromRGB(255, 240, 205), Color3.fromRGB(255, 170, 80)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.09), NumberSequenceKeypoint.new(1, 0.03) }),
	Squash = NumberSequence.new(1.4), Orientation = Enum.ParticleOrientation.VelocityParallel,
	Lifetime = NumberRange.new(0.05, 0.1), EmissionDirection = Enum.NormalId.Front, Drag = 4 }).Parent = muzzleTemplate
local GAS_DRAG = 8
Emitter({ Name = "Smoke", Texture = SMOKE_TEXTURE, LightInfluence = 1, Drag = GAS_DRAG,
	EmissionDirection = Enum.NormalId.Front, Acceleration = Vector3.new(0, 1.5, 0), Rotation = NumberRange.new(0, 360),
	ZOffset = 0.4 }).Parent = muzzleTemplate
local light = Instance.new("PointLight")

light.Name = "Light"; light.Enabled = false; light.Shadows = false
light.Parent = muzzleTemplate






local HEAT_PER_SHOT = 1
local MAX_HEAT = 6
local COOL_TIME = 1.0


local SMOKES = {
	["Walther PPK"] = { 0.45, 7 }, ["Scrap Pistol"] = { 1, 3 }, ["Ruger 10/22"] = { 0.4, 14 }, ["CZ-75"] = { 0.55, 16 }, ["P320"] = { 0.55, 16 },
	["USP Compact"] = { 0.6, 13 }, ["M1911"] = { 0.65, 8 }, ["Desert Eagle"] = { 0.95, 6 }, ["S&W 500"] = { 1.15, 4 },
	["Flare Gun"] = { 1.1, 1 },
	["MP5K"] = { 0.7, 28 }, ["MP7"] = { 0.65, 32 }, ["P90"] = { 0.7, 40 }, ["Micro Uzi"] = { 0.75, 28 }, ["Mini Uzi"] = { 0.8, 28 },
	["AR-15"] = { 0.95, 26 }, ["M4A1"] = { 0.95, 26 }, ["AK-74U"] = { 1.1, 26 }, ["Draco"] = { 1.2, 24 }, ["AKMS"] = { 1.15, 26 },
	["M1 Garand"] = { 1.05, 8 }, ["Remington 700"] = { 1, 4 }, ["Winchester 94"] = { 1.1, 5 }, ["BFG-50"] = { 1.9, 2 },
	["Double Barrel"] = { 1.5, 2 }, ["Sawed-Off 870"] = { 1.45, 4 }, ["Shockwave"] = { 1.4, 4 }, ["Benelli M4"] = { 1.35, 6 },
	["M249"] = { 1.8, 55 }, ["M240"] = { 2, 55 }, ["MG42"] = { 2, 50 }, ["Minigun"] = { 3, 110 },
}
local SMOKES_KIND = { Pistol = { 0.55, 12 }, Automatic = { 0.75, 24 }, Rifle = { 1, 20 }, Shotgun = { 1.4, 5 } }
local SMOKE_HOLD = 1
local SMOKE_TIME, SMOKE_TIME_SIZE = 2, 2.2
local COLD = 0.07
local SMOKE_GAP = 0.13
local WISP_RISE = 1.4
local WISP_HEIGHT = 1.6
local WISP_REACH = 0.8
local WISP_FADE = 1.1
local WISP_TILE = 1.5
local WISP_WIDTH, WISP_THICK = 0.55, 0.85
local barrels = {}



local HIDDEN = 0.995

local function Strand(size: number)
	local start, tip, beam = Instance.new("Attachment"), Instance.new("Attachment"), Instance.new("Beam")
	start.Name, tip.Name = "BarrelSmoke", "BarrelSmokeTip"
	beam.Attachment0, beam.Attachment1 = start, tip
	beam.FaceCamera = true
	beam.Segments = 24
	beam.Texture = WISP_TEXTURE
	beam.TextureMode = Enum.TextureMode.Wrap
	beam.TextureLength = WISP_TILE * math.sqrt(size)
	beam.TextureSpeed = WISP_RISE / beam.TextureLength
	beam.LightInfluence = 0.8
	beam.ZOffset = 0.3
	beam.Color = ColorSequence.new(Color3.fromRGB(215, 215, 215))
	beam.Width0 = 0.06
	beam.Transparency = NumberSequence.new(HIDDEN)
	beam.Parent = start
	start.Parent, tip.Parent = anchor, anchor
	return { Start = start, Tip = tip, Beam = beam, Hidden = true }
end

local function HeatBarrel(tool: Tool, suppressed: boolean, scale: number)
	local barrel = barrels[tool]
	if not barrel then
		local kind = SMOKES[string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")]
			or SMOKES_KIND[tool:GetAttribute("Category")] or SMOKES_KIND.Pistol
		barrel = { Heat = 0, Smoke = 0, Size = kind[1], Shots = kind[2], LastShot = 0, Path = {}, Grow = 0, Loose = 1, Phase = math.random() * 100,
			Strand = Strand(kind[1]), Spare = Strand(kind[1]) }
		barrels[tool] = barrel
	end
	barrel.Heat = math.min(barrel.Heat + HEAT_PER_SHOT * (if suppressed then 1.3 else 1) * scale, MAX_HEAT)
	barrel.Smoke = math.min(barrel.Smoke + (if suppressed then 1.3 else 1) / barrel.Shots, 1)
	barrel.LastShot = os.clock()
end




local CLOUD_HEAT = 4
local cloudTemplate = Instance.new("Attachment")
Emitter({ Name = "Cloud", Texture = SMOKE_TEXTURE, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(225, 225, 222)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(0.3, 2.6), NumberSequenceKeypoint.new(1, 4.5) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.82), NumberSequenceKeypoint.new(0.4, 0.8), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(3.5, 6), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(18, 18),
	EmissionDirection = Enum.NormalId.Front, Acceleration = Vector3.new(0, 0.25, 0), Drag = 1.6,
	ZOffset = 1.5,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-12, 12), LockedToPart = false }).Parent = cloudTemplate



local CLOUD_GAP = 0.5
local lastCloud = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()
local function DumpCloud(tool: Tool, cf: CFrame, heat: number, suppressed: boolean, firstPerson: boolean, life: NumberRange?)
	if heat < CLOUD_HEAT then return end
	local now = os.clock()
	if now - (lastCloud[tool] or 0) < CLOUD_GAP then return end
	lastCloud[tool] = now
	local a = cloudTemplate:Clone()
	a.WorldCFrame = cf * CFrame.new(0, 0, if firstPerson then -5 else -0.8)
	a.Parent = anchor
	if firstPerson then
		a.Cloud.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.93), NumberSequenceKeypoint.new(0.4, 0.92), NumberSequenceKeypoint.new(1, 1) })
	end
	if life then a.Cloud.Lifetime = life end
	a.Cloud:Emit(Count(if suppressed or firstPerson then 1 else 2))
	Debris:AddItem(a, 6.5)
end


local HANGS = { ["S&W 500"] = 1, ["Desert Eagle"] = 0.6, ["BFG-50"] = 1.7, ["Double Barrel"] = 1.4, ["Sawed-Off 870"] = 1.1, ["Shockwave"] = 1.1,
	["Benelli M4"] = 0.9, ["Remington 700"] = 0.7, ["Winchester 94"] = 0.8, ["M1 Garand"] = 0.6 }
local HANG_LIFE = 3.4
local hangTemplate = Instance.new("Attachment")
Emitter({ Name = "Cloud", Texture = SMOKE_TEXTURE, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(218, 219, 221)),
	Drag = 3.5, SpreadAngle = Vector2.new(28, 28), EmissionDirection = Enum.NormalId.Front, Acceleration = Vector3.new(0, 0.6, 0), ZOffset = 0.8,
	Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-14, 14), LockedToPart = false }).Parent = hangTemplate
local function HangCloud(tool: Tool, cf: CFrame, suppressed: boolean, firstPerson: boolean)
	local size = HANGS[string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")]
	if not size then return end
	local now = os.clock()
	if now - (lastCloud[tool] or 0) < CLOUD_GAP then return end
	lastCloud[tool] = now
	if suppressed then size *= 0.5 end
	local a = Take(hangTemplate, HANG_LIFE)

	a.WorldCFrame = cf * CFrame.new(0, 0, if firstPerson then -2.5 else -0.4)
	local clear = if not firstPerson then 0.4 elseif GunCrosshair.DownSights() then 0.9 else 0.75
	local cloud, across = a.Cloud, 1.8 * math.sqrt(size)
	cloud.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, across * 0.4), NumberSequenceKeypoint.new(0.15, across), NumberSequenceKeypoint.new(1, across * 1.9) })
	cloud.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.06, clear), NumberSequenceKeypoint.new(0.45, clear + (1 - clear) * 0.4), NumberSequenceKeypoint.new(1, 1) })
	cloud.Speed = NumberRange.new(1, 8 * size + 4)
	cloud.Lifetime = NumberRange.new(HANG_LIFE * 0.55, HANG_LIFE)
	cloud:Emit(Count(if firstPerson then 3 else 6))
end




local function WispFade(thick: number, loose: number): NumberSequence
	local points = {}
	for i = 0, 10 do
		local t = i / 10
		local shape = math.min(1, t * 8) * (1 - t) ^ 1.3
		local left = math.clamp((t - loose) / 0.35 + 1 - loose, 0, 1)
		points[i + 1] = NumberSequenceKeypoint.new(t, 1 - thick * shape * left)
	end
	return NumberSequence.new(points)
end

local function WispHeight(barrel): number
	return WISP_HEIGHT * math.sqrt(barrel.Size) * (0.55 + 0.65 * barrel.Smoke) * (0.15 + 0.85 * barrel.Grow)
end


local function MuzzleAt(path, when: number): (Vector3, Vector3)
	for i = #path - 1, 1, -1 do
		local a, b = path[i], path[i + 1]
		if a.T <= when or i == 1 then
			local gap = math.max(b.T - a.T, 1e-3)
			local speed = (b.At - a.At) / gap
			if speed.Magnitude > 3 then speed = speed.Unit * 3 end
			return a.At:Lerp(b.At, math.clamp((when - a.T) / gap, 0, 1)), speed
		end
	end
	return path[1].At, Vector3.zero
end



local function Rising(pull: Vector3, height: number): Vector3
	local up = math.clamp(pull.Y, height * 0.25, height * 0.6)
	local side = Vector3.new(pull.X, 0, pull.Z)
	if side.Magnitude > up then side = side.Unit * up end
	return side + Vector3.yAxis * up
end


local function SideOn(from: Vector3, to: Vector3): number
	local along, look = to - from, (from + to) / 2 - workspace.CurrentCamera.CFrame.Position
	if along.Magnitude < 0.01 or look.Magnitude < 0.01 then return 0 end
	return math.clamp((1 - math.abs(along.Unit:Dot(look.Unit))) / 0.25, 0, 1)
end


local function BendStrand(barrel, muzzle: Vector3, now: number)
	local strand = barrel.Strand
	local smoke = barrel.Smoke
	local height = WispHeight(barrel)
	local age = height / WISP_RISE
	local phase = barrel.Phase
	local function Sway(row: number, amount: number): Vector3
		return Vector3.new(math.noise(phase + now * 0.45, row), 0, math.noise(phase + now * 0.45, row + 50)) * amount * height
	end
	local from, fromSpeed = MuzzleAt(barrel.Path, now - age)
	local _, speed = MuzzleAt(barrel.Path, now)
	local tip = from + Vector3.yAxis * height + Sway(1.3, 0.5)

	local out = Vector3.yAxis * height * 0.4 - speed * age * 0.33 + Sway(4.7, 0.5)
	local over = Vector3.yAxis * height * 0.4 - fromSpeed * age * 0.33 + Sway(8.1, 0.9)
	out, over = Rising(out, height), Rising(over, height)
	strand.Start.WorldPosition, strand.Tip.WorldPosition = muzzle, tip
	strand.Start.WorldAxis, strand.Tip.WorldAxis = out.Unit, over.Unit
	local beam = strand.Beam
	strand.Hidden = false
	beam.CurveSize0, beam.CurveSize1 = out.Magnitude, over.Magnitude

	local slim, faint = if barrel.Near then 0.6 else 1, if barrel.Near then 0.65 else 1
	local width = barrel.Size * (0.45 + 0.95 * smoke) * slim
	beam.Width0 = 0.06 * math.max(width, 0.6)
	beam.Width1 = WISP_WIDTH * width * (0.3 + 0.7 * barrel.Grow)
	strand.Thick = math.min(0.95, WISP_THICK * barrel.Size ^ 0.35 * (0.4 + 0.6 * smoke)) * faint
	beam.Transparency = WispFade(strand.Thick * SideOn(muzzle, tip), barrel.Loose)
end

local function HideStrand(strand)
	if strand.Hidden then return end
	strand.Hidden = true
	strand.Beam.Transparency = NumberSequence.new(HIDDEN)
end


local function LeaveWisp(barrel, now: number)
	if not barrel.Left and barrel.Grow > 0.25 and barrel.Loose < 0.6 then
		barrel.Left = now
		barrel.Strand, barrel.Spare = barrel.Spare, barrel.Strand
		local strand = barrel.Spare
		strand.From, strand.To, strand.Wide = strand.Start.WorldPosition, strand.Tip.WorldPosition, strand.Beam.Width1
		barrel.Phase += 13
	end
	barrel.Grow = 0
	table.clear(barrel.Path)
end


local function DriftWisp(barrel, now: number)
	local strand, gone = barrel.Spare, (now - barrel.Left) / WISP_FADE
	if gone >= 1 then
		barrel.Left = nil
		return HideStrand(strand)
	end
	local up = Vector3.yAxis * WISP_RISE * (now - barrel.Left)
	strand.Start.WorldPosition, strand.Tip.WorldPosition = strand.From + up * 0.7, strand.To + up * 0.5
	strand.Beam.Width0, strand.Beam.Width1 = 0.06 + gone * 0.3 * strand.Wide, strand.Wide * (1 + gone * 0.7)
	strand.Beam.Transparency = WispFade(strand.Thick * (1 - gone) ^ 1.3 * SideOn(strand.Start.WorldPosition, strand.Tip.WorldPosition), gone * 0.5)
end

local impactTemplate = Instance.new("Attachment")
Emitter({ Name = "Blood", Texture = SMOKE_TEXTURE, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(120, 0, 0)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.25), NumberSequenceKeypoint.new(1, 0.7) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.25, 0.5), Speed = NumberRange.new(3, 9), SpreadAngle = Vector2.new(40, 40),
	EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -30, 0) }).Parent = impactTemplate

Emitter({ Name = "Drops", Texture = SMOKE_TEXTURE, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(95, 0, 0)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.14), NumberSequenceKeypoint.new(1, 0.05) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0.1), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.4, 0.7), Speed = NumberRange.new(8, 18), SpreadAngle = Vector2.new(50, 50),
	EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -70, 0), Drag = 1 }).Parent = impactTemplate



local CHIP_TEXTURE = "rbxassetid://80011574212750"
local function Size(...: number): NumberSequence
	local sizes = { ... }
	local points = {}
	for i, size in sizes do points[i] = NumberSequenceKeypoint.new((i - 1) / (#sizes - 1), size) end
	return NumberSequence.new(points)
end
local CHIP_FADE = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(0.8, 0), NumberSequenceKeypoint.new(1, 1) })
local function Streaks(speed: number, length: number)
	return Emitter({ Name = "Sparks", Texture = SPARK_TEXTURE, LightEmission = 1, LightInfluence = 0, Brightness = 4,
		Color = ColorSequence.new(Color3.fromRGB(255, 235, 180), Color3.fromRGB(255, 130, 40)), Size = Size(0.16, 0.1, 0),
		Squash = NumberSequence.new(length), Orientation = Enum.ParticleOrientation.VelocityParallel,
		Lifetime = NumberRange.new(0.15, 0.45), Speed = NumberRange.new(speed * 0.4, speed), SpreadAngle = Vector2.new(60, 60),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -70, 0), Drag = 2 })
end
local function Puff(from: number, to: number, speed: number, clear: number, life: number)
	return Emitter({ Name = "Puff", Texture = SMOKE_TEXTURE, LightInfluence = 1, Size = Size(from, to * 0.75, to),
		ZOffset = to / 2,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(1, 1) }),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-40, 40),
		Lifetime = NumberRange.new(life * 0.6, life), Speed = NumberRange.new(speed * 0.3, speed), SpreadAngle = Vector2.new(30, 30),
		EmissionDirection = Enum.NormalId.Top, Drag = 5, Acceleration = Vector3.new(0, -2, 0) })
end
local function Chips(size: number, speed: number, thin: number, spread: number)
	return Emitter({ Name = "Chips", Texture = CHIP_TEXTURE, LightInfluence = 1, Size = Size(size, size), Transparency = CHIP_FADE,
		FlipbookLayout = Enum.ParticleFlipbookLayout.Grid2x2, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookStartRandom = true,
		FlipbookFramerate = NumberRange.new(0), Squash = NumberSequence.new(thin),
		Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-500, 500),
		Lifetime = NumberRange.new(0.35, 0.75), Speed = NumberRange.new(speed * 0.35, speed), SpreadAngle = Vector2.new(spread, spread),
		EmissionDirection = Enum.NormalId.Top, Acceleration = Vector3.new(0, -70, 0), Drag = 1 })
end

local HITS = {
	Metal = { Streaks(34, 1.6), Puff(0.2, 0.8, 3, 0.75, 0.4), Sparks = { 7, 12 }, Puffs = { 1, 1 }, Dust = Color3.fromRGB(150, 150, 150), Mix = 0.8 },
	Stone = { Streaks(22, 1), Puff(0.35, 2, 8, 0.4, 0.9), Chips(0.15, 20, 0, 45), Sparks = { 0, 2 }, Puffs = { 3, 4 }, Chips = { 5, 8 }, Dust = Color3.fromRGB(185, 180, 170), Mix = 0.5 },
	Wood = { Puff(0.25, 1.1, 5, 0.6, 0.6), Chips(0.2, 18, 1.5, 40), Puffs = { 1, 2 }, Chips = { 6, 10 }, Dust = Color3.fromRGB(190, 150, 105), Mix = 0.6, Light = 0.35 },
	Glass = { Chips(0.13, 18, 0.6, 35), Chips = { 8, 12 }, Dust = Color3.fromRGB(225, 240, 245), Mix = 0.9 },
	Dirt = { Puff(0.35, 1.7, 12, 0.35, 0.8), Chips(0.12, 22, 0, 22), Puffs = { 3, 4 }, Chips = { 6, 9 }, Dust = Color3.fromRGB(95, 75, 55), Mix = 0.5 },
	Snow = { Puff(0.35, 1.9, 12, 0.25, 0.8), Chips(0.1, 18, 0, 25), Puffs = { 4, 5 }, Chips = { 5, 8 }, Dust = Color3.fromRGB(245, 248, 252), Mix = 0.9 },
	Soft = { Puff(0.2, 0.9, 4, 0.5, 0.7), Chips(0.09, 9, 0.8, 50), Puffs = { 1, 2 }, Chips = { 3, 5 }, Dust = Color3.fromRGB(215, 210, 200), Mix = 0.4 },
	Plastic = { Puff(0.2, 0.9, 5, 0.65, 0.5), Chips(0.13, 17, 0.4, 45), Puffs = { 1, 2 }, Chips = { 4, 7 }, Dust = Color3.fromRGB(200, 200, 200), Mix = 0.35 },
	Water = { Puff(0.3, 1.2, 14, 0.4, 0.5), Puffs = { 4, 6 }, Dust = Color3.fromRGB(215, 230, 240), Mix = 1 },
}
for _, hit in HITS do
	hit.Template = Instance.new("Attachment")
	for i = #hit, 1, -1 do
		hit[i].Parent = hit.Template
		hit[i] = nil
	end
end
(HITS.Glass.Template :: any).Chips.ZOffset = 2
local MADE_OF = {
	Metal = { "Metal", "DiamondPlate", "CorrodedMetal", "Foil" },
	Stone = { "Concrete", "Pavement", "Brick", "Cobblestone", "Slate", "Granite", "Asphalt", "Rock", "Basalt", "Limestone", "Marble", "Pebble", "Sandstone", "CeramicTiles", "ClayRoofTiles", "RoofShingles", "Plaster", "Salt", "CrackedLava" },
	Wood = { "Wood", "WoodPlanks" },
	Glass = { "Glass", "Neon" },
	Dirt = { "Grass", "LeafyGrass", "Ground", "Mud", "Sand" },
	Snow = { "Snow", "Ice", "Glacier" },
	Soft = { "Fabric", "Carpet", "Leather", "Cardboard", "Rubber" },
	Water = { "Water" },
}
local KIND_OF = {}
for kind, materials in MADE_OF do
	for _, material in materials do KIND_OF[(Enum.Material :: any)[material]] = kind end
end
local function KindOf(material: Enum.Material, colour: Color3): string
	local kind = KIND_OF[material] or "Plastic"

	if kind == "Dirt" and math.min(colour.R, colour.G, colour.B) > 0.72 then return "Snow" end
	return kind
end




type Clip = { Id: number, From: number, To: number, Volume: number, Voices: { Sound }, Next: number }
type SoundSet = { Speed: number, Range: number, Clips: { Clip } }
local function SoundSet(loudness: number, speed: number, range: number, clips: { { number } }): SoundSet
	local set: SoundSet = { Speed = speed, Range = range, Clips = {} }
	for _, clip in clips do
		table.insert(set.Clips, { Id = clip[1], From = clip[2], To = clip[3], Volume = loudness / clip[4], Voices = {}, Next = 0 })
	end
	return set
end
local HIT_RANGE = 70
local HIT_SOUNDS = {
	Stone = SoundSet(38, 1.25, HIT_RANGE, { { 9125869504, 0.01, 0.5, 37 }, { 9125869495, 0.01, 0.5, 43 }, { 9125869107, 0.01, 0.5, 43 } }),
	Metal = SoundSet(45, 1.5, HIT_RANGE, { { 9116673944, 0.03, 0.6, 500 }, { 9116673678, 0.03, 0.6, 590 }, { 9116674334, 0.4, 1, 150 } }),
	Wood = SoundSet(32, 1.3, HIT_RANGE, { { 9126242612, 0.29, 0.79, 33 }, { 9126242477, 0.17, 0.67, 255 }, { 9126242263, 0.35, 0.85, 73 } }),
	Glass = SoundSet(38, 1.25, HIT_RANGE, { { 9114590645, 0.02, 0.7, 290 }, { 9114615010, 0.29, 0.99, 130 } }),
	Soft = SoundSet(24, 1.1, HIT_RANGE, { { 9114102673, 0.01, 0.4, 175 }, { 9114102811, 0.02, 0.4, 105 }, { 9118598240, 0.01, 0.4, 174 } }),
}
local HIT_SOUND_OF: { [string]: SoundSet } = {
	Stone = HIT_SOUNDS.Stone, Plastic = HIT_SOUNDS.Stone, Metal = HIT_SOUNDS.Metal, Wood = HIT_SOUNDS.Wood, Glass = HIT_SOUNDS.Glass,
	Dirt = HIT_SOUNDS.Soft, Snow = HIT_SOUNDS.Soft, Soft = HIT_SOUNDS.Soft,
}
local TINK = SoundSet(20, 1, 25, { { 9113631067, 0.02, 0.42, 24 } })


local VOICES = 3
local function Voice(set: SoundSet, clip: Clip): Sound
	clip.Next = clip.Next % VOICES + 1
	local sound = clip.Voices[clip.Next]
	if not sound then
		local at = Instance.new("Attachment")
		sound = Instance.new("Sound")
		sound.SoundId = "rbxassetid://" .. clip.Id
		sound.PlaybackRegionsEnabled = true
		sound.PlaybackRegion = NumberRange.new(clip.From, clip.To)
		sound.RollOffMode = Enum.RollOffMode.InverseTapered
		sound.RollOffMinDistance, sound.RollOffMaxDistance = 6, set.Range
		sound.Parent = at
		at.Parent = anchor
		clip.Voices[clip.Next] = sound
	end
	return sound
end
for _, set in { HIT_SOUNDS.Stone, HIT_SOUNDS.Metal, HIT_SOUNDS.Wood, HIT_SOUNDS.Glass, HIT_SOUNDS.Soft, TINK } do
	for _, clip in set.Clips do Voice(set, clip) end
end
local function PlayAt(set: SoundSet, position: Vector3, volume: number, speed: number)
	if (workspace.CurrentCamera.CFrame.Position - position).Magnitude > set.Range then return end
	local clip = set.Clips[math.random(#set.Clips)]
	local sound = Voice(set, clip);
	(sound.Parent :: Attachment).WorldPosition = position
	sound.Volume, sound.PlaybackSpeed = clip.Volume * volume, set.Speed * speed
	sound.TimePosition = clip.From
	sound:Play()
end
local function HitSound(kind: string, position: Vector3)
	local set = HIT_SOUND_OF[kind]
	if set then PlayAt(set, position, 1, 0.92 + math.random() * 0.16) end
end

local function BreaksAloud(part: BasePart, position: Vector3): boolean
	return part.Transparency >= 1 or Breakables.IsWindow(part) or Breakables.LampAt(part, position) ~= nil
end


local function Outward(tool: Tool, cf: CFrame): CFrame
	local muzzle, handle = tool:FindFirstChild("Muzzle"), tool:FindFirstChild("Handle")
	if muzzle and handle and muzzle.CFrame.LookVector:Dot(muzzle.Position - handle.Position) < 0 then return cf * CFrame.Angles(0, math.pi, 0) end
	return cf
end


local function Unseen(tool: Tool): boolean
	return tool.Parent == LocalPlayer.Character and GunCrosshair.DownSights() and not workspace.CurrentCamera:FindFirstChild("Viewmodel")
end


function GunFX.MuzzleCFrame(tool: Tool): CFrame?
	local holder = tool.Parent and Players:GetPlayerFromCharacter(tool.Parent)
	if holder == LocalPlayer then
		local viewmodel = workspace.CurrentCamera:FindFirstChild("Viewmodel")
		local muzzle = viewmodel and viewmodel:FindFirstChild("Muzzle")
		if muzzle then return Outward(tool, muzzle.CFrame) end
	end
	local muzzle = tool:FindFirstChild("Muzzle")
	return muzzle and Outward(tool, muzzle.CFrame) or nil
end












local KIND_LOOK = {
	Pistol = { Scale = 2.3, Day = 0.4, Night = 0.9, Glow = 2, Gap = 7.5, Ball = 7, Clear = 0.35, Fire = Color3.fromRGB(255, 165, 120), Light = 0.85, Heat = 0.8,
		Embers = { 2, 5, 0.5, 30, 28 }, Gas = { 8, 22, 20, 0.82, 0.3, 14, 1, Color3.fromRGB(196, 202, 212) } },
	Revolver = { Scale = 2.3, Day = 0.75, Night = 1, Glow = 3, Gap = 9, Ball = 11, Clear = 0.25, Fire = Color3.fromRGB(255, 175, 120), Light = 1.1, Heat = 0.8,
		Embers = { 2, 5, 0.5, 35, 28 }, Gas = { 12, 30, 28, 0.72, 0.4, 16, 2, Color3.fromRGB(205, 208, 214) } },

	SMG = { Scale = 1.7, Day = 0.6, Night = 0.9, Glow = 2, Gap = 6, Ball = 4, Clear = 0.55, Fire = Color3.fromRGB(255, 160, 135), Light = 0.8, Heat = 0.9,
		Gas = { 17, 32, 22, 0.72, 0.4, 20, 1, Color3.fromRGB(200, 200, 202) } },
	ShortRifle = { Scale = 1.7, Day = 0.6, Night = 1, Glow = 3, Gap = 9, Ball = 10, Clear = 0.35, Fire = Color3.fromRGB(255, 180, 125), Light = 1.15, Heat = 0.9,
		Gas = { 15, 34, 50, 0.62, 0.4, 14, 2, Color3.fromRGB(220, 221, 218) } },

	AK = { Scale = 1.7, Day = 0.5, Night = 0.9, Glow = 2, Gap = 8, Ball = 7, Clear = 0.5, Fire = Color3.fromRGB(255, 170, 130), Light = 1, Heat = 0.9,
		Gas = { 14, 34, 60, 0.6, 0.4, 12, 2, Color3.fromRGB(222, 224, 220) } },

	AR = { Scale = 1.7, Day = 0.35, Night = 1, Glow = 3, Gap = 13, Ball = 6, Grow = 1, Clear = 0.25, Fire = Color3.fromRGB(255, 215, 150), Light = 1, Heat = 1,
		Gas = { 20, 46, 60, 0.85, 0.25, 15, 1, Color3.fromRGB(205, 198, 188) } },

	MachineGun = { Scale = 1.6, Day = 0, Night = 0.86, Glow = 4, Tongue = 34, Clear = 0.3, Fire = Color3.fromRGB(255, 205, 145), Light = 1.25, Heat = 0.9,
		Embers = { 0, 3, 1, 65, 22 }, Gas = { 8, 28, 70, 0.74, 0.3, 6, 1, Color3.fromRGB(205, 196, 200) }, Haze = NumberRange.new(0.9, 1.4) },

	Minigun = { Scale = 2, Day = 0, Night = 0.5, Glow = 4, Tongue = 24, Clear = 0.3, Fire = Color3.fromRGB(255, 205, 145), Light = 1.2, Heat = 0.9,
		Embers = { 0, 1, 1, 65, 22 }, Gas = { 14, 36, 35, 0.62, 0.25, 32, 1, Color3.fromRGB(168, 150, 136) }, Haze = NumberRange.new(0.9, 1.4) },
	Shotgun = { Scale = 1.7, Day = 0.75, Night = 1, Glow = 2.5, Gap = 10, Ball = 11, Clear = 0.3, Fire = Color3.fromRGB(255, 175, 125), Light = 1.2, Heat = 1.3,
		Texture = BALL_TEXTURE, Gas = { 15, 38, 35, 0.66, 0.45, 16, 3, Color3.fromRGB(212, 218, 226) } },

	Double = { Scale = 1.7, Day = 1, Night = 1, Glow = 5, Gap = 15, Ball = 19, Clear = 0.12, Fire = Color3.fromRGB(255, 170, 100), Light = 1.7, Heat = 1.6,
		Texture = BALL_TEXTURE, Barrels = 0.09, Embers = { 7, 12, 1, 55, 24 }, Gas = { 20, 62, 60, 0.5, 0.6, 20, 5, Color3.fromRGB(214, 214, 216) } },
	LongRifle = { Scale = 1.7, Day = 0.65, Night = 0.95, Glow = 2, Gap = 11, Ball = 8, Clear = 0.55, Fire = Color3.fromRGB(255, 165, 145), Light = 1.05, Heat = 1.1,
		Gas = { 22, 34, 30, 0.76, 0.25, 18, 2, Color3.fromRGB(188, 186, 196) } },

	Fifty = { Scale = 1.7, Day = 0.33, Night = 1, Glow = 3, Gap = 0, Ball = 6, Grow = 2.5, Clear = 0.3, Fire = Color3.fromRGB(255, 185, 120), Light = 1.3, Heat = 1.1,
		Gas = { 14, 34, 45, 0.75, 0.4, 8, 2, Color3.fromRGB(206, 206, 218) } },
}
KIND_LOOK.Switch = table.clone(KIND_LOOK.Pistol)
KIND_LOOK.Switch.Embers = { 2, 5, 0.2, 30, 28 }
local KIND_OF_GUN = {
	["Double Barrel"] = "Double",
	["S&W 500"] = "Revolver", ["Desert Eagle"] = "Revolver", ["Scrap Pistol"] = "Revolver", ["Glock 19 Switch"] = "Switch",
	["AK-74U"] = "ShortRifle", ["Draco"] = "ShortRifle", ["AKMS"] = "AK", ["AR-15"] = "AR", ["M4A1"] = "AR",
	["M249"] = "MachineGun", ["M240"] = "MachineGun", ["MG42"] = "MachineGun", ["Minigun"] = "Minigun",
	["Remington 700"] = "LongRifle", ["M1 Garand"] = "LongRifle", ["Winchester 94"] = "LongRifle", ["BFG-50"] = "Fifty",
	["Ruger 10/22"] = "SMG",
}
local KIND_OF_CATEGORY = { Shotgun = "Shotgun", Automatic = "SMG", Rifle = "AR" }

local JET_CELL, BALL_CELL = 2.2, 1.8
local looks = {}
local function Nudge(name: string, salt: number): number
	local h = salt
	for i = 1, #name do h = (h * 31 + string.byte(name, i)) % 100003 end
	return (h % 1000) / 1000
end
local function LookFor(tool: Tool)
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	local look = looks[base]
	if look then return look end
	local kind = KIND_LOOK[KIND_OF_GUN[base] or KIND_OF_CATEGORY[tool:GetAttribute("Category")] or "Pistol"]

	local unit = kind.Scale / 28
	local fireSize, gasSize = unit * (0.88 + Nudge(base, 1) * 0.24), unit * (0.85 + Nudge(base, 11) * 0.3)
	local gas = kind.Gas
	local speed = gas[3] * gasSize * GAS_DRAG * math.log(2)
	local warm = Nudge(base, 7)
	look = {
		Day = kind.Day, Night = kind.Night, Grow = kind.Grow or 1.35, Clear = kind.Clear,
		Glow = kind.Glow * fireSize,
		Gap = (kind.Gap or 0) * unit * (0.9 + Nudge(base, 2) * 0.2),
		Size = (kind.Ball or kind.Tongue) * fireSize * (if kind.Tongue then JET_CELL else BALL_CELL),
		Tongue = kind.Tongue ~= nil,
		Texture = kind.Texture or BURST_TEXTURE,
		Fire = kind.Fire:Lerp(Color3.fromRGB(255, 130, 70), warm * 0.2),
		Embers = kind.Embers,
		Light = kind.Light * (0.85 + Nudge(base, 3) * 0.3),
		LightColour = Color3.fromRGB(255, 200 - warm * 30, 125 - warm * 40),
		GasSize = NumberSequence.new({ NumberSequenceKeypoint.new(0, gas[1] * gasSize), NumberSequenceKeypoint.new(0.3, (gas[1] + gas[2]) / 2 * gasSize), NumberSequenceKeypoint.new(1, gas[2] * gasSize) }),

		GasFade = NumberSequence.new({ NumberSequenceKeypoint.new(0, gas[4]), NumberSequenceKeypoint.new(0.35, (1 + gas[4]) / 2), NumberSequenceKeypoint.new(1, 1) }),
		GasSpeed = NumberRange.new(speed * 0.6, speed),
		GasLife = NumberRange.new(gas[5] * 0.7, gas[5] * 1.3),
		GasSpread = Vector2.one * gas[6],
		GasPuffs = gas[7],
		GasColour = ColorSequence.new(gas[8]),
		Haze = kind.Haze,
		Barrels = kind.Barrels,
		Heat = kind.Heat * (0.85 + Nudge(base, 17) * 0.3),
	}
	looks[base] = look
	return look
end


local function FlashSize(studs: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, studs * 0.75), NumberSequenceKeypoint.new(0.3, studs), NumberSequenceKeypoint.new(1, studs * 0.7) })
end
local function FlashFade(clear: number): NumberSequence
	return NumberSequence.new({ NumberSequenceKeypoint.new(0, clear), NumberSequenceKeypoint.new(0.6, clear), NumberSequenceKeypoint.new(1, 1) })
end
local FIRST_PERSON_FLASH = 0.6



local nearSmokeTemplate = Instance.new("Attachment")
Emitter({ Name = "Smoke", Texture = SMOKE_TEXTURE, LightInfluence = 1,
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.85), NumberSequenceKeypoint.new(0.35, 0.7), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(2), SpreadAngle = Vector2.new(10, 10),
	EmissionDirection = Enum.NormalId.Front, Rotation = NumberRange.new(0, 360) }).Parent = nearSmokeTemplate
local function NearSmoke(position: Vector3, colour: ColorSequence)
	local a = Take(nearSmokeTemplate, 0.5)
	local view = workspace.CurrentCamera.CFrame
	a.WorldCFrame = CFrame.lookAt(position, position + view.UpVector + view.RightVector)
	a.Smoke.Color = colour
	a.Smoke:Emit(Count(1))
end


local portTemplate = Instance.new("Attachment")
Emitter({ Name = "Smoke", Texture = SMOKE_TEXTURE, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(196, 202, 212)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 0.65) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.7), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.25, 0.4), Speed = NumberRange.new(1.5, 2.5), SpreadAngle = Vector2.new(15, 15), ZOffset = 0.3,
	EmissionDirection = Enum.NormalId.Top, Rotation = NumberRange.new(0, 360) }).Parent = portTemplate
local function PortSmoke(position: Vector3)
	local a = Take(portTemplate, 0.5)
	a.WorldPosition = position
	a.Smoke:Emit(Count(1))
end


local function Darkness(): number
	local clock = Lighting.ClockTime
	return 1 - math.clamp(math.min((clock - 5.6) / 1.4, (18.6 - clock) / 1.8), 0, 1)
end



local FLASH_LEAST, FLASH_MOST = 0.034, 0.09
local flashTime = FLASH_LEAST

local GLOW_FAR, GLOW_FAR_MOST = 0.01, 1.6
local NIGHT_FIRE = Color3.fromRGB(255, 232, 185)
local SUPPRESSED = { Spread = Vector2.new(7, 7), Colour = ColorSequence.new(Color3.fromRGB(205, 212, 224)) }


local function NewFlash(muzzle: Instance, look): Attachment
	local a, ahead = muzzleTemplate:Clone(), Instance.new("Attachment")
	a.Name, ahead.Name = "ShotFlash", "ShotFlame"
	local fire = (if look.Tongue then tongueFire else ballFire):Clone()
	if not look.Tongue then fire.Texture = look.Texture end
	fire.Parent = ahead
	a.Glow.Transparency = FlashFade(0)
	if look.Embers then
		a.Embers.Speed = NumberRange.new(look.Embers[4] * 0.5, look.Embers[4])
		a.Embers.SpreadAngle = Vector2.one * look.Embers[5]
	end
	a.Light.Range, a.Light.Color = 8 * look.Light, look.LightColour
	local smoke = a.Smoke
	smoke.Size, smoke.Transparency = look.GasSize, look.GasFade
	smoke.Speed, smoke.Lifetime = look.GasSpeed, look.GasLife
	for _, name in { "BrakeL", "BrakeR" } do
		local brake = muzzle:FindFirstChild(name)
		local gas = brake and brake:FindFirstChild("BrakeSmoke")
		if gas then
			gas.Color, gas.Lifetime, gas.LightInfluence, gas.ZOffset = look.GasColour, NumberRange.new(0.35, 0.7), 1, 0.4
			gas.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(0.3, 0.75), NumberSequenceKeypoint.new(1, 1) })
		end
	end
	a.Parent, ahead.Parent = muzzle, muzzle
	return a
end


local function Burn(fire: ParticleEmitter, look, size: number, dark: number, clear: number?)
	if look.Dark ~= dark then
		look.Dark, look.Colour = dark, ColorSequence.new(look.Fire:Lerp(NIGHT_FIRE, dark * 0.6))
	end
	fire.Size = FlashSize(size)
	if clear then fire.Transparency = FlashFade(clear) end
	fire.Color = look.Colour
	fire.LightEmission, fire.Brightness = 0.5 + 0.5 * dark, 1.5 + dark
	fire.Lifetime = NumberRange.new(flashTime)
	fire:Emit(1)
end

local MUZZLE_SMOKE_GAP = 0.12
local lastMuzzleSmoke = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()
local function MuzzleEffects(tool: Tool, cf: CFrame, suppressed: boolean, firstPerson: boolean, sure: boolean?)
	local look = LookFor(tool)
	if look.Barrels then
		look.Side = -(look.Side or 1)
		cf *= CFrame.new(look.Barrels * look.Side, 0, 0)
	end
	local viewmodel = firstPerson and workspace.CurrentCamera:FindFirstChild("Viewmodel")

	local muzzle = (viewmodel and viewmodel:FindFirstChild("Muzzle")) or tool:FindFirstChild("Muzzle") or anchor
	local a = muzzle:FindFirstChild("ShotFlash") or NewFlash(muzzle, look)


	local along = cf.LookVector
	a.WorldCFrame = cf
	if not suppressed then
		local dark = Darkness()
		local full = sure or math.random() < look.Day + (look.Night - look.Day) * dark
		if PlayerSettings.Get("Particles") > 0 then

			local near = if firstPerson then FIRST_PERSON_FLASH else 1
			local size, grow = (0.75 + math.random() * 0.45) * near, 1 + (look.Grow - 1) * dark
			if full then
				local ahead = muzzle.ShotFlame
				ahead.WorldCFrame = a.WorldCFrame * CFrame.new(0, 0, -look.Gap * (0.8 + math.random() * 0.4) * near)
				Burn(ahead.Fire, look, look.Size * size * grow, dark, look.Clear * (1 - dark) + math.random() * 0.2)
			end


			local eye, tongue = workspace.CurrentCamera.CFrame.Position - cf.Position, full and look.Tongue
			if not tongue or math.abs(along:Dot(eye.Unit)) > 0.7 then
				local glow = look.Glow * size * grow * (if tongue then 2.5 else 1)
				Burn(a.Glow, look, math.max(glow, math.min(eye.Magnitude * GLOW_FAR, GLOW_FAR_MOST)) * BALL_CELL, dark)
			end
		end
		local embers = look.Embers
		if full and embers and math.random() < embers[3] then a.Embers:Emit(Count(math.random(embers[1], embers[2]))) end

		if full and dark > 0 then
			local lamp = a.Light
			lamp.Brightness = 2 * look.Light * dark
			lamp.Enabled = true
			local lit = (a:GetAttribute("Lit") or 0) + 1
			a:SetAttribute("Lit", lit)
			task.delay(flashTime, function()
				if a:GetAttribute("Lit") == lit then lamp.Enabled = false end
			end)
		end
	end



	local now = os.clock()
	if not (firstPerson and GunCrosshair.DownSights()) and now - (lastMuzzleSmoke[tool] or 0) >= MUZZLE_SMOKE_GAP then
		local fast = now - (lastMuzzleSmoke[tool] or 0) < 0.3
		lastMuzzleSmoke[tool] = now
		if firstPerson then
			NearSmoke(cf.Position, if suppressed then SUPPRESSED.Colour else look.GasColour)
		else
			a.Smoke.SpreadAngle = if suppressed then SUPPRESSED.Spread else look.GasSpread
			a.Smoke.Color = if suppressed then SUPPRESSED.Colour else look.GasColour
			a.Smoke:Emit(Count(if fast or suppressed then 1 else look.GasPuffs))
			for _, name in { "BrakeL", "BrakeR" } do
				local brake = muzzle:FindFirstChild(name)
				if brake and brake:FindFirstChild("BrakeSmoke") then brake.BrakeSmoke:Emit(Count(3)) end
			end
		end
	end
end

local FAR_HIT = 180

local function HitWall(kind: string, position: Vector3, facing: Vector3, colour: Color3, share: number)
	local hit = HITS[kind]
	local a = Take(hit.Template, 1.6)
	a.WorldCFrame = CFrame.lookAt(position, position + facing) * CFrame.Angles(-math.pi / 2, 0, 0)
	local near = (workspace.CurrentCamera.CFrame.Position - position).Magnitude < FAR_HIT
	local function Throw(name: string, count: { number }?)
		if not count then return end
		a[name]:Emit(Count(math.random(count[1], count[2]) * share))
	end
	if hit.Puffs then
		a.Puff.Color = ColorSequence.new(colour:Lerp(hit.Dust, hit.Mix))
		Throw("Puff", hit.Puffs)
	end
	if hit.Chips and near then
		a.Chips.Color = ColorSequence.new(if kind == "Glass" then hit.Dust else colour:Lerp(hit.Dust, hit.Light or 0.2))
		Throw("Chips", hit.Chips)
	end
	Throw("Sparks", hit.Sparks)
end

local HOLE_LIFE = 12

local HOLE_SCALE = 0.006
local BULLETS = {
	["9mm"] = 9, [".45 ACP"] = 11.5, [".380 ACP"] = 9, [".50 AE"] = 12.7, [".500 Bushwhacker"] = 12.7, [".50 BMG"] = 13, ["5.7x28mm"] = 5.7,
	["4.6x30mm"] = 4.7, ["5.45x39mm"] = 5.6, ["7.62x39mm"] = 7.9, ["5.56x45mm"] = 5.7, ["7.62x51mm"] = 7.8, ["7.92x57mm"] = 8.2,
	[".22 LR"] = 5.7, [".30-30"] = 7.8, [".30-06"] = 7.8, ["12 gauge"] = 8.4,
}
local function HoleWidth(tool: Tool): number
	return (BULLETS[AmmoTypes.Calibre(tool) or ""] or 9) * HOLE_SCALE
end
local function NewHole(): BasePart
	local hole = Instance.new("Part")
	hole.Shape = Enum.PartType.Cylinder
	hole.Color = Color3.fromRGB(25, 22, 20)
	hole.Material = Enum.Material.SmoothPlastic
	hole.Anchored, hole.CanCollide, hole.CanQuery, hole.CanTouch, hole.CastShadow = true, false, false, false, false
	hole.Parent = folder
	return hole
end
task.spawn(function()
	while true do
		task.wait(1)
		while holes[1] and os.clock() - holes[1].At > HOLE_LIFE do table.remove(holes, 1).Part:Destroy() end
	end
end)


type Noise = { Made: boolean }
local function Impact(result: RaycastResult, hole: number, share: number?, noise: Noise?)
	local pos = result.Position
	local model = result.Instance:FindFirstAncestorOfClass("Model")
	if model and model:FindFirstChildOfClass("Humanoid") then
		local a = Take(impactTemplate, 1)
		a.WorldCFrame = CFrame.lookAt(pos, pos + result.Normal) * CFrame.Angles(-math.pi / 2, 0, 0)
		a.Blood:Emit(Count(9))
		a.Drops:Emit(Count(8))
		BodyHoles.Add(result.Instance, model, pos, result.Normal, hole, folder)
		return
	end
	local material = result.Material
	local colour = result.Instance.Color
	if result.Instance == Terrain and material ~= Enum.Material.Water and material ~= Enum.Material.Air then colour = Terrain:GetMaterialColor(material) end
	local kind = KindOf(material, colour)
	HitWall(kind, pos, result.Normal, colour, share or 1)
	if noise and not noise.Made and not (kind == "Glass" and BreaksAloud(result.Instance, pos)) then
		noise.Made = true
		HitSound(kind, pos)
	end
	if kind == "Water" or kind == "Snow" or kind == "Dirt" then return end
	if result.Instance:HasTag("SmashBox") then return end
	local CarHoles = require(script.Parent.Client.CarHoles)
	local car = CarHoles.Car(result.Instance)
	if car then return CarHoles.Add(car, pos, result.Normal, hole, folder) end

	local mark = if #holes >= MAX_HOLES or (holes[1] and os.clock() - holes[1].At > HOLE_LIFE) then table.remove(holes, 1).Part else NewHole()
	mark.Size = Vector3.new(0.02, hole, hole)
	mark.CFrame = CFrame.lookAt(pos + result.Normal * 0.01, pos + result.Normal * 2) * CFrame.Angles(0, math.pi / 2, 0)
	table.insert(holes, { Part = mark, At = os.clock() })
end



local paneParams = RaycastParams.new()
paneParams.CollisionGroup = "GlassProbe"
local function ShootPane(from: Vector3, to: Vector3, speed: number, share: number, heard: boolean)
	local result = workspace:Raycast(from, to - from, paneParams)
	if not result or (result.Material ~= Enum.Material.Glass and not result.Instance:GetAttribute("BulletsPass")) then return end
	local way = (to - from).Unit
	heard = heard and not BreaksAloud(result.Instance, result.Position)
	task.delay(result.Distance / speed, function()
		HitWall("Glass", result.Position, way, result.Instance.Color, share)
		HitWall("Glass", result.Position, -way, result.Instance.Color, share * 0.5)
		if heard then HitSound("Glass", result.Position) end
	end)
end




local SETTLE_GROUND = 0.35
local LIE_TIME = 5
local SINK_TIME = 1.5
local HURRY_SINK_TIME = 0.4
local settleParams = RaycastParams.new()
settleParams.FilterType = Enum.RaycastFilterType.Exclude
settleParams.CollisionGroup = "BulletCasings"


local function Lie(part: BasePart, down: RaycastResult)
	part.Anchored = true

	local axis = part.CFrame.RightVector
	if math.abs(axis.Y) > 0.45 then
		local flat = Vector3.new(axis.X, 0, axis.Z)
		flat = if flat.Magnitude > 0.05 then flat.Unit else Vector3.new(math.random() - 0.5, 0, math.random() - 0.5).Unit
		local up = down.Normal
		local look = flat:Cross(up).Unit
		local radius = math.min(part.Size.Y, part.Size.Z) / 2
		part.CFrame = CFrame.fromMatrix(down.Position + up * radius, flat, up, look)
			* CFrame.Angles(math.random() * math.pi * 2, 0, 0)
	end

	local lying = os.clock()
	while part.Parent and not part:GetAttribute("Hurry") and os.clock() - lying < LIE_TIME do task.wait(0.1) end
	if not part.Parent then return end
	local sink = if part:GetAttribute("Hurry") then HURRY_SINK_TIME else SINK_TIME
	TweenService:Create(part, TweenInfo.new(sink, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
		{ CFrame = part.CFrame - Vector3.new(0, part.Size.Magnitude, 0) }):Play()
	task.wait(sink)
end

local function Settle(part: BasePart)
	task.spawn(function()
		local started = os.clock()
		while part.Parent and os.clock() - started < 15 do
			task.wait(0.25)
			if not part.Parent then return end
			settleParams.FilterDescendantsInstances = { part.Parent }
			local down = workspace:Raycast(part.Position, Vector3.new(0, -(part.Size.Magnitude / 2 + SETTLE_GROUND), 0), settleParams)
			if part.AssemblyLinearVelocity.Magnitude < 3 and down then
				part.AssemblyLinearVelocity, part.AssemblyAngularVelocity = Vector3.zero, Vector3.zero
				Lie(part, down)
				break
			end
		end
		part:Destroy()
	end)
end
GunFX.Settle = Settle



type Flight = { Part: BasePart, Velocity: Vector3, Spin: Vector3, Age: number, Bounces: number, Landed: boolean }
local flights: { Flight } = {}
local FLIGHT_LIFE = 6
local FLIGHT_SOLID = 0.1
local landParams = RaycastParams.new()
landParams.FilterType = Enum.RaycastFilterType.Exclude
landParams.FilterDescendantsInstances = { folder }
landParams.CollisionGroup = "BulletCasings"
landParams.RespectCanCollide = true


local TINK_GAP = 0.14
local lastTink = 0
local function Tink(part: BasePart, hit: RaycastResult)
	local now = os.clock()
	if now - lastTink < TINK_GAP or (workspace.CurrentCamera.CFrame.Position - hit.Position).Magnitude > TINK.Range then return end
	lastTink = now
	local kind = KindOf(hit.Material, hit.Instance.Color)
	local soft = HIT_SOUND_OF[kind] == HIT_SOUNDS.Soft or kind == "Water"
	PlayAt(TINK, hit.Position, if soft then 0.5 else 1,
		(0.9 + math.random() * 0.25) * (if part:GetAttribute("Shell") then 0.65 else 1) * (if soft then 0.8 else 1))
end

local flying: RBXScriptConnection? = nil
local function StepFlights(dt: number)
	dt = math.min(dt, 0.1)
	local parts, frames = {}, {}
	for i = #flights, 1, -1 do
		local flight = flights[i]
		local part = flight.Part
		flight.Age += dt
		if not part.Parent or flight.Age > FLIGHT_LIFE then
			table.remove(flights, i)
			part:Destroy()
			continue
		end
		local from = part.Position
		local step = flight.Velocity * dt - Vector3.yAxis * workspace.Gravity * dt * dt / 2
		flight.Velocity -= Vector3.yAxis * workspace.Gravity * dt
		local turned = CFrame.fromEulerAnglesXYZ(flight.Spin.X * dt, flight.Spin.Y * dt, flight.Spin.Z * dt) * part.CFrame.Rotation
		local hit = flight.Age > FLIGHT_SOLID and workspace:Raycast(from, step, landParams)
		if not hit then
			table.insert(parts, part)
			table.insert(frames, turned + from + step)
			continue
		end
		local rest = hit.Position + hit.Normal * math.min(part.Size.Y, part.Size.Z) / 2
		part.CFrame = turned + rest
		if not flight.Landed then
			flight.Landed = true
			Tink(part, hit)
		end
		local into = flight.Velocity:Dot(hit.Normal)
		if hit.Normal.Y < 0.6 or (flight.Bounces < 1 and into < -25) then
			flight.Bounces += 1
			flight.Velocity = (flight.Velocity - hit.Normal * into) * 0.45 - hit.Normal * into * 0.22
			flight.Spin *= 0.5
		else
			table.remove(flights, i)
			task.spawn(function()
				Lie(part, hit)
				part:Destroy()
			end)
		end
	end
	if #parts > 0 then workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged) end
	if #flights == 0 and flying then
		flying:Disconnect()
		flying = nil
	end
end

local function Throw(part: BasePart, velocity: Vector3, spin: Vector3)
	table.insert(flights, { Part = part, Velocity = velocity, Spin = spin, Age = 0, Bounces = 0, Landed = false })
	if not flying then flying = RunService.Heartbeat:Connect(StepFlights) end
end



local function Litter(list: { BasePart }, part: BasePart)
	table.insert(list, part)
	for i = #list, 1, -1 do
		if not list[i].Parent then table.remove(list, i) end
	end
	for i = 1, #list - MAX_CASINGS do list[i]:SetAttribute("Hurry", true) end
	if #list > MAX_CASINGS * 4 then table.remove(list, 1):Destroy() end
end



local LIVE_ARC = Vector3.new(-13, -7, -3)
local BULLET_COPPER = Color3.fromRGB(168, 92, 58)
local function EjectCasing(tool: Tool, live: boolean?): Vector3?
	local casing, eject = tool:FindFirstChild("Casing"), tool:FindFirstChild("CasingEject")

	if not live and (tool:GetAttribute("Revolver") or (tool:GetAttribute("SaveId") or tool.Name) == "Double Barrel") then return nil end
	if not casing or not eject or not casing:IsA("BasePart") then return nil end
	local clone = MakeCasing(tool, casing)
	local scale = tool:GetAttribute("CaseScale")
	if scale then
		clone.Size *= scale
		for _, piece in clone:GetChildren() do
			if not piece:IsA("BasePart") then continue end
			piece.Size *= scale
			local weld = piece:FindFirstChildOfClass("Weld")
			if weld then weld.C0 = weld.C0.Rotation + weld.C0.Position * scale end
		end
	end
	if live and not clone:GetAttribute("Shell") then
		local length, width = clone.Size.X, math.max(clone.Size.Y, clone.Size.Z)
		local bullet = Instance.new("Part")
		bullet.Shape = Enum.PartType.Ball
		bullet.Size = Vector3.one * width * 0.9
		local mesh = Instance.new("SpecialMesh")
		mesh.MeshType = Enum.MeshType.Sphere
		mesh.Scale = Vector3.new(math.clamp(length / width * 0.9, 1.4, 3), 1, 1)
		mesh.Parent = bullet
		bullet.Color, bullet.Material = BULLET_COPPER, Enum.Material.Metal
		bullet.CanCollide, bullet.CanQuery, bullet.CanTouch, bullet.CastShadow, bullet.Massless = false, false, false, false, true
		local weld = Instance.new("Weld")
		weld.Part0, weld.Part1, weld.C0 = clone, bullet, CFrame.new(-length * 0.5, 0, 0)
		weld.Parent = bullet
		bullet.Parent = clone
	end
	local velocity: Vector3



	local handle = tool:FindFirstChild("Handle") :: BasePart?
	local muzzle = tool:FindFirstChild("Muzzle") :: BasePart?
	if handle and muzzle then
		local bore = handle.CFrame:PointToObjectSpace(muzzle.Position).X
		local markerZ = handle.CFrame:PointToObjectSpace(eject.Position).Z
		local z = tool:GetAttribute("PortZ") or if tool:GetAttribute("Hold") == "Rifle" then 0.3 else math.clamp(markerZ, 0, 0.45)

		local mouth = if clone:GetAttribute("Shell") then 1 else -1
		clone.CFrame = handle.CFrame * CFrame.fromMatrix(Vector3.new(bore + 0.04, -0.14, z), Vector3.zAxis * mouth, -Vector3.xAxis, -Vector3.yAxis * mouth)
		clone.Parent = folder

		local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
		local category = tool:GetAttribute("Category")
		local force = if base == "Minigun" then 2.6
			elseif category ~= "Pistol" and category ~= "Shotgun" and tool:GetAttribute("Hold") == "Rifle" then 1.9
			else 1.4


		local throw = Vector3.new(-math.random(2, 5), -math.random(11, 16), -math.random(2, 6)) * force
		if live then throw = LIVE_ARC * (0.9 + math.random() * 0.25) end
		velocity = handle.AssemblyLinearVelocity + handle.CFrame:VectorToWorldSpace(throw)
	else
		clone.CFrame = eject.CFrame
		clone.Parent = folder
		velocity = eject.CFrame:VectorToWorldSpace(Vector3.new(math.random(15, 30), math.random(0, 30), math.random(-20, -5)) * 0.5)
	end
	Litter(casings, clone)

	local spin = if live then 8 else 20
	local up = if handle then -handle.CFrame.XVector else Vector3.yAxis
	local port = clone.Position
	Throw(clone, velocity, up * -spin * (0.6 + math.random() * 0.6) + Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * spin * 0.5)
	return port
end


function GunFX.Staged(gun: any)
	MuzzleEffects(gun, GunFX.StagedMuzzle(gun), false, false, true)
	EjectCasing(gun)
end
function GunFX.StagedMuzzle(gun: any): CFrame
	local handle = gun.Handle.CFrame
	return CFrame.lookAlong(gun.Muzzle.Position, handle.ZVector, -handle.XVector)
end


local linkTemplates: { [string]: BasePart | false } = {}
local function DropLink(tool: Tool)
	if not tool:GetAttribute("BeltFed") then return end
	local handle, muzzle = tool:FindFirstChild("Handle"), tool:FindFirstChild("Muzzle", true)
	if not (handle and handle:IsA("BasePart") and muzzle and muzzle:IsA("BasePart")) then return end
	local template = linkTemplates[tool.Name]
	if template == nil then
		local on = tool:FindFirstChild("LinkBand", true)
		if on and on:IsA("BasePart") then
			local made = on:Clone()
			made:ClearAllChildren()
			made:SetAttribute("Belt", nil)
			made.Name, made.Size, made.Transparency = "BeltLink", on.Size, 0
			made.Color, made.Material, made.Reflectance = LINK_STEEL, Enum.Material.Metal, 0.1
			made.Anchored, made.CanCollide, made.CanQuery, made.CanTouch, made.CastShadow = true, false, false, false, false
			template = made
		else
			template = false
		end
		linkTemplates[tool.Name] = template
	end
	if not template then return end
	local link = template:Clone()
	local bore = handle.CFrame:PointToObjectSpace(muzzle.Position).X
	link.CFrame = handle.CFrame * CFrame.fromMatrix(Vector3.new(bore + 0.1, -0.14, 0.12), Vector3.zAxis, -Vector3.xAxis, -Vector3.yAxis)
	link.Parent = folder
	Litter(links, link)

	local throw = Vector3.new(math.random(-3, 3), -math.random(7, 14), -math.random(-2, 5))
	Throw(link, handle.AssemblyLinearVelocity + handle.CFrame:VectorToWorldSpace(throw),
		Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 36)
end



local TRACER_STYLE = {
	LT = { Colour = ColorSequence.new(Color3.fromRGB(220, 200, 170)), Width = 0.05, Brightness = 1.2,
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.5, 0.92), NumberSequenceKeypoint.new(1, 0.6) }) },
	INC = { Colour = ColorSequence.new(Color3.fromRGB(255, 120, 40), Color3.fromRGB(255, 40, 10)), Width = 0.14, Brightness = 6 },
	EXP = { Colour = ColorSequence.new(Color3.fromRGB(255, 245, 190), Color3.fromRGB(255, 190, 70)), Width = 0.11, Brightness = 5 },
}

local spareTracers: { [string]: { any } } = {}
local function NewTracer(suppressed: boolean, ammo: string?)
	local style = ammo and TRACER_STYLE[ammo]
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = Terrain, Terrain
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.FaceCamera = true
	beam.Segments = 1
	beam.LightEmission = 1
	beam.LightInfluence = 0
	beam.Brightness = 3
	beam.Color = ColorSequence.new(Color3.fromRGB(255, 225, 160))
	beam.Width0, beam.Width1 = 0.03, 0.07
	beam.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.4, if suppressed then 0.75 else 0.2), NumberSequenceKeypoint.new(1, if suppressed then 0.6 else 0) })
	if style then
		beam.Color = style.Colour
		beam.Brightness = style.Brightness
		beam.Width0, beam.Width1 = style.Width * 0.5, style.Width
		beam.Transparency = style.Transparency or NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(0.25, 0.1), NumberSequenceKeypoint.new(1, 0) })
	end
	beam.Parent = a0
	return { A0 = a0, A1 = a1, Beam = beam, Width = beam.Width1, Thin = ammo == "LT" }
end

local DIE_SINK = 9
local function Tracer(from: Vector3, to: Vector3, suppressed: boolean, speed: number, ammo: string?, fall: GunSpread.Fall?, dies: boolean?)
	local kind = (if suppressed then "Quiet" else "Loud") .. (if ammo and TRACER_STYLE[ammo] then ammo else "")
	local pile = spareTracers[kind]
	if not pile then
		pile = {}
		spareTracers[kind] = pile
	end
	local t = table.remove(pile) or NewTracer(suppressed, ammo)
	local length = (to - from).Magnitude
	t.Pile, t.From, t.Dir, t.Length, t.T, t.Fall = pile, from, (to - from).Unit, length, 0, fall
	t.Speed = math.min(speed, length / TRACER_MIN_TIME)
	t.Dies = dies
	t.A0.WorldPosition, t.A1.WorldPosition = from, from
	t.Beam.Enabled = true
	table.insert(tracers, t)
end


function GunFX.StagedShot(gun: any, from: Vector3, to: Vector3, near: boolean)
	MuzzleEffects(gun, CFrame.lookAt(from, to), false, near, true)
	Tracer(from, to, false, TRACER_SPEED)
end


local blastTemplate = Instance.new("Attachment")
Emitter({ Name = "Fire", Texture = FLASH_TEXTURE, LightEmission = 1, LightInfluence = 0,
	Color = ColorSequence.new(Color3.fromRGB(255, 225, 150), Color3.fromRGB(255, 90, 25)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1.2), NumberSequenceKeypoint.new(1, 2.6) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(0.12, 0.25), Speed = NumberRange.new(6, 14), SpreadAngle = Vector2.new(180, 180), Drag = 6,
	Rotation = NumberRange.new(0, 360) }).Parent = blastTemplate
Emitter({ Name = "Smoke", Texture = SMOKE_TEXTURE, LightInfluence = 1, Color = ColorSequence.new(Color3.fromRGB(75, 70, 64)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 1), NumberSequenceKeypoint.new(1, 4) }),
	Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.35), NumberSequenceKeypoint.new(1, 1) }),
	Lifetime = NumberRange.new(1.2, 2.2), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(180, 180), Drag = 2,
	Acceleration = Vector3.new(0, 2, 0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-25, 25) }).Parent = blastTemplate
Emitter({ Name = "Sparks", Texture = SPARK_TEXTURE, LightEmission = 1, LightInfluence = 0, Color = ColorSequence.new(Color3.fromRGB(255, 200, 120)),
	Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0) }),
	Lifetime = NumberRange.new(0.3, 0.6), Speed = NumberRange.new(18, 34), SpreadAngle = Vector2.new(180, 180),
	Acceleration = Vector3.new(0, -60, 0), Drag = 2 }).Parent = blastTemplate

local function Burst(position: Vector3)
	Blast.Play(position, "Round", { Replay = true })
end


local flareTemplate = blastTemplate:Clone()
flareTemplate.Fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0.1) })
flareTemplate.Sparks.Color = ColorSequence.new(Color3.fromRGB(255, 140, 50))
local function Flare(position: Vector3)
	local a = Take(flareTemplate, 1.5)
	a.WorldPosition = position
	a.Fire:Emit(Count(5))
	a.Sparks:Emit(Count(10))
end



local function DragonBreath(muzzleCFrame: CFrame, direction: Vector3)
	local a = Instance.new("Attachment")
	a.WorldCFrame = CFrame.lookAt(muzzleCFrame.Position, muzzleCFrame.Position + direction)
	a.Parent = anchor
	local flame = Instance.new("ParticleEmitter")
	flame.Texture = "rbxasset://textures/particles/fire_main.dds"
	flame.EmissionDirection = Enum.NormalId.Front
	flame.Enabled = false
	flame.LightEmission = 1
	flame.LightInfluence = 0
	flame.Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 230, 150)),
		ColorSequenceKeypoint.new(0.4, Color3.fromRGB(255, 130, 40)), ColorSequenceKeypoint.new(1, Color3.fromRGB(150, 30, 10)) })
	flame.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.4), NumberSequenceKeypoint.new(0.5, 1.6), NumberSequenceKeypoint.new(1, 2.4) })
	flame.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(0.7, 0.4), NumberSequenceKeypoint.new(1, 1) })
	flame.Speed = NumberRange.new(60, 130)
	flame.Drag = 2.5
	flame.Lifetime = NumberRange.new(0.35, 0.7)
	flame.SpreadAngle = Vector2.new(7, 7)
	flame.Rotation = NumberRange.new(0, 360)
	flame.RotSpeed = NumberRange.new(-180, 180)
	flame.Parent = a
	flame:Emit(Count(36))
	local light = Instance.new("PointLight")
	light.Color = Color3.fromRGB(255, 140, 50)
	light.Range = 14
	light.Brightness = 4
	light.Parent = a
	task.delay(0.12, function() light.Enabled = false end)
	Debris:AddItem(a, 1)
end


local function FlareLanding(position: Vector3)
	local a = blastTemplate:Clone()
	a.WorldPosition = position
	a.Parent = anchor
	a.Fire.Color = ColorSequence.new(Color3.fromRGB(255, 190, 180), Color3.fromRGB(255, 25, 15))
	a.Fire.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.8), NumberSequenceKeypoint.new(1, 0.2) })
	a.Fire:Emit(10)
	a.Sparks.Color = ColorSequence.new(Color3.fromRGB(255, 80, 60))
	a.Sparks.Rate = 25
	a.Sparks.Speed = NumberRange.new(4, 10)
	a.Sparks.Enabled = true
	a.Smoke.Color = ColorSequence.new(Color3.fromRGB(200, 120, 120))
	a.Smoke.Rate = 6
	a.Smoke.Enabled = true
	local light = Instance.new("PointLight")
	light.Color, light.Brightness, light.Range, light.Shadows = Color3.fromRGB(255, 40, 30), 3, 18, false
	light.Parent = a
	task.delay(3, function()
		a.Sparks.Enabled, a.Smoke.Enabled = false, false
		local fade = TweenService:Create(light, TweenInfo.new(0.8), { Brightness = 0 })
		fade:Play()
	end)
	Debris:AddItem(a, 5)
end


local RICOCHET_SOUNDS = { 7842385403, 7842386350, 7842387185, 7842388739, 7842389592, 7842390617, 7842391419 }
local glanceTemplate = Instance.new("Attachment")
local glanceSparks = blastTemplate.Sparks:Clone()
glanceSparks.Speed = NumberRange.new(10, 22)
glanceSparks.Parent = glanceTemplate
local function Glance(position: Vector3)
	local a = Take(glanceTemplate, 2.5)
	a.WorldPosition = position
	a.Sparks:Emit(Count(8))


	if math.random() > 0.3 then return end
	local sound = Instance.new("Sound")
	sound.SoundId = "rbxassetid://" .. RICOCHET_SOUNDS[math.random(#RICOCHET_SOUNDS)]
	sound.Volume = 0.55
	sound.PlaybackSpeed = 0.9 + math.random() * 0.25
	sound.RollOffMinDistance = 6
	sound.RollOffMaxDistance = 150
	sound.Parent = a
	sound:Play()
	Debris:AddItem(sound, 2)
end


local function Along(t, flown: number): Vector3
	local straight = t.From + t.Dir * flown
	if t.Dies then straight -= Vector3.yAxis * DIE_SINK * (flown / t.Length) ^ 2 end
	if not t.Fall then return straight end
	return straight + Vector3.yAxis * (GunSpread.Drop(t.Fall, t.Length) * flown / t.Length - GunSpread.Drop(t.Fall, flown))
end

RunService.RenderStepped:Connect(function(dt)
	flashTime = math.clamp(dt * 1.5, FLASH_LEAST, FLASH_MOST)
	local now = os.clock()
	local cameraPosition = workspace.CurrentCamera.CFrame.Position
	local viewmodel = next(barrels) and workspace.CurrentCamera:FindFirstChild("Viewmodel")
	local wispRange = if PlayerSettings.Get("Particles") > 0 then WISP_RANGE else 0
	for tool, barrel in barrels do
		barrel.Heat *= math.exp(-dt / COOL_TIME)
		if now - barrel.LastShot > SMOKE_HOLD then
			barrel.Smoke = math.max(0, barrel.Smoke - dt / (SMOKE_TIME + SMOKE_TIME_SIZE * barrel.Size))
		end
		barrel.Near = viewmodel ~= nil and tool.Parent == LocalPlayer.Character
		local muzzleCFrame = tool:IsDescendantOf(workspace) and GunFX.MuzzleCFrame(tool)
		local muzzle = if muzzleCFrame then muzzleCFrame.Position else barrel.Muzzle
		local smoking = muzzleCFrame and not Unseen(tool) and barrel.Smoke > COLD and now - barrel.LastShot > SMOKE_GAP
			and (cameraPosition - muzzle).Magnitude < wispRange
		barrel.Loose = math.clamp(barrel.Loose + (if smoking then -dt / 0.3 else dt / 0.7), 0, 1)
		if barrel.Loose >= 1 then
			barrel.Grow = 0
			table.clear(barrel.Path)
		end
		local shown = barrel.Loose < 1 and muzzle ~= nil
		if shown then
			barrel.Muzzle = muzzle
			barrel.Grow = math.min(1, barrel.Grow + dt * WISP_RISE / WISP_HEIGHT)
			local path = barrel.Path
			local tipOut = now - WispHeight(barrel) / WISP_RISE
			if #path > 0 and (MuzzleAt(path, tipOut) - muzzle).Magnitude > WISP_REACH then LeaveWisp(barrel, now) end
			table.insert(path, { T = now, At = muzzle })
			while #path > 2 and path[2].T < tipOut do table.remove(path, 1) end
		end
		if barrel.Left then DriftWisp(barrel, now) end
		if shown then
			BendStrand(barrel, muzzle, now)
		else
			HideStrand(barrel.Strand)
		end
		if barrel.Smoke <= 0 and not shown and not barrel.Left then
			barrels[tool] = nil
			for _, strand in { barrel.Strand, barrel.Spare } do strand.Start:Destroy(); strand.Tip:Destroy() end
		end
	end
	local eye = workspace.CurrentCamera.CFrame.Position
	for i = #tracers, 1, -1 do
		local t = tracers[i]
		t.T += dt * t.Speed
		local head = math.min(t.T, t.Length)


		local tail = math.max(0, t.T - math.max(TRACER_LENGTH, t.Speed * dt * 1.6))
		if tail >= t.Length then
			t.Beam.Enabled = false
			table.remove(tracers, i)
			table.insert(t.Pile, t)
		else
			t.A0.WorldPosition = Along(t, tail)
			t.A1.WorldPosition = Along(t, head)
			if t.Dies then
				local left = 1 - (head / t.Length) ^ 2
				t.Beam.Width0, t.Beam.Width1 = t.Width * 0.5 * left, math.max(t.Width, (t.A1.WorldPosition - eye).Magnitude * TRACER_WIDTH) * left
			elseif not t.Thin then

				local from, to = t.A0.WorldPosition, t.A1.WorldPosition
				local line = to - from
				local nearest = from + line * math.clamp((eye - from):Dot(line) / math.max(line:Dot(line), 0.01), 0, 1)
				local width = math.min(t.Width, (nearest - eye).Magnitude * TRACER_NEAR)
				t.Beam.Width0 = math.max(width * 0.5, (from - eye).Magnitude * TRACER_WIDTH * 0.6)
				t.Beam.Width1 = math.max(width, (to - eye).Magnitude * TRACER_WIDTH)
			end
		end
	end
end)



function GunFX.BulletPasses(part: Instance): boolean
	if part:FindFirstAncestorOfClass("Accessory") then return true end
	if not part:IsA("BasePart") then return false end
	if part.Material == Enum.Material.Glass or part.Material == Enum.Material.ForceField or part:GetAttribute("BulletsPass") then return true end
	if GunSpread.IsFence(part) then return true end
	local parent = part.Parent
	return not part.CanCollide and part.Transparency >= 1 and not (parent and parent:FindFirstChildOfClass("Humanoid"))
end

local DRAGON_SPEED = 260
local BURNT_OUT = 10

local function Distant(from: Vector3, hits: { Vector3 }, bounces: { { Vector3 } }, ammo: string?, suppressed: boolean, dragon: boolean)
	local speed = if dragon then DRAGON_SPEED else TRACER_SPEED
	for index, to in hits do
		local distance = (to - from).Magnitude
		if distance <= 1 then continue end
		local dies = dragon and distance > AmmoTypes.DRAGON_RANGE - BURNT_OUT
		Tracer(from, to, suppressed, speed, ammo, nil, dies)
		if ammo == "EXP" and index == 1 then task.delay(distance / speed, Burst, to)
		elseif ammo == "INC" and index <= 2 and not dies then task.delay(distance / speed, Flare, to) end
		NearMiss(from, to, speed)
	end
	for _, leg in bounces do
		local start, finish = leg[1], leg[2]
		if typeof(start) ~= "Vector3" or typeof(finish) ~= "Vector3" or (finish - start).Magnitude < 1 then continue end
		task.delay((start - from).Magnitude / speed, function()
			Glance(start)
			Tracer(start, finish, suppressed, speed, ammo)
		end)
	end
end


function GunFX.Seen(tool: Tool?, hits: any, bounces: any, from: any, ammo: any, suppressed: boolean)
	if type(hits) ~= "table" then return end
	bounces = if type(bounces) == "table" then bounces else {}
	if tool then require(script.Parent.Client.IdleActs).Raise(tool) end
	local muzzle = tool and tool:IsDescendantOf(workspace) and GunFX.MuzzleCFrame(tool)
	if typeof(from) == "Vector3" and (not muzzle or (muzzle.Position - from).Magnitude > STRAY_MUZZLE
		or (workspace.CurrentCamera.CFrame.Position - muzzle.Position).Magnitude > EFFECT_RANGE) then
		Distant(from, hits, bounces, ammo, suppressed, tool ~= nil and AmmoTypes.IsDragon(ammo or "", AmmoTypes.Of(tool)))
	elseif muzzle then
		GunFX.Shot(tool :: Tool, hits, bounces)
	end
end

local HIT_SOUND_GAP = 0.06
local lastHitSound = require(game:GetService("ReplicatedStorage"):WaitForChild("Client"):WaitForChild("Kept")).New()

function GunFX.Shot(tool: Tool, hitPositions: { Vector3 }, bounces: { { Vector3 } }?, fall: GunSpread.Fall?)
	require(script.Parent.Client.IdleActs).Raise(tool)
	local muzzleCFrame = GunFX.MuzzleCFrame(tool)
	if not muzzleCFrame then return end
	local camera = workspace.CurrentCamera
	if (camera.CFrame.Position - muzzleCFrame.Position).Magnitude > EFFECT_RANGE then return end
	local from = muzzleCFrame.Position
	local suppressed = GunMods.IsSuppressed(tool)
	local first = hitPositions[1]
	local firstPerson = camera:FindFirstChild("Viewmodel") ~= nil and tool.Parent == LocalPlayer.Character
	local unseen = Unseen(tool)
	if not unseen then MuzzleEffects(tool, muzzleCFrame, suppressed, firstPerson) end
	if AmmoTypes.IsDragon(tool:GetAttribute("LoadedAmmo") or "", AmmoTypes.Of(tool)) then
		DragonBreath(muzzleCFrame, if first then (first - from).Unit else muzzleCFrame.LookVector)
	end
	local look = LookFor(tool)
	local failing = AmmoTypes.StandardOnly(tool) and (tool:GetAttribute("BarrelHealth") or 1) < 0.35
	HeatBarrel(tool, suppressed, look.Heat * (if failing then 2 else 1))
	if not unseen then
		HangCloud(tool, muzzleCFrame, suppressed, firstPerson)
		DumpCloud(tool, muzzleCFrame, if failing then CLOUD_HEAT else barrels[tool].Heat, suppressed, firstPerson, look.Haze)
	end
	local near = (camera.CFrame.Position - from).Magnitude < CASING_RANGE
	local GunTiming = require(script.Parent.GunTiming)
	local worked = GunTiming.Cycle(tool)
	if near and worked then
		task.delay(GunTiming.LEVER_DELAY + GunTiming.Marks[worked].Back * GunTiming.RACK, function()
			if tool:IsDescendantOf(workspace) then EjectCasing(tool) end
		end)
	end
	local port = if near and not worked then EjectCasing(tool) else nil
	if port then DropLink(tool) end
	if port and not firstPerson and tool:GetAttribute("Category") == "Pistol" then PortSmoke(port) end

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { tool.Parent, folder, camera }
	params.CollisionGroup = "Bullet"
	local speed = SpeedFor(tool)


	local function Surface(start: Vector3, finish: Vector3): RaycastResult?
		if (camera.CFrame.Position - finish).Magnitude > MARK_RANGE then return nil end
		local along = finish - start
		local back = math.min(along.Magnitude, 1.5)
		for _ = 1, 8 do
			local result = workspace:Raycast(finish - along.Unit * back, along.Unit * (back + 0.5), params)
			if not result or not GunFX.BulletPasses(result.Instance) then return result end
			params:AddToFilter(result.Instance)
		end
		return nil
	end

	local ammo = tool:GetAttribute("LoadedAmmo")
	local dragon = AmmoTypes.IsDragon(ammo or "", AmmoTypes.Of(tool))
	if dragon then speed = DRAGON_SPEED end


	local hole = HoleWidth(tool)
	local share = 1 / math.sqrt(math.max(1, #hitPositions))
	local now = os.clock()
	local heard = now - (lastHitSound[tool] or 0) >= HIT_SOUND_GAP
	if heard then lastHitSound[tool] = now end
	local noise: Noise = { Made = not heard }
	for index, to in hitPositions do
		local distance = (to - from).Magnitude
		local dies = dragon and distance > AmmoTypes.DRAGON_RANGE - BURNT_OUT
		if distance > 1 then
			if index <= 3 then ShootPane(from, to, speed, share, heard and index == 1) end
			if firstPerson then
				if distance > 5 then Tracer(from + (to - from).Unit * 3, to, suppressed, speed, ammo, fall, dies) end
			else
				Tracer(from, to, suppressed, speed, ammo, fall, dies)
			end
			if ammo == "EXP" and index == 1 then task.delay(distance / speed, Burst, to)
			elseif ammo == "INC" and index <= 2 and not dies then task.delay(distance / speed, Flare, to) end
			if not LocalPlayer.Character or not tool:IsDescendantOf(LocalPlayer.Character) then
				NearMiss(from, to, speed)
			end
			local result = Surface(from, to)
			if result then
				task.delay(distance / speed, Impact, result, hole, share, noise)
			end
		end
	end

	for _, leg in bounces or {} do
		local start, finish = leg[1], leg[2]
		if typeof(start) ~= "Vector3" or typeof(finish) ~= "Vector3" then continue end
		local delay = (start - from).Magnitude / speed
		task.delay(delay, function()
			Glance(start)
			local length = (finish - start).Magnitude
			if length < 1 then return end
			Tracer(start, finish, suppressed, speed, ammo)
			local result = Surface(start, finish)
			if result then task.delay(length / speed, Impact, result, hole) end
		end)
	end
end



function GunFX.Struck(at: Vector3, facing: Vector3, material: Enum.Material, colour: Color3, strength: number)
	local kind = KindOf(material, colour)
	if kind == "Glass" then kind = "Plastic" end
	HitWall(kind, at, facing, colour, 0.4 + 0.3 * strength)
	local set = HIT_SOUND_OF[kind]
	if set then PlayAt(set, at, 0.7 + 0.5 * strength, 0.72 - 0.12 * strength + math.random() * 0.08) end
end

GunFX.EjectCasing = EjectCasing



function GunFX.ThrowShell(tool: Tool, like: BasePart)
	local casing, handle = tool:FindFirstChild("Casing"), tool:FindFirstChild("Handle")
	if not (casing and casing:IsA("BasePart") and handle and handle:IsA("BasePart")) then return end
	local shell = MakeCasing(tool, casing)
	local along, across = like.Size.Z / shell.Size.X, like.Size.X / shell.Size.Y
	for _, piece in { shell, table.unpack(shell:GetChildren()) } do
		if not piece:IsA("BasePart") then continue end
		piece.Size *= Vector3.new(along, across, across)
		local weld = piece:FindFirstChildOfClass("Weld")
		if weld then weld.C0 = weld.C0.Rotation + weld.C0.Position * along end
	end
	shell.CFrame = like.CFrame * CFrame.fromMatrix(-Vector3.zAxis * like.Size.Z, Vector3.zAxis, Vector3.xAxis)
	shell.Parent = folder
	Litter(casings, shell)
	local throw = Vector3.new(-8 - 3 * math.random(), 8 + 3 * math.random(), -4 - 2 * math.random())
	Throw(shell, handle.AssemblyLinearVelocity + like.CFrame:VectorToWorldSpace(throw), like.CFrame.XVector * (10 + 8 * math.random()))
end
GunFX.FlareBurst = FlareLanding

return GunFX
