--!strict


local Pack = {
	Title = "Pack the order", Limit = 25, Least = 0.7,
	Shelf = 8, Order = { 3, 4 },
	Longest = 40,
	Packed = 0.5,

	Dishes = { "Noodles", "Rice", "Egg rolls", "Dumplings", "Buns", "Ramen", "Soup", "Sushi", "Chicken", "Cookie", "Cola", "Lemonade" },
}

local function Shuffle(list: { any })
	for i = #list, 2, -1 do
		local other = math.random(i)
		list[i], list[other] = list[other], list[i]
	end
end


function Pack.Make(): any
	local shelf = {}
	for i = 1, #Pack.Dishes do shelf[i] = i end
	Shuffle(shelf)
	for i = #shelf, Pack.Shelf + 1, -1 do shelf[i] = nil end
	local order = table.clone(shelf)
	Shuffle(order)
	for i = #order, math.random(Pack.Order[1], Pack.Order[2]) + 1, -1 do order[i] = nil end
	return { Shelf = shelf, Order = order, Number = math.random(10, 99) }
end

function Pack.Score(puzzle: any, answer: { any }): number?
	if #answer > Pack.Longest then return nil end
	local bag: { [number]: boolean }, held, right, wrong = {}, 0, 0, 0
	for i = 1, #answer do
		local place = answer[i]
		if type(place) ~= "number" or not puzzle.Shelf[place] then return nil end
		local asked, by = table.find(puzzle.Order, puzzle.Shelf[place]) ~= nil, if bag[place] then -1 else 1
		bag[place] = by == 1 or nil
		held += by
		if held > #puzzle.Order then return nil end
		if asked then right += by elseif by == 1 then wrong += 1 end
	end
	if right == #puzzle.Order then return math.max(1 - 0.1 * wrong, Pack.Packed) end
	return right / #puzzle.Order * 0.35
end

return Pack
