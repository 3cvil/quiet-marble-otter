--!strict




export type Pin = { Kind: string, Speed: number, Line: number, Catch: number }

local Lock = {
	Title = "Lift each pin to the line", Limit = 30, Least = 1.2,
	Pins = { 3, 5 },
	Top = 78,
	Fits = 9,
	Keep = 5,
	Touch = 0.15,
	Drop = 0.35,
	Most = 60,
}
local STEP, REST = 0.17, 0.13
local HELD, RUSH = 0.4, 1.25

function Lock.Make(with: any): any
	local count = if with then with.Pins else math.random(Lock.Pins[1], Lock.Pins[2])
	local pins: { Pin } = {}
	local odd = { "Stiff", "Catch", "Loose" }
	for i = 1, count do
		pins[i] = { Kind = "Plain", Speed = math.random(56, 84), Line = math.random(28, 62), Catch = 0 }
	end

	for _ = 1, count - 2 do
		local at = math.random(count)
		while pins[at].Kind ~= "Plain" do at = at % count + 1 end
		local pin = pins[at]
		pin.Kind = table.remove(odd, math.random(#odd)) :: string
		if pin.Kind == "Catch" then
			pin.Line = math.random(38, 62)
			pin.Catch = pin.Line - math.random(15, 20)
			pin.Speed = math.random(52, 66)
		end
	end
	return { Pins = pins }
end


function Lock.Height(pin: Pin, seconds: number): number
	local gone = 0
	if pin.Kind == "Stiff" then
		local step = STEP + REST
		gone = (seconds // step * STEP + math.min(seconds % step, STEP)) * pin.Speed * 1.15
	elseif pin.Kind == "Catch" then
		local till = pin.Catch / pin.Speed
		gone = if seconds < till then seconds * pin.Speed else pin.Catch + math.max(seconds - till - HELD, 0) * pin.Speed * RUSH
	else
		gone = seconds * pin.Speed
	end
	return Lock.Top - math.abs(gone % (Lock.Top * 2) - Lock.Top)
end

function Lock.Sets(pin: Pin, seconds: number): boolean
	return math.abs(Lock.Height(pin, seconds) - pin.Line) <= Lock.Fits
end


function Lock.Play(puzzle: any, lifts: { any }): ({ [number]: number }?, number, boolean)
	local set: { [number]: number }, missed, last = {}, 0, 0
	if #lifts == 0 then return nil, 0, false end
	for i = 1, #lifts do
		local lift = lifts[i]
		if type(lift) ~= "table" or #lift ~= 3 then return nil, 0, false end
		local which, from, to = lift[1], lift[2], lift[3]
		if type(which) ~= "number" or type(from) ~= "number" or type(to) ~= "number" then return nil, 0, false end
		local pin = puzzle.Pins[which]
		if not pin or Lock.Open(puzzle, set) or not (from >= last and to - from >= Lock.Touch and to <= Lock.Limit + 1) then return nil, 0, false end
		Lock.Loosen(puzzle, set, from)
		if set[which] then return nil, 0, false end
		Lock.Loosen(puzzle, set, to)
		last = to
		if Lock.Sets(pin, to - from) then
			set[which] = to
		else
			missed += 1
			last += Lock.Drop
		end
	end
	return set, missed, Lock.Open(puzzle, set)
end


function Lock.Loosen(puzzle: any, set: { [number]: number }, now: number)
	for i, pin in puzzle.Pins do
		if pin.Kind == "Loose" and set[i] and now - set[i] >= Lock.Keep then set[i] = nil end
	end
end
function Lock.Open(puzzle: any, set: { [number]: number }): boolean
	for i in puzzle.Pins do if not set[i] then return false end end
	return true
end

function Lock.Score(puzzle: any, answer: { any }): number?
	local set, missed, open = Lock.Play(puzzle, answer)
	if not set then return nil end
	if open then return math.max(1 - 0.1 * missed, 0.6) end
	local up = 0
	for _ in set do up += 1 end
	return 0.35 * up / #puzzle.Pins
end

function Lock.Took(_: any, answer: any): number
	return answer[#answer][3]
end

return Lock
