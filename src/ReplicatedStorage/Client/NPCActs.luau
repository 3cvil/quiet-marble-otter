--!strict












local NPCActs = {}

local V = Vector3.new
local ZERO = Vector3.zero





type Arm = Vector3 | string | { Till: Vector3?, Bag: Vector3? }
type Key = {
	At: number, Fast: number?,
	Right: Arm?, Left: Arm?,
	Body: Vector3?, Head: Vector3?,
	Step: Vector3?,
	Drop: number?,
	Shrug: number?,
	Face: number?, Look: number?,
	Shake: { Right: Vector3?, Left: Vector3?, Head: Vector3?, Rate: number }?,
	Bag: string?,
	Cash: string?,
	Gun: boolean?, Spin: boolean?,
}
export type Act = { Keys: { Key }, Loop: { number }?, Fear: number, Cross: boolean?, Length: number? }

export type Context = {
	Target: Vector3?,
	Top: number,
	Till: Vector3?,
	Turn: number,
	OneHand: boolean?,
	Fore: number?,
	Room: number?,
	Hand: CFrame?,
}

local UPS: { { Vector3 } } = {
	{ V(168, 0, 26), V(164, 0, 18) },
	{ V(162, 0, 54), V(166, 0, 48) },
	{ V(160, 0, 56), V(166, 0, 18) },
	{ V(170, 0, 38), V(158, 0, 44) },
}
local HANG = V(3, 0, 3)
local COVER = V(156, 0, 5)
local AHEAD = V(0, 0, -0.35)
local LOW = 1.55

local OFF_WALL = V(0, 0, -0.52)
local ASIDE = V(0.3, 0, 0.03)


local function Ducked(from: number): { Key }
	return {
		{ At = from, Step = ASIDE, Fast = 1.7, Right = COVER, Left = COVER, Body = V(4, 0, 0), Shrug = 0.1, Face = 0 },
		{ At = from + 0.17, Step = ASIDE, Right = COVER, Left = COVER, Body = V(3, 0, 0), Head = V(-16, 0, 0), Drop = LOW, Face = 0, Look = 0.15 },

		{ At = from + 7, Step = ASIDE, Right = COVER, Left = COVER, Body = V(2, 0, 0), Head = V(4, 0, 0), Drop = 0.75, Face = 0, Look = 1, Fast = 0.6 },
		{ At = from + 7.9, Step = ASIDE, Right = COVER, Left = COVER, Body = V(2, 0, 0), Head = V(2, 24, 0), Drop = 0.75, Face = 0, Look = 0 },
		{ At = from + 8.7, Step = ASIDE, Right = COVER, Left = COVER, Body = V(3, 0, 0), Head = V(-16, 0, 0), Drop = LOW, Face = 0, Look = 0.15, Fast = 1.3 },
	} :: any
end

local function Joined(first: { Key }, second: { Key }): { Key }
	local all = table.clone(first)
	for _, key in second do table.insert(all, key) end
	return all
end


NPCActs.Acts = {


	Robbed = {
		Fear = 1,
		Loop = { 1.95, 3.1 },
		Keys = {
			{ At = 0, Fast = 1.9, Right = V(0, 0, 30), Left = V(0, 0, 24), Body = V(7, 0, 0), Head = V(-6, 0, 0), Shrug = 0.16, Step = ASIDE, Face = 0 },
			{ At = 0.12, Fast = 1.25, Right = "Up", Left = "Up", Body = V(4, 0, 0), Head = V(-3, 0, 0), Shrug = 0.12, Step = ASIDE, Face = 0, Bag = "Thrown" },

			{ At = 0.95, Fast = 1.2, Right = "Up", Left = "Up", Body = V(6, 0, 0), Head = V(-12, 0, 0), Shrug = 0.12, Step = ASIDE, Look = 0.4, Face = 0, Bag = "Thrown" },

			{ At = 1.32, Fast = 1.25, Right = { Bag = V(0.5, 0.28, 0) }, Left = { Bag = V(-0.75, 0.32, 0) }, Body = V(-3, 0, 0), Head = V(-14, 0, 0), Drop = -0.3, Look = 0.3, Bag = "Counter" },
			{ At = 1.62, Fast = 1.2, Right = { Bag = V(0.55, 0.28, 0) }, Left = { Bag = V(0, 0.3, 0) }, Body = V(-4, -3, 0), Head = V(-15, -4, 0), Drop = -0.3, Look = 0.2, Bag = "Counter" },

			{ At = 1.95, Fast = 1.25, Right = { Bag = V(0.55, 0.28, 0) }, Left = { Till = V(0.05, 0.4, 0.1) }, Body = V(-2, 5, 3), Head = V(-10, 26, 0), Drop = -0.3, Look = 0.25, Bag = "Counter" },
			{ At = 2.13, Fast = 1.2, Right = { Bag = V(0.55, 0.28, 0) }, Left = { Till = ZERO }, Body = V(-4, 6, 4), Head = V(-12, 30, 0), Drop = -0.3, Look = 0.15, Bag = "Counter",
				Shake = { Left = V(0, 5, 0), Rate = 5 } },

			{ At = 2.4, Fast = 1.25, Right = { Bag = V(0.55, 0.28, 0) }, Left = { Till = V(0.35, 0.6, 0.2) }, Body = V(0, 3, 2), Drop = -0.3, Bag = "Counter", Cash = "Left" },
			{ At = 2.55, Fast = 1.25, Right = { Bag = V(0.55, 0.3, 0) }, Left = { Bag = V(-0.45, 0.75, 0) }, Body = V(-2, -2, 0), Head = V(-10, 4, 0), Drop = -0.3, Look = 0.5, Bag = "Counter", Cash = "Left" },
			{ At = 2.74, Fast = 1.4, Right = { Bag = V(0.55, 0.26, 0) }, Left = { Bag = V(-0.35, 0.2, 0) }, Body = V(-5, -2, 0), Head = V(-13, 2, 0), Drop = -0.3, Look = 0.3, Bag = "Counter", Cash = "Left" },

			{ At = 2.9, Fast = 1.2, Right = { Bag = V(0.55, 0.28, 0) }, Left = { Bag = V(-0.45, 0.6, 0) }, Body = V(-1, 0, 0), Head = V(-2, 0, 0), Drop = -0.3, Bag = "Counter", Shake = { Head = V(0, 4, 0), Rate = 2.6 } },
		},
	},

	Done = {
		Fear = 1,
		Loop = { 1.87, 10.4 },
		Keys = Joined({
			{ At = 0, Fast = 1.5, Right = { Bag = V(0.6, 0.28, 0) }, Left = { Bag = V(0, 0.3, 0) }, Body = V(-2, 0, 0), Head = V(-12, 0, 0), Drop = -0.3, Look = 0.3, Bag = "Counter" },
			{ At = 0.18, Fast = 1.5, Right = { Bag = V(0.6, 0.3, 0.1) }, Left = { Bag = V(-0.7, 0.3, 0.1) }, Body = V(1, 0, 0), Drop = -0.3, Bag = "Counter" },
			{ At = 0.38, Fast = 1.6, Right = { Bag = V(0.55, 0.45, -0.75) }, Left = { Bag = V(-0.65, 0.45, -0.75) }, Body = V(-8, 0, 0), Drop = -0.35, Bag = "Back" },
			{ At = 0.62, Fast = 1.2, Right = "Up", Left = "Up", Body = V(5, 0, 0), Shrug = 0.14, Step = ASIDE, Face = 0.5, Bag = "Back", Shake = { Head = V(0, 7, 0), Rate = 2.2 } },
		}, Ducked(1.7)),
	},
	Cower = { Fear = 1, Loop = { 0.17, 8.7 }, Keys = Ducked(0) },
	Duck = { Fear = 0.7, Keys = { Ducked(0)[1], Ducked(0)[2] } },

	Empty = {
		Fear = 0.7,
		Length = 2.6,
		Keys = {
			{ At = 0, Fast = 1.7, Right = V(0, 0, 40), Left = V(0, 0, 34), Body = V(5, 0, 0), Shrug = 0.14, Step = ASIDE, Face = 0 },
			{ At = 0.12, Fast = 1.2, Right = V(160, 0, 66), Left = V(160, 0, 60), Body = V(3, 0, 0), Shrug = 0.1, Step = ASIDE, Shake = { Head = V(0, 12, 0), Rate = 1.7 } },
			{ At = 1.5, Right = V(154, 0, 66), Left = V(154, 0, 56), Body = V(2, 0, 0), Shrug = 0.2, Step = ASIDE, Head = V(0, 0, 7) },
		},
	},

	Gun = {
		Fear = 0,
		Cross = true,
		Keys = {
			{ At = 0, Fast = 3, Right = V(0, 0, 10), Left = V(2, 0, 10), Body = V(-3, 0, -8), Shrug = -0.12, Drop = 0.2, Face = 0.4 },
			{ At = 0.075, Fast = 3, Right = V(18, 0, 84), Left = V(0, 0, 16), Body = V(0, 0, -3), Gun = true, Face = 0.8 },
			{ At = 0.135, Fast = 2.7, Right = "Aim", Left = "Hold", Body = V(-3, 0, 0), Gun = true },
		},
	},

	Aim = { Fear = 0, Keys = { { At = 0, Fast = 2.2, Right = "Aim", Left = "Hold", Body = V(-3, 0, 0), Gun = true } } },

	Twirl = {
		Fear = 0,
		Length = 1.15,
		Keys = {
			{ At = 0, Fast = 1.6, Right = V(12, 0, 66), Left = "Hang", Body = V(4, 0, 0), Head = V(2, 0, -5), Gun = true, Spin = true, Face = 0.6 },
			{ At = 0.62, Fast = 1.8, Right = V(0, 0, 8), Left = "Hang", Body = V(-2, 0, -6), Shrug = -0.1, Drop = 0.15, Gun = true, Look = 0.4, Face = 0.2 },
			{ At = 0.84, Right = "Hang", Left = "Hang", Body = V(3, 0, 0), Head = V(4, 0, 0), Face = 0 },
		},
	},

	Tuck = {
		Fear = 0.3,
		Cross = true,
		Length = 0.9,
		Keys = {
			{ At = 0, Fast = 1.6, Right = V(10, 0, 76), Left = V(0, 0, 30), Gun = true, Face = 0.3 },
			{ At = 0.18, Fast = 1.8, Right = V(0, 0, 8), Left = "Hang", Body = V(-3, 0, -7), Drop = 0.25, Gun = true, Look = 0.5, Face = 0 },
			{ At = 0.42, Right = "Hang", Left = "Hang" },
		},
	},

	Held = {
		Fear = 1,
		Keys = {
			{ At = 0, Step = OFF_WALL, Fast = 1.7, Right = V(50, 0, 24), Left = V(46, 0, 22), Body = V(3, 0, 0), Head = V(-6, 0, 0), Shrug = 0.14 },
			{ At = 0.12, Step = OFF_WALL, Fast = 1.1, Right = V(132, -4, 14), Left = V(120, -6, 16), Body = V(3, 0, -2), Shrug = 0.1 },
			{ At = 1.1, Step = OFF_WALL, Right = V(124, -4, 18), Left = V(126, -4, 14), Body = V(2, 0, 2), Shrug = 0.06, Shake = { Head = V(0, 7, 0), Rate = 1.8 } },
		},
	},

	Paid = {
		Fear = 0.8,
		Length = 3.4,
		Keys = {
			{ At = 0, Step = OFF_WALL, Right = V(24, 4, 10), Left = V(112, -4, 16), Body = V(-3, -6, -4), Head = V(-20, -18, 0), Look = 0.2, Shake = { Right = V(6, 0, 3), Rate = 3.4 } },
			{ At = 0.7, Step = OFF_WALL, Fast = 1.2, Right = V(88, 4, 4), Left = V(104, -4, 18), Body = V(-8, 3, 0), Head = V(0, 0, 0), Cash = "Right" },
			{ At = 1.35, Step = OFF_WALL, Right = V(82, -2, 8), Left = V(60, 0, 16), Body = V(-3, 2, 0) },
			{ At = 1.8, Step = OFF_WALL, Fast = 0.6, Right = V(34, 10, 6), Left = V(32, 10, 6), Body = V(-4, 0, 2), Head = V(-22, 8, 6), Look = 0.1, Shake = { Head = V(0, 5, 0), Rate = 0.9 } },
		},
	},

	Nothing = {
		Fear = 0.8,
		Length = 3.2,
		Keys = {
			{ At = 0, Step = OFF_WALL, Right = V(24, 0, 10), Left = V(24, 0, 10), Body = V(-3, 0, 0), Head = V(-22, 0, 0), Look = 0.2, Shake = { Right = V(5, 0, 3), Left = V(-5, 0, 3), Rate = 3.2 } },
			{ At = 0.7, Step = OFF_WALL, Fast = 1.2, Right = V(46, 0, 46), Left = V(46, 0, 42), Body = V(3, 0, 0), Shrug = 0.2, Shake = { Head = V(0, 13, 0), Rate = 1.5 } },
			{ At = 2, Step = OFF_WALL, Fast = 0.6, Right = V(30, 8, 8), Left = V(30, 8, 8), Body = V(-2, 0, 0), Head = V(-18, -10, -4), Look = 0.2 },
		},
	},

	Again = {
		Fear = 0.4,
		Length = 2.8,
		Keys = {
			{ At = 0, Step = OFF_WALL, Right = V(74, -10, 22), Left = V(30, 0, 10), Body = V(3, 0, 0), Head = V(8, 0, 4), Shrug = 0.12 },
			{ At = 0.5, Step = OFF_WALL, Right = V(84, -16, 24), Left = V(30, 0, 10), Body = V(2, 0, 2), Head = V(0, 0, 6), Shake = { Right = V(12, 0, 0), Rate = 2 } },
			{ At = 1.6, Step = OFF_WALL, Fast = 0.6, Right = V(30, 8, 8), Left = V(30, 8, 8), Head = V(-26, 0, 0), Look = 0 },
		},
	},

	Rest = { Fear = 0, Length = 0.9, Keys = { { At = 0, Right = "Hang", Left = "Hang", Face = 0, Look = 0.3 } } },
} :: { [string]: Act }


local BAG = Vector3.new(0.2, 0, -2.25)
NPCActs.Bag = {
	Shown = 0.6, Thrown = 0.84, Lands = 1.3,
	Pushed = 0.42, Caught = 0.95, Away = 1.3, Gone = 1.45,
}
local HANDFULS = 4
local FIRST_IN = 2.84
local LOST = 0.35
local DRAWER, FIRST_OUT = 1.86, 2.3


function NPCActs.Drawer(name: string, t: number): number?
	if name == "Robbed" then
		local loop = (NPCActs.Acts.Robbed.Loop :: { number })[2] - (NPCActs.Acts.Robbed.Loop :: { number })[1]
		return if t < DRAWER then nil elseif t < FIRST_OUT then 1 else math.max(1 - (1 + (t - FIRST_OUT) // loop) / HANDFULS, 0)
	end
	return if name == "Done" or name == "Cower" then 0 else nil
end


function NPCActs.Mouth(full: number): number
	return 0.69 + 0.35 * full
end
local HANDLES = 1.32
local SPIN_TURNS, SPIN_TIME = 2, 0.6

local SPEED = { Arm = 12, Body = 8, Head = 13, Leg = 9 }
local SOFT = { Arm = 0.66, Body = 0.78, Head = 0.8, Leg = 0.95 }

local LATE = { Head = -0.03, Body = 0.02, Left = 0.05 }
local ARM, TIP = 1.5, 1.95
local GRIP = CFrame.fromMatrix(Vector3.new(0, -1.05, -0.1), Vector3.zAxis, -Vector3.xAxis, -Vector3.yAxis)
NPCActs.GRIP = GRIP

local function Turn(degrees: Vector3, side: number): CFrame
	return CFrame.fromOrientation(math.rad(degrees.X), math.rad(degrees.Y * side), math.rad(degrees.Z * side))
end


local function Spring(at: Vector3, speed: Vector3, to: Vector3, rate: number, soft: number, dt: number): (Vector3, Vector3)
	local off = at - to
	local wave = rate * math.sqrt(1 - soft * soft)
	local fade = math.exp(-soft * rate * dt)
	local c, s = math.cos(wave * dt), math.sin(wave * dt) / wave
	return to + (off * c + (speed + off * (soft * rate)) * s) * fade,
		(speed * c - (speed * (soft * rate) + off * (rate * rate)) * s) * fade
end


local function Between(from: Vector3, to: Vector3): Vector3
	local axis = from:Cross(to)
	local size = axis.Magnitude
	local angle = math.atan2(size, from:Dot(to))
	if size < 1e-5 then return if angle > 1 then Vector3.zAxis * angle else ZERO end
	return axis * (angle / size)
end
local function Rotation(turn: Vector3): CFrame
	local angle = turn.Magnitude
	return if angle < 1e-6 then CFrame.identity else CFrame.fromAxisAngle(turn / angle, angle)
end

type Limb = { Turn: CFrame, Speed: Vector3, Shift: Vector3, ShiftSpeed: Vector3 }
type Channel = { At: Vector3, Speed: Vector3 }
export type Start = { Right: Vector3, Left: Vector3, Body: Vector3, Head: Vector3 }
export type Rests = { Right: CFrame, Left: CFrame, RightLeg: CFrame, LeftLeg: CFrame }
export type Player = {
	Right: Limb, Left: Limb, Rests: Rests,
	Body: Channel, Head: Channel, Place: Channel, Yaw: Channel,
	Level: number, Seed: number, Style: number, Clock: number, Shake: number,
	Full: Channel, Landed: boolean, BagAt: CFrame?, BagGone: number, From: CFrame?,
}
export type Frame = {
	Body: CFrame, Head: CFrame, Right: CFrame, Left: CFrame, RightLeg: CFrame, LeftLeg: CFrame,
	RightArm: CFrame, LeftArm: CFrame, Torso: CFrame, HeadAt: CFrame,
	Gun: CFrame?, Cash: CFrame?,
	Bag: CFrame?, BagFade: number, BagFull: number, BagOpen: number,
}

local function NewLimb(degrees: Vector3, side: number, rest: CFrame): Limb
	return { Turn = Turn(degrees, side) * rest, Speed = ZERO, Shift = ZERO, ShiftSpeed = ZERO }
end


function NPCActs.New(start: Start, rests: Rests, seed: number): Player
	local function Still(at: Vector3): Channel return { At = at, Speed = ZERO } end
	return {
		Right = NewLimb(start.Right, 1, rests.Right), Left = NewLimb(start.Left, -1, rests.Left), Rests = rests,
		Body = Still(start.Body), Head = Still(start.Head), Place = Still(ZERO), Yaw = Still(ZERO),
		Level = 0, Seed = seed, Style = 1 + math.floor(seed) % #UPS, Clock = 0, Shake = 0,
		Full = Still(ZERO), Landed = false, BagAt = nil, BagGone = 0,
	}
end


function NPCActs.Finish(player: Player): Start
	local function Degrees(limb: Limb, rest: CFrame, side: number): Vector3
		local x, y, z = (limb.Turn * rest:Inverse()):ToOrientation()
		return Vector3.new(math.deg(x), math.deg(y) * side, math.deg(z) * side)
	end
	return { Right = Degrees(player.Right, player.Rests.Right, 1), Left = Degrees(player.Left, player.Rests.Left, -1),
		Body = player.Body.At, Head = player.Head.At }
end


function NPCActs.Kick(player: Player)
	player.Right.Speed += Vector3.new(13, 0, 0)
	player.Right.ShiftSpeed += Vector3.new(0, 0, 2.6)
	player.Left.Speed += Vector3.new(8, 0, 0)
	player.Body.Speed += Vector3.new(26, 0, 0)
	player.Head.Speed += Vector3.new(30, 0, 0)
end

local function KeyAt(act: Act, t: number): Key
	local loop = act.Loop
	if loop and t >= loop[2] then t = loop[1] + (t - loop[1]) % (loop[2] - loop[1]) end
	local found = act.Keys[1]
	for _, key in act.Keys do
		if key.At > t then break end
		found = key
	end
	return found
end

local function MoveLimb(limb: Limb, to: CFrame, shift: Vector3, rate: number, soft: number, dt: number, side: number, pocket: boolean)
	local down, goal = -limb.Turn.UpVector, -to.UpVector

	if pocket and ((down.Y < -0.05 and goal.Y > -0.35) or (goal.Y < -0.35 and down.Y > -0.35 and down.X * side < 0.75)) then
		goal = Vector3.new(side, 0.12, 0).Unit
	end
	local off, speed = Spring(Between(goal, down), limb.Speed, ZERO, rate, soft, dt)
	limb.Speed = speed
	local new = Rotation(off) * goal
	local turned = Rotation(Between(down, new)) * limb.Turn

	local want = Rotation(Between(goal, new)) * to
	local twist = math.atan2(turned.RightVector:Cross(want.RightVector):Dot(new), turned.RightVector:Dot(want.RightVector))
	limb.Turn = (CFrame.fromAxisAngle(new, twist * (1 - math.exp(-7 * dt))) * turned).Rotation
	limb.Shift, limb.ShiftSpeed = Spring(limb.Shift, limb.ShiftSpeed, shift, rate, 0.9, dt)
end


local function Reach(at: Vector3, side: number, length: number): (CFrame, Vector3)
	local lift = Vector3.new(0, math.clamp((at.Y - 0.5) * 0.65, 0, 0.6), 0)
	local shoulder = Vector3.new(side, 0.5, 0) + lift
	local turn, along = CFrame.identity, Vector3.new(0, -1, 0)
	local gap = 0
	for _ = 1, 4 do
		local from = shoulder + turn.RightVector * (0.5 * side)
		local way = at - from
		gap = way.Magnitude
		along = if gap > 0.05 then way / gap else along
		turn = CFrame.fromOrientation(math.acos(math.clamp(-along.Y, -1, 1)), math.atan2(-along.X, -along.Z), 0)
	end
	return turn, lift + along * math.clamp(gap - length, -0.8, 0.7)
end


local function BagStep(player: Player, key: Key, name: string, t: number, dt: number, rest: Vector3, context: Context, frame: Frame)
	local times = NPCActs.Bag
	if name == "Robbed" and t < times.Shown then
		player.Full, player.Landed, player.BagAt, player.From = { At = ZERO, Speed = ZERO }, false, nil, nil
		return
	end
	if not key.Bag then
		if not player.BagAt then return end

		player.BagGone += dt / LOST
		if player.BagGone >= 1 then player.BagAt = nil return end
		frame.Bag, frame.BagFade, frame.BagFull = player.BagAt, player.BagGone, math.max(player.Full.At.X, 0)
		return
	end

	local loop = (NPCActs.Acts.Robbed.Loop :: { number })[2] - (NPCActs.Acts.Robbed.Loop :: { number })[1]
	local fullTo = if key.Bag == "Thrown" or (name == "Robbed" and t < FIRST_IN) then 0
		elseif name == "Robbed" then math.min((1 + (t - FIRST_IN) // loop) / HANDFULS, 1) else 1
	if key.Bag == "Counter" and name == "Robbed" and not player.Landed then
		player.Landed = true
		if t < times.Lands + 0.3 then player.Full.Speed = Vector3.new(-5, 0, 0) end
	end
	player.Full.At, player.Full.Speed = Spring(player.Full.At, player.Full.Speed, Vector3.new(fullTo, 0, 0), 15, 0.45, dt)
	local full = math.clamp(player.Full.At.X, -0.35, 1.2)
	frame.BagFull = full

	local at = CFrame.new(rest)
	local hand = (context.Hand or CFrame.new(rest + Vector3.new(0, 1, -4))) * CFrame.new(0, -NPCActs.Mouth(full) * HANDLES, 0) * CFrame.Angles(0, math.rad(90), 0)
	local function Flight(from: CFrame, to: CFrame, along: number): CFrame
		local far = (to.Position - from.Position).Magnitude
		local over = Vector3.new(0, (0.8 + far * 0.08) * 4 * along * (1 - along), 0)
		return CFrame.new(from.Position:Lerp(to.Position, along) + over)
			* from.Rotation:Lerp(to.Rotation, along) * CFrame.Angles(math.rad(-22) * math.sin(along * math.pi), 0, 0)
	end
	if key.Bag == "Thrown" then
		if t < times.Thrown or not player.From then player.From = hand end
		at = Flight(player.From :: CFrame, at, math.clamp((t - times.Thrown) / (times.Lands - times.Thrown), 0, 1))
	elseif key.Bag == "Back" then
		at = Flight(at, hand, math.clamp((t - times.Pushed) / (times.Caught - times.Pushed), 0, 1))
		frame.BagFade = math.clamp((t - times.Away) / (times.Gone - times.Away), 0, 1)
	end
	frame.BagOpen = if name == "Robbed" then math.clamp((t - 1.55) / 0.3, 0, 1) else math.clamp(1 - t / 0.25, 0, 1)
	frame.Bag = at
	player.BagAt, player.BagGone = if key.Bag == "Back" then nil else at, 0
end

function NPCActs.Step(player: Player, name: string, t: number, dt: number, context: Context): Frame
	local act = NPCActs.Acts[name]
	dt = math.clamp(dt, 0, 0.25)
	player.Clock += dt
	local clock = player.Clock + player.Seed
	local key = KeyAt(act, t)
	local bodyKey, headKey, leftKey = KeyAt(act, t - LATE.Body), KeyAt(act, t - LATE.Head), KeyAt(act, t - LATE.Left)


	local target = context.Target
	local side, up = 0, 0
	if target then
		side = math.deg(math.atan2(-target.X, -target.Z))
		up = math.deg(math.atan2(target.Y + 0.6 - 1.5, math.max(math.sqrt(target.X ^ 2 + target.Z ^ 2), 0.5)))
	end
	local top = context.Top


	local fast = bodyKey.Fast or 1
	local aiming = key.Right == "Aim"
	local blade = if aiming and context.OneHand then -28 else 0
	local face = bodyKey.Face or 1
	local yawTo = math.clamp(side * (if context.Turn > 90 then 1 else 0.4), -context.Turn, context.Turn) * face - blade
	player.Yaw.At, player.Yaw.Speed = Spring(player.Yaw.At, player.Yaw.Speed, Vector3.new(yawTo, 0, 0), SPEED.Body * math.max(fast, 1), 0.85, dt)
	player.Body.At, player.Body.Speed = Spring(player.Body.At, player.Body.Speed, bodyKey.Body or ZERO, SPEED.Body * fast, SOFT.Body, dt)
	local step = bodyKey.Step or ZERO
	if key.Gun or name == "Gun" then step += Vector3.new(0, 0, context.Room or 0) end
	if name == "Rest" and top > -1 and t < 0.5 then step = ASIDE end
	if aiming and top > 0.3 then step += Vector3.new(0, 0.3, 0) end
	player.Place.At, player.Place.Speed = Spring(player.Place.At, player.Place.Speed, step - Vector3.new(0, bodyKey.Drop or 0, 0), SPEED.Body * fast, 0.85, dt)
	local place, yaw = player.Place.At, CFrame.Angles(0, math.rad(player.Yaw.At.X), 0)
	local fear = act.Fear
	local breath = math.sin(clock * (1.55 + 2.6 * fear))
	local lean = Turn(player.Body.At + Vector3.new(breath * (0.7 + 0.5 * fear), 0, 0), 1)
	local hips = Vector3.new(0, -1, 0)
	local torso = CFrame.new(place) * yaw * CFrame.new(hips) * lean * CFrame.new(-hips)


	local bag = BAG + Vector3.new(0, top, 0)
	local mouth = bag + Vector3.new(0, NPCActs.Mouth(player.Full.At.X), 0.4)
	local till = context.Till or Vector3.new(-2.2, top + 0.25, -1.95)
	till = Vector3.new(till.X, top + 0.5, till.Z + 0.95)
	local shrug = (key.Shrug or 0) + breath * (0.015 + 0.02 * fear)
	local gunWay: Vector3? = nil
	local function Arm(spec: Arm?, which: number, rest: CFrame, hang: Vector3): (CFrame, Vector3)
		local lift = Vector3.new(0, shrug, 0)
		if spec == "Up" then
			local ups = UPS[player.Style]
			return Turn(if which == 1 then ups[1] else ups[2], which), lift
		elseif spec == "Aim" and target then
			local from = torso * Vector3.new(1.5, 0.5, 0)
			local way = torso:VectorToObjectSpace((target - from).Unit)
			gunWay = way
			if context.OneHand then
				local turn = Reach(Vector3.new(1.5, 0.5, 0) + way * ARM, 1, ARM)
				return turn, lift
			end

			local over = torso:PointToObjectSpace(Vector3.new(0, top + 0.6, 0)).Y
			local flat = Vector3.new(way.X, 0, way.Z).Unit
			local hand = Vector3.new(1.3, math.max(0.6, over), if way.X < 0 then way.X * 0.4 else 0) + flat * ARM
			local turn, off = Reach(hand, 1, ARM)
			return turn, off
		elseif spec == "Hold" and target then
			if context.OneHand then return Turn(V(-18, 0, 6), which), lift end
			local grip = CFrame.new(1, 0.5, 0) * CFrame.new(player.Right.Shift) * player.Right.Turn * Vector3.new(0.5, -ARM, 0)
			local fore = grip + (gunWay or -Vector3.zAxis) * (context.Fore or 0) + Vector3.new(-0.55, -0.1, 0)
			if (fore - Vector3.new(-1.5, 0.8, 0)).Magnitude < 2.6 then
				local turn, off = Reach(fore - AHEAD, which, ARM)
				return turn, off + AHEAD
			end
			return Turn(V(104, 14, 0), which), Vector3.new(0, 0.5, 0)
		elseif type(spec) == "table" then
			local at = if spec.Till then till + spec.Till else mouth + (spec.Bag or ZERO)
			local turn, off = Reach(torso:PointToObjectSpace(at), which, TIP)
			return turn, off
		elseif typeof(spec) == "Vector3" then
			return Turn(spec, which), lift
		end
		return Turn(hang, which) * rest, lift
	end
	local shakeKey = key.Shake
	player.Shake = if shakeKey then player.Shake + dt * shakeKey.Rate * 2 * math.pi else 0
	local wave = math.sin(player.Shake)
	local pocket = top > -1
	local armRate = SPEED.Arm * (key.Fast or 1)
	local rightTo, rightShift = Arm(key.Right, 1, player.Rests.Right, HANG)
	MoveLimb(player.Right, rightTo, rightShift, armRate, if aiming then 0.8 else SOFT.Arm, dt, 1, pocket)
	local leftTo, leftShift = Arm(leftKey.Left, -1, player.Rests.Left, HANG)
	MoveLimb(player.Left, leftTo, leftShift, SPEED.Arm * 0.93 * (leftKey.Fast or 1), if aiming then 0.85 else SOFT.Arm, dt, -1, pocket)

	local function Trembling(limb: Limb, side2: number, shake: Vector3?): CFrame
		local size = 1.5 * fear
		local tremble = Vector3.new(math.noise(clock * 8.5, side2) * size * 2, 0, math.noise(clock * 7.3, side2 + 5) * size * 2)
		return Turn(tremble + (shake or ZERO) * wave, side2) * limb.Turn
	end
	local rightTurn = Trembling(player.Right, 1, shakeKey and shakeKey.Right)
	local leftTurn = Trembling(player.Left, -1, shakeKey and shakeKey.Left)

	local function Clear(turn: CFrame, side2: number): Vector3
		local over = math.clamp(-turn.UpVector.Y * 2, 0, 1)
		return Vector3.new(side2 * over * math.max(0, 0.55 - turn.RightVector.X * 0.5), 0, 0)
	end
	local rightShoulder, leftShoulder = player.Right.Shift + Clear(rightTurn, 1), player.Left.Shift + Clear(leftTurn, -1)
	local rightArm = torso * CFrame.new(Vector3.new(1, 0.5, 0) + rightShoulder) * rightTurn * CFrame.new(0.5, -0.5, 0)
	local leftArm = torso * CFrame.new(Vector3.new(-1, 0.5, 0) + leftShoulder) * leftTurn * CFrame.new(-0.5, -0.5, 0)


	local look = headKey.Look or 1
	local headTo = Vector3.new(math.clamp(up, -30, 30) * look, math.clamp(side * look, player.Yaw.At.X - 72, player.Yaw.At.X + 72), 0) + (headKey.Head or ZERO)
	headTo += Vector3.new(math.noise(clock * 0.5, 1) * 4, math.noise(clock * 0.45, 2) * 6, 0) * (if aiming then 0.2 else 1)
	player.Head.At, player.Head.Speed = Spring(player.Head.At, player.Head.Speed, headTo, SPEED.Head * math.min(headKey.Fast or 1, 1.6), SOFT.Head, dt)
	local headTurn = (yaw * lean):Inverse() * Turn(player.Head.At + (if shakeKey and shakeKey.Head then shakeKey.Head * wave else ZERO), 1)


	local crouch = math.clamp(-place.Y / LOW, 0, 1)
	local function Leg(which: number, rest: CFrame): CFrame
		local hip = Vector3.new(which, -1, 0)
		local stood = torso:PointToObjectSpace(Vector3.new(place.X, math.max(place.Y, 0), place.Z) + yaw * hip)
		return CFrame.new(stood - hip) * lean:Inverse() * CFrame.Angles(math.rad(9 * which * crouch), 0, 0)
	end

	local frame: Frame = {
		Body = torso, Head = headTurn,
		Right = CFrame.new(rightShoulder) * rightTurn * player.Rests.Right:Inverse(),
		Left = CFrame.new(leftShoulder) * leftTurn * player.Rests.Left:Inverse(),
		RightLeg = Leg(1, player.Rests.RightLeg), LeftLeg = Leg(-1, player.Rests.LeftLeg),
		RightArm = rightArm, LeftArm = leftArm, Torso = torso, HeadAt = torso * CFrame.new(0, 1, 0) * headTurn * CFrame.new(0, 0.5, 0),
		Gun = nil, Cash = nil, Bag = nil, BagFade = 0, BagFull = 0, BagOpen = 0,
	}


	player.Level += ((if aiming then 1 else 0) - player.Level) * (1 - math.exp(-30 * dt))
	if key.Gun then
		local held = rightArm * GRIP
		if target and player.Level > 0.01 then
			local way = (target - held.Position).Unit
			local right = way:Cross(Vector3.yAxis).Unit
			local above = right:Cross(way)

			local climb = math.clamp(player.Right.Speed.X * 0.035, 0, 0.3)
			local level = CFrame.fromMatrix(ZERO, -above, -right, way) * CFrame.Angles(0, -climb, 0)
			held = CFrame.new(held.Position) * held.Rotation:Lerp(level, player.Level)
		end
		if key.Spin then
			local s = math.clamp(t / SPIN_TIME, 0, 1)
			held *= CFrame.Angles(0, -(s * s * (3 - 2 * s)) * SPIN_TURNS * 2 * math.pi, 0)
		end
		frame.Gun = held
	end
	BagStep(player, key, name, t, dt, bag, context, frame)
	if key.Cash then
		frame.Cash = (if key.Cash == "Left" then leftArm else rightArm) * CFrame.new(0, -1.1, -0.1) * CFrame.Angles(math.rad(90), 0, 0)
	end
	return frame
end

return NPCActs
