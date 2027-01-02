--!strict



local First = require(script.Parent.Parent.Plan)

local Plan = {}
local Ramp, Hump, Knock, Along = First.Ramp, First.Hump, First.Knock, First.Along
local V = Vector3.new

Plan.Lead = 0
Plan.Length = 31.5
Plan.Under = 27
Plan.MOST = 2
Plan.STAND = 3
Plan.APART = 24
Plan.POOL = 15
Plan.FIST = 8
Plan.At = { Seep = 0.4, Fog = 2.4, Hide = 3.6, Horn = 4, Dark = 5.4, Fingers = 6.4, Close = 8.3, Pull = 8.9, Sink = 9.7, Swell = 10.1, Burst = 11, Second = 12.4,
	Hold = 18.7, Gasp = 21.3, Down = 23.4, Swirl = 23.9, Still = 29.3, Home = 29.9 }
Plan.Slams = { 14.4, 16.4, 18.4 }

local At = Plan.At


Plan.Breaks = { { At = At.Burst, Up = true, Strong = 1 }, { At = Plan.Slams[1], Up = false, Strong = 0.8 }, { At = 15.15, Up = true, Strong = 0.55 }, { At = Plan.Slams[2], Up = false, Strong = 0.85 },
	{ At = 17.15, Up = true, Strong = 0.55 }, { At = Plan.Slams[3], Up = false, Strong = 1 }, { At = At.Gasp, Up = true, Strong = 0.35 }, { At = At.Down, Up = false, Strong = 0.7 } }





local STREET: { { any } } = {
	{ At.Fingers - 0.5, V(4, -30, 9), V(-0.1, 1, 0.1), V(-0.2, 0, -1), 0.35 },
	{ At.Fingers + 0.35, V(4.5, 2, 10), V(-0.2, 1, 0.15), V(-0.2, 0.1, -1), 0.2 },
	{ At.Fingers + 1, V(5, 13, 12), V(-0.1, 1, 0.25), V(-0.2, 0.2, -1), 0.02 },
	{ At.Close - 0.35, V(4.5, 15, 13), V(-0.35, 0.9, 0.2), V(-0.2, -0.2, -1), 0 },
	{ At.Close, V(3.5, 4.5, 7), V(-0.85, 0.45, -0.1), V(-0.2, 0, -1), 0.9 },
	{ At.Pull, V(3.5, 5.5, 7), V(-0.85, 0.45, -0.1), V(-0.2, 0, -1), 1 },
	{ At.Sink, V(3.5, -26, 7), V(-0.85, 0.45, -0.1), V(-0.2, 0, -1), 1 },
	{ At.Sink + 0.5, V(3.5, -60, 7), V(-0.85, 0.45, -0.1), V(-0.2, 0, -1), 1 },
}

local THRASH: { { number } } = { { At.Sink, -75 }, { At.Swell, -62 }, { At.Burst, -4 }, { 11.75, 58 }, { 12.9, 62 }, { 13.8, 66 }, { 14.4, 0 }, { 14.7, -17 }, { 15.15, 0 }, { 15.8, 54 }, { 16.4, 0 }, { 16.7, -18 }, { 17.15, 0 },
	{ 17.8, 60 }, { 18.4, 0 }, { 18.8, -34 }, { 20.6, -40 }, { At.Gasp, -3 }, { 21.8, 15 }, { 22.7, 17 }, { At.Down, 0 }, { 24.2, -26 }, { Plan.Under, -90 }, { Plan.Length, -160 } }

local OTHER: { { any } } = {
	{ At.Second - 0.9, V(-34, -50, 6), V(0, 1, 0), V(1, 0, 0), 0.5 },
	{ At.Second, V(-36, 12, 6), V(-0.1, 1, 0), V(1, 0.1, 0), 0.15 },
	{ 13.3, V(-36, 62, 4), V(0.15, 1, 0), V(1, -0.1, 0), 0 },
	{ 14.4, V(-30, 44, 4), V(0.35, 0.9, 0), V(0.9, -0.4, 0), 0.15 },
	{ 15.8, V(-34, 58, -2), V(0.1, 1, 0), V(1, -0.1, 0), 0.3 },
	{ 16.9, V(-30, 40, 0), V(0.4, 0.9, 0), V(0.9, -0.4, 0), 0.05 },
	{ 17.9, V(-26, 52, 4), V(0.5, 0.85, 0), V(0.8, -0.5, 0), 0 },
	{ 18.7, V(-10, 20, 4), V(0.95, 0.15, 0), V(0.1, -1, 0), 0.05 },
	{ 19.2, V(-8, 5, 4), V(0.99, 0.05, 0), V(0.05, -1, 0), 0.15 },
	{ 20.7, V(-9, 4, 4), V(0.99, 0.05, 0), V(0.05, -1, 0), 0.25 },
	{ 21.4, V(-38, 14, 4), V(0.2, 1, 0), V(1, -0.1, 0), 0.1 },
	{ 22.7, V(-34, 26, 4), V(0.5, 0.85, 0), V(0.8, -0.5, 0), 0 },
	{ 23.5, V(-14, 14, 5), V(0.9, 0.1, 0), V(0.1, -1, 0), 0.4 },
	{ 24.4, V(-9, -28, 5), V(0.9, 0.1, 0), V(0.1, -1, 0), 0.7 },
	{ 25.4, V(-9, -70, 5), V(0.5, 0.8, 0), V(1, 0, 0), 0.8 },
}


local function Rise(t: number): number
	local list = THRASH
	if t <= list[1][1] then return list[1][2] end
	if t >= list[#list][1] then return list[#list][2] end
	local i = 1
	while list[i + 1][1] < t do i += 1 end
	local a, b = list[i], list[i + 1]
	local span = b[1] - a[1]
	local x = (t - a[1]) / span
	local function Slope(n: number): number
		local p, q = list[math.max(n - 1, 1)], list[math.min(n + 1, #list)]
		return (q[2] - p[2]) / (q[1] - p[1])
	end
	local x2, x3 = x * x, x * x * x
	return a[2] * (2 * x3 - 3 * x2 + 1) + Slope(i) * span * (x3 - 2 * x2 + x) + b[2] * (3 * x2 - 2 * x3) + Slope(i + 1) * span * (x3 - x2)
end

local FIST_FACE, FIST_WAY = V(-0.25, 0, -1).Unit, V(-0.85, 0.5, 0.1)

function Plan.InWater(t: number): boolean return t >= At.Sink end


function Plan.Across(index: number, count: number): number return (index - (count + 1) / 2) * Plan.APART end


function Plan.Hand(side: number, t: number, count: number): (Vector3?, Vector3, Vector3, number)
	local two = count >= 2
	if t < At.Sink then
		if side == -1 and not two then return nil, Vector3.yAxis, Vector3.xAxis, 0 end
		local at, way, face, closed = Along(STREET, t - (if side == -1 then 0.12 else 0))
		if not at then return nil, way, face, closed end
		at = at:Lerp(Plan.Body(t, 1, 1).Position - FIST_FACE * Plan.FIST, Ramp(t, At.Close - 0.3, At.Close))
		local flip = V(side, 1, 1)
		way = (way * flip).Unit
		face *= flip
		face = (face - way * face:Dot(way)).Unit
		return at * flip + V(Plan.Across(if side == 1 then 1 else 2, count), 0, 0), way, face, closed
	end
	if side == 1 or two then
		if t > Plan.Under + 0.6 then return nil, Vector3.yAxis, Vector3.xAxis, 0 end
		local flip = V(side, 1, 1)
		local way = (FIST_WAY * flip).Unit
		local face = FIST_FACE * flip
		face = (face - way * face:Dot(way)).Unit
		return Plan.Body(t, if side == 1 then 1 else 2, count).Position - face * Plan.FIST, way, face, 1
	end
	local at, way, face, closed = Along(OTHER, t)
	if not at then return nil, way, face, closed end
	at += V(math.noise(t * 1.6, 7), math.noise(t * 1.6, 9), 0) * 3 * Hump(t, At.Second, At.Second + 1, At.Hold - 0.6, At.Hold)
	return at, way.Unit, (face - way.Unit * face:Dot(way.Unit)).Unit, closed
end


function Plan.Body(t: number, index: number, count: number): (CFrame, number, number)
	local across = Plan.Across(index, count)
	local wave = math.noise(t * 9, index, 2)
	if t < At.Sink then
		local sink = 0.5 * Ramp(t, At.Dark, At.Fingers) + 32 * Ramp(t, At.Pull, At.Sink + 0.2)
		local up = 1.2 * Hump(t, At.Close, At.Close + 0.2, At.Pull, At.Sink)
		local fear = Ramp(t, At.Close - 0.1, At.Close + 0.1)
		return CFrame.new(across + wave * 0.3 * fear, up - sink + 0.04 * math.sin(t * 2.2), 0) * CFrame.Angles(math.rad(10 * fear), 0, math.rad(8 * wave * fear)), fear, 0
	end
	local late = if index == 2 then 0.35 * Hump(t, At.Second, At.Second + 1, At.Hold - 1.6, At.Hold - 0.6) else 0
	local y = Rise(t - late)
	local swing = V(9 * math.noise(t * 0.5, index, 4), 0, 7 * math.noise(t * 0.45, index, 8)) * Hump(t, At.Burst, At.Burst + 1, At.Hold, At.Hold + 1)
	local fight = (1 - 0.85 * Ramp(t, 19.4, 20.8)) * (1 - Ramp(t, At.Down, At.Down + 2.4)) + 0.5 * Hump(t, At.Gasp, At.Gasp + 0.2, At.Gasp + 1, At.Down)
	local speed = (Rise(t + 0.03 - late) - Rise(t - 0.03 - late)) / 0.06
	return CFrame.new(V(across, y, 0) + swing) * CFrame.Angles(math.rad(math.clamp(-speed * 0.16, -38, 38)), math.rad(20 * math.noise(t * 0.6, index)), math.rad(12 * wave * fight)),
		math.min(fight, 1), math.max(Ramp(t, 19.6, 20.8) * (1 - Ramp(t, At.Gasp - 0.1, At.Gasp + 0.2)), Ramp(t, At.Down + 0.6, At.Down + 2.6))
end




function Plan.Pool(t: number): (number, number)
	local wide = 0.12 * Ramp(t, At.Seep, 2) + 0.28 * Ramp(t, 1.6, At.Hide) + 0.6 * Ramp(t, At.Horn, At.Fingers + 0.4)
	return wide * (1 - Ramp(t, At.Sink + 0.3, At.Sink + 2.2)), Ramp(t, At.Dark, At.Fingers)
end


function Plan.Swell(t: number): number return Ramp(t, At.Swell, At.Burst - 0.05) * (1 - Ramp(t, At.Burst, At.Burst + 0.35)) end


function Plan.Swirl(t: number): number return Hump(t, At.Swirl - 0.4, At.Swirl + 1.3, 27.2, At.Still) end

function Plan.Quake(t: number): number
	local shake = 0.2 * Hump(t, At.Horn, At.Horn + 1, At.Fingers, At.Close) + 0.45 * Knock(t, At.Close, 0.25) + 0.4 * Hump(t, At.Swell, At.Burst, At.Burst + 0.1, At.Burst + 0.8)
	for _, one in Plan.Breaks do shake += 0.85 * one.Strong * Knock(t, one.At, 0.3) end
	return math.min(shake, 1)
end


function Plan.Glow(t: number): number
	local most = 0
	for _, at in { 11, 14.4, 18.4, 23.4 } do most = math.max(most, 0.6 * Knock(t, at, 0.5) * math.min((t - at) / 0.12, 1)) end
	return most
end

return Plan
