--!strict



export type Step = { Kind: string, [string]: any }
type Kind = { Make: (number, any) -> any, Score: (any, { any }) -> number? }

local Nails = {
	Title = "Absolutely Nailed", Limit = 50, Least = 1.8,
	Table = { 330, 240 },
	Order = { "File", "Mix", "Paint", "Match", "Line", "Gems", "Wipe", "Dry" },
	Say = { File = "Stop in the green", Mix = "Mix the shade round the bowl", Paint = "Paint the whole nail", Match = "Pick the nail on the card", Line = "Follow the line",
		Gems = "Put gems on the rings", Wipe = "Wipe off the smudges", Dry = "Stop in the green" },
	Steps = 3,
	Hardest = 3,

	Hand = { { -128, 20, -24, 34, 44 }, { -70, -46, -6, 33, 45 }, { -12, -62, 0, 34, 47 }, { 46, -48, 6, 33, 45 }, { 102, -10, 13, 29, 39 } } :: { { number } },
	Big = { Wide = 116, Tall = 184, Round = 50 },
	Desks = 4,
	Colours = {
		Red = { 206, 36, 58 }, Pink = { 244, 134, 170 }, White = { 248, 244, 240 }, Black = { 38, 34, 44 }, Blue = { 52, 108, 214 }, Yellow = { 250, 204, 70 },
		Purple = { 128, 72, 176 }, Teal = { 38, 168, 158 }, Coral = { 250, 118, 92 }, Gold = { 222, 182, 96 },
	} :: { [string]: { number } },
	Patterns = { "Tips", "Dots", "Stripes", "Glitter", "Half" },
}
local BASES, ACCENTS = { "Red", "Pink", "Blue", "Purple", "Teal", "Coral" }, { "White", "Black", "Gold" }


local function Near(off: number, spot: number, miss: number): number
	return math.clamp((miss - off) / (miss - spot), 0, 1)
end
local function Pick(list: { any }, count: number): { any }
	local left, picked = table.clone(list), {}
	for i = 1, count do picked[i] = table.remove(left, math.random(#left)) end
	return picked
end

local function Apart(a: { number }, b: { number }): number
	local sum = 0
	for i = 1, 3 do sum += ((a[i] - b[i]) / 255) ^ 2 end
	return math.sqrt(sum)
end
local kinds: { [string]: Kind } = {}




local function ScoreStops(step: any, answer: { any }): number?
	if #answer > #step.Spots then return nil end
	local sum = 0
	for i = 1, #answer do
		local at = answer[i]
		if type(at) ~= "number" or not (at >= 0 and at <= 1) then return nil end
		sum += Near(math.abs(at - step.Spots[i]), step.Wide, step.Wide * 2.6)
	end
	return sum / #step.Spots
end

local function Stops(count: number, low: number, high: number, wide: number, pace: number): any
	local step = { Spots = {}, Paces = {}, Wide = wide }
	for i = 1, count do step.Spots[i], step.Paces[i] = math.random(low, high) / 100, pace * math.random(85, 115) / 100 end
	return step
end
kinds.File = { Make = function(level: number): any return Stops(#Nails.Hand, 14, 86, 0.1 - 0.01 * level, 0.75 + 0.1 * level) end, Score = ScoreStops }
kinds.Dry = { Make = function(level: number): any return Stops(2, 50, 88, 0.075 - 0.007 * level, 0.42 + 0.05 * level) end, Score = ScoreStops }




function Nails.Mix(drops: { { number } }): { number }
	local mix = {}
	for i = 1, 3 do
		local sum = 0
		for _, colour in drops do sum += math.log(colour[i]) end
		mix[i] = math.round(math.exp(sum / #drops))
	end
	return mix
end
local function MixOf(step: any, answer: { any }): { number }?
	local drops = {}
	for i = 1, #answer do
		local pot = step.Pots[answer[i]]
		if not pot then return nil end
		drops[i] = Nails.Colours[pot]
	end
	return Nails.Mix(drops)
end
kinds.Mix = {
	Make = function(level: number): any
		local count, first, second = if level >= 2 then 4 else 3, 1, 2
		local step: any = { Pots = Pick({ "Red", "White", "Blue", "Yellow", "Black" }, 4), Drops = count, Want = {} }
		if step.Pots[first] == "Black" then first = 3 elseif step.Pots[second] == "Black" then second = 3 end
		local most = math.random(1, count - 1)
		local drops = {}
		for i = 1, count do drops[i] = if i <= most then first else second end
		step.Want = MixOf(step, drops)
		for i = 4, 2, -1 do
			local j = math.random(i)
			step.Pots[i], step.Pots[j] = step.Pots[j], step.Pots[i]
		end
		return step
	end,

	Score = function(step: any, answer: { any }): number?
		if #answer > step.Drops then return nil end
		local mix = MixOf(step, answer)
		if not mix then return nil end
		return if #answer < step.Drops then 0 else Near(Apart(mix, step.Want), 0.02, 0.5)
	end,
}




function Nails.Edge(x: number, y: number): number
	local across, down = math.abs(x) - Nails.Big.Wide / 2 + Nails.Big.Round, math.abs(y) - Nails.Big.Tall / 2 + Nails.Big.Round
	return math.sqrt(math.max(across, 0) ^ 2 + math.max(down, 0) ^ 2) + math.min(math.max(across, down), 0) - Nails.Big.Round
end

function Nails.Away(ax: number, ay: number, bx: number, by: number, x: number, y: number): number
	local dx, dy = bx - ax, by - ay
	local long = dx * dx + dy * dy
	local part = if long > 0 then math.clamp(((x - ax) * dx + (y - ay) * dy) / long, 0, 1) else 0
	return math.sqrt((ax + dx * part - x) ^ 2 + (ay + dy * part - y) ^ 2)
end



Nails.Brushes = {
	Paint = { Reach = 17, Gap = 14, Low = 0.35, High = 0.94, Slip = 0.05 },
	Line = { Reach = 9, Gap = 8, Low = 0.3, High = 0.92, Slip = 0.06 },
	Wipe = { Reach = 13, Gap = 10, Low = 0.2, High = 0.95, Slip = 0.06 },
} :: { [string]: { Reach: number, Gap: number, Low: number, High: number, Slip: number } }
Nails.MostPoints = 72


Nails.Places = { { -107, 61 }, { -66, 6 }, { -12, 14 }, { 42, 2 }, { 94, 34 }, { -46, 58 }, { 14, 64 }, { 56, 54 }, { -14, 98 } } :: { { number } }


function Nails.Dots(step: Step): { { number } }
	local dots = {}
	if step.Kind == "Paint" then
		for y = -90, 90, 15 do
			for x = -45, 45, 15 do if Nails.Edge(x, y) <= -9 then table.insert(dots, { x, y }) end end
		end
	elseif step.Kind == "Line" then
		for i = 1, #step.Curve - 3, 2 do
			local ax, ay, bx, by = step.Curve[i], step.Curve[i + 1], step.Curve[i + 2], step.Curve[i + 3]
			local parts = math.max(math.round(math.sqrt((bx - ax) ^ 2 + (by - ay) ^ 2) / 8), 1)
			for part = 0, parts - 1 do table.insert(dots, { ax + (bx - ax) * part / parts, ay + (by - ay) * part / parts }) end
		end
		table.insert(dots, { step.Curve[#step.Curve - 1], step.Curve[#step.Curve] })
	else
		for _, place in step.Spots do
			local x, y = Nails.Places[place][1], Nails.Places[place][2]
			for _, off in { { 0, 0 }, { -9, 0 }, { 9, 0 }, { 0, -7 }, { 0, 7 } } do table.insert(dots, { x + off[1], y + off[2] }) end
		end
	end
	return dots
end


function Nails.Slips(step: Step, x: number, y: number): number?
	if step.Kind == "Paint" then return if Nails.Edge(x, y) > -5 then 1 else nil end
	if step.Kind == "Line" then
		for i = 1, #step.Curve - 3, 2 do
			if Nails.Away(step.Curve[i], step.Curve[i + 1], step.Curve[i + 2], step.Curve[i + 3], x, y) <= 14 then return nil end
		end
		return 1
	end
	for i, nail in Nails.Hand do
		local turn, dx, dy = -math.rad(nail[3]), x - nail[1], y - nail[2]
		if math.abs(dx * math.cos(turn) - dy * math.sin(turn)) < nail[4] / 2 - 4 and math.abs(dx * math.sin(turn) + dy * math.cos(turn)) < nail[5] / 2 - 4 then return i end
	end
	return nil
end


function Nails.Pack(x: number, y: number, down: boolean): number
	return ((x + 200) * 400 + y + 200) * (if down then -1 else 1)
end

local function ScorePath(step: any, answer: { any }): number?
	local brush = Nails.Brushes[step.Kind]
	if #answer > Nails.MostPoints then return nil end
	local xs, ys, slips = {}, {}, 0
	for i = 1, #answer do
		local point = answer[i]
		if type(point) ~= "number" or point % 1 ~= 0 or (i == 1 and point > 0) then return nil end
		local x, y = math.abs(point) // 400 - 200, math.abs(point) % 400 - 200
		if not (math.abs(x) <= Nails.Table[1] / 2 and math.abs(y) <= Nails.Table[2] / 2) then return nil end
		xs[i], ys[i] = x, y
		if Nails.Slips(step, x, y) then slips += 1 end
	end
	local dots, covered = Nails.Dots(step), 0
	for _, dot in dots do
		for i = 1, #answer do
			local from = if answer[i] < 0 then i else i - 1
			if Nails.Away(xs[from], ys[from], xs[i], ys[i], dot[1], dot[2]) <= brush.Reach then
				covered += 1
				break
			end
		end
	end
	return math.clamp((covered / #dots - brush.Low) / (brush.High - brush.Low), 0, 1) * math.max(1 - slips * brush.Slip, 0)
end

kinds.Paint = { Make = function() return {} end, Score = ScorePath }
kinds.Wipe = {
	Make = function(level: number): any
		local all = {}
		for i = 1, #Nails.Places do all[i] = i end
		return { Spots = Pick(all, if level >= 2 then 5 else 4) }
	end,
	Score = ScorePath,
}
kinds.Line = {
	Make = function(level: number): any
		local shape, curve = ({ "Wave", "Zigzag", "Heart", "Swirl" })[math.random(4)], {}
		local function Add(x: number, y: number)
			table.insert(curve, math.round(x))
			table.insert(curve, math.round(y))
		end
		local tall, flip, waves = math.random(17, 26), if math.random(2) == 1 then 1 else -1, 1 + 0.25 * level
		if shape == "Wave" then
			for i = 0, 16 do Add(-42 + 84 * i / 16, tall * flip * math.sin(i / 16 * waves * 2 * math.pi)) end
		elseif shape == "Zigzag" then
			local corners = 3 + math.ceil(level / 2)
			for i = 0, corners do Add(-42 + 84 * i / corners, tall * flip * (if i % 2 == 0 then 1 else -1)) end
		elseif shape == "Heart" then
			for i = 0, 20 do
				local turn = i / 20 * 2 * math.pi
				Add(38 * math.sin(turn) ^ 3, -2.4 * (13 * math.cos(turn) - 5 * math.cos(2 * turn) - 2 * math.cos(3 * turn) - math.cos(4 * turn)))
			end
		else
			for i = 0, 20 do
				local turn, wide = i / 20 * (2.6 + 0.3 * level) * math.pi, 42 - i * 1.7
				Add(wide * math.cos(turn) * flip, wide * math.sin(turn))
			end
		end
		return { Curve = curve }
	end,
	Score = ScorePath,
}




kinds.Match = {
	Make = function(_, look)
		local pattern = Pick(Nails.Patterns, #Nails.Patterns)
		if pattern[1] == look.Pattern then pattern[1], pattern[2] = pattern[2], pattern[1] end
		local base, step = nil, { Looks = {}, Want = {} }
		repeat base = Nails.Colours[BASES[math.random(#BASES)]] until Apart(base, look.Base) > 0.35 and Apart(base, look.Accent) > 0.35
		for _, one in { { look.Base, look.Pattern }, { look.Base, pattern[1] }, { base, look.Pattern }, { base, pattern[1] } } do
			table.insert(step.Looks, math.random(#step.Looks + 1), { Base = one[1], Accent = look.Accent, Pattern = one[2] })
		end
		local all = Pick({ 1, 2, 3, 4 }, 4)
		for i = 1, #Nails.Hand do table.insert(step.Want, math.random(i), all[(i - 1) % 4 + 1]) end
		return step
	end,
	Score = function(step: any, answer: { any }): number?
		if #answer > #step.Want then return nil end
		local right = 0
		for i = 1, #answer do
			if not step.Looks[answer[i]] then return nil end
			right += if step.Want[i] == answer[i] then 1 else 0
		end
		return right / #step.Want
	end,
}

function Nails.Taken(marks: { number }, answer: { number }): { number }
	local taken, used = {}, {}
	for i = 1, #answer, 2 do
		local best, off = 0, math.huge
		for mark = 1, #marks / 2 do
			local away = math.sqrt((answer[i] - marks[mark * 2 - 1]) ^ 2 + (answer[i + 1] - marks[mark * 2]) ^ 2)
			if not used[mark] and away < off then best, off = mark, away end
		end
		used[best] = true
		table.insert(taken, best)
	end
	return taken
end
kinds.Gems = {
	Make = function(level: number): any
		local marks: { number } = {}
		while #marks < (if level >= 2 then 8 else 6) do
			local x, y, clear = math.random(-36, 36), math.random(-70, 70), true
			for i = 1, #marks, 2 do clear = clear and math.sqrt((marks[i] - x) ^ 2 + (marks[i + 1] - y) ^ 2) >= 34 end
			if clear and Nails.Edge(x, y) <= -16 then
				table.insert(marks, x)
				table.insert(marks, y)
			end
		end
		return { Marks = marks }
	end,
	Score = function(step: any, answer: { any }): number?
		if #answer > #step.Marks or #answer % 2 ~= 0 then return nil end
		for i = 1, #answer, 2 do
			local x, y = answer[i], answer[i + 1]
			if type(x) ~= "number" or type(y) ~= "number" or not (math.abs(x) <= Nails.Table[1] / 2 and math.abs(y) <= Nails.Table[2] / 2) then return nil end
		end
		local sum = 0
		for gem, mark in Nails.Taken(step.Marks, answer) do
			sum += Near(math.sqrt((answer[gem * 2 - 1] - step.Marks[mark * 2 - 1]) ^ 2 + (answer[gem * 2] - step.Marks[mark * 2]) ^ 2), 6, 20)
		end
		return sum / (#step.Marks / 2)
	end,
}





function Nails.Make(with: any): any
	local from = with or { Level = 0, Not = {} }
	local level = math.min(from.Level, Nails.Hardest)
	local left = {}
	for _, kind in Nails.Order do if not table.find(from.Not, kind) then table.insert(left, kind) end end
	local picked = Pick(left, math.min(Nails.Steps, #left))
	table.sort(picked, function(a, b) return (table.find(Nails.Order, a) :: number) < (table.find(Nails.Order, b) :: number) end)

	local look: any = { Base = Nails.Colours[BASES[math.random(#BASES)]], Pattern = Nails.Patterns[math.random(#Nails.Patterns)] }
	local mixing = if table.find(picked, "Mix") then kinds.Mix.Make(level, look) else nil
	if mixing then look.Base = mixing.Want end
	local accents = Pick(ACCENTS, #ACCENTS)
	table.sort(accents, function(a, b) return Apart(Nails.Colours[a], look.Base) > Apart(Nails.Colours[b], look.Base) end)

	look.Accent = Nails.Colours[accents[if Apart(Nails.Colours[accents[2]], look.Base) > 0.45 then math.random(2) else 1]]

	local steps = {}
	for i, kind in picked do
		steps[i] = if kind == "Mix" then mixing else kinds[kind].Make(level, look)
		steps[i].Kind = kind
	end
	return { Steps = steps, Look = look, Desk = math.random(Nails.Desks) }
end


function Nails.StepScore(step: Step, answer: any): number?
	return if type(answer) == "table" then kinds[step.Kind].Score(step, answer) else nil
end

function Nails.Score(puzzle: any, answer: { any }): number?
	if #answer ~= #puzzle.Steps then return nil end
	local sum = 0
	for i, step in puzzle.Steps do
		local share = Nails.StepScore(step, answer[i])
		if not share then return nil end
		sum += share
	end
	return sum / #puzzle.Steps
end

return Nails
