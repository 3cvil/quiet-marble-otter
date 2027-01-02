--!strict



local StrikeSums = {}

local V = Vector3.new
local FLAT = V(1, 0, 1)
local pi, sin, cos, exp, min, max = math.pi, math.sin, math.cos, math.exp, math.min, math.max

export type Dish = { At: Vector3, Look: Vector3, Up: Vector3 }

local function Smooth(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end



StrikeSums.STREET = 231.5

StrikeSums.MIN, StrikeSums.MAX = V(-1890, 0, -847), V(-215, 0, 1139)

function StrikeSums.Inside(at: Vector3): boolean
	local low, high = StrikeSums.MIN, StrikeSums.MAX
	return at.X >= low.X and at.X <= high.X and at.Z >= low.Z and at.Z <= high.Z
end
function StrikeSums.Clamp(at: Vector3): Vector3
	local low, high = StrikeSums.MIN, StrikeSums.MAX
	return V(math.clamp(at.X, low.X, high.X), StrikeSums.STREET, math.clamp(at.Z, low.Z, high.Z))
end

function StrikeSums.Way(turn: number): Vector3
	return V(-sin(turn), 0, -cos(turn))
end

StrikeSums.JETS, StrikeSums.EACH, StrikeSums.MOST = 8, 8, 24
StrikeSums.NUKES = 3
StrikeSums.BURST = 150
StrikeSums.PICK = { Airstrike = { 4, 3 }, Nuke = { 1 } } :: { [string]: { number } }


function StrikeSums.Load(jets: number): number
	return min(StrikeSums.EACH, math.floor(StrikeSums.MOST / jets))
end

function StrikeSums.Lane(bombs: number): number
	return math.clamp(90 + bombs * 13, 110, 400)
end
local function Whole(value: any, most: number): boolean
	return type(value) == "number" and value >= 1 and value <= most and value % 1 == 0
end

function StrikeSums.Allowed(kind: string, a: any, b: any): boolean
	if kind == "Airstrike" then return Whole(a, StrikeSums.JETS) and Whole(b, StrikeSums.EACH) and a * b <= StrikeSums.MOST end
	return kind == "Nuke" and Whole(a, StrikeSums.NUKES)
end

function StrikeSums.Step(kind: string, pick: { number }, row: number, by: number): { number }
	local new = table.clone(pick)
	local most = if kind == "Nuke" then StrikeSums.NUKES elseif row == 1 then StrikeSums.JETS else StrikeSums.EACH
	new[row] = math.clamp(new[row] + by, 1, most)
	if kind == "Airstrike" and new[1] * new[2] > StrikeSums.MOST then
		if row == 1 then new[2] = StrikeSums.Load(new[1]) else new[1] = min(StrikeSums.JETS, math.floor(StrikeSums.MOST / new[2])) end
	end
	return new
end



StrikeSums.NEAR, StrikeSums.FAR, StrikeSums.USUAL = 170, 1400, 620

function StrikeSums.View(mark: Vector3, turn: number, far: number): (Vector3, Vector3)
	far = math.clamp(far, StrikeSums.NEAR, StrikeSums.FAR)
	local share = math.log(far / StrikeSums.NEAR) / math.log(StrikeSums.FAR / StrikeSums.NEAR)
	local down = math.rad(36 + 26 * share)
	local look = StrikeSums.Way(turn) * cos(down) - V(0, sin(down), 0)
	return mark - look * far, look
end





local GRAVITY = 196.2
function StrikeSums.Dish(where: (number) -> Vector3, t: number, wide: number): Dish
	local at, before, after = where(t), where(t - wide), where(t + wide)
	local a, b = where(t - 0.05), where(t + 0.05)
	local look = b - a
	look = if look.Magnitude > 1e-3 then look.Unit else V(0, 0, -1)
	local pull = (before + after - at * 2) / (wide * wide)
	local up = V(pull.X, max(pull.Y, -GRAVITY * 0.7) + GRAVITY, pull.Z)
	up -= look * up:Dot(look)
	return { At = at, Look = look, Up = if up.Magnitude > 1e-3 then up.Unit else Vector3.yAxis }
end

local function Hermite(u: number, a: number, b: number, slopeA: number, slopeB: number, long: number): number
	u = math.clamp(u, 0, 1)
	local u2, u3 = u * u, u * u * u
	return a * (2 * u3 - 3 * u2 + 1) + b * (3 * u2 - 2 * u3) + slopeA * long * (u3 - 2 * u2 + u) + slopeB * long * (u3 - u2)
end






local SPEED = 480
local OVER = 4.4
local LOW, HIGH = 520, 760
local ROUND = 240
local BREAK, BREAKS = 0.6, 0.35
local FIRST, GAP = 17.4, 1.15
local SLOPE, LINE = 0.04, 200
local STARTS, DIVE = -960, 1050
local PULL, CLIMB = 420, math.rad(56)
local FALL, DRAG = 90, 0.06
StrikeSums.SPEED, StrikeSums.OVER = SPEED, OVER

local LAST, FAST, LAST_UP = 9, 1300, 460
StrikeSums.FAST = FAST

export type Fall = { Jet: number, Drops: number, Lands: number, From: Vector3, To: Vector3, Way: Vector3 }
export type Run = {
	Spot: Vector3, Way: Vector3, Side: Vector3, Jets: number, Each: number, Lane: number, Falls: { Fall },
	Pulls: { number },
	First: number, Last: number,
	Again: number,
	Ends: number,
}


function StrikeSums.Marks(spot: Vector3, way: Vector3, jets: number, bombs: number): { Vector3 }
	local list, side, lane = {}, V(-way.Z, 0, way.X), StrikeSums.Lane(jets * bombs)
	for jet = 1, jets do
		for each = 1, bombs do
			local along = ((each - 1 + (jet - 0.5) / jets) / bombs - 0.5) * lane
			list[(jet - 1) * bombs + each] = spot + way * along + side * (sin(jet * 2.4) * 8 + sin(each * 5.1) * 7)
		end
	end
	return list
end



local STACK = 34
local function Place(jet: number): (number, number, number)
	local rank = jet // 2
	return (if jet % 2 == 0 then 1 else -1) * rank * 40, rank * 46, rank * 6 + (if jet > 1 and jet % 2 == 1 then STACK else 0)
end

local function Line(x: number): number return StrikeSums.STREET + LINE + SLOPE * (-700 - x) end

local function Drop(x: number, top: number): (number, number)
	local sink = SPEED * SLOPE
	local t = (math.sqrt(sink * sink + 2 * FALL * max(Line(x) - top, 1)) - sink) / FALL
	return t, SPEED * t * (1 - DRAG * t)
end


function StrikeSums.Run(spot: Vector3, way: Vector3, jets: number, bombs: number, tops: { number }): Run
	local lane = StrikeSums.Lane(jets * bombs)
	local marks, falls, pulls = StrikeSums.Marks(spot, way, jets, bombs), {}, {}
	local side = V(-way.Z, 0, way.X)
	local first, last = math.huge, 0
	for jet = 1, jets do
		local over, gone = FIRST + (jet - 1) * GAP, 0
		for each = 1, bombs do
			local i = (jet - 1) * bombs + each
			local mark = marks[i]
			local top = min(tops[i] or StrikeSums.STREET, StrikeSums.STREET + 160)
			local off = mark - spot
			local x = off:Dot(way)

			local from, to = x - 2000, x
			for _ = 1, 40 do
				local middle = (from + to) / 2
				local _, on = Drop(middle, top)
				if middle + on < x then from = middle else to = middle end
			end
			local seconds = Drop(from, top)
			local drops = over + from / SPEED
			local fall: Fall = { Jet = jet, Drops = drops, Lands = drops + seconds, From = V(spot.X, 0, spot.Z) + way * from + side * off:Dot(side) + V(0, Line(from), 0), To = V(mark.X, top, mark.Z), Way = way }
			falls[i] = fall
			gone, first, last = max(gone, drops), min(first, fall.Lands), max(last, fall.Lands)
		end
		pulls[jet] = gone + 0.12
	end
	return { Spot = spot, Way = way, Side = side, Jets = jets, Each = bombs, Lane = lane, Falls = falls, Pulls = pulls, First = first, Last = last,
		Again = last + LAST, Ends = last + LAST + 5 }
end


function StrikeSums.Bomb(fall: Fall, t: number): Vector3
	t = math.clamp(t - fall.Drops, 0, fall.Lands - fall.Drops)
	return fall.From + fall.Way * (SPEED * t * (1 - DRAG * t)) - V(0, SPEED * SLOPE * t + FALL * t * t / 2, 0)
end


local function Track(run: Run, jet: number, t: number): (number, number, number)
	local beside, behind, above = Place(jet)
	local breaks = OVER + BREAK + (jet - 1) * BREAKS
	local x = SPEED * (breaks - OVER) - behind
	if t <= breaks then return x + SPEED * (t - breaks), beside, LOW + above end
	local last = sin(jet * 2.4) * 8
	local over = FIRST + (jet - 1) * GAP
	local one, two = ROUND, ROUND + (beside - last) / 2
	local back = (SPEED * (over - breaks) - pi * (one + two) + x) / 2
	local s = SPEED * (t - breaks)
	local turned, returned = pi * one, pi * one + back
	local home = returned + pi * two
	local line = home + max(STARTS - (x - back), 0)
	local start = x - back + max(STARTS - (x - back), 0)
	local low = LOW + above
	local up
	local down = max(line - DIVE, returned)
	if s < down then up = Hermite(s / returned, low, HIGH, 0, 0, returned)
	else
		local u = math.clamp((s - down) / (line - down), 0, 1)
		local share = u * u * u * (u * (6 * u - 15) + 10)
		up = HIGH + (Line(start + s - line) - StrikeSums.STREET - HIGH) * share
	end
	if s < turned then return x + one * sin(s / one), beside + one * (1 - cos(s / one)), up end
	if s < returned then return x - (s - turned), beside + one * 2, up end
	if s < home then
		local a = (s - returned) / two
		return x - back - two * sin(a), last + two * (1 + cos(a)), up
	end
	local along = SPEED * (t - over)
	local pulls = run.Pulls[jet]
	if t <= pulls then return along, last, if s < line then up else Line(along) - StrikeSums.STREET end

	local rate = PULL / SPEED
	local from = -math.atan(SLOPE)
	local u = t - pulls
	local round = (CLIMB - from) / rate
	local r = SPEED / rate
	local at, high = SPEED * (pulls - over), Line(SPEED * (pulls - over)) - StrikeSums.STREET
	local angle = from + rate * min(u, round)
	at += r * (sin(angle) - sin(from))
	high += r * (cos(from) - cos(angle))
	if u <= round then return at, last, high end
	local s2 = SPEED * (u - round) * cos(CLIMB)
	local off = s2 / 700
	return at + 700 * sin(min(off, 1.2)) + max(off - 1.2, 0) * 700 * cos(1.2), last + (if jet % 2 == 0 then 1 else -1) * (700 * (1 - cos(min(off, 1.2))) + max(off - 1.2, 0) * 700 * sin(1.2)),
		high + s2 * math.tan(CLIMB) * (1 - 0.3 * Smooth(s2 / 3000))
end


function StrikeSums.Jet(run: Run, jet: number, t: number): (Dish?, boolean)
	local base = V(run.Spot.X, StrikeSums.STREET, run.Spot.Z)
	if t >= run.Pulls[jet] + 7.5 then

		local off = t - run.Again
		if jet > 4 or not (math.abs(off) <= 3.2) then return nil, false end
		local beside, behind = Place(jet)
		return { At = base - run.Way * (FAST * off - behind * 1.6) + run.Side * beside * 1.8 + V(0, LAST_UP + behind * 0.4, 0), Look = -run.Way, Up = Vector3.yAxis }, true
	end
	if t > run.Ends or t < -1 then return nil, false end
	local function Where(at: number): Vector3
		local along, beside, up = Track(run, jet, at)
		return base + run.Way * along + run.Side * beside + V(0, up, 0)
	end
	return StrikeSums.Dish(Where, t, 0.22), t > run.Pulls[jet] or t < OVER + 0.4
end



StrikeSums.GOES = 34
StrikeSums.AFTER = 45
StrikeSums.APART = 330
local BOMBER, BOMBER_UP = 110, 720
local FALLS, CARRY = 8, 520
StrikeSums.FALLS, StrikeSums.BOMBER_UP = FALLS, BOMBER_UP
StrikeSums.EVERY = StrikeSums.APART / BOMBER


function StrikeSums.Nuke(i: number, bombs: number, way: Vector3): (Vector3, number, number)
	local goes = StrikeSums.GOES + (i - 1) * StrikeSums.EVERY
	return way * ((i - (bombs + 1) / 2) * StrikeSums.APART), goes, goes - FALLS
end

function StrikeSums.Bomber(spot: Vector3, way: Vector3, bombs: number, t: number, off: number?): Dish
	local base, side = V(spot.X, StrikeSums.STREET + BOMBER_UP, spot.Z), V(-way.Z, 0, way.X)
	local _, _, drops = StrikeSums.Nuke(1, bombs, way)
	local start = -(bombs - 1) / 2 * StrikeSums.APART - CARRY
	local turns = off or (drops + (bombs - 1) * StrikeSums.EVERY + 0.9)
	return StrikeSums.Dish(function(at)
		if at <= turns then return base + way * (start + BOMBER * (at - drops)) end
		local u = at - turns
		local s = BOMBER * u + 9 * u * u
		local round = 1100
		local a = min(s / round, 1.9)
		local rest = s - a * round
		return base + way * (start + BOMBER * (turns - drops) + round * sin(a) + rest * cos(a)) + side * (round * (1 - cos(a)) + rest * sin(a)) + V(0, 150 * Smooth(s / 3000), 0)
	end, t, 1.1)
end

function StrikeSums.Falling(i: number, spot: Vector3, way: Vector3, bombs: number, height: number, t: number): Dish
	local off, goes, drops = StrikeSums.Nuke(i, bombs, way)
	local burst = spot + off + V(0, height, 0)
	local from = StrikeSums.Bomber(spot, way, bombs, drops).At - V(0, 12, 0)
	local function Where(at: number): Vector3
		local share = math.clamp((at - drops) / FALLS, 0, 1)

		local rate = BOMBER * FALLS / CARRY
		return V(burst.X, from.Y - (from.Y - burst.Y) * share * share, burst.Z) - way * CARRY * max(1 - share, 0) ^ rate
	end
	local at, u = Where(t), max(t - drops, 0)
	local look = Where(min(t, goes - 0.06) + 0.05) - Where(min(t, goes - 0.06) - 0.05)
	look = if look.Magnitude > 1e-3 then look.Unit else way
	local side = V(-way.Z, 0, way.X)

	local swing = 1.15 * exp(-u / 1.5) * sin(u * 2.7)
	local up = side:Cross(look).Unit
	look = (look * cos(swing) + up * sin(swing)).Unit
	up = side:Cross(look).Unit
	local roll = 0.9 * u * exp(-u / 4)
	return { At = at, Look = look, Up = up * cos(roll) + side * sin(roll) }
end



export type Cue = { At: number, Who: string, Say: string, Must: boolean?, Heard: number? }
local TALK = 2.1


local function Tidy(cues: { Cue }): { Cue }
	table.sort(cues, function(a, b) return a.At < b.At end)
	local list: { Cue } = {}
	for _, cue in cues do
		local before = list[#list]
		if before and cue.At < before.At + TALK then
			if not cue.Must then continue end
			if before.Must then cue.At = before.At + TALK else list[#list] = nil end
		end
		table.insert(list, cue)
	end
	return list
end
function StrikeSums.StrikeTalk(run: Run): { Cue }
	local cues: { Cue } = {
		{ At = 0.2, Who = "Lead", Say = "Here", Must = true },
		{ At = 2.4, Who = "Base", Say = "Cleared", Must = true },
		{ At = OVER + 0.3, Who = "Lead", Say = "Break", Must = true },
		{ At = 7.4, Who = "Base", Say = "Wait" },
		{ At = FIRST - 4.2, Who = "Lead", Say = "In", Must = true },
		{ At = run.Falls[1].Drops - 0.2, Who = "Lead", Say = "Away", Must = true },
		{ At = run.First + 1.2, Who = "Base", Say = "Hits", Must = run.Jets == 1 },
		{ At = run.Last + 1.6, Who = "Base", Say = "Done", Must = true },
		{ At = run.Last + 4, Who = "Lead", Say = "Empty", Must = true },
		{ At = run.Again - 1.6, Who = "Two", Say = "Pass" },
		{ At = run.Again + 1.4, Who = "Lead", Say = "Home", Must = true },
	}
	if run.Jets == 1 then cues[10].Who = "Lead" end
	for jet = 2, run.Jets do
		local over = FIRST + (jet - 1) * GAP
		table.insert(cues, { At = over - 2.6, Who = if jet % 2 == 0 then "Two" else "Three", Say = if jet % 3 == 0 then "Away" else "In" })
	end
	return Tidy(cues)
end
function StrikeSums.NukeTalk(bombs: number): { Cue }
	local _, goes, drops = StrikeSums.Nuke(1, bombs, Vector3.xAxis)
	local _, last, gone = StrikeSums.Nuke(bombs, bombs, Vector3.xAxis)
	local cues: { Cue } = {
		{ At = 0.6, Who = "Base", Say = "Order", Must = true },
		{ At = 4.4, Who = "Bomber", Say = "Copy", Must = true },
		{ At = 9.4, Who = "Bomber", Say = "OnTheWay", Must = true },
		{ At = 14.5, Who = "Base", Say = "Quiet" },
		{ At = drops - 6.4, Who = "Bomber", Say = "Bay", Must = true },
		{ At = drops - 3, Who = "Base", Say = "LastChance", Must = true },
		{ At = drops + 0.1, Who = "Bomber", Say = "Gone", Must = true },
		{ At = max(gone + 2.4, drops + 2.6), Who = "Bomber", Say = "Turning", Must = true },
		{ At = last + 6, Who = "Base", Say = "Anyone", Must = true },
		{ At = last + 10, Who = "Bomber", Say = "Seen", Must = true },
		{ At = last + 15, Who = "Bomber", Say = "NukeHome" },
	}
	return Tidy(cues)
end

return StrikeSums
