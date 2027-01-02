--!strict


local Plates = {
	Title = "Line up the crosses", Limit = 16, Least = 1.2,
	Inks = 3,
	Edge = { 100, 60 },
	Spot = 4, Miss = 20,
}

local function Side(): number return if math.random(2) == 1 then 1 else -1 end

function Plates.Make(): any
	local x, y = math.random(-22, 22), math.random(-9, 9)
	local starts = {}
	for i = 1, Plates.Inks do
		starts[i * 2 - 1], starts[i * 2] = x + Side() * math.random(20, 42), y + Side() * math.random(10, 24)
	end
	return { X = x, Y = y, Starts = starts }
end


function Plates.Fit(puzzle: any, x: number, y: number): number
	local off = math.sqrt((x - puzzle.X) ^ 2 + (y - puzzle.Y) ^ 2)
	return math.clamp((Plates.Miss - off) / (Plates.Miss - Plates.Spot), 0, 1)
end

function Plates.Score(puzzle: any, answer: { any }): number?
	if #answer ~= Plates.Inks * 2 then return nil end
	local sum = 0
	for i = 1, Plates.Inks do
		local x, y = answer[i * 2 - 1], answer[i * 2]
		if type(x) ~= "number" or type(y) ~= "number" or not (math.abs(x) <= Plates.Edge[1] and math.abs(y) <= Plates.Edge[2]) then return nil end
		sum += Plates.Fit(puzzle, x, y)
	end
	return sum / Plates.Inks
end


function Plates.Bundles(share: number): number
	return if share >= 0.85 then 8 elseif share >= 0.55 then 7 elseif share >= 0.25 then 6 else 5
end

return Plates
