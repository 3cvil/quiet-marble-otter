




local CarWear = {}

CarWear.Names = { "WheelFL", "WheelFR", "WheelRL", "WheelRR" }

local N = {

	HitFrom = 32,
	EnginePer = 330,
	EngineHitMost = 0.25,
	EngineShot = 1 / 1100,
	BendPer = 170,
	BendHitMost = 0.4,
	BendFlatOn = 0.25,
	Near = 0.8,
	SteerShare = 0.6,
	LandFrom = 52,
	LandPer = 160,
	KerbFrom = 48,
	KerbLow = 0.45,
	KerbHigh = 2.5,
	KerbBend = 0.02,
	KerbMost = 0.5,
	RimAfter = 450,
	WearFrom = 0.35,
	WearPace = 0.6,
	WearRate = 0.0025,
	WearMost = 0.92,


	FlatTop = 0.8,
	FlatGrip = 0.88,
	RimGrip = 0.98,
	EnginePull = 0.6,
	EnginePullCurve = 1.3,
	EngineTop = 0.55,
	EngineTopFrom = 0.2,
	EngineTopCurve = 1.4,
	LeastTop = 0.32,


	FrontPull = 0.07,
	FrontPullBrake = 0.18,
	RearPull = 0.025,
	RearPullBrake = 0.045,
	RimPull = 1.5,
	BentPull = 0.04,
	BentPullRear = 0.02,
	SteerPull = 0.12,
	SteerLock = 0.3,
	PullMost = 0.35,
	PullFrom = 25,
	PullFast = 0.25,
	PaceFull = 80,
	Lurch = 0.34,
	LurchRear = 0.16,
	LurchFor = 0.35,
	Squirm = 0.018,
	FlatAxle = 0.86,
	RimAxle = 0.7,
	FlatDrag = 1.5,
	RimDrag = 5,
	DragOnGas = 0.15,
	Shimmy = 4,
	ShimmyMost = 5,
	FlatShake = 0.12,
	RimShake = 0.35,


	MissFrom = 0.35,
	MissEvery = 5,
	MissOften = 0.8,
	MissFor = 0.09,
	MissLong = 0.24,
	MissDrag = 7,
	Backfire = 0.25,
}
CarWear.Numbers = N

export type Wheel = { Flat: boolean, Rim: boolean, Bent: number }
export type Wear = { Wheels: { Wheel }, Flats: number, Rims: number, Engine: number, Steer: number }

local function Whole(value: any, low: number): number
	return if type(value) == "number" and value == value then math.clamp(value, low, 1) else 0
end

function CarWear.New(): Wear
	local wheels = {}
	for i = 1, 4 do wheels[i] = { Flat = false, Rim = false, Bent = 0 } end
	return { Wheels = wheels, Flats = 0, Rims = 0, Engine = 0, Steer = 0 }
end


function CarWear.Of(car: Instance, into: Wear?): Wear
	local wear = into or CarWear.New()
	wear.Engine, wear.Steer, wear.Flats, wear.Rims = Whole(car:GetAttribute("EngineHurt"), 0), Whole(car:GetAttribute("SteerBent"), -1), 0, 0
	local rig = car:FindFirstChild("Car Rig")
	local holders = rig and rig:FindFirstChild("Wheels")
	for i, name in CarWear.Names do
		local wheel, holder = wear.Wheels[i], holders and holders:FindFirstChild(name)
		wheel.Flat = holder ~= nil and holder:GetAttribute("Flat") == true
		wheel.Rim = wheel.Flat and (holder :: Instance):GetAttribute("Bare") == true
		wheel.Bent = if holder then Whole(holder:GetAttribute("Bent"), 0) else 0
		if wheel.Flat then wear.Flats += 1 end
		if wheel.Rim then wear.Rims += 1 end
	end
	return wear
end

function CarWear.Any(wear: Wear): boolean
	if wear.Flats > 0 or wear.Engine > 0 or wear.Steer ~= 0 then return true end
	for _, wheel in wear.Wheels do
		if wheel.Bent > 0 then return true end
	end
	return false
end




function CarWear.Limits(wear: Wear): (number, number, number)
	local hurt = wear.Engine
	local top = 1 - N.EngineTop * math.max((hurt - N.EngineTopFrom) / (1 - N.EngineTopFrom), 0) ^ N.EngineTopCurve
	return math.max(top * N.FlatTop ^ wear.Flats, N.LeastTop), 1 - N.EnginePull * hurt ^ N.EnginePullCurve, N.FlatGrip ^ wear.Flats * N.RimGrip ^ wear.Rims
end

export type Harm = { Engine: number, Steer: number, Wheels: { number } }



function CarWear.Crash(x: number, z: number, lost: number, gaps: { number | false }, rear: boolean): Harm
	local harm = { Engine = 0, Steer = 0, Wheels = { 0, 0, 0, 0 } }
	local size = math.sqrt(x * x + z * z)
	if not (lost > N.HitFrom and size > 0.3) then return harm end
	x /= size
	z /= size
	local over = lost - N.HitFrom
	local ahead = if rear then z else -z
	if ahead > 0.5 then harm.Engine = math.min(over / N.EnginePer * ahead, N.EngineHitMost) end

	local pair = if math.abs(x) > 0.7 then (if x < 0 then { 1, 3 } else { 2, 4 }) elseif z < 0 then { 1, 2 } else { 3, 4 }
	local a, b = gaps[pair[1]], gaps[pair[2]]
	if not a and not b then
		local lean = if math.abs(x) > 0.7 then z else x
		a, b = if lean > 0.2 then false else 0, if lean < -0.2 then false else 0
	end
	local nearest = math.min(a or math.huge, b or math.huge)
	local hitA, hitB = a ~= false and a - nearest <= N.Near, b ~= false and b - nearest <= N.Near
	local bend = math.min(over / N.BendPer, N.BendHitMost)
	if hitA and hitB then bend *= N.BendFlatOn end
	if hitA then harm.Wheels[pair[1]] = bend end
	if hitB then harm.Wheels[pair[2]] = bend end
	harm.Steer = (harm.Wheels[2] - harm.Wheels[1]) * N.SteerShare
	return harm
end


function CarWear.Landing(fell: number): number
	return if fell > N.LandFrom then math.min((fell - N.LandFrom) / N.LandPer, N.BendHitMost) else 0
end


function CarWear.Kerb(high: number, speed: number, bent: number): number
	if not (high > N.KerbLow and high < N.KerbHigh and speed > N.KerbFrom) or bent >= N.KerbMost then return 0 end
	return math.min(N.KerbBend * (1 + (speed - N.KerbFrom) / N.KerbFrom), N.KerbMost - bent)
end


function CarWear.Worked(hurt: number, speed: number, top: number, dt: number): number
	if hurt < N.WearFrom or hurt >= N.WearMost or not (speed > top * N.WearPace) then return 0 end
	return math.min(N.WearRate * dt, N.WearMost - hurt)
end



function CarWear.NewFeel()
	return {
		Lurch = 0, Was = { false, false, false, false }, Met = false,
		Sway = 0, Turned = 0, Wait = 1,

		Bias = 0,
		Left = 1, Right = 1,
		Front = 1, Rear = 1,
		Drag = 0,
		Shake = 0,
		Shaking = 0,
		Miss = 0,
		Misses = 0,
	}
end
export type Feel = typeof(CarWear.NewFeel())


function CarWear.Step(feel: Feel, wear: Wear, forward: number, gas: number, brake: number, radius: number, dt: number, random: () -> number)
	if not (math.abs(forward) < 1e4) then forward = 0 end
	local along = math.abs(forward)
	local pace = math.min(along / N.PaceFull, 1)
	local coming = math.min(along / N.PullFrom, 1)
	local pull, front, rear, drag, shaken = 0, 1, 1, 0, 0
	for i, wheel in wear.Wheels do
		local side, ahead = if i % 2 == 1 then -1 else 1, i <= 2
		if wheel.Flat then
			local soft, hard = if ahead then N.FrontPull else N.RearPull, if ahead then N.FrontPullBrake else N.RearPullBrake
			pull += side * (soft + (hard - soft) * brake) * (if wheel.Rim then N.RimPull else 1)
			local keeps = if wheel.Rim then N.RimAxle else N.FlatAxle
			if ahead then front *= keeps else rear *= keeps end
			drag += if wheel.Rim then N.RimDrag else N.FlatDrag
			shaken += if wheel.Rim then N.RimShake else N.FlatShake
			if feel.Met and not feel.Was[i] then feel.Lurch += side * (if ahead then N.Lurch else N.LurchRear) * coming end
		end
		feel.Was[i] = wheel.Flat
		pull += side * wheel.Bent * (if ahead then N.BentPull else N.BentPullRear)
		shaken += wheel.Bent
	end
	feel.Met = true
	feel.Lurch *= math.exp(-dt / N.LurchFor)
	feel.Sway = (feel.Sway + dt) % 1000
	local squirm = wear.Flats * N.Squirm * (math.sin(feel.Sway * 2.1) + math.sin(feel.Sway * 3.7)) * 0.5
	pull = (pull * (1 + N.PullFast * pace) + wear.Steer * N.SteerPull + squirm) * coming
	feel.Bias = math.clamp(pull, -N.PullMost, N.PullMost) + math.clamp(feel.Lurch, -N.Lurch, N.Lurch)
	feel.Left, feel.Right = 1 - N.SteerLock * math.max(wear.Steer, 0), 1 - N.SteerLock * math.max(-wear.Steer, 0)
	feel.Front, feel.Rear = front, rear


	local turns = math.min(along / (2 * math.pi * math.max(radius, 0.3)), N.ShimmyMost)
	feel.Turned = (feel.Turned + turns * dt) % 1
	feel.Shaking = math.min(shaken, 1.5) / 1.5 * pace * pace
	feel.Shake = math.sin(feel.Turned * 2 * math.pi) * N.Shimmy * math.min(shaken, 1.5) * pace * pace


	local sick = math.max((wear.Engine - N.MissFrom) / (1 - N.MissFrom), 0)
	if feel.Miss > 0 then
		feel.Miss = math.max(feel.Miss - dt, 0)
	elseif sick > 0 and gas > 0.2 then
		feel.Wait -= dt * gas
		if feel.Wait <= 0 then
			feel.Wait = (N.MissEvery + (N.MissOften - N.MissEvery) * math.sqrt(sick)) * (0.4 + 1.2 * random())
			feel.Miss = (N.MissFor + (N.MissLong - N.MissFor) * sick) * (0.7 + 0.6 * random())
			feel.Misses += 1
		end
	end
	drag *= 1 - (1 - N.DragOnGas) * gas
	if feel.Miss > 0 and along > 12 then drag += N.MissDrag end
	feel.Drag = drag * math.min(along / 8, 1)
end


function CarWear.Late(engine: number): number
	return math.clamp((engine - N.MissFrom) / (1 - N.MissFrom), 0, 1)
end

return CarWear
