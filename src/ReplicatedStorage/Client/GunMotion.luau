--!strict








local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local AmmoTypes = require(ReplicatedStorage:WaitForChild("AmmoTypes"))
local CameraFeel = require(script.Parent:WaitForChild("CameraFeel"))
local FreeLook = require(script.Parent:WaitForChild("FreeLook"))
local GunMods = require(ReplicatedStorage:WaitForChild("GunMods"))
local GunSpread = require(ReplicatedStorage:WaitForChild("GunSpread"))
local GunTiming = require(ReplicatedStorage:WaitForChild("GunTiming"))

local GunMotion = {}

local RACK = GunTiming.RACK
local X, Y, Z = Vector3.xAxis, Vector3.yAxis, Vector3.zAxis

local function Ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end


function GunMotion.Spring(position: number, velocity: number, target: number, stiffness: number, zeta: number, dt: number): (number, number)
	local damping = 2 * math.sqrt(stiffness) * zeta
	local steps = math.max(1, math.ceil(dt * 120))
	local h = dt / steps
	for _ = 1, steps do
		velocity += (stiffness * (target - position) - damping * velocity) * h
		position += velocity * h
	end
	return position, velocity
end
local Spring = GunMotion.Spring


type Pose = { Shift: Vector3, Turn: Vector3 }
type Key = { At: number, Shift: Vector3, Turn: Vector3, ShiftSlope: Vector3, TurnSlope: Vector3 }


local function Row(x: number, y: number, z: number, up: number, left: number, roll: number): Pose
	return { Shift = Vector3.new(x, y, z), Turn = Vector3.new(math.rad(up), math.rad(left), math.rad(roll)) }
end


local ENTRY: { [string]: Pose } = {
	Pistol = Row(-0.05, -0.95, 0.25, -25, 10, 0),
	Rifle = Row(-0.1, -0.8, 0.1, -38, 22, 0),
	Pump = Row(-0.1, -0.8, 0.1, -30, 20, 0),
	Bolt = Row(-0.1, -0.8, 0.1, -38, 18, 0),
}
local ENTRY_TIME = 0.16
local ENTRY_SLOW = 0.37
local SETTLE_TIME = 0.12


local function Track(rows: { { number } }): { Key }
	local keys: { Key } = {}
	for i, row in rows do
		local pose = Row(row[2], row[3], row[4], row[5], row[6], row[7])
		keys[i] = { At = row[1], Shift = pose.Shift, Turn = pose.Turn, ShiftSlope = Vector3.zero, TurnSlope = Vector3.zero }
	end
	local function Mean(a: number, b: number): number
		return if a * b <= 0 then 0 else 2 * a * b / (a + b)
	end
	for i = 2, #keys - 1 do
		local before, key, after = keys[i - 1], keys[i], keys[i + 1]
		local function Slope(field: string): Vector3
			local a = ((key :: any)[field] - (before :: any)[field]) / (key.At - before.At)
			local b = ((after :: any)[field] - (key :: any)[field]) / (after.At - key.At)
			return Vector3.new(Mean(a.X, b.X), Mean(a.Y, b.Y), Mean(a.Z, b.Z))
		end
		key.ShiftSlope, key.TurnSlope = Slope("Shift"), Slope("Turn")
	end
	return keys
end
local function Sample(keys: { Key }, t: number): (Vector3, Vector3)
	if t <= 0 or t >= keys[#keys].At then return Vector3.zero, Vector3.zero end
	local i = 1
	while keys[i + 1].At <= t do i += 1 end
	local a, b = keys[i], keys[i + 1]
	local h = b.At - a.At
	local u = (t - a.At) / h
	local along, out, into = u * u * (3 - 2 * u), h * u * (1 - u) * (1 - u), h * u * u * (1 - u)
	return a.Shift + (b.Shift - a.Shift) * along + a.ShiftSlope * out - b.ShiftSlope * into,
		a.Turn + (b.Turn - a.Turn) * along + a.TurnSlope * out - b.TurnSlope * into
end


local TRACKS = {
	Pistol = Track({
		{ 0, 0, 0, 0, 0, 0, 0 },
		{ 0.15, -0.2, 0.1, 0.3, 6, 28, -12 },
		{ 0.3, -0.22, 0.13, 0.36, 9, 32, -16 },
		{ 0.352, -0.21, 0.12, 0.38, 8, 31, -15 },
		{ 0.4, -0.13, 0.03, 0.26, -3, 20, -6 },
		{ 0.47, -0.07, -0.16, 0.12, -7, 9, 2 },
		{ 0.55, -0.02, -0.06, 0.04, -1, 2.5, 2 },
		{ 0.62, 0, 0.025, 0, 2.5, 0, 1 },
		{ 0.74, 0, 0, 0, 0, 0, 0 },
	}),
	Rifle = Track({
		{ 0, 0, 0, 0, 0, 0, 0 },
		{ 0.15, -0.1, 0.02, 0.12, 10, 14, 18 },
		{ 0.3, -0.11, 0.03, 0.16, 12, 16, 20 },
		{ 0.352, -0.11, 0.02, 0.17, 11, 15, 18 },
		{ 0.4, -0.07, -0.07, 0.08, 2, 9, 8 },
		{ 0.48, -0.03, -0.17, 0.02, -5, 3, -3 },
		{ 0.56, -0.01, -0.06, 0, 0.5, 0, -3 },
		{ 0.63, 0, 0.02, 0, 2.5, 0, 1 },
		{ 0.74, 0, 0, 0, 0, 0, 0 },
	}),
	Pump = Track({
		{ 0, 0, 0, 0, 0, 0, 0 },
		{ 0.14, -0.14, 0.07, 0.08, 22, 14, 8 },
		{ 0.25, -0.11, -0.01, 0.06, 14, 11, 6 },
		{ 0.308, -0.07, 0.02, 0.14, 19, 7, 9 },
		{ 0.374, -0.05, -0.06, 0.1, 8, 5, 5 },
		{ 0.45, -0.01, -0.17, 0, -6, 1, -2 },
		{ 0.54, 0, -0.05, 0, 0.5, 0, -1 },
		{ 0.61, 0, 0.02, 0, 2.5, 0, 0.5 },
		{ 0.72, 0, 0, 0, 0, 0, 0 },
	}),
	Bolt = Track({
		{ 0, 0, 0, 0, 0, 0, 0 },
		{ 0.14, -0.05, -0.02, 0.05, 7, 5, 8 },
		{ 0.22, -0.07, -0.05, 0.09, 11, 7, 14 },
		{ 0.385, -0.06, -0.04, 0.1, 10, 6, 13 },
		{ 0.46, -0.01, -0.12, 0.02, -4, 1, -4 },
		{ 0.55, 0, -0.04, 0, 0.5, 0, -2 },
		{ 0.62, 0, 0.015, 0, 2, 0, 0.5 },
		{ 0.72, 0, 0, 0, 0, 0, 0 },
	}),
}
local DRAWN = 0.4
local AGAIN, WORKED = 0.8, 0.7
local FADE = 0.04




local HANDS = {
	Pistol = { Down = 0.25, Left = 0.15, Ahead = 0.1, Along = Vector3.new(0.48, 0.87, -0.1).Unit },
	["Micro Uzi"] = { Down = -0.05, Left = 0.15, Ahead = 0.1, Along = Vector3.new(0.48, 0.87, -0.1).Unit },
	Rifle = { Down = -0.12, Left = 0.4, Ahead = 0.65, Along = Vector3.new(0.3, 0.82, -0.48).Unit },
}
local UNDER_SIGHT, PAST_SIGHT = 0.35, 0.15
local SLIDE_TRAVEL = 0.22
local PUMP_TRAVEL, PUMP_FEEL = 0.3, 0.1
local HAND_HOME = 0.65
local HAND_DIP = 0.25





type Recoil = { Stiff: number, Damp: number, From: number, Speed: number, Peak: number, Back: number, Up: number, Left: number, Roll: number, Push: number }
local RECOIL: { [string]: Recoil } = {
	Pistol = { Stiff = 970, Damp = 0.37, From = 0.6, Speed = 31.7, Peak = 0.026, Back = 0.21, Up = 4.5, Left = 0.8, Roll = 1.5, Push = 0.2 },
	Rifle = { Stiff = 970, Damp = 0.42, From = 0.6, Speed = 32.6, Peak = 0.026, Back = 0.18, Up = 2.2, Left = 0.6, Roll = 1.2, Push = 0.13 },
	Bolt = { Stiff = 620, Damp = 0.42, From = 0.5, Speed = 29.4, Peak = 0.036, Back = 0.28, Up = 5, Left = 1, Roll = 2, Push = 0.16 },
	Magnum = { Stiff = 620, Damp = 0.42, From = 0.5, Speed = 29.4, Peak = 0.036, Back = 0.27, Up = 8, Left = 1, Roll = 2.5, Push = 0.2 },
	Shotgun = { Stiff = 400, Damp = 0.3, From = 0.5, Speed = 21.8, Peak = 0.047, Back = 0.32, Up = 7.5, Left = 1.5, Roll = 2.5, Push = 0.2 },
}
local AIMED = { Stiff = 1600, Damp = 1, From = 0.6, Speed = 56.8, Peak = 0.018 }
local QUICK, QUICKEST = 0.1, 0.35


function GunMotion.Kick(t: number, from: number, speed: number, stiff: number, damp: number): number
	local w = math.sqrt(stiff)
	if damp >= 1 then return (from + (speed + w * from) * t) * math.exp(-w * t) end
	local a, d = damp * w, w * math.sqrt(1 - damp * damp)
	return math.exp(-a * t) * (from * math.cos(d * t) + (speed + a * from) / d * math.sin(d * t))
end
local Kick = GunMotion.Kick



local RUN: { [string]: Pose } = {
	Pistol = Row(0.22, -0.18, 0.2, 8, 6, 12),
	Rifle = Row(0.2, -0.28, 0.1, 0, 14, 10),
}
local SWAY_PER, SWAY_SIDE, SWAY_UP = 0.0005, 0.17, 0.09
local SWAY_ROLL, SWAY_ROLL_MOST = 45, 6
local TURN_MOST = 700
local LAND_PUSH, LAND_PER, LAND_MOST = 37.7, 0.065 / 50, 0.16
local JUMP_PUSH, SEAT_PUSH = 1, 1.2
local DIP_TURN = 25
local SEAT_TURN, SEAT_AT = 2, 0.82
local BREATH, BREATH_RATE = 0.005, 0.25


local HEAVY = { M249 = true, MG42 = true, Minigun = true }
type Gun = {
	State: any, Pistol: boolean, Entry: Pose, EntryTime: number, Track: { Key }, Turn: number,
	Rack: string?, Hand: Vector3, Along: Vector3, Recoil: Recoil, Force: number, Bob: number, Sway: number, SwayStiff: number, Drop: number,
}
local gun: Gun? = nil

local function Describe(state: any, tool: Tool): Gun
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	local pistol = tool:GetAttribute("Hold") ~= "Rifle"
	local racks = GunTiming.RackKind(tool)
	local shells = AmmoTypes.Of(tool) == "Shells"
	local rackless = GunTiming.NoChamber(tool)
	local draw = if racks == "Pump" or base == "Double Barrel" then "Pump" elseif racks ~= "Hand" then "Bolt" elseif pistol then "Pistol" else "Rifle"

	local look = GunSpread.KickLook(GunMods.For(tool), AmmoTypes.Calibre(tool))
	local recoil = if base == "Flare Gun" then "Magnum" elseif shells then "Shotgun"
		elseif pistol then (if look >= 1.5 then "Magnum" else "Pistol") elseif racks ~= "Hand" or look >= 1.5 then "Bolt" else "Rifle"


	local right, bore = tool:GetAttribute("RightHand"), Vector3.new(-0.38, 0, 0)
	local handle, muzzle = tool:FindFirstChild("Handle"), tool:FindFirstChild("Muzzle", true)
	if handle and muzzle and handle:IsA("BasePart") and muzzle:IsA("BasePart") then bore = handle.CFrame:PointToObjectSpace(muzzle.Position) end
	local hand = if pistol then HANDS[base] or HANDS.Pistol else HANDS.Rifle
	local x, z = bore.X + hand.Down, (if typeof(right) == "Vector3" then right.Z else 0) + hand.Ahead
	local sight = tool:GetAttribute("Sight")
	if not pistol and typeof(sight) == "Vector3" then x, z = math.max(x, sight.X + UNDER_SIGHT), math.max(z, sight.Z + PAST_SIGHT) end

	local small = not pistol and AmmoTypes.Of(tool) == "Pistol" and tool:GetAttribute("Category") ~= "Rifle"
	return {
		State = state, Pistol = pistol, Entry = ENTRY[draw], Track = TRACKS[draw],
		EntryTime = if base == "Minigun" then 0.25 elseif tool.Parent and tool.Parent:GetAttribute("HeavyArmour") then ENTRY_SLOW else ENTRY_TIME,
		Turn = if base == "BFG-50" then 0.7 elseif base == "Minigun" then 0.5 elseif HEAVY[base] then 0.8 else 1,
		Rack = if rackless then nil else racks,
		Hand = Vector3.new(x, bore.Y + hand.Left, z), Along = hand.Along,
		Recoil = RECOIL[recoil], Force = if look < 1 or base == "Flare Gun" then 0.8 else 1,
		Bob = if pistol then 1 elseif shells or racks ~= "Hand" then 0.9 else 0.85,
		Sway = if HEAVY[base] then 1.4 elseif pistol then 1 elseif small then 0.85 else 1.15,
		SwayStiff = if HEAVY[base] then 450 else 730,
		Drop = if pistol then 1 else 1.2,
	}
end


function GunMotion.AimTime(tool: Tool): number
	local base = string.match((tool:GetAttribute("SaveId") or tool.Name) .. " - ", "^(.-) %- ")
	local kind = GunTiming.RackKind(tool)
	if HEAVY[base] or kind == "Bolt" or kind == "Lever" then return 0.32 end
	return if AmmoTypes.Of(tool) == "Shells" then 0.28 else 0.25
end


local shots, shotAt = 0, -math.huge
local hipFrom, aimFrom, force, kickLeft, kickRoll = 0, 0, 1, 1, 1

local rackKey: unknown, rackSeen, rackSize = nil, -math.huge, 1
local rackShift, rackTurn = Vector3.zero, Vector3.zero
local oldShift, oldTurn, oldAt = Vector3.zero, Vector3.zero, -math.huge
local lookedAt: CFrame? = nil
local turning = Vector2.zero
local swayX, swayXSpeed, swayY, swayYSpeed = 0, 0, 0, 0
local dip, dipSpeed, landedAt, jumpedAt = 0, 0, 0, 0
local lastReload, seatAt = 0, -math.huge

local function Take(state: any, tool: Tool): Gun
	local new = Describe(state, tool)
	gun = new
	shots, shotAt = tool:GetAttribute("LocalShot") or 0, -math.huge
	rackKey, rackSeen, rackSize = nil, -math.huge, 1
	rackShift, rackTurn, oldAt = Vector3.zero, Vector3.zero, -math.huge
	lastReload = 0
	return new
end


function GunMotion.Rest()
	lookedAt = nil
end


function GunMotion.Look(camera: CFrame, dt: number)
	turning = Vector2.zero
	if not lookedAt or FreeLook.Held then return end
	local way = lookedAt:VectorToObjectSpace(camera.LookVector)
	turning = Vector2.new(math.deg(math.atan2(way.X, -way.Z)), math.deg(math.asin(math.clamp(way.Y, -1, 1)))) / math.max(dt, 1 / 240)
	if turning.Magnitude > TURN_MOST then turning = turning.Unit * TURN_MOST end
end

local LATE = 0.5

local function Racking(state: any, tool: Tool): number?
	local clock = if state.Reload then nil else GunTiming.RackClock(tool, true)
	return if clock and (GunTiming.Frozen() or clock < os.clock() - state.DrawnAt + LATE) then clock else nil
end

local function Pull(state: any, tool: Tool, on: Gun, now: number, still: boolean): (Vector3, Vector3)

	local since = GunTiming.Frozen() or now - state.DrawnAt
	local shift, turn = Vector3.zero, Vector3.zero
	local left = 1 - since / on.EntryTime
	if left > 0 then
		left = left * left * left
		shift = if still then Y * on.Entry.Shift.Y * left else on.Entry.Shift * left
		turn = if still then Vector3.zero else on.Entry.Turn * on.Turn * left
	elseif not on.Rack and since < on.EntryTime + SETTLE_TIME and not still then
		local settle = math.sin(math.pi * (since - on.EntryTime) / SETTLE_TIME)
		shift, turn = Y * 0.02 * settle, X * math.rad(2.5) * settle
	end


	local clock = Racking(state, tool)
	local key = if clock then tool:GetAttribute("LocalRackEnd") else nil
	if key ~= rackKey then
		oldShift, oldTurn, oldAt = rackShift, rackTurn, now
		rackKey, rackSeen = key, now
		rackSize = if now - state.DrawnAt < DRAWN then 1 elseif GunTiming.Cycle(tool) and now - shotAt < DRAWN then WORKED else AGAIN
	end
	rackShift, rackTurn = Vector3.zero, Vector3.zero
	if on.Rack and clock and clock > 0 then
		local size = rackSize * Ease((now - rackSeen) / 0.08) * (if still then 0.25 else 1)
		if shotAt > now - clock then size *= math.exp((shotAt - now) / FADE) end
		local s, t = Sample(on.Track, clock)
		rackShift, rackTurn = s * size, t * size * on.Turn
	end
	local fade = math.exp((oldAt - now) / FADE)
	if fade > 0.01 then rackShift, rackTurn = rackShift + oldShift * fade, rackTurn + oldTurn * fade end
	return shift + rackShift, turn + rackTurn
end


local function Fire(on: Gun, at: number)
	local gap = at - shotAt
	local before = force
	force = on.Force * math.clamp(gap / QUICK, QUICKEST, 1)
	local recoil = on.Recoil
	local hip = if gap < 1 then Kick(gap, hipFrom, recoil.Speed, recoil.Stiff, recoil.Damp) * before / force else 0
	local aim = if gap < 1 then Kick(gap, aimFrom, AIMED.Speed, AIMED.Stiff, AIMED.Damp) * before / force else 0
	hipFrom, aimFrom = math.max(hip, recoil.From), math.max(aim, AIMED.From)
	local function Either(): number return (0.6 + 0.4 * math.random()) * (if math.random() < 0.5 then 1 else -1) end
	kickLeft, kickRoll = Either(), Either()
	shotAt = at
end





function GunMotion.Move(state: any, tool: Tool, grip: Vector3, size: number, aimed: number, running: number, pushMost: number, hasMag: boolean, dt: number): CFrame
	local now = os.clock()
	local on: Gun = if gun and gun.State == state then gun else Take(state, tool)
	local still = GuiService.ReducedMotionEnabled
	local share = if still then 0 else CameraFeel.Share

	local shift, turn = Pull(state, tool, on, now, still)
	local push = 0.3 * rackShift.Z
	local roll = 0.25 * rackTurn.Z


	local count = tool:GetAttribute("LocalShot") or 0
	local fresh = count ~= shots
	if fresh then
		shots = count
		Fire(on, (tool.Parent :: any):GetAttribute("LocalShot") or now)
	end
	local since = now - shotAt
	fresh = fresh and since < 0.15
	if since < 1 then
		local recoil = on.Recoil

		local hip = force * Kick(if fresh then math.min(since, recoil.Peak) else since, hipFrom, recoil.Speed, recoil.Stiff, recoil.Damp)
		local back = force * Kick(if fresh then math.min(since, AIMED.Peak) else since, aimFrom, AIMED.Speed, AIMED.Stiff, AIMED.Damp)
		if still then
			shift += Z * recoil.Back * 0.6 * hip
			back *= 0.6
		else
			shift += Z * recoil.Back * hip
			turn += Vector3.new(math.rad(recoil.Up), math.rad(recoil.Left) * kickLeft, math.rad(recoil.Roll) * kickRoll) * hip
		end
		push += math.min(recoil.Push * back, pushMost * size)
	end


	local step = CameraFeel.Phase
	local walk = CameraFeel.Strength * share * on.Bob * (1 - running)
	if walk > 0.001 then
		shift += Vector3.new(0.08 * math.cos(step), -0.036 * math.cos(2 * step - 0.4), 0) * walk
		turn -= Z * math.rad(1.8) * math.cos(step - 0.5) * walk
	end
	if running > 0.001 then
		local pose = if on.Pistol then RUN.Pistol else RUN.Rifle

		local side = 0.11 * (math.cos(step) + 0.28 * math.cos(2 * step - 2.2)) * share
		local rise = -0.05 * math.cos(2 * step - 0.5) * share
		local beat = math.cos(2 * step - 0.9) * share
		shift += (pose.Shift + Vector3.new(side, rise, 0)) * running
		turn += (pose.Turn - Vector3.new(math.rad(0.8), 0, math.rad(4.5)) * beat) * running
	end


	if not lookedAt then
		swayX, swayXSpeed, swayY, swayYSpeed, dip, dipSpeed = 0, 0, 0, 0, 0, 0
		landedAt, jumpedAt = CameraFeel.LandedAt, CameraFeel.JumpedAt
	end
	lookedAt = workspace.CurrentCamera.CFrame
	local function Behind(rate: number, most: number): number
		return -most * math.tanh(SWAY_PER * rate / most)
	end
	swayX, swayXSpeed = Spring(swayX, swayXSpeed, Behind(turning.X, SWAY_SIDE), on.SwayStiff, 0.7, dt)
	swayY, swayYSpeed = Spring(swayY, swayYSpeed, Behind(turning.Y, SWAY_UP), on.SwayStiff, 0.7, dt)
	local lean = math.clamp(-SWAY_ROLL * swayX * on.Sway, -SWAY_ROLL_MOST, SWAY_ROLL_MOST) * share
	shift += Vector3.new(swayX, swayY, 0) * on.Sway * share
	turn += Z * math.rad(lean)
	roll += math.rad(math.clamp(0.3 * lean, -1, 1))


	if CameraFeel.LandedAt ~= landedAt then
		landedAt = CameraFeel.LandedAt
		dipSpeed -= LAND_PUSH * math.min(CameraFeel.LandSpeed * LAND_PER, LAND_MOST)
	end
	if CameraFeel.JumpedAt ~= jumpedAt then
		jumpedAt = CameraFeel.JumpedAt
		dipSpeed += JUMP_PUSH
	end
	local reload = state.Reload or 0
	if hasMag and reload >= SEAT_AT and lastReload < SEAT_AT and lastReload > 0 then
		dipSpeed += SEAT_PUSH
		seatAt = now
	end
	lastReload = reload
	dip, dipSpeed = Spring(dip, dipSpeed, 0, 256, 0.8, dt)
	shift += Y * (dip * on.Drop + BREATH * math.sin(now * BREATH_RATE * 2 * math.pi)) * share
	turn += X * math.rad(DIP_TURN * dip * on.Drop + SEAT_TURN * math.exp((seatAt - now) / 0.08)) * share


	local free = 1 - (if state.Bash then state.Bash.Off else 0)
	local hip = (1 - aimed) * free
	shift, turn = shift * hip / size, turn * hip
	return CFrame.Angles(0, 0, roll * aimed * free)
		* CFrame.new(shift + Z * push * aimed * free / size + grip)
		* CFrame.Angles(turn.X, turn.Y, turn.Z)
		* CFrame.new(-grip)
end



function GunMotion.Pumped(state: any, tool: Tool, moves: boolean): number
	local clock = Racking(state, tool)
	if not clock or GunTiming.RackKind(tool) ~= "Pump" then return 0 end
	return (if moves then PUMP_TRAVEL else PUMP_FEEL) * GunTiming.SlideOpen(clock / RACK, "Pump")
end



function GunMotion.OffHand(state: any, tool: Tool, rest: Vector3, along: Vector3, under: number, size: number): (Vector3, Vector3)
	local on = gun
	local kind = on and on.Rack
	if not on or on.State ~= state or not kind or kind == "Pump" or kind == "Lever" or state.Reload then return rest, along end
	local clock = Racking(state, tool)
	local marks = GunTiming.Marks[kind]
	local hold, open, down = 0, 0, 0
	if not clock or clock < 0 then

		local ammo = tool:FindFirstChild("Ammo")
		if ammo and ammo:IsA("IntValue") and ammo.Value > 0 then hold = if clock then 1 else Ease((0.7 - (os.clock() - state.DrawnAt)) / 0.15) end
	elseif clock < marks.Release * RACK then
		hold = if rackSize == 1 then 1 else Ease(clock / (marks.Grab * RACK))
		open = GunTiming.SlideOpen(clock / RACK, kind)
	elseif clock < HAND_HOME then

		local u = Ease((clock - marks.Release * RACK) / (HAND_HOME - marks.Release * RACK))
		hold, open, down = 1 - u, 1, HAND_DIP * math.sin(math.pi * u) / size
	end
	if hold <= 0 then return rest, along end
	local slide = on.Hand - X * under - Z * SLIDE_TRAVEL * open
	return rest:Lerp(slide, hold) + X * down, along:Lerp(on.Along, hold).Unit
end


function GunMotion.SlideHold(state: any, under: number, open: number): (Vector3?, Vector3)
	local on = gun
	if not on or on.State ~= state or not on.Rack then return nil, Z end
	return on.Hand - X * under - Z * SLIDE_TRAVEL * open, on.Along
end



function GunMotion.FindPump(tool: Tool, parts: { { any } }): { [any]: boolean }?
	local left = tool:GetAttribute("LeftHand")
	if GunTiming.Cycle(tool) ~= "Pump" or typeof(left) ~= "Vector3" then return nil end
	local function Reach(entry): number
		local at: CFrame, size: Vector3 = entry[2], (entry[1] :: any).Size
		return (math.abs(at.XVector.Z) * size.X + math.abs(at.YVector.Z) * size.Y + math.abs(at.ZVector.Z) * size.Z) / 2
	end
	local pump, best = nil, 0.5
	for _, entry in parts do
		local at: Vector3 = entry[2].Position
		local off = math.abs(at.Z - left.Z)
		if off < best and math.abs(at.Y) < 0.15 and Reach(entry) < 0.6 and entry[1].Name ~= "Muzzle" and not entry[5]:FindFirstAncestor("Mods") then pump, best = entry, off end
	end
	if not pump then return nil end
	local moving = { [pump] = true }
	for _, entry in parts do
		if entry[5]:FindFirstAncestor("Mods") and math.abs(entry[2].Position.Z - pump[2].Position.Z) < Reach(pump) then moving[entry] = true end
	end
	return moving
end



local RELOAD_SHIFT = Vector3.new(-0.25, 0.55, -0.45)
local RELOAD_TURN = Vector3.new(math.rad(18), math.rad(6), math.rad(-40))
local SIDE_MAG = 0.3


function GunMotion.ReloadRoll(tool: Tool, seat: Vector3?): number
	if tool:GetAttribute("TopMag") then return -0.3 end


	return if seat and seat.Y > SIDE_MAG then -1 else 1
end


function GunMotion.Reloading(tool: Tool, gunInCamera: CFrame, reload: number, roll: number, size: number): CFrame
	local amount = Ease(reload / 0.12) * Ease((1 - reload) / 0.15)
	local lift = if tool:GetAttribute("Hold") ~= "Rifle" then 0.35 else 1
	local shift = RELOAD_SHIFT * lift

	if string.match((tool:GetAttribute("SaveId") or tool.Name), "^Minigun") then shift -= Y * shift.Y end
	local pivot = gunInCamera.Position
	return CFrame.new(pivot + shift * amount / size)
		* CFrame.Angles(RELOAD_TURN.X * amount, RELOAD_TURN.Y * amount, RELOAD_TURN.Z * amount * roll)
		* CFrame.new(-pivot) * gunInCamera
end




local HOLD: { [string]: Pose } = {
	Shells = Row(-0.05, 0.02, -0.7, 10, 14, 0),
	Bolt = Row(-0.05, 0.1, -0.95, 8, 14, 0),
}
local NUDGE, NUDGE_TURN = 0.03, math.rad(0.8)
function GunMotion.Loading(gunInCamera: CFrame, grip: Vector3, kind: string, tip: number, up: number, nudge: number, size: number): CFrame
	local pose = HOLD[kind]
	return CFrame.new(grip + (pose.Shift + Y * NUDGE * nudge) * up / size)
		* CFrame.Angles((pose.Turn.X + NUDGE_TURN * nudge) * up, pose.Turn.Y * up, -tip * up)
		* CFrame.new(-grip) * gunInCamera
end


local AWAY_TIME = 0.15
type Leaving = { Model: Model, Parts: { { any } }, At: number, Grip: Vector3, Entry: Pose, Size: number }
local leaving: Leaving? = nil


function GunMotion.PutAway(model: Model, camera: CFrame, grip: Vector3, size: number)
	local entry = if gun then gun.Entry else ENTRY.Rifle
	model.Name = "PutAway"
	local parts = {}
	for _, part in model:GetDescendants() do
		if part:IsA("BasePart") then table.insert(parts, { part, camera:ToObjectSpace(part.CFrame) }) end
	end
	leaving = { Model = model, Parts = parts, At = os.clock(), Grip = grip, Entry = entry, Size = size }
end


function GunMotion.Leave(camera: CFrame?)
	local going = leaving
	if not going then return end
	local u = (os.clock() - going.At) / AWAY_TIME
	if u >= 1 or not camera then
		going.Model:Destroy()
		leaving = nil
		return
	end
	local entry, k = going.Entry, u * u
	local turn = if GuiService.ReducedMotionEnabled then Vector3.zero else entry.Turn * k
	local move = camera * CFrame.new(entry.Shift * k / going.Size + going.Grip) * CFrame.Angles(turn.X, turn.Y, turn.Z) * CFrame.new(-going.Grip)
	for _, part in going.Parts do part[1].CFrame = move * part[2] end
end


function GunMotion.HoldSize(depth: number, normalFov: number, fov: number): Vector3
	return Z * depth * (math.tan(math.rad(normalFov / 2)) / math.tan(math.rad(fov / 2)) - 1)
end

return GunMotion
