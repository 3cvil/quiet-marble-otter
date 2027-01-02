




local Client = script.Parent
local CarCharacter = require(Client:WaitForChild("CarCharacter"))
local CarGears = require(Client:WaitForChild("CarGears"))
local CarTyre = require(Client:WaitForChild("CarTyre"))

local G = 196.2
local MPH = 5280 / 3600


local TURN_MOST = 2.8
local TURN_GAIN, TURN_PUSH = 12, 40
local TRIM_GAIN, TRIM_SLOW, TRIM_MOST = 14, 40, 20
local DRIFT_TRIM, DRIFT_TRIM_MOST = 30, 28
local LEAD = 0.6
local LOCK_MOST = 0.85
local BUILD = 0.45
local ALIGN, ALIGN_MOST = 4, 1.2
local SIDE_GAIN, SIDE_MOST = 7, 170
local BITE = 2.5
local NIP, NIP_FROM = 0.62, 8


local DRIFT_FROM = 16
local LATE = 0.35
local DRIFT_OVER = math.rad(9)
local SWING, LET_GO = 0.7, 0.2
local AGAINST_FROM, AGAINST_TO = 0.4, 1
local FIRM = 2
local FORGET = 2
local FREE_FROM, FREE, LIFT = 0.35, 0.9, 1
local OVER = 0.7
local EASY, CATCH = 0.78, 0.58
local EASY_BEND, CATCH_BEND, OUT_BEND = 0.4, 0.05, -0.15
local HAND = 3.2
local SWUNG, SWUNG_RATE = math.rad(10), 15
local DRIFT_TURN, DRIFT_GAIN, DRIFT_MOST = 1.35, 5, 2.8
local DRIFT_FADE, DRIFT_SCRUB, LOST = 3, 0.35, 32
local HELD_FADE, HELD_BRAKE = 6, 0.12
local DRIFT_KEEP = 0.72
local ALONG_FIRST, ALONG_GAIN, ALONG_MOST = 40, 6, 120
local BEND_FIRST, BEND_NOW, BEND_GAIN, BEND_MOST = 0.4, 0.8, 3, 110
local CAUGHT = 0.85
local LOOSE_FROM, LOOSE_TO = math.rad(12), math.rad(40)


local FLICK_FROM, FLICK_TURN, FLICK_FOR = 20, 3.3, 1.7
local SPIN_MOST, SPIN_UP, SPIN_DOWN = 24, 90, 45
local BURN = 34
local DONUT, DONUT_UP = 2.6, 2.2

local FOLLOW = 5
local SHAKEN_GRIP, SHAKEN_TURN = 0.5, 0.8
local CLIMB = 0.14
local FLAT_TAIL = 45
local REAR_HOLD = 1.3
local HOLD_SPEED = 4
local HAND_BRAKE = 0.8

local CarDrive = {}

export type Read = {
	Forward: number, Side: number, Yaw: number,
	Throttle: number, Steer: number, Handbrake: boolean, Reach: number?,
	Top: number, Reverse: number, Pull: number, Brakes: number,
	Grip: number, Sliding: number, Loose: number,
	Ground: number,
	Shaken: number,
	Climb: number,
	Base: number, Back: number, Half: number,
	Slides: { number },

	Bias: number?,
	Front: number?, Rear: number?,
	Drag: number?,
	Miss: boolean?,
}

function CarDrive.New(character: CarCharacter.Character)
	return {
		Character = character, Box = CarGears.New(),
		Engine = 0,
		Turn = 0, Trim = 0, Bite = 1, Spin = 0, Donut = 0,
		Drifting = false, Straight = 0, Side = 1, Against = 0, Free = 0, Lift = 0, Tap = 99, Pulled = false, Hand = 0, Pace = 0, Bend = 0, Heading = nil :: number?, Curve = 0,
		Flick = 0, FlickFor = 0,
		Tail = 0, Used = 0,

		FrontSpeed = 0, FrontDrive = "Free", FrontGrip = 1,
		RearSpeed = 0, RearDrive = "Free", RearGrip = 1,
		Differ = 0,
		Lock = 0,
		Twist = 0,
		PushSide = 0, PushAlong = 0,
		Braking = false, Burning = false,
	}
end
export type State = typeof(CarDrive.New((nil :: any)))

local function Towards(from: number, to: number, up: number, down: number, dt: number): number
	return from + math.clamp(to - from, -down * dt, up * dt)
end
local function Share(rate: number, dt: number): number return 1 - math.exp(-rate * dt) end
local function Wrap(angle: number): number return math.atan2(math.sin(angle), math.cos(angle)) end


local function Engine(state: State, read: Read, grip: number, dt: number)
	local character, speed, gas = state.Character, read.Forward, read.Throttle
	local way = math.sign(gas)
	local engine = state.Engine + (speed - state.Engine) * Share(FOLLOW, dt)
	if not (math.abs(engine) < 1e4) then engine = speed end
	state.Braking = way ~= 0 and math.abs(speed) > 1.5 and way ~= math.sign(speed)
	local hand = read.Handbrake and not state.Drifting and state.Flick == 0 and speed > -FLICK_FROM
	local rate, target
	if state.Braking or hand then
		target = 0
		rate = math.min(character.Brake * read.Brakes, 0.92 * grip) * G * math.max(if state.Braking then math.max(math.abs(gas), 0.25) else 0, if hand then HAND_BRAKE else 0)
	else
		local most = if way >= 0 then read.Top else read.Reverse
		target = gas * most
		if way ~= 0 then target = way * most * math.sqrt(math.abs(gas)) end
		if way ~= 0 and math.abs(target) > math.abs(engine) then
			rate = read.Pull * character.Pull * math.max(math.abs(gas), 0.3) * (if way > 0 then CarGears.Pull(state.Box, character, read.Top, speed) else 1.2)
			rate *= math.clamp((math.abs(target) - math.abs(speed)) / (0.05 * most) + 0.15, 0.15, 1)
			rate = math.min(rate, 0.85 * grip * G)
			if read.Miss then rate *= 0.1 end
		else
			local share = math.abs(speed) / math.max(read.Top, 1)
			rate = character.Coast * MPH * (0.3 + 0.9 * share + 2 * math.max(0, 1 - math.abs(speed) / 14))
		end
	end
	state.Engine = if target > engine then math.min(engine + rate * dt, target) else math.max(engine - rate * dt, target)
	return rate
end



function CarDrive.Air(state: State, read: Read, ended: boolean, now: number, dt: number)
	Engine(state, read, read.Grip, dt)
	CarGears.Step(state.Box, state.Character, read.Top, state.Engine, read.Throttle, now, dt)
	state.Twist, state.PushSide, state.PushAlong, state.Used, state.Spin, state.Differ = 0, 0, 0, 0, 0, 0
	state.FrontSpeed, state.RearSpeed, state.FrontDrive, state.RearDrive = state.Engine, state.Engine, "Turn", "Turn"
	state.FrontGrip, state.RearGrip = read.Grip, read.Grip
	state.Heading = nil
	if ended then state.Turn, state.Trim, state.Bend, state.Curve, state.Tail, state.Drifting, state.Flick = 0, 0, 0, 0, 0, false, 0 end
end

function CarDrive.Step(state: State, read: Read, now: number, dt: number)
	local character = state.Character
	local forward, side, steer, gas = read.Forward, read.Side, read.Steer, math.max(read.Throttle, 0)
	local pace = math.sqrt(forward * forward + side * side)
	local along = math.abs(forward)
	local slip = math.atan2(-side, math.max(forward, 0.1))

	local trail = side - read.Yaw * read.Back
	local tailSlip = math.atan2(-trail, math.max(forward, 0.1))
	local grip = read.Grip * read.Ground
	local steady = 1 - SHAKEN_TURN * read.Shaken
	local uphill = math.max(read.Climb * math.sign(read.Throttle), 0)
	local climbing = uphill > CLIMB
	local front, rear = climbing or character.Drive ~= "Rear", climbing or character.Drive ~= "Front"
	local rate = Engine(state, read, grip, dt)
	local bias = read.Bias or 0
	local frontKeeps, rearKeeps = if climbing then 1 else read.Front or 1, if climbing then 1 else read.Rear or 1
	CarGears.Step(state.Box, character, read.Top, if forward < -1 then forward else math.max(forward, state.Engine) + state.Spin, read.Throttle, now, dt)


	local bending = 0
	if pace > 6 then

		local was = state.Heading
		state.Heading = slip
		if was and dt > 0 then bending = read.Yaw - Wrap(slip - was) / dt end
		if not (math.abs(bending) < 50) then bending = read.Yaw end
		state.Curve += (bending - state.Curve) * Share(14, dt)
	else
		state.Heading, state.Curve = nil, 0
	end


	local steered = math.abs(steer) > 0.1
	local against = steered and steer * state.Side < 0
	local pulled = read.Handbrake and not state.Pulled
	state.Pulled = read.Handbrake
	state.Tap = if read.Handbrake then 0 else state.Tap + dt
	if state.Drifting then
		state.Hand += math.clamp(steer - state.Hand, -HAND * dt, HAND * dt)
		state.Against = if against then math.min(state.Against + dt * math.min(math.abs(steer) * FIRM, 1), AGAINST_TO) else math.max(state.Against - dt * (if steered then FORGET else 0), 0)
		if against and pulled then
			state.Side, state.Against, state.Straight, against = -state.Side, 0, -OVER, false
		end
		state.Free = if steered then 0 else state.Free + dt
		state.Lift = if gas > 0.1 then 0 else state.Lift + dt
		local kept = if steered then state.Against < AGAINST_FROM else state.Free < FREE
		local pulling = read.Handbrake and (steered or state.Free < FREE or slip * state.Side > DRIFT_OVER)
		state.Straight = if pulling or ((steered or kept) and math.abs(slip) > DRIFT_OVER) then math.min(state.Straight, 0) elseif against and kept then state.Straight else state.Straight + dt
		state.Drifting = forward > DRIFT_FROM * 0.6 and (if read.Handbrake then pulling else state.Lift < LIFT and state.Straight < (if kept then SWING else LET_GO))
	elseif state.Tap < LATE and forward > DRIFT_FROM and steered then
		state.Tap, state.Hand = 99, steer
		state.Drifting, state.Straight, state.Pace, state.Bend = true, 0, pace, 0
		state.Side, state.Against, state.Free, state.Lift, against = math.sign(steer), 0, 0, 0, false
	end
	if state.Flick == 0 then
		if read.Handbrake and forward < -FLICK_FROM and math.abs(steer) > 0.4 then state.Flick, state.FlickFor = -math.sign(steer), 0 end
	else
		state.FlickFor += dt
		if state.FlickFor > FLICK_FOR or pace < 6 or (forward > 0 and math.abs(slip) < math.rad(25)) then state.Flick = 0 end
	end
	local ahead = read.Base - read.Back
	local nose = math.sqrt(forward * forward + (side + read.Yaw * ahead) ^ 2)
	state.Burning = read.Handbrake and gas > 0.5 and (if state.Burning then nose < HOLD_SPEED + 2 * math.abs(state.Donut) else pace < 1) and rear
	state.Donut = if state.Burning and steered then Towards(state.Donut, steer * DONUT, DONUT_UP, DONUT_UP * 2, dt) else 0


	local wanting = state.Braking and rate / (G * math.max(grip, 0.1)) or 0
	local hold = character.Hold * G * grip * CarTyre.Left(wanting * 0.75) * (1 - character.Wide * gas * math.min(along / 30, 1)) * frontKeeps
	local tight = character.Slow * (if read.Handbrake and along > NIP_FROM then NIP else 1)
	local most = math.min(along / tight, hold / math.max(pace, 1), TURN_MOST)
	local used = math.min(math.abs(state.Turn) * pace / math.max(hold, 1), 2)
	state.Used = used


	local wild = 1 + (1 - math.min(grip, 1)) * 1.5
	local tail = character.Tail * gas * math.clamp(1.35 - along / math.max(read.Top, 1), 0.35, 1)
	if state.Braking then tail += if character.Drive == "Front" then 1.5 else 3 end
	local reach = read.Reach or 1
	tail = math.rad((tail * wild + 1.5) * reach + FLAT_TAIL * (1 - rearKeeps)) * math.sign(state.Turn) * math.clamp((used / reach - 0.55) / 0.45, 0, 1)
	if along < 10 then tail = 0 end
	state.Tail += (tail - state.Tail) * Share(5, dt)
	local loose = math.clamp(math.abs(state.Tail) / math.rad(8), 0, 1)

	local turning
	local curve
	state.PushAlong = 0
	if state.Flick ~= 0 then
		state.Bite = 0
		turning = state.Flick * FLICK_TURN
		state.PushSide = 0
		state.Turn = 0
	elseif state.Donut ~= 0 then
		turning = state.Donut
		state.PushSide = math.clamp((-turning * ahead - side) * SIDE_GAIN, -SIDE_MOST, SIDE_MOST)
		state.PushAlong = math.clamp(read.Yaw * read.Yaw * ahead - forward * SIDE_GAIN, -SIDE_MOST, SIDE_MOST)
		state.Turn = 0
	elseif state.Drifting then
		state.Bite = 0
		local into = state.Hand * state.Side
		local caught = math.clamp((state.Against - AGAINST_FROM) / (AGAINST_TO - AGAINST_FROM), 0, 1)
		local left = (1 - caught) * (1 - math.clamp((state.Free - FREE_FROM) / (FREE - FREE_FROM), 0, 1))
		local share = (if into < 0 then EASY + (EASY - CATCH) * into else EASY + (1 - EASY) * into) * left
		local angle = state.Side * share * math.rad(if read.Handbrake then character.Held else character.Drift)

		local swing = math.clamp(-state.Side * slip / SWUNG, 0, 1)
		if swing > 0 then
			local kept = math.exp(-SWUNG_RATE * swing * dt)
			state.Trim *= kept
			state.Bend *= kept
		end
		local out = CATCH_BEND + (OUT_BEND - CATCH_BEND) * caught
		local round = state.Side * (if into < 0 then EASY_BEND + (EASY_BEND - out) * into else EASY_BEND + (1 - EASY_BEND) * into) * math.max(1 - state.Free / FREE_FROM, 0)
		local bend = math.clamp(round + bias * 0.5, -1, 1) * math.min(DRIFT_TURN, pace / character.Slow, 1.2 * hold / math.max(pace, 1)) * (1 - swing)
		state.Turn = bend
		turning = math.clamp(bend + math.min(DRIFT_GAIN, 0.25 / dt) * (angle - slip), -DRIFT_MOST, DRIFT_MOST)

		local floor = if gas > 0.1 and not read.Handbrake then DRIFT_KEEP * read.Top * math.sqrt(gas) else 0
		local fade = if gas <= 0.1 then LOST else DRIFT_FADE + DRIFT_SCRUB * (state.Pace - floor)
		if read.Handbrake then
			local brakes = character.Brake * read.Brakes * G
			fade = math.max(if gas <= 0.1 then LOST else 0, (HELD_FADE + HELD_BRAKE * brakes) * left + HAND_BRAKE * brakes * (1 - left))
		end
		state.Pace = if state.Pace > floor then math.max(state.Pace - fade * dt, floor)
			else math.min(state.Pace + read.Pull * dt, floor)
		if math.abs(state.Pace - pace) > 12 then state.Pace = pace + 12 * math.sign(state.Pace - pace) end
		local on = math.clamp((state.Pace - pace) * ALONG_GAIN + ALONG_FIRST * gas, -30, ALONG_MOST)
		state.Bend = math.clamp(state.Bend + (bend - state.Curve) * pace * BEND_GAIN * math.min(dt, 0.1), -BEND_MOST, BEND_MOST)

		local cos, sin = math.cos(slip), math.sin(slip)
		local inward = math.clamp((bend * BEND_FIRST + (bend - state.Curve) * BEND_NOW) * pace + state.Bend, -BEND_MOST, BEND_MOST)
		state.PushAlong = on * cos + inward * sin
		state.PushSide = -on * sin + inward * cos
		curve = turning * 0.5
	else
		state.Bite = math.min(state.Bite + dt * BITE, 1)
		local wanted = math.clamp(steer + bias, -1, 1) * most * (if forward < 0 then -1 else 1) * (0.4 + 0.6 * state.Bite)
		state.Turn += (wanted - state.Turn) * Share(1 / (character.Build * BUILD * (if math.abs(wanted) < math.abs(state.Turn) then 0.7 else 1)), dt)
		turning = state.Turn
		if forward > 8 and math.abs(slip) < 1 then turning += math.clamp((state.Tail - tailSlip) * ALIGN, -ALIGN_MOST, ALIGN_MOST) end
		local keep = if forward > 8 then -pace * math.sin(state.Tail) else 0
		state.PushSide = math.clamp((keep - trail) * SIDE_GAIN, -SIDE_MOST * grip, SIDE_MOST * grip) * state.Bite * steady
	end


	local real = read.Yaw
	local limit = if state.Drifting then DRIFT_TRIM_MOST else TRIM_MOST
	if state.Flick ~= 0 or (not state.Drifting and (math.abs(turning) < 0.1 or turning * state.Trim < 0)) or state.Trim ~= state.Trim then
		state.Trim = 0
	else
		state.Trim = math.clamp(state.Trim + (turning - real) * (if state.Drifting then DRIFT_TRIM else TRIM_GAIN + (TRIM_SLOW - TRIM_GAIN) * math.clamp((45 - along) / 20, 0, 1)) * math.min(dt, 0.1), -limit, limit)
	end
	state.Twist = math.clamp((turning - real) * math.min(TURN_GAIN, 0.5 / dt) + state.Trim, -TURN_PUSH, TURN_PUSH) * steady


	local racing = 0
	if state.Burning then racing = BURN
	elseif gas > 0.85 and not state.Braking and not read.Handbrake and not state.Drifting and not climbing and forward > -1 then
		local until_ = 12 + 14 * character.Launch
		racing = character.Launch * SPIN_MOST * math.clamp(1 - forward / until_, 0, 1) + (if grip < 0.75 then 10 * math.clamp(1 - forward / 30, 0, 1) else 0)
		if rear then racing += loose * 7 * math.clamp(character.Tail / 8, 0, 1) end
		racing *= math.clamp((read.Top - forward) / 6, 0, 1)
	end
	state.Spin = Towards(state.Spin, racing, SPIN_UP, SPIN_DOWN, dt)


	local frontGrip = CarTyre.Friction(read.Grip, read.Sliding, read.Slides[1])
	local rearGrip = if along > 26 then read.Grip * REAR_HOLD else CarTyre.Friction(read.Grip, read.Sliding, read.Slides[2])
	if state.Drifting then
		rearGrip = read.Sliding * read.Loose
		if not read.Handbrake then
			local caught = if state.Free < FREE then math.clamp((math.abs(slip) - LOOSE_FROM) / (LOOSE_TO - LOOSE_FROM), 0, 1) else 1
			rearGrip += (read.Grip * (if state.Free >= FREE then REAR_HOLD else CAUGHT) - rearGrip) * caught
		end
	elseif state.Flick ~= 0 then
		frontGrip, rearGrip = 0.3, 0.3
	elseif state.Burning then
		rearGrip = 0.12
	else
		if read.Handbrake then rearGrip = math.min(rearGrip, read.Sliding * 0.7) end
		rearGrip += (0.75 * read.Sliding - rearGrip) * loose
		if state.Spin > 3 then

			local needs = math.clamp((rate / G + uphill / math.max(read.Ground, 0.3)) / (if front and rear then 1 else 0.5) * 1.1, 0.2, read.Grip)
			local share = math.clamp((state.Spin - 3) / 5, 0, 1)
			if rear then rearGrip += (math.min(needs, rearGrip) - rearGrip) * share end
			if front then frontGrip += (math.min(needs, frontGrip) - frontGrip) * share end
		end
	end

	local short = if state.Drifting or state.Flick ~= 0 then 0 else math.clamp((math.abs(turning) * read.Base / math.max(along, 1) - 0.8) / 0.4, 0, 1) * math.clamp((45 - along) / 15, 0, 1)
	state.FrontGrip, state.RearGrip = frontGrip - (frontGrip - 0.6 * read.Grip) * short, rearGrip + (math.min(rearGrip, 0.6 * read.Grip) - rearGrip) * short

	local loosened = 1 - SHAKEN_GRIP * read.Shaken
	state.FrontGrip *= loosened * frontKeeps
	state.RearGrip *= loosened * rearKeeps
	if read.Drag then state.PushAlong -= math.sign(forward) * read.Drag end


	local held = state.Braking or (read.Throttle == 0 and along < HOLD_SPEED)
	local wheels = state.Engine + state.Spin * (if read.Throttle < 0 then -1 else 1)
	state.FrontSpeed, state.RearSpeed = wheels, wheels
	state.FrontDrive = if held or front then "Turn" else "Free"
	state.RearDrive = if held or rear then "Turn" else "Free"
	if state.Burning then
		state.FrontSpeed, state.FrontDrive, state.RearSpeed, state.RearDrive = 0, "Turn", state.Spin, "Turn"
	elseif state.Flick ~= 0 then
		state.FrontDrive, state.RearDrive = "Free", "Free"
	elseif read.Handbrake then
		state.RearDrive, state.RearSpeed = "Lock", 0
		if state.Drifting and not state.Braking then state.FrontDrive = "Free"
		elseif forward > -FLICK_FROM then state.FrontDrive, state.FrontSpeed = "Turn", state.Engine
		end
	elseif state.Drifting then
		state.FrontDrive = "Free"
		state.RearDrive = if rear then "Turn" else "Free"
		state.RearSpeed = math.min(pace, state.Pace) + 6 * math.min(math.abs(slip) / LOOSE_FROM, 1)
	end


	local turn = curve or (state.Turn + math.clamp(turning - real, -1, 1) * LEAD) * (if forward < 0 then -1 else 1)
	local lock = math.atan2(turn * read.Base, math.max(pace, 6))
	if along < 6 then lock = steer * math.atan2(read.Base, character.Slow) end
	if forward > 8 then lock -= math.clamp(if state.Drifting then slip else tailSlip, -0.72, 0.72) * (if state.Drifting then 1 else 0.6) end
	state.Lock = math.clamp(lock, -LOCK_MOST, LOCK_MOST)
	if state.FrontDrive == "Turn" and along > HOLD_SPEED then state.FrontSpeed /= math.cos(state.Lock) end
	state.Differ = if along > HOLD_SPEED then read.Yaw * read.Half else 0
end

return CarDrive
