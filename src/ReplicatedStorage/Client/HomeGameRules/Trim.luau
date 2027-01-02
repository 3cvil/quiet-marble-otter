--!strict

local Trim = {
	Title = "Pick off dead leaves", Limit = 12, Least = 0.6,

	Leaves = {
		{ 157, 34, 14 }, { 65, 83, 52 }, { -65, 83, 128 }, { -157, 34, 166 }, { -157, -34, 194 }, { -65, -83, 232 }, { 65, -83, 308 }, { 157, -34, 346 },
		{ 74, 0, 0 }, { 0, 41, 90 }, { -74, 0, 180 }, { 0, -41, 270 },
	} :: { { number } },
}

function Trim.Make(): any
	local all, dead = {}, {}
	for i = 1, #Trim.Leaves do all[i] = i end
	for i = 1, math.random(4, 6) do dead[i] = table.remove(all, math.random(#all)) :: number end
	return { Dead = dead }
end



function Trim.Next(from: number, x: number, y: number): number
	local best, least = from, math.huge
	for i, place in Trim.Leaves do
		local across, down = place[1] - Trim.Leaves[from][1], place[2] - Trim.Leaves[from][2]
		local along, aside = across * x + down * y, math.abs(across * y) + math.abs(down * x)
		if along <= 5 or aside > 2 * along then continue end
		local far = along + 1.7 * aside
		if far < least then best, least = i, far end
	end
	return best
end


function Trim.Score(puzzle: any, answer: { any }): number?
	local count, off = 0, {}
	if #answer > #Trim.Leaves then return nil end
	for _, leaf in answer do
		if type(leaf) ~= "number" or not Trim.Leaves[leaf] or off[leaf] then return nil end
		off[leaf] = true
		count += if table.find(puzzle.Dead, leaf) then 1 else -1
	end
	return math.clamp(count / #puzzle.Dead, 0, 1)
end


function Trim.Extra(share: number): number
	return if share >= 1 then 0.5 elseif share >= 0.6 then 0.25 else 0
end

return Trim
