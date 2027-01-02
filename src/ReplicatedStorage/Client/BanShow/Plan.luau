--!strict



local Plan = {}

Plan.Length = 32
Plan.Lead = 4
Plan.Under = 27.1


Plan.At = { Gold = 2.3, Shaft = 2.6, Lift = 4, Stop = 10.8, Die = 12.2, Red = 13.3, Quake = 14, Open = 15.5, Wide = 17.3, Rise = 16.9,
	Edge = 18.8, Grab = 24.9, Rip = 25.9, Slam = 27, Shut = 28, Boom = 29, Home = 29.5 }
Plan.Tugs = { 21, 22.3, 23.6 }
Plan.Bolts = { 13.6, 15.2, 17.9, 20.2, 22.8, 25.3, 27.4 }
Plan.TOP = 84
Plan.PIT = 24
Plan.STAND = 3
Plan.APART = 11
Plan.MOST = 4
Plan.Hide = 2.2
Plan.FIST = 8
Plan.GRIP = { 0.45, 0.5, 0.3, 0.4, 0.15 }

local At = Plan.At


local function Ramp(t: number, a: number, b: number): number
	local x = math.clamp((t - a) / (b - a), 0, 1)
	return x * x * (3 - 2 * x)
end
Plan.Ramp = Ramp

local function Hump(t: number, a: number, b: number, c: number, d: number): number
	return Ramp(t, a, b) * (1 - Ramp(t, c, d))
end
Plan.Hump = Hump

local function Knock(t: number, at: number, fade: number): number
	return if t < at then 0 else math.exp(-(t - at) / fade)
end
Plan.Knock = Knock




local function Height(t: number): number
	local lift = math.clamp((t - At.Lift) / (At.Stop - At.Lift), 0, 1)
	lift = lift * lift * (2.2 - 1.2 * lift)
	local y = Plan.STAND + (Plan.TOP - Plan.STAND) * lift
	y += 6 * Ramp(t, At.Grab + 0.3, At.Rip) - 4 * Ramp(t, At.Die, At.Die + 2.5)
	if t > At.Rip then
		local fall = math.min((t - At.Rip) / (At.Slam - At.Rip), 1)
		y += (-24 - y) * fall ^ 2.4
	end
	return y
end

local HELD = CFrame.fromMatrix(Vector3.zero, Vector3.new(0.86, -0.46, 0.2).Unit, Vector3.new(0.46, 0.86, -0.19).Unit).Rotation




function Plan.Start(t: number): number?
	return if t < Plan.Hide then 0.04 * math.sin(t * 2.2) else nil
end

function Plan.Glance(t: number): number return 16 * Hump(t, -1.6, 1.4, At.Lift, At.Lift + 2) end

function Plan.Grow(t: number): number return 1 + 1.4 * Ramp(t, At.Lift, At.Stop) end

function Plan.Body(t: number, index: number, count: number): (CFrame, number, number)
	local across = (index - (count + 1) / 2) * Plan.APART * (1 - 0.55 * Ramp(t, At.Grab - 0.6, At.Grab + 0.2))
	local turn = 1.5 * math.pi * Ramp(t, At.Lift, At.Stop + 0.3)
	local fear = Hump(t, At.Quake, At.Quake + 1, At.Rip, At.Slam)
	local sway = Vector3.new(math.noise(t * 0.7, index, 1), 0, math.noise(t * 0.7, index, 5)) * 2 * Hump(t, At.Lift, At.Lift + 2, At.Stop - 1, At.Stop)
	sway += Vector3.new(math.noise(t * 9, index, 2), math.noise(t * 9, index, 3), math.noise(t * 9, index, 4)) * fear
	for _, tug in Plan.Tugs do
		sway += Vector3.new(0, -5 * Knock(t, tug, 0.35) * Ramp(t, tug, tug + 0.15), 0)
	end
	local frame = CFrame.new(across, Height(t), 0) * CFrame.new(sway) * CFrame.Angles(0, turn, 0)

	frame *= CFrame.Angles(math.rad(-16 * Hump(t, At.Lift, At.Stop, At.Die, At.Die + 1) + 24 * Hump(t, At.Die, At.Die + 1.2, At.Rip, At.Slam)) , 0, math.rad(14) * fear * math.noise(t * 2, index, 9))
	local held = Ramp(t, At.Grab - 0.25, At.Grab + 0.05)
	if held > 0 then frame = frame.Rotation:Lerp(HELD, held) + frame.Position end
	return frame, Hump(t, At.Lift - 0.4, At.Lift + 2.2, At.Die, At.Die + 1.6), Ramp(t, At.Die, At.Die + 1.6)
end





type Key = { number | Vector3 }
local V = Vector3.new
local BOTH: { { any } } = {
	{ At.Rise, V(9, -52, 0), V(0, 1, 0), V(-1, 0, 0), 0.5 },
	{ 17.7, V(15, 16, 1), V(0.15, 1, 0), V(-1, 0, 0.1), 0.1 },
	{ 18.3, V(23, 30, 2), V(0.55, 0.85, 0), V(-0.4, -0.7, 0), 0.05 },
	{ At.Edge, V(26, 18, 0), V(0.98, 0.2, 0), V(0.2, -0.98, 0), 0.4 },
	{ 19.6, V(25.6, 17.6, 0), V(0.98, 0.2, 0), V(0.2, -0.98, 0), 0.4 },
	{ 20.5, V(24, 60, 3), V(-0.1, 1, 0), V(-1, 0, 0), 0.05 },
	{ 21, V(20, 86, 2), V(-0.45, 0.9, 0), V(-0.9, -0.4, 0), 0.35 },
	{ 21.6, V(20, 66, 4), V(-0.4, 0.9, 0.1), V(-0.9, -0.4, 0), 0.75 },
	{ 22.3, V(18, 90, -3), V(-0.4, 0.9, -0.1), V(-0.9, -0.4, 0), 0.3 },
	{ 22.9, V(21, 64, -3), V(-0.35, 0.95, 0), V(-0.95, -0.35, 0), 0.8 },
	{ 23.6, V(17, 92, 2), V(-0.45, 0.9, 0), V(-0.9, -0.45, 0), 0.35 },
	{ 24.15, V(27, 74, 5), V(0.4, 0.95, 0), V(-0.9, 0.4, 0), 0 },
}
local TAKES: { { any } } = {
	{ At.Grab, V(3, 80, 7.4), V(-0.8, 0.5, 0.33), V(-0.38, 0, -0.92), 0.92 },
	{ At.Rip, V(3, 86, 7.4), V(-0.8, 0.5, 0.33), V(-0.38, 0, -0.92), 1 },
	{ At.Slam, V(3, -24, 7.4), V(-0.8, 0.5, 0.33), V(-0.38, 0, -0.92), 1 },
	{ At.Shut, V(3, -58, 0), V(0, 1, 0), V(-1, 0, 0), 1 },
}
local LEFT: { { any } } = {
	{ At.Grab, V(20, 58, 4), V(-0.3, 0.95, 0), V(-0.95, -0.3, 0), 0.25 },
	{ At.Rip, V(22, 50, 4), V(0.1, 1, 0), V(-0.95, 0.1, 0), 0.1 },
	{ At.Slam, V(26, 18, 0), V(0.98, 0.2, 0), V(0.2, -0.98, 0), 0.4 },
	{ 27.55, V(19, 15, 0), V(0.96, 0.28, 0), V(0.28, -0.96, 0), 0.45 },
	{ At.Shut + 0.4, V(8, -52, 0), V(0.1, 1, 0), V(-1, 0, 0), 0.7 },
}
local function Joined(a, b)
	local all = table.clone(a)
	for _, key in b do table.insert(all, key) end
	return all
end
local keys = { [1] = Joined(BOTH, TAKES), [-1] = Joined(BOTH, LEFT) }


local function Along(list: { { any } }, t: number): (Vector3?, Vector3, Vector3, number)
	if t <= list[1][1] or t >= list[#list][1] then return nil, Vector3.yAxis, Vector3.xAxis, 0 end
	local i = 1
	while list[i + 1][1] < t do i += 1 end
	local a, b = list[i], list[i + 1]
	local span = b[1] - a[1]
	local x = (t - a[1]) / span

	local function Slope(n: number): Vector3
		local p, q = list[math.max(n - 1, 1)], list[math.min(n + 1, #list)]
		return (q[2] - p[2]) / (q[1] - p[1]) * 0.5
	end
	local x2, x3 = x * x, x * x * x
	local at = a[2] * (2 * x3 - 3 * x2 + 1) + Slope(i) * span * (x3 - 2 * x2 + x) + b[2] * (3 * x2 - 2 * x3) + Slope(i + 1) * span * (x3 - x2)
	local ease = x2 * (3 - 2 * x)
	return at, a[3]:Lerp(b[3], ease), a[4]:Lerp(b[4], ease), a[5] + (b[5] - a[5]) * ease
end
Plan.Along = Along



function Plan.Hand(side: number, t: number): (Vector3?, Vector3, Vector3, number, number)
	local list = keys[side]

	if side == -1 and t < At.Edge - 0.2 then t -= 0.22 elseif side == -1 then t -= 0.22 * (1 - Ramp(t, At.Grab - 1, At.Grab)) end
	local at, way, face, closed = Along(list, t)
	if not at then return nil, way, face, 0, 0 end
	local shake = Hump(t, At.Edge + 0.8, 20.6, At.Rip, At.Rip + 0.6) * (if side == 1 then 1 - Ramp(t, At.Grab - 0.4, At.Grab) else 1)
	at += V(math.noise(t * 2.2, side * 7, 0), math.noise(t * 2.2, side * 7, 3), math.noise(t * 2.2, side * 7, 6)) * 3 * shake
	local flip = V(side, 1, 1)
	way = (way * flip).Unit
	face *= flip
	face = (face - way * face:Dot(way)).Unit
	at *= flip
	if side == 1 and t > At.Grab and t <= At.Slam then at = Plan.Body(t, 1, 1).Position - face * Plan.FIST end
	local grip = Hump(t, At.Edge - 0.2, At.Edge, 19.6, 19.9) + (if side == -1 then Hump(t, At.Slam - 0.2, At.Slam, 27.4, 27.65) else 0)
	return at, way, face, closed, grip
end




function Plan.Hole(t: number): number
	if t <= At.Open or t >= At.Boom then return 0 end
	local open = 0.3 * Ramp(t, At.Open, At.Open + 0.25) + 0.3 * Ramp(t, At.Open + 0.6, At.Open + 0.9) + 0.4 * Ramp(t, At.Open + 1.2, At.Wide)
	local shut = Ramp(t, At.Shut, At.Boom)
	return open * (1 - shut * shut)
end


function Plan.Cracks(t: number): (number, number)
	return Ramp(t, At.Quake, At.Wide - 0.6), Hump(t, At.Quake, At.Quake + 0.4, At.Shut, At.Boom + 1.4) * (0.85 + 0.15 * math.noise(t * 3, 4))
end


function Plan.Shaft(t: number): (number, number)
	local strong = Ramp(t, At.Shaft, At.Lift) * (1 - 0.72 * Ramp(t, At.Die, At.Red))
	local wide = 1 + 0.5 * Ramp(t, 8, At.Stop) - 0.75 * Ramp(t, At.Die, At.Red + 1)
	for _, tug in Plan.Tugs do
		local hit = Knock(t, tug + 0.1, 0.35) * Ramp(t, tug, tug + 0.12)
		strong += 0.35 * hit
		wide += 0.45 * hit
	end
	strong += 0.5 * Hump(t, 23.8, 24.1, 24.2, At.Grab)
	return math.max(strong, 0) * (1 - Ramp(t, At.Grab - 0.2, At.Grab + 0.5)), wide
end


function Plan.Quake(t: number): number
	local shake = 0.55 * Hump(t, At.Quake - 0.2, At.Quake + 0.8, At.Wide, At.Wide + 1.5) + 0.22 * Hump(t, At.Wide, At.Wide + 1, At.Shut, At.Boom)
	shake += 0.6 * Knock(t, At.Edge, 0.3) + 0.9 * Knock(t, At.Slam, 0.4) + 1 * Knock(t, At.Boom, 0.45)
	for _, tug in Plan.Tugs do shake += 0.4 * Knock(t, tug, 0.3) end
	return math.min(shake, 1)
end


function Plan.Bolt(t: number): (number, number)
	for i = #Plan.Bolts, 1, -1 do
		local since = t - Plan.Bolts[i]
		if since >= 0 then return Ramp(since, 0, 0.12) * math.exp(-since / 0.3), i end
	end
	return 0, 0
end

return Plan
