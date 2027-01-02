--!strict





export type State = { Tick: number, Grip: number, Speed: number, Done: number, Noise: number, Louds: number, Pace: number, Inside: boolean, Loud: boolean, Began: number? }

local Lift = {
	Title = "Hold it in the band", Limit = 45, Least = 4,
	Rate = 30,

	Kinds = {
		Small = { Up = 1.9, Down = 1.7, Half = 0.13, Creak = 0.55, Fast = 0.34 },
		Heavy = { Up = 1.15, Down = 1.5, Half = 0.15, Creak = 0.55, Fast = 0.26 },
		Long = { Up = 1.5, Down = 1.4, Half = 0.14, Creak = 0.7, Fast = 0.3 },
	} :: { [string]: { Up: number, Down: number, Half: number, Creak: number, Fast: number } },
	Car = 2.2,
}
local SECONDS = 6.5
local READY = 1.2
local DRAG = 0.93
local QUIET, AFTER = 0.3, 0.3
local SLOWER, SLOWEST = 0.8, 0.5
local COVER = 1.4

local function Round(value: number): number return math.floor(value * 1000 + 0.5) / 1000 end

function Lift.Make(_: any): any
	local names = { "Small", "Heavy", "Long" }
	local name = names[math.random(#names)]
	local kind = Lift.Kinds[name]
	local low, high = kind.Half + 0.1, 1 - kind.Half - 0.04
	local band = { 0.45 }
	for i = 2, Lift.Limit + 1 do

		local last = band[i - 1]
		local by = if i > 2 and math.random(4) == 1 and band[i - 2] ~= last then 0 else kind.Fast * (0.45 + 0.55 * math.random()) * (if math.random(2) == 1 then 1 else -1)
		if last + by > high or last + by < low then by = -by end
		band[i] = Round(math.clamp(last + by, low, high))
	end
	return { Size = name, Band = band, Car = math.random(25, 60) / 10, Look = math.random(4), From = math.random(2) }
end

function Lift.Middle(puzzle: any, tick: number): number
	local at = tick / Lift.Rate
	local i = at // 1
	local from, to, u = puzzle.Band[i + 1] or puzzle.Band[#puzzle.Band], puzzle.Band[i + 2] or puzzle.Band[#puzzle.Band], at - i
	return from + (to - from) * u * u * (3 - 2 * u)
end

function Lift.Passing(puzzle: any, tick: number): number?
	local u = (tick / Lift.Rate - puzzle.Car) / Lift.Car
	return if u >= 0 and u <= 1 then u else nil
end

function Lift.New(): State
	return { Tick = 0, Grip = 0, Speed = 0, Done = 0, Noise = 0, Louds = 0, Pace = 1, Inside = false, Loud = false }
end


function Lift.Step(puzzle: any, s: State, holding: boolean)
	local kind, step = Lift.Kinds[puzzle.Size], 1 / Lift.Rate
	s.Tick += 1
	if holding and not s.Began then s.Began = s.Tick end
	s.Speed = (s.Speed + (if holding then kind.Up else -kind.Down) * step) * DRAG
	s.Grip += s.Speed * step
	if s.Grip <= 0 or s.Grip >= 1 then
		s.Grip, s.Speed = math.clamp(s.Grip, 0, 1), 0
	end
	s.Inside, s.Loud = math.abs(s.Grip - Lift.Middle(puzzle, s.Tick)) <= kind.Half, false
	local car = Lift.Passing(puzzle, s.Tick) ~= nil
	if s.Inside then
		s.Done = math.min(s.Done + step / SECONDS * s.Pace * (if car then COVER else 1), 1)
		s.Noise = math.max(s.Noise - QUIET * step, 0)
	elseif not car and s.Began and s.Tick > s.Began + READY * Lift.Rate then
		s.Noise += kind.Creak * step
		if s.Noise >= 1 then
			s.Noise, s.Louds, s.Pace, s.Loud = AFTER, s.Louds + 1, math.max(s.Pace * SLOWER, SLOWEST), true
		end
	end
end

function Lift.Over(s: State): boolean return s.Done >= 1 or s.Tick >= Lift.Limit * Lift.Rate end


local function Again(puzzle: any, answer: { any }): State?
	local held = answer[1]
	if #answer ~= 1 or type(held) ~= "string" or #held > Lift.Limit * Lift.Rate or string.find(held, "[^01]") then return nil end
	local s = Lift.New()
	for i = 1, #held do
		if Lift.Over(s) then return nil end
		Lift.Step(puzzle, s, string.sub(held, i, i) == "1")
	end
	return s
end

function Lift.Score(puzzle: any, answer: { any }): number?
	local s = Again(puzzle, answer)
	if not s then return nil end
	return if s.Done >= 1 then math.max(1 - 0.15 * s.Louds, 0.55) else 0.35 * s.Done
end
function Lift.Took(puzzle: any, answer: any): number
	local s = Again(puzzle, answer)
	return if s then s.Tick / Lift.Rate else 0
end

return Lift
