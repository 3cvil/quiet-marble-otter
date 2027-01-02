



local Shot = {}

Shot.LENGTH = 8.45
Shot.SHOTS = { 1.00, 1.45, 2.15, 2.55, 2.92, 3.27 }
Shot.BITES = { { -8, 4.42 }, { 26, 3.95 }, { -38, 4 }, { 4, 4.22 }, { 62, 4.3 }, { -72, 4.2 } }
Shot.AIM, Shot.AIMED = 1.60, 2.02
Shot.LEAN, Shot.LAND = 3.40, 5.50
Shot.BREAK = 3.90
Shot.COVER = 5.49
Shot.HINGE = Vector3.new(0, 3.9, 0.9)
local SHOTS, LEAN, LAND, COVER = Shot.SHOTS, Shot.LEAN, Shot.LAND, Shot.COVER

local function X(t: number, a: number, b: number): number return math.clamp((t - a) / (b - a), 0, 1) end
local function S(t: number, a: number, b: number): number
	local x = X(t, a, b)
	return x * x * x * (x * (6 * x - 15) + 10)
end


function Shot.Next(t: number, dt: number): number
	local after = t + math.min(dt, 0.1)
	if t < COVER and after > COVER then after = COVER end
	return math.min(after, Shot.LENGTH)
end

function Shot.Hits(t: number): number
	local stage = 0
	for i, shot in SHOTS do
		if t >= shot then stage = i end
	end
	return stage
end


function Shot.Angle(t: number): number
	return 90 * (math.cosh(3.4 * X(t, LEAN, LAND)) - 1) / (math.cosh(3.4) - 1)
end

function Shot.Fall(t: number): CFrame
	local drop, after = X(t, LAND, LAND + 0.16), t - LAND - 0.16
	local up = -3.3 * drop * drop
	if after > 0 then up += 0.22 * math.exp(-9 * after) * math.abs(math.sin(16 * after)) end
	local out = 1.2 * S(t, LAND, LAND + 0.3)
	local sway = 2 * math.sin(math.pi * X(t, LEAN, LAND))
	return CFrame.new(Shot.HINGE + Vector3.new(0, up, out)) * CFrame.Angles(math.rad(Shot.Angle(t)), 0, math.rad(sway))
end


local function Aimed(t: number): number return S(t, Shot.AIM, Shot.AIMED) end

local function Kick(t: number, speed: number): number
	local kick = 0
	for _, shot in SHOTS do
		if t >= shot then kick += math.exp(-speed * (t - shot)) end
	end
	return kick
end



local HIP, LOW = Vector3.new(0.62, -0.42, -0.55), Vector3.new(0.35, -1.5, 0.5)
local STOCK = Vector3.new(0.2, -0.7, 0.8)
function Shot.Gun(t: number, still: boolean): CFrame
	local aim = if still then 0 else Aimed(t)
	local low = 1 - S(t, 0.1, 0.8) + S(t, LEAN + 0.1, LEAN + 0.95)
	local at, pitch, yaw = HIP * (1 - aim) + LOW * low, 1.5 * (1 - aim) - 24 * low, 4.5 * (1 - aim) + 12 * low
	if not still then
		local kick, walk = Kick(t, 12), 1 - S(t, 0.7, 1)
		at += Vector3.new(0.05 * math.sin(6.5 * t) * walk, 0.04 * math.sin(13 * t) * walk, (0.42 - 0.2 * aim) * kick)
		pitch += (8 - 5.2 * aim) * kick
		yaw -= 1.2 * (1 - aim) * kick
	end
	return CFrame.new(at + STOCK) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, 0) * CFrame.new(-STOCK)
end


local function Shake(t: number): (number, number)
	local pitch, roll = 1.9 * Kick(t, 9), 0
	for i, shot in SHOTS do
		local u = t - shot
		if u >= 0 and u < 0.6 then roll += (if i % 2 == 0 then 0.5 else -0.5) * math.exp(-10 * u) * math.sin(2 * math.pi * 6 * u) end
	end
	local u = t - LAND
	if u >= 0 then
		pitch -= 0.9 * math.exp(-6.5 * u) * math.sin(2 * math.pi * 7 * u)
		roll += 0.45 * math.exp(-6 * u) * math.sin(2 * math.pi * 5.3 * u)
	end
	return pitch, roll
end


local GAP = 0.7
local UNDER = 0.68
local function Under(t: number, z: number): number
	local fall = Shot.Fall(t)
	local at, along = fall * Vector3.new(0, 0, UNDER), fall.UpVector
	return at.Y + (z - at.Z) * along.Y / along.Z
end


function Shot.Camera(t: number, aspect: number, still: boolean): (CFrame, number)
	local x, y, z, yaw, pitch, roll, fov
	local narrow = math.max(1, 1.333 / math.max(aspect, 0.3))
	if still then
		if t < COVER then
			x, y, z, yaw, pitch, roll, fov = 0.6, 5.1, 13, 2.8, -4, 0, 62
		else
			x, y, z, yaw, pitch, roll, fov = 0, 7, 20.2, 0, 4, 0, 50
		end
	else

		local kick, tilt = Shake(t)
		local walk = 1 - S(t, 0.7, 1)
		x = 1.6 - 0.9 * S(t, -0.4, 1) - 0.7 * S(t, 3.5, 5.4) + 0.05 * math.sin(6.5 * t) * walk
		y = 5.1 - 0.4 * S(t, 3.5, 5.4) + 0.06 * math.sin(13 * t) * walk
		z = 16.5 - 4.3 * S(t, -0.6, 1) + 4.8 * S(t, 3.45, 5.5) + 3.5 * S(t, 5.5, 6.4) - 0.7 * S(t, 6.15, 9.15) + 0.12 * Kick(t, 10)
		local on = 1 - S(t, 3.45, 5.1)
		yaw = math.deg(math.atan2(x - Shot.HINGE.X, z - Shot.HINGE.Z)) * on
		pitch = -math.deg(math.atan2(y - Shot.HINGE.Y - 0.3, z - Shot.HINGE.Z)) * on + kick
		roll = tilt
		fov = 68 - 24 * Aimed(t) + 8 * S(t, 3.45, 5)



		x += 0.25 * S(t, 5.1, 5.4) * (1 - S(t, 5.5, 6.2))
		if t <= COVER then
			pitch += 30 * S(t, 3.75, 5.35)
			if t > 5.2 then y = math.min(y, Under(t, z) - GAP) end
		else
			pitch += 4
			y = 7
			fov -= 2
		end
	end
	return CFrame.new(x, y, z) * CFrame.Angles(0, math.rad(yaw), 0) * CFrame.Angles(math.rad(pitch), 0, 0) * CFrame.Angles(0, 0, math.rad(roll)),
		math.min(100, 2 * math.deg(math.atan(math.tan(math.rad(fov / 2)) * narrow)))
end


function Shot.Exposure(t: number): number
	local light = if t <= COVER then 0.6 * S(t, 5.1, 5.45) else 0.2
	return light - 0.2 * S(t, 5.9, 6.95)
end

function Shot.Fade(t: number): number return S(t, 7.9, 8.4) end

function Shot.Black(t: number, still: boolean): number
	local seen = S(t, 0, 0.45) * (1 - Shot.Fade(t))
	return seen * (if still then 1 - S(t, 4.8, 5.2) + S(t, 5.55, 6.15) else 1 - S(t, 5.3, 5.47) + S(t, 5.54, 6))
end

return Shot
