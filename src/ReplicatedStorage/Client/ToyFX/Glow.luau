--!strict




local Base = require(script.Parent:WaitForChild("Base"))
local Blast, Kit = Base.Blast, Base.Kit

local Glow = {}
local V, rgb = Vector3.new, Color3.fromRGB
local WHITE = rgb(255, 255, 255)
local FAR = 260

type Orbit = { At: Vector3, Wide: number, Along: boolean, Turns: number, Count: number, Slide: number? }
type Look = {
	Colour: Color3, Hot: Color3,
	Middle: Vector3, Range: number,
	Orbits: { Orbit },
	Dust: (Instance, boolean, (string) -> Instance?) -> (),
	Arcs: { { Vector3 } }?,
	Sky: boolean?,
}

local function At(handle: Instance, where: Vector3): Attachment
	return Kit.Make("Attachment", { Name = "ToyGlow", Position = where }, handle)
end

local function Fire(on: Instance, size: number, rate: number, low: boolean, hot: Color3, cool: Color3, clear: number)
	local flames = Blast.Flames("Fire", size)
	flames.Rate = rate * (if low then 0.4 else 1)
	flames.Color = ColorSequence.new(hot, cool)
	flames.Transparency = Kit.Fades(0, 1, 0.15, clear, 0.6, clear + 0.15, 1, 1)
	flames.Shape, flames.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
	flames.ZOffset, flames.Enabled, flames.Parent = 0, true, on
end

local function Motes(on: Instance, rate: number, low: boolean, hot: Color3, cool: Color3, size: number, speed: NumberRange, rise: number, more: { [string]: any }?)
	local props: { [string]: any } = { Texture = Kit.SOFT, LightEmission = 1, Brightness = 2.2, Color = ColorSequence.new(hot, cool), Size = Kit.Fades(0, 0, 0.15, size, 1, 0),
		Transparency = Kit.Fades(0, 0, 0.6, 0.15, 1, 1), Lifetime = NumberRange.new(0.6, 1.4), Speed = speed, SpreadAngle = Vector2.new(180, 180), Drag = 1.2, Acceleration = V(0, rise, 0), Enabled = true }
	for key, value in more or {} do props[key] = value end
	return Kit.Emitter("Motes", on, rate, low, props)
end
local function Mist(on: Instance, rate: number, low: boolean, near: Color3, far: Color3, from: number, to: number, clear: number, rise: number, shine: number)
	return Kit.Emitter("Mist", on, rate, low, { Texture = Kit.PUFFS, FlipbookLayout = Enum.ParticleFlipbookLayout.Grid4x4, FlipbookMode = Enum.ParticleFlipbookMode.Random, FlipbookFramerate = NumberRange.new(0), FlipbookStartRandom = true,
		LightEmission = shine, LightInfluence = 1 - shine, Color = ColorSequence.new(near, far), Size = Kit.Fades(0, from, 1, to), Transparency = Kit.Fades(0, 1, 0.2, clear, 1, 1),
		Lifetime = NumberRange.new(0.9, 1.7), Speed = NumberRange.new(0.2, 0.8), SpreadAngle = Vector2.new(180, 180), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-30, 30), Acceleration = V(0, rise, 0), Enabled = true })
end

local LOOKS: { [string]: Look } = {
	RPG = {
		Colour = rgb(255, 118, 32), Hot = rgb(255, 214, 140), Middle = V(-0.25, 0.8, -2.8), Range = 9,
		Orbits = { { At = V(-0.25, 0.82, -2.9), Wide = 0.6, Along = true, Turns = 0.9, Count = 2, Slide = 1.1 } },
		Dust = function(handle, low, part)
			local rocket = part("Rocket")
			if rocket then Fire(rocket, 0.62, 26, low, rgb(255, 168, 60), rgb(255, 48, 0), 0.35) end
			local embers = At(handle, V(-0.25, 0.85, -3))
			Motes(embers, 34, low, rgb(255, 206, 110), rgb(255, 70, 12), 0.085, NumberRange.new(1, 3.4), 3)
			local tail = At(handle, V(-0.25, 0.8, 3.4))
			Mist(tail, 11, low, rgb(255, 130, 50), rgb(70, 64, 62), 0.4, 1.7, 0.45, 1.6, 0.35)
			Motes(tail, 22, low, rgb(255, 200, 100), rgb(255, 60, 10), 0.08, NumberRange.new(1.4, 4), 1.5)
		end,
	},
	Lightning = {
		Colour = rgb(92, 160, 255), Hot = rgb(206, 230, 255), Middle = V(-0.1, 0.35, -2), Range = 11,
		Orbits = { { At = V(-0.1, 0.37, -2.1), Wide = 0.75, Along = true, Turns = 1.6, Count = 3 } },
		Dust = function(handle, low)
			local tip = At(handle, V(-0.1, 0.37, -2.5))
			Motes(tip, 34, low, rgb(200, 226, 255), rgb(60, 130, 255), 0.08, NumberRange.new(1, 4.5), -5)
			Kit.Emitter("Core", tip, 12, low, { Texture = Kit.SOFT, LightEmission = 1, Brightness = 3, Color = ColorSequence.new(rgb(196, 224, 255), rgb(92, 160, 255)), Size = Kit.Fades(0, 0.2, 0.5, 0.95, 1, 0.2),
				Transparency = Kit.Fades(0, 1, 0.5, 0.45, 1, 1), Lifetime = NumberRange.new(0.4, 0.6), Speed = NumberRange.new(0), LockedToPart = true, Enabled = true })
		end,

		Arcs = { { V(-0.1, 1.0, -2.45), V(-0.1, -0.2, -2.45) }, { V(0.15, 0.7, -2.3), V(-0.35, 0.05, -2.3) }, { V(-0.1, 0.4, -2.7), V(-0.1, 0.75, -0.9) } },
	},
	Slap = {
		Colour = rgb(255, 176, 40), Hot = rgb(255, 240, 190), Middle = V(0, 0, -2.6), Range = 10,
		Orbits = { { At = V(0, 0, -2.2), Wide = 1.5, Along = true, Turns = 0.8, Count = 3, Slide = 1.2 } },
		Dust = function(handle, low, part)
			local hand = part("Hand")
			if hand then Fire(hand, 1.15, 30, low, rgb(255, 176, 52), rgb(255, 78, 0), 0.45) end
			local palm = At(handle, V(0, 0, -2.6))
			Motes(palm, 40, low, rgb(255, 230, 150), rgb(255, 140, 10), 0.1, NumberRange.new(2, 5.5), 2.6)
			Kit.Emitter("Swirl", palm, 3, low, { Texture = Kit.SWIRL, LightEmission = 1, Brightness = 2, Color = ColorSequence.new(rgb(255, 214, 120), rgb(255, 130, 20)), Size = Kit.Fades(0, 1.4, 1, 3.6),
				Transparency = Kit.Fades(0, 1, 0.3, 0.7, 1, 1), Lifetime = NumberRange.new(0.8, 1.1), Speed = NumberRange.new(0), Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(160, 260), LockedToPart = true, Enabled = true })
		end,
	},
	Airstrike = {
		Colour = rgb(255, 52, 36), Hot = rgb(255, 170, 130), Middle = V(-0.05, 1.3, -0.2), Range = 8,
		Orbits = { { At = V(-0.05, 0.6, -0.2), Wide = 0.7, Along = false, Turns = 0.7, Count = 2, Slide = 0.6 } },
		Dust = function(handle, low)
			local tip = At(handle, V(-0.05, 1.5, -0.2))
			Mist(tip, 26, low, rgb(255, 58, 40), rgb(140, 20, 14), 0.3, 2.3, 0.12, 3.4, 0.25)
			Motes(tip, 22, low, rgb(255, 170, 120), rgb(255, 40, 20), 0.08, NumberRange.new(0.8, 2.6), 3)

			Kit.Emitter("Call", tip, 0.9, false, { Texture = Kit.RING, LightEmission = 1, Brightness = 2, Color = ColorSequence.new(rgb(255, 120, 90), rgb(255, 40, 26)), Size = Kit.Fades(0, 0.1, 1, 3.4),
				Transparency = Kit.Fades(0, 0.35, 1, 1), Lifetime = NumberRange.new(1.1), Speed = NumberRange.new(0), LockedToPart = true, Enabled = true })
		end,
	},
	Laser = {
		Colour = rgb(70, 232, 255), Hot = rgb(214, 250, 255), Middle = V(-0.05, 0.9, -0.4), Range = 9,
		Orbits = { { At = V(-0.05, 0.95, -0.3), Wide = 0.62, Along = false, Turns = 1.1, Count = 2 }, { At = V(-0.05, 1.35, -0.3), Wide = 0.36, Along = false, Turns = -1.5, Count = 2 } },
		Dust = function(handle, low)
			local dish = At(handle, V(-0.05, 1, -0.3))
			Motes(dish, 34, low, rgb(190, 246, 255), rgb(30, 200, 255), 0.075, NumberRange.new(0.3, 1), 7, { Lifetime = NumberRange.new(0.8, 1.6), Drag = 0 })
		end,
		Sky = true,
	},
	Nuke = {
		Colour = rgb(150, 255, 60), Hot = rgb(226, 255, 160), Middle = V(-0.1, 0.5, -0.2), Range = 10,
		Orbits = { { At = V(-0.1, 0.15, -0.3), Wide = 0.95, Along = false, Turns = 0.6, Count = 3, Slide = 0.45 } },
		Dust = function(handle, low)
			local box = At(handle, V(-0.1, 0.2, -0.3))
			Mist(box, 16, low, rgb(130, 255, 50), rgb(40, 110, 14), 0.7, 2.6, 0.5, 0.9, 0.6)
			Motes(box, 34, low, rgb(214, 255, 130), rgb(90, 255, 20), 0.085, NumberRange.new(0.6, 2.4), 1.8, { Lifetime = NumberRange.new(1, 2.2) })
		end,
	},
}

local function Gear(name: string, hot: Color3, colour: Color3, rate: number, rise: number, orbit: Orbit?, more: ((Instance, boolean) -> ())?): Look
	return { Colour = colour, Hot = hot, Middle = V(0, 0.4, -0.6), Range = 6, Orbits = if orbit then { orbit } else {},
		Dust = function(handle, low, part)
			local thing = part(name)
			if thing then
				local motes = Motes(thing, rate, low, hot, colour, 0.09, NumberRange.new(0.3, 1.2), rise)
				motes.Shape, motes.ShapeStyle = Enum.ParticleEmitterShape.Box, Enum.ParticleEmitterShapeStyle.Volume
			end
			if more then more(handle, low) end
		end }
end
local ROUND = { At = V(0, 0.3, -0.5), Wide = 0.9, Along = false, Turns = 0.8, Count = 2, Slide = 0.4 }
LOOKS.Sword = Gear("Blade", rgb(255, 255, 255), rgb(150, 190, 255), 22, 0.6)
LOOKS.Bubbles = Gear("Wand", rgb(240, 255, 255), rgb(150, 225, 255), 10, 1.2)
LOOKS.Carpet = Gear("Cloth", rgb(255, 240, 170), rgb(255, 176, 40), 30, -1.4, ROUND)
LOOKS.Coil = Gear("Coil", rgb(200, 226, 255), rgb(60, 120, 255), 18, 3, { At = V(0, 0, -0.9), Wide = 0.8, Along = true, Turns = 1.8, Count = 2, Slide = 0.7 })
LOOKS.Bomb = Gear("Bomb", rgb(255, 190, 90), rgb(255, 80, 20), 3, 2, nil, function(handle, low)
	Kit.Emitter("Fuse", At(handle, V(0, 1.25, -0.5)), 34, low, { Texture = Blast.Textures.Spark, Orientation = Enum.ParticleOrientation.VelocityParallel, LightEmission = 1, Brightness = 4, Color = ColorSequence.new(rgb(255, 226, 140), rgb(255, 96, 20)),
		Size = Kit.Fades(0, 0.16, 1, 0), Lifetime = NumberRange.new(0.15, 0.4), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(55, 55), Acceleration = V(0, -14, 0), Enabled = true })
end)
LOOKS.Mine = Gear("Mine", rgb(255, 120, 110), rgb(255, 20, 20), 10, 0)
LOOKS.Banana = Gear("Banana", rgb(255, 250, 190), rgb(255, 214, 30), 8, 0.5)
LOOKS.Paint = Gear("Gun", rgb(255, 120, 220), rgb(70, 200, 255), 16, -2)
LOOKS.Superball = Gear("Ball", rgb(255, 190, 180), rgb(255, 40, 30), 14, 0, { At = V(0, 0, -1), Wide = 1.35, Along = false, Turns = 1.4, Count = 2, Slide = 0.8 })
LOOKS.Slingshot = Gear("Slingshot", rgb(255, 236, 200), rgb(214, 150, 70), 8, 0.5)
LOOKS.Trowel = Gear("Trowel", rgb(255, 214, 180), rgb(200, 90, 50), 8, -1)
LOOKS.Ice = Gear("Ray", rgb(236, 250, 255), rgb(110, 200, 255), 20, -1.2, nil, function(handle, low)
	Mist(At(handle, V(0, 0.4, -2)), 9, low, rgb(214, 244, 255), rgb(130, 200, 240), 0.2, 1.1, 0.6, -1.2, 0.4)
end)
LOOKS.Potion = Gear("Bottle", rgb(255, 170, 255), rgb(170, 40, 255), 20, 2.4, ROUND, function(handle, low)
	Mist(At(handle, V(0, 0.8, -0.4)), 7, low, rgb(220, 110, 255), rgb(90, 30, 160), 0.2, 1.1, 0.6, 1.6, 0.6)
end)
LOOKS.Hook = Gear("Gun", rgb(220, 230, 240), rgb(130, 150, 180), 6, 0)
LOOKS.Hammer = Gear("Hammer", rgb(255, 240, 150), rgb(255, 60, 40), 18, 0.8, { At = V(0, 2.6, 0), Wide = 1.5, Along = false, Turns = 0.9, Count = 2 })
Glow.Looks = LOOKS



local ARC = math.rad(125)
local CURVE = 4 / 3 * math.tan(ARC / 4)
type Comet = { A: Attachment, B: Attachment, Beams: { Beam }, Orbit: Orbit, From: number }
local function Comets(handle: Instance, look: Look, low: boolean): { Comet }
	local list = {}
	for _, orbit in look.Orbits do
		local count = if low then 1 else orbit.Count
		for i = 1, count do
			local a, b = At(handle, orbit.At), At(handle, orbit.At)
			local beams = {}
			for k, wide in { 0.07, 0.42 } do
				beams[k] = Kit.Make("Beam", { Name = "ToyGlow", Attachment0 = a, Attachment1 = b, CurveSize0 = CURVE * orbit.Wide, CurveSize1 = CURVE * orbit.Wide, Segments = 14, FaceCamera = true, LightEmission = 1, LightInfluence = 0,
					Texture = if k == 1 then "" else Kit.SOFT, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, Brightness = if k == 1 then 3 else 1.6, Width0 = wide * 0.2, Width1 = wide,
					Color = if k == 1 then ColorSequence.new(look.Colour, look.Hot) else ColorSequence.new(look.Colour), Transparency = if k == 1 then Kit.Fades(0, 1, 0.5, 0.6, 1, 0) else Kit.Fades(0, 1, 0.6, 0.55, 1, 0.2) }, handle)
			end
			table.insert(list, { A = a, B = b, Beams = beams, Orbit = orbit, From = (i - 1) / count })
		end
	end
	return list
end

function Glow.Round(orbit: Orbit, from: number, t: number): (CFrame, CFrame)
	local turn, way = (t * orbit.Turns + from) * 2 * math.pi, math.sign(orbit.Turns)
	local slide = math.sin(t * 1.3 + from * 2 * math.pi) * (orbit.Slide or 0)
	local function On(angle: number): CFrame
		local x, y = math.cos(angle), math.sin(angle)
		local out = if orbit.Along then V(x, y, 0) else V(x, 0, y)
		local along = (if orbit.Along then V(-y, x, 0) else V(-y, 0, x)) * way
		return CFrame.fromMatrix(orbit.At + out * orbit.Wide + (if orbit.Along then V(0, 0, slide) else V(0, slide, 0)), along, out)
	end
	return On(turn - ARC * way), On(turn)
end

local held: { [Instance]: boolean } = {}

function Glow.Hold(tool: Tool)
	local kind = tool:GetAttribute("Toy")
	local look = type(kind) == "string" and LOOKS[kind]
	local handle = tool:FindFirstChild("Handle")
	if not look or not handle or not handle:IsA("BasePart") or held[tool] then return end
	held[tool] = true
	local character = tool.Parent
	local low = Base.Low()
	local before: { [Instance]: boolean } = {}
	for _, thing in tool:GetDescendants() do before[thing] = true end

	look.Dust(handle, low, function(name) return tool:FindFirstChild(name, true) end)
	local comets = Comets(handle, look, low)
	local middle = At(handle, look.Middle)
	local light = Base.Light(middle, look.Colour, look.Range, 0)
	local wires = {}
	if look.Arcs then
		for i, ends in look.Arcs do
			if low and i > 1 then break end
			wires[i] = { Wire = Kit.Wire(handle, 5, look.Colour, not low), From = ends[1], To = ends[2] }
		end
	end
	local thread: Beam?, top: Attachment? = nil, nil
	if look.Sky then
		top = Base.Point(handle.Position + V(0, 220, 0))
		thread = Kit.Make("Beam", { Name = "ToyGlow", Attachment0 = middle, Attachment1 = top, FaceCamera = true, Texture = Kit.SOFT, TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, Segments = 1, LightEmission = 1, LightInfluence = 0,
			Brightness = 3, Width0 = 0.16, Width1 = 0.5, Color = ColorSequence.new(look.Hot, look.Colour), Transparency = Kit.Fades(0, 0.35, 1, 1) }, handle)
	end


	Kit.Emitter("Out", middle, 0, false, { Texture = Kit.RING, LightEmission = 1, Brightness = 3, Color = ColorSequence.new(look.Hot, look.Colour), Size = Kit.Fades(0, 0.4, 1, 5.5), Transparency = Kit.Fades(0, 0.2, 1, 1),
		Lifetime = NumberRange.new(0.45), Speed = NumberRange.new(0), LockedToPart = true }):Emit(1)
	Kit.Emitter("Spray", middle, 0, false, { Texture = Blast.Textures.Spark, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(1.6), LightEmission = 1, Brightness = 4, Color = ColorSequence.new(look.Hot, look.Colour),
		Size = Kit.Fades(0, 0.24, 1, 0), Lifetime = NumberRange.new(0.25, 0.55), Speed = NumberRange.new(7, 16), SpreadAngle = Vector2.new(180, 180), Drag = 4 }):Emit(if low then 10 else 26)

	local mine: { Instance } = {}
	for _, thing in tool:GetDescendants() do
		if not before[thing] and before[thing.Parent :: Instance] then table.insert(mine, thing) end
	end
	local seen = true
	Base.Every(function(t)
		if tool.Parent ~= character or not handle.Parent then
			held[tool] = nil
			for _, thing in mine do thing:Destroy() end
			if top then top:Destroy() end
			return true
		end

		local near = Base.Far(handle.Position) < FAR and not (character and character:GetAttribute("GunADS"))
		if near ~= seen then
			seen = near
			for _, thing in mine do
				for _, one in { thing, table.unpack(thing:GetChildren()) } do
					if one:IsA("ParticleEmitter") then
						one.Enabled = near and one.Rate > 0
						if not near then one:Clear() end
					elseif one:IsA("Beam") or one:IsA("Light") then (one :: any).Enabled = near end
				end
			end
		end
		if not near then
			for _, wire in wires do wire.Wire:Off() end
			return false
		end
		for _, comet in comets do
			comet.A.CFrame, comet.B.CFrame = Glow.Round(comet.Orbit, comet.From, t)
		end
		light.Brightness = (1.5 + 0.5 * math.sin(t * 3)) * math.min(t * 3, 1)
		local step = math.floor(t * 12)
		for i, wire in wires do
			local rest = Kit.Chance(math.floor(t * 2.2) + i * 31)
			wire.Wire:Set(Kit.Jagged(wire.From, wire.To, 5, 0.2, step * 3 + i * 41), 0.035, 0.015, if rest > 0.3 then 0.8 else 0.25)
		end
		if top then top.Position = handle.Position + V(0, 220, 0) end
		if thread then thread.Width0 = 0.13 + 0.05 * math.sin(t * 2.4) end
		return false
	end)
end

return Glow
