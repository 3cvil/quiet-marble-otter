





local HackGames = {}

export type Puzzle = { Kind: string, Mode: string, Limit: number, Slip: number, [string]: any }
export type State = { Puzzle: Puzzle, Last: number, Misses: number, Over: boolean, [string]: any }
type Kind = {
	Limit: number,
	Gap: number,
	Queue: boolean?,
	Least: number,
	Make: () -> any,
	Begin: (s: State, p: Puzzle) -> (),
	Move: (s: State, p: Puzzle, t: number, what: number) -> string?,
}

HackGames.Boot = 1
HackGames.Modes = {
	Wall = { Set = { "Match", "Route", "Recall", "Tune", "Wire" }, Slip = 0.2 },
	Safe = { Set = { "Dial", "Wheels" }, Slip = 0.2 },
} :: { [string]: { Set: { string }, Slip: number } }
local MOST = 140
local ROUND_OFF = 1e-6

local function Shuffle(list: { any })
	for i = #list, 2, -1 do
		local j = math.random(i)
		list[i], list[j] = list[j], list[i]
	end
end

local KINDS: { [string]: Kind } = {}



local BARS, TALLEST = 6, 6
local function Same(a: { number }, b: { number }): boolean
	for i = 1, BARS do
		if a[i] ~= b[i] then return false end
	end
	return true
end

local function Unlike(a: { number }, b: { number }): boolean
	local off = 0
	for i = 1, BARS do off += math.abs(a[i] - b[i]) end
	return off >= 4
end
local function New(taken: { { number } }, from: { number }?): { number }
	while true do
		local piece = {}
		for i = 1, BARS do piece[i] = if from then from[i] else math.random(TALLEST) end
		if from then
			local first = math.random(BARS)
			for _, i in { first, (first + math.random(BARS - 1) - 1) % BARS + 1 } do
				piece[i] = if piece[i] > TALLEST / 2 then piece[i] - math.random(2, 3) else piece[i] + math.random(2, 3)
			end
		end
		local fresh = true
		for _, other in taken do fresh = fresh and Unlike(piece, other) end
		if fresh then return piece end
	end
end
KINDS.Match = {
	Limit = 55, Gap = 0.25, Least = 1.5,
	Make = function()
		local signal, tiles = {}, {}
		for i = 1, 5 do
			signal[i] = New(signal)
			tiles[i] = signal[i]
		end
		for _ = 1, 3 do table.insert(tiles, New(tiles, signal[math.random(#signal)])) end
		Shuffle(tiles)
		return { Signal = signal, Tiles = tiles }
	end,
	Begin = function(s) s.At, s.Used = 1, {} end,
	Move = function(s, p, _, what)
		if not p.Tiles[what] or s.Used[what] then return nil end
		if not Same(p.Tiles[what], p.Signal[s.At]) then return "bad" end
		s.Used[what] = true
		s.At += 1
		return if s.At > #p.Signal then "won" else "good"
	end,
}




local UP, RIGHT, DOWN, LEFT = 1, 2, 4, 8
local ACROSS, UPRIGHT, BENDS = RIGHT + LEFT, UP + DOWN, { UP + RIGHT, RIGHT + DOWN, DOWN + LEFT, LEFT + UP }
local function Turn(tile: number): number return tile * 2 % 16 + tile // 8 end


function HackGames.Flow(p: Puzzle, tiles: { number }): ({ number }, boolean)
	local x, y, from, reached = 1, p.From, LEFT, {}
	while true do
		local at = (y - 1) * p.Wide + x
		local tile = tiles[at]
		if bit32.band(tile, from) == 0 or table.find(reached, at) then return reached, false end
		table.insert(reached, at)
		local out = tile - from
		if out == RIGHT then x, from = x + 1, LEFT
		elseif out == LEFT then x, from = x - 1, RIGHT
		elseif out == UP then y, from = y - 1, DOWN
		else y, from = y + 1, UP end
		if x > p.Wide then return reached, y == p.To end
		if x < 1 or y < 1 or y > p.High then return reached, false end
	end
end
KINDS.Route = {
	Limit = 60, Gap = 0.08, Queue = true, Least = 1.6,
	Make = function()
		local wide, high = 5, 4
		while true do
			local tiles, turns, long = {}, 0, 0
			for i = 1, wide * high do tiles[i] = if math.random(3) == 1 then (if math.random(2) == 1 then ACROSS else UPRIGHT) else BENDS[math.random(4)] end
			local from = math.random(high)
			local y = from
			for x = 1, wide do
				local to = math.random(high)
				local way = if to > y then 1 else -1
				for row = y, to, way do
					local tile = (if row == y then LEFT elseif way == 1 then UP else DOWN) + (if row == to then RIGHT elseif way == 1 then DOWN else UP)

					local straight = tile == ACROSS or tile == UPRIGHT
					local presses = if straight then 1 else math.random(2)
					turns += presses
					long += 1
					for _ = 1, (if straight then 2 else 4) - presses do tile = Turn(tile) end
					tiles[(row - 1) * wide + x] = tile
				end
				y = to
			end
			local p = { Wide = wide, High = high, From = from, To = y, Tiles = tiles }
			local _, across = HackGames.Flow(p :: any, tiles)
			if not across and long >= wide + 2 and long <= wide + 6 and turns >= wide + 3 then return p end
		end
	end,
	Begin = function(s, p) s.Tiles, s.Presses = table.clone(p.Tiles), 0 end,
	Move = function(s, p, _, what)
		if not s.Tiles[what] then return nil end
		s.Tiles[what] = Turn(s.Tiles[what])
		s.Presses += 1
		local _, across = HackGames.Flow(p, s.Tiles)
		return if across then "won" elseif s.Presses >= MOST then "lost" else "good"
	end,
}



local LIT, EACH, LEAD, AGAIN = 0.38, 0.55, 0.6, 0.9

function HackGames.Showing(s: State, t: number): (number?, boolean)
	local since = t - s.ShowAt
	if since < 0 then return nil, false end
	local i = since // EACH + 1
	if i > s.Long then return nil, true end
	return if since % EACH < LIT then s.Puzzle.Pads[i] else nil, false
end
KINDS.Recall = {
	Limit = 65, Gap = 0.1, Queue = true, Least = 3,
	Make = function()
		local pads = {}
		for i = 1, 5 do
			repeat pads[i] = math.random(9) until pads[i] ~= pads[i - 1]
		end
		return { Pads = pads, First = 3 }
	end,
	Begin = function(s, p) s.Long, s.At, s.ShowAt = p.First, 0, HackGames.Boot + 0.3 end,
	Move = function(s, p, t, what)
		local _, open = HackGames.Showing(s, t)
		if not open or not (what >= 1 and what <= 9) then return nil end
		if what == p.Pads[s.At] and t - s.Last < 0.3 then return nil end
		if p.Pads[s.At + 1] ~= what then
			s.At, s.ShowAt = 0, t + AGAIN
			return "bad"
		end
		s.At += 1
		if s.At < s.Long then return "good" end
		if s.Long == #p.Pads then return "won" end
		s.Long, s.At, s.ShowAt = s.Long + 1, 0, t + LEAD
		return "round"
	end,
}



HackGames.Notches = 7
KINDS.Tune = {
	Limit = 60, Gap = 0.05, Least = 2,
	Make = function()
		local dials = 3
		local from, goals = {}, {}
		for i = 1, dials do from[i] = math.random(0, HackGames.Notches) end
		local last = from
		while #goals < 2 do
			local goal, off = {}, 0
			for i = 1, dials do
				goal[i] = math.random(0, HackGames.Notches)
				local apart = math.abs(goal[i] - last[i])
				off += if apart < 2 then -math.huge else apart
			end
			if off >= dials * 3 then
				table.insert(goals, goal)
				last = goal
			end
		end
		return { Goals = goals, From = from }
	end,
	Begin = function(s, p) s.Dials, s.Round, s.Goal, s.On, s.Swaps = table.clone(p.From), 1, p.Goals[1], 0, 0 end,
	Move = function(s, p, t, what)
		local dial, to = what // 100, what % 100
		if not s.Dials[dial] or to > HackGames.Notches then return nil end
		if not (math.abs(to - s.Dials[dial]) * KINDS.Tune.Gap <= t - s.Last + ROUND_OFF) then return nil end
		s.Dials[dial] = to
		if dial ~= s.On then s.On, s.Swaps = dial, s.Swaps + 1 end
		for i, goal in s.Goal do
			if s.Dials[i] ~= goal then return if s.Swaps >= MOST - 2 then "lost" else "good" end
		end
		if s.Round == #p.Goals then return "won" end
		s.Round += 1
		s.Goal = p.Goals[s.Round]
		return "round"
	end,
}



local COLOURS, MARKS = 4, 3
KINDS.Wire = {
	Limit = 60, Gap = 0.2, Queue = true, Least = 2,
	Make = function()
		local ends, count = 5, 6
		local looks = {}
		for colour = 1, COLOURS do
			for mark = 1, MARKS do table.insert(looks, { colour, mark }) end
		end

		local twin
		repeat
			Shuffle(looks)
			twin = false
			for i = 1, count - 1 do twin = twin or looks[i][1] == looks[count][1] end
		until twin
		local places, codes, right = {}, {}, {}
		for i = 1, count do places[i] = i end
		Shuffle(places)
		local wires, wants = {}, {}
		for i, place in places do
			wires[place] = looks[i]
			if i <= ends then wants[i] = place end
		end

		local letters, figures = { "A", "C", "K", "M", "T", "X" }, { 2, 3, 4, 5, 7, 8, 9 }
		Shuffle(letters)
		Shuffle(figures)
		for l = 1, 2 do
			for f = 1, 3 do table.insert(codes, letters[l] .. figures[f]) end
		end
		Shuffle(codes)
		while #codes > ends do table.remove(codes) end


		for i = 1, ends do right[i] = i end
		Shuffle(right)
		local left = table.clone(right)
		while true do
			Shuffle(left)
			local crossings, steep = 0, false
			for i, a in left do
				steep = steep or math.abs(table.find(right, a) :: number - i) > 2
				for j = i + 1, ends do
					if table.find(right, a) :: number > table.find(right, left[j]) :: number then crossings += 1 end
				end
			end
			if not steep and crossings >= 3 then break end
		end
		return { Wires = wires, Codes = codes, Wants = wants, Left = left, Right = right }
	end,
	Begin = function(s) s.Used, s.Into, s.Done = {}, {}, 0 end,
	Move = function(s, p, _, what)
		local wire, into = what // 10, what % 10
		if not p.Wires[wire] or not p.Wants[into] or s.Used[wire] or s.Into[into] then return nil end
		if p.Wants[into] ~= wire then return "bad" end
		s.Used[wire], s.Into[into] = true, wire
		s.Done += 1
		return if s.Done == #p.Wants then "won" else "good"
	end,
}



HackGames.Ticks = 40
HackGames.Set = 100
local NEAR, FEEL = 1, 7
local function Apart(a: number, b: number): number
	local off = math.abs(a - b)
	return math.min(off, HackGames.Ticks - off)
end

function HackGames.Feel(s: State): number
	return math.max(0, 1 - Apart(s.At, s.Puzzle.Numbers[s.Done + 1] or s.At) / FEEL)
end
KINDS.Dial = {
	Limit = 65, Gap = 0.035, Least = 2,
	Make = function()
		local numbers, last = {}, 0
		for i = 1, 3 do
			local number
			repeat number = math.random(0, HackGames.Ticks - 1) until Apart(number, last) >= FEEL + 2
			numbers[i], last = number, number
		end
		return { Numbers = numbers }
	end,
	Begin = function(s) s.At, s.Done, s.SetAt = 0, 0, 0 end,
	Move = function(s, p, t, what)
		if what == HackGames.Set then
			if not (t - s.SetAt >= 0.4) then return nil end
			s.SetAt = t
			if Apart(s.At, p.Numbers[s.Done + 1]) > NEAR then return "bad" end
			s.Done += 1
			return if s.Done == #p.Numbers then "won" else "round"
		end
		if not (what >= 0 and what < HackGames.Ticks) then return nil end
		if not (Apart(what, s.At) * KINDS.Dial.Gap <= t - s.Last + ROUND_OFF) then return nil end
		s.At = what
		return "good"
	end,
}



HackGames.Gate = 0.075

function HackGames.WheelAt(wheel: { number }, t: number): number return (wheel[1] + wheel[2] * t) % 1 end
function HackGames.InGate(at: number): boolean return math.min(at, 1 - at) <= HackGames.Gate end
KINDS.Wheels = {
	Limit = 55, Gap = 0.3, Least = 1.5,
	Make = function()
		local wheels, way = {}, if math.random(2) == 1 then 1 else -1
		for i = 1, 5 do
			wheels[i] = { math.random(), way * (0.26 + 0.035 * i) }
			way = -way
		end
		return { Wheels = wheels }
	end,
	Begin = function(s) s.At = 1 end,
	Move = function(s, p, t)
		if not HackGames.InGate(HackGames.WheelAt(p.Wheels[s.At], t)) then return "bad" end
		s.At += 1
		return if s.At > #p.Wheels then "won" else "round"
	end,
}



HackGames.Gap = {} :: { [string]: number }
for name, kind in KINDS do HackGames.Gap[name] = kind.Gap end


function HackGames.Pick(mode: string, last: string?): string
	local set = table.clone(HackGames.Modes[mode].Set)
	local at = last and table.find(set, last)
	if at then table.remove(set, at) end
	return set[math.random(#set)]
end

function HackGames.Make(mode: string, name: string): Puzzle
	local p = KINDS[name].Make()
	p.Kind, p.Mode, p.Slip, p.Limit = name, mode, HackGames.Modes[mode].Slip, KINDS[name].Limit
	return p
end

function HackGames.New(p: Puzzle): State
	local s: State = { Puzzle = p, Last = HackGames.Boot, Misses = 0, Over = false }
	KINDS[p.Kind].Begin(s, p)
	return s
end


function HackGames.When(s: State, now: number): number
	local kind = KINDS[s.Puzzle.Kind]
	local soonest = s.Last + kind.Gap + 1e-4
	return if kind.Queue and soonest > now and soonest - now <= 0.25 then soonest else now
end


function HackGames.Left(s: State, t: number): number
	return math.clamp(1 - (t - HackGames.Boot) / s.Puzzle.Limit - s.Misses * s.Puzzle.Slip, 0, 1)
end



function HackGames.Move(s: State, t: any, what: any): string?
	if s.Over or type(t) ~= "number" or type(what) ~= "number" or what % 1 ~= 0 then return nil end
	local p = s.Puzzle
	local kind = KINDS[p.Kind]
	if not (t - s.Last >= kind.Gap) then return nil end
	if not (HackGames.Left(s, t) > 0) then
		s.Over = true
		return "lost"
	end
	local result = kind.Move(s, p, t, what)
	if not result then return nil end
	s.Last = t
	if result == "bad" then
		s.Misses += 1
		if HackGames.Left(s, t) <= 0 then result = "lost" end
	end
	s.Over = result == "won" or result == "lost"
	return result
end



function HackGames.Note(s: State, moves: { number }, t: number, what: number, result: string?)
	local p, n = s.Puzzle, #moves
	local turning = (p.Kind == "Tune" or (p.Kind == "Dial" and what ~= HackGames.Set)) and n > 0 and moves[n] // 100 == what // 100
	if turning and not s.Split then
		moves[n - 1], moves[n] = t, what
	else
		table.insert(moves, t)
		table.insert(moves, what)
	end
	s.Split = result == "round"
end



function HackGames.Won(p: Puzzle, moves: any): (number?, string?)
	if type(moves) ~= "table" then return nil, "no moves" end
	local s = HackGames.New(p)
	for i = 1, MOST * 2, 2 do
		local result = HackGames.Move(s, moves[i], moves[i + 1])
		if result == "won" then
			if moves[i] - HackGames.Boot >= KINDS[p.Kind].Least then return moves[i] end
			return nil, "faster than anyone can"
		end
		if result == nil then return nil, "a move that can't be made" end
		if result == "lost" then return nil, "a lost game" end
	end
	return nil, "too many moves"
end

return HackGames
