--!strict



local BandagePose = {}

BandagePose.TIME = 3.2
BandagePose.BANDS = 4
BandagePose.SIDES = 4


local RAISED, WOUND, TIGHT = 0.12, 0.78, 0.88

local LEFT, RIGHT = Vector3.new(-1.25, 0.4, -0.5), Vector3.new(1.3, 0.45, -0.35)
local FOREARM = Vector3.new(0.85, -0.1, -0.8).Unit
local HAND = 1.5
local STRETCH = 0.6
local OUTSIDE, TURNS = 43, { -60, 120 }
local NECK, HEAD = Vector3.new(0, 1, 0), Vector3.new(0, 0.5, 0)
local LOOK = { Down = 24, Left = 16 }
local WRIST, PITCH, BAND = -0.72, 0.2, 0.25
local ROLL = { From = 0.34, To = 0.2, Wide = 0.5 }
local HALF_ARM = 0.5
local PULL = Vector3.new(0.75, -0.35, -0.1)
local CHEST = -0.5

local UP = (Vector3.yAxis - FOREARM * FOREARM.Y).Unit
local SIDE = FOREARM:Cross(UP)

export type Pose = {
	Head: CFrame, Left: CFrame, Right: CFrame,
	Roll: CFrame, Across: number,
	Strip: { From: Vector3, To: Vector3 }?,
	Pieces: number,
}

local function Ease(x: number): number
	x = math.clamp(x, 0, 1)
	return x * x * (3 - 2 * x)
end

local function Share(done: number, from: number, to: number): number return math.clamp((done - from) / (to - from), 0, 1) end


local LEFT_ARM = CFrame.fromMatrix(LEFT + FOREARM * (HAND - 1), SIDE, -FOREARM, -UP)

local function Round(turn: number, out: number): Vector3
	local side = math.sin(turn)
	return UP * math.cos(turn) * out + SIDE * side * out * (if side > 0 then 0.9 else 1)
end

local function Along(y: number): Vector3 return LEFT_ARM * Vector3.new(0, y, 0) end


function BandagePose.Piece(n: number, arm: number?): (CFrame, Vector3)
	local half = arm or HALF_ARM
	local band, side = (n - 1) // BandagePose.SIDES, (n - 1) % BandagePose.SIDES
	local thick = 0.04 + band * 0.006
	local tilt = CFrame.Angles(0, 0, math.rad(if band % 2 == 0 then 4 else -3))
	local out = half + thick / 2
	local at = CFrame.new(0, WRIST + PITCH * band, 0) * CFrame.Angles(0, math.rad(90 + 90 * side), 0) * CFrame.new(0, 0, out) * tilt
	return at, Vector3.new(half * 2 + thick * 2, BAND, thick)
end


function BandagePose.At(done: number, arm: number?): Pose
	local thick = arm or HALF_ARM
	local raise = Ease(done / RAISED)
	local wound = Share(done, RAISED, WOUND)
	local tight = Ease(Share(done, WOUND, TIGHT))
	local pat = Share(done, TIGHT, 1)

	local around = wound * BandagePose.BANDS
	local turn = math.pi / 2 - around * math.pi * 2
	local half = ROLL.From + (ROLL.To - ROLL.From) * wound
	local y = WRIST + PITCH * math.clamp(around - 0.5, 0, BandagePose.BANDS - 1)
	local onArm = Along(y) + Round(turn, thick)
	local roll = Along(y) + Round(turn, thick + half + 0.06)
	roll += PULL * tight + (1 - raise) * Vector3.new(0.5, -0.5, 0.1)

	if pat > 0 then roll = roll:Lerp(Along(WRIST + PITCH * 1.5) + Round(math.pi * 0.25, thick + 0.25 + 0.25 * math.abs(math.cos(pat * math.pi * 2))), Ease(pat * 4)) end

	roll -= Vector3.new(0, 0, math.max(roll.Z + half - CHEST, 0))

	local way = roll - RIGHT
	local out = math.clamp(way.Magnitude - HAND, 0, STRETCH)
	way = way.Unit
	local shoulder = RIGHT + way * out
	local z = UP - way * UP:Dot(way)
	z = -z.Unit
	local right = CFrame.fromMatrix(shoulder + way * (HAND - 1), (-way):Cross(z), -way, z)

	local pull = math.sin(tight * math.pi)
	return {
		Head = CFrame.new(NECK) * CFrame.Angles(0, math.rad(LOOK.Left), 0) * CFrame.Angles(math.rad(-LOOK.Down - 6 * pull), 0, 0) * CFrame.new(HEAD),
		Left = LEFT_ARM,
		Right = right,
		Roll = CFrame.fromMatrix(roll, FOREARM, UP),
		Across = half * 2,
		Strip = if done > RAISED and pat <= 0 then { From = onArm, To = roll } else nil,
		Pieces = math.floor(around * BandagePose.SIDES + 1e-6),
	}
end


function BandagePose.Turn(eye: Vector3): number
	local left = math.deg(math.atan2(-eye.X, -eye.Z)) - OUTSIDE
	if left < TURNS[1] - 90 then left += 360 end
	return math.rad(math.clamp(left, TURNS[1], TURNS[2]))
end

BandagePose.Wide = ROLL.Wide
BandagePose.Strip = BAND

return BandagePose
