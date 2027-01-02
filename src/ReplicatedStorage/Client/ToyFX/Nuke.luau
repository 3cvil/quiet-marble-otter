--!strict






local Workspace = game:GetService("Workspace")

local Base = require(script.Parent:WaitForChild("Base"))
local SkyOver = require(script.Parent.Parent:WaitForChild("SkyOver"))
local StrikeSums = require(script.Parent.Parent:WaitForChild("StrikeSums"))
local ToySums = require(script.Parent.Parent:WaitForChild("ToySums"))
local Radio = require(script.Parent:WaitForChild("Radio"))
local Siren = require(script.Parent:WaitForChild("Siren"))
local Words = require(script.Parent:WaitForChild("Words"))
local Blast, BlastSums, Kit = Base.Blast, Base.BlastSums, Base.Kit

local Nuke = {}
local V, rgb = Vector3.new, Color3.fromRGB
local RED = rgb(224, 62, 48)


local FLASH = { Brightness = 4, Sun = rgb(255, 236, 200), Ambient = rgb(214, 200, 176), OutdoorAmbient = rgb(236, 220, 192), Atmosphere = rgb(255, 232, 196), Decay = rgb(240, 180, 120),
	Density = 0.32, Haze = 2.4, Glare = 1, Tint = rgb(255, 246, 230), Saturation = -0.2, Contrast = 0.1, Clock = nil, Cover = 0.4, Thick = 0.6, Cloud = rgb(255, 226, 190), Bloom = 0.9, Rays = 0 }
local DOOM = { Brightness = 1.1, Sun = rgb(255, 150, 84), Ambient = rgb(104, 82, 68), OutdoorAmbient = rgb(122, 94, 76), Atmosphere = rgb(150, 98, 66), Decay = rgb(98, 52, 32),
	Density = 0.42, Haze = 6, Glare = 0.3, Tint = rgb(255, 232, 210), Saturation = -0.22, Contrast = 0.12, Clock = nil, Cover = 0.95, Thick = 0.95, Cloud = rgb(92, 68, 56), Bloom = 0.35, Rays = 0 }

local function Mix(a: any, b: any, share: number): any
	local look = {}
	for key, value in a do
		local other = b[key]
		look[key] = if other == nil then value elseif typeof(value) == "Color3" then value:Lerp(other, share) elseif type(value) == "number" then value + (other - value) * share else value
	end
	return look
end

type Going = { Began: number, Over: boolean, Off: number?, Flashes: { number } }
local current: Going? = nil





local RISE, TOP, ON, ABOVE = 9, 560, 48, 420
local STANDS, THINS = 60, 22
local function Climb(t: number): number return TOP * (1 - math.exp(-t / RISE)) + ABOVE * (1 - math.exp(-t / ON)) + StrikeSums.BURST end


local HEAT = { { 0, rgb(255, 228, 176) }, { 1.6, rgb(255, 176, 96) }, { 4.2, rgb(168, 92, 58) }, { 9, rgb(112, 88, 76) }, { 40, rgb(124, 116, 110) } }
local function Heat(t: number): Color3
	for i = 2, #HEAT do
		local a: any, b: any = HEAT[i - 1], HEAT[i]
		if t < b[1] then return a[2]:Lerp(b[2], (t - a[1]) / (b[1] - a[1])) end
	end
	return HEAT[#HEAT][2] :: Color3
end


local function Cloud(spot: Vector3, mine: Going, few: number)
	local low = Base.Low()
	local puffs: { any } = {}
	local some = if low then 0.3 else 0.55




	local function Puff(shade: number, lit: boolean, rate: number, where: (number, number, number, number) -> (Vector3, number, number))
		local point = Base.Point(spot)
		local puff = Base.Smoke("Puff", point, { Rate = rate, LightInfluence = 0.5, LightEmission = 0.1, Brightness = 1.3, LockedToPart = true,
			Size = NumberSequence.new(60), Transparency = Kit.Fades(0, 1, 0.16, 0.1, 0.6, 0.14, 1, 1), Lifetime = NumberRange.new(5, 7), Enabled = true, Speed = NumberRange.new(0),
			Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-6, 6) })
		puff:Emit(if low then 1 else 3)

		local glow: ParticleEmitter? = nil
		if lit then
			glow = Base.Smoke("Lit", point, { Rate = 0.9, LightInfluence = 0, LightEmission = 0.7, Brightness = 1.5, Color = ColorSequence.new(rgb(255, 140, 54), rgb(196, 58, 20)), Size = Kit.Fades(0, 50, 1, 110),
				Transparency = Kit.Fades(0, 1, 0.3, 0.62, 1, 1), Lifetime = NumberRange.new(2, 3), Speed = NumberRange.new(0), LockedToPart = true, Enabled = true, ZOffset = 6,
				Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-10, 10) })
		end
		table.insert(puffs, { Point = point, Puff = puff, Glow = glow, Shade = shade * (0.84 + 0.32 * math.random()), Where = where })
	end

	local round = math.max(math.floor((if low then 9 else 15) * few), 7)
	for i = 1, round do
		for n = 1, 2 do
			local turn, start = (i + n * 0.5) / round * math.pi * 2, n * math.pi + i * 1.7
			local way = V(math.cos(turn), 0, math.sin(turn))
			Puff(1, n == 1, some, function(t, up, wide, fat)
				local angle = start - 9 * (1 - math.exp(-t / 9)) - t * 0.14
				return way * (wide + math.cos(angle) * fat) + V(0, up + math.sin(angle) * fat * 0.8, 0), fat * 1.9, 0.86 + 0.3 * math.sin(angle)
			end)
		end
	end

	for i = 0, if low or few < 1 then 4 else 7 do
		local way = if i == 0 then Vector3.zero else V(math.cos(i * 0.9), 0, math.sin(i * 0.9))
		Puff(1.1, false, some, function(_, up, wide, fat) return way * wide * 0.52 + V(0, up + fat * (if i == 0 then 1 else 0.72), 0), fat * 2.2, 1.12 end)
	end

	local levels = math.max(math.floor((if low then 7 else 11) * few), 5)
	for i = 1, levels do
		local share = (i - 0.6) / levels
		local lean = V(math.sin(i * 2.4), 0, math.cos(i * 2.4))
		Puff(0.8, i % 3 == 1, if low then 0.6 else some, function(t, up, _, fat)
			local thick = 34 + 44 * (1 - math.exp(-t / 5)) + 44 * (1 - math.exp(-t / 40))
			local bulge = 1 + 1.1 * (1 - share) ^ 5 + 0.7 * share ^ 4
			local risen = math.clamp((t - 0.8) / 7, 0, 1)
			risen = risen * risen * (3 - 2 * risen)
			local out = (1 - risen) * (30 + 60 * (1 - math.exp(-t)))
			local high = (up - fat * 0.4) * risen
			local size = math.max(thick * 1.55 * (bulge + (1 - bulge) * (1 - risen)), high / levels * 1.8)
			return lean * (thick * 0.16 + out) + V(0, 12 + high * share, 0), size, 0.8 + 0.2 * share
		end)
	end
	local foot = Base.Point(spot + V(0, 10, 0))

	local stem = Base.Smoke("Stem", foot, { Rate = (if low then 4 else 9) * few, LightInfluence = 0.6, LightEmission = 0.1, Brightness = 1.2, Color = ColorSequence.new({ ColorSequenceKeypoint.new(0, rgb(170, 96, 58)), ColorSequenceKeypoint.new(0.2, rgb(112, 82, 66)),
		ColorSequenceKeypoint.new(1, rgb(116, 104, 96)) }), Size = Kit.Fades(0, 60, 0.4, 84, 1, 120), Transparency = Kit.Fades(0, 1, 0.08, 0.2, 0.7, 0.4, 1, 1), Lifetime = NumberRange.new(6, 8), Speed = NumberRange.new(48, 60),
		SpreadAngle = Vector2.new(5, 5), Drag = 0.12, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-14, 14), Enabled = false })
	Base.After(3, function() stem.Enabled = not mine.Over end)

	for i, at in { 0.9, 2.2, 4.2 } do
		Base.After(at, function()
			local ring = Kit.Flat("Collar", 1, Kit.CLOUD_RING, Enum.NormalId.Bottom, 1.4, Base.Holder())
			ring.Image.ImageColor3 = rgb(244, 238, 230)
			local y = StrikeSums.BURST + i * 90
			Base.Every(function(t)
				if t > 5 then ring.Part:Destroy() return true end
				Kit.Lay(ring, CFrame.new(spot + V(0, y + t * 14, 0)), 240 + 520 * (1 - math.exp(-t * 0.8)), 0.65 * math.min(t * 4, 1) * (1 - t / 5) ^ 1.3)
				return false
			end)
		end)
	end
	local look = 0
	Base.Every(function(t)
		if t > STANDS or mine.Over then
			for _, one in puffs do Base.Stop(one.Point, 1) end
			Base.Stop(foot, 12)
			return true
		end
		local up = Climb(t)
		local wide = 52 + 118 * (1 - math.exp(-t / 7)) + 90 * (1 - math.exp(-t / 50))
		local fat = 40 + 62 * (1 - math.exp(-t / 6)) + 34 * (1 - math.exp(-t / 50))
		if t > 45 then stem.Enabled = false end
		local fresh = t >= look
		if fresh then look = t + (if t < 20 then 0.4 else 1) end

		local thin = math.clamp((t - STANDS + THINS) / THINS, 0, 1)
		local clear = if thin > 0 then Kit.Fades(0, 1, 0.16, 0.1 + 0.8 * thin, 0.6, 0.14 + 0.8 * thin, 1, 1) else nil
		local heat = Heat(t)
		for _, one in puffs do
			local at, size, shade = one.Where(t, up, wide, fat)
			one.Point.Position = spot + at + V(t * 1.1, 0, t * 0.5)
			if one.Glow and t > 8 then one.Glow.Enabled = false end
			if not fresh then continue end
			shade *= one.Shade
			one.Puff.Size, one.Puff.Color = NumberSequence.new(size), ColorSequence.new(Color3.new(math.min(heat.R * shade, 1), math.min(heat.G * shade ^ 1.25, 1), math.min(heat.B * shade ^ 1.4, 1)))
			if clear then one.Puff.Transparency = clear end
			if t > STANDS - 5 then one.Puff.Enabled = false end
		end
		return false
	end)
end



local function Front(spot: Vector3, mine: Going, few: number)
	local low = Base.Low()
	local round = math.max(math.floor((if low then 12 else 26) * few), 10)
	local walls: { any } = {}
	for i = 1, round do
		local turn = i / round * math.pi * 2
		local way = V(math.cos(turn), 0, math.sin(turn))
		local point = Base.Point(spot)
		point.CFrame = CFrame.lookAlong(spot, -way) * CFrame.Angles(math.pi / 2, 0, 0)
		local dust = Blast.Puffs("Wall", { Rate = if low then 7 else 11, Color = ColorSequence.new(rgb(202, 178, 148), rgb(136, 122, 110)), Size = Kit.Fades(0, 22, 0.4, 52, 1, 84), Transparency = Kit.Fades(0, 0.75, 0.1, 0.28, 0.5, 0.55, 1, 1),
			Lifetime = NumberRange.new(1.6, 3), Speed = NumberRange.new(8, 30), SpreadAngle = Vector2.new(35, 35), Drag = 1, Acceleration = V(0, 9, 0), Enabled = true, LightInfluence = 0.7 })
		dust.Parent = point
		walls[i] = { Point = point, Way = way, Dust = dust, Y = spot.Y, Ray = 0 }
	end
	local bright = Kit.Flat("Front", 1, Kit.RING, Enum.NormalId.Top, 2.4, Base.Holder())
	bright.Image.ImageColor3 = rgb(255, 232, 200)
	local passed = false
	local most = ToySums.THROWS * 1.5
	Base.Every(function(t)
		local far = t * ToySums.FRONT
		if far > most or mine.Over then
			for _, wall in walls do Base.Stop(wall.Point, 3.2) end
			bright.Part:Destroy()
			return true
		end
		for i, wall in walls do
			local at = spot + wall.Way * far
			if t >= wall.Ray then
				wall.Ray = t + 0.12 + i * 0.002
				local floor = Base.Under(V(at.X, spot.Y + 120, at.Z), 300)
				if floor then wall.Y = floor.Position.Y end
			end
			local was = wall.Point.Position.Y
			wall.Point.Position = V(at.X, was + (wall.Y + 9 - was) * 0.25, at.Z)
			if far > most * 0.75 then wall.Dust.Enabled = false end
		end
		Kit.Lay(bright, CFrame.new(spot + V(0, 5, 0)), far * 2.15, 0.6 * (1 - far / most))
		if not passed and far >= Base.Far(spot) then
			passed = true
			local near = math.clamp(1 - Base.Far(spot) / most, 0, 1)
			Blast.Shake(3 + 5 * near)
			Base.Punch(16 * near, 1.4)

			local eye = Base.Point(Base.Eye())
			local away = (Base.Eye() - spot) * V(1, 0, 1)
			if away.Magnitude > 1 then eye.CFrame = CFrame.lookAlong(Base.Eye() - away.Unit * 26, away.Unit) * CFrame.Angles(-math.pi / 2, 0, 0) end
			Blast.Puffs("Grit", { Color = ColorSequence.new(rgb(190, 168, 142)), Size = Kit.Fades(0, 8, 1, 26), Transparency = Kit.Fades(0, 0.6, 1, 1), Lifetime = NumberRange.new(0.5, 1.2), Speed = NumberRange.new(60, 130),
				SpreadAngle = Vector2.new(24, 24), Drag = 1 }).Parent = eye
			;(eye:FindFirstChild("Grit") :: ParticleEmitter):Emit(math.floor((if low then 8 else 26) * near))
			Base.Stop(eye, 2)
		end
		return false
	end)
end




local function Swell(id: number, loud: number, speed: number, up: number, stays: number, down: number, mine: Going)
	local sound = Base.Say(id, nil, { Loud = 0.01, Speed = speed, Loop = true })
	Base.Every(function(t)
		if mine.Over or t > up + stays + down then
			Base.Hush(sound, if mine.Over then 2 else 0.1)
			return true
		end
		sound.Volume = loud * math.min(t / up, 1) * (1 - math.clamp((t - up - stays) / down, 0, 1))
		return false
	end)
end


local function Noise(spot: Vector3, mine: Going, first: boolean)
	local far = Base.Far(spot)
	local near = math.clamp(1.12 - far / 2600, 0.3, 1)
	local function At(seconds: number, run: () -> ())
		Base.After(ToySums.FrontAt(far) + seconds, function() if not mine.Over then run() end end)
	end
	At(0, function()
		if near > 0.5 then Base.Say(4961088919, nil, { Loud = 1.7 * near, Speed = 1.15, Lasts = 3.5 }) end
		Base.Say(9113077473, nil, { Loud = 0.6 + 1.4 * near, Speed = 0.7, Lasts = 5 })
		Base.Say(9125484743, nil, { Loud = 2.4 * near, Speed = 0.62, Lasts = 8.5 })
		if near > 0.75 then Base.Say(9118763679, nil, { Loud = 0.5 * near, Lasts = 6 }) end
	end)
	At(0.6, function() Base.Say(9043341958, nil, { Loud = 0.8 + 1.2 * near, Speed = 0.85, Lasts = 10 }) end)
	if not first then return end
	At(1.3, function() Base.Say(9113220485, nil, { Loud = 1.3 * near, Speed = 0.75, Lasts = 15.5 }) end)
	At(1.8, function() Swell(9112777512, 1.5 * near, 0.55, 2, 22, 42, mine) end)
	At(5.5, function() Swell(9125742262, 0.9 * near, 0.8, 4, 9, 15, mine) end)
	At(30, function() Swell(9114625552, 0.3, 0.9, 10, 24, 24, mine) end)
	for i, seconds in { 3.5, 7.5, 13 } do At(seconds, function() Blast.Shake((1.6 - 0.35 * i) * near) end) end
end




local function Ash(mine: Going, lasts: number)
	local low = Base.Low()
	local point = Base.Point(Base.Eye())
	local ash = Kit.Emitter("Ash", point, 60, low, { Texture = Kit.SOFT, LightInfluence = 0.8, Color = ColorSequence.new(rgb(196, 186, 178), rgb(120, 112, 108)), Size = Kit.Fades(0, 0, 0.1, 0.16, 1, 0.12), Transparency = Kit.Fades(0, 0.15, 0.8, 0.3, 1, 1),
		Lifetime = NumberRange.new(5, 8), Speed = NumberRange.new(0, 1), SpreadAngle = Vector2.new(180, 180), Acceleration = V(0.6, -0.9, 0.3), Drag = 0.4, Rotation = NumberRange.new(0, 360), RotSpeed = NumberRange.new(-60, 60) })
	local parts = Kit.Part("AshBox", V(90, 1, 90), Workspace)
	ash.Parent = parts
	ash.EmissionDirection = Enum.NormalId.Bottom
	point:Destroy()
	Base.Every(function(t)
		parts.Position = Base.Eye() + V(0, 24, 0)
		ash.Enabled = t > 5 and t < lasts * 0.75
		if t > lasts or mine.Over then
			Base.Stop(parts, 8)
			return true
		end
		return false
	end)
end


local function Sky(spot: Vector3, mine: Going, lasts: number)
	local near = math.clamp(1.15 - Base.Far(spot) / 3800, 0.25, 1)
	Base.Every(function(t)
		if t > lasts or mine.Over then
			SkyOver.Clear()
			return true
		end
		local flash, doom = 0, 0
		for i, went in mine.Flashes do
			local since = os.clock() - went
			flash = math.max(flash, near * (if i == 1 then 1 else 0.45) * math.min(since / (if i == 1 then 0.12 else 0.4), 1) * math.exp(-math.max(since - 0.12, 0) / 1.5))
			doom = math.max(doom, ToySums.Doom(since))
		end
		SkyOver.Put(Mix(DOOM, FLASH, flash), math.max(flash, doom), nil, 0.7 * doom)
		return false
	end)
end

local function Go(ground: Vector3, mine: Going, bombs: number)
	local few = if bombs == 1 then 1 elseif bombs == 2 then 0.75 else 0.6
	table.insert(mine.Flashes, os.clock())
	if #mine.Flashes == 1 then
		local lasts = ToySums.AFTER + (bombs - 1) * StrikeSums.EVERY
		Words.Off()
		Sky(ground, mine, lasts)
		Ash(mine, lasts)
	end
	Blast.Play(ground + V(0, StrikeSums.BURST, 0), "Nuke", { Clean = true })
	Cloud(ground, mine, few)
	Front(ground, mine, few)
	Noise(ground, mine, #mine.Flashes == 1)
end



local PUFF = 22

local LINES = { V(-11.5, -2, 27), V(11.5, -2, 27), V(-11.5, -2, 27 + PUFF / 2), V(11.5, -2, 27 + PUFF / 2) }
local FLYBY, LOUDEST = 84409624659763, 3
local GONE = 3600

local function Bomber(spot: Vector3, way: Vector3, bombs: number, began: number, mine: Going)
	local low = Base.Low()
	local plane: Model? = nil
	local lines = {}
	for i, off in LINES do
		local a, b = Base.Point(spot), Base.Point(spot)

		local trail = Kit.Make("Trail", { Attachment0 = a, Attachment1 = b, Lifetime = if low then 8 else 15, MinLength = 6, LightInfluence = 0.4, LightEmission = 0.35, FaceCamera = true, Enabled = false, Texture = Kit.SMOKE, TextureMode = Enum.TextureMode.Wrap, TextureLength = PUFF,
			Color = ColorSequence.new(rgb(250, 251, 253)), Transparency = Kit.Fades(0, 1, 0.01, 0.1, 0.4, 0.35, 0.8, 0.75, 1, 1), WidthScale = Kit.Fades(0, 0.12, 0.12, 0.42, 0.5, 0.8, 1, 1) }, a)
		lines[i] = { Off = off, A = a, B = b, Trail = trail }
	end
	local shown, sounded = 0, false
	local _, last = StrikeSums.Nuke(bombs, bombs, way)
	Base.Every(function()
		local t = Base.Now() - began
		local dish = StrikeSums.Bomber(spot, way, bombs, t, mine.Off)
		if mine.Over or t > last + 25 or ((mine.Off or t > StrikeSums.GOES) and (dish.At - spot).Magnitude > GONE) then
			if plane then plane:Destroy() end
			for _, line in lines do
				Base.Stop(line.A, 16)
				Base.Stop(line.B, 16)
			end
			return true
		end
		if not plane then plane = Base.Piece("Bomber") end
		local stands = CFrame.lookAlong(dish.At, dish.Look, dish.Up)
		if plane then plane:PivotTo(stands) end
		shown += 1
		for _, line in lines do
			local at = stands * line.Off
			line.A.Position, line.B.Position = at - V(0, 17, 0), at + V(0, 17, 0)
			if shown == 2 and plane then
				line.Trail:Clear()
				line.Trail.Enabled = true
			end
		end

		if not sounded then
			local over = (Base.Eye() - dish.At):Dot(way) / 110
			local far = (Base.Eye() - dish.At - way * over * 110).Magnitude
			local left = over + BlastSums.Delay(far) - LOUDEST / 0.5
			if left <= 0 and over > -6 then
				sounded = true
				Base.Say(FLYBY, nil, { Loud = 1.1 * math.clamp(1.2 - far / 2600, 0.2, 1), Speed = 0.5, Skip = math.max(-left, 0) * 0.5, Lasts = 14 })
			end
		end
		return false
	end)
end

local function Falling(i: number, ground: Vector3, spot: Vector3, way: Vector3, bombs: number, began: number, mine: Going)
	local _, goes, drops = StrikeSums.Nuke(i, bombs, way)
	local thing: Model? = nil
	local whistled = false
	Base.Every(function()
		local t = Base.Now() - began
		if mine.Over or mine.Off or t >= goes then
			if thing then thing:Destroy() end
			if not mine.Over and not mine.Off then Go(ground, mine, bombs) end
			return true
		end
		if t < drops then return false end
		thing = thing or Base.Piece("Casing")
		local dish = StrikeSums.Falling(i, spot, way, bombs, ground.Y - spot.Y + StrikeSums.BURST, t)
		if thing then thing:PivotTo(CFrame.lookAlong(dish.At, dish.Look, dish.Up)) end
		if not whistled and t > goes - 5 then
			whistled = true
			Base.Say(116150406781332, nil, { Loud = 0.9 * math.clamp(1.2 - Base.Far(dish.At) / 2400, 0.15, 1), Speed = 0.72, Lasts = goes - t })
		end
		return false
	end)
end




function Nuke.Count(spot: Vector3, way: Vector3, began: number, bombs: number)
	Nuke.Off()
	local mine: Going = { Began = began, Over = false, Off = nil, Flashes = {} }
	current = mine

	local _, last = StrikeSums.Nuke(bombs, bombs, way)
	for speed, loud in { [1] = 0.4, [0.94] = 0.15 } do
		Siren.Run(speed, function()
			local t = Base.Now() - began
			if mine.Over or mine.Off or t > last + ToySums.WAILS then return nil end
			return if t < StrikeSums.GOES then loud else loud * 0.7
		end)
	end
	Radio.Talk(StrikeSums.NukeTalk(bombs), began)
	Bomber(spot, way, bombs, began, mine)
	local rings = {}
	for i = 1, bombs do
		local off, goes = StrikeSums.Nuke(i, bombs, way)
		local at = spot + off
		local floor = Base.Under(at + V(0, 6, 0), 40)
		local ground = V(at.X, if floor then floor.Position.Y else spot.Y, at.Z)
		Falling(i, ground, spot, way, bombs, began, mine)
		local ring = Kit.Flat("Aim", 1, Kit.RING, Enum.NormalId.Top, 2.4, Base.Holder())
		ring.Image.ImageColor3 = RED
		rings[i] = { Ring = ring, At = ground, Goes = goes }
	end
	Base.Every(function(age)
		local t = Base.Now() - began
		local left = StrikeSums.GOES - t
		if left <= 0 or mine.Over or mine.Off then
			for _, one in rings do one.Ring.Part:Destroy() end
			return true
		end
		for _, one in rings do Kit.Lay(one.Ring, CFrame.new(one.At + V(0, 0.6, 0)) * CFrame.Angles(0, age * 0.5, 0), 60 + (one.Goes - t) * 12, 0.7) end
		return false
	end)
end

function Nuke.Off(home: boolean?)
	local mine = current
	if not mine then return end
	if home and #mine.Flashes == 0 then
		mine.Off = mine.Off or Base.Now() - mine.Began
		Radio.Stop("CalledOff")
		Words.Say("CALLED OFF", rgb(236, 240, 244))
		Base.After(2.5, function() if current == mine then Words.Off() end end)
		return
	end
	mine.Over = true
	current = nil
	Radio.Stop()
	Words.Off()
end

return Nuke
