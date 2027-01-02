--!strict




local CarWash = {
	Title = "Rub-a-dub-dub Car Wash", Limit = 70, Least = 4,
	Table = { 436, 240 },
	Steps = { "Soap", "Scrub", "Rinse" },
	Say = { Soap = "Foam the dirt", Scrub = "Scrub the dirt off", Rinse = "Rinse off the foam" },
	Middle = -10,
	Patch = 24,
	Dirty = 5,
	Foam = { Reach = 28, Gap = 14, Most = 60, Low = 0.2, High = 0.95 },
	Rub = { Gap = 10, Most = 150, Over = 6, Need = 110, Stubborn = 230 },
	Hose = { Parts = 12, Half = 178, Need = 0.14, Thick = 0.32, Spare = 1.7 },

	Spots = {
		Car = { { -130, 8 }, { -80, 14 }, { -28, 20 }, { -20, -30 }, { 26, 20 }, { 34, -30 }, { 80, 14 }, { 130, 8 } },
		Sports = { { -130, 12 }, { -80, 12 }, { -28, 18 }, { -10, -28 }, { 26, 18 }, { 80, 12 }, { 130, 12 } },
		Truck = { { -132, 0 }, { -82, 4 }, { -30, 8 }, { -20, -41 }, { 26, 8 }, { 34, -41 }, { 80, 4 }, { 132, 0 } },
		Bike = { { -118, 42 }, { 118, 42 }, { -4, 36 }, { 48, 10 }, { -52, 2 }, { 4, -24 } },
	} :: { [string]: { { number } } },
}
local PAINTS = { { 170, 14, 20 }, { 70, 140, 220 }, { 236, 180, 20 }, { 20, 120, 130 } }



function CarWash.Make(with: any): any
	local car = with or { Body = "Car", Paint = PAINTS[math.random(#PAINTS)] }
	local places, dirt = {}, {}
	for _, spot in CarWash.Spots[car.Body] do table.insert(places, spot) end
	local stubborn = math.random(1, 2)
	for i = 1, CarWash.Dirty do
		local place = table.remove(places, math.random(#places)) :: { number }
		table.insert(dirt, place[1] + math.random(-3, 3))
		table.insert(dirt, place[2] + CarWash.Middle + math.random(-2, 2))
		table.insert(dirt, if i <= stubborn then math.random(2, 3) else 1)
	end
	local thick, first = {}, math.random(1, CarWash.Hose.Parts - 5)
	for i, part in { first, first + 1, math.random(first + 3, CarWash.Hose.Parts) } do thick[i] = part end
	return { Body = car.Body, Paint = car.Paint, Car = car.Car, Nose = if math.random(2) == 1 then 1 else -1, Dirt = dirt, Thick = thick }
end


function CarWash.Pack(x: number, y: number, down: boolean): number
	return ((x + 220) * 256 + y + 128) * (if down then -1 else 1)
end
local function Unpack(point: any): (number?, number?)
	if type(point) ~= "number" or point % 1 ~= 0 then return nil, nil end
	local x, y = math.abs(point) // 256 - 220, math.abs(point) % 256 - 128
	if not (math.abs(x) <= CarWash.Table[1] / 2 and math.abs(y) <= CarWash.Table[2] / 2) then return nil, nil end
	return x, y
end


function CarWash.Dots(puzzle: any): { { number } }
	local dots = {}
	for i = 1, #puzzle.Dirt, 3 do
		for _, off in { { 0, 0 }, { -15, 0 }, { 15, 0 }, { 0, -15 }, { 0, 15 } } do table.insert(dots, { puzzle.Dirt[i] + off[1], puzzle.Dirt[i + 1] + off[2] }) end
	end
	return dots
end

function CarWash.Along(ax: number, ay: number, bx: number, by: number, at: (number, number, number) -> ())
	local long = math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2)
	local parts = math.max(math.ceil(long / 5), 1)
	for part = 1, parts do at(ax + (bx - ax) * part / parts, ay + (by - ay) * part / parts, long / parts) end
end

function CarWash.Under(puzzle: any, x: number, y: number): number?
	local under, nearest = nil, (CarWash.Patch + CarWash.Rub.Over) ^ 2
	for i = 1, #puzzle.Dirt, 3 do
		local away = (puzzle.Dirt[i] - x) ^ 2 + (puzzle.Dirt[i + 1] - y) ^ 2
		if away <= nearest then under, nearest = (i + 2) // 3, away end
	end
	return under
end

function CarWash.RubNeed(puzzle: any, patch: number): number return if puzzle.Dirt[patch * 3] == 1 then CarWash.Rub.Need else CarWash.Rub.Stubborn end
function CarWash.HoseNeed(puzzle: any, part: number): number return if table.find(puzzle.Thick, part) then CarWash.Hose.Thick else CarWash.Hose.Need end

function CarWash.Tank(puzzle: any): number
	local sum = 0
	for part = 1, CarWash.Hose.Parts do sum += CarWash.HoseNeed(puzzle, part) end
	return sum * CarWash.Hose.Spare
end

function CarWash.Part(x: number): number
	local hose = CarWash.Hose
	return math.clamp((x + hose.Half) * hose.Parts // (hose.Half * 2) + 1, 1, hose.Parts)
end


local function Strokes(answer: { any }, most: number, stroke: (number, number, number, number) -> ()): boolean
	if #answer > most then return false end
	local fromX, fromY = 0, 0
	for i, point in answer do
		local x, y = Unpack(point)
		if not x or not y or (i == 1 and point > 0) then return false end
		if point < 0 then fromX, fromY = x, y end
		stroke(fromX, fromY, x, y)
		fromX, fromY = x, y
	end
	return true
end

local SCORES: { (any, { any }) -> number? } = {
	function(puzzle, answer)
		local foam, dots, covered = CarWash.Foam, CarWash.Dots(puzzle), 0
		local left: { [number]: { number } } = table.clone(dots)
		if not Strokes(answer, foam.Most, function(ax, ay, bx, by)
			CarWash.Along(ax, ay, bx, by, function(x, y)
				for i, dot in left do
					if (dot[1] - x) ^ 2 + (dot[2] - y) ^ 2 > foam.Reach ^ 2 then continue end
					left[i] = nil
					covered += 1
				end
			end)
		end) then return nil end
		return math.clamp((covered / #dots - foam.Low) / (foam.High - foam.Low), 0, 1)
	end,
	function(puzzle, answer)
		local rubbed = table.create(CarWash.Dirty, 0)
		if not Strokes(answer, CarWash.Rub.Most, function(ax, ay, bx, by)
			CarWash.Along(ax, ay, bx, by, function(x, y, far)
				local patch = CarWash.Under(puzzle, x, y)
				if patch then rubbed[patch] += far end
			end)
		end) then return nil end
		local sum = 0
		for patch, far in rubbed do sum += math.min(far / CarWash.RubNeed(puzzle, patch), 1) end
		return sum / CarWash.Dirty
	end,

	function(puzzle, answer)
		if #answer == 0 then return 0 end
		if #answer ~= CarWash.Hose.Parts then return nil end
		local sum, all = 0, 0
		for part, ran in answer do
			if type(ran) ~= "number" or ran % 1 ~= 0 or not (ran >= 0 and ran <= 1000) then return nil end
			all += ran
			sum += math.min(ran / 100 / CarWash.HoseNeed(puzzle, part) / 0.9, 1)
		end
		return if all <= CarWash.Tank(puzzle) * 100 + 1 then sum / CarWash.Hose.Parts else nil
	end,
}


function CarWash.StepScore(puzzle: any, step: number, answer: any): number?
	return if type(answer) == "table" then SCORES[step](puzzle, answer) else nil
end
function CarWash.Score(puzzle: any, answer: { any }): number?
	if #answer ~= #CarWash.Steps then return nil end
	local sum = 0
	for step = 1, #CarWash.Steps do
		local share = CarWash.StepScore(puzzle, step, answer[step])
		if not share then return nil end
		sum += share
	end
	return sum / #CarWash.Steps
end

return CarWash
