--!strict




export type Wire = { From: number, To: number, Mid: number, Look: number, Tugs: number, Bare: number?, On: number, Sparks: { number } }

local Wires = {
	Title = "Cut every wire", Limit = 30, Least = 2,
	Slots = 6,
	Looks = 6,
	Tug = 0.3,
	Warn = 0.45,
	Numb = 0.6,
}

local function Shuffled(count: number): { number }
	local list = table.create(count, 0)
	for i = 1, count do
		local at = math.random(i)
		list[i], list[at] = list[at], i
	end
	return list
end

function Wires.Make(_: any): any
	local count = math.random(5, Wires.Slots)
	local tops, bottoms, looks = Shuffled(Wires.Slots), Shuffled(Wires.Slots), Shuffled(Wires.Looks)
	local live = math.random(2, count - 2)
	local kinds = Shuffled(count)
	local list: { Wire } = {}
	for i = 1, count do
		local kind = kinds[i]
		local wire: Wire = { From = tops[i], To = bottoms[i], Mid = math.random(-24, 24), Look = looks[i], Tugs = if kind == live + 1 then 2 else 1, On = 0, Sparks = {} }
		if kind <= live or kind == live + 2 and math.random(2) == 1 then wire.Bare = math.random(32, 68) / 100 end
		if kind <= live then
			wire.On = math.random(45, 90) / 100
			local at = math.random(5, 22) / 10
			while at < Wires.Limit do
				table.insert(wire.Sparks, at)

				at = math.floor((at + wire.On + (if math.random(4) == 1 then 0.85 else math.random(13, 26) / 10)) * 100 + 0.5) / 100
			end
		end
		list[i] = wire
	end
	return { Wires = list }
end


function Wires.Shock(wire: Wire, from: number, to: number): boolean
	for _, at in wire.Sparks do
		if at < to and at + wire.On > from then return true end
	end
	return false
end


function Wires.Count(puzzle: any, tugs: { any }): (number?, number)
	local left, out, shocks, last = {}, 0, 0, 0
	for i, wire in puzzle.Wires do left[i] = wire.Tugs end
	if #tugs == 0 then return nil, 0 end
	for i = 1, #tugs do
		local tug = tugs[i]
		if type(tug) ~= "table" or #tug ~= 3 then return nil, 0 end
		local which, from, to = tug[1], tug[2], tug[3]
		if type(which) ~= "number" or type(from) ~= "number" or type(to) ~= "number" or not left[which] or left[which] == 0 then return nil, 0 end
		if not (from >= last and to >= from and to <= Wires.Limit + 1) then return nil, 0 end
		last = to
		if Wires.Shock(puzzle.Wires[which], from, to) then
			shocks += 1
			last += Wires.Numb
		elseif to - from >= Wires.Tug then
			left[which] -= 1
			if left[which] == 0 then out += 1 end
		else
			return nil, 0
		end
	end
	return out, shocks
end

function Wires.Score(puzzle: any, answer: { any }): number?
	local out, shocks = Wires.Count(puzzle, answer)
	return if out then out / #puzzle.Wires * math.max(1 - 0.1 * shocks, 0.6) else nil
end

function Wires.Took(_: any, answer: any): number
	return answer[#answer][3]
end

return Wires
