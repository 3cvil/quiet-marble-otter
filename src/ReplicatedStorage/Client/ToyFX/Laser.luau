--!strict


local Base = require(script.Parent:WaitForChild("Base"))
local ToySums = require(script.Parent.Parent:WaitForChild("ToySums"))
local Blast, Kit = Base.Blast, Base.Kit

local Laser = {}
local V, rgb = Vector3.new, Color3.fromRGB
local RED, CORE, GLOW, MOLTEN = rgb(255, 46, 34), rgb(244, 252, 255), rgb(86, 176, 255), rgb(255, 116, 30)
local UP = 1100
local COOLS = 16

type Shot = { Point: Attachment, Top: Attachment, At: Vector3, To: Vector3, Began: number, Burning: boolean, Over: boolean }
local shot: Shot? = nil

local function Line(from: Attachment, to: Attachment, wide: number, colour: Color3, bright: number, picture: string?): Beam
	return Kit.Make("Beam", { Attachment0 = from, Attachment1 = to, FaceCamera = true, Segments = 1, LightEmission = 1, LightInfluence = 0, Brightness = bright, Color = ColorSequence.new(colour),
		Width0 = wide, Width1 = wide, Texture = picture or "", TextureMode = Enum.TextureMode.Stretch, TextureSpeed = 0, Enabled = false }, from)
end


local strips: { { Beam: Beam, Glow: Beam, A: Attachment, B: Attachment, Smoke: ParticleEmitter, At: number } } = {}
local cooling = false
local function Cool()
	if cooling then return end
	cooling = true
	Base.Every(function()
		local now = os.clock()
		for i = #strips, 1, -1 do
			local one = strips[i]
			local share = (now - one.At) / COOLS
			if share >= 1 then
				one.A:Destroy()
				one.B:Destroy()
				table.remove(strips, i)
				continue
			end
			local hot = (1 - share) ^ 2
			one.Beam.Color = ColorSequence.new(rgb(20, 14, 12):Lerp(if share < 0.12 then rgb(255, 232, 190):Lerp(MOLTEN, share / 0.12) else MOLTEN:Lerp(rgb(150, 24, 8), (share - 0.12) / 0.88), math.min(hot * 1.6, 1)))
			one.Beam.LightEmission = math.min(hot * 1.4, 1)
			one.Beam.Transparency = NumberSequence.new(math.clamp((share - 0.8) / 0.2, 0, 1))
			one.Glow.Transparency = NumberSequence.new(1 - 0.5 * hot)
			if share > 0.55 then one.Smoke.Enabled = false end
		end
		cooling = #strips > 0
		return not cooling
	end)
end
local function Strip(from: Vector3, to: Vector3, low: boolean)
	local along = to - from
	if not (1 < along.Magnitude) or math.abs(along.Unit.Y) > 0.6 then return end
	if #strips >= (if low then 26 else 70) then
		strips[1].A:Destroy()
		strips[1].B:Destroy()
		table.remove(strips, 1)
	end
	local flat = CFrame.fromMatrix(Vector3.zero, along.Unit, along.Unit:Cross(Vector3.yAxis).Unit)
	local a, b = Base.Point(from), Base.Point(to)
	a.CFrame, b.CFrame = flat + from + V(0, 0.22, 0) - along.Unit * 4.5, flat + to + V(0, 0.22, 0) + along.Unit * 4.5
	local beam = Line(a, b, 7 + math.random() * 3, MOLTEN, 2.6, Kit.SOFT)
	beam.FaceCamera, beam.Enabled, beam.ZOffset = false, true, 0.4
	local glow = Line(a, b, 15, MOLTEN, 1.2, Kit.SOFT)
	glow.FaceCamera, glow.Enabled, glow.ZOffset = false, true, 0.3
	local smoke = Blast.Puffs("Smoke", { Rate = if low then 1.5 else 3.5, Color = ColorSequence.new(rgb(74, 66, 60), rgb(120, 116, 112)), Size = Kit.Fades(0, 1, 1, 9), Transparency = Kit.Fades(0, 1, 0.1, 0.6, 1, 1),
		Lifetime = NumberRange.new(2, 4), Speed = NumberRange.new(3, 7), SpreadAngle = Vector2.new(16, 16), Acceleration = V(2, 1, 1), Enabled = true, EmissionDirection = Enum.NormalId.Back })
	smoke.Parent = a
	table.insert(strips, { Beam = beam, Glow = glow, A = a, B = b, Smoke = smoke, At = os.clock() })
	Cool()
end

function Laser.Start(spot: Vector3, began: number)
	Laser.Stop()
	if Base.Far(spot) > 4000 then return end
	local low = Base.Low()
	local point, top = Base.Point(spot), Base.Point(spot + V(0, UP, 0))
	local mine: Shot = { Point = point, Top = top, At = spot, To = spot, Began = began, Burning = false, Over = false }
	shot = mine
	local aim, aimGlow = Line(point, top, 0.16, RED, 4), Line(point, top, 1.8, RED, 1.2, Kit.SOFT)
	aim.Enabled, aimGlow.Enabled = true, true

	local core, skin, haze = Line(point, top, 0, CORE, 6), Line(point, top, 0, GLOW, 1.1, Kit.SOFT), Line(point, top, 0, GLOW, 0.7, Kit.SOFT)

	skin.LightEmission, haze.LightEmission = 0.35, 0.6
	haze.Transparency = NumberSequence.new(0.45)
	local streaks = Line(point, top, 0, rgb(120, 196, 255), 1.4, "rbxassetid://7151777167")
	streaks.TextureMode, streaks.TextureLength, streaks.TextureSpeed, streaks.Transparency = Enum.TextureMode.Static, 90, 5, NumberSequence.new(0.4)
	local ring = Kit.Flat("Ring", 1, Kit.RING, Enum.NormalId.Top, 3, Base.Holder())
	ring.Image.ImageColor3 = RED
	local motes = Kit.Emitter("Motes", point, 90, low, { Texture = Kit.SOFT, LightEmission = 1, Brightness = 4, Color = ColorSequence.new(GLOW, CORE), Size = Kit.Fades(0, 0, 0.4, 0.8, 1, 0.1), Lifetime = NumberRange.new(0.6, 0.9),
		Speed = NumberRange.new(26, 34), Shape = Enum.ParticleEmitterShape.Sphere, ShapeInOut = Enum.ParticleEmitterShapeInOut.Inward, SpreadAngle = Vector2.new(180, 180), Enabled = true })
	local melt = Kit.Emitter("Melt", point, 80, low, { Texture = Blast.Textures.Spark, LightEmission = 1, Brightness = 5, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(1.6), Color = ColorSequence.new(rgb(255, 240, 206), MOLTEN),
		Size = Kit.Fades(0, 0.7, 1, 0), Lifetime = NumberRange.new(0.5, 1.4), Speed = NumberRange.new(30, 95), SpreadAngle = Vector2.new(62, 62), Drag = 0.7, Acceleration = V(0, -80, 0) })
	local burst = Kit.Emitter("Burst", point, 26, false, { Texture = Kit.SOFT, LightEmission = 1, Brightness = 2.2, Color = ColorSequence.new(CORE, GLOW), Size = Kit.Fades(0, 6, 0.5, 14, 1, 9), Transparency = Kit.Fades(0, 0.75, 0.4, 0.6, 1, 1),
		Lifetime = NumberRange.new(0.14, 0.24), Speed = NumberRange.new(0), LockedToPart = true, ZOffset = 3 })
	local fire = Blast.Flames("Fire", 9)
	fire.Rate, fire.SpreadAngle, fire.Enabled = if low then 16 else 40, Vector2.new(50, 50), false
	fire.Parent = point
	local dust = Blast.Puffs("Dust", { Rate = if low then 12 else 30, Color = ColorSequence.new(rgb(120, 96, 78), rgb(96, 92, 90)), Size = Kit.Fades(0, 3, 1, 17), Transparency = Kit.Fades(0, 0.4, 1, 1), Lifetime = NumberRange.new(1, 2.4),
		Speed = NumberRange.new(16, 40), SpreadAngle = Vector2.new(85, 85), Drag = 2.4, Acceleration = V(1, 7, 1) })
	dust.Parent = point
	local light = Base.Light(point, RED, 40, 1)
	local charge = Base.Say(9125485274, point, { Loud = 0.5, Heard = 900, Near = 50, Loop = true, Speed = 0.7 })
	local roar: Sound? = nil
	local hum: Sound? = nil
	local strip = spot
	local ended: number? = nil
	local shaken = 0
	Base.Every(function(age, dt)
		local t = Base.Now() - began
		if (mine.Over or t > ToySums.LOCK + ToySums.BURN + 1.5) and not ended then
			ended = age
			for _, one in { motes, melt, burst, fire, dust, aim, aimGlow } :: { any } do one.Enabled = false end
			Base.Hush(charge, 0.3)
			if roar then Base.Hush(roar, 0.5) end
			if hum then Base.Hush(hum, 0.7) end
			ring.Part:Destroy()
		end
		mine.At = mine.At:Lerp(mine.To, 1 - math.exp(-dt * 11))
		local at = mine.At
		point.Position, top.Position = at, at + V(0, UP, 0)
		if ended then

			local left = math.max(1 - (age - ended) / 0.45, 0)
			if mine.Burning then core.Width0, core.Width1, skin.Width0, skin.Width1, haze.Width0, haze.Width1 = 3 * left ^ 2, 3 * left ^ 2, 24 * left ^ 2, 24 * left ^ 2, 74 * left, 74 * left end
			streaks.Enabled = false
			light.Brightness = 9 * left
			if left > 0 then return false end
			for _, one in { core, skin, haze } do one.Enabled = false end
			light.Enabled = false
			Base.Stop(point, 3)
			top:Destroy()
			return true
		end
		if t < ToySums.LOCK then
			local share = math.clamp(t / ToySums.LOCK, 0, 1)
			aim.Width0, aim.Width1 = 0.16 + 0.5 * share ^ 3, 0.16 + 0.5 * share ^ 3
			light.Brightness = 1 + 5 * share
			charge.PlaybackSpeed, charge.Volume = 0.7 + 1.5 * share ^ 2, 0.4 + 1.1 * share
			Kit.Lay(ring, CFrame.new(at + V(0, 0.2, 0)) * CFrame.Angles(0, t * 2, 0), 64 * (1 - share) + 9, 0.85)
			return false
		end
		if not mine.Burning then
			mine.Burning, strip = true, at
			aim.Enabled, aimGlow.Enabled, motes.Enabled = false, false, false
			for _, one in { core, skin, haze, streaks, melt, burst, fire, dust } :: { any } do one.Enabled = true end
			light.Color, light.Range = rgb(170, 214, 255), 60
			ring.Image.ImageColor3 = GLOW
			Kit.Show(ring, 0)
			local far = Base.Far(at)
			Blast.Flash(0.42 * math.clamp(1 - far / 500, 0, 1), rgb(220, 238, 255), 0.7)
			Base.Ring(CFrame.new(at + V(0, 0.4, 0)), 170, 0.8, rgb(206, 232, 255), 0.8)
			Base.Ring(CFrame.new(at + V(0, 0.8, 0)), 120, 1.4, rgb(206, 200, 190), 0.6, Kit.CLOUD_RING)
			Base.Hush(charge, 0.15)
			roar = Base.Say(75130957161939, point, { Loud = 2.3, Heard = 1500, Near = 60, Loop = true, Speed = 0.62 })
			hum = Base.Say(9119806932, point, { Loud = 2.2, Heard = 420, Near = 50, Loop = true })
			Base.Say(9043341776, at, { Loud = 2.2, Heard = 1600, Near = 80, Late = true })
			Blast.Shake(5 * math.max(1 - far / 380, 0))
		end

		local open = math.clamp((t - ToySums.LOCK) / 0.12, 0, 1)
		local breath = 1 + 0.1 * math.sin(t * 9)
		core.Width0, core.Width1 = 3 * open * breath, 3 * open * breath
		skin.Width0, skin.Width1 = 24 * open * breath, 24 * open * breath
		haze.Width0, haze.Width1 = 74 * open, 74 * open
		streaks.Width0, streaks.Width1 = 9 * open, 9 * open
		light.Brightness = 9 * open
		if (at - strip).Magnitude > 5 then
			Strip(strip, at, low)
			strip = at
		end
		if t - shaken > 0.3 then
			shaken = t
			Blast.Shake(1.5 * math.max(1 - Base.Far(at) / 190, 0))
		end
		return false
	end)
end
function Laser.Move(at: Vector3)
	if shot then shot.To = at end
end
function Laser.Stop()
	if shot then shot.Over = true end
	shot = nil
end

return Laser
