--!strict


local Players = game:GetService("Players")

local Base = require(script.Parent:WaitForChild("Base"))
local ToyHold = require(script.Parent.Parent:WaitForChild("ToyHold"))
local Blast, Kit = Base.Blast, Base.Kit

local Bolt = {}
local V, rgb = Vector3.new, Color3.fromRGB
local ICE, COLD = rgb(112, 176, 255), rgb(196, 224, 255)
local LIVES = 0.26
local SHAPES = 12
local HOLDS = 0.3



local function Crooked(a: Vector3, b: Vector3, halvings: number, rough: number, seed: number): { Vector3 }
	local points, push = { a, b }, (b - a).Magnitude * rough
	for level = 1, halvings do
		local finer = {}
		for i = 1, #points - 1 do
			local n = seed + level * 131 + i * 3
			finer[i * 2 - 1] = points[i]
			finer[i * 2] = (points[i] + points[i + 1]) / 2 + V(Kit.Chance(n) - 0.5, Kit.Chance(n + 1) - 0.5, Kit.Chance(n + 2) - 0.5) * 2 * push
		end
		finer[#points * 2 - 1] = b
		points, push = finer, push * 0.56
	end
	return points
end

local function Muzzle(character: Model?): (Vector3?, BasePart?)
	local tool = character and character:FindFirstChildOfClass("Tool")
	local handle = tool and tool:FindFirstChild("Handle")
	if not (handle and handle:IsA("BasePart")) then return nil, nil end
	local tip = handle:FindFirstChild("Muzzle", true)
	return if tip and tip:IsA("Attachment") then tip.WorldPosition else handle.Position + handle.CFrame.LookVector * 1.4, handle
end




type Spot = { Point: Attachment, Sparks: ParticleEmitter, Burst: ParticleEmitter, Smoke: ParticleEmitter, Light: PointLight }
local function Land(at: Vector3): Spot
	local point = Base.Point(at)
	return {
		Point = point,
		Sparks = Kit.Emitter("Sparks", point, 0, false, { Texture = Blast.Textures.Spark, LightEmission = 1, Brightness = 5, Orientation = Enum.ParticleOrientation.VelocityParallel, Squash = NumberSequence.new(2),
			Color = ColorSequence.new(rgb(236, 244, 255), ICE), Size = Kit.Fades(0, 0.3, 1, 0), Lifetime = NumberRange.new(0.25, 0.6), Speed = NumberRange.new(18, 52), SpreadAngle = Vector2.new(80, 80),
			Drag = 1.2, Acceleration = V(0, -60, 0) }),
		Burst = Kit.Emitter("Burst", point, 0, false, { Texture = Kit.SOFT, LightEmission = 1, Brightness = 2.4, Color = ColorSequence.new(COLD, ICE), Size = Kit.Fades(0, 1.6, 0.3, 3.4, 1, 2.4),
			Transparency = Kit.Fades(0, 0.5, 1, 1), Lifetime = NumberRange.new(0.26), Speed = NumberRange.new(0) }),
		Smoke = Base.Smoke("Smoke", point, { Color = ColorSequence.new(rgb(70, 72, 78)), LightInfluence = 1, Size = Kit.Fades(0, 0.8, 1, 5), Transparency = Kit.Fades(0, 0.6, 1, 1),
			Lifetime = NumberRange.new(0.8, 1.5), Speed = NumberRange.new(2, 6), SpreadAngle = Vector2.new(50, 50), Acceleration = V(1, 4, 0) }),
		Light = Base.Light(point, ICE, 34, 0),
	}
end


local function Line(a: Vector3, b: Vector3, wide: number, forks: number, after: number, low: boolean)
	local long = (b - a).Magnitude
	if not (1 < long) then return end
	local halvings = if low or long < 25 then 4 else 5
	local main, free = Base.Wire(2 ^ halvings, ICE, true)
	local sides, frees = {}, { free }
	for i = 1, forks do
		local wire, off = Base.Wire(if i == 1 then 16 else 8, ICE, false)
		sides[i] = wire
		table.insert(frees, off)
	end
	wide *= math.max(1, Base.Far((a + b) / 2) / 90)
	local seed = math.random(1, 9999)
	Base.Every(function(t)
		t -= after
		if t < 0 then return false end
		if t > LIVES then
			for _, off in frees do off() end
			return true
		end
		local left = (1 - t / LIVES) ^ 1.7
		local shape = seed + math.floor(t * SHAPES) * 57
		local points = Crooked(a, b, halvings, 0.085, shape)
		main:Set(points, wide * (0.4 + 0.6 * left), wide * 0.7 * (0.4 + 0.6 * left), left, t / 0.05)
		local last = points
		for i, side in sides do
			if i == 1 then
				side:Set(Crooked(a, b, 4, 0.12, shape + 900), wide * 0.35, wide * 0.25, left * 0.7, t / 0.05)
				continue
			end
			local off = if i % 3 == 0 then last else points
			local n = 2 + math.floor(Kit.Chance(shape + i * 31) * (#off - 3))
			local from = off[n]
			local out = V(Kit.Chance(shape + i * 7) - 0.5, Kit.Chance(shape + i * 19) - 0.4, Kit.Chance(shape + i * 29) - 0.5) * long * 0.4 + (b - a) * 0.16
			if off == last then out *= 0.5 end
			last = Crooked(from, from + out, 3, 0.13, shape + i * 77)
			side:Set(last, wide * (if off == points then 0.5 else 0.3), 0.02, left * 0.85, math.max(t - 0.02, 0) / 0.05)
		end
		return false
	end)
end


local crawling: { [Model]: { Left: number } } = {}
local CRAWL = 0.9
local function Crawl(body: Model, low: boolean)
	local mine = crawling[body]
	if mine then mine.Left = CRAWL return end
	local parts = {}
	for _, part in body:GetChildren() do
		if part:IsA("BasePart") and part.Name ~= "HumanoidRootPart" then table.insert(parts, part) end
	end
	if #parts < 2 then return end
	local new = { Left = CRAWL }
	crawling[body] = new
	local arcs, frees = {}, {}
	for i = 1, if low then 2 else 4 do arcs[i], frees[i] = Base.Wire(5, ICE, not low) end
	Base.Every(function(t, dt)
		new.Left -= dt
		if new.Left <= 0 or not body.Parent then
			for _, free in frees do free() end
			crawling[body] = nil
			return true
		end
		local step = math.floor(t * 12)
		for i, arc in arcs do
			local a = parts[1 + math.floor(Kit.Chance(step * 3 + i * 7) * #parts)] :: BasePart
			local b = parts[1 + math.floor(Kit.Chance(step * 5 + i * 11) * #parts)] :: BasePart
			local from = a.CFrame * (a.Size * 0.6 * V(Kit.Chance(step + i) - 0.5, Kit.Chance(step + i * 2) - 0.5, Kit.Chance(step + i * 3) - 0.5) * 2)
			local to = b.CFrame * (b.Size * 0.6 * V(Kit.Chance(step + i * 4) - 0.5, Kit.Chance(step + i * 5) - 0.5, Kit.Chance(step + i * 6) - 0.5) * 2)
			if (from - to).Magnitude < 0.3 then arc:Off() continue end
			arc:Set(Kit.Jagged(from, to, 5, 0.2, step * 13 + i), 0.1, 0.05, new.Left / CRAWL)
		end
		return false
	end)
end



type Stream = { Left: number, Spots: { Spot }, Used: number, Bolts: number, Thunder: number }
local streams: { [Model]: Stream } = {}
local function Hold(character: Model, tip: Vector3, handle: BasePart, low: boolean): Stream
	local new: Stream = { Left = HOLDS, Spots = {}, Used = 0, Bolts = 0, Thunder = 0 }
	streams[character] = new
	local point = Base.Point(tip)
	local light = Base.Light(point, ICE, 14, 0)
	local hum = Base.Say(9114246318, handle, { Loud = 0.8, Heard = 160, Near = 10, Loop = true, Speed = 1.4, Skip = 0.72 })
	local arcs, frees = {}, {}
	for i = 1, if low then 1 else 3 do arcs[i], frees[i] = Base.Wire(5, ICE, not low) end
	Base.Every(function(t, dt)
		new.Left -= dt
		new.Thunder -= dt
		local at = Muzzle(character)
		if new.Left <= 0 or not at or not handle.Parent then
			streams[character] = nil
			for _, free in frees do free() end
			Base.Hush(hum, 0.08)
			Base.Stop(point, 0.1)
			for _, spot in new.Spots do Base.Stop(spot.Point, 1.6) end
			return true
		end
		local full = math.min(t / 0.12, 1) * math.clamp(new.Left / (HOLDS * 0.5), 0, 1)
		point.Position, light.Brightness = at, 3.5 * full
		for i, spot in new.Spots do spot.Light.Brightness = if i <= new.Used then (if i == 1 then 8 else 5) * full else 0 end
		local step = math.floor(t * 11)
		for i, arc in arcs do
			local a = handle.Position + handle.CFrame:VectorToWorldSpace(V(Kit.Chance(step + i * 5) - 0.5, Kit.Chance(step + i * 9) - 0.5, (Kit.Chance(step + i * 13) - 0.2) * 2)) * 1.4
			local b = at + V(Kit.Chance(step + i * 3) - 0.5, Kit.Chance(step + i * 17) - 0.5, Kit.Chance(step + i * 23) - 0.5) * 1.8
			arc:Set(Kit.Jagged(a, b, 5, 0.18, step * 3 + i * 41), 0.07, 0.02, 0.8 * full)
		end
		return false
	end)
	return new
end


function Bolt.Strike(character: Model?, from: Vector3, path: { Vector3 }, bodies: { Model })
	local first = path[1]
	if not first or not character or math.min(Base.Far(from), Base.Far(first)) > 1500 then return end
	local low, tip, handle = Base.Low(), Muzzle(character)
	if not tip or not handle then return end
	local stream = streams[character]
	local fresh = stream == nil
	if not stream then stream = Hold(character, tip, handle, low) end
	stream.Left, stream.Used = HOLDS, #path
	stream.Bolts += 1
	local last = tip
	for i, at in path do
		Line(last, at, if i == 1 then 0.2 else 0.15, if low then 1 elseif i == 1 then 4 else 2, 0, low)
		local spot = stream.Spots[i]
		if not spot then
			spot = Land(at)
			stream.Spots[i] = spot
		end
		spot.Point.Position = at
		spot.Sparks:Emit(if low then 2 elseif i == 1 then 6 else 4)
		spot.Burst:Emit(1)
		if i == 1 and stream.Bolts % 2 == 1 then spot.Smoke:Emit(1) end
		last = at
	end
	for _, body in bodies do Crawl(body, low) end
	ToyHold.Jolt(character, 0.5)
	local far = Base.Far(first)
	local mine = character == Players.LocalPlayer.Character
	Blast.Shake((if fresh then 1.6 else 0.5) * math.max(1 - far / 120, if mine then 0.5 else 0))
	Base.Say(9114249288, first, { Loud = 1, Heard = 220, Near = 16, Lasts = 0.35, Speed = 0.94 + 0.05 * (stream.Bolts * 2 % 5) })
	if stream.Thunder <= 0 then
		stream.Thunder = 1.6
		Base.Say(9126099928, first, { Loud = if fresh then 2 else 1.2, Heard = 1700, Near = 50, Skip = 0.62, Late = true, Lasts = 2 })
	end
end

return Bolt
