--!strict






local ContentProvider = game:GetService("ContentProvider")
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Client = ReplicatedStorage:WaitForChild("Client")
local BlastSums = require(Client:WaitForChild("BlastSums"))
local CameraFeel = require(Client:WaitForChild("CameraFeel"))
local CarSense = require(Client:WaitForChild("CarSense"))
local Effects = require(Client:WaitForChild("Effects"))
local PlayerSettings = require(ReplicatedStorage:WaitForChild("PlayerSettings"))
local ScreenGrade = require(Client:WaitForChild("ScreenGrade"))

local Blast = {}
Blast.ByHand = false

export type Options = {
	Follow: BasePart?,
	Burns: number?,
	Age: number?,
	Ignore: { Instance }?,
	Clean: boolean?,
	Replay: boolean?,
}
export type Handle = { Stop: () -> () }


local TEXTURES = {
	Boil = "rbxassetid://13651663811",
	Ball = "rbxassetid://11538572081",
	Tower = "rbxassetid://17832514667",
	Puffs = "rbxassetid://13346862770",
	Flame = "rbxassetid://17703378809",
	Kick = "rbxassetid://109818644089513",
	Scorch = "rbxassetid://99225264373970",
	Chips = "rbxassetid://80011574212750",
	Glow = "rbxasset://textures/particles/explosion01_implosion_main.dds",
	Ring = "rbxasset://textures/particles/explosion01_shockwave_main.dds",
	Spark = "rbxasset://textures/particles/sparkles_main.dds",
}
Blast.Textures = TEXTURES

local SOUNDS = {
	Crack = { 9114086657, 2 },
	Boom = { 101767123218902, 2.6 },
	Deep = { 139900006476219, 2.2 },
	Roll = { 111942421000268, 2.2 },
	Rumble = { 3581565495, 1.5 },
	Bits = { 15912194324, 1.7 },
	Metal = { 9116546594, 0.9 },
	Fuel = { 109989099924192, 1.9 },
	Catch = { 9117987817, 1.3 },
	Burn = { 9112906396, 0.8 },
	Ring = { 9113756070, 0.45 },
}
local C = Color3.fromRGB
local SOOT = C(17, 16, 15)
local FIRES = 3
local FLIERS = { 60, 26 }
local AT_ONCE = { 16, 8 }
local BLIP = 0.35

local function Emitter(name: string, props: { [string]: any }): ParticleEmitter
	local emitter = Instance.new("ParticleEmitter")
	emitter.Name, emitter.Enabled = name, false
	for key, value in props do (emitter :: any)[key] = value end
	return emitter
end

local function Points(list: { number }): NumberSequence
	local points = {}
	for i = 1, #list, 2 do table.insert(points, NumberSequenceKeypoint.new(list[i], list[i + 1])) end
	return NumberSequence.new(points)
end
local function Colours(list: { any }): ColorSequence
	local points = {}
	for i = 1, #list, 2 do table.insert(points, ColorSequenceKeypoint.new(list[i], list[i + 1])) end
	return ColorSequence.new(points)
end
local ALL_ROUND, SPIN = Vector2.new(180, 180), NumberRange.new(0, 360)
local Layout, Mode = Enum.ParticleFlipbookLayout, Enum.ParticleFlipbookMode


local function Puffs(name: string, props: { [string]: any }): ParticleEmitter
	local emitter = Emitter(name, { Texture = TEXTURES.Puffs, FlipbookLayout = Layout.Grid4x4, FlipbookMode = Mode.Random,
		FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0), Rotation = SPIN, RotSpeed = NumberRange.new(-22, 22), LightInfluence = 1 })
	for key, value in props do (emitter :: any)[key] = value end
	return emitter
end
Blast.Puffs = Puffs


function Blast.Flames(name: string, size: number): ParticleEmitter
	return Emitter(name, { Texture = TEXTURES.Flame, FlipbookLayout = Layout.Grid4x4, FlipbookMode = Mode.Loop, FlipbookStartRandom = true,
		FlipbookFramerate = NumberRange.new(14, 22), FlipbookBlendFrames = true,
		Color = Colours({ 0, C(255, 214, 140), 0.3, C(255, 150, 58), 0.75, C(226, 72, 20), 1, C(120, 28, 10) }),
		LightEmission = 0.85, LightInfluence = 0, Brightness = 2.2,
		Size = Points({ 0, size * 0.45, 0.35, size, 1, size * 0.55 }), Transparency = Points({ 0, 1, 0.12, 0.25, 0.6, 0.4, 1, 1 }),
		Lifetime = NumberRange.new(0.5, 1), Speed = NumberRange.new(size * 0.35, size * 0.8), SpreadAngle = Vector2.new(14, 14),
		Acceleration = Vector3.new(0, size * 0.7, 0), Rotation = NumberRange.new(-14, 14), RotSpeed = NumberRange.new(-20, 20), ZOffset = size * 0.35 })
end

function Blast.Embers(name: string, size: number): ParticleEmitter
	return Emitter(name, { Texture = TEXTURES.Spark, LightEmission = 1, LightInfluence = 0, Brightness = 3,
		Color = Colours({ 0, C(255, 214, 140), 0.5, C(255, 120, 40), 1, C(150, 30, 8) }), Size = Points({ 0, 0.16, 0.7, 0.12, 1, 0 }),
		Lifetime = NumberRange.new(1.2, 3), Speed = NumberRange.new(size * 0.5, size * 1.6), SpreadAngle = Vector2.new(38, 38), Drag = 0.6,
		Acceleration = Vector3.new(BlastSums.Wind.X, size * 0.4, BlastSums.Wind.Z) })
end



function Blast.Warm(parent: Attachment)
	for name, across in { Ball = 5, Boil = 8 } do
		local warm = Emitter("Warm", { Texture = (TEXTURES :: any)[name], FlipbookLayout = Layout.Custom, FlipbookSizeX = across, FlipbookSizeY = across, FlipbookMode = Mode.OneShot,
			LightInfluence = 0, Size = NumberSequence.new(24), Transparency = NumberSequence.new(0.99), Lifetime = NumberRange.new(2), Speed = NumberRange.new(0), LockedToPart = true, Rate = 1 })
		warm.Enabled, warm.Parent = true, parent
	end
end



local holder: Part
local function Hold(): Part
	if not holder or not holder.Parent then
		holder = Instance.new("Part")
		holder.Name = "Blasts"
		holder.Anchored, holder.CanCollide, holder.CanQuery, holder.CanTouch, holder.AudioCanCollide = true, false, false, false, false
		holder.Transparency, holder.Size = 1, Vector3.one * 0.1
		holder.CFrame = CFrame.identity
		holder.Parent = workspace
	end
	return holder
end
local function Point(name: string): Attachment
	local at = Instance.new("Attachment")
	at.Name, at.Parent = name, Hold()
	return at
end

type Bang = { Middle: Attachment, Ground: Attachment, Flat: Attachment, Above: Attachment, Light: PointLight, E: { [string]: ParticleEmitter }, S: { [string]: Sound }, Scorch: Decal?, Mark: Part?, Busy: boolean, Made: any }
type Fire = { Flames: { Attachment }, F: { ParticleEmitter }, Up: Attachment, Column: ParticleEmitter, Lit: ParticleEmitter, Embers: ParticleEmitter,
	Pools: { Part }, P: { ParticleEmitter }, Light: PointLight, Lamp: Attachment, Burn: Sound, Busy: boolean }

local function MakeSound(name: string, parent: Instance, size: any): Sound
	local sound = Instance.new("Sound")
	sound.Name, sound.SoundId = name, "rbxassetid://" .. SOUNDS[name][1]
	sound.RollOffMode = Enum.RollOffMode.InverseTapered
	sound.RollOffMinDistance, sound.RollOffMaxDistance = size.Ball * 4, size.Heard
	sound.Parent = parent
	return sound
end

local function MakeBang(size: any): Bang
	local r, time = size.Ball, size.Time
	local middle, ground, flat, above = Point("Bang"), Point("Ground"), Point("Ring"), Point("Light")
	local e: { [string]: ParticleEmitter } = {}
	local function Life(from: number, to: number): NumberRange return NumberRange.new(from * time, to * time) end

	e.Flash = Emitter("Flash", { Texture = TEXTURES.Glow, LightEmission = 1, LightInfluence = 0, Brightness = 6, Color = ColorSequence.new(C(255, 246, 226)),
		Size = Points({ 0, r * 2, 0.35, r * 4.6, 1, r * 2.4 }), Transparency = Points({ 0, 0, 0.35, 0.15, 1, 1 }), Lifetime = NumberRange.new(0.14), Speed = NumberRange.new(0), ZOffset = r * 0.7 })

	e.Glow = Emitter("Glow", { Texture = TEXTURES.Glow, LightEmission = 1, LightInfluence = 0, Brightness = 1.4, Color = Colours({ 0, C(255, 170, 84), 1, C(220, 60, 16) }),
		Size = Points({ 0, r * 3, 1, r * 5 }), Transparency = Points({ 0, 0.62, 0.4, 0.76, 1, 1 }), Lifetime = Life(0.7, 0.8), Speed = NumberRange.new(0),
		Acceleration = Vector3.new(0, r * 0.8, 0) })
	e.Ball = Emitter("Ball", { Texture = TEXTURES.Ball, FlipbookLayout = Layout.Custom, FlipbookSizeX = 5, FlipbookSizeY = 5, FlipbookMode = Mode.OneShot,
		FlipbookBlendFrames = true, LightInfluence = 0, LightEmission = 0, Brightness = 2.4, Color = Colours({ 0, C(255, 255, 255), 0.22, C(255, 236, 214), 0.42, C(120, 100, 88), 0.7, C(38, 34, 32), 1, C(24, 23, 22) }), Rotation = SPIN, RotSpeed = NumberRange.new(-26, 26),
		Size = Points({ 0, r * 1.1, 0.05, r * 2.5, 0.3, r * 3.1, 1, r * 3.9 }), Transparency = Points({ 0, 0, 0.7, 0.1, 1, 1 }),
		Lifetime = Life(1.2, 2), Speed = NumberRange.new(r * 1.2, r * 3.6), SpreadAngle = Vector2.new(75, 75), Drag = 4, Acceleration = Vector3.new(0, r * 0.75, 0), ZOffset = r * 0.7 })
	e.Boil = Emitter("Boil", { Texture = TEXTURES.Boil, FlipbookLayout = Layout.Grid8x8, FlipbookMode = Mode.OneShot,
		FlipbookBlendFrames = true, LightInfluence = 0, LightEmission = 0, Brightness = 2.2, Color = Colours({ 0, C(255, 255, 255), 0.34, C(255, 232, 206), 0.55, C(130, 106, 92), 0.75, C(40, 35, 33), 1, C(24, 23, 22) }), Rotation = NumberRange.new(-50, 50), RotSpeed = NumberRange.new(-20, 20),
		Size = Points({ 0, r * 2.8, 0.1, r * 4.4, 1, r * 5.6 }), Transparency = Points({ 0, 0, 0.75, 0.1, 1, 1 }),
		Lifetime = Life(1.5, 2.5), Speed = NumberRange.new(r * 0.8, r * 3.4), SpreadAngle = Vector2.new(80, 80), Drag = 3.6, Acceleration = Vector3.new(0, r * 0.9, 0), ZOffset = r * 0.3 })


	e.Soot = Puffs("Soot", { Color = Colours({ 0, C(50, 30, 20), 0.12, C(32, 26, 23), 0.3, SOOT, 1, C(38, 36, 35) }),
		Size = Points({ 0, r * 1.1, 0.3, r * 2.3, 1, r * 4.2 }), Transparency = Points({ 0, 1, 0.1, 0.1, 0.55, 0.38, 1, 1 }),
		Lifetime = Life(2.8, 5.2), Speed = NumberRange.new(r * 0.4, r * 1.3), SpreadAngle = Vector2.new(70, 70), Drag = 1.6, ZOffset = r * 0.15,
		Acceleration = Vector3.new(BlastSums.Wind.X, r * 0.28, BlastSums.Wind.Z) })
	e.Sparks = Emitter("Sparks", { Texture = TEXTURES.Spark, LightEmission = 1, LightInfluence = 0, Brightness = 4, Orientation = Enum.ParticleOrientation.VelocityParallel,
		Squash = NumberSequence.new(2.2), Color = Colours({ 0, C(255, 236, 190), 0.5, C(255, 160, 62), 1, C(200, 50, 10) }),
		Size = Points({ 0, 0.25 + r * 0.05, 1, 0 }), Lifetime = NumberRange.new(0.35, 1.1), Speed = NumberRange.new(r * 2.5, r * 7), SpreadAngle = Vector2.new(85, 85),
		Drag = 1.4, Acceleration = Vector3.new(0, -52, 0) })

	e.Chips = Emitter("Chips", { Texture = TEXTURES.Chips, FlipbookLayout = Layout.Grid2x2, FlipbookMode = Mode.Random, FlipbookStartRandom = true, FlipbookFramerate = NumberRange.new(0),
		Color = ColorSequence.new(C(46, 43, 41)), LightInfluence = 1, Rotation = SPIN, RotSpeed = NumberRange.new(-620, 620),
		Size = NumberSequence.new(0.16 + r * 0.035), Transparency = Points({ 0, 0, 0.85, 0, 1, 1 }), Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(r * 2, r * 5.2),
		SpreadAngle = Vector2.new(75, 75), Drag = 0.5, Acceleration = Vector3.new(0, -72, 0) })

	e.Ring = Emitter("Ring", { Texture = TEXTURES.Ring, Orientation = Enum.ParticleOrientation.VelocityPerpendicular, LightEmission = 0.6, LightInfluence = 0,
		Color = ColorSequence.new(C(255, 238, 214)), Size = Points({ 0, r, 0.35, size.Ring * 2.4, 1, size.Ring * 3.6 }), Transparency = Points({ 0, 0.3, 0.4, 0.72, 1, 1 }),
		Lifetime = NumberRange.new(0.34 * math.sqrt(size.Ring / 44)), Speed = NumberRange.new(0.05), Rotation = SPIN })

	local fan = 1.6 * math.sqrt(size.Ring / 44)
	e.Dust = Puffs("Dust", { Size = Points({ 0, r * 0.3, 0.25, r * 0.65, 1, r * 1.25 }), Transparency = Points({ 0, 0.55, 0.15, 0.42, 0.5, 0.72, 1, 1 }),
		Lifetime = NumberRange.new(fan * 0.7, fan * 1.6), Speed = NumberRange.new(size.Ring * 1.6, size.Ring * 3), Drag = 4.4, SpreadAngle = Vector2.new(0, 180),
		EmissionDirection = Enum.NormalId.Front, Acceleration = Vector3.new(0, r * 0.45, 0), ZOffset = r * 0.5 })
	e.Kick = Emitter("Kick", { Texture = TEXTURES.Kick, FlipbookLayout = Layout.Grid4x4, FlipbookMode = Mode.OneShot, FlipbookBlendFrames = true, LightInfluence = 1,
		Size = Points({ 0, r * 0.5, 1, r * 1.15 }), ZOffset = r * 0.5, Transparency = Points({ 0, 0.25, 0.6, 0.45, 1, 1 }), Lifetime = NumberRange.new(fan * 0.45, fan * 0.75),
		Speed = NumberRange.new(size.Ring * 0.8, size.Ring * 1.7), Drag = 4, SpreadAngle = Vector2.new(0, 180), EmissionDirection = Enum.NormalId.Front,
		Acceleration = Vector3.new(0, r * 0.5, 0), Orientation = Enum.ParticleOrientation.FacingCameraWorldUp })
	if size.Tower then
		e.Tower = Emitter("Tower", { Texture = TEXTURES.Tower, FlipbookLayout = Layout.Grid8x8, FlipbookMode = Mode.OneShot, FlipbookBlendFrames = true, LightInfluence = 0,
			Brightness = 2.2, Orientation = Enum.ParticleOrientation.FacingCameraWorldUp, Size = Points({ 0, r * 5, 1, r * 6.2 }), Transparency = Points({ 0, 0, 0.8, 0.1, 1, 1 }),
			Lifetime = Life(3, 3.6), Speed = NumberRange.new(r * 0.12) })
	end
	for name, emitter in e do
		emitter.Parent = if name == "Ring" then flat elseif name == "Dust" or name == "Kick" then ground else middle
	end

	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Enabled = C(255, 176, 92), math.min(r * 4.6, 60), 0, false
	light.Parent = above

	local s: { [string]: Sound } = {}
	for _, name in if size.Second then { "Crack", "Boom", "Deep", "Roll", "Rumble", "Bits", "Metal", "Fuel" } elseif r > 5 then { "Crack", "Boom", "Deep", "Roll", "Rumble", "Bits" }
		else { "Crack", "Boom", "Roll" } do
		s[name] = MakeSound(name, middle, size)
	end

	local mark, scorch
	if size.Scorch > 0 then
		mark = Instance.new("Part")
		mark.Name = "Scorch"
		mark.Anchored, mark.CanCollide, mark.CanQuery, mark.CanTouch, mark.CastShadow, mark.AudioCanCollide = true, false, false, false, false, false
		mark.Transparency, mark.Size = 1, Vector3.new(size.Scorch, 0.05, size.Scorch)
		scorch = Instance.new("Decal")
		scorch.Texture, scorch.Face, scorch.Transparency, scorch.Color3 = TEXTURES.Scorch, Enum.NormalId.Top, 1, C(255, 255, 255)
		scorch.Parent = mark
	end
	return { Middle = middle, Ground = ground, Flat = flat, Above = above, Light = light, E = e, S = s, Scorch = scorch, Mark = mark, Busy = false, Made = size }
end

local function MakeFire(size: any): Fire
	local fire = size.Fire
	local flames, f, pools, p = {}, {}, {}, {}
	for i = 1, FIRES do
		flames[i] = Point("Flames")
		f[i] = Blast.Flames("Flames", fire.Flames * (if i == 2 then 1.15 else 0.85))
		f[i].Parent = flames[i]
	end
	for i = 1, fire.Puddles do
		local pool = Instance.new("Part")
		pool.Name = "Pool"
		pool.Anchored, pool.CanCollide, pool.CanQuery, pool.CanTouch, pool.CastShadow, pool.AudioCanCollide = true, false, false, false, false, false
		pool.Transparency, pool.Size = 1, Vector3.new(fire.Flames * 0.9, 0.1, fire.Flames * 0.7)
		pools[i] = pool
		p[i] = Blast.Flames("Pool", fire.Flames * 0.42)
		p[i].Shape, p[i].ShapeStyle, p[i].ShapeInOut = Enum.ParticleEmitterShape.Disc, Enum.ParticleEmitterShapeStyle.Volume, Enum.ParticleEmitterShapeInOut.Outward
		p[i].Parent = pool
	end
	local up = Point("Column")
	local wind, climb, wide = BlastSums.Wind, fire.Climb, fire.Smoke

	local column = Puffs("Column", { Color = Colours({ 0, C(74, 34, 16), 0.07, C(34, 25, 21), 0.18, SOOT, 0.6, C(27, 26, 25), 1, C(52, 50, 49) }),
		Size = Points({ 0, wide * 0.45, 0.2, wide * 0.95, 1, wide * 2.4 }), Transparency = Points({ 0, 1, 0.04, 0.2, 0.4, 0.34, 0.75, 0.72, 1, 1 }),
		Lifetime = NumberRange.new(6, 13), Speed = NumberRange.new(climb * 0.85, climb * 1.3), SpreadAngle = Vector2.new(11, 11), Drag = 0.12,
		Acceleration = Vector3.new(wind.X * 0.8, 0.6, wind.Z * 0.8), RotSpeed = NumberRange.new(-16, 16) })
	column.Parent = up
	local lit = Emitter("Lit", { Texture = TEXTURES.Glow, LightEmission = 1, LightInfluence = 0, Brightness = 0.8, Color = Colours({ 0, C(255, 140, 54), 1, C(190, 50, 14) }),
		Size = Points({ 0, fire.Flames * 1.6, 1, fire.Flames * 2.6 }), Transparency = Points({ 0, 1, 0.3, 0.78, 1, 1 }), Lifetime = NumberRange.new(0.8, 1.2),
		Speed = NumberRange.new(climb * 0.3, climb * 0.6) })
	lit.Parent = up
	local embers = Blast.Embers("Embers", fire.Flames)
	embers.Parent = up
	local lamp = Point("Lamp")
	local light = Instance.new("PointLight")
	light.Color, light.Range, light.Brightness, light.Enabled = C(255, 142, 58), math.min(size.Ball * 4.2, 60), 0, false
	light.Parent = lamp
	local burn = MakeSound("Burn", up, size)
	burn.Looped, burn.RollOffMinDistance, burn.RollOffMaxDistance = true, 14, 260
	return { Flames = flames, F = f, Up = up, Column = column, Lit = lit, Embers = embers, Pools = pools, P = p, Light = light, Lamp = lamp, Burn = burn, Busy = false }
end

local bangs: { [string]: { Bang } }, fires: { [string]: { Fire } } = {}, {}
local function Free<T>(piles: { [string]: { any } }, name: string, make: (any) -> T): T
	local pile = piles[name]
	if not pile then
		pile = {}
		piles[name] = pile
	end
	for _, one in pile do
		if not one.Busy then return one end
	end
	local one = make(BlastSums.Sizes[name])
	table.insert(pile, one)
	return one
end

task.spawn(function()
	local list: { Instance } = {}
	for _, id in TEXTURES do
		local image = Instance.new("Decal")
		image.Texture = id
		table.insert(list, image)
	end
	for _, sound in SOUNDS do
		local one = Instance.new("Sound")
		one.SoundId = "rbxassetid://" .. sound[1]
		table.insert(list, one)
	end
	ContentProvider:PreloadAsync(list)
	for _, one in list do one:Destroy() end
end)



local clock = 0
local stoodAt = os.clock()
local ledger: BlastSums.Ledger = { Most = BlastSums.Most(1), Lots = {} }
local lastFlash, lastLoud = -math.huge, -math.huge
local lastWhite: BlastSums.Size? = nil


local function Setting(): number
	return math.clamp(PlayerSettings.Get("Particles"), 0.25, 1.5)
end
local function Emit(emitter: ParticleEmitter, want: number)
	local count = BlastSums.Take(ledger, clock, want * Setting(), emitter.Lifetime.Max)
	if count > 0 then emitter:Emit(count) end
end

local function Eye(): CFrame
	return workspace.CurrentCamera.CFrame
end



type Flier = { At: Vector3, Way: Vector3, Drag: number, Keep: number, Ends: number, Point: Attachment?, Trail: Trail?, Smoke: ParticleEmitter?, Glow: ParticleEmitter?,
	Piece: BasePart?, Turn: CFrame, Spin: Vector3, Down: boolean, Rides: any, Rays: RaycastParams }
local fliers: { Flier } = {}
local spare: { [string]: { any } } = { Streak = {}, Spark = {} }

local function MakeRider(kind: string): any
	local at = Point(kind)
	local other = Point(kind .. "Edge")
	local streak = kind == "Streak"
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = at, other
	trail.FaceCamera, trail.LightEmission, trail.LightInfluence, trail.Brightness = true, 1, 0, 4
	trail.Lifetime = if streak then 0.16 else 0.09
	trail.MinLength = 0.05
	trail.WidthScale = NumberSequence.new(1, 0)
	trail.Color = Colours({ 0, C(255, 226, 160), 0.5, C(255, 130, 44), 1, C(180, 40, 8) })
	trail.Transparency = NumberSequence.new(0, 1)
	trail.Enabled = false
	trail.Parent = at
	local rider: any = { At = at, Edge = other, Wide = if streak then 0.34 else 0.13, Trail = trail }
	if streak then
		rider.Smoke = Puffs("Smoke", { Color = Colours({ 0, C(66, 48, 38), 0.12, C(50, 44, 41), 1, C(84, 80, 77) }), Size = Points({ 0, 1.1, 0.3, 2.4, 1, 4.4 }),
			Transparency = Points({ 0, 0.3, 0.4, 0.6, 1, 1 }), Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(0, 1.2), SpreadAngle = ALL_ROUND,
			Acceleration = Vector3.new(BlastSums.Wind.X, 1.4, BlastSums.Wind.Z) })
		rider.Smoke.Parent = at
		rider.Glow = Emitter("Glow", { Texture = TEXTURES.Glow, LightEmission = 1, LightInfluence = 0, Brightness = 1.6, LockedToPart = true, Color = ColorSequence.new(C(255, 168, 74)),
			Size = NumberSequence.new(1.3), Transparency = Points({ 0, 0.5, 1, 1 }), Lifetime = NumberRange.new(0.12), Speed = NumberRange.new(0) })
		rider.Glow.Parent = at
	end
	return rider
end

local function Launch(kind: string?, at: Vector3, way: Vector3, lasts: number, rays: RaycastParams, piece: BasePart?): boolean
	if #fliers >= FLIERS[if CarSense.Quality() < 1 then 2 else 1] then return false end
	local rider = kind and (table.remove(spare[kind]) or MakeRider(kind))
	if rider then
		rider.At.WorldPosition, rider.Edge.WorldPosition = at, at + Vector3.yAxis * rider.Wide
		rider.Trail:Clear()
		rider.Trail.Enabled = true
	end
	table.insert(fliers, { At = at, Way = way, Drag = if piece then 0.25 else 0.45, Keep = if piece then 0.32 elseif kind == "Spark" then 0.5 else 0.25, Ends = clock + lasts,
		Piece = piece, Turn = if piece then piece.CFrame.Rotation else CFrame.identity, Down = false, Rides = rider, Rays = rays,
		Spin = Vector3.new(math.random() - 0.5, math.random() - 0.5, math.random() - 0.5) * 16 })
	return true
end


local function Lying(piece: BasePart, turn: CFrame, normal: Vector3): CFrame
	local size = piece.Size
	local axis = if size.Y <= size.X and size.Y <= size.Z then Vector3.yAxis elseif size.X <= size.Z then Vector3.xAxis else Vector3.zAxis
	local now = turn:VectorToWorldSpace(axis)
	if now:Dot(normal) < 0 then now = -now end
	local over = now:Cross(normal)
	if over.Magnitude < 1e-3 then return turn end
	return CFrame.fromAxisAngle(over.Unit, math.acos(math.clamp(now:Dot(normal), -1, 1))) * turn
end
local function Thin(piece: BasePart): number
	return math.min(piece.Size.X, piece.Size.Y, piece.Size.Z) / 2
end

local function StepFliers(dt: number)
	for i = #fliers, 1, -1 do
		local one = fliers[i]
		local rider, piece = one.Rides, one.Piece
		if not one.Down then
			local to, way = BlastSums.Fly(one.At, one.Way, dt, one.Drag)
			local hit = workspace:Raycast(one.At, to - one.At, one.Rays)
			if hit then
				local slow
				way, slow = BlastSums.Bounce(way, hit.Normal, one.Keep)
				to = hit.Position + hit.Normal * (if piece then Thin(piece) + 0.03 else 0.05)
				one.Spin *= 0.55
				if slow then
					one.Down = true
					if piece then one.Turn = Lying(piece, one.Turn, hit.Normal) end
				end
			end
			one.At, one.Way = to, way
			if piece and piece.Parent then
				if not one.Down then one.Turn = CFrame.fromEulerAnglesXYZ(one.Spin.X * dt, one.Spin.Y * dt, one.Spin.Z * dt) * one.Turn end
				piece.CFrame = CFrame.new(to) * one.Turn
			end
			if rider then rider.At.WorldPosition, rider.Edge.WorldPosition = to, to + Vector3.yAxis * rider.Wide end
		end
		if rider then
			local alight = not one.Down and one.Ends > clock
			rider.Trail.Enabled = alight
			if rider.Smoke and alight then

				rider.Owed = (rider.Owed or 0) + dt * math.clamp(one.Way.Magnitude * 0.6, 8, 38)
				if rider.Owed >= 1 then
					Emit(rider.Smoke, math.floor(rider.Owed))
					rider.Owed %= 1
				end
				if clock - (rider.Shone or 0) > 0.06 then
					rider.Shone = clock
					rider.Glow:Emit(1)
				end
			end
		end
		if clock >= one.Ends or (one.Down and not piece) then
			if rider then
				rider.Trail.Enabled = false
				table.insert(spare[if rider.Smoke then "Streak" else "Spark"], rider)
			end
			if piece and piece.Parent then
				local gone = TweenInfo.new(1.6)
				for _, part in { piece, table.unpack(piece:GetDescendants() :: any) } do
					if part:IsA("BasePart") then TweenService:Create(part, gone, { Transparency = 1 }):Play() end
				end
				task.delay(1.7, piece.Destroy, piece)
			end
			fliers[i] = fliers[#fliers]
			fliers[#fliers] = nil
		end
	end
end


local Wake: () -> ()
function Blast.Fling(piece: BasePart, force: number, lasts: number, ignore: { Instance }): boolean
	local rays = RaycastParams.new()
	rays.FilterDescendantsInstances = { piece, Hold(), table.unpack(ignore) }
	rays.CollisionGroup = "BulletCasings"
	rays.RespectCanCollide = true
	for _, part in { piece, table.unpack(piece:GetDescendants() :: any) } do
		if not part:IsA("BasePart") then continue end
		part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
		part.Anchored = part == piece
	end
	Wake()
	return Launch(nil, piece.Position, BlastSums.Throw(math.random(0, 6), 7, force, math.random), lasts, rays, piece)
end



local jolts: { { At: number, Amount: number } } = {}
local shaking = false
local function Shake(amount: number)
	if amount < 0.05 then return end
	table.insert(jolts, { At = clock, Amount = amount })
	if shaking then return end
	shaking = true
	RunService:BindToRenderStep("BlastShake", Enum.RenderPriority.Camera.Value + 2, function()
		local degrees = BlastSums.Shaking(jolts, clock) * CameraFeel.Share
		if #jolts == 0 then
			shaking = false
			return RunService:UnbindFromRenderStep("BlastShake")
		end
		if workspace.CurrentCamera.CameraType ~= Enum.CameraType.Custom then return end
		local t = clock
		workspace.CurrentCamera.CFrame *= CFrame.Angles(math.rad(math.noise(t * 17, 0.5) * degrees), math.rad(math.noise(0.5, t * 17) * degrees), math.rad(math.noise(t * 11, 7.5) * degrees * 0.8))
	end)
end


local deafUntil = -math.huge
local function Deafen(strength: number, but: Instance)
	if strength < 0.1 or clock < deafUntil then return end
	local lasts = 1.2 + 2.2 * strength
	deafUntil = clock + lasts
	local ring = Instance.new("Sound")
	ring.SoundId, ring.Volume, ring.PlaybackSpeed, ring.Looped = "rbxassetid://" .. SOUNDS.Ring[1], SOUNDS.Ring[2] * strength, 2.3, true
	ring.PlaybackRegionsEnabled, ring.PlaybackRegion = true, NumberRange.new(0.8, 3.2)
	ring.Parent = Hold()
	ring:Play()
	local ease = TweenInfo.new(lasts, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	TweenService:Create(ring, ease, { Volume = 0 }):Play()
	local dulled = { ring :: Instance }
	for _, sound in workspace:QueryDescendants("Sound") do
		if not (sound :: Sound).Playing or sound:IsDescendantOf(but) or #dulled > 60 then continue end
		local dull = Instance.new("EqualizerSoundEffect")
		dull.Name, dull.HighGain, dull.MidGain, dull.LowGain, dull.Priority = "BlastDull", -34 * strength, -15 * strength, -3 * strength, 9
		dull.Parent = sound
		TweenService:Create(dull, ease, { HighGain = 0, MidGain = 0, LowGain = 0 }):Play()
		table.insert(dulled, dull)
	end
	task.delay(lasts + 0.1, function()
		for _, one in dulled do one:Destroy() end
	end)
end

local WHITE: ScreenGrade.Look = { Brightness = 0.32, Contrast = 0.1, Saturation = -0.25, Tint = Color3.fromRGB(255, 232, 205) }



type Live = { Start: number, Size: any, Name: string, Bang: Bang?, Fire: Fire?, Beats: { { any } }, Next: number, At: Vector3, Ground: Vector3, Follow: BasePart?, Offset: Vector3,
	Life: number, Quality: number, Tier: number, White: boolean, Ends: number, Salt: number, Stopped: number?, Spots: { Vector3 }, Quiet: boolean, Aged: boolean }
local live: { Live } = {}
local GROUND_TINTS = { [Enum.Material.Grass] = C(112, 98, 74), [Enum.Material.LeafyGrass] = C(112, 98, 74), [Enum.Material.Ground] = C(122, 102, 78), [Enum.Material.Mud] = C(96, 80, 62),
	[Enum.Material.Sand] = C(186, 164, 128), [Enum.Material.Snow] = C(226, 230, 236) }

local function Hear(one: Live, name: string, loud: number, pitch: number)
	local sound = one.Bang and one.Bang.S[name]
	if not sound or loud < 0.03 then return end
	sound.Volume, sound.PlaybackSpeed, sound.TimePosition = SOUNDS[name][2] * loud * one.Size.Loud, one.Size.Pitch * pitch * (0.95 + math.random() * 0.1), 0
	sound:Play()
end


local function Plan(one: Live, ignore: { Instance }): { { any } }
	local size, tier, share = one.Size, one.Tier, one.Quality
	local bang = one.Bang :: Bang
	local e, r = bang.E, size.Ball
	local beats: { { any } } = {}
	local function At(t: number, run: () -> ()) table.insert(beats, { t, run }) end
	local distance = (Eye().Position - one.At).Magnitude
	local bits = share * math.clamp(r / 12, 0.3, 1)
	local fast = math.min(r * 5.2, 95)

	At(0, function()
		if one.White then e.Flash:Emit(1) end
		e.Ring:Emit(1)
		Emit(e.Glow, 2)
		if e.Tower then Emit(e.Tower, 1) end
		if tier < 3 then Emit(e.Dust, 30 * bits) end
		if tier == 1 then
			Emit(e.Kick, 9 * bits)
			Emit(e.Sparks, 46 * bits)
			Emit(e.Chips, 26 * bits)
		end
		local mark, scorch = bang.Mark, bang.Scorch
		if mark and scorch and one.Ground.Y > one.At.Y - r * 1.2 then
			TweenService:Create(scorch, TweenInfo.new(0.5), { Transparency = 0.12 }):Play()
		end
	end)
	local rays = RaycastParams.new()
	rays.FilterDescendantsInstances = ignore
	rays.CollisionGroup = "BulletCasings"
	rays.RespectCanCollide = true
	At(0.03, function()
		if tier > 2 then return end
		for i = 1, math.ceil(size.Streaks * share * (if tier == 1 then 1 else 0.5)) do
			Launch("Streak", one.At, BlastSums.Throw(i, size.Streaks, fast, math.random), 2.6 * math.sqrt(r / 12), rays)
		end
		if tier == 1 then
			for i = 1, math.ceil(size.Sparks * share) do Launch("Spark", one.At, BlastSums.Throw(i, size.Sparks, r * 4 + 14, math.random), 1.4, rays) end
		end
	end)
	for i, when in BlastSums.Beats do
		At(when * size.Time, function()
			local count = size.Balls[i] * (if tier == 3 then 0.7 else 1)
			if i ~= 2 then Emit(e.Ball, count) end
			Emit(e.Boil, if i == 1 then count * 0.7 else count)
		end)
	end
	if not one.Clean then At(0.5 * size.Time, function() Emit(e.Soot, (if r > 5 then 13 else 4) * share) end) end
	if size.Second then
		At(size.Second, function()
			Emit(e.Ball, 1)
			Emit(e.Boil, 2)
			Emit(e.Glow, 1)
			if tier == 1 then
				Emit(e.Sparks, 16 * share)
				for i = 1, 3 do Launch("Streak", one.At, BlastSums.Throw(i, 3, r * 3.6, math.random), 1.8, rays) end
			end
		end)
	end


	local mix, late = BlastSums.Mix(size, distance), BlastSums.Delay(distance)
	local share_loud = if clock - lastLoud < BLIP then 0.45 else 1
	if share_loud == 1 then lastLoud = clock end
	if distance < size.Heard then
		At(late, function()
			Hear(one, "Crack", mix.Crack * share_loud, 1)
			Hear(one, "Boom", mix.Boom * share_loud, 0.92)
			if share_loud == 1 then
				Hear(one, "Deep", mix.Boom * 0.8, 0.8)
				Hear(one, "Roll", mix.Roll, 0.95)
				Shake(BlastSums.Shake(size, distance))
				Deafen(BlastSums.Ears(size, distance), bang.Middle)
			else
				Shake(BlastSums.Shake(size, distance) * 0.6)
			end
		end)
		At(late + 0.12, function() Hear(one, "Rumble", mix.Boom * share_loud, 0.72) end)
		At(late + 0.62, function() Hear(one, "Bits", mix.Bits * share_loud, 1) end)
		At(late + 0.95, function() Hear(one, "Metal", mix.Bits * share_loud, 0.85) end)
		if size.Second then At(late + size.Second, function() Hear(one, "Fuel", mix.Boom * 0.8 * share_loud, 1.15) end) end
	end
	table.sort(beats, function(a, b) return a[1] < b[1] end)
	return beats
end

local function Drop(one: Live)
	local bang, fire = one.Bang, one.Fire
	if bang then
		bang.Light.Enabled, bang.Busy = false, false
		if bang.Mark then bang.Mark.Parent = nil end
		if bang.Scorch then bang.Scorch.Transparency = 1 end
	end
	if fire then
		for _, emitter in { fire.Column, fire.Lit, fire.Embers, table.unpack(fire.F) } do emitter.Enabled = false end
		for i, pool in fire.Pools do
			fire.P[i].Enabled = false
			pool.Parent = nil
		end
		fire.Light.Enabled, fire.Busy = false, false
		fire.Burn:Stop()
	end
end


local function Under(at: Vector3, deep: number, rays: RaycastParams): RaycastResult?
	return workspace:Raycast(at + Vector3.yAxis * 2, -Vector3.yAxis * deep, rays)
end


local function Stop(one: Live)
	one.Stopped = one.Stopped or clock
	one.Ends = math.min(one.Ends, clock + 3)
end

local function StepFire(one: Live, dt: number, share: number)
	local fire, size = one.Fire :: Fire, one.Size
	local t = clock - one.Start
	local life = one.Life
	local heat, smoke = BlastSums.Flames(t, life), BlastSums.Column(t, life)

	one.Tier, one.Quality = BlastSums.Detail((Eye().Position - one.At).Magnitude, size, CarSense.Quality())
	share *= one.Quality
	if one.Stopped then
		local left = math.clamp(1 - (clock - one.Stopped) / 2, 0, 1)
		heat, smoke = heat * left, smoke * left
	end
	local follow = one.Follow
	if follow and not follow.Parent then Stop(one) end
	if follow and follow.Parent then one.At = follow.Position + follow.CFrame:VectorToWorldSpace(one.Offset) end
	local at, tall = one.At, size.Fire.Flames
	local turn = if follow and follow.Parent then follow.CFrame else CFrame.new(at)
	for i, spot in fire.Flames do
		spot.WorldPosition = at + turn:VectorToWorldSpace(one.Spots[i])
		fire.F[i].Rate = (if one.Tier == 3 then 3 elseif i == 2 then 16 else 11) * share * heat
		fire.F[i].Enabled = heat > 0.03 and (one.Tier < 3 or i == 2)
	end
	fire.Up.WorldPosition = at + Vector3.yAxis * tall * 0.35
	fire.Column.Rate, fire.Column.Enabled = 9 * share * smoke, smoke > 0.03
	fire.Lit.Rate, fire.Lit.Enabled = 2.5 * share * heat, heat > 0.05 and one.Tier < 3
	fire.Embers.Rate, fire.Embers.Enabled = 9 * share * heat, heat > 0.1 and one.Tier == 1
	local wet = if one.Tier == 3 then 0 else heat * (1 - math.clamp((t / life - 0.25) / 0.3, 0, 1))
	for i, pool in fire.Pools do
		if pool.Parent then fire.P[i].Rate, fire.P[i].Enabled = 11 * share * wet, wet > 0.03 end
	end

	local n = clock * 1.6 + one.Salt
	fire.Lamp.WorldPosition = at + Vector3.new(math.noise(n, 0.3) * tall * 0.5, tall * (0.6 + 0.3 * math.noise(0.3, n)), math.noise(n, 9.3) * tall * 0.5)
	fire.Light.Brightness = 3.8 * BlastSums.FireLight(Lighting.ClockTime) * heat * (1 + 0.22 * math.noise(n * 1.4, 4.7))
	fire.Light.Enabled = heat > 0.02 and one.Tier < 3
	fire.Burn.Volume = SOUNDS.Burn[2] * heat
end


local carsWant = 0
local function Burning(): number
	local wanted = carsWant
	for _, one in live do
		if one.Fire then wanted += one.Quality * 160 * Setting() end
	end
	local most = BlastSums.Most(CarSense.Quality())
	ledger.Most = most - math.min(wanted, most * 0.5)
	return BlastSums.Share(wanted, most)
end
function Blast.Share(cars: number): number
	carsWant = cars
	return Burning()
end


function Blast.Step(dt: number)
	clock += dt
	local share = Burning() * Setting()
	for i = #live, 1, -1 do
		local one = live[i]
		local t = clock - one.Start
		while one.Next <= #one.Beats and t >= one.Beats[one.Next][1] do
			one.Next += 1
			local ok, problem = pcall(one.Beats[one.Next - 1][2])
			if not ok then warn("[Blast]", problem) end
		end
		local bang = one.Bang
		if bang and not one.Aged then
			local light = BlastSums.Light(one.Size, t, one.White)
			bang.Light.Brightness, bang.Light.Enabled = light, light > 0.03

			local up = Vector3.yAxis * one.Size.Ball * math.min(t * 0.5, 0.45)
			bang.Middle.WorldPosition = one.At0 + up
			bang.Above.WorldPosition = one.At0 + up + Vector3.yAxis * one.Size.Ball * 0.6
		end
		if one.Fire then StepFire(one, dt, share) end
		if clock >= one.Ends then
			Drop(one)
			table.remove(live, i)
		elseif bang and bang.Scorch and one.Ends - clock < 3 and not one.Fading then
			one.Fading = true
			TweenService:Create(bang.Scorch, TweenInfo.new(2.8), { Transparency = 1 }):Play()
		end
	end
	StepFliers(dt)
end

local running: RBXScriptConnection? = nil
function Wake()
	if running or Blast.ByHand then return end
	clock += os.clock() - stoodAt
	running = RunService.Heartbeat:Connect(function(dt)
		Blast.Step(math.min(dt, 0.1))
		if #live == 0 and #fliers == 0 and #jolts == 0 then
			(running :: RBXScriptConnection):Disconnect()
			running = nil
			stoodAt = os.clock()
		end
	end)
end

local NOTHING: Handle = { Stop = function() end }


function Blast.Play(position: Vector3, name: string, options: Options?): Handle
	local size = BlastSums.Sizes[name]
	if not size or position ~= position then return NOTHING end
	local with: Options = options or {}
	if Effects.Replaying() and not with.Replay then return NOTHING end
	local eye = Eye()
	local distance = (eye.Position - position).Magnitude
	local age = BlastSums.Age(with.Age or 0)
	if distance > size.Range or (age > 0 and not (with.Burns and size.Fire)) then return NOTHING end
	Wake()
	local quality = CarSense.Quality()
	local burns = with.Burns ~= nil and size.Fire ~= nil

	local oldest, count = nil, 0
	for _, one in live do
		if (one.Fire ~= nil) ~= burns or one.Stopped then continue end
		count += 1
		if not oldest or one.Ends < oldest.Ends then oldest = one end
	end
	if oldest and count >= AT_ONCE[if quality < 1 then 2 else 1] then
		Stop(oldest)
		if not oldest.Fire then
			Drop(oldest)
			table.remove(live, table.find(live, oldest))
		end
	end

	local tier, share = BlastSums.Detail(distance, size, quality)
	local ignore: { Instance } = { Hold() }
	if with.Ignore then table.move(with.Ignore, 1, #with.Ignore, 2, ignore) end
	if with.Follow then table.insert(ignore, with.Follow) end
	local rays = RaycastParams.new()
	rays.FilterDescendantsInstances = ignore
	rays.CollisionGroup = "BulletCasings"
	rays.RespectCanCollide = true
	local under = Under(position, size.Ball * 2 + 4, rays)
	local ground = if under then under.Position else position - Vector3.yAxis * size.Ball
	local life = with.Burns or 0
	local white = age == 0 and BlastSums.MayFlash(size, clock - lastFlash, lastWhite)
	local one: any = { Start = clock - age, Size = size, Name = name, Beats = {}, Next = 1, At = position, At0 = position, Ground = ground, Follow = with.Follow,
		Offset = if with.Follow then with.Follow.CFrame:PointToObjectSpace(position) else Vector3.zero,
		Life = life, Clean = with.Clean, Quality = share, Tier = tier, White = white, Salt = math.random() * 90, Aged = age > 0, Spots = {},
		Ends = clock - age + math.max(if burns then life else 0, 6 * size.Time) }

	local bang = Free(bangs, name, MakeBang) :: Bang
	bang.Busy, one.Bang = true, bang
	bang.Middle.WorldPosition = position
	bang.Above.WorldPosition = position + Vector3.yAxis * size.Ball * 0.6
	bang.Flat.WorldPosition = ground + Vector3.yAxis * 0.6

	bang.Ground.WorldCFrame = CFrame.new(ground + Vector3.yAxis * size.Ball * 0.5)
	local tint = under and GROUND_TINTS[under.Material] or C(150, 145, 138)
	bang.E.Dust.Color = ColorSequence.new(tint)
	bang.E.Kick.Color = ColorSequence.new(tint)
	bang.Light.Shadows = white and tier == 1 and quality == 1
	if bang.Mark and bang.Scorch and under and under.Normal.Y > 0.7 then
		bang.Mark.CFrame = CFrame.lookAlong(ground + under.Normal * 0.045, under.Normal) * CFrame.Angles(-math.pi / 2, math.random() * 6.28, 0)
		bang.Mark.Parent = workspace
		bang.Scorch.Transparency = if one.Aged then 0.12 else 1
	end
	if not one.Aged then
		one.Beats = Plan(one, ignore)
		if white then
			lastFlash, lastWhite = clock, size
			local glare = BlastSums.Glare(size, distance, eye.LookVector:Dot((position - eye.Position).Unit))
			if glare > 0.03 then ScreenGrade.Pulse("Blast", WHITE, glare, 0.03, 0.4) end
		end
	end
	if burns then
		local fire = Free(fires, name, MakeFire) :: Fire
		fire.Busy, one.Fire = true, fire
		local tall = size.Fire.Flames
		for i = 1, FIRES do one.Spots[i] = Vector3.new((math.random() - 0.5) * tall * 0.3, tall * 0.16 + (i - 1) * 0.3, (i - 2) * tall * 0.55) end
		for i, pool in fire.Pools do
			local turn = (i + math.random() * 0.7) / #fire.Pools * math.pi * 2
			local spot = position + Vector3.new(math.cos(turn), 0, math.sin(turn)) * size.Ball * (0.55 + math.random() * 0.45)
			local floor = Under(spot, size.Ball * 2 + 4, rays)
			pool.Parent = if floor and floor.Normal.Y > 0.7 then workspace else nil
			if floor then pool.Position = floor.Position + Vector3.yAxis * 0.1 end
		end
		fire.Light.Shadows = false
		fire.Burn:Play()
	end
	table.insert(live, one)
	return { Stop = function() Stop(one) end }
end



function Blast.Shake(amount: number)
	if not (amount <= 8) then amount = 8 end
	Wake()
	Shake(amount)
end

function Blast.Shaking(): number
	return if #jolts == 0 then 0 else BlastSums.Shaking(jolts, clock) * CameraFeel.Share
end
function Blast.Flash(amount: number, tint: Color3?, fall: number?): boolean
	Wake()
	if clock - lastFlash < BlastSums.FLASH_GAP then return false end
	lastFlash = clock
	local look = table.clone(WHITE)
	if tint then look.Tint = tint end
	ScreenGrade.Pulse("Blast", look, math.clamp(amount, 0, 1), 0.04, fall or 0.5)
	return true
end


function Blast.Counts(): { Live: number, Fliers: number, Particles: number, Clock: number }
	return { Live = #live, Fliers = #fliers, Particles = BlastSums.Out(ledger, clock), Clock = clock }
end

return Blast
